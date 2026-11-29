# scripts/ai — 전투 AI

순수 GDScript(RefCounted). 입력은 `Battle.get_public_state()`뿐이다. 보드 해석과 정산은 `scripts/core`의 `PuzzleResolver`와 `CombatMath`를 재사용한다.

## API

```gdscript
var ai := AiPlayer.new(difficulty: String, seed: int)   # "beginner" | "normal" | "advanced" | "expert"
ai.choose_action(public_state: Dictionary) -> Dictionary
# -> {skill: {slot: "skill"|"ultimate", id: String, target?: {index}} | null,
#     swap:  {a: Vector2i, b: Vector2i} | null}
```

- 반환된 행동은 그 공개 상태에서 Battle이 받아들이는 유효 행동이다. 에너지, 쿨다운, 이번 턴 스킬 사용 여부를 확인하고, 교환은 `find_valid_moves` 결과에서만 고른다.
- `skill`이 보드를 바꾸는 효과(`clear_rows_adjacent`)이면 `swap = null`이다. 스킬을 적용하면 Battle RNG로 리필되어 보드가 바뀌므로 AI가 미리 교환을 정할 수 없다. 호출자는 스킬을 적용한 뒤 새 공개 상태로 `choose_action`을 다시 호출한다. 이때 `skill_used_this_turn = true`라 스킬은 다시 고르지 않는다.

### 호출 순서

호출자는 AI 행동을 받아 스킬이 있으면 먼저 적용하고, 교환이 있으면 적용해 턴을 끝낸다. 교환이 없으면 다시 묻는다. 최대 2회 질의로 턴이 끝난다.

```
choose_action → skill 있으면 use_skill → swap 있으면 swap(턴 종료)
                                          ↓ swap = null
                                   choose_action 재호출 → swap
```

```gdscript
while true:
    var st := battle.get_public_state()
    var act := ai.choose_action(st)
    if act.skill != null:
        battle.use_skill(st.current_actor, act.skill.slot, act.skill.get("target", {}))
    if act.swap != null:
        battle.swap(st.current_actor, act.swap.a, act.swap.b)
        break
```

## 난이도별 평가

| 난이도 | 수 선택 | 스킬 |
|---|---|---|
| beginner | 유효 수 무작위 | 사용 가능하면 50% 확률로 무작위 사용. 줄 제거 위치도 무작위 |
| normal | 즉시 제거(1단계 `removed`)만으로 예상 피해 계산 → 최대 | 아래 스킬 휴리스틱(에너지 절약 조건 완화) |
| advanced | 전체 해석(연쇄 포함) 2샘플 평균. 피해 + 보호막·회복·에너지·투지 가치 + 생성 특수 가치 | 아래 스킬 휴리스틱 |
| expert | advanced 점수 상위 4수에 대해 상대 최선 응수(즉시 피해)를 빼는 2-ply: `score − 0.6 × 상대 최선` | advanced와 같음 |

피해 추정은 `CombatMath.compute`에 N, R, Chain, 패시브 보너스(캐릭터 데이터), 투지 준비 상태, 상대 보호막을 넣어 계산한다. 점수는 `hp_damage + 0.3 × absorbed`이고, KO가 가능하면 +1000이다.

advanced/expert 가치 가중치:

| 항목 | 가중치 |
|---|---|
| 보호막 획득(상한 반영) | 0.6 |
| 회복(상한 반영) | 0.6, HP 40% 미만이면 1.2 |
| 에너지 획득(상한 반영) | 0.3 |
| 투지 획득(상한 반영) | 0.4 |
| 특수 생성 | line 3, area 4, color_bomb 6 |

스킬 휴리스틱(normal 이상): 필살기를 먼저 확인한다.
- `direct_damage`: 쓸 수 있으면 사용한다.
- `clear_rows_adjacent`: 쓸 수 있으면 사용한다. 대상은 줄별 1단계 제거 기준 N+R이 최대인 시작 줄이다.
- `drain_enemy_energy`: 상대 에너지 ≥ 4이고, 필살기가 쿨다운이거나 normal이거나 상대 에너지 ≥ 15일 때 사용한다.
- `attack_buff_turn`: 최선 수 예상 피해 ≥ 8이면서 (필살기 쿨다운 또는 normal)일 때, 또는 예상 피해 ≥ 15일 때 사용한다.

## 정보 제한 규칙

- Battle 내부(`_rng`, `_sides`, `_board`)에 접근하지 않는다. 입력은 공개 상태 Dictionary뿐이고, 보드는 그 안의 **복사본**만 쓴다(시뮬레이션마다 다시 `duplicate()`).
- 리필은 미지 정보다. AI 전용 `PuzzleRng`로 샘플링하며, 이 RNG의 시드는 결정마다 `hash(AI 시드, 난이도, turn, actor, board.to_rows(), skill_used_this_turn)`이다. 그래서:
  - Battle RNG 상태는 `choose_action` 전후로 같다.
  - 같은 공개 상태와 같은 AI 시드면 같은 결정을 내린다(인스턴스 내부 상태 없음).
- 상대의 아이템은 공개 상태에 없으므로 평가에 넣지 않는다(패시브는 캐릭터 데이터에서 읽는다).

## 측정 (헤드리스, /tmp 스크립트)

| 대전 (10판, 캐릭터·선공 교대) | 결과 |
|---|---|
| beginner vs beginner | 6-4 |
| normal vs beginner | 8-2 |
| advanced vs beginner | 10-0 |
| expert vs beginner | 10-0 |
| expert vs normal | 8-2 |
| expert vs advanced | 4-6 (별도 20판에서는 11-9, 사실상 동급) |

평균 결정 시간: beginner 1.1ms, normal 11.6ms, advanced 24.3ms, expert 64.1ms.

## 임시 결정

1. 보드를 바꾸는 스킬은 교환과 함께 반환하지 않고 재질의 방식으로 처리한다.
2. 교환 방향은 `find_valid_moves`의 (a → b, b는 a의 오른쪽/아래) 한 방향만 평가한다. 특수 생성 위치가 달라질 수 있는 반대 방향은 평가하지 않는다.
3. expert의 상대 응수는 즉시 피해만 본다. 내 수 이후 리필은 AI RNG 1회 샘플이다.
4. 2-ply 페널티는 리필 불확실성 때문에 advanced 대비 이점이 통계적으로 유의하지 않다. 강화가 필요하면 샘플 수 증가나 반대 방향 평가를 검토한다.
