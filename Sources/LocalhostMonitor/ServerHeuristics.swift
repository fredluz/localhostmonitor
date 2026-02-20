import Foundation

enum ServerHeuristics {
    static func classify(processName: String, commandLine: String?) -> String? {
        let source = "\(processName) \(commandLine ?? "")".lowercased()

        if source.contains("next dev") || source.contains("next start") {
            return "Next.js"
        }
        if source.contains("vite") {
            return "Vite"
        }
        if source.contains("webpack-dev-server") {
            return "Webpack"
        }
        if source.contains("npm ") || source.contains("pnpm ") || source.contains("yarn ") || source.contains("node ") || source.contains("bun ") {
            return "Node"
        }
        if source.contains("uvicorn") || source.contains("gunicorn") || source.contains("fastapi") || source.contains("flask") || source.contains("django") || source.contains("python ") {
            return "Python"
        }
        if source.contains("rails ") || source.contains("puma") || source.contains("rackup") {
            return "Ruby/Rails"
        }
        if source.contains("go run") || source.contains("air ") {
            return "Go"
        }
        if source.contains("cargo run") || source.contains("actix") || source.contains("axum") || source.contains("rocket") {
            return "Rust"
        }
        if source.contains("php ") || source.contains("artisan serve") {
            return "PHP"
        }
        if source.contains("java ") || source.contains("spring") {
            return "Java"
        }

        return nil
    }
}
