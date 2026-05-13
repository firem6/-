import SwiftUI
import AINotesCore

struct NoteEditorView: View {
    @EnvironmentObject var app: AppState

    var body: some View {
        if app.editing != nil {
            editor
        } else {
            ContentUnavailableView(
                "노트를 선택하세요",
                systemImage: "doc.text",
                description: Text("⌘N 으로 새 노트 만들기")
            )
        }
    }

    private var editor: some View {
        VStack(alignment: .leading, spacing: 0) {
            TextField("Title", text: Binding(
                get: { app.editing?.title ?? "" },
                set: { app.editing?.title = $0 }
            ))
            .textFieldStyle(.plain)
            .font(.title2.bold())
            .padding(.horizontal)
            .padding(.top, 12)

            Divider().padding(.top, 8)

            TextEditor(text: Binding(
                get: { app.editing?.body ?? "" },
                set: { app.editing?.body = $0 }
            ))
            .font(.body.monospaced())
            .scrollContentBackground(.hidden)
            .padding(.horizontal, 8)

            HStack {
                if let agent = app.editing?.agent {
                    Label("\(agent.role.rawValue) · \(agent.status.rawValue)",
                          systemImage: "sparkles")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Save") {
                    Task { await app.saveEditing() }
                }
                .keyboardShortcut("s", modifiers: .command)
            }
            .padding(8)
            .background(.bar)
        }
    }
}
