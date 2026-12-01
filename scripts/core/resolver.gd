class_name PuzzleResolver
extends RefCounted
## 교환/스킬 제거 → 매치 → 특수 생성/발동 → 제거 → 낙하 → 리필 → 연쇄를 해석한다.
## 모든 함수는 static. board/rng를 제자리 변경하며, 결과 Dictionary(이벤트 + 집계)를 반환한다.
## 형식은 scripts/core/README.md 참고.

const MAX_CHAIN := 50


# ---------------------------------------------------------------- 공개 API

## a의 블록을 b로 옮기는(드래그) 교환. 무효면 보드 변경 없이 {valid:false, reason}.
static func resolve_swap(board: Board, a: Vector2i, b: Vector2i, rng: PuzzleRng, turn: int, actor: int) -> Dictionary:
	var check := board.check_swap(a, b, turn, actor)
	var result := _new_result(false)
	result.valid = check.valid
	result.reason = check.reason
	result.kind = check.kind
	if not check.valid:
		return result
	var ca: Dictionary = board.get_cell(a)
	var cb: Dictionary = board.get_cell(b)
	board.set_cell(a, cb)
	board.set_cell(b, ca)
	_emit(result, {"type": "swap", "chain": 0, "a": a, "b": b, "kind": check.kind})

	var seeds := {"triggers": [], "consumed": [], "moved": b, "partner": a}
	if check.kind == "special":
		# 특수 블록은 이동 후 위치에서 발동
		var sp_pos := b if ca.special != Board.SP_NONE else a
		var other := a if sp_pos == b else b
		var sp: Dictionary = board.get_cell(sp_pos)
		if sp.special == Board.COLOR_BOMB:
			var col: int = board.color_at(other)
			seeds.triggers.append({"pos": sp_pos, "special": sp.special, "color": col, "by": "swap",
				"cells": _cells_of_color(board, col)})
		else:
			seeds.triggers.append({"pos": sp_pos, "special": sp.special, "color": sp.color, "by": "swap"})
	elif check.kind == "combo":
		_setup_combo(board, a, b, ca, cb, seeds, result)
	_run(board, rng, turn, actor, seeds, result)
	return result


## 스킬 등에 의한 지정 칸 제거 후 연쇄. 범위 안 특수는 간접 폭발로 발동.
static func resolve_removal(board: Board, positions: Array, rng: PuzzleRng, turn: int, actor: int, from_skill: bool = true) -> Dictionary:
	var result := _new_result(from_skill)
	result.valid = true
	var clipped: Array = []
	for p in positions:
		if board.in_bounds(p):
			clipped.append(p)
	var seeds := {"triggers": [{"pos": Vector2i(-1, -1), "special": "skill", "color": Board.NO_COLOR,
		"by": "skill", "cells": clipped}], "consumed": [], "moved": null, "partner": null}
	_run(board, rng, turn, actor, seeds, result)
	return result


## 스킬이 블록을 바꾼 뒤(convert_blocks 등) 생긴 매치를 연쇄까지 해석. 매치가 없으면 이벤트 없이 chain 0.
static func resolve_matches(board: Board, rng: PuzzleRng, turn: int, actor: int, from_skill: bool = true) -> Dictionary:
	var result := _new_result(from_skill)
	result.valid = true
	if board.has_match(turn, actor):
		_run(board, rng, turn, actor, {"triggers": [], "consumed": [], "moved": null, "partner": null}, result)
	return result


## 턴 시작 시 호출: 유효 수가 없으면 재배치. 반환 {reshuffled:bool, event:Dictionary}
static func ensure_playable(board: Board, rng: PuzzleRng, turn: int, actor: int) -> Dictionary:
	if not board.find_valid_moves(turn, actor).is_empty():
		return {"reshuffled": false, "event": {}}
	var r := board.reshuffle(rng, turn, actor)
	return {"reshuffled": true, "event": {"type": "reshuffle", "chain": 0, "moves": r.moves, "recolored": r.recolored}}


# ---------------------------------------------------------------- 폭발 범위

static func effect_cells(board: Board, special: String, pos: Vector2i) -> Array:
	match special:
		Board.LINE_H:
			return _rect(board, 0, pos.y, board.width - 1, pos.y)
		Board.LINE_V:
			return _rect(board, pos.x, 0, pos.x, board.height - 1)
		Board.AREA:
			return _rect(board, pos.x - 1, pos.y - 1, pos.x + 1, pos.y + 1)
		Board.COLOR_BOMB:
			# 간접 발동(교환 상대 색 없음): 보드에 가장 많은 색 (동률이면 낮은 색 번호)
			return _cells_of_color(board, _most_common_color(board))
	return []


static func _rect(board: Board, x0: int, y0: int, x1: int, y1: int) -> Array:
	var out: Array = []
	for y in range(maxi(y0, 0), mini(y1, board.height - 1) + 1):
		for x in range(maxi(x0, 0), mini(x1, board.width - 1) + 1):
			out.append(Vector2i(x, y))
	return out


static func _union(a: Array, b: Array) -> Array:
	var out := a.duplicate()
	for p in b:
		if not out.has(p):
			out.append(p)
	return out


static func _cells_of_color(board: Board, col: int) -> Array:
	var out: Array = []
	if col < 0:
		return out
	for y in board.height:
		for x in board.width:
			if board.color_at(Vector2i(x, y)) == col:
				out.append(Vector2i(x, y))
	return out


static func _most_common_color(board: Board) -> int:
	var counts := [0, 0, 0, 0, 0]
	for c in board.cells:
		if c != null and c.color >= 0:
			counts[c.color] += 1
	var best := 0
	for i in range(1, Board.COLOR_COUNT):
		if counts[i] > counts[best]:
			best = i
	return best


static func _is_line(sp: String) -> bool:
	return sp == Board.LINE_H or sp == Board.LINE_V


static func _setup_combo(board: Board, a: Vector2i, b: Vector2i, ca: Dictionary, cb: Dictionary, seeds: Dictionary, result: Dictionary) -> void:
	# 교환된 두 특수는 각자 효과 대신 조합 효과 하나로 소비된다. 중심 = b(이동 블록 최종 위치).
	var s1: String = ca.special
	var s2: String = cb.special
	seeds.consumed = [a, b]
	var combo_name := ""
	var cells: Array = []
	if s1 == Board.COLOR_BOMB and s2 == Board.COLOR_BOMB:
		combo_name = "color+color"
		cells = _rect(board, 0, 0, board.width - 1, board.height - 1)
	elif s1 == Board.COLOR_BOMB or s2 == Board.COLOR_BOMB:
		var other: Dictionary = cb if s1 == Board.COLOR_BOMB else ca
		var to_sp: String = Board.AREA if other.special == Board.AREA else "line"
		combo_name = "color+" + ("area" if to_sp == Board.AREA else "line")
		var converted: Array = []
		for p in _cells_of_color(board, other.color):
			if p == a or p == b:
				continue
			var cell: Dictionary = board.get_cell(p)
			if cell.special != Board.SP_NONE:
				continue  # 기존 특수는 자기 효과로 발동 (보호 중인 생성 턴 특수는 아래에서 걸러짐)
			# 라인 방향: (x+y) 짝수 → line_h, 홀수 → line_v
			var sp := to_sp
			if to_sp == "line":
				sp = Board.LINE_H if (p.x + p.y) % 2 == 0 else Board.LINE_V
			cell.special = sp
			cell.owner = -1
			cell.created_turn = -1
			cell.protected_until = -1
			converted.append({"pos": p, "special": sp, "color": cell.color, "id": cell.id})
		_emit(result, {"type": "special_converted", "chain": 1, "cells": converted})
		cells = _cells_of_color(board, other.color)
		for p in [a, b]:
			if not cells.has(p):
				cells.append(p)
	elif _is_line(s1) and _is_line(s2):
		combo_name = "line+line"
		cells = _union(effect_cells(board, Board.LINE_H, b), effect_cells(board, Board.LINE_V, b))
	elif s1 == Board.AREA and s2 == Board.AREA:
		combo_name = "area+area"
		cells = _rect(board, b.x - 2, b.y - 2, b.x + 2, b.y + 2)
	else:
		combo_name = "line+area"
		cells = _union(_rect(board, 0, b.y - 1, board.width - 1, b.y + 1),
			_rect(board, b.x - 1, 0, b.x + 1, board.height - 1))
	seeds.triggers.append({"pos": b, "special": combo_name, "color": Board.NO_COLOR, "by": "combo", "cells": cells})


# ---------------------------------------------------------------- 단계 루프

static func _new_result(from_skill: bool) -> Dictionary:
	return {
		"valid": false, "reason": "", "kind": "",
		"events": [],
		"totals": {
			"removed_by_color": [0, 0, 0, 0, 0],
			"colorless_removed": 0,
			"n": 0, "r": 0,
			"specials_removed": 0, "specials_created": 0, "specials_triggered": 0,
			"chain": 0, "chain_capped": false, "from_skill": from_skill,
			"obstacles_cleared": 0,
		},
	}


static func _emit(result: Dictionary, ev: Dictionary) -> void:
	result.events.append(ev)


static func _run(board: Board, rng: PuzzleRng, turn: int, actor: int, seeds: Dictionary, result: Dictionary) -> void:
	var chain := 1
	_stage(board, rng, turn, actor, chain, seeds, result)
	var empty := {"triggers": [], "consumed": [], "moved": null, "partner": null}
	while board.has_match(turn, actor):
		if chain >= MAX_CHAIN:
			result.totals.chain_capped = true
			break
		chain += 1
		_stage(board, rng, turn, actor, chain, empty, result)
	result.totals.chain = chain


static func _stage(board: Board, rng: PuzzleRng, turn: int, actor: int, chain: int, seeds: Dictionary, result: Dictionary) -> void:
	var totals: Dictionary = result.totals
	# 1) 매치 그룹 + 특수 생성 계획
	var groups := board.find_matches(turn, actor)
	var creations: Array = []  # {pos, special, color}
	var creation_pos := {}
	var group_events: Array = []
	for g in groups:
		var sp := _group_special(g)
		var ge := {"color": g.color, "cells": g.cells, "special": sp}
		group_events.append(ge)
		if sp == Board.SP_NONE:
			continue
		var pos = _spawn_pos(board, g, seeds.moved, seeds.partner)
		if pos == null:
			ge.special = Board.SP_NONE
			continue
		creations.append({"pos": pos, "special": sp, "color": Board.NO_COLOR if sp == Board.COLOR_BOMB else g.color})
		creation_pos[pos] = true
	if not group_events.is_empty():
		_emit(result, {"type": "match_groups", "chain": chain, "groups": group_events})

	# 2) 제거 집합 + 발동 큐
	var remove := {}  # Vector2i -> true (삽입 순서 유지)
	var triggered := {}
	var queue: Array = []
	for p in seeds.consumed:
		remove[p] = true
		triggered[p] = true
	for t in seeds.triggers:
		queue.append(t)
		if board.in_bounds(t.pos):
			triggered[t.pos] = true
	for g in groups:
		for p in g.cells:
			if creation_pos.has(p):
				continue
			remove[p] = true
			var c: Dictionary = board.get_cell(p)
			if c.special != Board.SP_NONE and not triggered.has(p):
				triggered[p] = true
				queue.append({"pos": p, "special": c.special, "color": c.color, "by": "match"})
	var qi := 0
	while qi < queue.size():
		var t: Dictionary = queue[qi]
		qi += 1
		var area: Array = t.cells if t.has("cells") else effect_cells(board, t.special, t.pos)
		if board.in_bounds(t.pos):
			remove[t.pos] = true
		_emit(result, {"type": "special_triggered", "chain": chain, "pos": t.pos, "special": t.special,
			"color": t.color, "by": t.by, "cells": area})
		if t.by != "skill":
			totals.specials_triggered += 1
		for p in area:
			if creation_pos.has(p):
				continue
			var c = board.get_cell(p)
			if c == null or Board.is_fresh(c, turn):
				continue  # 생성 턴 특수: 폭발에 제거·발동되지 않음
			remove[p] = true
			if c.special != Board.SP_NONE and c.special != Board.SP_OBSTACLE and not triggered.has(p):
				triggered[p] = true
				queue.append({"pos": p, "special": c.special, "color": c.color, "by": "explosion"})
	# 장애물: 이 단계에서 제거되는 칸과 상하좌우로 인접하면 함께 제거 (장애물끼리는 전파 안 함)
	for p in remove.keys():
		if creation_pos.has(p) or board.special_at(p) == Board.SP_OBSTACLE or board.get_cell(p) == null:
			continue
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if board.special_at(p + d) == Board.SP_OBSTACLE:
				remove[p + d] = true

	# 3) 특수 생성 (변환된 칸은 제거 수 제외, 블록 id 유지)
	for cr in creations:
		var old: Dictionary = board.get_cell(cr.pos)
		var cell := board.make_cell(cr.color, cr.special, actor, turn)
		cell.id = old.id
		board.set_cell(cr.pos, cell)
		totals.specials_created += 1
		_emit(result, {"type": "special_created", "chain": chain, "pos": cr.pos, "special": cr.special,
			"color": cr.color, "owner": actor, "id": cell.id})

	# 4) 제거
	var removed: Array = []
	for p in remove:
		if creation_pos.has(p):
			continue
		var c = board.get_cell(p)
		if c == null:
			continue
		removed.append({"pos": p, "color": c.color, "special": c.special, "id": c.id})
		board.set_cell(p, null)
		if c.special == Board.SP_OBSTACLE:
			totals.obstacles_cleared += 1  # N·색 집계 제외
			continue
		totals.n += 1
		if c.color >= 0:
			totals.removed_by_color[c.color] += 1
		else:
			totals.colorless_removed += 1
		if c.special != Board.SP_NONE:
			totals.specials_removed += 1
	totals.r = totals.removed_by_color[Board.POWER]
	_emit(result, {"type": "removed", "chain": chain, "cells": removed})

	# 5) 낙하 + 리필
	_fall_and_refill(board, rng, chain, result)


static func _fall_and_refill(board: Board, rng: PuzzleRng, chain: int, result: Dictionary) -> void:
	var moves: Array = []
	var spawns: Array = []
	for x in board.width:
		var write := board.height - 1
		for y in range(board.height - 1, -1, -1):
			var c = board.get_cell(Vector2i(x, y))
			if c == null:
				continue
			if y != write:
				board.set_cell(Vector2i(x, write), c)
				board.set_cell(Vector2i(x, y), null)
				moves.append({"from": Vector2i(x, y), "to": Vector2i(x, write), "id": c.id})
			write -= 1
		# 리필: 열 왼→오, 열 안에서 위(y=0)→아래 순서로 rng 소비
		var empty_count := write + 1
		for y in range(0, empty_count):
			var cell := board.make_cell(rng.next_color())
			board.set_cell(Vector2i(x, y), cell)
			spawns.append({"pos": Vector2i(x, y), "color": cell.color, "id": cell.id, "from_y": y - empty_count})
	_emit(result, {"type": "fall", "chain": chain, "moves": moves})
	_emit(result, {"type": "refill", "chain": chain, "spawns": spawns})


# ---------------------------------------------------------------- 특수 판정

## 그룹 우선순위: 일직선 5+ → color_bomb > 가로·세로 run 교차(T/L/+) → area > 가로4 line_h / 세로4 line_v.
static func _group_special(g: Dictionary) -> String:
	for r in g.h_runs + g.v_runs:
		if r.size() >= 5:
			return Board.COLOR_BOMB
	if not g.h_runs.is_empty() and not g.v_runs.is_empty():
		return Board.AREA
	for r in g.h_runs:
		if r.size() >= 4:
			return Board.LINE_H
	for r in g.v_runs:
		if r.size() >= 4:
			return Board.LINE_V
	return Board.SP_NONE


## 생성 위치: 이동 블록 최종 위치 → 교환 상대 위치 → T/L 교차점 → 그룹 중앙.
## 유효 위치 = 그룹 내이면서 현재 특수가 아닌 칸. 없으면 null(생성 안 함).
static func _spawn_pos(board: Board, g: Dictionary, moved, partner) -> Variant:
	var valid: Array = []
	for p in g.cells:
		if board.special_at(p) == Board.SP_NONE:
			valid.append(p)
	if valid.is_empty():
		return null
	for cand in [moved, partner]:
		if cand != null and valid.has(cand):
			return cand
	var inter: Array = []
	if not g.h_runs.is_empty() and not g.v_runs.is_empty():
		var hs := {}
		for r in g.h_runs:
			for p in r:
				hs[p] = true
		for r in g.v_runs:
			for p in r:
				if hs.has(p) and valid.has(p):
					inter.append(p)
	return _closest_to_center(g.cells, inter if not inter.is_empty() else valid)


## 그룹 좌표 평균에 가장 가까운 후보. 동률: y 작은 것(위쪽) → x 작은 것(왼쪽).
static func _closest_to_center(group_cells: Array, candidates: Array) -> Vector2i:
	var cx := 0.0
	var cy := 0.0
	for p in group_cells:
		cx += p.x
		cy += p.y
	cx /= group_cells.size()
	cy /= group_cells.size()
	var best: Vector2i = candidates[0]
	var best_d := INF
	for p in candidates:
		var d: float = (p.x - cx) * (p.x - cx) + (p.y - cy) * (p.y - cy)
		if d < best_d - 0.0001 or (absf(d - best_d) <= 0.0001 and (p.y < best.y or (p.y == best.y and p.x < best.x))):
			best = p
			best_d = d
	return best
