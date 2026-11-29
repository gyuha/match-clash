# RUN — AI 수 탐색·평가 (난이도별)
실행: 팀 역할 engine (paseo agent bb32fc30, engine#5D29, claude-opus-5-5)

## 슬라이스 결과
- S1 ⚠ — scripts/ai/ai_player.gd(AiPlayer): 4난이도 유효 행동, RNG 상태 불변, 결정적. 단 expert vs advanced 4-6(20판 11-9) — 2-ply가 리필 노이즈로 우위 불명확
- S2 ✓ — scripts/ai/README.md

## 계획 대비
- 보드 변경 스킬(줄 제거) 선택 시 swap=null → 호출자가 스킬 적용 후 재질의해야 함(턴당 최대 2회). 게임 흐름·시뮬은 이 재질의 루프 필수.
- 평균 결정 시간 beginner 1.1ms / normal 11.6 / advanced 24.3 / expert 64.1ms.
