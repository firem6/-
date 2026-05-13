import SwiftUI
import AINotesCore

struct SidebarView: View {
    @EnvironmentObject var app: AppState

    var body: some View {
        List(selection: Binding(
            get: { app.selectedID },
            set: { newVal in
                if let id = newVal { Task { await app.select(id: id) } }
            }
        )) {
            Section(header: Text(app.vaultURL?.lastPathComponent ?? "No Vault")) {
                ForEach(app.notes) { n in
                    NavigationLink(value: n.id) {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Image(systemName: icon(for: n.type))
                                    .foregroundStyle(.secondary)
                                Text(n.title).lineLimit(1)
                                if let st = n.agentStatus {
                                    Spacer()
                                    AgentBadge(status: st)
                                }
                            }
                            Text(n.updatedAt, style: .relative)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .listStyle(.sidebar)
    }

    private func icon(for type: NoteType) -> String {
        switch type {
        case .note: return "doc.text"
        case .task: return "checkmark.circle"
        case .output: return "sparkles"
        case .checkpoint: return "flag"
        }
    }
}

struct AgentBadge: View {
    let status: AgentStatus
    var body: some View {
        Text(status.rawValue)
            .font(.caption2)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.2))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }
    private var color: Color {
        switch status {
        case .queued: return .secondary
        case .running: return .blue
        case .done: return .green
        case .failed: return .red
        }
    }
}
