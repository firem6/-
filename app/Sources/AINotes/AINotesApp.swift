import SwiftUI
import AINotesCore

@main
struct AINotesApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .frame(minWidth: 1000, minHeight: 600)
                .task { await appState.openLastOrPickVault() }
        }
        .commands {
            CommandGroup(after: .newItem) {
                Button("New Note") {
                    Task { await appState.createNote() }
                }
                .keyboardShortcut("n", modifiers: .command)
            }
            CommandGroup(after: .appInfo) {
                Button("Open Vault…") {
                    Task { await appState.pickAndOpenVault() }
                }
                .keyboardShortcut("o", modifiers: .command)
            }
        }
    }
}
