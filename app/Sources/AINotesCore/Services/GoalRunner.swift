import Foundation

/// Claude Code `/goal` (2026-05-11) 의 자체 구현.
/// Generator(Sonnet) ↔ Evaluator(Haiku) 루프로 goal 충족까지 반복.
public actor GoalRunner {
    public struct ModelSpec: Sendable {
        public let generator: String
        public let evaluator: String
        public init(generator: String = "claude-sonnet-4-6",
                    evaluator: String = "claude-haiku-4-5") {
            self.generator = generator
            self.evaluator = evaluator
        }
    }

    public struct RunResult: Sendable {
        public let success: Bool
        public let finalOutput: String
        public let turns: [Turn]
        public let stopReason: StopReason
    }

    public enum StopReason: String, Sendable {
        case goalMet
        case maxTurnsReached
        case maxMinutesReached
        case generatorError
        case evaluatorError
    }

    private let client: ClaudeClient
    private let vault: VaultStore
    private let models: ModelSpec

    public init(client: ClaudeClient, vault: VaultStore, models: ModelSpec = .init()) {
        self.client = client
        self.vault = vault
        self.models = models
    }

    /// 실제 generator/evaluator 시스템 프롬프트는 호출자가 주입.
    /// 캐시 친화: systemBlocks 의 첫 블록(=고정 인격)이 자동 캐시 처리됨.
    public func run(
        task: AgentTask,
        generatorSystemBlocks: [String],
        evaluatorSystemBlocks: [String],
        initialUserPrompt: String
    ) async -> RunResult {
        let start = Date()
        var turns: [Turn] = []
        var lastOutput = ""
        var feedback = ""

        for turnNo in 0..<task.maxTurns {
            if Date().timeIntervalSince(start) > Double(task.maxMinutes) * 60 {
                return RunResult(success: false, finalOutput: lastOutput,
                                 turns: turns, stopReason: .maxMinutesReached)
            }

            let userMsg: String
            if turnNo == 0 {
                userMsg = initialUserPrompt
            } else {
                userMsg = """
                이전 산출물:
                \(lastOutput)

                Evaluator 가 미충족이라고 판단한 항목:
                \(feedback)

                위를 보완해서 다시 작성해주세요.
                """
            }

            let turnStart = Date()
            let genResp: ClaudeClient.Response
            do {
                genResp = try await client.generate(
                    model: models.generator,
                    systemBlocks: generatorSystemBlocks,
                    messages: [.init(role: "user", content: userMsg)],
                    maxTokens: 8000,
                    temperature: 0.2
                )
            } catch {
                return RunResult(success: false, finalOutput: lastOutput,
                                 turns: turns, stopReason: .generatorError)
            }
            lastOutput = genResp.text

            // 매 턴 산출물 영속화
            let outRel = "agents/output/\(task.role.rawValue)/\(task.id)/turn-\(turnNo).md"
            await persistTurn(relativePath: outRel, content: genResp.text)

            // 평가
            let verdict: EvaluatorVerdict
            do {
                verdict = try await evaluate(
                    goal: task.goal ?? "",
                    rubric: task.rubric,
                    output: genResp.text,
                    evaluatorSystemBlocks: evaluatorSystemBlocks
                )
            } catch {
                return RunResult(success: false, finalOutput: lastOutput,
                                 turns: turns, stopReason: .evaluatorError)
            }

            let durationMs = Int(Date().timeIntervalSince(turnStart) * 1000)
            turns.append(Turn(
                turnNo: turnNo,
                generatorModel: models.generator,
                evaluatorModel: models.evaluator,
                outputPath: outRel,
                verdict: verdict,
                durationMs: durationMs,
                inputTokens: genResp.inputTokens,
                outputTokens: genResp.outputTokens
            ))

            if verdict.met {
                return RunResult(success: true, finalOutput: lastOutput,
                                 turns: turns, stopReason: .goalMet)
            }
            feedback = verdict.missing.isEmpty ? verdict.reason
                                               : verdict.missing.joined(separator: "\n- ")
        }
        return RunResult(success: false, finalOutput: lastOutput,
                         turns: turns, stopReason: .maxTurnsReached)
    }

    // MARK: - 내부

    private func evaluate(
        goal: String,
        rubric: [String]?,
        output: String,
        evaluatorSystemBlocks: [String]
    ) async throws -> EvaluatorVerdict {
        var prompt = "GOAL:\n\(goal)\n\n"
        if let r = rubric, !r.isEmpty {
            prompt += "RUBRIC (모두 충족해야 함):\n"
            for item in r { prompt += "- \(item)\n" }
            prompt += "\n"
        }
        prompt += "LATEST OUTPUT:\n\(output)\n\n응답은 JSON 만."

        let resp = try await client.generate(
            model: models.evaluator,
            systemBlocks: evaluatorSystemBlocks,
            messages: [.init(role: "user", content: prompt)],
            maxTokens: 500,
            temperature: 0.0
        )
        return try parseVerdict(resp.text)
    }

    private func parseVerdict(_ text: String) throws -> EvaluatorVerdict {
        // 모델이 코드펜스로 감쌀 수 있으니 첫 { ... } 추출
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let start = trimmed.firstIndex(of: "{"),
              let end = trimmed.lastIndex(of: "}") else {
            throw VaultError.apiError("evaluator returned non-JSON: \(trimmed.prefix(120))")
        }
        let jsonStr = String(trimmed[start...end])
        guard let data = jsonStr.data(using: .utf8) else {
            throw VaultError.apiError("evaluator JSON encoding failed")
        }
        let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
        return EvaluatorVerdict(
            met: obj["met"] as? Bool ?? false,
            reason: obj["reason"] as? String ?? "",
            missing: obj["missing"] as? [String] ?? []
        )
    }

    private func persistTurn(relativePath: String, content: String) async {
        let url = await vault.rootURL.appendingPathComponent(relativePath)
        try? FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try? content.write(to: url, atomically: true, encoding: .utf8)
    }
}
