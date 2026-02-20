import Foundation

enum ServerInclusionFilter {
    static func isIncluded(
        processName: String,
        commandLine: String?,
        workingDirectory: String?
    ) -> Bool {
        let source = "\(processName) \(commandLine ?? "")".lowercased()

        if containsAny(source, terms: excludedTerms) {
            return false
        }

        if let workingDirectory {
            let lowercasedWorkingDirectory = workingDirectory.lowercased()
            if lowercasedWorkingDirectory.hasPrefix("/applications/") ||
                lowercasedWorkingDirectory.hasPrefix("/system/") ||
                lowercasedWorkingDirectory.hasPrefix("/library/") {
                return false
            }
        }

        return containsAny(source, terms: includedTerms) ||
            matchesAnyPattern(source, patterns: includedPatterns)
    }

    private static let includedTerms: [String] = [
        "next dev",
        "vite",
        "webpack-dev-server",
        "nuxt dev",
        "astro dev",
        "svelte-kit dev",
        "remix dev",
        "react-scripts start",
        "rails server",
        "rails s",
        "bin/dev",
    ]

    private static let includedPatterns: [String] = [
        #"\bnpm\b.*\b(run\s+)?dev\b"#,
        #"\bpnpm\b.*\b(run\s+)?dev\b"#,
        #"\byarn\b.*\b(run\s+)?dev\b"#,
        #"\bbun\b.*\bdev\b"#,
        #"\bbun\b.*\brun\b"#,
    ]

    private static let excludedTerms: [String] = [
        "language server",
        "languageserver",
        "typescript-language-server",
        "tsserver",
        "rust-analyzer",
        "jdtls",
        "clangd",
        "pyright",
        "solargraph",
        "eslint",
        "electron",
        "antigravity",
        "cursor",
        "codex",
        "jetbrains",
        "intellij",
        "idea",
        "vscode",
    ]

    private static func containsAny(_ source: String, terms: [String]) -> Bool {
        terms.contains { source.contains($0) }
    }

    private static func matchesAnyPattern(_ source: String, patterns: [String]) -> Bool {
        patterns.contains {
            source.range(of: $0, options: .regularExpression) != nil
        }
    }
}
