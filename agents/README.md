# Agents

`team.yaml` 이 본체. 이 README는 운영 규칙 모음.

## Shared MCP 규칙 (race condition 방지)

여러 에이전트 세션이 같은 옵시디언 MCP 서버를 공유할 때 지키는 규칙:

1. **쓰기 전 락**: 노트 수정 전 `.locks/<note-path>.lock` 생성 (PID + timestamp)
2. **읽기 전용 작업**: 락 불필요
3. **에이전트별 출력 디렉터리**: 충돌 가능성 자체를 줄임
   - `30_Agent_Output/plans/`         ← Planner
   - `30_Agent_Output/research/`      ← Researcher
   - `30_Agent_Output/code/`          ← Coder
   - `30_Agent_Output/reviews/`       ← Reviewer
   - `30_Agent_Output/checkpoints/`   ← Long-horizon 잡 체크포인트
4. **승격 절차**: 에이전트 산출물 → 사람 검토 → `10_Notes/` 또는 `20_Projects/` 로 이동
5. **stale lock**: 60분 넘은 락은 디스패처가 자동 정리

## 캐시 친화적 시스템 프롬프트

GLM 5.1 캐시 히트 가격: $0.26/M (입력 $1.40/M 대비 81% 할인).
- `_system/*.md` 의 내용은 **불변 영역**으로 취급
- 동적 컨텍스트(현재 노트, 사용자 입력)는 시스템 프롬프트 **뒤**에 둠
- 프롬프트 앞부분 8K~16K 토큰을 안정시키면 캐시 적중

## 8시간 자율 실행 사용 지침

`long_horizon: true` 에이전트(현재 coder)에 적용:
1. 시작 노트에서 명확한 **종료 조건** 정의 (`done_when:` frontmatter)
2. 30분마다 `30_Agent_Output/checkpoints/<task-id>/<timestamp>.md` 작성
3. 체크포인트 노트는 "지금까지 한 것 / 다음 할 것 / 알아낸 것" 3섹션 필수
4. 컨텍스트 75% 도달 시 자가 압축: 체크포인트 기반으로 컨텍스트 재시작
5. 종료 후 최종 산출물에 모든 체크포인트 wikilink 백링크

## 이종 모델 교차검증

- Planner/Coder: GLM 5.1 (저렴, 길게, 강함)
- Reviewer: Claude (다른 학습 분포 → 다른 실수 잡음)
- Critic (옵션): GPT (트리플 체크)

같은 모델 두 번 돌리는 건 의미 없음. **분포가 달라야 검증의 의미가 있음.**
