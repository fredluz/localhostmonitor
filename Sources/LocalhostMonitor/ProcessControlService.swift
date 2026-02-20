import Darwin
import Foundation

enum StopResult {
    case stoppedGracefully(pid: Int32)
    case stoppedForcefully(pid: Int32)
    case failed(pid: Int32, reason: String)

    var userFacingMessage: String {
        switch self {
        case .stoppedGracefully(let pid):
            return "Stopped pid \(pid) gracefully."
        case .stoppedForcefully(let pid):
            return "Stopped pid \(pid) with force (SIGKILL)."
        case .failed(let pid, let reason):
            return "Failed to stop pid \(pid): \(reason)"
        }
    }
}

actor ProcessControlService {
    func stop(pid: Int32) async -> StopResult {
        guard pid > 0 else {
            return .failed(pid: pid, reason: "invalid pid")
        }

        if kill(pid, SIGTERM) != 0 {
            if errno == ESRCH {
                return .stoppedGracefully(pid: pid)
            }
            return .failed(pid: pid, reason: "SIGTERM error: \(Self.errorString(errno))")
        }

        let gracefulDeadline = Date().addingTimeInterval(2.0)
        while Date() < gracefulDeadline {
            if !Self.isAlive(pid) {
                return .stoppedGracefully(pid: pid)
            }
            try? await Task.sleep(nanoseconds: 150_000_000)
        }

        if kill(pid, SIGKILL) != 0 {
            if errno == ESRCH {
                return .stoppedForcefully(pid: pid)
            }
            return .failed(pid: pid, reason: "SIGKILL error: \(Self.errorString(errno))")
        }

        let forcedDeadline = Date().addingTimeInterval(1.0)
        while Date() < forcedDeadline {
            if !Self.isAlive(pid) {
                return .stoppedForcefully(pid: pid)
            }
            try? await Task.sleep(nanoseconds: 100_000_000)
        }

        return .failed(pid: pid, reason: "process remained alive after SIGKILL")
    }

    private static func isAlive(_ pid: Int32) -> Bool {
        if kill(pid, 0) == 0 {
            return true
        }
        return errno != ESRCH
    }

    private static func errorString(_ code: Int32) -> String {
        String(cString: strerror(code))
    }
}
