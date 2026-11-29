class_name Battle
extends RefCounted
## 1:1 턴제 전투 상태 머신. 씬 비의존. 보드 해석은 PuzzleResolver, 정산은 CombatMath.
## 행동자 id: 0, 1. 전역 턴 번호 turn은 1부터 행동마다 +1. 라운드 = (turn+1)/2.

enum Phase { TURN_START, WAIT_INPUT, VALIDATE_MOVE, MATCH_RESOLVE, COMBAT_RESOLVE, CHECK_RESULT, TURN_END, BATTLE_END }
const PHASE_NAMES := ["TURN_START", "WAIT_INPUT", "VALIDATE_MOVE", "MATCH_RESOLVE", "COMBAT_RESOLVE",
	"CHECK_RESULT", "TURN_END", "BATTLE_END"]

const MAX_ROUNDS := 30

const OK := "ok"
const ERR_NOT_YOUR_TURN := "not_your_turn"
const ERR_BUSY := "busy"
const ERR_BATTLE_OVER := "battle_over"
const ERR_INVALID_SWAP := "invalid_swap"
const ERR_SKILL_ALREADY_USED := "skill_already_used"
const ERR_NOT_ENOUGH_ENERGY := "not_enough_energy"
const ERR_COOLDOWN := "cooldown"
const ERR_INVALID_TARGET := "invalid_target"
const ERR_UNKNOWN_SKILL := "unknown_skill"

const SLOTS := ["skill", "ultimate"]

var turn := 1
var current_actor := 0
var phase: int = Phase.TURN_START
var over := false
var winner := -1          # 0/1, 무승부 또는 진행 중이면 -1
var end_reason := ""      # "ko" | "round_limit" | "draw"
var max_rounds := MAX_ROUNDS
var start_events := {}    # 생성 직후 첫 턴 시작 이벤트 {board_events, combat_events}

var _board: Board
var _rng: PuzzleRng
var _sides: Array = []
var _ts := {}             # 현재 턴 누적 상태
var _busy := false


## character_ids: [id0, id1]. options:
##   board_rows: Array (Board.from_rows 레이아웃, 없으면 시드 시작판)
##   first_actor: int (기본 0)
##   items: [[item_id...], [item_id...]] (원정 모드용, 기본 없음)
##   max_rounds: int (기본 30)
static func create(character_ids: Array, seed_value: int, options: Dictionary = {}) -> Battle:
	var b := Battle.new()
	b._rng = PuzzleRng.new(seed_value)
	b._board = Board.from_rows(options.board_rows) if options.has("board_rows") else Board.create_start(b._rng)
	b.max_rounds = options.get("max_rounds", MAX_ROUNDS)
	b.current_actor = options.get("first_actor", 0)
	var items: Array = options.get("items", [[], []])
	for i in 2:
		b._sides.append(_make_side(character_ids[i], items[i] if i < items.size() else []))
	b.start_events = b._begin_turn()
	return b


static func _make_side(char_id: String, item_ids: Array) -> Dictionary:
	var ch := GameData.character(char_id)
	assert(not ch.is_empty(), "Battle: 알 수 없는 캐릭터 " + char_id)
	var side := {
		"character_id": char_id,
		"max_hp": int(ch.max_hp),
		"hp": int(ch.max_hp),
		"shields": [],  # [{amount, expires_turn}]
		"energy": 0,
		"fury": 0,
		"cooldowns": {"skill": 0, "ultimate": 0},
		"skill_ids": {"skill": ch.skill_id, "ultimate": ch.ultimate_id},
		"passive": GameData.skill(ch.passive_id).get("effect", {}),
		"items": [],
	}
	for id in item_ids:
		var eff: Dictionary = GameData.item(id).get("effect", {})
		side.items.append(eff)
		match eff.get("type", ""):
			"max_hp_bonus":
				side.max_hp += int(eff.amount)
				side.hp += int(eff.amount)
			"start_energy_bonus":
				side.energy = CombatMath.energy_after(side.energy, int(eff.amount))
	return side


# ---------------------------------------------------------------- 공개 상태

func get_round() -> int:
	return (turn + 1) / 2


static func shield_total(side: Dictionary) -> int:
	var t := 0
	for s in side.shields:
		t += s.amount
	return t


## AI/UI용 뷰. 보드는 복사본, RNG는 노출하지 않음.
func get_public_state() -> Dictionary:
	var sides: Array = []
	for s in _sides:
		sides.append({
			"character_id": s.character_id, "hp": s.hp, "max_hp": s.max_hp,
			"shield": shield_total(s), "shields": s.shields.duplicate(true),
			"energy": s.energy, "fury": s.fury, "fury_ready": s.fury >= CombatMath.MAX_FURY,
			"cooldowns": s.cooldowns.duplicate(), "skill_ids": s.skill_ids.duplicate(),
		})
	return {
		"board": _board.duplicate(), "sides": sides,
		"current_actor": current_actor, "turn": turn, "round": get_round(), "max_rounds": max_rounds,
		"phase": PHASE_NAMES[phase], "over": over, "winner": winner, "end_reason": end_reason,
		"skill_used_this_turn": _ts.get("skill_slot", "") != "",
	}


# ---------------------------------------------------------------- 입력

func _gate(actor: int) -> String:
	if over:
		return ERR_BATTLE_OVER
	if _busy or phase != Phase.WAIT_INPUT:
		return ERR_BUSY
	if actor != current_actor:
		return ERR_NOT_YOUR_TURN
	return OK


static func _fail(code: String, reason: String = "") -> Dictionary:
	return {"ok": false, "code": code, "reason": reason, "board_events": [], "combat_events": []}


## 사전 스킬 (교환 전 최대 1회). slot: "skill" | "ultimate".
## target: clear_rows_adjacent는 {"index": 시작 행(가로) 또는 열(세로)}.
func use_skill(actor: int, slot: String, target: Dictionary = {}) -> Dictionary:
	var g := _gate(actor)
	if g != OK:
		return _fail(g)
	if not SLOTS.has(slot):
		return _fail(ERR_UNKNOWN_SKILL)
	if _ts.skill_slot != "":
		return _fail(ERR_SKILL_ALREADY_USED)
	var side: Dictionary = _sides[actor]
	var sk := GameData.skill(side.skill_ids[slot])
	if sk.is_empty():
		return _fail(ERR_UNKNOWN_SKILL)
	if side.cooldowns[slot] > 0:
		return _fail(ERR_COOLDOWN)
	if side.energy < int(sk.cost):
		return _fail(ERR_NOT_ENOUGH_ENERGY)
	var eff: Dictionary = sk.effect
	var rows_pos: Array = []
	if eff.type == "clear_rows_adjacent":
		rows_pos = _rows_positions(eff, target)
		if rows_pos.is_empty():
			return _fail(ERR_INVALID_TARGET)

	_busy = true
	var foe: Dictionary = _sides[1 - actor]
	var board_events: Array = []
	var ce: Array = []
	side.energy -= int(sk.cost)
	side.cooldowns[slot] = int(sk.cooldown)
	_ts.skill_slot = slot
	ce.append({"type": "skill", "actor": actor, "slot": slot, "skill_id": sk.id, "name": sk.name,
		"effect": eff.type, "cost": int(sk.cost), "energy": side.energy})
	match eff.type:
		"drain_enemy_energy":
			var d := mini(int(eff.amount), foe.energy)
			foe.energy -= d
			ce.append({"type": "energy", "actor": 1 - actor, "delta": -d, "value": foe.energy})
		"clear_rows_adjacent":
			var res := PuzzleResolver.resolve_removal(_board, rows_pos, _rng, turn, actor, true)
			board_events.append_array(res.events)
			_ts.skill_totals = res.totals
			_ts.color_bombs += _count_created(res.events, Board.COLOR_BOMB)
			var pl := PuzzleResolver.ensure_playable(_board, _rng, turn, actor)
			if pl.reshuffled:
				board_events.append(pl.event)
		"attack_buff_turn":
			_ts.attack_buff += float(eff.multiplier)
			ce.append({"type": "attack_buff", "actor": actor, "value": _ts.attack_buff})
		"direct_damage":
			_ts.skill_damage += float(eff.amount)
			ce.append({"type": "skill_damage_pending", "actor": actor, "amount": float(eff.amount)})
	_busy = false
	return {"ok": true, "code": OK, "reason": "", "board_events": board_events, "combat_events": ce}


func _rows_positions(eff: Dictionary, target: Dictionary) -> Array:
	var idx = target.get("index")
	if not (idx is int or idx is float):
		return []
	idx = int(idx)
	var horizontal: bool = eff.get("orientation", "horizontal") == "horizontal"
	var size := _board.height if horizontal else _board.width
	var rows := mini(int(eff.get("rows", 1)), size)
	if idx < 0 or idx >= size:
		return []
	var start := clampi(idx, 0, size - rows)  # 경계에서는 안쪽으로 밀어 rows줄 유지
	var out: Array = []
	for k in range(start, start + rows):
		var other := _board.width if horizontal else _board.height
		for j in other:
			out.append(Vector2i(j, k) if horizontal else Vector2i(k, j))
	return out


## 교환 (a의 블록을 b로). 무효면 보드 복원·턴 미소비(사용한 스킬 유지).
func swap(actor: int, a: Vector2i, b: Vector2i) -> Dictionary:
	var g := _gate(actor)
	if g != OK:
		return _fail(g)
	_busy = true
	phase = Phase.VALIDATE_MOVE
	var res := PuzzleResolver.resolve_swap(_board, a, b, _rng, turn, actor)
	if not res.valid:
		phase = Phase.WAIT_INPUT
		_busy = false
		return _fail(ERR_INVALID_SWAP, res.reason)
	phase = Phase.MATCH_RESOLVE
	var board_events: Array = res.events.duplicate()
	phase = Phase.COMBAT_RESOLVE
	var ce := _settle(actor, res)
	phase = Phase.CHECK_RESULT
	if _sides[1 - actor].hp <= 0:
		_finish(actor, "ko", ce)
	else:
		phase = Phase.TURN_END
		_end_turn(actor, ce)
		if turn >= max_rounds * 2:
			_judge(ce)
		else:
			turn += 1
			current_actor = 1 - actor
			var nx := _begin_turn()
			board_events.append_array(nx.board_events)
			ce.append_array(nx.combat_events)
	_busy = false
	return {"ok": true, "code": OK, "reason": "", "board_events": board_events, "combat_events": ce,
		"over": over, "winner": winner}


# ---------------------------------------------------------------- 턴 처리

func _begin_turn() -> Dictionary:
	phase = Phase.TURN_START
	var side: Dictionary = _sides[current_actor]
	_ts = {"skill_slot": "", "skill_totals": {}, "skill_damage": 0.0, "attack_buff": 0.0,
		"fury_active": side.fury >= CombatMath.MAX_FURY, "color_bombs": 0}
	var be: Array = []
	var pl := PuzzleResolver.ensure_playable(_board, _rng, turn, current_actor)
	if pl.reshuffled:
		be.append(pl.event)
	var ce := [{"type": "turn_start", "actor": current_actor, "turn": turn, "round": get_round(),
		"fury_active": _ts.fury_active}]
	phase = Phase.WAIT_INPUT
	return {"board_events": be, "combat_events": ce}


static func _count_created(events: Array, special: String) -> int:
	var n := 0
	for e in events:
		if e.type == "special_created" and e.special == special:
			n += 1
	return n


func _settle(actor: int, res: Dictionary) -> Array:
	var side: Dictionary = _sides[actor]
	var foe: Dictionary = _sides[1 - actor]
	var sw: Dictionary = res.totals
	var sk: Dictionary = _ts.skill_totals
	var by_color: Array = sw.removed_by_color.duplicate()
	if not sk.is_empty():
		for i in Board.COLOR_COUNT:
			by_color[i] += sk.removed_by_color[i]
	var n: int = sw.n + sk.get("n", 0)
	var r: int = by_color[Board.POWER]
	var chain: int = maxi(sw.chain, sk.get("chain", 0))
	var color_bombs: int = _ts.color_bombs + _count_created(res.events, Board.COLOR_BOMB)

	var passive_bonus := 0.0
	var pe: Dictionary = side.passive
	match pe.get("type", ""):
		"combo_bonus_per_step":
			passive_bonus = CombatMath.combo_step_bonus(chain, int(pe.start_combo), float(pe.per_step), float(pe.max_bonus))
		"attack_block_bonus":
			passive_bonus = r * float(pe.per_block)
	var item_bonus := 0.0
	var energy_bonus := 0
	for ie in side.items:
		match ie.get("type", ""):
			"combo_damage_bonus":
				if chain >= int(ie.min_combo):
					item_bonus += float(ie.bonus)
			"attack_block_damage_bonus":
				item_bonus += r * float(ie.amount)
			"match5_energy_bonus":
				energy_bonus += color_bombs * int(ie.amount)

	var ce: Array = []
	ce.append({"type": "combo", "actor": actor, "chain": chain, "label": CombatMath.combo_label(chain),
		"bonus": CombatMath.combo_bonus(chain)})
	var dmg := CombatMath.compute({"n": n, "r": r, "chain": chain, "passive_bonus": passive_bonus,
		"item_bonus": item_bonus, "skill_damage": _ts.skill_damage, "attack_buff": _ts.attack_buff,
		"fury_active": _ts.fury_active, "target_shield": shield_total(foe)})
	_consume_shield(foe, dmg.absorbed)
	foe.hp = maxi(0, foe.hp - dmg.hp_damage)
	dmg.merge({"type": "damage", "actor": actor, "target": 1 - actor, "n": n, "r": r, "chain": chain,
		"passive_bonus": passive_bonus, "item_bonus": item_bonus, "skill_damage": _ts.skill_damage,
		"attack_buff": _ts.attack_buff, "fury_active": _ts.fury_active,
		"target_hp": foe.hp, "target_shield": shield_total(foe)})
	ce.append(dmg)

	# 자원: 보호막 / 회복 / 에너지(스킬 제거분 제외) / 투지
	var sh := CombatMath.shield_gain(shield_total(side), by_color[Board.GUARD])
	if sh > 0:
		side.shields.append({"amount": sh, "expires_turn": turn + 2})
	ce.append({"type": "shield", "actor": actor, "delta": sh, "value": shield_total(side)})
	var heal := CombatMath.heal_amount(side.hp, side.max_hp, by_color[Board.VITAL])
	side.hp += heal
	ce.append({"type": "heal", "actor": actor, "delta": heal, "value": side.hp})
	var e_gain: int = sw.removed_by_color[Board.ENERGY] * CombatMath.ENERGY_PER_BLOCK + energy_bonus
	var e_before: int = side.energy
	side.energy = CombatMath.energy_after(side.energy, e_gain)
	ce.append({"type": "energy", "actor": actor, "delta": side.energy - e_before, "value": side.energy})
	if _ts.fury_active:
		side.fury = 0
		ce.append({"type": "fury_spent", "actor": actor})
	var f_before: int = side.fury
	side.fury = CombatMath.fury_after(side.fury, by_color[Board.FURY])
	ce.append({"type": "fury", "actor": actor, "delta": side.fury - f_before, "value": side.fury,
		"ready": side.fury >= CombatMath.MAX_FURY})
	return ce


## 만료 임박 순(먼저 얻은 것)부터 흡수.
static func _consume_shield(side: Dictionary, amount: int) -> void:
	var left := amount
	for s in side.shields:
		var t := mini(s.amount, left)
		s.amount -= t
		left -= t
	side.shields = side.shields.filter(func(s): return s.amount > 0)


func _end_turn(actor: int, ce: Array) -> void:
	var side: Dictionary = _sides[actor]
	var expired := 0
	for s in side.shields:
		if s.expires_turn <= turn:
			expired += s.amount
	side.shields = side.shields.filter(func(s): return s.expires_turn > turn)
	if expired > 0:
		ce.append({"type": "shield_expired", "actor": actor, "amount": expired, "value": shield_total(side)})
	for slot in SLOTS:
		if slot != _ts.skill_slot:
			side.cooldowns[slot] = maxi(0, side.cooldowns[slot] - 1)
	ce.append({"type": "turn_end", "actor": actor, "turn": turn})


func _finish(win: int, reason: String, ce: Array) -> void:
	over = true
	winner = win
	end_reason = reason
	phase = Phase.BATTLE_END
	ce.append({"type": "battle_end", "winner": winner, "reason": reason})


## 최대 라운드 도달: 남은 HP 비율 높은 쪽 승, 동률 무승부.
func _judge(ce: Array) -> void:
	var a: int = _sides[0].hp * _sides[1].max_hp
	var b: int = _sides[1].hp * _sides[0].max_hp
	if a == b:
		_finish(-1, "draw", ce)
	else:
		_finish(0 if a > b else 1, "round_limit", ce)
