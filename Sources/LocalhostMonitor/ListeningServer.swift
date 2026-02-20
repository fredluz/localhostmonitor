import Foundation

struct ListeningServer: Identifiable, Hashable {
    let pid: Int32
    let processName: String
    let host: String
    let port: Int
    let commandLine: String?
    let workingDirectory: String?
    let classification: String?

    var id: String {
        "\(pid)-\(host)-\(port)"
    }

    var displayName: String {
        guard let appName = ProjectNameExtractor.extract(from: workingDirectory) else {
            return processName
        }
        return "\(processName) - \(appName)"
    }

    var projectGroupName: String {
        ProjectNameExtractor.extract(from: workingDirectory) ?? processName
    }

    var browserURL: URL? {
        var components = URLComponents()
        components.scheme = "http"
        components.host = normalizedLocalhostHost
        components.port = port
        return components.url
    }

    var displayHost: String {
        normalizedLocalhostHost
    }

    private var normalizedLocalhostHost: String {
        let normalizedHost = Endpoint.normalizedHost(from: host)
        if normalizedHost == "*" ||
            normalizedHost == "localhost" ||
            normalizedHost == "0.0.0.0" ||
            normalizedHost == "::" ||
            normalizedHost == "::1" ||
            normalizedHost == "0:0:0:0:0:0:0:1" ||
            normalizedHost.hasPrefix("127.") {
            return "localhost"
        }
        return host
    }
}

struct Endpoint: Hashable {
    let host: String
    let port: Int

    var isLocalhostCandidate: Bool {
        let normalizedHost = Endpoint.normalizedHost(from: host)
        return normalizedHost == "*" ||
            normalizedHost == "localhost" ||
            normalizedHost == "0.0.0.0" ||
            normalizedHost == "::" ||
            normalizedHost == "::1" ||
            normalizedHost == "0:0:0:0:0:0:0:1" ||
            normalizedHost.hasPrefix("127.")
    }

    static func normalizedHost(from host: String) -> String {
        host.trimmingCharacters(in: CharacterSet(charactersIn: "[]")).lowercased()
    }

    static func parse(_ rawValue: String) -> Endpoint? {
        var value = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else {
            return nil
        }

        if value.hasPrefix("TCP ") {
            value.removeFirst(4)
        }

        if let listenSuffix = value.range(of: " (LISTEN)") {
            value.removeSubrange(listenSuffix)
        }

        if let outgoingRange = value.range(of: "->") {
            value = String(value[..<outgoingRange.lowerBound])
        }

        if value.hasPrefix("[") {
            guard let closingBracket = value.firstIndex(of: "]") else {
                return nil
            }

            let hostStart = value.index(after: value.startIndex)
            let host = String(value[hostStart..<closingBracket])
            let portStart = value.index(after: closingBracket)

            guard portStart < value.endIndex, value[portStart] == ":" else {
                return nil
            }

            let numericPort = String(value[value.index(after: portStart)...])
            guard let port = Int(numericPort) else {
                return nil
            }
            return Endpoint(host: host, port: port)
        }

        guard let separator = value.lastIndex(of: ":") else {
            return nil
        }

        let host = String(value[..<separator])
        let portText = String(value[value.index(after: separator)...])
        guard let port = Int(portText) else {
            return nil
        }

        return Endpoint(host: host, port: port)
    }
}
