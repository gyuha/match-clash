class_name BoardView
extends Control
## 보드 표시/입력 (Concept A-v2 에디토리얼 매트 라운드 타일 적용).
## 엔진 이벤트를 Tween으로 재생만 하고 규칙은 계산하지 않는다.
## 재생이 끝나면 sync_board()로 엔진이 준 최종 보드에 맞춰 스냅한다.

signal swap_requested(a: Vector2i, b: Vector2i)
signal cell_tapped(pos: Vector2i)

const TILE_PATHS := [
	"res://images/ui/tiles/tile_0_red.png",
	"res://images/ui/tiles/tile_1_blue.png",
	"res://images/ui/tiles/tile_2_green.png",
	"res://images/ui/tiles/tile_3_yellow.png",
	"res://images/ui/tiles/tile_4_purple.png",
]
const COLOR_BOMB_PATH := "res://images/ui/tiles/tile_color_bomb.png"
const OBSTACLE_PATH := "res://images/ui/tiles/tile_obstacle.png"
const SPECIAL_GLYPHS := {"none": "", "line_h": "↔", "line_v": "↕", "area": "✸", "color_bomb": ""}
const T_SWAP := 0.14
const T_REMOVE := 0.18
const T_FALL := 0.20
const T_PULSE := 0.22
const LOCK_BORDER := Color("#38BDF8")

var input_enabled := false
## true면 탭이 교환 선택 대신 cell_tapped만 방출(스킬 대상 줄 선택용).
var target_mode := false
var cols := 8
var rows := 7
var cell := 80.0

var _tile_textures: Array = []
var _color_bomb_tex: Texture2D
var _obstacle_tex: Texture2D
var _grid: Array = []
var _selected := Vector2i(-1, -1)
var _press := Vector2i(-1, -1)
var _press_pos := Vector2.ZERO
var _dragged := false
var _marker: Panel
var _turn := 0  # 마지막 sync_board의 턴. 잠금 남은 턴 표시용


func setup(c: int, r: int, cell_size: float) -> void:
	cols = c
	rows = r
	cell = cell_size
	size = Vector2(c, r) * cell
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP

	_tile_textures.clear()
	for p in TILE_PATHS:
		_tile_textures.append(EditorialUi.load_tex(p))
	_color_bomb_tex = EditorialUi.load_tex(COLOR_BOMB_PATH)
	_obstacle_tex = EditorialUi.load_tex(OBSTACLE_PATH)

	# 딥 차콜 체커보드 슬롯 배경
	var bg := Control.new()
	add_child(bg)
	bg.size = size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for y in rows:
		for x in cols:
			var slot := ColorRect.new()
			bg.add_child(slot)
			slot.position = Vector2(x * cell + 2, y * cell + 2)
			slot.size = Vector2(cell - 4, cell - 4)
			slot.color = Color("#1A1E29") if ((x + y) % 2 == 0) else Color("#151822")
			slot.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# 선택 하이라이트 마커 (골드 외곽선)
	_marker = Panel.new()
	add_child(_marker)
	_marker.size = Vector2(cell, cell)
	_marker.add_theme_stylebox_override("panel",
			EditorialUi.make_flat_style(Color(1, 0.9, 0.2, 0.22), EditorialUi.GOLD_BRIGHT, 4, 12))
	_marker.visible = false
	_marker.z_index = 10
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE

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


func _make_node(id: int, color: int, special: String, locked: bool, lock_left := 0) -> Control:
	var n := Control.new()
	add_child(n)
	n.size = Vector2(cell, cell)
	n.pivot_offset = n.size / 2.0
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var tex_rect := TextureRect.new()
	n.add_child(tex_rect)
	tex_rect.name = "tex"
	tex_rect.position = Vector2(2, 2)
	tex_rect.size = n.size - Vector2(4, 4)
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var rim := Panel.new()
	n.add_child(rim)
	rim.name = "rim"
	rim.position = Vector2(2, 2)
	rim.size = n.size - Vector2(4, 4)
	rim.visible = false
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sp_lbl := UiUtil.label(n, "", Vector2.ZERO, n.size, int(cell * 0.56), Color.WHITE)
	sp_lbl.name = "sp"
	sp_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	sp_lbl.add_theme_constant_override("outline_size", 6)

	var prot := UiUtil.label(n, "🔒", Vector2(cell * 0.54, 2), Vector2(cell * 0.44, cell * 0.40),
			int(cell * 0.28), EditorialUi.GOLD_BRIGHT)
	prot.name = "lock"
	prot.add_theme_color_override("font_outline_color", Color.BLACK)
	prot.add_theme_constant_override("outline_size", 4)

	var chain := UiUtil.label(n, "", Vector2(4, cell * 0.58), Vector2(cell * 0.65, cell * 0.38),
			int(cell * 0.24), LOCK_BORDER, HORIZONTAL_ALIGNMENT_LEFT)
	chain.name = "chain"
	chain.add_theme_color_override("font_outline_color", Color.BLACK)
	chain.add_theme_constant_override("outline_size", 4)

	n.set_meta("id", id)
	n.set_meta("sig", "")
	_style(n, color, special, locked, lock_left)
	return n


## lock_left: 교환 잠금 남은 턴(상대 기준 자기 턴 수). 0이면 잠금 없음.
func _style(n: Control, color: int, special: String, locked: bool, lock_left := 0) -> void:
	var sig := "%d|%s|%s|%d" % [color, special, locked, lock_left]
	if n.get_meta("sig") == sig:
		return
	n.set_meta("sig", sig)
	n.set_meta("style", [color, special, locked])
	n.set_meta("lock_left", lock_left)

	var obstacle := special == Board.SP_OBSTACLE
	var tex_rect := n.get_node("tex") as TextureRect
	if obstacle:
		tex_rect.texture = _obstacle_tex
	elif special == "color_bomb" or color < 0:
		tex_rect.texture = _color_bomb_tex
	elif color >= 0 and color < _tile_textures.size():
		tex_rect.texture = _tile_textures[color]

	var rim := n.get_node("rim") as Panel
	if lock_left > 0:
		rim.visible = true
		rim.add_theme_stylebox_override("panel",
				EditorialUi.make_flat_style(Color(0.22, 0.74, 0.97, 0.14), LOCK_BORDER, 4, 12))
	elif special != "none" and not obstacle:
		rim.visible = true
		rim.add_theme_stylebox_override("panel",
				EditorialUi.make_flat_style(Color(1, 1, 1, 0.10), EditorialUi.GOLD_BRIGHT if locked else Color.WHITE, 3, 12))
	else:
		rim.visible = false

	(n.get_node("sp") as Label).text = SPECIAL_GLYPHS.get(special, "")
	(n.get_node("lock") as Label).visible = locked
	(n.get_node("chain") as Label).text = ("잠%d" % lock_left) if lock_left > 0 else ""


## locked_until까지 남은 '자기 턴' 수(턴은 양측 교대). turn..locked_until 칸 수의 올림 절반.
func _lock_left(locked_until: int) -> int:
	return maxi(0, (locked_until - _turn + 2) / 2)


## 보드 효과 연출: 바뀐 블록을 살짝 키웠다 되돌린다.
func _pulse(nodes: Array) -> void:
	if nodes.is_empty():
		return
	var tw := create_tween().set_parallel(true)
	for n in nodes:
		tw.tween_property(n, "scale", Vector2(1.22, 1.22), T_PULSE * 0.5)
	tw.chain().set_parallel(true)
	for n in nodes:
		tw.tween_property(n, "scale", Vector2.ONE, T_PULSE * 0.5)
	await tw.finished


## 엔진 보드(복사본)에 맞춰 블록을 정확히 재배치한다. 노드는 블록 id로 재사용.
func sync_board(board: Board, turn: int, actor: int) -> void:
	_turn = turn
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
			var lock_left := _lock_left(int(cd.get("locked_until", -1)))
			var n: Control = by_id.get(cd.id)
			if n == null:
				n = _make_node(cd.id, cd.color, cd.special, locked, lock_left)
			else:
				by_id.erase(cd.id)
				n.scale = Vector2.ONE
				n.modulate = Color.WHITE
				_style(n, cd.color, cd.special, locked, lock_left)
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
						tw.tween_property(n, "modulate", Color(1.65, 1.65, 1.65), 0.08)
					await tw.finished
			"special_created":
				var n := _node_at(ev.pos)
				if n:
					_style(n, ev.color, ev.special, false, n.get_meta("lock_left", 0))
					if ev.chain == 0:
						await _pulse([n])
			"blocks_converted", "obstacles_placed":
				var changed := []
				for c in ev.cells:
					var n := _node_at(c.pos)
					if n:
						_style(n, c.color, c.special, false, n.get_meta("lock_left", 0))
						changed.append(n)
				await _pulse(changed)
			"blocks_locked":
				var changed := []
				for c in ev.cells:
					var n := _node_at(c.pos)
					if n:
						var st: Array = n.get_meta("style")
						_style(n, st[0], st[1], st[2], _lock_left(int(c.locked_until)))
						changed.append(n)
				await _pulse(changed)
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
