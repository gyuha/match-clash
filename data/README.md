# data/ 스키마

모든 파일은 UTF-8 JSON이며 최상위에 배열 하나를 담은 객체를 둔다. 엔진은 `effect.type`으로 효과를 분기하고 나머지 키는 파라미터로 읽는다.

## 핵심 규칙: 국가는 능력치 없음

`countries.json`은 순수 외형 데이터다. hp, attack, defense, stat, bonus 등 능력치 키를 넣지 않는다. 능력치는 캐릭터와 스킬이 정한다. 국가 선택은 국기, 색, 대사에만 영향을 준다.

## 파일별 스키마

| 파일 | 최상위 키 | 항목 필드 |
|---|---|---|
| countries.json | `countries` | id, name, flag_text, primary_color(#RRGGBB), intro_dialogue(문자열 배열 2~4줄) |
| characters.json | `characters` | id, name, country_id(출신), gender(male/female), job(직업), type(아래 전투 유형), max_hp, passive_id, skill_id, ultimate_id, motto(한 줄 소개), lines(대사 3줄, 첫 줄이 대표 대사) |
| skills.json | `skills` | id, name, kind(passive/skill/ultimate), cost, cooldown, description(현재 effect가 실제로 하는 일), effect |
| stages.json | `stages` | id, order, name, opponent_character_id, ai_difficulty(beginner/normal/advanced/expert), dialogue_before, dialogue_after, unlock_requires(이전 stage id 또는 null) |
| items.json | `items` | id, name, description, effect(국적 제한 없음) |
| events.json | `events` | id, name, description, choices[{id, text, results[]}] |

- 패시브는 cost 0, cooldown 0. 일반 스킬 cost 8~12·cooldown 1, 필살기 cost 20~30·cooldown 2(자신의 턴 기준).
- 국가마다 gender가 male 1명, female 1명인 대표 선수를 둔다. 검사: `python3 -I tools/check_roster.py`.
- 참조 무결성: characters의 country_id·skill id, stages의 opponent_character_id는 각 파일에 존재해야 한다.

## 전투 유형(type)

characters.json의 `type`은 아래 10종만 쓴다. UI 표시명도 같다.

| type | 표시명 |
|---|---|
| attack | 공격형 |
| chain | 연쇄형 |
| bomb | 폭탄형 |
| area | 범위형 |
| heal | 회복형 |
| defense | 방어형 |
| counter | 반격형 |
| control | 조작형 |
| disrupt | 방해형 |
| energy | 에너지형 |

## 스킬 effect type

| type | 파라미터 | 의미 |
|---|---|---|
| combo_bonus_per_step | start_combo, per_step, max_bonus | start_combo 콤보부터 단계마다 per_step 추가 피해, 합계 max_bonus 상한 |
| drain_enemy_energy | amount | 상대 에너지를 최대 amount 감소(0 미만 불가) |
| clear_rows_adjacent | rows, orientation | 인접한 rows개 줄을 orientation(horizontal/vertical)으로 제거 |
| attack_block_bonus | per_block | 제거된 공격 블록 1개당 추가 피해 per_block(소수 유지, 최종 한 번 내림) |
| attack_buff_turn | multiplier | 현재 턴 attack_buff에 multiplier(0.25=+25%) 가산 |
| direct_damage | amount | 보호막을 거쳐 상대에게 amount 직접 피해 |
| heal_hp | amount | 자신 HP amount 회복. 블록 회복의 턴당 상한 15 밖에서 따로 더하며 최대 HP 이하 |
| gain_shield | amount | 자신 보호막 amount 획득(총량 최대 20, 기존 지속 규칙: 다음 자신의 턴 종료까지) |
| gain_energy | amount | 비용 차감 후 자신 에너지 +amount(최대 30) |
| seal_enemy_skill | slot(skill/ultimate), turns | 상대의 다음 turns개 자기 턴 동안 상대의 slot 슬롯 사용 불가. 봉인된 슬롯 사용 시도는 거부되고 에너지를 차감하지 않음 |
| shield_reflect | shield, ratio, max | 보호막 shield 획득. 다음 상대 턴에 보호막이 흡수한 피해 × ratio(내림, 최대 max)를 공격자 HP에 직접 반사. 재반사 없음 |
| heal_block_bonus | per_block | 회복 블록 n개 제거 시 회복량 n + ⌊n × per_block⌋(턴당 회복 상한 15 안) |
| guard_block_bonus | per_block | 방어 블록 n개 제거 시 보호막 n + ⌊n × per_block⌋(최대 20) |
| fury_gain_bonus | per_block | 투지 블록 n개 제거 시 투지 n + ⌊n × per_block⌋(최대 10) |
| enemy_energy_gain_reduce | amount | 상대 턴에 블록 제거로 얻는 에너지(5매치 아이템 보너스 포함)를 amount 줄임(0 미만 불가). 스킬 gain_energy에는 적용 안 함 |
| convert_blocks | count, to_color(R/B/G/Y/P) | 무작위 일반 블록 count개(이미 to_color인 블록 제외)를 to_color로 바꾼 뒤 매치·연쇄 처리. 스킬 집계에 들어가며 제거된 에너지 블록은 에너지를 주지 않음 |
| spawn_special | special(line_h/line_v/area/color_bomb), count | 무작위 일반 블록 count개를 사용자 소유 special로 바꿈. 기존 보호 규칙 적용(생성 턴 자동 발동 없음, 상대 다음 턴 직접 교환·일반 매치 불가) |
| lock_blocks | count, turns | 무작위 일반 블록 count개를 상대의 다음 turns개 자기 턴이 끝날 때까지 잠금. 잠긴 블록은 누구도 교환할 수 없음(건 턴부터 적용) |
| place_obstacles | count | 무작위 일반 블록 count개를 장애물로 바꿈. 장애물은 교환·매치 불가, 인접 제거·폭발·스킬 범위로 제거, N에서 제외 |
| clear_area | size | 대상 `{"index": y*8+x}` 칸 중심 size×size 제거(경계에서는 안쪽으로 밀어 크기 유지). 대상이 없거나 범위 밖이면 거부(에너지 차감 없음) |

엔진은 패시브 슬롯에서 combo_bonus_per_step·attack_block_bonus·heal_block_bonus·guard_block_bonus·fury_gain_bonus·enemy_energy_gain_reduce만, 일반 스킬·필살기 슬롯에서 나머지 14종만 처리한다.

"무작위 일반 블록"은 특수·장애물이 아닌 칸(잠긴 블록 포함)이며 전투 RNG로 고른다. 같은 시드·같은 보드면 같은 칸이 나온다. 후보가 count보다 적으면 있는 만큼만 적용한다. 대상 선택 UI는 clear_rows_adjacent·clear_area의 인덱스 지정뿐이다. 보드 효과 스킬 뒤 유효 수가 0이면 즉시 재배치한다(docs/02 §8).

## 아이템 effect type

| type | 파라미터 | 의미 |
|---|---|---|
| combo_damage_bonus | min_combo, bonus | min_combo 이상일 때 item_bonus에 bonus 가산 |
| attack_block_damage_bonus | amount | 공격 블록 피해 +amount |
| match5_energy_bonus | amount | 5매치(이상) 시 에너지 +amount |
| max_hp_bonus | amount | 최대 HP +amount |
| start_energy_bonus | amount | 전투 시작 에너지 +amount |

## 이벤트 result type

| type | 파라미터 | 의미 |
|---|---|---|
| heal_hp | amount | HP 회복(최대 HP 초과 불가) |
| lose_hp | amount | HP 감소(최소 1) |
| max_hp_bonus | amount | 원정 동안 최대 HP +amount |
| grant_item | item_id | items.json의 아이템 지급 |
| next_battle_start_energy_penalty | amount | 다음 전투 시작 에너지 -amount(최소 0) |

## 수치 출처

복순 이모 수치는 docs/03 기존 자산 그대로다. 빅 마이크는 수치 미확정이며 박 관장 계열 임시값이라 밸런스 검증이 필요하다. 나머지 38명의 수치는 기존 두 선수 근처의 초안이며 밸런스 검증 전이다. 스테이지 상대 배치와 난이도, 이벤트 수치는 임의 설정이다.
