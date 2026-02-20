import Foundation

enum ProjectNameExtractor {
    static func extract(from path: String?) -> String? {
        guard let path, !path.isEmpty else {
            return nil
        }

        let normalizedPath = URL(fileURLWithPath: path).standardizedFileURL.path
        let homePath = URL(fileURLWithPath: NSHomeDirectory()).standardizedFileURL.path
        let homePrefix = homePath.hasSuffix("/") ? homePath : homePath + "/"

        if normalizedPath.hasPrefix(homePrefix) {
            let pathAfterUser = String(normalizedPath.dropFirst(homePrefix.count))
            if pathAfterUser.hasPrefix("Code/") {
                let pathAfterCode = String(pathAfterUser.dropFirst("Code/".count))
                if let codeAppName = firstPathComponent(in: pathAfterCode), !codeAppName.isEmpty {
                    return codeAppName
                }
            }

            if let userAppName = firstPathComponent(in: pathAfterUser), !userAppName.isEmpty {
                return userAppName
            }
        }

        let fallback = URL(fileURLWithPath: normalizedPath).lastPathComponent
        if fallback.isEmpty || fallback == "/" {
            return nil
        }
        return fallback
    }

    private static func firstPathComponent(in path: String) -> String? {
        path.split(separator: "/", omittingEmptySubsequences: true).first.map(String.init)
    }
}
