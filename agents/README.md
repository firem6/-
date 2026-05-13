# Agents — Claude only (v2, 2026-05-13)

`team.yaml` 이 본체. 이 README는 운영 규칙.

## 패밀리 내 분업

| 역할 | 모델 | 왜 |
|---|---|---|
| Planner | Opus 4.7 | 분해/설계 품질 |
| Researcher | Sonnet 4.6 | 가성비 |
| Coder | Sonnet 4.6 | 가성비 + 긴 출력 |
| Reviewer | Sonnet 4.6 | Coder와 같은 사이즈지만 인격/temp/컨텍스트 분리 |
| Evaluator | Haiku 4.5 | Goal Runner 평가 — 저렴, 빠름, 단순 판정에 충분 |

## Goal Runner (Claude `/goal` 자체 구현)

Mac 앱의 `GoalRunner` 서비스가 다음을 수행:

```
turn = 0
while turn < maxTurns and elapsed < maxMinutes:
    output = generator(task)                     # Coder/Planner 등
    save(output, "agents/output/<task_id>/turn-<turn>.md")
    verdict = evaluator(goal, output)            # Haiku 4.5, JSON 응답
    if verdict.met:
        return output
    task.feedback = verdict.missing
    turn += 1
return need_human_intervention(task)
```

- 모든 턴의 산출물은 vault에 저장 → 사람이 들여다보고 디버그 가능
- Haiku evaluator가 비용을 결정 (Sonnet으로 평가하면 비쌈)
- 충족 시 즉시 종료, 미충족 시 missing 항목을 다음 턴 입력에 합침

## Define Outcome (rubric 모드)

`task.rubric` 이 있으면 Evaluator는 항목별 체크:
```yaml
rubric:
  - 모든 테스트 통과
  - README 의 사용 예제 갱신
  - 새 의존성 없음 (package.json 변화 없음)
```
각 항목별 met/missing 반환. 단일 자연어 goal보다 안정적.

## Shared Vault 규칙 (다중 에이전트 동시 실행)

1. **쓰기 전 락**: `.aivault/.locks/<note-id>.lock` (PID + ts)
2. **읽기는 자유**
3. **출력 격리**: `agents/output/<role>/<task_id>/`
4. **stale lock**: 60분 경과 시 디스패처가 정리

## 캐시 친화적 프롬프트

Claude prompt caching 활용:
- 시스템 프롬프트 (`_system/*.md`) → 고정, 캐시
- 도메인 지식 (vault 컨벤션, 프로젝트 README) → 고정 블록
- 동적 입력(현재 노트, goal) → 시스템 블록 **뒤**

캐시 적중하면 5분 윈도우 내 입력 토큰 ~10% 비용. 시스템 프롬프트가 8K 이상일 때 효과 큼.
