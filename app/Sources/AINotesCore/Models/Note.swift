import Foundation

public enum NoteType: String, Codable, Sendable {
    case note
    case task
    case output
    case checkpoint
}

public enum AgentRole: String, Codable, Sendable, CaseIterable {
    case planner, researcher, coder, reviewer, evaluator

    /// UI 의 Picker 등에서 사용자가 선택 가능한 역할만.
    /// Evaluator 는 GoalRunner 내부에서만 사용되므로 제외.
    public static let userAssignable: [AgentRole] = [.planner, .researcher, .coder, .reviewer]
}

public enum AgentStatus: String, Codable, Sendable {
    case queued, running, done, failed
}

public struct AgentMeta: Codable, Sendable, Equatable {
    public var role: AgentRole
    public var status: AgentStatus
    public var goal: String?
    public var maxTurns: Int?
    public var currentTurn: Int
    public var rubric: [String]?

    public init(
        role: AgentRole,
        status: AgentStatus = .queued,
        goal: String? = nil,
        maxTurns: Int? = nil,
        currentTurn: Int = 0,
        rubric: [String]? = nil
    ) {
        self.role = role
        self.status = status
        self.goal = goal
        self.maxTurns = maxTurns
        self.currentTurn = currentTurn
        self.rubric = rubric
    }
}

public struct Note: Identifiable, Codable, Sendable, Equatable {
    public let id: String              // ULID
    public var title: String
    public var type: NoteType
    public var createdAt: Date
    public var updatedAt: Date
    public var tags: [String]
    public var links: [String]         // 그래프 엣지 (대상 노트 ULID)
    public var agent: AgentMeta?
    public var body: String

    public init(
        id: String = ULID.generate(),
        title: String,
        type: NoteType = .note,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        tags: [String] = [],
        links: [String] = [],
        agent: AgentMeta? = nil,
        body: String = ""
    ) {
        self.id = id
        self.title = title
        self.type = type
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.tags = tags
        self.links = links
        self.agent = agent
        self.body = body
    }
}
