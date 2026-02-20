import XCTest
@testable import LocalhostMonitor

final class ListeningServerDisplayNameTests: XCTestCase {
    func testDisplayNameUsesProjectUnderCodeDirectory() {
        let home = NSHomeDirectory()
        let server = ListeningServer(
            pid: 1,
            processName: "node",
            host: "localhost",
            port: 3000,
            commandLine: nil,
            workingDirectory: "\(home)/Code/my-app/packages/web",
            classification: nil
        )

        XCTAssertEqual(server.displayName, "node - my-app")
    }

    func testDisplayNameUsesFirstFolderUnderUserWhenNotInCodeDirectory() {
        let home = NSHomeDirectory()
        let server = ListeningServer(
            pid: 1,
            processName: "node",
            host: "localhost",
            port: 3000,
            commandLine: nil,
            workingDirectory: "\(home)/another-app/client",
            classification: nil
        )

        XCTAssertEqual(server.displayName, "node - another-app")
    }

    func testDisplayNameFallsBackToLastComponentOutsideUserDirectory() {
        let server = ListeningServer(
            pid: 1,
            processName: "node",
            host: "localhost",
            port: 3000,
            commandLine: nil,
            workingDirectory: "/tmp/some-app",
            classification: nil
        )

        XCTAssertEqual(server.displayName, "node - some-app")
    }

    func testDisplayNameFallsBackToProcessNameWithoutWorkingDirectory() {
        let server = ListeningServer(
            pid: 1,
            processName: "node",
            host: "localhost",
            port: 3000,
            commandLine: nil,
            workingDirectory: nil,
            classification: nil
        )

        XCTAssertEqual(server.displayName, "node")
    }

    func testProjectGroupNameUsesExtractedAppName() {
        let home = NSHomeDirectory()
        let server = ListeningServer(
            pid: 1,
            processName: "bun",
            host: "localhost",
            port: 3001,
            commandLine: nil,
            workingDirectory: "\(home)/Code/article-mill",
            classification: nil
        )

        XCTAssertEqual(server.projectGroupName, "article-mill")
    }
}
