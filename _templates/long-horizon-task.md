---
task_id: <slug>
created: <% tp.date.now("YYYY-MM-DD") %>
agent: coder
long_horizon: true
max_duration_hours: 8
checkpoint_interval_minutes: 30
status: queued
done_when: <검증 가능한 종료 조건>
---

# Long-Horizon Task: <제목>

> GLM 5.1 8시간 자율 실행 모드용 템플릿.
> Coder는 30분마다 체크포인트 노트를 `30_Agent_Output/checkpoints/<task_id>/` 에 작성.

## 종료 조건 (반드시 검증 가능해야 함)
- [ ] ...
- [ ] ...
- [ ] 모든 테스트 통과
- [ ] Reviewer 승인

## 컨텍스트 (캐시 친화: 변경되지 않는 정보는 여기에)
- 프로젝트 구조: [[20_Projects/...]]
- 도메인 지식: [[10_Notes/...]]
- 코딩 컨벤션: [[10_Notes/coding-style]]

## 단계 분할 (Planner가 채움)
1. ...
2. ...

## 체크포인트 로그
(Coder가 30분마다 wikilink 추가)
- [[30_Agent_Output/checkpoints/<task_id>/<ts1>]]
- [[30_Agent_Output/checkpoints/<task_id>/<ts2>]]
- ...

## 컨텍스트 압축 트리거
- [ ] 컨텍스트 75% 도달 시 체크포인트 기반 재시작 — 이때 이 노트의 "알아낸 것" 누적분이 새 세션의 시드가 됨

## 알아낸 것 (체크포인트 압축 누적)
- 

## 블로커 / 사람 개입 필요
- 

## 최종 산출물
- 코드: 
- 리뷰: [[30_Agent_Output/reviews/<task_id>]]
- 회고: 
