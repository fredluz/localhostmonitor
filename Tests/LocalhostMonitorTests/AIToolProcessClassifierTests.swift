import XCTest
@testable import LocalhostMonitor

final class AIToolProcessClassifierTests: XCTestCase {
    func testClassifiesCodexMainExecutable() {
        let tool = AIToolProcessClassifier.classify(
            commandLine: "/Applications/Codex.app/Contents/MacOS/Codex"
        )

        XCTAssertEqual(tool, .codex)
    }

    func testClassifiesClaudeMainExecutable() {
        let tool = AIToolProcessClassifier.classify(
            commandLine: "/opt/homebrew/Caskroom/claude-code/2.1.45/claude --dangerously-skip-permissions"
        )

        XCTAssertEqual(tool, .claude)
    }

    func testExcludesCodexHelperRenderer() {
        let tool = AIToolProcessClassifier.classify(
            commandLine: "/Applications/Codex.app/Contents/Frameworks/Codex Helper (Renderer).app/Contents/MacOS/Codex Helper (Renderer) --type=renderer"
        )

        XCTAssertNil(tool)
    }

    func testClassifiesOpenCodeFromCommandToken() {
        let tool = AIToolProcessClassifier.classify(
            commandLine: "npx opencode@latest --project ."
        )

        XCTAssertEqual(tool, .opencode)
    }

    func testIgnoresGeminiBrowserProfilePathNoise() {
        let tool = AIToolProcessClassifier.classify(
            commandLine: "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome --user-data-dir=/Users/testuser/.gemini/browser-profile"
        )

        XCTAssertNil(tool)
    }

    func testProjectGroupNameUsesWorkingDirectory() {
        let home = NSHomeDirectory()
        let instance = AIToolInstance(
            pid: 12,
            tool: .claude,
            commandLine: "claude",
            executablePath: "/opt/homebrew/bin/claude",
            workingDirectory: "\(home)/Code/article-mill/web"
        )

        XCTAssertEqual(instance.projectGroupName, "article-mill")
    }
}
