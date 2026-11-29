<!-- forge-slug: engine-combat-turn -->
<!-- task: 4 -->
<!-- priority: high -->
<!-- part: 4/7 -->
<!-- tdd: off -->
# 턴 전투 엔진 (HP·보호막·에너지·투지·스킬·상태)

## Goal / Non-goals
- Goal: scripts/core에 docs/02의 턴 상태 머신과 전투 정산. 블록별 효과, 피해 공식(base, 소프트캡 30/60, 한 번 내림, 보호막 흡수), 콤보 보너스, 상한(HP100·보호막20·에너지30·투지10·턴당 회복15), 보호막 지속, 투지 ×1.5, 스킬 비용·쿨다운·스킬 제거 에너지 재충전 제외, data/ 스킬 effect type 구현(data/README.md 기준), 패시브, 승패, 30라운드 판정(임시 규칙: 남은 HP 비율 높은 쪽, 동률 무승부 — scripts/core/README.md에 명시), 턴 잠금(현재 행동자 외 입력 거부, 처리 중 재진입 거부). 국가는 전투에 입력되지 않는다.
- Non-goals: AI, 씬, 상태이상 4종 중 데이터에 쓰이지 않는 것.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- Definition of Done: 문서 예시 N15/R6/Chain4 → 24, 보호막5 → HP피해19, 투지 → 33/28, raw80 → 55를 엔진 에이전트가 임시 스크립트로 재현. scripts/core/README.md에 전투 API 추가.

## Work slices
- [ ] S1. damage/resources 정산 모듈 — completion criterion: 문서 예시 4개 수치 재현
- [ ] S2. battle.gd 턴 상태 머신·스킬·패시브·데이터 로딩(data/*.json)·승패·턴 잠금 — completion criterion: 임시 스크립트로 2캐릭터 전투가 종료까지 진행 (depends: S1)
- [ ] S3. README 전투 API 문서화 — completion criterion: 상태 머신 단계와 공개 함수 기술 (depends: S2)
