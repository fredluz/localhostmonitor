import Foundation

actor LocalServerDiscoveryService {
    func discoverLocalServers() throws -> [ListeningServer] {
        let output = try CommandRunner.run(
            "/usr/sbin/lsof",
            arguments: ["-nP", "-iTCP", "-sTCP:LISTEN", "-Fpcn"],
            allowedExitCodes: [0, 1],
            timeout: 2.0
        )

        let parsedRecords = parseListenerRecords(from: output)
        let records = deduplicateByProcessAndPort(records: parsedRecords)
        guard !records.isEmpty else {
            return []
        }

        let pids = Array(Set(records.map(\.pid))).sorted()
        let commandLines = try fetchCommandLines(for: pids)
        let coarseCandidates = records.filter { record in
            ServerInclusionFilter.isIncluded(
                processName: record.processName,
                commandLine: commandLines[record.pid],
                workingDirectory: nil
            )
        }

        guard !coarseCandidates.isEmpty else {
            return []
        }

        let candidatePids = Array(Set(coarseCandidates.map(\.pid))).sorted()
        let workingDirectories = fetchWorkingDirectories(for: candidatePids)

        return coarseCandidates
            .compactMap { record in
                let commandLine = commandLines[record.pid]
                let workingDirectory = workingDirectories[record.pid]
                guard ServerInclusionFilter.isIncluded(
                    processName: record.processName,
                    commandLine: commandLine,
                    workingDirectory: workingDirectory
                ) else {
                    return nil
                }

                return ListeningServer(
                    pid: record.pid,
                    processName: record.processName,
                    host: record.endpoint.host,
                    port: record.endpoint.port,
                    commandLine: commandLine,
                    workingDirectory: workingDirectory,
                    classification: ServerHeuristics.classify(
                        processName: record.processName,
                        commandLine: commandLine
                    )
                )
            }
            .sorted {
                if $0.port != $1.port {
                    return $0.port < $1.port
                }
                if $0.processName != $1.processName {
                    return $0.processName < $1.processName
                }
                return $0.pid < $1.pid
            }
    }

    private func parseListenerRecords(from output: String) -> [ListenerRecord] {
        var currentPID: Int32?
        var currentProcessName = ""
        var records = Set<ListenerRecord>()

        for line in output.split(whereSeparator: \.isNewline) {
            guard let prefix = line.first else {
                continue
            }

            let value = String(line.dropFirst())

            switch prefix {
            case "p":
                currentPID = Int32(value)
                currentProcessName = ""
            case "c":
                currentProcessName = value
            case "n":
                guard
                    let pid = currentPID,
                    let endpoint = Endpoint.parse(value),
                    endpoint.isLocalhostCandidate
                else {
                    continue
                }

                let processName = currentProcessName.isEmpty ? "pid \(pid)" : currentProcessName
                records.insert(
                    ListenerRecord(
                        pid: pid,
                        processName: processName,
                        endpoint: endpoint
                    )
                )
            default:
                continue
            }
        }

        return Array(records)
    }

    private func deduplicateByProcessAndPort(records: [ListenerRecord]) -> [ListenerRecord] {
        var selected: [ListenerKey: ListenerRecord] = [:]

        for record in records {
            let key = ListenerKey(pid: record.pid, port: record.endpoint.port)
            guard let existingRecord = selected[key] else {
                selected[key] = record
                continue
            }

            if hostPriority(record.endpoint.host) < hostPriority(existingRecord.endpoint.host) {
                selected[key] = record
            }
        }

        return Array(selected.values)
    }

    private func hostPriority(_ host: String) -> Int {
        let normalizedHost = Endpoint.normalizedHost(from: host)

        if normalizedHost == "localhost" || normalizedHost == "::1" || normalizedHost == "0:0:0:0:0:0:0:1" || normalizedHost.hasPrefix("127.") {
            return 0
        }
        if normalizedHost == "*" || normalizedHost == "0.0.0.0" || normalizedHost == "::" {
            return 1
        }
        return 2
    }

    private func fetchCommandLines(for pids: [Int32]) throws -> [Int32: String] {
        guard !pids.isEmpty else {
            return [:]
        }

        let pidList = pids.map(String.init).joined(separator: ",")
        let output = try CommandRunner.run(
            "/bin/ps",
            arguments: ["-o", "pid=,command=", "-p", pidList],
            allowedExitCodes: [0, 1],
            timeout: 1.5
        )

        var commandLines: [Int32: String] = [:]
        for rawLine in output.split(whereSeparator: \.isNewline) {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !line.isEmpty else {
                continue
            }

            let components = line.split(maxSplits: 1, whereSeparator: { $0 == " " || $0 == "\t" })
            guard
                let pidToken = components.first,
                let pid = Int32(String(pidToken))
            else {
                continue
            }

            let commandLine = components.count > 1
                ? String(components[1]).trimmingCharacters(in: .whitespacesAndNewlines)
                : ""
            commandLines[pid] = commandLine
        }

        return commandLines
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

        var directories: [Int32: String] = [:]
        var currentPID: Int32?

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
}

private struct ListenerRecord: Hashable {
    let pid: Int32
    let processName: String
    let endpoint: Endpoint
}

private struct ListenerKey: Hashable {
    let pid: Int32
    let port: Int
}
