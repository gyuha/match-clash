class_name Board
extends RefCounted
## 8열×7행 퍼즐 보드. 좌표: x=열(0..width-1), y=행(0..height-1), y=0이 위쪽.
## 셀은 null(빈칸) 또는 Dictionary:
##   {id:int, color:int(-1=무색), special:String, owner:int(-1=없음),
##    created_turn:int, protected_until:int, locked_until:int(-1=없음)}

const WIDTH := 8
const HEIGHT := 7
enum { POWER, GUARD, VITAL, FURY, ENERGY }
const COLOR_COUNT := 5
const NO_COLOR := -1
const COLOR_LETTERS := ["R", "B", "G", "Y", "P"]
const COLOR_NAMES := ["POWER", "GUARD", "VITAL", "FURY", "ENERGY"]

const SP_NONE := "none"
const LINE_H := "line_h"
const LINE_V := "line_v"
const AREA := "area"
const COLOR_BOMB := "color_bomb"
const SP_OBSTACLE := "obstacle"  # color = NO_COLOR. 교환·매치 불가, 인접 제거·폭발로만 제거

const MIN_START_MOVES := 5
const MAX_GEN_ATTEMPTS := 1000
const MAX_SHUFFLE_ATTEMPTS := 200

var width: int
var height: int
var cells: Array = []  # index = y * width + x
var _next_id := 1


func _init(w: int = WIDTH, h: int = HEIGHT) -> void:
	width = w
	height = h
	cells.resize(w * h)


# ---------------------------------------------------------------- 생성

func make_cell(color: int, special: String = SP_NONE, owner: int = -1, created_turn: int = -1) -> Dictionary:
	var cell := {
		"id": _next_id, "color": color, "special": special, "owner": owner,
		"created_turn": created_turn,
		"protected_until": created_turn + 2 if owner >= 0 else -1,
		"locked_until": -1,
	}
	_next_id += 1
	return cell


## 시드 결정적 시작판: 자동 매치 없음, 유효 교환 ≥ MIN_START_MOVES, 특수 없음.
static func create_start(rng: PuzzleRng, w: int = WIDTH, h: int = HEIGHT) -> Board:
	var b := Board.new(w, h)
	for _attempt in MAX_GEN_ATTEMPTS:
		b._next_id = 1
		for y in h:
			for x in w:
				var allowed: Array = []
				for c in COLOR_COUNT:
					if x >= 2 and b.color_at(Vector2i(x - 1, y)) == c and b.color_at(Vector2i(x - 2, y)) == c:
						continue
					if y >= 2 and b.color_at(Vector2i(x, y - 1)) == c and b.color_at(Vector2i(x, y - 2)) == c:
						continue
					allowed.append(c)
				b.set_cell(Vector2i(x, y), b.make_cell(allowed[rng.randi_range(0, allowed.size() - 1)]))
		if b.find_valid_moves().size() >= MIN_START_MOVES:
			return b
	push_error("Board.create_start: 조건을 만족하는 판 생성 실패")
	return b


## 테스트용 명시 레이아웃. rows[y]는 문자열.
## 공백 없으면 한 글자 = 한 칸, 공백 있으면 공백 구분 토큰.
## 토큰: R B G Y P (일반), 색+h/v/a (예: "Rh" line_h, "Gv" line_v, "Ba" area),
##       "*" 또는 "C" (color_bomb), "#" (장애물), "." (빈칸). 특수는 소유자 없음(공용)으로 생성.
static func from_rows(rows: Array) -> Board:
	var parsed: Array = []
	for row in rows:
		var s := String(row).strip_edges()
		var toks: Array = []
		if s.contains(" "):
			for t in s.split(" ", false):
				toks.append(t)
		else:
			for i in s.length():
				toks.append(s[i])
		parsed.append(toks)
	var b := Board.new(parsed[0].size(), parsed.size())
	for y in b.height:
		assert(parsed[y].size() == b.width, "from_rows: 행 길이 불일치")
		for x in b.width:
			b.set_cell(Vector2i(x, y), b._parse_token(parsed[y][x]))
	return b


func _parse_token(t: String) -> Variant:
	if t == ".":
		return null
	if t == "*" or t == "C":
		return make_cell(NO_COLOR, COLOR_BOMB)
	if t == "#":
		return make_cell(NO_COLOR, SP_OBSTACLE)
	var c := COLOR_LETTERS.find(t.substr(0, 1).to_upper())
	assert(c >= 0, "from_rows: 알 수 없는 토큰 " + t)
	var sp := SP_NONE
	if t.length() > 1:
		sp = {"h": LINE_H, "v": LINE_V, "a": AREA}[t.substr(1, 1).to_lower()]
	return make_cell(c, sp)


## from_rows와 같은 토큰 형식(공백 구분)으로 직렬화.
func to_rows() -> Array:
	var out: Array = []
	for y in height:
		var toks: Array = []
		for x in width:
			var cell = get_cell(Vector2i(x, y))
			if cell == null:
				toks.append(".")
			elif cell.special == COLOR_BOMB:
				toks.append("*")
			elif cell.special == SP_OBSTACLE:
				toks.append("#")
			else:
				var t: String = COLOR_LETTERS[cell.color]
				match cell.special:
					LINE_H: t += "h"
					LINE_V: t += "v"
					AREA: t += "a"
				toks.append(t)
		out.append(" ".join(toks))
	return out


func duplicate() -> Board:
	var b := Board.new(width, height)
	b._next_id = _next_id
	for i in cells.size():
		b.cells[i] = cells[i].duplicate() if cells[i] != null else null
	return b


# ---------------------------------------------------------------- 접근

func in_bounds(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < width and p.y < height


func get_cell(p: Vector2i) -> Variant:
	return cells[p.y * width + p.x] if in_bounds(p) else null


func set_cell(p: Vector2i, cell: Variant) -> void:
	cells[p.y * width + p.x] = cell


func color_at(p: Vector2i) -> int:
	var c = get_cell(p)
	return c.color if c != null else NO_COLOR


func special_at(p: Vector2i) -> String:
	var c = get_cell(p)
	return c.special if c != null else SP_NONE


## 테스트/스킬용: p 위치 블록을 특수로 교체 (id 유지).
## owner >= 0이면 created_turn 기준 보호 규칙 적용.
func place_special(p: Vector2i, special: String, color: int, owner: int = -1, created_turn: int = -1) -> void:
	var cell := make_cell(NO_COLOR if special == COLOR_BOMB else color, special, owner, created_turn)
	var old = get_cell(p)
	if old != null:
		cell.id = old.id
	set_cell(p, cell)


static func is_adjacent(a: Vector2i, b: Vector2i) -> bool:
	return absi(a.x - b.x) + absi(a.y - b.y) == 1


# ---------------------------------------------------------------- 소유권/보호

## 생성 턴: 자동 연쇄(매치·폭발)로 발동/제거되지 않음.
static func is_fresh(cell: Variant, turn: int) -> bool:
	return cell != null and cell.owner >= 0 and turn == cell.created_turn


## 다음 상대 턴: 직접 교환·일반 매치 제외 (간접 폭발로는 발동 가능).
## 생성자가 다시 행동하는 턴(turn > created_turn, actor == owner)이나 protected_until 이후엔 해제.
static func is_locked(cell: Variant, turn: int, actor: int) -> bool:
	return cell != null and cell.owner >= 0 and turn > cell.created_turn \
		and turn < cell.protected_until and actor != cell.owner


static func is_protected(cell: Variant, turn: int, actor: int) -> bool:
	return is_fresh(cell, turn) or is_locked(cell, turn, actor)


## 잠금 블록(lock_blocks): turn <= locked_until 동안 그 칸을 포함한 교환 불가(행동자 무관). 매치·폭발은 정상.
static func is_swap_locked(cell: Variant, turn: int) -> bool:
	return cell != null and int(cell.get("locked_until", -1)) >= turn


func can_match(p: Vector2i, turn: int, actor: int) -> bool:
	var c = get_cell(p)
	return c != null and c.color >= 0 and not is_protected(c, turn, actor)


# ---------------------------------------------------------------- 매치 판정

## 가로/세로 3+ 연속 run을 찾아 셀을 공유하는 같은 색 run끼리 그룹으로 합친다.
## 반환: [{color, cells:[Vector2i], h_runs:[[Vector2i]], v_runs:[[Vector2i]]}], 결정적 순서.
func find_matches(turn: int = 0, actor: int = -1) -> Array:
	var runs: Array = []  # {dir:"h"/"v", cells}
	for horizontal in [true, false]:
		var outer := height if horizontal else width
		var inner := width if horizontal else height
		for o in outer:
			var i := 0
			while i < inner:
				var p := Vector2i(i, o) if horizontal else Vector2i(o, i)
				if not can_match(p, turn, actor):
					i += 1
					continue
				var c := color_at(p)
				var j := i + 1
				while j < inner:
					var q := Vector2i(j, o) if horizontal else Vector2i(o, j)
					if not can_match(q, turn, actor) or color_at(q) != c:
						break
					j += 1
				if j - i >= 3:
					var rc: Array = []
					for k in range(i, j):
						rc.append(Vector2i(k, o) if horizontal else Vector2i(o, k))
					runs.append({"dir": "h" if horizontal else "v", "cells": rc})
				i = j
	# union-find over runs sharing cells
	var parent: Array = range(runs.size())
	var owner_of := {}
	for r in runs.size():
		for p in runs[r].cells:
			if owner_of.has(p):
				var ra := _uf_find(parent, owner_of[p])
				var rb := _uf_find(parent, r)
				parent[maxi(ra, rb)] = mini(ra, rb)
			else:
				owner_of[p] = r
	var by_root := {}
	var order: Array = []
	for r in runs.size():
		var root := _uf_find(parent, r)
		if not by_root.has(root):
			by_root[root] = {"color": color_at(runs[r].cells[0]), "cells": [], "h_runs": [], "v_runs": []}
			order.append(root)
		var g: Dictionary = by_root[root]
		g[runs[r].dir + "_runs"].append(runs[r].cells)
		for p in runs[r].cells:
			if not g.cells.has(p):
				g.cells.append(p)
	var out: Array = []
	for root in order:
		out.append(by_root[root])
	return out


static func _uf_find(parent: Array, i: int) -> int:
	while parent[i] != i:
		i = parent[i]
	return i


func has_match(turn: int = 0, actor: int = -1) -> bool:
	for y in height:
		for x in width:
			if _line_at(Vector2i(x, y), turn, actor):
				return true
	return false


## p를 포함한 가로/세로 3+ 매치가 있는지.
func _line_at(p: Vector2i, turn: int, actor: int) -> bool:
	if not can_match(p, turn, actor):
		return false
	var c := color_at(p)
	for d in [Vector2i(1, 0), Vector2i(0, 1)]:
		var n := 1
		var q: Vector2i = p + d
		while can_match(q, turn, actor) and color_at(q) == c:
			n += 1
			q += d
		q = p - d
		while can_match(q, turn, actor) and color_at(q) == c:
			n += 1
			q -= d
		if n >= 3:
			return true
	return false


# ---------------------------------------------------------------- 교환 검증

## 보드를 변경하지 않고 교환 유효성 판정.
## 반환 {valid:bool, reason:String, kind:"match"|"special"|"combo"|""}
## reason: "out_of_bounds" | "not_adjacent" | "empty" | "obstacle" | "locked" | "protected" | "no_match" | ""
func check_swap(a: Vector2i, b: Vector2i, turn: int = 0, actor: int = -1) -> Dictionary:
	if not in_bounds(a) or not in_bounds(b):
		return {"valid": false, "reason": "out_of_bounds", "kind": ""}
	if not is_adjacent(a, b):
		return {"valid": false, "reason": "not_adjacent", "kind": ""}
	var ca = get_cell(a)
	var cb = get_cell(b)
	if ca == null or cb == null:
		return {"valid": false, "reason": "empty", "kind": ""}
	if ca.special == SP_OBSTACLE or cb.special == SP_OBSTACLE:
		return {"valid": false, "reason": "obstacle", "kind": ""}
	if is_swap_locked(ca, turn) or is_swap_locked(cb, turn):
		return {"valid": false, "reason": "locked", "kind": ""}
	if is_protected(ca, turn, actor) or is_protected(cb, turn, actor):
		return {"valid": false, "reason": "protected", "kind": ""}
	var sa: bool = ca.special != SP_NONE
	var sb: bool = cb.special != SP_NONE
	if sa and sb:
		return {"valid": true, "reason": "", "kind": "combo"}
	if sa or sb:
		return {"valid": true, "reason": "", "kind": "special"}
	set_cell(a, cb)
	set_cell(b, ca)
	var ok := _line_at(a, turn, actor) or _line_at(b, turn, actor)
	set_cell(a, ca)
	set_cell(b, cb)
	if ok:
		return {"valid": true, "reason": "", "kind": "match"}
	return {"valid": false, "reason": "no_match", "kind": ""}


## 모든 유효 교환 (각 쌍 1회, b는 a의 오른쪽 또는 아래). [{a, b, kind}]
func find_valid_moves(turn: int = 0, actor: int = -1) -> Array:
	var out: Array = []
	for y in height:
		for x in width:
			var a := Vector2i(x, y)
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				var b: Vector2i = a + d
				if not in_bounds(b):
					continue
				var r := check_swap(a, b, turn, actor)
				if r.valid:
					out.append({"a": a, "b": b, "kind": r.kind})
	return out


# ---------------------------------------------------------------- 재배치

## 일반 블록(특수 아닌 칸)의 위치만 셔플. 특수·장애물은 제자리 보존, 잠금은 블록과 함께 이동.
## 결과: 매치 없음 + 유효 수 ≥ 1 (turn/actor 기준).
## MAX_SHUFFLE_ATTEMPTS 회 셔플로 실패하면 일반 블록 색을 rng로 재추첨(색 수 보존 포기).
## 반환 {moves:[{from,to,id}], recolored:[{pos,color,id}]}
func reshuffle(rng: PuzzleRng, turn: int = 0, actor: int = -1) -> Dictionary:
	var positions: Array = []
	for y in height:
		for x in width:
			var c = get_cell(Vector2i(x, y))
			if c != null and c.special == SP_NONE:
				positions.append(Vector2i(x, y))
	var original: Array = []
	for p in positions:
		original.append(get_cell(p))
	for attempt in MAX_SHUFFLE_ATTEMPTS * 2:
		var blocks := original.duplicate()
		rng.shuffle(blocks)
		var recolor := attempt >= MAX_SHUFFLE_ATTEMPTS
		for i in positions.size():
			var blk: Dictionary = blocks[i]
			if recolor:
				blk = blk.duplicate()
				blk.color = rng.next_color()
			set_cell(positions[i], blk)
		if not has_match(turn, actor) and not find_valid_moves(turn, actor).is_empty():
			var moves: Array = []
			var recolored: Array = []
			for i in positions.size():
				var blk: Dictionary = get_cell(positions[i])
				var from: Vector2i = positions[original.find(blocks[i])]
				if from != positions[i]:
					moves.append({"from": from, "to": positions[i], "id": blk.id})
				if recolor:
					recolored.append({"pos": positions[i], "color": blk.color, "id": blk.id})
			return {"moves": moves, "recolored": recolored}
	push_error("Board.reshuffle: 실패")
	return {"moves": [], "recolored": []}
