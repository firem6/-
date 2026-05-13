import Foundation
import SQLite

/// SQLite 인덱스 + 마크다운 파일 IO 의 직렬화된 게이트웨이.
/// 모든 디스크 접근은 이 actor 를 거쳐 race 차단.
public actor VaultStore {
    /// `let` + Sendable 라서 자동 nonisolated 되지만 명시해두면 호출부 await 경고가 사라진다.
    public nonisolated let rootURL: URL
    private let db: Connection

    private let notes = Table("notes")
    private let links = Table("links")
    private let tags = Table("tags")
    private let tasks = Table("agent_tasks")
    private let turns = Table("turns")

    // notes 컬럼
    private let cId = SQLite.Expression<String>("id")
    private let cTitle = SQLite.Expression<String>("title")
    private let cType = SQLite.Expression<String>("type")
    private let cCreated = SQLite.Expression<Int64>("created_at")
    private let cUpdated = SQLite.Expression<Int64>("updated_at")
    private let cFilePath = SQLite.Expression<String>("file_path")
    private let cAgentRole = SQLite.Expression<String?>("agent_role")
    private let cAgentStatus = SQLite.Expression<String?>("agent_status")

    public init(rootURL: URL) throws {
        self.rootURL = rootURL
        try Self.ensureDirectories(at: rootURL)
        let dbURL = rootURL
            .appendingPathComponent(".aivault", isDirectory: true)
            .appendingPathComponent("index.sqlite")
        self.db = try Connection(dbURL.path)
        try Self.migrate(db: db, notes: notes, links: links, tags: tags,
                         tasks: tasks, turns: turns,
                         cId: cId, cTitle: cTitle, cType: cType,
                         cCreated: cCreated, cUpdated: cUpdated,
                         cFilePath: cFilePath,
                         cAgentRole: cAgentRole, cAgentStatus: cAgentStatus)
    }

    // MARK: - Public API

    public func upsert(_ note: Note) throws {
        let filePath = relativeFilePath(for: note.id)
        let absURL = rootURL.appendingPathComponent(filePath)
        let text = NoteFile.encode(note)
        try text.write(to: absURL, atomically: true, encoding: .utf8)

        try db.transaction {
            try db.run(notes.insert(or: .replace,
                cId <- note.id,
                cTitle <- note.title,
                cType <- note.type.rawValue,
                cCreated <- Int64(note.createdAt.timeIntervalSince1970),
                cUpdated <- Int64(note.updatedAt.timeIntervalSince1970),
                cFilePath <- filePath,
                cAgentRole <- note.agent?.role.rawValue,
                cAgentStatus <- note.agent?.status.rawValue
            ))
            // 링크/태그는 단순화: 지우고 다시 삽입
            let srcCol = SQLite.Expression<String>("src_id")
            try db.run(links.filter(srcCol == note.id).delete())
            let dstCol = SQLite.Expression<String>("dst_id")
            for l in note.links {
                try db.run(links.insert(srcCol <- note.id, dstCol <- l))
            }
            let tagNoteCol = SQLite.Expression<String>("note_id")
            try db.run(tags.filter(tagNoteCol == note.id).delete())
            let tagCol = SQLite.Expression<String>("tag")
            for t in note.tags {
                try db.run(tags.insert(tagNoteCol <- note.id, tagCol <- t))
            }
        }
    }

    public func get(id: String) throws -> Note {
        let filePath = relativeFilePath(for: id)
        let absURL = rootURL.appendingPathComponent(filePath)
        guard FileManager.default.fileExists(atPath: absURL.path) else {
            throw VaultError.noteNotFound(id)
        }
        let text = try String(contentsOf: absURL, encoding: .utf8)
        return try NoteFile.decode(text)
    }

    public func list(limit: Int = 200) throws -> [NoteSummary] {
        let query = notes.order(cUpdated.desc).limit(limit)
        var out: [NoteSummary] = []
        for row in try db.prepare(query) {
            out.append(NoteSummary(
                id: row[cId],
                title: row[cTitle],
                type: NoteType(rawValue: row[cType]) ?? .note,
                updatedAt: Date(timeIntervalSince1970: TimeInterval(row[cUpdated])),
                agentStatus: row[cAgentStatus].flatMap(AgentStatus.init(rawValue:))
            ))
        }
        return out
    }

    public func delete(id: String) throws {
        let filePath = relativeFilePath(for: id)
        let absURL = rootURL.appendingPathComponent(filePath)
        if FileManager.default.fileExists(atPath: absURL.path) {
            try FileManager.default.removeItem(at: absURL)
        }
        try db.run(notes.filter(cId == id).delete())
    }

    // MARK: - 헬퍼

    private func relativeFilePath(for id: String) -> String {
        "notes/\(id).md"
    }

    // MARK: - 초기화

    private static func ensureDirectories(at root: URL) throws {
        let fm = FileManager.default
        for sub in [".aivault", ".aivault/.locks", "notes",
                    "agents", "agents/queue", "agents/output",
                    "agents/checkpoints"] {
            let url = root.appendingPathComponent(sub, isDirectory: true)
            try fm.createDirectory(at: url, withIntermediateDirectories: true)
        }
    }

    private static func migrate(
        db: Connection,
        notes: Table, links: Table, tags: Table, tasks: Table, turns: Table,
        cId: SQLite.Expression<String>,
        cTitle: SQLite.Expression<String>,
        cType: SQLite.Expression<String>,
        cCreated: SQLite.Expression<Int64>,
        cUpdated: SQLite.Expression<Int64>,
        cFilePath: SQLite.Expression<String>,
        cAgentRole: SQLite.Expression<String?>,
        cAgentStatus: SQLite.Expression<String?>
    ) throws {
        try db.run(notes.create(ifNotExists: true) { t in
            t.column(cId, primaryKey: true)
            t.column(cTitle)
            t.column(cType)
            t.column(cCreated)
            t.column(cUpdated)
            t.column(cFilePath)
            t.column(cAgentRole)
            t.column(cAgentStatus)
        })
        try db.run("""
        CREATE TABLE IF NOT EXISTS links (
          src_id TEXT NOT NULL,
          dst_id TEXT NOT NULL,
          PRIMARY KEY (src_id, dst_id)
        );
        """)
        try db.run("""
        CREATE TABLE IF NOT EXISTS tags (
          note_id TEXT NOT NULL,
          tag TEXT NOT NULL,
          PRIMARY KEY (note_id, tag)
        );
        """)
        try db.run("""
        CREATE TABLE IF NOT EXISTS agent_tasks (
          id TEXT PRIMARY KEY,
          note_id TEXT NOT NULL,
          role TEXT NOT NULL,
          status TEXT NOT NULL,
          goal TEXT,
          max_turns INTEGER,
          max_minutes INTEGER,
          current_turn INTEGER DEFAULT 0,
          rubric TEXT,
          started_at INTEGER,
          finished_at INTEGER
        );
        """)
        try db.run("""
        CREATE TABLE IF NOT EXISTS turns (
          task_id TEXT NOT NULL,
          turn_no INTEGER NOT NULL,
          generator_model TEXT,
          evaluator_model TEXT,
          output_path TEXT,
          verdict TEXT,
          duration_ms INTEGER,
          input_tokens INTEGER,
          output_tokens INTEGER,
          PRIMARY KEY (task_id, turn_no)
        );
        """)
        try db.run("""
        CREATE VIRTUAL TABLE IF NOT EXISTS notes_fts USING fts5(
          id UNINDEXED,
          title,
          body,
          tokenize='unicode61'
        );
        """)
    }
}

public struct NoteSummary: Identifiable, Sendable, Equatable {
    public let id: String
    public let title: String
    public let type: NoteType
    public let updatedAt: Date
    public let agentStatus: AgentStatus?
}
