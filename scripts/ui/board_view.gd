class_name BoardView
extends Control
## 보드 표시/입력. 엔진 이벤트를 Tween으로 재생만 하고 규칙은 계산하지 않는다.
## 재생이 끝나면 sync_board()로 엔진이 준 최종 보드에 맞춰 스냅한다.

signal swap_requested(a: Vector2i, b: Vector2i)
signal cell_tapped(pos: Vector2i)

const COLORS := [Color(0.85, 0.30, 0.28), Color(0.25, 0.48, 0.85), Color(0.25, 0.68, 0.38),
		Color(0.90, 0.75, 0.20), Color(0.62, 0.35, 0.78)]
const LETTERS := ["A", "G", "V", "F", "E"]  # 공격 방어 회복 투지 에너지
const SUFFIX := {"none": "", "line_h": "-", "line_v": "|", "area": "+", "color_bomb": ""}
const T_SWAP := 0.15
const T_REMOVE := 0.18
const T_FALL := 0.2

var input_enabled := false
## true면 탭이 교환 선택 대신 cell_tapped만 방출(스킬 대상 줄 선택용).
var target_mode := false
var cols := 8
var rows := 7
var cell := 80.0

var _grid: Array = []
var _selected := Vector2i(-1, -1)
var _press := Vector2i(-1, -1)
var _press_pos := Vector2.ZERO
var _dragged := false
var _marker: ColorRect


func setup(c: int, r: int, cell_size: float) -> void:
	cols = c
	rows = r
	cell = cell_size
	size = Vector2(c, r) * cell
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	UiUtil.rect(self, Vector2.ZERO, size, Color(0.10, 0.12, 0.18))
	_marker = UiUtil.rect(self, Vector2.ZERO, Vector2(cell, cell), Color(1, 1, 1, 0.35))
	_marker.visible = false
	_marker.z_index = 10
	_grid = []
	for x in cols:
		var col: Array = []
		col.resize(rows)
		_grid.append(col)


func _pos(p: Vector2i) -> Vector2:
	return Vector2(p.x, p.y) * cell


func _cell_at(local: Vector2) -> Vector2i:
	var p := Vector2i(floori(local.x / cell), floori(local.y / cell))
	if p.x < 0 or p.y < 0 or p.x >= cols or p.y >= rows:
		return Vector2i(-1, -1)
	return p


func _make_node(id: int, color: int, special: String, locked: bool) -> Control:
	var n := Control.new()
	add_child(n)
	n.size = Vector2(cell, cell)
	n.pivot_offset = n.size / 2
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var border := UiUtil.rect(n, Vector2.ZERO, n.size, Color.BLACK)
	border.name = "border"
	var fill := UiUtil.rect(n, Vector2(3, 3), n.size - Vector2(6, 6), Color.WHITE)
	fill.name = "fill"
	var txt := UiUtil.label(n, "", Vector2.ZERO, n.size, int(cell * 0.45))
	txt.name = "txt"
	txt.add_theme_color_override("font_outline_color", Color.BLACK)
	txt.add_theme_constant_override("outline_size", 4)
	var lock := UiUtil.label(n, "L", Vector2(cell * 0.62, 2), Vector2(cell * 0.36, cell * 0.36),
			int(cell * 0.28), Color(1, 0.9, 0.3))
	lock.name = "lock"
	n.set_meta("id", id)
	n.set_meta("sig", "")
	_style(n, color, special, locked)
	return n


func _style(n: Control, color: int, special: String, locked: bool) -> void:
	var sig := "%d|%s|%s" % [color, special, locked]
	if n.get_meta("sig") == sig:
		return
	n.set_meta("sig", sig)
	(n.get_node("fill") as ColorRect).color = COLORS[color] if color >= 0 else Color(0.85, 0.85, 0.9)
	(n.get_node("border") as ColorRect).color = Color.WHITE if special != "none" else Color(0, 0, 0, 0.4)
	(n.get_node("txt") as Label).text = (LETTERS[color] if color >= 0 else "*") + SUFFIX.get(special, "")
	(n.get_node("lock") as Label).visible = locked


## 엔진 보드(복사본)에 맞춰 블록을 정확히 재배치한다. 노드는 블록 id로 재사용.
func sync_board(board: Board, turn: int, actor: int) -> void:
	var by_id := {}
	for ch in get_children():
		if ch.has_meta("id"):
			by_id[ch.get_meta("id")] = ch
	for x in cols:
		for y in rows:
			_grid[x][y] = null
	for y in board.height:
		for x in board.width:
			var p := Vector2i(x, y)
			var cd = board.get_cell(p)
			if cd == null:
				continue
			var locked: bool = cd.owner >= 0 and Board.is_protected(cd, turn, actor)
			var n: Control = by_id.get(cd.id)
			if n == null:
				n = _make_node(cd.id, cd.color, cd.special, locked)
			else:
				by_id.erase(cd.id)
				n.scale = Vector2.ONE
				n.modulate = Color.WHITE
				_style(n, cd.color, cd.special, locked)
			n.position = _pos(p)
			_grid[x][y] = n
	for n in by_id.values():
		remove_child(n)
		n.queue_free()
	_clear_selection()


func _node_at(p: Vector2i) -> Control:
	if p.x < 0 or p.y < 0 or p.x >= cols or p.y >= rows:
		return null
	return _grid[p.x][p.y]


func _set_node(p: Vector2i, n: Control) -> void:
	if p.x >= 0 and p.y >= 0 and p.x < cols and p.y < rows:
		_grid[p.x][p.y] = n


func _move_nodes(pairs: Array, dur: float) -> void:
	if pairs.is_empty():
		return
	var tw := create_tween().set_parallel(true)
	for pr in pairs:
		tw.tween_property(pr[0], "position", pr[1], dur).set_trans(Tween.TRANS_SINE)
	await tw.finished


## 엔진 board_events를 순서대로 재생 (애니메이션).
func play(events: Array) -> void:
	for ev in events:
		match ev.type:
			"swap":
				var na := _node_at(ev.a)
				var nb := _node_at(ev.b)
				_set_node(ev.a, nb)
				_set_node(ev.b, na)
				var pairs := []
				if na: pairs.append([na, _pos(ev.b)])
				if nb: pairs.append([nb, _pos(ev.a)])
				await _move_nodes(pairs, T_SWAP)
			"special_converted":
				for c in ev.cells:
					var n := _node_at(c.pos)
					if n: _style(n, c.color, c.special, false)
			"match_groups":
				var flashed := []
				for g in ev.groups:
					for p in g.cells:
						var n := _node_at(p)
						if n: flashed.append(n)
				if not flashed.is_empty():
					var tw := create_tween().set_parallel(true)
					for n in flashed:
						tw.tween_property(n, "modulate", Color(1.7, 1.7, 1.7), 0.08)
					await tw.finished
			"special_created":
				var n := _node_at(ev.pos)
				if n: _style(n, ev.color, ev.special, false)
			"removed":
				var gone := []
				var tw := create_tween().set_parallel(true)
				for c in ev.cells:
					var n := _node_at(c.pos)
					if n == null:
						continue
					_set_node(c.pos, null)
					gone.append(n)
					tw.tween_property(n, "scale", Vector2.ZERO, T_REMOVE)
					tw.tween_property(n, "modulate:a", 0.0, T_REMOVE)
				if gone.is_empty():
					tw.kill()
				else:
					await tw.finished
					for n in gone:
						n.queue_free()
			"fall":
				var moved := []
				for m in ev.moves:
					moved.append([_node_at(m.from), m.from, m.to])
				for it in moved:
					_set_node(it[1], null)
				var pairs := []
				for it in moved:
					if it[0] == null:
						continue
					_set_node(it[2], it[0])
					pairs.append([it[0], _pos(it[2])])
				await _move_nodes(pairs, T_FALL)
			"refill":
				var pairs := []
				for s in ev.spawns:
					var n := _make_node(s.id, s.color, "none", false)
					n.position = Vector2(s.pos.x * cell, s.from_y * cell)
					_set_node(s.pos, n)
					pairs.append([n, _pos(s.pos)])
				await _move_nodes(pairs, T_FALL)
			"reshuffle":
				var moved := []
				for m in ev.moves:
					moved.append([_node_at(m.from), m.from, m.to])
				for it in moved:
					_set_node(it[1], null)
				var pairs := []
				for it in moved:
					if it[0] == null:
						continue
					_set_node(it[2], it[0])
					pairs.append([it[0], _pos(it[2])])
				for r in ev.recolored:
					var n := _node_at(r.pos)
					if n: _style(n, r.color, "none", false)
				await _move_nodes(pairs, 0.3)


## 무효 교환: 두 블록이 서로를 향했다 돌아오는 흔들림.
func shake(a: Vector2i, b: Vector2i) -> void:
	var na := _node_at(a)
	var nb := _node_at(b)
	if na == null or nb == null:
		return
	var pa := _pos(a)
	var pb := _pos(b)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(na, "position", pa.lerp(pb, 0.3), 0.08)
	tw.tween_property(nb, "position", pb.lerp(pa, 0.3), 0.08)
	tw.chain().set_parallel(true)
	tw.tween_property(na, "position", pa, 0.08)
	tw.tween_property(nb, "position", pb, 0.08)
	await tw.finished


func _clear_selection() -> void:
	_selected = Vector2i(-1, -1)
	if _marker:
		_marker.visible = false


func _gui_input(ev: InputEvent) -> void:
	if not input_enabled:
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_press = _cell_at(ev.position)
			_press_pos = ev.position
			_dragged = false
		else:
			if _press.x >= 0 and not _dragged:
				_tap(_press)
			_press = Vector2i(-1, -1)
	elif ev is InputEventMouseMotion and _press.x >= 0 and not _dragged and not target_mode \
			and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		var d: Vector2 = ev.position - _press_pos
		if d.length() > cell * 0.5:
			var dir := Vector2i(signi(int(d.x)), 0) if absf(d.x) > absf(d.y) else Vector2i(0, signi(int(d.y)))
			_dragged = true
			_clear_selection()
			swap_requested.emit(_press, _press + dir)


func _tap(p: Vector2i) -> void:
	if target_mode:
		cell_tapped.emit(p)
		return
	if _selected.x < 0 or p == _selected:
		_selected = p if p != _selected else Vector2i(-1, -1)
	elif Board.is_adjacent(_selected, p):
		var a := _selected
		_clear_selection()
		swap_requested.emit(a, p)
		return
	else:
		_selected = p
	_marker.visible = _selected.x >= 0
	_marker.position = _pos(_selected)
