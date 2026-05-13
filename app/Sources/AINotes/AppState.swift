import Foundation
import SwiftUI
import AppKit
import AINotesCore

@MainActor
final class AppState: ObservableObject {
    @Published var vaultURL: URL?
    @Published var notes: [NoteSummary] = []
    @Published var selectedID: String?
    @Published var editing: Note?
    @Published var statusMessage: String = "Ready"
    @Published var lastRunResult: GoalRunner.RunResult?

    private var store: VaultStore?
    private let lastVaultDefaultsKey = "AINotes.lastVaultPath"

    func openLastOrPickVault() async {
        if let path = UserDefaults.standard.string(forKey: lastVaultDefaultsKey) {
            let url = URL(fileURLWithPath: path)
            if FileManager.default.fileExists(atPath: url.path) {
                await openVault(at: url)
                return
            }
        }
        await pickAndOpenVault()
    }

    func pickAndOpenVault() async {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.title = "AIVault 폴더 선택"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        await openVault(at: url)
    }

    func openVault(at url: URL) async {
        do {
            let s = try VaultStore(rootURL: url)
            self.store = s
            self.vaultURL = url
            UserDefaults.standard.set(url.path, forKey: lastVaultDefaultsKey)
            await refreshList()
            statusMessage = "Opened \(url.lastPathComponent)"
        } catch {
            statusMessage = "Open failed: \(error)"
        }
    }

    func refreshList() async {
        guard let store else { return }
        do {
            notes = try await store.list()
        } catch {
            statusMessage = "List failed: \(error)"
        }
    }

    func createNote() async {
        guard let store else { return }
        let note = Note(title: "Untitled", body: "# 새 노트\n\n")
        do {
            try await store.upsert(note)
            await refreshList()
            await select(id: note.id)
        } catch {
            statusMessage = "Create failed: \(error)"
        }
    }

    func select(id: String) async {
        guard let store else { return }
        selectedID = id
        do {
            editing = try await store.get(id: id)
        } catch {
            statusMessage = "Open note failed: \(error)"
        }
    }

    func saveEditing() async {
        guard let store, var note = editing else { return }
        note.updatedAt = Date()
        editing = note                          // updatedAt 을 UI 상태에 즉시 반영
        do {
            try await store.upsert(note)
            await refreshList()
            statusMessage = "Saved"
        } catch {
            statusMessage = "Save failed: \(error)"
        }
    }

    // MARK: - Agent dispatch (Goal Runner)

    func runGoal() async {
        guard let note = editing, let agent = note.agent, let goal = agent.goal,
              let store, let vault = vaultURL else {
            statusMessage = "현재 노트에 agent.goal 이 없음"
            return
        }
        guard let apiKey = readAPIKey() else {
            statusMessage = "API 키 없음 (~/.aivault-key 또는 ANTHROPIC_API_KEY)"
            return
        }
        statusMessage = "Goal 실행 중…"

        let client = ClaudeClient(config: .init(apiKey: apiKey))
        let runner = GoalRunner(client: client, vault: store)

        let task = AgentTask(
            noteId: note.id,
            role: agent.role,
            status: .running,
            goal: goal,
            rubric: agent.rubric,
            maxTurns: agent.maxTurns ?? 20,
            currentTurn: 0
        )

        let genSystem = loadSystemPrompt(for: agent.role, vault: vault)
        let evalSystem = loadSystemPrompt(for: .evaluator, vault: vault)
        let initial = "다음 태스크를 수행하세요:\n\n제목: \(note.title)\n\n본문:\n\(note.body)"

        let result = await runner.run(
            task: task,
            generatorSystemBlocks: [genSystem],
            evaluatorSystemBlocks: [evalSystem],
            initialUserPrompt: initial
        )
        self.lastRunResult = result
        statusMessage = "Goal: \(result.stopReason.rawValue), turns=\(result.turns.count)"
    }

    private func readAPIKey() -> String? {
        if let k = ProcessInfo.processInfo.environment["ANTHROPIC_API_KEY"], !k.isEmpty {
            return k
        }
        let home = FileManager.default.homeDirectoryForCurrentUser
        let url = home.appendingPathComponent(".aivault-key")
        guard let data = try? Data(contentsOf: url),
              let key = String(data: data, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines),
              !key.isEmpty
        else { return nil }
        return key
    }

    private func loadSystemPrompt(for role: AgentRole, vault: URL) -> String {
        // 우선순위: vault/.aivault/prompts/<role>.md → 앱 번들 fallback → 인라인
        let path = vault
            .appendingPathComponent(".aivault/prompts/\(role.rawValue).md")
        if let s = try? String(contentsOf: path, encoding: .utf8) {
            return s
        }
        return inlinePrompt(for: role)
    }

    private func inlinePrompt(for role: AgentRole) -> String {
        switch role {
        case .evaluator:
            return """
            당신은 Evaluator. goal 충족 여부를 JSON 으로만 응답.
            {"met": bool, "reason": "한 줄", "missing": ["..."]}
            """
        default:
            return """
            당신은 \(role.rawValue). vault 컨벤션을 따라 명확하고 간결한
            마크다운으로 응답하세요. 검증 가능한 결론을 우선시.
            """
        }
    }
}
