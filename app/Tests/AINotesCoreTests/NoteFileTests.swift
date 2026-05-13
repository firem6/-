import XCTest
@testable import AINotesCore

final class NoteFileTests: XCTestCase {
    func testRoundTripMinimalNote() throws {
        let n = Note(
            id: "01HX5K8M2Q3R4S5T6V7W8X9Y0Z",
            title: "테스트 노트",
            body: "# 본문\n\n내용 한 줄.\n"
        )
        let text = NoteFile.encode(n)
        let decoded = try NoteFile.decode(text)
        XCTAssertEqual(decoded.id, n.id)
        XCTAssertEqual(decoded.title, n.title)
        XCTAssertEqual(decoded.body, n.body)
        XCTAssertEqual(decoded.type, .note)
    }

    func testRoundTripWithAgentAndLinks() throws {
        let agent = AgentMeta(
            role: .coder,
            status: .queued,
            goal: "테스트 통과",
            maxTurns: 10,
            rubric: ["모든 테스트 통과", "린트 0 에러"]
        )
        let n = Note(
            id: "01HX5K8M2Q3R4S5T6V7W8X9Y0Z",
            title: "Agent Task",
            type: .task,
            tags: ["ai", "dev"],
            links: ["01HX0000000000000000000001", "01HX0000000000000000000002"],
            agent: agent,
            body: "## 요구사항\n- ..."
        )
        let text = NoteFile.encode(n)
        let decoded = try NoteFile.decode(text)
        XCTAssertEqual(decoded.type, .task)
        XCTAssertEqual(decoded.tags, ["ai", "dev"])
        XCTAssertEqual(decoded.links.count, 2)
        XCTAssertEqual(decoded.agent?.role, .coder)
        XCTAssertEqual(decoded.agent?.goal, "테스트 통과")
        XCTAssertEqual(decoded.agent?.rubric?.count, 2)
    }

    func testMissingDelimiterThrows() {
        let bad = "no frontmatter here"
        XCTAssertThrowsError(try NoteFile.decode(bad))
    }
}
