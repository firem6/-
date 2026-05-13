import SwiftUI
import AINotesCore

struct AgentPanelView: View {
    @EnvironmentObject var app: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Agent").font(.headline)
            Divider()

            if let note = app.editing {
                AgentEditor(note: Binding(
                    get: { note },
                    set: { app.editing = $0 }
                ))
                Button {
                    Task { await app.saveEditing(); await app.runGoal() }
                } label: {
                    Label("Run Goal", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(note.agent?.goal?.isEmpty ?? true)
            } else {
                Text("노트를 선택하세요").foregroundStyle(.secondary)
            }

            Spacer()
            TurnsLog(result: app.lastRunResult)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct AgentEditor: View {
    @Binding var note: Note

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("Role", selection: roleBinding) {
                ForEach(AgentRole.allCases, id: \.self) { r in
                    Text(r.rawValue).tag(Optional(r))
                }
            }
            TextField("Goal (완료 조건)", text: goalBinding, axis: .vertical)
                .lineLimit(2...4)
            Stepper("Max turns: \(note.agent?.maxTurns ?? 20)",
                    value: turnsBinding, in: 1...100)
        }
    }

    private var roleBinding: Binding<AgentRole?> {
        Binding(
            get: { note.agent?.role },
            set: { newRole in
                guard let r = newRole else { return }
                if note.agent == nil {
                    note.agent = AgentMeta(role: r)
                } else {
                    note.agent?.role = r
                }
            }
        )
    }

    private var goalBinding: Binding<String> {
        Binding(
            get: { note.agent?.goal ?? "" },
            set: { v in
                if note.agent == nil { note.agent = AgentMeta(role: .coder) }
                note.agent?.goal = v
            }
        )
    }

    private var turnsBinding: Binding<Int> {
        Binding(
            get: { note.agent?.maxTurns ?? 20 },
            set: { v in
                if note.agent == nil { note.agent = AgentMeta(role: .coder) }
                note.agent?.maxTurns = v
            }
        )
    }
}

extension AgentRole: CaseIterable {
    public static var allCases: [AgentRole] {
        [.planner, .researcher, .coder, .reviewer]
    }
}

private struct TurnsLog: View {
    let result: GoalRunner.RunResult?
    var body: some View {
        if let r = result {
            VStack(alignment: .leading, spacing: 4) {
                Text("Turns (\(r.turns.count)) · \(r.stopReason.rawValue)")
                    .font(.caption.bold())
                ForEach(r.turns, id: \.turnNo) { t in
                    HStack {
                        Image(systemName: t.verdict.met ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(t.verdict.met ? .green : .secondary)
                        Text("#\(t.turnNo)").monospacedDigit()
                        Text(t.verdict.reason).lineLimit(1).font(.caption)
                    }
                }
            }
        } else {
            EmptyView()
        }
    }
}
