import SwiftUI
import AINotesCore

struct ContentView: View {
    @EnvironmentObject var app: AppState

    var body: some View {
        NavigationSplitView {
            SidebarView()
                .navigationSplitViewColumnWidth(min: 220, ideal: 260)
        } content: {
            NoteEditorView()
                .navigationSplitViewColumnWidth(min: 400, ideal: 600)
        } detail: {
            AgentPanelView()
                .navigationSplitViewColumnWidth(min: 280, ideal: 340)
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    Task { await app.createNote() }
                } label: {
                    Label("New", systemImage: "square.and.pencil")
                }
            }
            ToolbarItem(placement: .status) {
                Text(app.statusMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
