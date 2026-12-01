# scripts/core — 퍼즐 보드 엔진

순수 GDScript(RefCounted) 퍼즐 엔진. 노드/씬 의존 없음. 전투 수치(피해·보호막 등)는 계산하지 않고, 전투 엔진이 쓸 제거 집계와 UI가 재생할 이벤트만 만든다.

| 파일 | class_name | 역할 |
|---|---|---|
| `rng.gd` | `PuzzleRng` | 시드 RNG, 상태 저장/복원/복제, 테스트용 리필 색 큐 |
| `board.gd` | `Board` | 보드 데이터, 시작판 생성, 테스트 레이아웃, 매치 판정, 교환 검증, 유효 수 탐색, 재배치 |
| `resolver.gd` | `PuzzleResolver` | 교환/스킬 제거 → 매치 → 특수 생성·발동 → 제거 → 낙하 → 리필 → 연쇄 |

## 좌표계와 데이터

- `Vector2i(x, y)`: x = 열 0..7, y = 행 0..6, **y=0이 위쪽**. 낙하는 y 증가 방향.
- 색(int): `Board.POWER=0`(R 빨강), `GUARD=1`(B 파랑), `VITAL=2`(G 초록), `FURY=3`(Y 노랑), `ENERGY=4`(P 보라), `Board.NO_COLOR=-1`(컬러 폭탄).
- 특수(String): `"none"`, `"line_h"`, `"line_v"`, `"area"`, `"color_bomb"`, `"obstacle"` (`Board.SP_NONE/LINE_H/LINE_V/AREA/COLOR_BOMB/SP_OBSTACLE`). 장애물은 `color = NO_COLOR`.
- 셀: `null`(처리 중 빈칸) 또는

```gdscript
{id:int, color:int, special:String, owner:int, created_turn:int, protected_until:int, locked_until:int}
```

`locked_until`은 잠금(lock_blocks) 만료 턴이다. `turn <= locked_until`이면 그 칸을 포함한 교환이 막힌다(행동자 무관). `-1`이면 잠금 없음.

`id`는 보드 안에서 유일한 블록 식별자. 낙하·변환 시 유지되므로 UI가 스프라이트를 추적할 수 있다. 특수로 변환된 칸은 원래 블록 id를 유지한다. `owner=-1`이면 보호 없음.

## PuzzleRng

```gdscript
PuzzleRng.new(seed: int = 0)
randi_range(from: int, to: int) -> int
next_color() -> int                 # 리필 색, 5색 각 20%. 큐가 있으면 큐 우선
queue_colors(colors: Array)         # 테스트용: int 또는 "R","B","G","Y","P"
shuffle(arr: Array)                 # Fisher-Yates, 제자리
get_state() -> Dictionary           # {seed, state, queue}
set_state(s: Dictionary)
duplicate() -> PuzzleRng
```

## Board

```gdscript
Board.new(w := 8, h := 7)
static create_start(rng: PuzzleRng, w := 8, h := 7) -> Board   # 자동 매치 0, 유효 교환 ≥ 5, 특수 없음
static from_rows(rows: Array) -> Board                         # 테스트 레이아웃
to_rows() -> Array                                             # from_rows 형식(공백 구분 토큰)
duplicate() -> Board                                           # 깊은 복사 (AI 시뮬레이션용)

in_bounds(p) / get_cell(p) / set_cell(p, cell) / color_at(p) / special_at(p)
make_cell(color, special := "none", owner := -1, created_turn := -1) -> Dictionary
place_special(p, special, color, owner := -1, created_turn := -1)   # 테스트/스킬용, id 유지
static is_adjacent(a, b) -> bool

static is_fresh(cell, turn) -> bool            # 생성 턴
static is_locked(cell, turn, actor) -> bool    # 다음 상대 턴
static is_protected(cell, turn, actor) -> bool # fresh or locked
static is_swap_locked(cell, turn) -> bool      # turn <= locked_until (lock_blocks 잠금)
can_match(p, turn, actor) -> bool

find_matches(turn := 0, actor := -1) -> Array  # [{color, cells, h_runs, v_runs}]
has_match(turn := 0, actor := -1) -> bool
check_swap(a, b, turn := 0, actor := -1) -> Dictionary   # {valid, reason, kind}, 보드 불변
find_valid_moves(turn := 0, actor := -1) -> Array        # [{a, b, kind}], b는 a의 오른쪽/아래
reshuffle(rng, turn := 0, actor := -1) -> Dictionary     # {moves:[{from,to,id}], recolored:[{pos,color,id}]}
```

`from_rows` 토큰: 공백 없는 문자열은 한 글자 = 한 칸, 공백이 있으면 공백으로 구분한다.

| 토큰 | 의미 |
|---|---|
| `R B G Y P` | 일반 블록 |
| `Rh` / `Gv` / `Ba` | 해당 색의 line_h / line_v / area |
| `*` 또는 `C` | color_bomb |
| `#` | 장애물 |
| `.` | 빈칸 |

`from_rows`로 만든 특수는 소유자가 없는 공용 블록이다. 보호 상태 시나리오는 `place_special(p, sp, color, owner, created_turn)`로 만든다. 보드 크기는 행 수와 행 길이에서 정해지며 8×7이 아니어도 된다.

`check_swap`의 `reason`: `"out_of_bounds" | "not_adjacent" | "empty" | "obstacle" | "locked" | "protected" | "no_match" | ""`. 판정 순서도 이와 같다. `kind`: `"match"`(일반끼리), `"special"`(특수+일반), `"combo"`(특수+특수).

## PuzzleResolver

```gdscript
static resolve_swap(board, a: Vector2i, b: Vector2i, rng, turn: int, actor: int) -> Dictionary
static resolve_removal(board, positions: Array, rng, turn, actor, from_skill := true) -> Dictionary
static resolve_matches(board, rng, turn, actor, from_skill := true) -> Dictionary   # 보드에 이미 생긴 매치만 연쇄 해석
static ensure_playable(board, rng, turn, actor) -> Dictionary   # {reshuffled, event}
static effect_cells(board, special, pos) -> Array               # 단일 특수의 폭발 범위
const MAX_CHAIN := 50
```

- `resolve_swap`: **a의 블록을 b로 드래그**한 것으로 본다. 이동 블록의 최종 위치는 b, 교환 상대의 최종 위치는 a. 무효면 보드와 rng를 건드리지 않고 `valid=false`, `reason`만 채워 반환한다. 턴 소비 여부는 전투 엔진이 판단한다.
- `resolve_removal`: 스킬 등의 지정 칸 제거. 보드 밖 좌표는 무시한다. 범위 안의 특수는 간접 폭발로 발동한다. `totals.from_skill = true`.
- `resolve_matches`: 스킬이 블록 색을 바꾼 뒤(convert_blocks) 생긴 매치를 1단계부터 연쇄까지 해석한다. 매치가 없으면 이벤트 없이 `chain = 0`인 빈 집계를 반환한다. 생성되는 특수의 위치는 이동 블록이 없으므로 T/L 교차점 → 그룹 중앙 순이다.
- `ensure_playable`: 턴 시작 시 호출한다. 해당 `turn/actor` 기준 유효 수가 없으면 재배치한다.
- `turn`은 전역 턴 번호(행동마다 +1), `actor`는 행동자 id(0, 1 등 ≥ 0).

### 해석 흐름

교환이 유효하면 보드에서 두 블록을 바꾼 뒤 단계(stage)를 반복한다. 각 단계는 매치 그룹 판정과 특수 생성 계획, 폭발 연쇄를 포함한 제거 집합 계산, 특수 생성 적용, 제거, 낙하와 리필 순서로 진행한다. 낙하 후 매치가 남아 있으면 Chain을 1 올리고 다음 단계를 진행한다. 1단계에만 교환에서 나온 발동(특수 교환, 조합)이 들어간다.

```mermaid
flowchart TD
  A[check_swap] -->|무효| X[valid=false 반환, 보드 불변]
  A -->|유효| B[교환 적용 + swap 이벤트]
  B --> C[1단계 seed: 특수 발동/조합 설정]
  C --> D[find_matches → 그룹별 특수 계획]
  D --> E[제거 집합 + 폭발 큐 BFS]
  E --> F[special_created 적용]
  F --> G[removed]
  G --> H[fall + refill]
  H --> I{has_match?}
  I -->|예, chain < 50| J[chain+1] --> D
  I -->|예, chain = 50| K[chain_capped=true 중단]
  I -->|아니오| L[결과 반환]
  style X fill:#f8d7da,stroke:#c0392b
  style K fill:#fff3cd,stroke:#b7950b
  style L fill:#d4edda,stroke:#1e8449
```

### 결과 Dictionary

```gdscript
{
  valid: bool, reason: String, kind: String,
  events: [ ... 순서대로 재생 ... ],
  totals: {
    removed_by_color: [R, B, G, Y, P],   # 색별 제거 수
    colorless_removed: int,              # 컬러 폭탄 자체 제거 수
    n: int,                              # N = 총 제거 수 (특수·무색 포함, 변환 칸 제외)
    r: int,                              # R = POWER 제거 수
    specials_removed: int, specials_created: int, specials_triggered: int,
    chain: int,                          # 최종 Chain (1단계 = 1)
    chain_capped: bool, from_skill: bool,
    obstacles_cleared: int,              # 제거된 장애물 수 (n·색·무색·특수 집계에 넣지 않음)
  }
}
```

이벤트는 모두 `type`과 `chain`(swap/reshuffle은 0)을 가진다.

| type | 필드 |
|---|---|
| `swap` | `a, b, kind` |
| `special_converted` | `cells:[{pos, special, color, id}]` — 컬러+라인/범위 조합에서 변환된 칸 |
| `match_groups` | `groups:[{color, cells:[Vector2i], special}]` — `special`은 이 그룹이 만드는 특수 |
| `special_triggered` | `pos, special, color, by, cells` — `by`: `swap`/`combo`/`match`/`explosion`/`skill`. 조합은 `special`이 `"line+line"`, `"line+area"`, `"area+area"`, `"color+line"`, `"color+area"`, `"color+color"`. 스킬 제거는 `pos=(-1,-1)`, `special="skill"` |
| `special_created` | `pos, special, color, owner, id` |
| `removed` | `cells:[{pos, color, special, id}]` — 한 단계의 중복 없는 제거 목록. 장애물도 `special="obstacle"`, `color=-1`로 들어간다 |
| `fall` | `moves:[{from, to, id}]` |
| `refill` | `spawns:[{pos, color, id, from_y}]` — `from_y`는 애니메이션 시작용 가상 행(음수) |
| `reshuffle` | `moves:[{from,to,id}], recolored:[{pos,color,id}]` (`ensure_playable`의 `event`) |

단계마다 이벤트 순서: `match_groups` → `special_triggered`* → `special_created`* → `removed` → `fall` → `refill`. 1단계 앞에는 `swap`이 오고, 컬러+라인/범위 조합이면 `special_converted`가 뒤따른다.

## 규칙 구현 요약

- **매치 그룹**: 가로·세로 3+ run을 찾고, 셀을 공유하는 같은 색 run을 하나의 그룹으로 합친다(나란히 붙었지만 셀을 공유하지 않는 run은 별개 그룹).
- **특수 종류**(그룹당 하나, 컬러 > 범위 > 라인): 어떤 run이든 5+ → color_bomb. 가로 run과 세로 run이 모두 있으면(T/L/+) → area. 가로 4 → line_h, 세로 4 → line_v.
- **생성 위치**: 이동 블록 최종 위치(b) → 교환 상대 위치(a) → T/L 교차점 → 그룹 중앙. 그룹 안의 특수가 아닌 칸만 후보로 쓴다. 후보가 없으면 생성하지 않는다. 변환된 칸은 제거 수에서 뺀다.
- **발동**: line_h는 행 전체, line_v는 열 전체, area는 3×3, color_bomb 교환은 교환 상대 색 전체를 제거한다. 라인·범위 특수와 일반 블록을 교환하면 매치 없이도 유효하며, 특수는 **이동 후 위치**에서 발동한다. 같은 교환으로 일반 매치도 생기면 같은 1단계에서 함께 처리한다.
- **조합**(중심 = b): 라인+라인은 b의 행과 열, 라인+범위는 b 중심 3행과 3열, 범위+범위는 5×5, 컬러+컬러는 전체를 제거한다. 컬러+라인/범위는 상대 특수의 색을 가진 일반 블록을 모두 변환한 뒤 그 색 전체를 발동한다. 교환된 두 특수는 조합 효과 하나로 소비된다.
- **연쇄 폭발**: 폭발 범위 안의 특수는 같은 단계에서 BFS로 발동한다(위치당 1회). 제거 집합은 합집합이라 교집합은 한 번만 제거된다. 모든 범위는 보드 경계에서 잘린다.
- **소유권/보호**: 생성 시 `owner=actor`, `created_turn=turn`, `protected_until=turn+2`.
  - fresh(`turn == created_turn`): 매치 대상이 아니며 폭발에도 제거·발동되지 않고 남는다.
  - locked(`created_turn < turn < protected_until` 이고 `actor != owner`): 직접 교환과 일반 매치 대상이 아니다. 간접 폭발로는 발동한다.
  - 생성자가 다시 행동하는 턴(`actor == owner`, `turn > created_turn`)이나 `protected_until` 이후에는 공용이 된다.
- **잠금**: `locked_until >= turn`인 칸은 교환할 수 없고(`reason "locked"`), 유효 수 탐색에서도 빠진다. 매치·폭발·낙하는 일반 블록과 같다.
- **장애물**: 교환할 수 없고(`reason "obstacle"`), 무색이라 매치되지 않는다. 같은 단계에서 제거되는 칸(매치·폭발·스킬 제거, 특수로 변환되어 남는 칸은 제외)과 상하좌우로 인접하면 함께 제거된다. 폭발·스킬 범위 안에 있으면 직접 제거되며, 특수처럼 발동하지는 않는다. 장애물끼리는 인접 제거가 전파되지 않는다. 제거된 장애물은 `obstacles_cleared`에만 센다. 낙하는 일반 블록과 같다.
- **낙하/리필**: 열별로 아래로 압축한다. 리필 rng 소비 순서는 열 왼쪽→오른쪽, 열 안에서 위(y=0)→아래다. `queue_colors`로 리필 색을 이 순서대로 주입할 수 있다.

## 임시 결정 (기획 미결 항목에 대해 이 엔진이 정한 규칙)

1. **그룹 중앙 동률**: 그룹 좌표 평균에 가장 가까운 칸을 고른다. 동률이면 y가 작은 칸(위쪽), 그다음 x가 작은 칸(왼쪽). 예: 세로 4 (y=0..3)이면 y=1.
2. **T/L 교차점 여러 개**: 교차점 중 위 1번 규칙으로 고른다.
3. **무한 연쇄 안전장치**: `MAX_CHAIN = 50`. 50단계 후에도 매치가 남으면 중단하고 `totals.chain_capped = true`. 남은 매치는 보드에 그대로 둔다(다음 해석 때 정리됨). 일반 rng로는 사실상 도달하지 않는다.
4. **생성 턴 충돌**: 생성 턴의 특수(fresh)는 같은 턴의 다른 폭발에 맞아도 제거되거나 발동되지 않는다.
5. **보호 해제 판정**: 턴 번호와 행동자 id로 판정한다(`turn > created_turn && actor == owner`이면 해제, 아니면 `turn < created_turn+2` 동안 보호). 턴이 번갈아 진행된다고 가정한다.
6. **간접 발동된 컬러 폭탄**(교환 상대 색 없음): 보드에서 가장 많은 색 전체를 제거한다. 동률이면 낮은 색 번호(R<B<G<Y<P).
7. **컬러+라인 변환 방향**: 변환 칸 `(x+y)` 짝수면 line_h, 홀수면 line_v(rng 비사용).
8. **컬러+라인/범위 변환 대상**: 그 색의 **일반** 블록만 변환한다. 이미 특수인 같은 색 블록은 자기 효과로 발동한다(fresh는 제외). 변환된 블록은 소유자 없음이고 `specials_removed`에 포함된다.
9. **조합 중심**: 이동 블록 최종 위치 b.
10. **특수 교환 + 일반 매치 동시 발생**: 같은 1단계에서 함께 처리한다.
11. **재배치**: 특수와 장애물은 제자리에 두고 일반 블록 위치만 셔플한다. 잠금은 블록에 붙어 있어 블록과 함께 옮겨지고 만료 턴도 유지된다. 200회 실패하면 일반 블록 색을 rng로 재추첨한다(최대 200회 더). 조건은 매치 없음과 해당 turn/actor 기준 유효 수 ≥ 1. 진행 중 재배치는 유효 수 1개만 보장한다(시작판만 ≥ 5).
12. **시작판**: 왼쪽 2칸·위 2칸과 3매치가 되는 색을 빼고 균등 추첨한다. 유효 교환 < 5이면 같은 rng로 다시 생성한다(시작판은 20% 균등 분포가 아니다).
13. **스킬 제거 Chain**: `resolve_removal`도 1단계를 Chain 1로 센다. 교환 연쇄와 합산할지는 전투 엔진이 정한다.
14. **N 집계**: 단계마다 제거된 모든 블록(특수, 무색 컬러 폭탄 포함)을 센다. 특수로 변환되어 남은 칸과 장애물은 세지 않는다.

---

# 전투 엔진

| 파일 | class_name | 역할 |
|---|---|---|
| `combat_math.gd` | `CombatMath` | 피해·자원 정산 순수 정적 함수 |
| `game_data.gd` | `GameData` | `res://data/*.json` 로더 (FileAccess, 정적 캐시) |
| `battle.gd` | `Battle` | 턴 상태 머신, 스킬, 교환, 정산 적용, 승패 |

## CombatMath

```gdscript
base_damage(n, r, chain) -> int               # N + R + max(0, Chain-1)
combo_bonus(chain) -> int                     # max(0, Chain-1)
combo_label(chain) -> String                  # "", "", DOUBLE, TRIPLE, GREAT, AMAZING, 6+ CRAZY
raw_damage(base, passive_bonus, item_bonus, skill_damage, attack_buff, fury_active) -> float
soft_cap(raw) -> float                        # 30까지 100%, 30~60 60%, 60 초과 35%
final_damage(raw) -> int                      # floor(soft_cap(raw)), 소수는 끝에서 한 번만 내림
apply_shield(final, shield) -> {absorbed, hp_damage}
compute({n, r, chain, passive_bonus, item_bonus, skill_damage, attack_buff, fury_active, target_shield})
    -> {base, raw, soft, final, absorbed, hp_damage}
combo_step_bonus(chain, start_combo, per_step, max_bonus) -> float
shield_gain(current, guard_blocks) / heal_amount(hp, max_hp, vital_blocks)
energy_after(energy, gain) / fury_after(fury, gain)
reflect_damage(absorbed, ratio, max) -> int  # clamp(floor(absorbed × ratio), 0, max)
```

상수: `MAX_SHIELD=20`, `MAX_ENERGY=30`, `MAX_FURY=10`, `HEAL_CAP_PER_TURN=15`, `FURY_MULTIPLIER=1.5`, `ENERGY_PER_BLOCK=2`.

확인한 값: N15/R6/Chain4 → 24(보호막 5면 HP 19), 투지 발동 시 raw 36 → 33.6 → 33(HP 28), raw 80 → 55, raw 30 → 30, raw 60 → 48.

## GameData

```gdscript
GameData.list("characters" | "countries" | "skills" | "items" | "stages" | "events") -> Array
GameData.find(key, id) -> Dictionary        # 없으면 {}
GameData.character(id) / skill(id) / item(id)
GameData.counts() -> Dictionary
GameData.clear_cache()
```

## Battle

```gdscript
Battle.create(character_ids: Array, seed: int, options := {}) -> Battle
#   options.board_rows: Array   — Board.from_rows 레이아웃 (없으면 시드 시작판)
#   options.first_actor: int    — 기본 0
#   options.items: [[id..],[id..]] — 원정 모드 아이템 (기본 없음)
#   options.max_rounds: int     — 기본 30
use_skill(actor, slot: "skill"|"ultimate", target := {}) -> Dictionary
swap(actor, a: Vector2i, b: Vector2i) -> Dictionary
get_public_state() -> Dictionary
get_round() -> int
start_events: Dictionary        # 생성 직후 첫 턴 시작 이벤트 {board_events, combat_events}
```

- 국가는 입력하지 않는다. 캐릭터 id만 받는다. 캐릭터 능력치는 `characters.json`의 `max_hp`, 패시브, 스킬에서 온다.
- 시드 RNG는 Battle 내부(`_rng`)에만 있다. `get_public_state()`에는 보드 **복사본**만 들어 있어 AI가 미래 리필을 읽을 수 없다.
- `turn`은 1부터 시작해 행동마다 1씩 오르는 전역 번호다. 라운드는 `(turn+1)/2`이고, 양측이 한 턴씩 행동하면 1라운드다.

### 결과 코드

모든 입력 함수는 `{ok, code, reason, board_events, combat_events}`를 반환한다. `swap`이 성공하면 `over`와 `winner`도 들어 있다.

| code | 의미 |
|---|---|
| `ok` | 처리됨 |
| `not_your_turn` | 현재 행동자가 아님 |
| `busy` | 처리 중(재진입) 또는 입력 대기 상태가 아님 |
| `battle_over` | 전투 종료 후 입력 |
| `invalid_swap` | 무효 교환. `reason`은 Board.check_swap의 reason. 보드 복원, 턴 미소비, 이미 쓴 스킬의 효과와 비용은 유지 |
| `skill_already_used` | 이번 턴에 이미 스킬 사용 |
| `not_enough_energy` / `cooldown` | 에너지 부족 / 쿨다운 중 |
| `invalid_target` | clear_rows_adjacent / clear_area의 `target.index`가 없거나 범위 밖. 에너지·쿨다운 불변 |
| `unknown_skill` | slot 오류 |
| `skill_sealed` | 상대의 seal_enemy_skill로 봉인된 슬롯. 에너지·쿨다운 불변 (`Battle.ERR_SKILL_SEALED`) |

### 턴 흐름

`create`가 첫 턴을 시작한다. 턴 시작 시 재배치 검사를 하고 투지 발동 여부를 정한다. WAIT_INPUT에서 스킬은 0~1회 쓸 수 있고, 유효 교환이 1회 들어오면 보드 해석, 정산, 승패 확인, 턴 종료를 거쳐 상대 턴 시작까지 한 번의 `swap` 호출 안에서 처리된다. 그래서 `swap` 결과에는 다음 턴의 `turn_start` 이벤트와 재배치 이벤트도 들어 있다.

```mermaid
flowchart TD
  S[TURN_START: ensure_playable, fury_active 결정] --> W[WAIT_INPUT]
  W -->|use_skill 0~1회| W
  W -->|swap| V[VALIDATE_MOVE]
  V -->|무효: 복원| W
  V -->|유효| M[MATCH_RESOLVE…FALL_AND_REFILL: PuzzleResolver]
  M --> C[COMBAT_RESOLVE: 피해·보호막·회복·에너지·투지]
  C --> K{CHECK_RESULT}
  K -->|상대 HP 0| E[BATTLE_END ko]
  K -->|계속| T[TURN_END: 보호막 만료, 쿨다운 감소]
  T -->|turn = max_rounds×2| J[BATTLE_END 판정]
  T -->|그 외| S
  style E fill:#f8d7da,stroke:#c0392b
  style J fill:#fff3cd,stroke:#b7950b
  style W fill:#d4edda,stroke:#1e8449
```

### 전투 이벤트 (`combat_events`, 순서대로 재생)

| type | 필드 |
|---|---|
| `turn_start` | `actor, turn, round, fury_active` |
| `skill` | `actor, slot, skill_id, name, effect, cost, energy` |
| `attack_buff` | `actor, value` (이번 턴 누적 attack_buff) |
| `skill_damage_pending` | `actor, amount` (direct_damage는 교환 정산 때 적용) |
| `seal` | `actor`(봉인한 쪽), `target, slot, turns` (seal_enemy_skill, 이후 남은 턴은 public state `sealed`) |
| `reflect` | `actor`(반사한 쪽), `target`(공격자), `amount, target_hp` — `damage` 바로 뒤 |
| `combo` | `actor, chain, label, bonus` |
| `damage` | `actor, target, n, r, chain, base, passive_bonus, item_bonus, skill_damage, attack_buff, fury_active, raw, soft, final, absorbed, hp_damage, target_hp, target_shield` |
| `shield` / `heal` / `energy` / `fury` | `actor, delta, value` (`fury`는 `ready`도 포함). 스킬 heal_hp·gain_shield·gain_energy·shield_reflect도 `skill` 이벤트 뒤에 같은 형식으로 낸다 |
| `fury_spent` | `actor` |
| `shield_expired` | `actor, amount, value` |
| `turn_end` | `actor, turn` |
| `battle_end` | `winner(-1 무승부), reason("ko"/"round_limit"/"draw")` |

`board_events`는 PuzzleResolver 이벤트를 그대로 이어 붙인 것이다(스킬 제거 → 교환 해석 → 다음 턴 재배치 순).
보드 효과 스킬은 아래 이벤트를 먼저 내고(모두 `chain = 0`), 이어서 필요하면 PuzzleResolver 해석 이벤트와 `reshuffle`을 낸다.

| type | 필드 | 내는 효과 |
|---|---|---|
| `blocks_converted` | `cells:[{pos, id, from_color, color, special:"none"}]` | convert_blocks. 뒤에 `resolve_matches` 이벤트(매치가 있을 때만) |
| `special_created` | `pos, special, color, owner, id` (PuzzleResolver와 같은 형식) | spawn_special, 생성 칸마다 1개 |
| `blocks_locked` | `cells:[{pos, id, locked_until}]` | lock_blocks |
| `obstacles_placed` | `cells:[{pos, id, color:-1, special:"obstacle"}]` | place_obstacles |

clear_area는 clear_rows_adjacent처럼 `resolve_removal` 이벤트(`special_triggered` `special="skill"`부터)만 낸다.

### get_public_state()

```gdscript
{board: Board(복사본), sides: [{character_id, hp, max_hp, shield, shields:[{amount, expires_turn}],
  energy, fury, fury_ready, cooldowns:{skill, ultimate}, skill_ids:{skill, ultimate},
  sealed:{slot: 남은 자기 턴 수}}],
 current_actor, turn, round, max_rounds, phase: String, over, winner, end_reason, skill_used_this_turn}
```

### 스킬·패시브·아이템 effect 구현

| type | 구현 |
|---|---|
| `combo_bonus_per_step` (패시브) | `passive_bonus += min((Chain-start_combo+1)*per_step, max_bonus)` (Chain ≥ start_combo일 때) |
| `attack_block_bonus` (패시브) | `passive_bonus += R * per_block` (소수 유지) |
| `heal_block_bonus` (패시브) | 회복 블록 수 `G + int(G * per_block)`를 블록 회복으로 계산(턴당 상한 15 안) |
| `guard_block_bonus` (패시브) | 보호막 블록 수 `B + int(B * per_block)`로 보호막 획득(총량 20) |
| `fury_gain_bonus` (패시브) | 투지 블록 수 `Y + int(Y * per_block)`로 투지 획득(최대 10) |
| `enemy_energy_gain_reduce` (패시브) | 상대 교환 정산의 에너지 획득을 `max(0, 획득 - amount)`로 줄임 |
| `drain_enemy_energy` | 상대 에너지 `-min(amount, 현재)`, 즉시 적용 |
| `clear_rows_adjacent` | `target.index`부터 rows줄 제거. 경계에서는 안쪽으로 밀어 rows줄을 유지. `PuzzleResolver.resolve_removal`로 연쇄까지 즉시 해석 |
| `clear_area` | `target.index`(= y×width+x) 칸 중심 size×size(기본 3) 제거. 경계에서는 안쪽으로 밀어 크기 유지. `resolve_removal`로 연쇄까지 즉시 해석 |
| `convert_blocks` | 무작위 일반 블록 count개(이미 `to_color`인 블록 제외)의 색을 `to_color`(`"R"/"B"/"G"/"Y"/"P"`)로 바꾸고(id·잠금 유지) `resolve_matches`로 매치·연쇄 해석 |
| `spawn_special` | 무작위 일반 블록 count개를 `special`(line_h/line_v/area/color_bomb)로 바꿈(`place_special`, id 유지, 색은 원래 색, color_bomb은 무색). `owner = actor`, `created_turn = turn` → 기존 보호 규칙(생성 턴 fresh, 상대 다음 턴 교환·일반 매치 불가) |
| `lock_blocks` | 무작위 일반 블록 count개에 `locked_until = max(기존, turn + 2×turns - 1)` → 상대의 다음 turns개 자기 턴 동안 교환 불가 |
| `place_obstacles` | 무작위 일반 블록 count개를 장애물(무색, id 유지)로 바꿈 |
| `attack_buff_turn` | 이번 턴 `attack_buff += multiplier` |
| `direct_damage` | 이번 턴 `skill_damage += amount`. 교환 정산 때 raw에 들어가 보호막으로 흡수됨 |
| `heal_hp` | 즉시 HP `+amount`, 최대 HP 이하. 블록 회복의 턴당 상한 15와 별개 |
| `gain_shield` | 즉시 보호막 `+amount`(총량 20, 일반 보호막과 같은 만료 `turn+2`) |
| `gain_energy` | 즉시 에너지 `+amount`(최대 30, 비용 차감 후 기준) |
| `seal_enemy_skill` | 상대 `sealed[slot] = max(기존, turns)`. 상대 자기 턴 종료마다 1 감소, 0이면 해제. 봉인 중 그 슬롯 사용은 `skill_sealed` |
| `shield_reflect` | 즉시 보호막 `+shield`(gain_shield와 같음) + 다음 상대 턴 동안 반사 상태 `{ratio, max}`. 상대 교환 정산에서 흡수량 > 0이면 `reflect_damage(흡수량, ratio, max)`를 공격자 HP에 직접 |
| 아이템 `combo_damage_bonus` | Chain ≥ min_combo이면 `item_bonus += bonus` |
| 아이템 `attack_block_damage_bonus` | `item_bonus += R * amount` |
| 아이템 `match5_energy_bonus` | 이번 턴 생성된 컬러 폭탄 1개당 에너지 +amount |
| 아이템 `max_hp_bonus` / `start_energy_bonus` | 생성 시 최대·현재 HP / 시작 에너지에 반영 |

## 전투 임시 결정

1. **최대 라운드**: 30라운드(60턴)가 끝날 때까지 KO가 없으면 남은 HP 비율(hp/max_hp)이 높은 쪽이 이긴다. 비율이 같으면 무승부(`winner=-1`, `end_reason="draw"`). 비율은 정수 곱셈으로 비교한다.
2. **스킬 + 교환 합산**: N, R, 색별 제거 수는 스킬 제거와 교환 해석을 합친다. Chain은 둘 중 **큰 값**(`max(skill_chain, swap_chain)`)이다. 콤보 보너스와 패시브는 이 Chain을 한 번만 쓴다.
3. **스킬 에너지 제외 범위**: 스킬 해석 전체(스킬로 제거된 칸과 그 연쇄)에서 제거된 ENERGY 블록은 에너지를 주지 않는다. GUARD, VITAL, FURY, POWER는 정상 반영한다.
4. **direct_damage**: 즉시 HP를 깎지 않는다. 이번 턴 raw의 `skill_damage`에 더해 attack_buff, 투지, 소프트캡, 보호막을 똑같이 거친다(문서 공식의 `skill_damage` 항). 그래서 스킬만으로 KO가 나지는 않고, 교환 정산 때 판정한다.
5. **쿨다운**: 사용 시 `cooldown`으로 설정하고, 그 스킬을 쓰지 않은 자신의 턴이 끝날 때마다 1씩 줄인다. 일반 스킬(1)은 다음 자신의 턴 1회, 필살기(2)는 2회 사용 불가다. 사용한 턴에는 줄이지 않는다.
6. **투지 발동 순서**: 턴 시작 시 투지가 10이면 이번 턴은 `fury_active`. 정산할 때 ×1.5를 적용하고 투지를 0으로 만든 **뒤** 이번 턴 FURY 획득분을 더한다. 스킬만 쓰면 소비하지 않는다(교환 정산 때만 소비).
7. **보호막 만료**: 획득분마다 `expires_turn = 획득 turn + 2`를 기록하고 자신의 TURN_END에 `expires_turn <= turn`인 것을 제거한다(다음 자신의 턴 종료까지 유지). 흡수는 먼저 얻은 것부터 한다. 총량 상한 20을 넘는 획득분은 소멸한다.
8. **회복 상한**: VITAL 블록 회복은 스킬 제거분과 heal_block_bonus를 포함해 턴당 15, 최대 HP 초과분은 소멸한다. 스킬 회복(heal_hp)은 이 상한 밖에서 따로 더하고 최대 HP만 넘지 않는다(예: heal_hp 15 + 초록 6개 = 21).
9. **정산 순서**: 상대 피해 → 반사 → 자신의 보호막, 회복, 에너지, 투지 순이다. 반사 피해는 공격자의 보호막을 거치지 않고 HP에 바로 들어가며 다시 반사되지 않는다. 승패는 상대 HP 0을 먼저 본다(둘 다 0이면 공격자 KO 승). 상대가 살아 있고 반사로 공격자만 0이 되면 상대의 KO 승이다.
10. **스킬 후 막힌 판**: 보드 효과 스킬(`Battle.BOARD_EFFECTS`: clear_rows_adjacent, clear_area, convert_blocks, spawn_special, lock_blocks, place_obstacles) 뒤 사용자 기준 유효 수가 0이면 즉시 재배치한다(`board_events`에 `reshuffle`).
11. **처리 중 재진입**: 해석은 동기 처리다. `_busy` 플래그나 WAIT_INPUT이 아닌 phase에서 들어온 입력은 `busy`로 거부한다.
12. **시간 초과 자동 행동**은 구현하지 않았다(Battle 밖 플로우/AI 담당 범위로 봄).
13. **반사 지속**: shield_reflect를 쓴 쪽의 반사 상태는 상대의 다음 한 턴 종료 시 사라진다. 그 턴의 교환 정산 한 번에만 적용된다. 흡수량은 반사 보호막뿐 아니라 그 시점의 보호막 전체 흡수량이다.
14. **블록 보너스 패시브 소수**: `per_block`이 소수면 보너스 블록 수는 `int()`로 버린다(현재 데이터는 정수만).
15. **에너지 감소 패시브 범위**: enemy_energy_gain_reduce는 상대의 교환 정산 에너지(블록 + 아이템 보너스)만 줄인다. 상대의 gain_energy 스킬은 줄이지 않는다.
16. **보드 효과 대상 선택**: "무작위 일반 블록"은 특수·장애물이 아닌 칸이다(잠긴 블록 포함). 행 우선 순서로 후보를 모은 뒤 전투 RNG(`_rng.randi_range`)로 하나씩 뽑아 빼므로 같은 시드·같은 보드면 같은 칸이 나온다. 후보가 count보다 적으면 있는 만큼만 적용한다. 대상 선택 UI는 없다.
17. **보드 효과 스킬 집계**: convert_blocks로 생긴 매치와 clear_area 제거는 clear_rows_adjacent와 같이 스킬 집계(`skill_totals`)에 들어간다. N·R·색별 제거·Chain에 합산하고, ENERGY 블록은 에너지를 주지 않는다(임시 결정 3). 매치가 없으면 Chain 0이다. spawn_special로 만든 컬러 폭탄은 5매치가 아니므로 `match5_energy_bonus`에 세지 않는다.
18. **잠금 시작 시점**: `locked_until`만 있고 시작 턴이 없으므로 잠금은 건 턴(사용자의 남은 교환)부터 적용되고, turns ≥ 2면 그 사이 사용자 자신의 턴에도 적용된다(`is_swap_locked`는 행동자 무관). 이미 잠긴 블록에 다시 걸면 더 늦은 만료 턴을 쓴다.
