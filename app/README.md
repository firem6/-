# AINotes — macOS 자체 노트 앱

Claude 전용 AI 에이전트가 first-class 시민인 macOS 네이티브 노트 앱.
Swift + SwiftUI, SQLite 인덱스 + 마크다운 파일 본문.

## 요구사항

- macOS 14+
- Xcode 15.4+ (Swift 5.10)
- Anthropic API 키 (Claude Opus/Sonnet/Haiku 호출용)

## 빌드 / 실행

```bash
cd app
swift build               # 의존성 받고 컴파일
swift run AINotes         # 앱 실행 (창 열림)
swift test                # 단위 테스트
```

또는 Xcode 에서 `Package.swift` 를 열어 그대로 실행.

## API 키 설정

다음 중 하나:
- 환경변수: `ANTHROPIC_API_KEY=sk-ant-...`
- 파일: `~/.aivault-key` 에 키 한 줄

(추후: macOS 키체인 통합 — 현재 MVP는 파일/환경변수만)

## 사용 흐름

1. 앱 시작 → "AIVault 폴더 선택" (빈 폴더 또는 기존 vault)
2. `⌘N` 으로 새 노트 생성
3. 본문 작성 → `⌘S` 저장
4. 에이전트 패널에서:
   - Role 선택 (planner / researcher / coder / reviewer)
   - Goal (완료 조건) 작성
   - Max turns 설정
   - **Run Goal** 클릭
5. Generator(Sonnet) ↔ Evaluator(Haiku) 루프가 goal 충족까지 반복
6. 매 턴 산출물은 `<vault>/agents/output/<role>/<task-id>/turn-<n>.md` 에 저장

## 디렉터리 구조 (vault 가 만들어지면)

```
<vault>/
├── .aivault/
│   ├── index.sqlite
│   └── prompts/                 ← 옵션: 역할별 시스템 프롬프트 오버라이드
├── notes/<ulid>.md
└── agents/output/<role>/<task-id>/turn-<n>.md
```

## 아키텍처

상세: [../docs/architecture.md](../docs/architecture.md)

핵심:
- `VaultStore` (actor) — SQLite + FS 직렬화
- `ClaudeClient` (actor) — Anthropic Messages API + 프롬프트 캐싱
- `GoalRunner` (actor) — Claude `/goal` 패턴 자체 구현
- `AppState` (`@MainActor`) — UI 상태

## 이 MVP 의 범위 / 비-범위

**범위**:
- 노트 CRUD (마크다운 파일 + SQLite 인덱스)
- frontmatter 기반 agent 메타데이터
- Goal Runner 루프 (generator + evaluator)
- 3패널 SwiftUI (Sidebar / Editor / AgentPanel)
- 단위 테스트: 노트 파일 라운드트립

**다음**:
- FTS5 검색 UI
- 그래프 뷰 (현재 sidebar 만)
- 키체인 통합
- 옵시디언/마크다운 import
- 멀티 vault
