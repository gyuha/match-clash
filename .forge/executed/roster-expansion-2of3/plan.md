<!-- forge-slug: roster-expansion-2of3 -->
<!-- task: 9 -->
<!-- part: 2/3 -->
<!-- tdd: on -->
# 로스터 확장 2/3 — 상태 효과 9종 추가와 스킬 교체

## 목표 / 비목표
- 목표: 보드를 건드리지 않는 상태 효과 9종을 엔진·AI·전투 UI에 추가하고, 파트 1에서 이 효과들을 목표로 임시 매핑해 둔 스킬을 실제 효과로 교체한다.
- 비목표:
  - 보드 효과(파트 3).
  - 승률 밴드 통과(파트 3 끝에서 강제). 이번에는 리그전 결과를 측정해 run 기록에 남기기만 한다.
  - 기존 6종 효과의 동작 변경.

## 기준 문서
- 용어: .forge/CONTEXT.md의 상태 효과, 임시 매핑, 대표 선수
- 관련 ADR: 없음
- 근거 문서: docs/02-combat-system.md §6(보호막 최대 20·지속, 회복 턴당 15, 투지), §7(스킬), docs/03의 최 경비·이 부장·국밥집 사장 설계 자산

### 확정된 결정
- 스킬 회복은 블록 회복의 턴당 상한 15 밖에서 따로 더한다. 최대 HP는 넘지 않는다. 예: 필살기 회복 15 + 초록 블록 6개 = 21 회복(HP 여유가 충분할 때). docs/02 §6의 미확정 문구를 이 규칙으로 바꾼다.
- 효과 9종과 파라미터:

| 종류 | type | 파라미터 | 동작 |
|---|---|---|---|
| 스킬 | heal_hp | amount | HP 회복(턴당 상한 밖, 최대 HP 이하) |
| 스킬 | gain_shield | amount | 보호막 획득(최대 20, 기존 지속 규칙) |
| 스킬 | gain_energy | amount | 에너지 획득(최대 30) |
| 스킬 | seal_enemy_skill | slot(skill/ultimate), turns | 상대의 다음 turns개 자기 턴 동안 해당 슬롯 사용 불가 |
| 스킬 | shield_reflect | shield, ratio, max | 보호막 획득 + 다음 상대 턴 흡수량 × ratio 반사(최대 max, 재반사 없음) |
| 패시브 | heal_block_bonus | per_block | 회복 블록당 회복 추가(턴당 상한 15 안) |
| 패시브 | guard_block_bonus | per_block | 방어 블록당 보호막 추가 |
| 패시브 | fury_gain_bonus | per_block | 투지 블록당 투지 추가 |
| 패시브 | enemy_energy_gain_reduce | amount | 상대 턴의 에너지 획득을 amount 줄임(0 미만 불가) |

- 봉인된 슬롯을 쓰려는 시도는 새 오류 코드로 거부하고 에너지를 차감하지 않는다. AI는 봉인된 슬롯을 고르지 않는다.

## 완료 정의(DoD)
1. `task test` → `FAIL` 0. 아래 테스트 ID가 PASS이며, 각 테스트는 명시된 시나리오의 기대값을 검사한다(ID만 출력하는 빈 테스트 금지 — qa-tests-sim 회고):
   - `heal_skill_outside_cap`: HP 50/100, heal_hp 15 사용 후 초록 6개 매치 → HP 71
   - `heal_skill_max_hp_clamp`: HP 95/100, heal_hp 15 → HP 100
   - `gain_shield_cap_20`: 보호막 12, gain_shield 15 → 보호막 20
   - `gain_energy_cap_30`: 에너지 25(비용 차감 후 기준), gain_energy 10 → 30
   - `seal_blocks_slot_one_turn`: 봉인 후 상대 턴에 해당 슬롯 사용 → 거부·에너지 불변, 그다음 상대 턴에는 허용
   - `shield_reflect_40pct_max8`: 보호막 15 + 반사, 상대 피해 30 → 흡수 15, 반사 6. 피해 50(보호막 20 상태) → 반사 8
   - `passive_heal_block_bonus`, `passive_guard_block_bonus`, `passive_fury_gain_bonus`, `passive_enemy_energy_reduce`: 각각 고정 보드에서 기대 수치 일치
   - `ai_never_uses_sealed_slot`: 봉인 상태에서 4개 난이도 AI가 해당 슬롯을 선택하지 않음
2. 임시 매핑 교체: `python3 -I -c "import json;s=json.load(open('data/skills.json'))['skills'];p={'heal_hp','gain_shield','gain_energy','seal_enemy_skill','shield_reflect','heal_block_bonus','guard_block_bonus','fury_gain_bonus','enemy_energy_gain_reduce'};r=[x['id'] for x in s if x.get('temp_mapping') and x.get('target_effect') in p];print('P2_REMAP_OK' if not r else r)"` → `P2_REMAP_OK`. (사전 상태: 파트 1 실행 전이라 temp_mapping 필드가 없어 통과함. 파트 1 봉인 후 실행 시점에는 실패해야 정상 — fg-run 승격 시 사전 상태 재확인)
3. `python3 -I tools/check_roster.py` → `ROSTER_OK`, `task ci` 통과, `bash .forge/loop-checks.sh all` C1~C5 PASS(새 테스트 ID를 C2_IDS에 추가).
4. `task sim-rr` 결과의 `unfinished` = 0, `games` = 1560. 선수별 승률 표를 run 기록에 남긴다(통과 조건 아님).
5. docs/02 §6 회복 문단이 위 결정으로 바뀌고, data/README.md의 효과 표에 9종이 추가됨.

## 작업 단위
- [ ] S1. 상태 효과 9종의 테스트를 DoD 1의 시나리오대로 먼저 작성한다 — 완료 기준: 새 테스트가 모두 FAIL(엔진 미구현)로 실행됨
- [ ] S2. 엔진(battle.gd, combat_math.gd)에 스킬 효과 5종과 패시브 4종, 봉인 상태와 오류 코드, 반사 처리를 구현한다 — 완료 기준: DoD 1의 엔진 테스트 PASS (depends: S1)
- [ ] S3. AI(ai_player.gd)가 9종을 평가하고 봉인 슬롯을 건너뛰게 한다. 전투 UI(ui/battle.gd)에 새 전투 이벤트 연출(회복·보호막·에너지 숫자, 봉인 표시, 반사)을 추가한다 — 완료 기준: `ai_never_uses_sealed_slot` PASS, `task smoke` 통과 (depends: S2)
- [ ] S4. skills.json에서 target_effect가 9종인 임시 매핑 스킬을 실제 효과로 바꾸고 temp_mapping을 제거한다. docs/03 '현재 구현' 칸, docs/02 §6, data/README.md를 갱신한다 — 완료 기준: DoD 2·5 통과 (depends: S3)
- [ ] S5. C2_IDS 갱신, 전체 검사와 리그전 시뮬레이션 실행 — 완료 기준: DoD 3·4 통과 (depends: S4)
