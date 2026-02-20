import Foundation

enum AITool: String, CaseIterable, Hashable {
    case codex
    case claude
    case gemini
    case opencode

    var displayName: String {
        switch self {
        case .codex:
            return "Codex"
        case .claude:
            return "Claude"
        case .gemini:
            return "Gemini"
        case .opencode:
            return "OpenCode"
        }
    }
}

struct AIToolInstance: Identifiable, Hashable {
    let pid: Int32
    let tool: AITool
    let commandLine: String
    let executablePath: String?
    let workingDirectory: String?

    var id: String {
        "\(tool.rawValue)-\(pid)"
    }

    var runningFrom: String {
        if let workingDirectory, !workingDirectory.isEmpty {
            return workingDirectory
        }

        if let executablePath, !executablePath.isEmpty {
            return URL(fileURLWithPath: executablePath).deletingLastPathComponent().path
        }

        return "Unknown"
    }

    var projectGroupName: String {
        ProjectNameExtractor.extract(from: workingDirectory) ??
            ProjectNameExtractor.extract(from: runningFrom) ??
            tool.displayName
    }
}

enum AIToolProcessClassifier {
    static func classify(commandLine: String) -> AITool? {
        let source = commandLine.lowercased()

        if containsAny(source, fragments: fallbackExclusions) {
            return nil
        }

        if containsToolExecutableOrToken(source, tool: "codex") {
            return .codex
        }
        if containsToolExecutableOrToken(source, tool: "claude") {
            return .claude
        }
        if containsToolExecutableOrToken(source, tool: "gemini") {
            return .gemini
        }
        if containsToolExecutableOrToken(source, tool: "opencode") {
            return .opencode
        }

        return nil
    }

    private static let fallbackExclusions: [String] = [
        "helper.app",
        " helper ",
        "crashpad",
        "chrome-native-host",
        "--type=",
        "renderer",
        "gpu-process",
    ]

    private static func containsAny(_ source: String, fragments: [String]) -> Bool {
        fragments.contains { source.contains($0) }
    }

    private static func containsToolExecutableOrToken(_ source: String, tool: String) -> Bool {
        if source.range(
            of: "/\(NSRegularExpression.escapedPattern(for: tool))(\\s|$)",
            options: .regularExpression
        ) != nil {
            return true
        }
        return containsCommandToken(source, token: tool)
    }

    private static func containsCommandToken(_ source: String, token: String) -> Bool {
        let escaped = NSRegularExpression.escapedPattern(for: token)
        let pattern = "(^|\\s)\(escaped)([\\s@]|$)"
        return source.range(
            of: pattern,
            options: .regularExpression
        ) != nil
    }
}
