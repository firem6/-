import Foundation

// 마크다운 + YAML frontmatter 의 단순 직렬화/파서.
// 외부 YAML 라이브러리 의존을 피하려고 우리가 쓰는 필드만 명시적으로 처리.
public enum NoteFile {
    static let delimiter = "---"

    public static func encode(_ note: Note) -> String {
        var fm: [String] = []
        fm.append("id: \(note.id)")
        fm.append("title: \(yamlEscape(note.title))")
        fm.append("type: \(note.type.rawValue)")
        fm.append("created: \(iso(note.createdAt))")
        fm.append("updated: \(iso(note.updatedAt))")
        if !note.tags.isEmpty {
            fm.append("tags: [\(note.tags.map(yamlEscape).joined(separator: ", "))]")
        }
        if !note.links.isEmpty {
            fm.append("links:")
            for l in note.links {
                fm.append("  - \(l)")
            }
        }
        if let a = note.agent {
            fm.append("agent:")
            fm.append("  role: \(a.role.rawValue)")
            fm.append("  status: \(a.status.rawValue)")
            if let g = a.goal { fm.append("  goal: \(yamlEscape(g))") }
            if let m = a.maxTurns { fm.append("  max_turns: \(m)") }
            fm.append("  current_turn: \(a.currentTurn)")
            if let r = a.rubric, !r.isEmpty {
                fm.append("  rubric:")
                for item in r { fm.append("    - \(yamlEscape(item))") }
            }
        }
        return "\(delimiter)\n\(fm.joined(separator: "\n"))\n\(delimiter)\n\(note.body)"
    }

    public static func decode(_ text: String) throws -> Note {
        guard text.hasPrefix("\(delimiter)\n") else {
            throw VaultError.malformedNoteFile("missing leading delimiter")
        }
        let afterFirst = text.dropFirst("\(delimiter)\n".count)
        guard let endRange = afterFirst.range(of: "\n\(delimiter)\n") else {
            throw VaultError.malformedNoteFile("missing closing delimiter")
        }
        let frontmatter = String(afterFirst[..<endRange.lowerBound])
        let body = String(afterFirst[endRange.upperBound...])
        return try parseFrontmatter(frontmatter, body: body)
    }

    // MARK: - 내부

    private static func parseFrontmatter(_ fm: String, body: String) throws -> Note {
        var id: String?
        var title: String?
        var typeRaw = "note"
        var created = Date()
        var updated = Date()
        var tags: [String] = []
        var links: [String] = []
        var agent: AgentMeta?
        var agentBuf: AgentBuffer?

        for rawLine in fm.split(separator: "\n", omittingEmptySubsequences: false) {
            let line = String(rawLine)
            if line.hasPrefix("  ") || line.hasPrefix("\t") {
                try handleIndented(line: line, agentBuf: &agentBuf, links: &links)
                continue
            }
            // 새 키 → 직전 agent 버퍼 마감
            if let buf = agentBuf, !line.hasPrefix("agent:") {
                agent = buf.build()
                agentBuf = nil
            }
            let (k, v) = splitKV(line)
            switch k {
            case "id": id = v
            case "title": title = yamlUnescape(v)
            case "type": typeRaw = v
            case "created": created = parseISO(v) ?? Date()
            case "updated": updated = parseISO(v) ?? Date()
            case "tags": tags = parseInlineList(v)
            case "links": links.removeAll()    // 다음 줄들이 채움
            case "agent": agentBuf = AgentBuffer()
            default: break
            }
        }
        if let buf = agentBuf { agent = buf.build() }

        guard let id, let title else {
            throw VaultError.malformedNoteFile("missing id or title")
        }
        let type = NoteType(rawValue: typeRaw) ?? .note
        return Note(
            id: id,
            title: title,
            type: type,
            createdAt: created,
            updatedAt: updated,
            tags: tags,
            links: links,
            agent: agent,
            body: body
        )
    }

    private static func handleIndented(
        line: String,
        agentBuf: inout AgentBuffer?,
        links: inout [String]
    ) throws {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        if trimmed.hasPrefix("- ") {
            let v = String(trimmed.dropFirst(2))
            if line.hasPrefix("  - ") && agentBuf == nil {
                links.append(v)            // links 리스트의 항목
            } else if let buf = agentBuf, buf.inRubric {
                buf.rubric.append(yamlUnescape(v))
            }
            return
        }
        guard let buf = agentBuf else { return }
        let (k, v) = splitKV(trimmed)
        switch k {
        case "role": buf.role = AgentRole(rawValue: v)
        case "status": buf.status = AgentStatus(rawValue: v)
        case "goal": buf.goal = yamlUnescape(v); buf.inRubric = false
        case "max_turns": buf.maxTurns = Int(v); buf.inRubric = false
        case "current_turn": buf.currentTurn = Int(v) ?? 0; buf.inRubric = false
        case "rubric": buf.inRubric = true
        default: break
        }
    }

    private static func splitKV(_ s: String) -> (String, String) {
        guard let i = s.firstIndex(of: ":") else { return (s, "") }
        let k = s[..<i].trimmingCharacters(in: .whitespaces)
        let v = s[s.index(after: i)...].trimmingCharacters(in: .whitespaces)
        return (k, v)
    }

    private static func parseInlineList(_ s: String) -> [String] {
        guard s.hasPrefix("["), s.hasSuffix("]") else { return [] }
        let inner = s.dropFirst().dropLast()
        return inner
            .split(separator: ",")
            .map { yamlUnescape($0.trimmingCharacters(in: .whitespaces)) }
            .filter { !$0.isEmpty }
    }

    private static let isoFormatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    private static func iso(_ d: Date) -> String { isoFormatter.string(from: d) }
    private static func parseISO(_ s: String) -> Date? { isoFormatter.date(from: s) }

    // 필요할 때만 인용. 단순 ASCII/한글은 그대로.
    private static func yamlEscape(_ s: String) -> String {
        let needsQuote = s.contains(":") || s.contains("#") || s.contains(",")
            || s.contains("[") || s.contains("]") || s.contains("\"")
            || s.hasPrefix(" ") || s.hasSuffix(" ")
        if needsQuote {
            let esc = s.replacingOccurrences(of: "\"", with: "\\\"")
            return "\"\(esc)\""
        }
        return s
    }

    private static func yamlUnescape(_ s: String) -> String {
        guard s.hasPrefix("\""), s.hasSuffix("\""), s.count >= 2 else { return s }
        let inner = s.dropFirst().dropLast()
        return inner.replacingOccurrences(of: "\\\"", with: "\"")
    }

    // 파싱 중 누적용
    private final class AgentBuffer {
        var role: AgentRole?
        var status: AgentStatus?
        var goal: String?
        var maxTurns: Int?
        var currentTurn: Int = 0
        var rubric: [String] = []
        var inRubric = false

        func build() -> AgentMeta? {
            guard let role else { return nil }
            return AgentMeta(
                role: role,
                status: status ?? .queued,
                goal: goal,
                maxTurns: maxTurns,
                currentTurn: currentTurn,
                rubric: rubric.isEmpty ? nil : rubric
            )
        }
    }
}

public enum VaultError: Error, Equatable {
    case malformedNoteFile(String)
    case noteNotFound(String)
    case ioError(String)
    case lockHeld(String)
    case apiError(String)
}
