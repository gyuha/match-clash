<!-- forge-slug: engine-ai -->
<!-- task: 5 -->
<!-- priority: medium -->
<!-- part: 5/7 -->
<!-- tdd: off -->
# AI 수 탐색·평가 (난이도별)

## Goal / Non-goals
- Goal: scripts/ai에 초보(유효수 무작위)·일반(즉시 제거 수)·고급(특수/회복/방어·기대 연쇄)·전문가(상대 다음 수까지) AI. 플레이어와 같은 공개 상태만 읽고, 시뮬레이션 시 실제 RNG를 복제·소비하지 않는다(생성 블록은 미지로 취급하거나 별도 시드). 스킬 사용 판단 포함.
- Non-goals: 보스 고유 패턴, 씬.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- Definition of Done: AI가 수를 고른 전후로 전투의 실제 RNG 상태가 동일함을 엔진 에이전트가 확인. scripts/ai/README.md에 API 기술.

## Work slices
- [ ] S1. ai_player.gd(난이도 enum, choose_action(battle_view) → 스킬?/교환) — completion criterion: 4개 난이도 모두 유효한 행동 반환, RNG 상태 불변
- [ ] S2. README 문서 — completion criterion: API·정보 제한 규칙 기술 (depends: S1)
