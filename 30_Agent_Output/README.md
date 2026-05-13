# 30_Agent_Output

에이전트가 자동 생성하는 결과물. **사람 검토 전이라 신뢰도 미정.**

## 하위 폴더
- `plans/` — Planner 산출물
- `research/` — Researcher 산출물
- `code/` — Coder 산출 요약 (실제 코드는 프로젝트 디렉터리)
- `reviews/` — Reviewer 평가
- `critiques/` — Critic 평가 (옵션)
- `checkpoints/<task_id>/` — Long-horizon 잡 30분 체크포인트

## 승격 규칙
사람이 검토 후 **영구 가치 있는 노트**는 `10_Notes/` 로 이동.
일시적 산출물은 `90_Archive/` 또는 삭제.
