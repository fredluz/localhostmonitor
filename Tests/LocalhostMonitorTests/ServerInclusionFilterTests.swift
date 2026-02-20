import XCTest
@testable import LocalhostMonitor

final class ServerInclusionFilterTests: XCTestCase {
    func testIncludesNpmRunDev() {
        XCTAssertTrue(
            ServerInclusionFilter.isIncluded(
                processName: "node",
                commandLine: "/opt/homebrew/bin/npm run dev",
                workingDirectory: "/Users/testuser/Code/my-app"
            )
        )
    }

    func testIncludesPnpmDev() {
        XCTAssertTrue(
            ServerInclusionFilter.isIncluded(
                processName: "node",
                commandLine: "/opt/homebrew/bin/pnpm dev",
                workingDirectory: "/Users/testuser/Code/another-app"
            )
        )
    }

    func testIncludesBunDev() {
        XCTAssertTrue(
            ServerInclusionFilter.isIncluded(
                processName: "bun",
                commandLine: "/opt/homebrew/bin/bun run dev",
                workingDirectory: "/Users/testuser/Code/bun-app"
            )
        )
    }

    func testIncludesBunRunScriptWithFlags() {
        XCTAssertTrue(
            ServerInclusionFilter.isIncluded(
                processName: "bun",
                commandLine: "bun --env-file=.env run dashboard/server.ts",
                workingDirectory: "/Users/testuser/Code/article-mill"
            )
        )
    }

    func testExcludesElectronNoise() {
        XCTAssertFalse(
            ServerInclusionFilter.isIncluded(
                processName: "Electron",
                commandLine: "/Applications/Codex.app/Contents/Frameworks/Codex Helper (Renderer)",
                workingDirectory: "/Applications/Codex.app"
            )
        )
    }

    func testExcludesLanguageServerNoise() {
        XCTAssertFalse(
            ServerInclusionFilter.isIncluded(
                processName: "node",
                commandLine: "typescript-language-server --stdio",
                workingDirectory: "/Users/testuser/Code/project"
            )
        )
    }

    func testExcludesCommandsWithoutDevServerIndicators() {
        XCTAssertFalse(
            ServerInclusionFilter.isIncluded(
                processName: "node",
                commandLine: "node some-script.js",
                workingDirectory: "/Users/testuser/Code/project"
            )
        )
    }
}
