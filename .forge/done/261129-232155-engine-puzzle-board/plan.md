<!-- forge-slug: engine-puzzle-board -->
<!-- task: 3 -->
<!-- priority: high -->
<!-- part: 3/7 -->
<!-- tdd: off -->
# 순수 GDScript 퍼즐 보드 엔진

## Goal / Non-goals
- Goal: scripts/core에 씬 비의존(RefCounted/Object) 퍼즐 엔진. 8×7 보드, 5색, 시드 RNG(상태 보존·복제 가능), 시작판(자동매치 없음·유효수 ≥5), 상하좌우 교환 검증과 무효 시 복원, 매치 그룹 판정, 4/5/T/L 특수 생성(위치 우선순위·그룹 중복 우선순위 컬러>범위>라인), 특수 발동과 조합 6종, 교집합 1회 제거, 소유권 보호 기간, 낙하·생성, 연쇄 단계 집계, 유효수 없을 때 재배치, 무한 연쇄 안전장치. 연쇄 결과를 이벤트 리스트(제거/이동/생성/특수발동, 단계 번호)로 반환해 UI가 애니메이션할 수 있게 한다.
- Non-goals: HP/전투 정산(다음 작업), AI, 씬, 테스트 파일(qa 소유).

## Source of truth
- Glossary terms: none
- Related ADRs: none
- Definition of Done: scripts/core/*.gd가 Node/Control을 상속하지 않고, `godot --headless --path . -s <임시 스모크>`로 시드 고정 보드 생성→교환→연쇄 결과가 결정적임을 엔진 에이전트가 확인. 공개 API가 scripts/core/README.md에 문서화됨.

## Work slices
- [ ] S1. rng.gd(시드·복제), board.gd(그리드·시작판·유효수 탐색·재배치) — completion criterion: 시작판 자동매치 0·유효수 ≥5를 임시 스크립트로 확인
- [ ] S2. match/special/cascade 해석(그룹·특수 생성·발동·조합·보호 기간·낙하·연쇄·이벤트 리스트) — completion criterion: 임시 스크립트에서 가로4/세로4/T/L/5 생성과 조합 결과 확인 (depends: S1)
- [ ] S3. scripts/core/README.md 공개 API 문서 — completion criterion: 함수 시그니처·이벤트 형식 기술 (depends: S2)
