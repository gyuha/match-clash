# data/ 스키마

모든 파일은 UTF-8 JSON이며 최상위에 배열 하나를 담은 객체를 둔다. 엔진은 `effect.type`으로 효과를 분기하고 나머지 키는 파라미터로 읽는다.

## 핵심 규칙: 국가는 능력치 없음

`countries.json`은 순수 외형 데이터다. hp, attack, defense, stat, bonus 등 능력치 키를 넣지 않는다. 능력치는 캐릭터와 스킬이 정한다. 국가 선택은 국기, 색, 대사에만 영향을 준다.

## 파일별 스키마

| 파일 | 최상위 키 | 항목 필드 |
|---|---|---|
| countries.json | `countries` | id, name, flag_text, primary_color(#RRGGBB), intro_dialogue(문자열 배열 2~4줄) |
| characters.json | `characters` | id, name, country_id(출신), type, max_hp, passive_id, skill_id, ultimate_id, lines |
| skills.json | `skills` | id, name, kind(passive/skill/ultimate), cost, cooldown, description, effect |
| stages.json | `stages` | id, order, name, opponent_character_id, ai_difficulty(beginner/normal/advanced/expert), dialogue_before, dialogue_after, unlock_requires(이전 stage id 또는 null) |
| items.json | `items` | id, name, description, effect(국적 제한 없음) |
| events.json | `events` | id, name, description, choices[{id, text, results[]}] |

- 패시브는 cost 0, cooldown 0. 일반 스킬 cooldown 1, 필살기 cooldown 2(자신의 턴 기준).
- 참조 무결성: characters의 country_id·skill id, stages의 opponent_character_id는 각 파일에 존재해야 한다.

## 스킬 effect type

| type | 파라미터 | 의미 |
|---|---|---|
| combo_bonus_per_step | start_combo, per_step, max_bonus | start_combo 콤보부터 단계마다 per_step 추가 피해, 합계 max_bonus 상한 |
| drain_enemy_energy | amount | 상대 에너지를 최대 amount 감소(0 미만 불가) |
| clear_rows_adjacent | rows, orientation | 인접한 rows개 줄을 orientation(horizontal/vertical)으로 제거 |
| attack_block_bonus | per_block | 제거된 공격 블록 1개당 추가 피해 per_block(소수 유지, 최종 한 번 내림) |
| attack_buff_turn | multiplier | 현재 턴 attack_buff에 multiplier(0.25=+25%) 가산 |
| direct_damage | amount | 보호막을 거쳐 상대에게 amount 직접 피해 |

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

복순 이모 수치는 docs/03 기존 자산 그대로다. 빅 마이크는 수치 미확정이며 박 관장 계열 임시값이라 밸런스 검증이 필요하다. 스테이지 상대 배치와 난이도, 이벤트 수치는 임의 설정이다.
