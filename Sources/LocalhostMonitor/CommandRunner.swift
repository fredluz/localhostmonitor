import Darwin
import Foundation

enum CommandRunnerError: LocalizedError {
    case commandFailed(executable: String, arguments: [String], status: Int32, stderr: String)
    case commandTimedOut(executable: String, arguments: [String], timeout: TimeInterval)

    var errorDescription: String? {
        switch self {
        case .commandFailed(let executable, let arguments, let status, let stderr):
            let command = ([executable] + arguments).joined(separator: " ")
            if stderr.isEmpty {
                return "Command failed with status \(status): \(command)"
            }
            return "Command failed with status \(status): \(command). \(stderr)"
        case .commandTimedOut(let executable, let arguments, let timeout):
            let command = ([executable] + arguments).joined(separator: " ")
            return "Command timed out after \(String(format: "%.1f", timeout))s: \(command)"
        }
    }
}

enum CommandRunner {
    static func run(
        _ executable: String,
        arguments: [String],
        allowedExitCodes: Set<Int32> = [0],
        timeout: TimeInterval? = nil
    ) throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        let outputDataBox = DataBox()
        let errorDataBox = DataBox()
        let outputReadGroup = DispatchGroup()
        outputReadGroup.enter()
        DispatchQueue.global(qos: .userInitiated).async {
            outputDataBox.store(stdoutPipe.fileHandleForReading.readDataToEndOfFile())
            outputReadGroup.leave()
        }

        outputReadGroup.enter()
        DispatchQueue.global(qos: .userInitiated).async {
            errorDataBox.store(stderrPipe.fileHandleForReading.readDataToEndOfFile())
            outputReadGroup.leave()
        }

        let terminationSemaphore = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in
            terminationSemaphore.signal()
        }

        try process.run()
        var didTimeOut = false

        if let timeout {
            let waitResult = terminationSemaphore.wait(timeout: .now() + timeout)
            if waitResult == .timedOut {
                didTimeOut = true
                process.terminate()

                if process.isRunning {
                    _ = terminationSemaphore.wait(timeout: .now() + 0.5)
                }

                if process.isRunning {
                    kill(process.processIdentifier, SIGKILL)
                    _ = terminationSemaphore.wait(timeout: .now() + 0.5)
                }
            }
        } else {
            terminationSemaphore.wait()
        }

        outputReadGroup.wait()
        let outputData = outputDataBox.load()
        let errorData = errorDataBox.load()

        let output = String(decoding: outputData, as: UTF8.self)
        let stderrOutput = String(decoding: errorData, as: UTF8.self)
            .trimmingCharacters(in: .whitespacesAndNewlines)

        if didTimeOut {
            throw CommandRunnerError.commandTimedOut(
                executable: executable,
                arguments: arguments,
                timeout: timeout ?? 0
            )
        }

        if !allowedExitCodes.contains(process.terminationStatus) {
            throw CommandRunnerError.commandFailed(
                executable: executable,
                arguments: arguments,
                status: process.terminationStatus,
                stderr: stderrOutput
            )
        }

        return output
    }
}

private final class DataBox: @unchecked Sendable {
    private let lock = NSLock()
    private var data = Data()

    func store(_ data: Data) {
        lock.lock()
        self.data = data
        lock.unlock()
    }

    func load() -> Data {
        lock.lock()
        let value = data
        lock.unlock()
        return value
    }
}
