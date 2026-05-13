# AIVault Architecture

자체 포맷 macOS 노트 앱. Claude 전용, AI 에이전트가 first-class 시민.

## 설계 목표

1. **그래프가 first-class**: wikilink 텍스트 파싱이 아니라 DB 엣지로
2. **에이전트 큐/체크포인트가 vault의 일부**: 같은 SQLite에
3. **본문은 마크다운 파일**: git 친화, 디스크 손상 시 복구 가능, 텍스트 에디터로 열 수 있음
4. **UUID 식별**: 제목 변경에도 링크 안 깨짐
5. **로컬 우선**: 클라우드 동기화는 옵션 (iCloud Drive 폴더 지정 가능)

## 디스크 레이아웃

```
<vault-root>/
├── .aivault/
│   ├── config.json           ← 앱 설정 (Anthropic 키는 키체인 참조)
│   ├── index.sqlite          ← FTS5 + 그래프 + 에이전트 큐
│   ├── .locks/               ← 동시 편집 방지
│   └── cache/                ← 프롬프트 캐시 메타데이터
├── notes/
│   └── <uuid>.md             ← frontmatter + 마크다운 본문
└── agents/
    ├── queue/<task-id>.json
    ├── output/<role>/<task-id>/...
    └── checkpoints/<task-id>/turn-<n>.md
```

## 노트 파일 포맷

```markdown
---
id: 01HX5K8M2Q3R4S5T6V7W8X9Y0Z   # ULID
title: AI Agent 패턴
created: 2026-05-13T03:09:00Z
updated: 2026-05-13T03:09:00Z
type: note                      # note | task | output | checkpoint
tags: [ai, agent]
links:                          # 그래프 엣지 (UUID 참조)
  - 01HX5K8...
agent:                          # 옵션, 에이전트 태스크일 때만
  role: coder
  status: queued                # queued | running | done | failed
  goal: "테스트 통과 + README 갱신"
  max_turns: 20
  current_turn: 0
---

# 본문 시작

마크다운 본문. 위키링크는 `[[01HX5K8...|표시 텍스트]]` 형식.
디스크에는 UUID로 저장되지만 UI 에서는 제목으로 렌더.
```

## SQLite 스키마

```sql
CREATE TABLE notes (
  id TEXT PRIMARY KEY,            -- ULID
  title TEXT NOT NULL,
  type TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  file_path TEXT NOT NULL,        -- notes/<id>.md
  agent_role TEXT,
  agent_status TEXT
);

CREATE TABLE links (
  src_id TEXT NOT NULL,
  dst_id TEXT NOT NULL,
  context TEXT,                   -- 링크가 등장한 짧은 컨텍스트
  PRIMARY KEY (src_id, dst_id),
  FOREIGN KEY (src_id) REFERENCES notes(id),
  FOREIGN KEY (dst_id) REFERENCES notes(id)
);

CREATE TABLE tags (
  note_id TEXT NOT NULL,
  tag TEXT NOT NULL,
  PRIMARY KEY (note_id, tag)
);

CREATE VIRTUAL TABLE notes_fts USING fts5(
  id UNINDEXED,
  title,
  body,
  content='',                     -- contentless, app 이 push
  tokenize='unicode61'
);

CREATE TABLE agent_tasks (
  id TEXT PRIMARY KEY,
  note_id TEXT NOT NULL,          -- 태스크 정의 노트
  role TEXT NOT NULL,
  status TEXT NOT NULL,           -- queued | running | done | failed
  goal TEXT,
  max_turns INTEGER,
  current_turn INTEGER DEFAULT 0,
  rubric TEXT,                    -- JSON 배열, 옵션
  started_at INTEGER,
  finished_at INTEGER,
  FOREIGN KEY (note_id) REFERENCES notes(id)
);

CREATE TABLE turns (
  task_id TEXT NOT NULL,
  turn_no INTEGER NOT NULL,
  generator_model TEXT,
  evaluator_model TEXT,
  output_path TEXT,               -- agents/output/.../turn-<n>.md
  evaluator_verdict TEXT,         -- JSON: {met, reason, missing}
  duration_ms INTEGER,
  input_tokens INTEGER,
  output_tokens INTEGER,
  PRIMARY KEY (task_id, turn_no),
  FOREIGN KEY (task_id) REFERENCES agent_tasks(id)
);
```

## 컴포넌트

```
┌─────────────────────────────────────────────────┐
│                  AINotes (App)                   │
├──────────────┬──────────────────┬───────────────┤
│  SidebarView │ NoteEditorView   │ AgentPanelView│
│ (Note list,  │ (Markdown edit,  │ (Goal Runner  │
│  search,     │  links preview)  │  status,      │
│  tags)       │                  │  turns log)   │
└──────┬───────┴────────┬─────────┴───────┬───────┘
       │                │                  │
       └────────────────┼──────────────────┘
                        ▼
              ┌──────────────────┐
              │   VaultStore     │  SQLite + FS
              │   (actor)        │
              └────────┬─────────┘
                       │
       ┌───────────────┼───────────────┐
       ▼               ▼               ▼
  ┌─────────┐    ┌───────────┐   ┌──────────┐
  │ Claude  │    │   Goal    │   │  Search  │
  │ Client  │◄───┤  Runner   │   │  (FTS5)  │
  └─────────┘    └───────────┘   └──────────┘
```

- **VaultStore**: Swift actor. 모든 디스크/DB 접근 직렬화 → race 차단
- **ClaudeClient**: Anthropic API 호출 (URLSession). 프롬프트 캐싱 사용
- **GoalRunner**: generator ↔ evaluator 루프
- **SidebarView/NoteEditorView/AgentPanelView**: SwiftUI

## /goal 패턴 매핑

Claude Code `/goal`(2026-05-11):
- 사용자가 condition 입력 → Haiku 가 매 턴 평가 → 자동 종료

AIVault에서:
- 노트 frontmatter `agent.goal` + `agent.max_turns`
- `GoalRunner.run(task)` → 매 턴 Sonnet generator + Haiku evaluator
- 매 턴 산출물을 `turns` 테이블 + 파일로 영속화

## Managed Agent define_outcome 매핑

`agent.rubric` (배열) 있으면 Evaluator는 항목별 met/missing 반환.
- 자연어 goal보다 안정적
- 옵션: `define_outcome` 스타일로 grader 모델 별도 지정 가능 (현재는 Haiku 고정)

## 비-목표 (이번 MVP 범위 밖)

- 모바일/iOS
- 옵시디언 호환
- 실시간 협업 (CRDT)
- 그래프 시각화 (이번엔 텍스트 사이드바만)
- 플러그인 시스템
- 클라우드 동기화 자체 구현 (iCloud Drive 폴더 지정으로 우회)
