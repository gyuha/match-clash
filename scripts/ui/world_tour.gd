extends Control
## 월드투어 대결 선택 화면 (Concept 3 — 파이트 나이트 메인 포스터 + 5스테이지 티켓 바).
## 잠금/해금 스테이지 프리뷰 → 대사 모달 → 전투 진입.

const DIFF_LABELS := {
	"beginner": "BEGINNER",
	"normal": "NORMAL",
	"advanced": "ADVANCED",
	"expert": "EXPERT",
}
const SHORT_STAGE_NAMES := {
	"prologue_1": "골목 연습",
	"prologue_2": "동네 시장",
	"prologue_3": "체육관",
	"prologue_4": "야시장",
	"prologue_5": "예선 결승",
}

var _stages: Array = []
var _selected_stage_id: String = ""
var _tickets: Dictionary = {}
var _ambient_time: float = 0.0
var _swap_tween: Tween

var _backdrop: TourBackdrop
var _watermark: TextureRect
var _poster_root: Control
var _opp_holder: Control
var _base_opp_pos: Vector2

# 메인 포스터 동적 요소
var _match_num_label: Label
var _stage_title_label: Label
var _diff_label: Label
var _player_portrait: TextureRect
var _player_flag: TextureRect
var _player_name_label: Label
var _opp_portrait: TextureRect
var _opp_flag: TextureRect
var _opp_name_label: Label
var _announcer_label: Label
var _start_btn: EditorialUi.PrimaryCtaButton

# 전투 전 대사 모달
var _dialog_layer: Control
var _dialog_title: Label
var _dialog_label: Label
var _dialog_next: EditorialUi.PrimaryCtaButton
var _dialog_lines: Array = []
var _dialog_index := 0
var _dialog_stage := ""


## 전체 배경 대각선 브러시 스트로크 (좌측 보라 / 우측 골드).
class TourBackdrop extends Control:
	var slash_progress: float = 1.0:
		set(v):
			slash_progress = clampf(v, 0.0, 1.2)
			queue_redraw()
	var drift: float = 0.0:
		set(v):
			drift = v
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 4.0 or h <= 4.0:
			return
		draw_rect(Rect2(Vector2.ZERO, size), EditorialUi.GALLERY_WHITE, true)

		var slide := (1.0 - slash_progress) * (w * 0.65)
		# 좌측 상단 → 좌측 하단 보라 브러시 슬래시
		draw_colored_polygon(PackedVector2Array([
			Vector2(-w * 0.08 - slide, h * 0.06 + drift),
			Vector2(w * 0.24 - slide, h * 0.06 + drift),
			Vector2(w * 0.06 - slide, h * 0.44 + drift),
			Vector2(-w * 0.12 - slide, h * 0.44 + drift),
		]), EditorialUi.PURPLE_BRIGHT)
		draw_colored_polygon(PackedVector2Array([
			Vector2(-w * 0.04 - slide, h * 0.64 + drift),
			Vector2(w * 0.48 - slide, h * 0.24 + drift),
			Vector2(w * 0.56 - slide, h * 0.34 + drift),
			Vector2(w * 0.06 - slide, h * 0.72 + drift),
		]), Color(EditorialUi.PURPLE_BRIGHT.r, EditorialUi.PURPLE_BRIGHT.g, EditorialUi.PURPLE_BRIGHT.b, 0.88))

		# 우측 상단 → 중앙 골드 브러시 슬래시
		draw_colored_polygon(PackedVector2Array([
			Vector2(w * 0.46 + slide, h * 0.62 - drift),
			Vector2(w * 1.08 + slide, h * 0.10 - drift),
			Vector2(w * 1.14 + slide, h * 0.28 - drift),
			Vector2(w * 0.58 + slide, h * 0.72 - drift),
		]), EditorialUi.GOLD_BRIGHT)


## 에디토리얼 바코드.
class MiniBarcode extends Control:
	func _draw() -> void:
		var pat := [3, 1, 2, 1, 4, 1, 2, 2, 1, 3, 1, 2, 1, 3, 2, 1, 3]
		var x := 0.0
		for i in pat.size():
			var bw := float(pat[i]) * 2.0
			if i % 2 == 0:
				draw_rect(Rect2(x, 0, bw, size.y), EditorialUi.INK_DARK, true)
			x += bw + 1.6
			if x > size.x:
				break


## 중앙 VS 엠블럼.
class VsBadge extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var cx := w * 0.5
		var cy := h * 0.5
		# 다이아몬드 블랙+골드 배지
		var outer := PackedVector2Array([
			Vector2(cx, 2), Vector2(w - 4, cy), Vector2(cx, h - 2), Vector2(4, cy)
		])
		draw_colored_polygon(outer, EditorialUi.CHARCOAL)
		var out_line := outer.duplicate()
		out_line.append(outer[0])
		draw_polyline(out_line, EditorialUi.GOLD_BRIGHT, 4.0, true)

		var inner := PackedVector2Array([
			Vector2(cx, 12), Vector2(w - 16, cy), Vector2(cx, h - 12), Vector2(16, cy)
		])
		draw_colored_polygon(inner, Color(EditorialUi.PURPLE.r, EditorialUi.PURPLE.g, EditorialUi.PURPLE.b, 0.35))


## 하단 5스테이지 가로 티켓 버튼.
class StageTicketButton extends Button:
	var stage_id: String = ""
	var order_num: int = 1
	var short_title: String = ""
	var opponent_name: String = ""
	var unlocked: bool = false
	var cleared: bool = false
	var is_boss: bool = false
	var is_selected: bool = false:
		set(v):
			if is_selected != v:
				is_selected = v
				_sync_style()
				queue_redraw()

	var _num_lbl: Label
	var _title_lbl: Label
	var _opp_lbl: Label
	var _status_lbl: Label

	func _ready() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		text = ""
		var empty := StyleBoxEmpty.new()
		add_theme_stylebox_override("normal", empty)
		add_theme_stylebox_override("hover", empty)
		add_theme_stylebox_override("pressed", empty)
		add_theme_stylebox_override("focus", empty)

		var vb := VBoxContainer.new()
		add_child(vb)
		vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		vb.offset_left = 8.0
		vb.offset_top = 10.0
		vb.offset_right = -8.0
		vb.offset_bottom = -10.0
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 4)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE

		_num_lbl = Label.new()
		vb.add_child(_num_lbl)
		_num_lbl.text = ("♛ 0%d" % order_num) if is_boss else ("0%d" % order_num)
		_num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_num_lbl.add_theme_font_size_override("font_size", 26)

		_title_lbl = Label.new()
		vb.add_child(_title_lbl)
		_title_lbl.text = short_title
		_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_title_lbl.clip_text = true
		_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_title_lbl.add_theme_font_size_override("font_size", 16)

		_opp_lbl = Label.new()
		vb.add_child(_opp_lbl)
		_opp_lbl.text = opponent_name
		_opp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_opp_lbl.clip_text = true
		_opp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_opp_lbl.add_theme_font_size_override("font_size", 14)

		_status_lbl = Label.new()
		vb.add_child(_status_lbl)
		_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_status_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_status_lbl.add_theme_font_size_override("font_size", 14)

		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		_sync_style()

	func _sync_style() -> void:
		if _num_lbl == null:
			return
		if cleared:
			_status_lbl.text = "CLEAR ✓"
			_status_lbl.add_theme_color_override("font_color", Color("#059669"))
		elif unlocked:
			_status_lbl.text = "READY"
			_status_lbl.add_theme_color_override("font_color", EditorialUi.PURPLE)
		else:
			_status_lbl.text = "잠금"
			_status_lbl.add_theme_color_override("font_color", EditorialUi.MUTED_INK)

		if is_selected or unlocked:
			_num_lbl.add_theme_color_override("font_color", EditorialUi.INK_DARK)
			_title_lbl.add_theme_color_override("font_color", EditorialUi.INK_DARK)
			_opp_lbl.add_theme_color_override("font_color", EditorialUi.MUTED_INK)
		else:
			_num_lbl.add_theme_color_override("font_color", Color(0.75, 0.78, 0.85))
			_title_lbl.add_theme_color_override("font_color", Color(0.75, 0.78, 0.85))
			_opp_lbl.add_theme_color_override("font_color", Color(0.55, 0.58, 0.66))

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 8.0 or h <= 8.0:
			return
		var cut := 10.0
		var poly := PackedVector2Array([
			Vector2(cut, 2), Vector2(w - 2, 2), Vector2(w - 2, h - cut),
			Vector2(w - cut, h - 2), Vector2(2, h - 2), Vector2(2, cut)
		])
		if is_selected:
			draw_colored_polygon(PackedVector2Array([
				Vector2(cut - 2, 0), Vector2(w, 0), Vector2(w, h - cut + 2),
				Vector2(w - cut + 2, h), Vector2(0, h), Vector2(0, cut - 2)
			]), Color(EditorialUi.GOLD_BRIGHT.r, EditorialUi.GOLD_BRIGHT.g, EditorialUi.GOLD_BRIGHT.b, 0.40))

		var bg := EditorialUi.CARD_WHITE if (unlocked or is_selected) else Color("#242938")
		if is_hovered() and unlocked:
			bg = Color.WHITE
		draw_colored_polygon(poly, bg)

		# 상단/하단 액센트 코너 팁
		draw_colored_polygon(PackedVector2Array([
			Vector2(2, cut), Vector2(cut, 2), Vector2(cut + 18, 2), Vector2(2, cut + 18)
		]), EditorialUi.GOLD_BRIGHT if is_selected else EditorialUi.PURPLE_BRIGHT)

		var outline := poly.duplicate()
		outline.append(poly[0])
		if is_selected:
			draw_polyline(outline, EditorialUi.GOLD_BRIGHT, 3.5, true)
		elif unlocked:
			draw_polyline(outline, EditorialUi.PURPLE_BRIGHT, 2.0, true)
		else:
			draw_polyline(outline, Color(1, 1, 1, 0.14), 1.5, true)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stages = GameState.get_stages()

	# 1) 풀블리드 배경
	_backdrop = TourBackdrop.new()
	add_child(_backdrop)
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_watermark = TextureRect.new()
	add_child(_watermark)
	_watermark.texture = EditorialUi.load_tex("res://images/ui/country_select/emblem_watermark.png")
	_watermark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_watermark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_watermark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_watermark.anchor_left = 0.25
	_watermark.anchor_top = 0.14
	_watermark.anchor_right = 0.75
	_watermark.anchor_bottom = 0.56
	_watermark.modulate = Color(1, 1, 1, 0.34)

	# 2) 가로 중앙 720px 메인 포스터 + 티켓 컨테이너 (넓은 화면 균형 유지)
	_poster_root = Control.new()
	add_child(_poster_root)
	_poster_root.anchor_left = 0.5
	_poster_root.anchor_right = 0.5
	_poster_root.anchor_top = 0.0
	_poster_root.anchor_bottom = 1.0
	_poster_root.offset_left = -360.0
	_poster_root.offset_right = 360.0
	_poster_root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_build_top_bar()
	_build_main_poster()
	_build_ticket_strip()
	_build_bottom_dock()
	_build_dialog()

	_base_opp_pos = _opp_holder.position

	# 기본 선택: 아직 클리어하지 않은 가장 앞선 해금 스테이지 (모두 클리어 시 마지막 스테이지)
	var default_id := ""
	for st in _stages:
		if GameState.is_stage_unlocked(st) and not GameState.is_cleared(st.id):
			default_id = String(st.id)
			break
	if default_id.is_empty() and not _stages.is_empty():
		default_id = String(_stages[_stages.size() - 1].id)
	if not default_id.is_empty():
		_select_stage_preview(default_id, false)

	_play_enter_animation()
	GameState.notify_scene("world_tour")


func _process(delta: float) -> void:
	_ambient_time += delta
	if _backdrop != null:
		_backdrop.drift = sin(_ambient_time * 1.3) * 8.0


func _build_top_bar() -> void:
	var acct := GameData.find("countries", GameState.selected_country_id)
	var ch := GameData.character(GameState.selected_character_id)

	var left_tag := EditorialUi.SlantedPlate.new()
	_poster_root.add_child(left_tag)
	left_tag.fill_color = EditorialUi.CHARCOAL
	left_tag.accent_color = EditorialUi.PURPLE_BRIGHT
	left_tag.skew_x = 10.0
	left_tag.accent_width = 8.0
	left_tag.position = Vector2(18, 16)
	left_tag.size = Vector2(360, 44)

	var l_lbl := Label.new()
	left_tag.add_child(l_lbl)
	l_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l_lbl.offset_left = 20.0
	l_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l_lbl.text = "WORLD TOUR · 프롤로그 예선"
	l_lbl.add_theme_font_size_override("font_size", 18)
	l_lbl.add_theme_color_override("font_color", Color.WHITE)

	var right_tag := EditorialUi.SlantedPlate.new()
	_poster_root.add_child(right_tag)
	right_tag.fill_color = EditorialUi.CHARCOAL
	right_tag.accent_color = EditorialUi.GOLD_BRIGHT
	right_tag.skew_x = 10.0
	right_tag.accent_width = 8.0
	right_tag.position = Vector2(436, 16)
	right_tag.size = Vector2(266, 44)

	var r_lbl := Label.new()
	right_tag.add_child(r_lbl)
	r_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r_lbl.offset_left = 18.0
	r_lbl.offset_right = -12.0
	r_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	r_lbl.clip_text = true
	r_lbl.text = "%s · %s" % [acct.get("flag_text", "KR"), ch.get("name", "선수")]
	r_lbl.add_theme_font_size_override("font_size", 18)
	r_lbl.add_theme_color_override("font_color", EditorialUi.GOLD_BRIGHT)


func _build_main_poster() -> void:
	# 1) 좌측 플레이어 캐릭터 + 우측 상대 캐릭터
	var ch := GameData.character(GameState.selected_character_id)
	var player_id := String(ch.get("id", "cheolsu"))
	var player_country := String(ch.get("country_id", GameState.selected_country_id))
	if player_country.is_empty():
		player_country = "kr"

	_player_portrait = TextureRect.new()
	_poster_root.add_child(_player_portrait)
	_player_portrait.position = Vector2(-28, 162)
	_player_portrait.size = Vector2(380, 546)
	_player_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_player_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_player_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player_portrait.texture = EditorialUi.load_tex("res://images/ui/fighters/%s.png" % player_id)

	_opp_holder = Control.new()
	_poster_root.add_child(_opp_holder)
	_opp_holder.position = Vector2(368, 162)
	_opp_holder.size = Vector2(380, 546)
	_opp_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_opp_portrait = TextureRect.new()
	_opp_holder.add_child(_opp_portrait)
	_opp_portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_opp_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_opp_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_opp_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# 2) 중앙 상단 매치 타이틀 블록
	var match_plate := EditorialUi.SlantedPlate.new()
	_poster_root.add_child(match_plate)
	match_plate.fill_color = EditorialUi.CHARCOAL
	match_plate.accent_color = EditorialUi.PURPLE_BRIGHT
	match_plate.skew_x = 10.0
	match_plate.accent_width = 8.0
	match_plate.position = Vector2(248, 78)
	match_plate.size = Vector2(224, 38)

	_match_num_label = Label.new()
	match_plate.add_child(_match_num_label)
	_match_num_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_match_num_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_match_num_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_match_num_label.add_theme_font_size_override("font_size", 21)
	_match_num_label.add_theme_color_override("font_color", Color.WHITE)

	_stage_title_label = Label.new()
	_poster_root.add_child(_stage_title_label)
	_stage_title_label.position = Vector2(150, 120)
	_stage_title_label.size = Vector2(420, 54)
	_stage_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stage_title_label.add_theme_font_size_override("font_size", 38)
	_stage_title_label.add_theme_color_override("font_color", EditorialUi.INK_DARK)

	var diff_plate := EditorialUi.SlantedPlate.new()
	_poster_root.add_child(diff_plate)
	diff_plate.fill_color = EditorialUi.GOLD_BRIGHT
	diff_plate.accent_width = 0.0
	diff_plate.skew_x = 10.0
	diff_plate.position = Vector2(246, 178)
	diff_plate.size = Vector2(228, 32)

	_diff_label = Label.new()
	diff_plate.add_child(_diff_label)
	_diff_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_diff_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_diff_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_diff_label.add_theme_font_size_override("font_size", 16)
	_diff_label.add_theme_color_override("font_color", EditorialUi.INK_DARK)

	var bc := MiniBarcode.new()
	_poster_root.add_child(bc)
	bc.position = Vector2(304, 218)
	bc.size = Vector2(112, 18)

	# 3) 중앙 VS 엠블럼
	var vs_badge := VsBadge.new()
	_poster_root.add_child(vs_badge)
	vs_badge.position = Vector2(304, 492)
	vs_badge.size = Vector2(112, 112)

	var vs_lbl := Label.new()
	vs_badge.add_child(vs_lbl)
	vs_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vs_lbl.text = "VS"
	vs_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vs_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vs_lbl.add_theme_font_size_override("font_size", 44)
	vs_lbl.add_theme_color_override("font_color", EditorialUi.GOLD_BRIGHT)

	# 4) 좌/우 선수 이름표 배너 (국기 포함)
	var p_plate := EditorialUi.SlantedPlate.new()
	_poster_root.add_child(p_plate)
	p_plate.fill_color = EditorialUi.CARD_WHITE
	p_plate.accent_color = EditorialUi.PURPLE_BRIGHT
	p_plate.skew_x = 12.0
	p_plate.accent_width = 10.0
	p_plate.position = Vector2(22, 650)
	p_plate.size = Vector2(286, 54)

	_player_flag = TextureRect.new()
	p_plate.add_child(_player_flag)
	_player_flag.position = Vector2(26, 9)
	_player_flag.size = Vector2(54, 36)
	_player_flag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_player_flag.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_player_flag.texture = EditorialUi.load_tex("res://images/flags/%s.png" % player_country)

	_player_name_label = Label.new()
	p_plate.add_child(_player_name_label)
	_player_name_label.position = Vector2(90, 0)
	_player_name_label.size = Vector2(180, 54)
	_player_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_player_name_label.clip_text = true
	_player_name_label.text = String(ch.get("name", "선수"))
	_player_name_label.add_theme_font_size_override("font_size", 24)
	_player_name_label.add_theme_color_override("font_color", EditorialUi.INK_DARK)

	var o_plate := EditorialUi.SlantedPlate.new()
	_poster_root.add_child(o_plate)
	o_plate.fill_color = EditorialUi.CARD_WHITE
	o_plate.accent_color = EditorialUi.GOLD_BRIGHT
	o_plate.skew_x = 12.0
	o_plate.accent_width = 10.0
	o_plate.position = Vector2(412, 650)
	o_plate.size = Vector2(286, 54)

	_opp_flag = TextureRect.new()
	o_plate.add_child(_opp_flag)
	_opp_flag.position = Vector2(26, 9)
	_opp_flag.size = Vector2(54, 36)
	_opp_flag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_opp_flag.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

	_opp_name_label = Label.new()
	o_plate.add_child(_opp_name_label)
	_opp_name_label.position = Vector2(90, 0)
	_opp_name_label.size = Vector2(180, 54)
	_opp_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_opp_name_label.clip_text = true
	_opp_name_label.add_theme_font_size_override("font_size", 24)
	_opp_name_label.add_theme_color_override("font_color", EditorialUi.INK_DARK)

	# 5) 아나운서 인트로 코멘트 배너
	var quote_plate := EditorialUi.SlantedPlate.new()
	_poster_root.add_child(quote_plate)
	quote_plate.fill_color = EditorialUi.CHARCOAL
	quote_plate.accent_color = EditorialUi.GOLD_BRIGHT
	quote_plate.skew_x = 12.0
	quote_plate.accent_width = 8.0
	quote_plate.position = Vector2(22, 720)
	quote_plate.size = Vector2(676, 56)

	_announcer_label = Label.new()
	quote_plate.add_child(_announcer_label)
	_announcer_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_announcer_label.offset_left = 22.0
	_announcer_label.offset_right = -22.0
	_announcer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_announcer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_announcer_label.clip_text = true
	_announcer_label.add_theme_font_size_override("font_size", 19)
	_announcer_label.add_theme_color_override("font_color", EditorialUi.GOLD_BRIGHT)


func _build_ticket_strip() -> void:
	var frame := EditorialUi.StageFrame.new()
	_poster_root.add_child(frame)
	frame.position = Vector2(16, 796)
	frame.size = Vector2(688, 304)

	var hdr := Label.new()
	frame.add_child(hdr)
	hdr.text = "STAGES  ·  국내 예선 5라운드"
	hdr.position = Vector2(26, 16)
	hdr.size = Vector2(400, 28)
	hdr.add_theme_font_size_override("font_size", 16)
	hdr.add_theme_color_override("font_color", Color(0.75, 0.78, 0.85))

	var row := HBoxContainer.new()
	frame.add_child(row)
	row.name = "StageTicketRow"
	row.position = Vector2(20, 52)
	row.size = Vector2(648, 230)
	row.add_theme_constant_override("separation", 8)

	var all_clear := true
	for st in _stages:
		var sid := String(st.id)
		var unlocked := GameState.is_stage_unlocked(st)
		var cleared := GameState.is_cleared(sid)
		all_clear = all_clear and cleared
		var opp := GameData.character(st.opponent_character_id)

		var tk := StageTicketButton.new()
		tk.stage_id = sid
		tk.order_num = int(st.order)
		tk.short_title = SHORT_STAGE_NAMES.get(sid, String(st.name))
		tk.opponent_name = String(opp.get("name", "?"))
		tk.unlocked = unlocked
		tk.cleared = cleared
		tk.is_boss = (int(st.order) == 5)
		tk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tk.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row.add_child(tk)
		tk.pressed.connect(_on_ticket_pressed.bind(sid))
		_tickets[sid] = tk

	var acct := GameData.find("countries", GameState.selected_country_id)
	var intro: Array = acct.get("intro_dialogue", [])
	if all_clear:
		_announcer_label.text = "★ 프롤로그 완료! 월드투어 본선 진출을 축하합니다! ★"
	elif not intro.is_empty():
		_announcer_label.text = "\"%s\"" % String(intro[0])


func _build_bottom_dock() -> void:
	var dock := Control.new()
	add_child(dock)
	dock.anchor_left = 0.0
	dock.anchor_top = 1.0
	dock.anchor_right = 1.0
	dock.anchor_bottom = 1.0
	dock.offset_top = -148.0
	dock.offset_bottom = 0.0

	var dock_bg := ColorRect.new()
	dock.add_child(dock_bg)
	dock_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dock_bg.color = EditorialUi.CHARCOAL_DEEP
	dock_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var inner := Control.new()
	dock.add_child(inner)
	inner.anchor_left = 0.5
	inner.anchor_right = 0.5
	inner.anchor_top = 0.0
	inner.anchor_bottom = 1.0
	inner.offset_left = -360.0
	inner.offset_right = 360.0

	var back := EditorialUi.SecondaryActionButton.new()
	back.text = "← 선수"
	inner.add_child(back)
	back.anchor_top = 0.5
	back.anchor_bottom = 0.5
	back.offset_left = 22.0
	back.offset_top = -38.0
	back.offset_right = 178.0
	back.offset_bottom = 38.0
	back.pressed.connect(GameState.go.bind("player_select"))

	_start_btn = EditorialUi.PrimaryCtaButton.new()
	inner.add_child(_start_btn)
	_start_btn.name = "StartMatchButton"
	_start_btn.anchor_left = 0.0
	_start_btn.anchor_top = 0.5
	_start_btn.anchor_right = 1.0
	_start_btn.anchor_bottom = 0.5
	_start_btn.offset_left = 192.0
	_start_btn.offset_top = -38.0
	_start_btn.offset_right = -22.0
	_start_btn.offset_bottom = 38.0
	_start_btn.pressed.connect(_on_start_pressed)


func _build_dialog() -> void:
	_dialog_layer = Control.new()
	add_child(_dialog_layer)
	_dialog_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dialog_layer.visible = false

	var dim := ColorRect.new()
	_dialog_layer.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.05, 0.08, 0.80)

	var box := EditorialUi.StageFrame.new()
	_dialog_layer.add_child(box)
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 0.5
	box.anchor_bottom = 0.5
	box.offset_left = -320.0
	box.offset_right = 320.0
	box.offset_top = -200.0
	box.offset_bottom = 200.0

	_dialog_title = Label.new()
	box.add_child(_dialog_title)
	_dialog_title.position = Vector2(30, 28)
	_dialog_title.size = Vector2(580, 48)
	_dialog_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dialog_title.add_theme_font_size_override("font_size", 30)
	_dialog_title.add_theme_color_override("font_color", EditorialUi.GOLD_BRIGHT)

	_dialog_label = Label.new()
	box.add_child(_dialog_label)
	_dialog_label.position = Vector2(36, 98)
	_dialog_label.size = Vector2(568, 178)
	_dialog_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dialog_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dialog_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialog_label.add_theme_font_size_override("font_size", 26)
	_dialog_label.add_theme_color_override("font_color", Color.WHITE)

	_dialog_next = EditorialUi.PrimaryCtaButton.new()
	_dialog_next.text = "다음"
	box.add_child(_dialog_next)
	_dialog_next.position = Vector2(180, 296)
	_dialog_next.size = Vector2(280, 68)
	_dialog_next.pressed.connect(advance_dialogue)


func _on_ticket_pressed(stage_id: String) -> void:
	if _selected_stage_id == stage_id:
		var st := GameState.get_stage(stage_id)
		if GameState.is_stage_unlocked(st):
			show_stage_dialogue(stage_id)
		return
	_select_stage_preview(stage_id, true)


func _on_start_pressed() -> void:
	if _selected_stage_id.is_empty():
		return
	show_stage_dialogue(_selected_stage_id)


func _select_stage_preview(stage_id: String, animate: bool) -> void:
	var st := GameState.get_stage(stage_id)
	if st.is_empty():
		return
	_selected_stage_id = stage_id
	for sid in _tickets:
		var tk: StageTicketButton = _tickets[sid]
		tk.is_selected = (sid == stage_id)

	var apply_fn := func():
		var opp := GameData.character(st.opponent_character_id)
		var opp_id := String(opp.get("id", "bigmike"))
		var opp_country := String(opp.get("country_id", "us"))
		var unlocked := GameState.is_stage_unlocked(st)
		var cleared := GameState.is_cleared(stage_id)

		_match_num_label.text = "MATCH 0%d" % int(st.order)
		_stage_title_label.text = String(st.name)
		_diff_label.text = "DIFFICULTY: %s" % DIFF_LABELS.get(String(st.ai_difficulty), String(st.ai_difficulty).to_upper())

		_opp_portrait.texture = EditorialUi.load_tex("res://images/ui/fighters/%s.png" % opp_id)
		_opp_flag.texture = EditorialUi.load_tex("res://images/flags/%s.png" % opp_country)
		_opp_name_label.text = String(opp.get("name", "?"))

		if not unlocked:
			_start_btn.disabled = true
			_start_btn.fill_color = Color("#4B5563")
			_start_btn.set_cta_text("이전 스테이지 클리어 필요")
			_start_btn.queue_redraw()
		elif cleared:
			_start_btn.disabled = false
			_start_btn.fill_color = EditorialUi.GOLD_BRIGHT
			_start_btn.set_cta_text("STAGE 0%d · 재도전  →" % int(st.order))
			_start_btn.queue_redraw()
		else:
			_start_btn.disabled = false
			_start_btn.fill_color = EditorialUi.GOLD_BRIGHT
			_start_btn.set_cta_text("STAGE 0%d · 대결 시작  →" % int(st.order))
			_start_btn.queue_redraw()

	if not animate:
		apply_fn.call()
		return

	if _swap_tween != null and _swap_tween.is_valid():
		_swap_tween.kill()
	var out_t := create_tween().set_parallel(true)
	_swap_tween = out_t
	out_t.tween_property(_opp_holder, "position:x", _base_opp_pos.x + 110.0, 0.11).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	out_t.tween_property(_opp_holder, "modulate:a", 0.0, 0.10)
	out_t.finished.connect(func():
		apply_fn.call()
		_opp_holder.position = _base_opp_pos + Vector2(130.0, -10.0)
		var in_t := create_tween().set_parallel(true)
		_swap_tween = in_t
		in_t.tween_property(_opp_holder, "position", _base_opp_pos, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		in_t.tween_property(_opp_holder, "modulate:a", 1.0, 0.15)
	)


func _play_enter_animation() -> void:
	_backdrop.slash_progress = 0.0
	var p_base := _player_portrait.position
	_player_portrait.position = p_base + Vector2(-90, 0)
	_player_portrait.modulate.a = 0.0
	_opp_holder.position = _base_opp_pos + Vector2(90, 0)
	_opp_holder.modulate.a = 0.0

	var t := create_tween().set_parallel(true)
	t.tween_property(_backdrop, "slash_progress", 1.0, 0.34).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(_player_portrait, "position", p_base, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_player_portrait, "modulate:a", 1.0, 0.20)
	t.tween_property(_opp_holder, "position", _base_opp_pos, 0.30).set_delay(0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_opp_holder, "modulate:a", 1.0, 0.20).set_delay(0.05)


## 스테이지 전 대사(2~4줄)를 보여준다. 마지막 줄 다음에 start_stage가 호출된다.
func show_stage_dialogue(stage_id: String) -> bool:
	var st := GameState.get_stage(stage_id)
	if st.is_empty() or not GameState.is_stage_unlocked(st):
		return false
	_dialog_stage = stage_id
	_dialog_lines = st.dialogue_before
	_dialog_index = 0
	_dialog_title.text = "MATCH 0%d · %s" % [int(st.order), String(st.name)]
	_dialog_layer.visible = true
	_show_line()
	return true


func advance_dialogue() -> void:
	_dialog_index += 1
	if _dialog_index >= _dialog_lines.size():
		_dialog_layer.visible = false
		start_stage(_dialog_stage)
	else:
		_show_line()


func _show_line() -> void:
	_dialog_label.text = _dialog_lines[_dialog_index]
	_dialog_next.set_cta_text("전투 시작  →" if _dialog_index == _dialog_lines.size() - 1 else "다음  →")


## 대사 없이 곧바로 전투 진입. 잠긴 스테이지/없는 id는 false.
func start_stage(stage_id: String) -> bool:
	var st := GameState.get_stage(stage_id)
	if st.is_empty() or not GameState.is_stage_unlocked(st):
		return false
	GameState.current_stage_id = stage_id
	GameState.go("battle")
	return true
