<!-- forge-slug: qa-tests-sim -->
<!-- repaired-by: fg-loop -->
<!-- task: 7 -->
<!-- priority: medium -->
<!-- part: 7/7 -->
<!-- tdd: off -->
# 헤드리스 테스트·스모크·AI 시뮬레이션

## Goal / Non-goals
- Goal: tests/와 tools/sim/에 docs/06 체크리스트를 자동화. tests/check_load_all.gd(scripts·scenes 모든 .gd/.tscn 로드, `LOAD_ALL_OK <n>`), tests/run_tests.gd(`.forge/loop-checks.sh`의 C2_IDS 24개를 각각 `PASS <id>`/`FAIL <id>`로 출력, 실패 시 exit 1), tests/smoke_flow.gd(실제 씬으로 국가→선수→월드투어→전투→종료), tools/sim/run_sim.gd(`--seeds N --out file`, 같은 AI끼리 선후공 교대, JSON 지표). 기대값은 docs 수치로 고정하고 구현에 맞춰 바꾸지 않는다. 엔진 결함을 찾으면 테스트를 약화하지 말고 보고한다.
- Non-goals: 엔진·씬 코드 수정.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- Definition of Done: `bash .forge/loop-checks.sh all`의 C1~C5 결과와 시뮬레이션 지표(선공 승률·평균/중앙 라운드·원턴 KO 빈도)를 보고.

## Work slices
- [ ] S1. tests/check_load_all.gd + tests/run_tests.gd (24 ID) — completion criterion: C1·C2 검사 실행 결과 보고
- [ ] S2. tests/smoke_flow.gd — completion criterion: C4 실행 결과 보고 (depends: S1)
- [ ] S3. tools/sim/run_sim.gd — completion criterion: C3 실행 결과와 지표 보고 (depends: S1)
