import Foundation
import XCTest

final class PrivacyGuardTests: XCTestCase {
    func testNoLoggingOrScreenshotAPIsInSource() throws {
        let sourceRoot = projectRoot
            .appendingPathComponent("Sources")
            .path

        let fileManager = FileManager.default
        let enumerator = fileManager.enumerator(atPath: sourceRoot)
        var violations: [String] = []

        while let relativePath = enumerator?.nextObject() as? String {
            guard relativePath.hasSuffix(".swift") else {
                continue
            }

            let absolutePath = (sourceRoot as NSString).appendingPathComponent(relativePath)
            let contents = try String(contentsOfFile: absolutePath, encoding: .utf8)

            for token in disallowedTokens where contents.contains(token) {
                violations.append("\(relativePath): \(token)")
            }
        }

        XCTAssertTrue(
            violations.isEmpty,
            "Disallowed logging/screenshot APIs found:\n\(violations.joined(separator: "\n"))"
        )
    }

    private var projectRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // LocalhostMonitorTests
            .deletingLastPathComponent() // Tests
            .deletingLastPathComponent() // project root
    }

    private let disallowedTokens = [
        "print(",
        "NSLog(",
        "os_log(",
        "Logger(",
        "CGWindowListCreateImage",
        "SCScreenshotManager",
        "ScreenCaptureKit",
    ]
}
