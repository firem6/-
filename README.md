# AI Agent × Obsidian Integration Vault

> 목표 메모: **GLM 5.1 + 에이전트 팀 + 옵시디언 = 완전 AI 깡패 조합** 🔥
>
> 이 리포는 그 조합을 실제로 굴리기 위한 Obsidian-호환 vault + 에이전트 팀 설정 모음.
> 옵시디언에서 이 폴더를 vault로 열면 그대로 작동하도록 구성됨.

## 왜 이 조합인가 (한 줄 요약)

- **GLM 5.1**: 200K 컨텍스트 + 8시간 자율 실행 + MIT 가중치 공개 + 입력 $1.4/M·출력 $4.4/M → "값싸게 오래 굴리는 에이전트"의 베이스 모델로 최적
- **에이전트 팀(Multi-Agent)**: Planner / Researcher / Coder / Reviewer 역할 분리 → 컨텍스트 오염 차단, 병렬 작업, 토큰 비용 최적화
- **옵시디언**: 마크다운 + wikilink 그래프 = 사람과 AI가 **동일한 지식 표면**을 공유. MCP 서버로 vault가 곧 에이전트의 작업대가 됨

## 메모: "반영할 것" 체크리스트

| # | 인사이트 | 이 리포에 반영된 위치 |
|---|---------|---------------------|
| 1 | GLM 5.1은 long-horizon(plan→execute→test→fix→optimize) 루프에 강함 → 워크플로 자체를 이 루프로 설계해야 함 | `00_Inbox/glm-5.1-memo.md`, `_templates/long-horizon-task.md` |
| 2 | 200K 컨텍스트지만 캐시 할인($0.26/M)을 노리려면 시스템 프롬프트/지식 베이스를 **앞쪽 고정 블록**으로 둬야 함 | `agents/_system/*.md` (불변 영역) |
| 3 | 다중 세션이 동일 MCP 서버를 공유할 때 race condition 위험 → 에이전트별 작업 디렉터리/락 컨벤션 필요 | `agents/README.md` 의 "Shared MCP 규칙" |
| 4 | 옵시디언 MCP는 read/write/move/edit 모두 지원하지만, **에이전트 출력은 별도 폴더(`30_Agent_Output/`)에 격리**하는 게 안전 | 디렉터리 구조 |
| 5 | Wikilink 그래프 = 에이전트의 검색 인덱스. 노트는 처음부터 `[[...]]`로 연결 의도해서 작성 | `_templates/*.md` 모든 템플릿 | 
| 6 | "Obsidian 노트 → 에이전트 태스크" 패턴: 노트 frontmatter에 `agent:`, `status:` 필드 두고 디스패처가 폴링 | `_templates/agent-task.md` |
| 7 | 역할별 모델 믹스가 비용 효율적: Planner=GLM-5.1, Coder=GLM-5.1, Reviewer=Claude/GPT (이종 모델 교차검증) | `agents/team.yaml` |
| 8 | 8시간 자율 실행은 멋지지만 체크포인트 없으면 컨텍스트 날아감 → 30분마다 진행상황 노트로 flush | `_templates/long-horizon-task.md` 의 "Checkpoint" 섹션 |

## 디렉터리 구조 (Obsidian Vault 컨벤션)

```
.
├── 00_Inbox/              # 빠른 메모, 미분류
├── 10_Notes/              # 정제된 영구 노트(Permanent notes)
├── 20_Projects/           # 진행 중 프로젝트
├── 30_Agent_Output/       # 에이전트가 자동 생성한 결과물 (사람 검토 전)
├── 40_References/         # 외부 자료/요약
├── 90_Archive/            # 보관
├── _templates/            # Templater/Obsidian 템플릿
├── agents/                # 에이전트 팀 정의 (시스템 프롬프트, 역할, MCP 설정)
└── .obsidian/             # vault 설정 (선택)
```

## 시작하기

1. Obsidian → "Open folder as vault" → 이 폴더 선택
2. `agents/team.yaml` 의 모델 엔드포인트/키 채우기
3. `agents/_system/` 의 시스템 프롬프트 검토 (도메인 맞게 수정)
4. `00_Inbox/glm-5.1-memo.md` 부터 읽어보기

## 다음 액션 (이 메모에서 도출한 TODO)

- [ ] GLM 5.1 API 키 발급 후 `agents/team.yaml` 채우기
- [ ] 옵시디언 MCP 플러그인(`aaronsb/obsidian-mcp-plugin` 또는 Obsidian CLI) 설치
- [ ] Reviewer 에이전트는 이종 모델로 붙여서 교차검증 파이프 한 번 테스트
- [ ] 30분 체크포인트 자동화 훅 작성 (`agents/hooks/`)
