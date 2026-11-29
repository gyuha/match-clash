# RUN — 턴 전투 엔진
실행: 팀 역할 engine (paseo agent bb32fc30, engine#5D29, claude-opus-5-5, 같은 세션 연속)

## 슬라이스 결과
- S1 ✓ — combat_math.gd: 문서 예시 24/19, 33/28, raw80→55, 경계 30/48 재현
- S2 ✓ — battle.gd(턴 상태 머신·스킬 6 effect·패시브·턴 잠금·승패·30라운드 판정), game_data.gd(res://data 로더). 10시드 전투 전부 KO 종료(7~19라운드), 결정적
- S3 ✓ — README 전투 API + 전투 임시 결정 12개

## 계획 대비
- 계획대로. 시간 초과 자동 행동은 미구현(흐름/AI 담당으로 위임).
- qa 참고: busy 재진입은 해석이 동기라 내부 _busy 플래그로만 재현 가능.
