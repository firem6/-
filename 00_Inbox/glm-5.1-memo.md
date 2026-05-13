---
created: 2026-05-13
tags: [memo, glm-5.1, ai-agent, obsidian, raw-thoughts]
status: raw
source: 자유 메모 (사용자 발화 "GLM 5.1 + agent team + 옵시디언 조합은 완전 AI 깡패임")
---

# GLM 5.1 + Agent Team + Obsidian = AI 깡패 조합 메모

> 사용자 한마디: **"완전 AI 깡패임. ㅋㅋ 메모해서 반영할 것 찾자"**
>
> 이 메모는 raw → 정제되면 `[[10_Notes/]]` 로 승격.

## 1. 왜 깡패인가 — 각 컴포넌트의 결정적 강점

### GLM 5.1 (Z.ai, 2026-04-07 출시)
- 754B MoE, SWE-Bench Pro **58.4점** (GPT-5.4 57.7, Claude Opus 4.6 57.3 위)
- **200K 컨텍스트** — 600페이지 분량, 중소 코드베이스 + 문서 통째로 들어감
- **8시간 자율 실행** plan→execute→test→fix→optimize 루프 (중국 최초)
- MIT 라이선스, Hugging Face 가중치 공개 → 셀프 호스팅 가능
- API 가격: 입력 $1.40/M, 출력 $4.40/M, **캐시 히트 $0.26/M** (= 시스템 프롬프트 길게 써도 부담 적음)

### Agent Team 패턴
- 단일 에이전트 한계: 컨텍스트 오염, 단일 실패점, 역할 혼동
- 분업 구조 (Planner / Researcher / Coder / Reviewer / Critic)
- 병렬 실행으로 wall-clock 단축
- 이종 모델 믹스(GLM + Claude + GPT) → 같은 실수 안 함

### Obsidian
- 마크다운 + wikilink + 그래프 뷰 = **사람과 AI가 같이 보는 지식 표면**
- MCP 서버 옵션 다양: `aaronsb/obsidian-mcp-plugin`, Obsidian CLI(2026-02), MCPVault, Obsilo Agent(55+ 툴)
- 노트 frontmatter → 에이전트 메타데이터 채널로 활용 가능
- 로컬 파일 = 버전 관리 친화적 (git)

## 2. 셋이 합쳐졌을 때 시너지

```
            ┌─────────────────────────────────┐
            │   Obsidian Vault (지식 + 작업) │
            │   ↑↓ MCP                        │
   ┌────────┼─────────────┬────────────┐
   │ Planner│ Researcher  │ Coder      │ Reviewer
   │ GLM5.1 │ GLM5.1      │ GLM5.1     │ Claude/GPT
   │ (200K) │ (web+vault) │ (8h auto)  │ (이종검증)
   └────────┴─────────────┴────────────┘
```

- 옵시디언 노트가 곧 **태스크 큐**이자 **결과 저장소**
- GLM5.1의 200K 컨텍스트로 vault 큰 폴더를 통째로 식사
- 8시간 자율 실행으로 야간 배치 가능 — 자고 일어나면 완성

## 3. 반영할 것 (Action Items)

### 즉시 반영 (이 리포에)
- [x] vault 디렉터리 구조 생성 (00_Inbox ~ 90_Archive)
- [x] `agents/team.yaml` — 역할별 모델/프롬프트 정의 스켈레톤
- [x] `_templates/long-horizon-task.md` — 8시간 잡 템플릿 (체크포인트 포함)
- [x] `_templates/agent-task.md` — frontmatter 기반 디스패치용 노트 템플릿
- [x] `agents/_system/*.md` — 역할별 시스템 프롬프트 (캐시 친화적 고정 영역)

### 학습/실험 (별도 세션)
- [ ] 캐시 히트율 측정: 시스템 프롬프트 8K로 고정 vs 매번 다르게 → 비용 차이
- [ ] Reviewer를 GPT-5.4 / Claude Opus 4.6 / GLM5.1 셋 다 돌려서 catch rate 비교
- [ ] 옵시디언 plugin 두 개 비교 (`aaronsb/obsidian-mcp-plugin` vs Obsilo Agent)
- [ ] 8시간 자율 잡: 작은 실험부터 (30분 → 2시간 → 8시간)

### 함정 / 주의사항
- **컨텍스트 오염**: 8시간 잡 돌리면 중간 산출물이 컨텍스트를 잠식 → 30분마다 노트로 flush 강제
- **MCP race condition**: 두 에이전트가 같은 노트 동시 수정 → 락 파일 컨벤션 (`.lock` 폴더) 필요
- **에이전트 출력 신뢰**: `30_Agent_Output/` 로 격리, 사람 검토 후 `10_Notes/` 로 승격
- **벤더 락인**: GLM5.1 의존 너무 깊어지면 위험. MIT 가중치니까 셀프 호스팅 백업 경로 확보

## 4. 핵심 아이디어 4개

1. **노트가 곧 함수 호출**: frontmatter `agent: coder, status: queued` → 디스패처가 픽업
2. **그래프가 곧 RAG 인덱스**: wikilink 따라가는 검색이 임베딩 RAG보다 정확할 때 많음
3. **이종 모델 교차검증**: 단일 모델 환각을 두 번째 모델이 잡음 — 코스트 적게 들임
4. **체크포인트 = 메모리**: 8시간 잡의 중간 상태를 노트에 쓰면 컨텍스트 윈도우 압박 해소 + 사람도 들여다봄

## 5. 출처/참고
- [Z.AI GLM-5.1 공식 문서](https://docs.z.ai/guides/llm/glm-5.1)
- [GLM-5.1 리뷰 (buildfastwithai)](https://www.buildfastwithai.com/blogs/glm-5-1-open-source-review-2026)
- [Obsidian + AI MCP 통합 (3sztof.github.io)](https://3sztof.github.io/posts/obsidian-smart-connections-mcp/)
- [How I Run AI Agents From My Obsidian Notes (bitsofchris)](https://bitsofchris.com/p/how-i-run-ai-agents-from-my-obsidian)
- [MCP Server Ecosystem 2026 (dev.to)](https://dev.to/sahil_kat/the-mcp-server-ecosystem-in-2026-integration-layer-for-ai-agents-2mln)

## 관련 노트
- [[../agents/team.yaml|에이전트 팀 정의]]
- [[../_templates/long-horizon-task|8시간 자율 잡 템플릿]]
- [[../_templates/agent-task|에이전트 태스크 노트 템플릿]]
