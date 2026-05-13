# AI Notes — Claude-only AI Agent Vault & macOS App

> **방향(2026-05-13 pivot)**: GLM/이종 모델 → **Claude 전용**.
> 옵시디언 + MCP → **macOS 네이티브 자체 앱**(Swift+SwiftUI).
> Claude `/goal`(2026-05-11 신규) + Managed Agent `define_outcome` rubric 패턴을 앱 안에 직접 구현.

이전 방향(GLM 5.1 + 옵시디언) 기록은 `00_Inbox/glm-5.1-memo.md`, 전환 결정은 `00_Inbox/pivot-2026-05-13.md`.

## 리포지토리 구조

```
.
├── 00_Inbox/                       # 메모 (이번 결정/회고)
├── 10_Notes/  20_Projects/         # 영구 노트/프로젝트 (지금은 비어있음)
├── 30_Agent_Output/                # 에이전트 산출물 격리 영역
├── 40_References/  90_Archive/
├── _templates/                     # 마크다운 노트 템플릿
├── agents/                         # Claude-only 에이전트 팀 정의 + 시스템 프롬프트
│   ├── team.yaml
│   ├── README.md
│   └── _system/
│       ├── planner.md
│       ├── researcher.md
│       ├── coder.md
│       ├── reviewer.md
│       └── evaluator.md            # Goal Runner 용 (Haiku)
├── docs/
│   └── architecture.md             # 자체 포맷·DB 스키마·컴포넌트 다이어그램
└── app/                            # ★ macOS 네이티브 앱 (Swift Package)
    ├── Package.swift
    ├── Sources/
    │   ├── AINotes/                # SwiftUI 앱 (UI)
    │   └── AINotesCore/            # 모델 + VaultStore + ClaudeClient + GoalRunner
    ├── Tests/AINotesCoreTests/
    └── README.md                   # 빌드/실행 가이드
```

## 핵심 컴포넌트

| 컴포넌트 | 위치 | 역할 |
|---|---|---|
| **VaultStore** | `app/Sources/AINotesCore/Services/VaultStore.swift` | actor. SQLite 인덱스 + 마크다운 IO 직렬화 |
| **ClaudeClient** | `app/Sources/AINotesCore/Services/ClaudeClient.swift` | Anthropic Messages API + 프롬프트 캐싱 |
| **GoalRunner** | `app/Sources/AINotesCore/Services/GoalRunner.swift` | `/goal` 패턴: Sonnet generator ↔ Haiku evaluator 루프 |
| **NoteFile** | `app/Sources/AINotesCore/Services/NoteFile.swift` | frontmatter+마크다운 직렬화 |
| **SwiftUI 3패널** | `app/Sources/AINotes/Views/` | Sidebar / Editor / AgentPanel |

## 빠른 시작 (macOS)

```bash
cd app
swift build
swift run AINotes
```

또는 Xcode 로 `app/Package.swift` 열기.

API 키:
- `ANTHROPIC_API_KEY` 환경변수, 또는
- `~/.aivault-key` 파일 (한 줄)

상세: [app/README.md](app/README.md), [docs/architecture.md](docs/architecture.md)

## 이번 세션에서 한 일

1. ✅ 방향 전환 기록 (`00_Inbox/pivot-2026-05-13.md`)
2. ✅ 에이전트 팀을 Claude only 로 재정의 (`agents/team.yaml`, `_system/*.md`)
3. ✅ Evaluator 역할 신규 (Haiku 4.5, Goal Runner 평가용)
4. ✅ 자체 포맷·아키텍처 명세 (`docs/architecture.md`)
5. ✅ Swift Package 스켈레톤 + 핵심 기능:
   - 모델 (`Note`, `AgentTask`, `Turn`, `EvaluatorVerdict`, ULID)
   - `VaultStore` actor (SQLite + 마크다운 파일)
   - `ClaudeClient` actor (프롬프트 캐싱 헤더 포함)
   - `GoalRunner` actor (generator↔evaluator 루프, 매 턴 영속화)
   - SwiftUI 3패널 UI + Goal Runner 트리거 버튼
   - `NoteFile` 라운드트립 단위테스트

## 다음 (이 MVP 너머)

- FTS5 검색 UI
- 그래프 뷰
- macOS 키체인 통합
- 그래프 백링크 자동 추출 (본문 파싱)
- Run 로그 영속화 (`agent_tasks`, `turns` 테이블 인서트 — 현재는 메모리만)
