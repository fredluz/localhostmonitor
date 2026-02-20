import AppKit
import SwiftUI

struct MenuContentView: View {
    @ObservedObject var viewModel: ServerListViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            content
        }
        .padding(14)
        .frame(width: 700, height: 820)
        .onAppear {
            viewModel.startAIMonitoringIfNeeded()
            if viewModel.servers.isEmpty {
                viewModel.refresh()
            }
        }
    }

    private var content: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                Text("Project Processes")
                    .font(.subheadline.weight(.semibold))

                if groupedProcessGroups.isEmpty {
                    Text("No localhost servers or AI processes found.")
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 4)
                } else {
                    ForEach(groupedProcessGroups) { group in
                        Text("\(group.name) (\(group.items.count))")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.top, 4)

                        ForEach(group.items) { item in
                            switch item {
                            case .server(let server):
                                ServerRow(
                                    server: server,
                                    openAction: { viewModel.openInBrowser(server) },
                                    killAction: { viewModel.kill(server) }
                                )
                            case .ai(let instance):
                                AIToolInstanceRow(
                                    instance: instance,
                                    killAction: { viewModel.kill(instance) }
                                )
                            }
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var groupedProcessGroups: [ProcessGroup] {
        let combinedItems: [ProcessListItem] = viewModel.servers.map(ProcessListItem.server) +
            viewModel.aiToolInstances.map(ProcessListItem.ai)

        let groupedDictionary = Dictionary(grouping: combinedItems) { item in
            item.projectGroupName
        }

        return groupedDictionary
            .map { groupName, items in
                ProcessGroup(
                    name: groupName,
                    items: items.sorted { lhs, rhs in
                        if lhs.sortPriority != rhs.sortPriority {
                            return lhs.sortPriority < rhs.sortPriority
                        }
                        if lhs.primarySortText != rhs.primarySortText {
                            return lhs.primarySortText.localizedCaseInsensitiveCompare(rhs.primarySortText) == .orderedAscending
                        }
                        if lhs.secondarySortNumber != rhs.secondarySortNumber {
                            return lhs.secondarySortNumber < rhs.secondarySortNumber
                        }
                        return lhs.pid < rhs.pid
                    }
                )
            }
            .sorted { lhs, rhs in
                if lhs.hasLocalhostServer != rhs.hasLocalhostServer {
                    return lhs.hasLocalhostServer && !rhs.hasLocalhostServer
                }
                return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
            }
    }

    private var header: some View {
        HStack {
            Text("Localhost Monitor")
                .font(.headline)

            Spacer()

            if viewModel.isRefreshing {
                ProgressView()
                    .controlSize(.small)
            }

            Button("Refresh") {
                viewModel.refresh()
            }
            .disabled(viewModel.isRefreshing)

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
        }
    }
}

private struct ProcessGroup: Identifiable {
    let name: String
    let items: [ProcessListItem]

    var id: String { name }

    var hasLocalhostServer: Bool {
        items.contains { item in
            if case .server = item {
                return true
            }
            return false
        }
    }
}

private enum ProcessListItem: Identifiable {
    case server(ListeningServer)
    case ai(AIToolInstance)

    var id: String {
        switch self {
        case .server(let server):
            return "server-\(server.id)"
        case .ai(let instance):
            return "ai-\(instance.id)"
        }
    }

    var projectGroupName: String {
        switch self {
        case .server(let server):
            return server.projectGroupName
        case .ai(let instance):
            return instance.projectGroupName
        }
    }

    var sortPriority: Int {
        switch self {
        case .server:
            return 0
        case .ai:
            return 1
        }
    }

    var primarySortText: String {
        switch self {
        case .server(let server):
            return server.processName
        case .ai(let instance):
            return instance.tool.displayName
        }
    }

    var secondarySortNumber: Int {
        switch self {
        case .server(let server):
            return server.port
        case .ai:
            return Int.max
        }
    }

    var pid: Int32 {
        switch self {
        case .server(let server):
            return server.pid
        case .ai(let instance):
            return instance.pid
        }
    }
}

private struct ServerRow: View {
    let server: ListeningServer
    let openAction: () -> Void
    let killAction: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(server.displayName)
                    .font(.system(size: 13, weight: .semibold))

                Spacer()

                Text(":\(server.port)")
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 8) {
                Text(server.displayHost)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text("pid \(server.pid)")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if let classification = server.classification {
                    Text(classification)
                        .font(.caption2)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Color.accentColor.opacity(0.16))
                        .clipShape(Capsule())
                }
            }

            if let commandLine = server.commandLine, !commandLine.isEmpty {
                Text(commandLine)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            if let workingDirectory = server.workingDirectory {
                Text(workingDirectory)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            HStack(spacing: 8) {
                Button("Open in Browser", action: openAction)
                    .buttonStyle(.borderedProminent)

                Button("Kill", role: .destructive, action: killAction)
                    .buttonStyle(.bordered)
            }
        }
        .padding(10)
        .background(
            Color(NSColor.quaternaryLabelColor).opacity(0.12),
            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
        )
    }
}

private struct AIToolInstanceRow: View {
    let instance: AIToolInstance
    let killAction: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(instance.tool.displayName)
                    .font(.system(size: 13, weight: .semibold))

                Spacer()

                Text("pid \(instance.pid)")
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundStyle(.secondary)
            }

            Text("From: \(instance.runningFrom)")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)

            if let executablePath = instance.executablePath {
                Text("Executable: \(executablePath)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Text(instance.commandLine)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)

            HStack(spacing: 8) {
                Button("Kill", role: .destructive, action: killAction)
                    .buttonStyle(.bordered)
            }
        }
        .padding(10)
        .background(
            Color(NSColor.quaternaryLabelColor).opacity(0.12),
            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
        )
    }
}
