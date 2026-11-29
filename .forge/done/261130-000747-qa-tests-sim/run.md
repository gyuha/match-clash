# RUN — 헤드리스 테스트·스모크·AI 시뮬레이션 (repair r2 이후)
실행: 팀 역할 qa (paseo agent c83e0767, qa#9E62, codex/gpt-6-luna) — 턴을 일찍 끝내는 경향으로 오케스트레이터가 6회 재지시

## 슬라이스 결과
- S1 ⚠ — check_load_all.gd ✓(C1 PASS). run_tests.gd 24 ID 출력·C2 PASS지만 다수 테스트가 공허함(아래)
- S2 ✓ — smoke_flow.gd, C4 PASS
- S3 ✓ — run_sim.gd, C3 PASS (fpwr 0.690, avg_rounds 5.73, median 6, one_turn_ko 0.020)

## 계획 대비
- C2 테스트 다수가 동작이 아닌 존재/길이만 검사(오케스트레이터 감사): special_spawn_priority 무조건 PASS, bomb_combos_all 배열 길이만, line_h4/v4/color_5 특수 생성 미검증, invalid_swap 같은 칸 교환·보드 복원 미검증, overlap_groups가 겹치는 그룹이 아님, skill_cost_cooldown 쿨다운 미검증, turn_lock 종료 후/이중 행동 미검증, country_no_stat_diff 키 검사만, chain_combo_bonus 실제 연쇄 없음.
- 밸런스 관찰: 평균 5.73라운드(목표 7~12), 선공 승률 69% — 검사 기준 밖, 보고 대상.

## Failed attempts
- r1: C2 테스트가 문서 체크리스트 동작을 검증하지 않음(공허한 PASS) / 테스트 재작성 지시(in-place repair, replan-round 1)
- r2: 재감사 — resource_caps(Battle 부분이 자기 설정값만 확인), skill_cost_cooldown(쿨다운·스킬 제거 ENERGY 미검증), turn_lock(battle_over 미검증) / 3개 테스트 보강 지시

## 수리 결과
- r1: 14개 항목 지시 → 22/24 → fixture 힌트 2회 후 24/24, 오케스트레이터 재감사에서 3개 미흡
- r2: resource_caps·skill_cost_cooldown·turn_lock 보강 → C2 PASS, 재감사 통과
- 잔여 한계: resource_caps Battle 시나리오는 회복 15 상한을 실제로 넘기지 않음(함수 수준에서만 검증). country_no_stat_diff의 Battle 비교는 Battle.create에 국가 인자가 없어 구조적으로 자명.
- 시뮬 해석 주의: per_character_win_rate(복순 0.69)와 first_player_win_rate(0.69)가 같음 → 선공과 캐릭터 배정이 시드 교대에서 결합됐을 가능성(미확인).
