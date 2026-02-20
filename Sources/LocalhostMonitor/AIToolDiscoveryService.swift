import Foundation

actor AIToolDiscoveryService {
    func discoverInstances() throws -> [AIToolInstance] {
        let output = try CommandRunner.run(
            "/bin/ps",
            arguments: ["-axo", "pid=,command="],
            allowedExitCodes: [0],
            timeout: 2.0
        )

        let snapshots = parseProcessSnapshots(from: output)
        let candidates = snapshots.compactMap { snapshot -> ProcessCandidate? in
            guard let tool = AIToolProcessClassifier.classify(commandLine: snapshot.commandLine) else {
                return nil
            }

            return ProcessCandidate(
                pid: snapshot.pid,
                tool: tool,
                commandLine: snapshot.commandLine,
                inferredExecutablePath: inferredExecutablePath(from: snapshot.commandLine)
            )
        }

        guard !candidates.isEmpty else {
            return []
        }

        let workingDirectories = fetchWorkingDirectories(
            for: Array(Set(candidates.map(\.pid))).sorted()
        )

        var instances: [AIToolInstance] = []
        instances.reserveCapacity(candidates.count)

        for candidate in candidates {
            instances.append(
                AIToolInstance(
                    pid: candidate.pid,
                    tool: candidate.tool,
                    commandLine: candidate.commandLine,
                    executablePath: candidate.inferredExecutablePath,
                    workingDirectory: workingDirectories[candidate.pid]
                )
            )
        }

        return instances.sorted {
            if $0.tool.displayName != $1.tool.displayName {
                return $0.tool.displayName < $1.tool.displayName
            }
            return $0.pid < $1.pid
        }
    }

    private func parseProcessSnapshots(from output: String) -> [ProcessSnapshot] {
        var snapshots: [ProcessSnapshot] = []

        for rawLine in output.split(whereSeparator: \.isNewline) {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !line.isEmpty else {
                continue
            }

            let parts = line.split(maxSplits: 1, whereSeparator: { $0 == " " || $0 == "\t" })
            guard
                let pidToken = parts.first,
                let pid = Int32(pidToken)
            else {
                continue
            }

            let commandLine = parts.count > 1
                ? String(parts[1]).trimmingCharacters(in: .whitespacesAndNewlines)
                : ""
            snapshots.append(
                ProcessSnapshot(
                    pid: pid,
                    commandLine: commandLine
                )
            )
        }

        return snapshots
    }

    private func fetchWorkingDirectories(for pids: [Int32]) -> [Int32: String] {
        guard !pids.isEmpty else {
            return [:]
        }

        let pidList = pids.map(String.init).joined(separator: ",")
        guard let output = try? CommandRunner.run(
            "/usr/sbin/lsof",
            arguments: ["-a", "-p", pidList, "-d", "cwd", "-Fpn"],
            allowedExitCodes: [0, 1],
            timeout: 2.0
        ) else {
            return [:]
        }

        var currentPID: Int32?
        var directories: [Int32: String] = [:]

        for line in output.split(whereSeparator: \.isNewline) {
            guard let prefix = line.first else {
                continue
            }

            switch prefix {
            case "p":
                currentPID = Int32(String(line.dropFirst()))
            case "n":
                if let pid = currentPID {
                    directories[pid] = String(line.dropFirst())
                }
            default:
                continue
            }
        }

        return directories
    }

    private func inferredExecutablePath(from commandLine: String) -> String? {
        guard let firstToken = commandLine.split(whereSeparator: \.isWhitespace).first else {
            return nil
        }

        let executablePath = String(firstToken)
        if executablePath.hasPrefix("/") {
            return executablePath
        }
        return nil
    }
}

private struct ProcessSnapshot {
    let pid: Int32
    let commandLine: String
}

private struct ProcessCandidate {
    let pid: Int32
    let tool: AITool
    let commandLine: String
    let inferredExecutablePath: String?
}
