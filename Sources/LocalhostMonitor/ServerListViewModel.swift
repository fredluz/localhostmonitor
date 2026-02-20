import AppKit
import Foundation

@MainActor
final class ServerListViewModel: ObservableObject {
    @Published private(set) var servers: [ListeningServer] = []
    @Published private(set) var aiToolInstances: [AIToolInstance] = []
    @Published private(set) var isRefreshing = false
    @Published var statusMessage: String?

    private let discoveryService = LocalServerDiscoveryService()
    private let aiToolDiscoveryService = AIToolDiscoveryService()
    private let processControlService = ProcessControlService()
    private var aiWatchTask: Task<Void, Never>?

    func refresh() {
        guard !isRefreshing else {
            return
        }

        isRefreshing = true
        statusMessage = nil

        Task {
            do {
                let discoveredServers = try await discoveryService.discoverLocalServers()

                servers = discoveredServers
                statusMessage = nil
            } catch {
                statusMessage = "Refresh failed: \(error.localizedDescription)"
            }

            isRefreshing = false
        }
    }

    func startAIMonitoringIfNeeded() {
        guard aiWatchTask == nil else {
            return
        }

        aiWatchTask = Task { [weak self] in
            guard let self else {
                return
            }

            while !Task.isCancelled {
                await self.refreshAIToolsSilently()
                try? await Task.sleep(nanoseconds: 2_000_000_000)
            }
        }
    }

    func openInBrowser(_ server: ListeningServer) {
        guard let url = server.browserURL else {
            statusMessage = "Could not build URL for \(server.host):\(server.port)."
            return
        }

        let opened = NSWorkspace.shared.open(url)
        if !opened {
            statusMessage = "Could not open \(url.absoluteString)."
        }
    }

    func kill(_ server: ListeningServer) {
        statusMessage = "Stopping pid \(server.pid)..."

        Task {
            let result = await processControlService.stop(pid: server.pid)
            statusMessage = result.userFacingMessage
            refresh()
        }
    }

    func kill(_ instance: AIToolInstance) {
        statusMessage = "Stopping \(instance.tool.displayName) pid \(instance.pid)..."

        Task {
            let result = await processControlService.stop(pid: instance.pid)
            statusMessage = result.userFacingMessage
            await refreshAIToolsSilently()
        }
    }

    private func refreshAIToolsSilently() async {
        do {
            let discoveredToolInstances = try await aiToolDiscoveryService.discoverInstances()
            if discoveredToolInstances != aiToolInstances {
                aiToolInstances = discoveredToolInstances
            }
        } catch {
            // Keep background monitoring best-effort and non-blocking.
        }
    }

    deinit {
        aiWatchTask?.cancel()
    }
}
