class_name AiPlayer
extends RefCounted
## 난이도별 AI. Battle.get_public_state()만 입력으로 받는다.
## 시뮬레이션은 공개 보드 복사본 + AI 전용 PuzzleRng(결정마다 공개 상태 해시로 시드)으로만 한다.
## Battle 내부 RNG에는 접근하지 않는다.

const DIFFICULTIES := ["beginner", "normal", "advanced", "expert"]

const ADV_SAMPLES := 2        # 고급: 리필 미지 → AI RNG 샘플 평균
const EXPERT_TOP := 4         # 전문가: 상위 후보 수만 2-ply 평가
const EXPERT_OPP_WEIGHT := 0.6
const KO_BONUS := 1000.0
const SPECIAL_VALUE := {"line_h": 3.0, "line_v": 3.0, "area": 4.0, "color_bomb": 6.0}
const CONVERT_SAMPLES := 3    # convert_blocks 기대값: 무작위 대상을 AI RNG로 샘플링

var difficulty: String
var seed_value: int


func _init(diff: String = "normal", seed_val: int = 0) -> void:
	assert(DIFFICULTIES.has(diff), "AiPlayer: 알 수 없는 난이도 " + diff)
	difficulty = diff
	seed_value = seed_val


## 반환 {skill: {slot, id, target?} | null, swap: {a, b} | null}
## skill이 보드를 바꾸는 효과(Battle.BOARD_EFFECTS)면 swap=null:
## 호출자는 스킬 적용 후 새 공개 상태로 choose_action을 다시 호출한다.
func choose_action(state: Dictionary) -> Dictionary:
	var me: int = state.current_actor
	var board: Board = state.board
	var rng := PuzzleRng.new(hash([seed_value, difficulty, state.turn, me, board.to_rows(),
		state.skill_used_this_turn]))
	var moves: Array = board.find_valid_moves(state.turn, me)
	var ctx := {"attack_buff": 0.0, "skill_damage": 0.0}

	if difficulty == "beginner":
		var sk = null if state.skill_used_this_turn else _beginner_skill(state, me, rng)
		if sk != null and Battle.BOARD_EFFECTS.has(sk.effect):
			return {"skill": _strip(sk), "swap": null}
		var m: Dictionary = moves[rng.randi_range(0, moves.size() - 1)]
		return {"skill": _strip(sk) if sk != null else null, "swap": {"a": m.a, "b": m.b}}

	var best := _best_move(state, me, moves, rng, ctx)
	var sk = null if state.skill_used_this_turn else _smart_skill(state, me, best, rng)
	if sk != null and Battle.BOARD_EFFECTS.has(sk.effect):
		return {"skill": _strip(sk), "swap": null}
	return {"skill": _strip(sk) if sk != null else null, "swap": {"a": best.move.a, "b": best.move.b}}


static func _strip(sk: Dictionary) -> Dictionary:
	var out := {"slot": sk.slot, "id": sk.id}
	if sk.has("target"):
		out.target = sk.target
	return out


# ---------------------------------------------------------------- 스킬

## 사용 가능한 스킬 목록 [{slot, id, effect, cost, eff}]
static func _usable_skills(state: Dictionary, me: int) -> Array:
	var side: Dictionary = state.sides[me]
	var out: Array = []
	for slot in ["ultimate", "skill"]:
		var sk := GameData.skill(side.skill_ids[slot])
		if sk.is_empty() or side.cooldowns[slot] > 0 or side.energy < int(sk.cost):
			continue
		if side.get("sealed", {}).has(slot):
			continue
		out.append({"slot": slot, "id": sk.id, "effect": sk.effect.type, "cost": int(sk.cost), "eff": sk.effect})
	return out


func _beginner_skill(state: Dictionary, me: int, rng: PuzzleRng) -> Variant:
	var usable := _usable_skills(state, me)
	if usable.is_empty() or rng.randi_range(0, 1) == 0:
		return null
	var sk: Dictionary = usable[rng.randi_range(0, usable.size() - 1)]
	if sk.effect == "clear_rows_adjacent":
		var horizontal: bool = sk.eff.get("orientation", "horizontal") == "horizontal"
		var size: int = state.board.height if horizontal else state.board.width
		sk.target = {"index": rng.randi_range(0, size - 1)}
	elif sk.effect == "clear_area":
		sk.target = {"index": rng.randi_range(0, state.board.width * state.board.height - 1)}
	return sk


## 필살기 우선. 일반 스킬은 필살기가 쿨다운이거나 하위 난이도일 때만 (에너지 절약).
## 무작위 대상 보드 효과(convert/spawn/lock/obstacle)도 같은 에너지 절약 규칙(spare)을 따른다.
func _smart_skill(state: Dictionary, me: int, best: Dictionary, rng: PuzzleRng) -> Variant:
	var side: Dictionary = state.sides[me]
	var foe: Dictionary = state.sides[1 - me]
	var ult_cd: int = side.cooldowns.ultimate
	var foe_threat := _foe_threat(foe)
	var spare: bool = ult_cd > 0 or difficulty == "normal"
	for sk in _usable_skills(state, me):
		match sk.effect:
			"direct_damage":
				return sk
			"clear_rows_adjacent":
				sk.target = {"index": _best_rows_index(state, me, sk.eff)}
				return sk
			"clear_area":
				sk.target = {"index": _best_area_index(state, me, sk.eff)}
				return sk
			"convert_blocks":
				# 기대 즉시 제거(N+R)가 3매치 이상이면 필살기 여부와 무관하게 사용
				if spare or _convert_value(state, me, sk.eff, rng) >= 3.0:
					return sk
			"spawn_special", "lock_blocks", "place_obstacles":
				# 효과 기대값이 항상 양수(내 특수 / 상대 교환 제한) → 에너지 여유가 있을 때만
				if spare:
					return sk
			"drain_enemy_energy":
				if foe.energy >= 4 and (ult_cd > 0 or difficulty == "normal" or foe.energy >= 15):
					return sk
			"attack_buff_turn":
				if best.damage >= 8 and (ult_cd > 0 or difficulty == "normal"):
					return sk
				if best.damage >= 15:
					return sk
			"heal_hp":
				# HP 손실이 회복량 이상이거나 HP 40% 미만
				var lost: int = side.max_hp - side.hp
				if lost >= int(sk.eff.amount) or (lost > 0 and side.hp < side.max_hp * 0.4):
					return sk
			"gain_shield":
				# 보호막 여유가 회복량 절반 이상이고 상대 위협이 있을 때
				var room: int = CombatMath.MAX_SHIELD - side.shield
				if foe_threat and room * 2 >= int(sk.eff.amount):
					return sk
			"gain_energy":
				# 이번 획득으로 필살기 비용에 도달할 때만 (필살기 슬롯 자체는 제외)
				var ult := GameData.skill(side.skill_ids.ultimate)
				if sk.slot == "skill" and not ult.is_empty() and not side.get("sealed", {}).has("ultimate"):
					var left: int = side.energy - sk.cost
					var ult_cost := int(ult.cost)
					if left < ult_cost and CombatMath.energy_after(left, int(sk.eff.amount)) >= ult_cost:
						return sk
			"seal_enemy_skill":
				# 상대가 그 슬롯을 다음 턴에 쓸 수 있을 때 (에너지 ≥ 비용, 쿨다운 없음, 미봉인)
				var target_slot: String = sk.eff.slot
				var fs := GameData.skill(foe.skill_ids.get(target_slot, ""))
				if not fs.is_empty() and not foe.get("sealed", {}).has(target_slot) \
						and foe.cooldowns[target_slot] == 0 and foe.energy >= int(fs.cost):
					return sk
			"shield_reflect":
				# 상대 예상 피해가 클 때(투지 충전 또는 필살기 사용 가능) + 보호막 여유
				if foe_threat and side.shield < CombatMath.MAX_SHIELD:
					return sk
	return null


## 상대의 다음 턴 피해 위협: 투지 충전 또는 사용 가능한 필살기(봉인 제외).
static func _foe_threat(foe: Dictionary) -> bool:
	if foe.fury_ready:
		return true
	var ult := GameData.skill(foe.skill_ids.get("ultimate", ""))
	return not ult.is_empty() and not foe.get("sealed", {}).has("ultimate") \
		and foe.cooldowns.ultimate == 0 and foe.energy >= int(ult.cost)


## clear_rows 대상: 1단계 제거 기준 N+R 최대 (AI RNG 없이 리필 무시).
static func _best_rows_index(state: Dictionary, me: int, eff: Dictionary) -> int:
	var board: Board = state.board
	var horizontal: bool = eff.get("orientation", "horizontal") == "horizontal"
	var size := board.height if horizontal else board.width
	var rows := mini(int(eff.get("rows", 1)), size)
	var best_i := 0
	var best_v := -1.0
	for start in range(0, size - rows + 1):
		var cells: Array = []
		for k in range(start, start + rows):
			for j in (board.width if horizontal else board.height):
				cells.append(Vector2i(j, k) if horizontal else Vector2i(k, j))
		var b := board.duplicate()
		var res := PuzzleResolver.resolve_removal(b, cells, PuzzleRng.new(start), state.turn, me, true)
		var st := _stage1(res)
		var v: float = st.n + st.by_color[Board.POWER]
		if v > best_v:
			best_v = v
			best_i = start
	return best_i


## clear_area 대상: 중심 칸별 1단계 제거 N+R 최대. 경계 밖으로 밀리는 중심은 안쪽 중심과 같으므로 제외.
static func _best_area_index(state: Dictionary, me: int, eff: Dictionary) -> int:
	var board: Board = state.board
	var w := mini(int(eff.get("size", 3)), board.width)
	var h := mini(int(eff.get("size", 3)), board.height)
	var best_i := 0
	var best_v := -1.0
	for cy in range(h / 2, board.height - (h - 1 - h / 2)):
		for cx in range(w / 2, board.width - (w - 1 - w / 2)):
			var cells: Array = []
			for y in range(cy - h / 2, cy - h / 2 + h):
				for x in range(cx - w / 2, cx - w / 2 + w):
					cells.append(Vector2i(x, y))
			var idx := cy * board.width + cx
			var res := PuzzleResolver.resolve_removal(board.duplicate(), cells, PuzzleRng.new(idx), state.turn, me, true)
			var st := _stage1(res)
			var v: float = st.n + st.by_color[Board.POWER]
			if v > best_v:
				best_v = v
				best_i = idx
	return best_i


## convert_blocks 기대값: 대상은 전투 RNG라 예측 불가 → AI RNG로 후보(특수·장애물·to_color 제외)를 샘플링해
## 변환 후 연쇄 제거 N+R의 평균.
static func _convert_value(state: Dictionary, me: int, eff: Dictionary, rng: PuzzleRng) -> float:
	var board: Board = state.board
	var to_c: int = Board.COLOR_LETTERS.find(String(eff.to_color))
	var total := 0.0
	for i in CONVERT_SAMPLES:
		var b := board.duplicate()
		var pool: Array = []
		for y in b.height:
			for x in b.width:
				var p := Vector2i(x, y)
				if b.special_at(p) == Board.SP_NONE and b.color_at(p) >= 0 and b.color_at(p) != to_c:
					pool.append(p)
		for k in mini(int(eff.count), pool.size()):
			var p: Vector2i = pool.pop_at(rng.randi_range(0, pool.size() - 1))
			b.get_cell(p).color = to_c
		var res := PuzzleResolver.resolve_matches(b, rng, state.turn, me, true)
		total += res.totals.n + res.totals.removed_by_color[Board.POWER]
	return total / CONVERT_SAMPLES


# ---------------------------------------------------------------- 수 평가

func _best_move(state: Dictionary, me: int, moves: Array, rng: PuzzleRng, ctx: Dictionary) -> Dictionary:
	var scored: Array = []
	for m in moves:
		var e: Dictionary
		match difficulty:
			"normal":
				e = _eval(state, state.board, m, me, state.turn, rng, true, ctx)
			_:
				var samples := ADV_SAMPLES
				e = _eval(state, state.board, m, me, state.turn, rng, false, ctx)
				for i in range(1, samples):
					var e2 := _eval(state, state.board, m, me, state.turn, rng, false, ctx)
					e.score = (e.score * i + e2.score) / (i + 1)
					e.damage = (e.damage * i + e2.damage) / (i + 1)
		e.move = m
		scored.append(e)
	scored.sort_custom(func(x, y): return x.score > y.score)
	if difficulty == "expert":
		var top := mini(EXPERT_TOP, scored.size())
		for i in top:
			var e: Dictionary = scored[i]
			if e.ko:
				continue
			e.score -= EXPERT_OPP_WEIGHT * _best_reply(state, e.board, me, rng)
		var head := scored.slice(0, top)
		head.sort_custom(func(x, y): return x.score > y.score)
		return head[0]
	return scored[0]


## 내 수 이후 보드에서 상대의 최선 즉시 점수 (상대 시점: turn+1, actor=1-me).
func _best_reply(state: Dictionary, board: Board, me: int, rng: PuzzleRng) -> float:
	var opp := 1 - me
	var best := 0.0
	for m in board.find_valid_moves(state.turn + 1, opp):
		var e := _eval(state, board, m, opp, state.turn + 1, rng, true, {"attack_buff": 0.0, "skill_damage": 0.0}, true)
		best = maxf(best, e.score)
	return best


## 보드 복사본에 수를 적용해 점수화. immediate=true면 1단계(즉시 제거)만 반영.
## reply=true면 상대 응수 평가 (상대 투지 상태 반영, 특수 가치 제외).
func _eval(state: Dictionary, board: Board, m: Dictionary, actor: int, turn: int, rng: PuzzleRng,
		immediate: bool, ctx: Dictionary, reply: bool = false) -> Dictionary:
	var b := board.duplicate()
	var res := PuzzleResolver.resolve_swap(b, m.a, m.b, rng, turn, actor)
	var side: Dictionary = state.sides[actor]
	var foe: Dictionary = state.sides[1 - actor]
	var n: int
	var by_color: Array
	var chain: int
	if immediate:
		var st := _stage1(res)
		n = st.n
		by_color = st.by_color
		chain = 1
	else:
		n = res.totals.n
		by_color = res.totals.removed_by_color
		chain = res.totals.chain
	var r: int = by_color[Board.POWER]
	var dmg := CombatMath.compute({"n": n, "r": r, "chain": chain,
		"passive_bonus": _passive_bonus(side, chain, r), "skill_damage": ctx.skill_damage,
		"attack_buff": ctx.attack_buff, "fury_active": side.fury_ready, "target_shield": foe.shield})
	var ko: bool = dmg.hp_damage >= foe.hp
	var score: float = dmg.hp_damage + 0.3 * dmg.absorbed
	if difficulty in ["advanced", "expert"] and not reply:
		var hp_ratio: float = float(side.hp) / side.max_hp
		var pe := _passive_effect(side)
		var guard_n := _with_block_bonus(pe, "guard_block_bonus", by_color[Board.GUARD])
		var vital_n := _with_block_bonus(pe, "heal_block_bonus", by_color[Board.VITAL])
		var fury_n := _with_block_bonus(pe, "fury_gain_bonus", by_color[Board.FURY])
		var e_gain: int = by_color[Board.ENERGY] * CombatMath.ENERGY_PER_BLOCK
		var fpe := _passive_effect(foe)
		if fpe.get("type", "") == "enemy_energy_gain_reduce":
			e_gain = maxi(0, e_gain - int(fpe.amount))
		score += 0.6 * CombatMath.shield_gain(side.shield, guard_n)
		score += (1.2 if hp_ratio < 0.4 else 0.6) * CombatMath.heal_amount(side.hp, side.max_hp, vital_n)
		score += 0.3 * (CombatMath.energy_after(side.energy, e_gain) - side.energy)
		score += 0.4 * (CombatMath.fury_after(side.fury, fury_n) - side.fury)
		for e in res.events:
			if e.type == "special_created":
				score += SPECIAL_VALUE.get(e.special, 0.0)
	if ko:
		score += KO_BONUS
	return {"score": score, "damage": float(dmg.final), "ko": ko, "board": b}


static func _passive_effect(side: Dictionary) -> Dictionary:
	var ch := GameData.character(side.character_id)
	return GameData.skill(ch.get("passive_id", "")).get("effect", {})


## 블록 보너스 패시브: n + int(n × per_block) (엔진 _settle과 같은 규칙)
static func _with_block_bonus(pe: Dictionary, type: String, n: int) -> int:
	if pe.get("type", "") == type:
		return n + int(n * float(pe.per_block))
	return n


static func _passive_bonus(side: Dictionary, chain: int, r: int) -> float:
	var pe := _passive_effect(side)
	match pe.get("type", ""):
		"combo_bonus_per_step":
			return CombatMath.combo_step_bonus(chain, int(pe.start_combo), float(pe.per_step), float(pe.max_bonus))
		"attack_block_bonus":
			return r * float(pe.per_block)
	return 0.0


## 1단계 removed 이벤트 기준 집계 {n, by_color}
static func _stage1(res: Dictionary) -> Dictionary:
	var by_color := [0, 0, 0, 0, 0]
	var n := 0
	for e in res.events:
		if e.type == "removed" and e.chain == 1:
			for c in e.cells:
				n += 1
				if c.color >= 0:
					by_color[c.color] += 1
	return {"n": n, "by_color": by_color}
