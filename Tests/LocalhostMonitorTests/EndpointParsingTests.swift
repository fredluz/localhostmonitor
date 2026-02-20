import XCTest
@testable import LocalhostMonitor

final class EndpointParsingTests: XCTestCase {
    func testParsesIPv4Endpoint() throws {
        let endpoint = try XCTUnwrap(Endpoint.parse("127.0.0.1:3000"))
        XCTAssertEqual(endpoint.host, "127.0.0.1")
        XCTAssertEqual(endpoint.port, 3000)
    }

    func testParsesIPv6Endpoint() throws {
        let endpoint = try XCTUnwrap(Endpoint.parse("[::1]:8080"))
        XCTAssertEqual(endpoint.host, "::1")
        XCTAssertEqual(endpoint.port, 8080)
    }

    func testParsesWildcardEndpoint() throws {
        let endpoint = try XCTUnwrap(Endpoint.parse("*:5173"))
        XCTAssertEqual(endpoint.host, "*")
        XCTAssertEqual(endpoint.port, 5173)
    }

    func testDetectsLocalhostCandidates() {
        XCTAssertTrue(Endpoint(host: "localhost", port: 3000).isLocalhostCandidate)
        XCTAssertTrue(Endpoint(host: "127.0.0.1", port: 3000).isLocalhostCandidate)
        XCTAssertTrue(Endpoint(host: "::1", port: 3000).isLocalhostCandidate)
        XCTAssertTrue(Endpoint(host: "0.0.0.0", port: 3000).isLocalhostCandidate)
        XCTAssertFalse(Endpoint(host: "10.0.0.5", port: 3000).isLocalhostCandidate)
    }

    func testBrowserURLUsesLocalhostForWildcardHosts() throws {
        let server = ListeningServer(
            pid: 10,
            processName: "node",
            host: "*",
            port: 5173,
            commandLine: nil,
            workingDirectory: nil,
            classification: nil
        )

        let url = try XCTUnwrap(server.browserURL)
        XCTAssertEqual(url.absoluteString, "http://localhost:5173")
    }

    func testBrowserURLUsesLocalhostForIPv6Loopback() throws {
        let server = ListeningServer(
            pid: 10,
            processName: "node",
            host: "::1",
            port: 3000,
            commandLine: nil,
            workingDirectory: nil,
            classification: nil
        )

        let url = try XCTUnwrap(server.browserURL)
        XCTAssertEqual(url.absoluteString, "http://localhost:3000")
    }
}
