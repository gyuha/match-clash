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
const ERR_SKILL_SEALED := "skill_sealed"

const SLOTS := ["skill", "ultimate"]
## 보드를 바꾸는 스킬 효과. 사용 후 ensure_playable로 막힌 판을 재배치한다.
const BOARD_EFFECTS := ["clear_rows_adjacent", "clear_area", "convert_blocks", "spawn_special", "lock_blocks", "place_obstacles"]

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
		"sealed": {},   # {slot: 남은 자기 턴 수} — 상대의 seal_enemy_skill
		"reflect": {},  # {ratio, max} — shield_reflect 사용 후 다음 상대 턴 동안만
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
			"sealed": s.sealed.duplicate(),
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
## target: clear_rows_adjacent는 {"index": 시작 행(가로) 또는 열(세로)},
##         clear_area는 {"index": 중심 칸 y*width+x}.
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
	if side.sealed.get(slot, 0) > 0:
		return _fail(ERR_SKILL_SEALED)
	if side.cooldowns[slot] > 0:
		return _fail(ERR_COOLDOWN)
	if side.energy < int(sk.cost):
		return _fail(ERR_NOT_ENOUGH_ENERGY)
	var eff: Dictionary = sk.effect
	var clear_pos: Array = []
	if eff.type == "clear_rows_adjacent" or eff.type == "clear_area":
		clear_pos = _rows_positions(eff, target) if eff.type == "clear_rows_adjacent" else _area_positions(eff, target)
		if clear_pos.is_empty():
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
		"clear_rows_adjacent", "clear_area":
			_apply_skill_resolution(PuzzleResolver.resolve_removal(_board, clear_pos, _rng, turn, actor, true), board_events)
		"convert_blocks":
			var to_c: int = Board.COLOR_LETTERS.find(String(eff.to_color))
			var cells: Array = []
			for p in _random_normal_cells(int(eff.count), to_c):
				var c: Dictionary = _board.get_cell(p)
				cells.append({"pos": p, "id": c.id, "from_color": c.color, "color": to_c, "special": Board.SP_NONE})
				c.color = to_c
			board_events.append({"type": "blocks_converted", "chain": 0, "cells": cells})
			_apply_skill_resolution(PuzzleResolver.resolve_matches(_board, _rng, turn, actor, true), board_events)
		"spawn_special":
			for p in _random_normal_cells(int(eff.count)):
				_board.place_special(p, eff.special, _board.color_at(p), actor, turn)
				var c: Dictionary = _board.get_cell(p)
				board_events.append({"type": "special_created", "chain": 0, "pos": p, "special": c.special,
					"color": c.color, "owner": actor, "id": c.id})
		"lock_blocks":
			var until: int = turn + 2 * int(eff.turns) - 1  # 상대의 다음 turns개 자기 턴 종료까지
			var cells: Array = []
			for p in _random_normal_cells(int(eff.count)):
				var c: Dictionary = _board.get_cell(p)
				c.locked_until = maxi(int(c.get("locked_until", -1)), until)
				cells.append({"pos": p, "id": c.id, "locked_until": c.locked_until})
			board_events.append({"type": "blocks_locked", "chain": 0, "cells": cells})
		"place_obstacles":
			var cells: Array = []
			for p in _random_normal_cells(int(eff.count)):
				var c := _board.make_cell(Board.NO_COLOR, Board.SP_OBSTACLE)
				c.id = _board.get_cell(p).id
				_board.set_cell(p, c)
				cells.append({"pos": p, "id": c.id, "color": Board.NO_COLOR, "special": Board.SP_OBSTACLE})
			board_events.append({"type": "obstacles_placed", "chain": 0, "cells": cells})
		"attack_buff_turn":
			_ts.attack_buff += float(eff.multiplier)
			ce.append({"type": "attack_buff", "actor": actor, "value": _ts.attack_buff})
		"direct_damage":
			_ts.skill_damage += float(eff.amount)
			ce.append({"type": "skill_damage_pending", "actor": actor, "amount": float(eff.amount)})
		"heal_hp":
			var h := clampi(int(eff.amount), 0, side.max_hp - side.hp)
			side.hp += h
			ce.append({"type": "heal", "actor": actor, "delta": h, "value": side.hp})
		"gain_shield":
			_add_shield(side, int(eff.amount), actor, ce)
		"gain_energy":
			var e_before: int = side.energy
			side.energy = CombatMath.energy_after(side.energy, int(eff.amount))
			ce.append({"type": "energy", "actor": actor, "delta": side.energy - e_before, "value": side.energy})
		"seal_enemy_skill":
			foe.sealed[eff.slot] = maxi(foe.sealed.get(eff.slot, 0), int(eff.turns))
			ce.append({"type": "seal", "actor": actor, "target": 1 - actor, "slot": eff.slot,
				"turns": foe.sealed[eff.slot]})
		"shield_reflect":
			_add_shield(side, int(eff.shield), actor, ce)
			side.reflect = {"ratio": float(eff.ratio), "max": int(eff.max)}
	if BOARD_EFFECTS.has(eff.type):
		var pl := PuzzleResolver.ensure_playable(_board, _rng, turn, actor)
		if pl.reshuffled:
			board_events.append(pl.event)
	_busy = false
	return {"ok": true, "code": OK, "reason": "", "board_events": board_events, "combat_events": ce}


## 보호막 획득(총량 상한 20, 기본 지속 규칙) + shield 이벤트.
func _add_shield(side: Dictionary, amount: int, actor: int, ce: Array) -> void:
	var sh := CombatMath.shield_gain(shield_total(side), amount)
	if sh > 0:
		side.shields.append({"amount": sh, "expires_turn": turn + 2})
	ce.append({"type": "shield", "actor": actor, "delta": sh, "value": shield_total(side)})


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


## clear_area: index 칸 중심 size×size. 경계에서는 안쪽으로 밀어 크기를 유지.
func _area_positions(eff: Dictionary, target: Dictionary) -> Array:
	var idx = target.get("index")
	if not (idx is int or idx is float):
		return []
	idx = int(idx)
	if idx < 0 or idx >= _board.width * _board.height:
		return []
	var w := mini(int(eff.get("size", 3)), _board.width)
	var h := mini(int(eff.get("size", 3)), _board.height)
	var x0 := clampi(idx % _board.width - w / 2, 0, _board.width - w)
	var y0 := clampi(idx / _board.width - h / 2, 0, _board.height - h)
	var out: Array = []
	for y in range(y0, y0 + h):
		for x in range(x0, x0 + w):
			out.append(Vector2i(x, y))
	return out


## 무작위 일반 블록(특수·장애물 아님, skip_color 색 제외) 최대 count개. 전투 RNG로만 고른다(같은 시드 = 같은 칸).
func _random_normal_cells(count: int, skip_color: int = Board.NO_COLOR) -> Array:
	var pool: Array = []
	for y in _board.height:
		for x in _board.width:
			var c = _board.get_cell(Vector2i(x, y))
			if c != null and c.special == Board.SP_NONE and c.color != skip_color:
				pool.append(Vector2i(x, y))
	var out: Array = []
	while out.size() < count and not pool.is_empty():
		out.append(pool.pop_at(_rng.randi_range(0, pool.size() - 1)))
	return out


## 스킬 보드 해석 결과 반영: 이벤트 누적, 정산용 집계(에너지 제외는 _settle), 생성된 컬러 폭탄 수.
func _apply_skill_resolution(res: Dictionary, board_events: Array) -> void:
	board_events.append_array(res.events)
	_ts.skill_totals = res.totals
	_ts.color_bombs += _count_created(res.events, Board.COLOR_BOMB)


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
	elif _sides[actor].hp <= 0:  # 반사로 공격자만 쓰러짐
		_finish(1 - actor, "ko", ce)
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
	# 반사: 상대가 직전 자기 턴에 shield_reflect를 썼으면 흡수량 × ratio(최대 max)를 공격자 HP에 직접. 재반사 없음.
	if not foe.reflect.is_empty() and dmg.absorbed > 0:
		var rf := CombatMath.reflect_damage(dmg.absorbed, foe.reflect.ratio, foe.reflect.max)
		side.hp = maxi(0, side.hp - rf)
		ce.append({"type": "reflect", "actor": 1 - actor, "target": actor, "amount": rf, "target_hp": side.hp})

	# 자원: 보호막 / 회복 / 에너지(스킬 제거분 제외) / 투지. 블록 보너스 패시브는 블록 수에 더해 같은 상한을 거친다.
	var guard_n: int = by_color[Board.GUARD]
	var vital_n: int = by_color[Board.VITAL]
	var fury_n: int = by_color[Board.FURY]
	match pe.get("type", ""):
		"guard_block_bonus":
			guard_n += int(guard_n * float(pe.per_block))
		"heal_block_bonus":
			vital_n += int(vital_n * float(pe.per_block))
		"fury_gain_bonus":
			fury_n += int(fury_n * float(pe.per_block))
	_add_shield(side, guard_n, actor, ce)
	# 반사로 이미 쓰러졌으면 같은 교환의 블록 회복으로 되살아나지 않는다(부활 없음).
	var heal := 0 if side.hp <= 0 else CombatMath.heal_amount(side.hp, side.max_hp, vital_n)
	side.hp += heal
	ce.append({"type": "heal", "actor": actor, "delta": heal, "value": side.hp})
	var e_gain: int = sw.removed_by_color[Board.ENERGY] * CombatMath.ENERGY_PER_BLOCK + energy_bonus
	if foe.passive.get("type", "") == "enemy_energy_gain_reduce":
		e_gain = maxi(0, e_gain - int(foe.passive.amount))
	var e_before: int = side.energy
	side.energy = CombatMath.energy_after(side.energy, e_gain)
	ce.append({"type": "energy", "actor": actor, "delta": side.energy - e_before, "value": side.energy})
	if _ts.fury_active:
		side.fury = 0
		ce.append({"type": "fury_spent", "actor": actor})
	var f_before: int = side.fury
	side.fury = CombatMath.fury_after(side.fury, fury_n)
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
	for slot in side.sealed.keys():  # 봉인은 봉인된 쪽의 턴이 끝날 때 1 감소
		side.sealed[slot] -= 1
		if side.sealed[slot] <= 0:
			side.sealed.erase(slot)
	_sides[1 - actor].reflect = {}  # 반사는 상대의 다음 한 턴만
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
