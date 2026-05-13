import Foundation

public struct Turn: Codable, Sendable, Equatable {
    public let turnNo: Int
    public let generatorModel: String
    public let evaluatorModel: String
    public let outputPath: String        // 상대경로: agents/output/<role>/<task-id>/turn-<n>.md
    public let verdict: EvaluatorVerdict
    public let durationMs: Int
    public let inputTokens: Int
    public let outputTokens: Int

    public init(
        turnNo: Int,
        generatorModel: String,
        evaluatorModel: String,
        outputPath: String,
        verdict: EvaluatorVerdict,
        durationMs: Int,
        inputTokens: Int,
        outputTokens: Int
    ) {
        self.turnNo = turnNo
        self.generatorModel = generatorModel
        self.evaluatorModel = evaluatorModel
        self.outputPath = outputPath
        self.verdict = verdict
        self.durationMs = durationMs
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
    }
}

public struct EvaluatorVerdict: Codable, Sendable, Equatable {
    public let met: Bool
    public let reason: String
    public let missing: [String]

    public init(met: Bool, reason: String, missing: [String] = []) {
        self.met = met
        self.reason = reason
        self.missing = missing
    }
}

public struct AgentTask: Identifiable, Codable, Sendable, Equatable {
    public let id: String
    public let noteId: String            // 태스크 정의 노트
    public let role: AgentRole
    public var status: AgentStatus
    public var goal: String?
    public var rubric: [String]?
    public var maxTurns: Int
    public var maxMinutes: Int
    public var currentTurn: Int
    public var startedAt: Date?
    public var finishedAt: Date?

    public init(
        id: String = ULID.generate(),
        noteId: String,
        role: AgentRole,
        status: AgentStatus = .queued,
        goal: String? = nil,
        rubric: [String]? = nil,
        maxTurns: Int = 20,
        maxMinutes: Int = 60,
        currentTurn: Int = 0,
        startedAt: Date? = nil,
        finishedAt: Date? = nil
    ) {
        self.id = id
        self.noteId = noteId
        self.role = role
        self.status = status
        self.goal = goal
        self.rubric = rubric
        self.maxTurns = maxTurns
        self.maxMinutes = maxMinutes
        self.currentTurn = currentTurn
        self.startedAt = startedAt
        self.finishedAt = finishedAt
    }
}
