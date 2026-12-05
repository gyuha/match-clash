extends Control
## 첫 메뉴 (타이틀 화면) — 공식 참고 이미지: images/references/style-ref-title.jpg
## 저장된 캐릭터가 없으면 [START GAME] / [OPTIONS],
## 저장된 진행 기록이 있으면 [CONTINUE · 이어 하기] / [NEW GAME] / [OPTIONS]를 표시한다.

const COL_MAGENTA := Color("#E11D74")
const COL_CYAN := Color("#06B6D4")
const COL_GOLD := Color("#FACC15")
const COL_GOLD_DEEP := Color("#EAB308")
const COL_INK := Color("#23112B")
const COL_INDIGO := Color("#1E1B4B")

var _stage_root: Control
var _options_overlay: Control
var _bgm_btn: Button
var _sfx_btn: Button
var _fast_btn: Button
var _btn_box: VBoxContainer


## 상단 PUZZLE SHOWDOWN 로고 + 양옆 황금 월계관.
class TitleLogoHeader extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		# 노란 버스트 뒤판
		draw_colored_polygon(PackedVector2Array([
			Vector2(w * 0.14, 18), Vector2(w * 0.86, 12),
			Vector2(w * 0.90, h - 18), Vector2(w * 0.10, h - 12),
		]), COL_GOLD)
		draw_colored_polygon(PackedVector2Array([
			Vector2(w * 0.16, 26), Vector2(w * 0.84, 20),
			Vector2(w * 0.87, h - 26), Vector2(w * 0.13, h - 20),
		]), COL_INK)
		# 좌/우 황금 월계관
		for side in [-1, 1]:
			var bx := (w * 0.11) if side < 0 else (w * 0.89)
			for i in 6:
				var t := float(i) / 5.0
				var ly := h * 0.82 - t * (h * 0.66)
				var lx := bx + float(side) * (sin(t * PI) * 20.0)
				draw_circle(Vector2(lx, ly), 11.0, COL_GOLD)
				draw_arc(Vector2(lx, ly), 11.0, 0, TAU, 12, COL_INK, 2.5, true)


## 글로시 라운드 필 메뉴 버튼 (골드 / 마젠타 / 시안).
class GlossyPillButton extends Button:
	var fill_color: Color = COL_GOLD
	var hover_color: Color = Color("#FDE047")
	var press_color: Color = COL_GOLD_DEEP
	var text_color: Color = COL_INK
	var font_sz: int = 34
	var _lbl: Label

	func _ready() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		var init := text
		text = ""
		var empty := StyleBoxEmpty.new()
		add_theme_stylebox_override("normal", empty)
		add_theme_stylebox_override("hover", empty)
		add_theme_stylebox_override("pressed", empty)
		add_theme_stylebox_override("focus", empty)

		_lbl = Label.new()
		add_child(_lbl)
		_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_lbl.offset_left = 18.0
		_lbl.offset_right = -18.0
		_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lbl.add_theme_font_size_override("font_size", font_sz)
		_lbl.add_theme_color_override("font_color", text_color)
		if text_color == Color.WHITE:
			_lbl.add_theme_color_override("font_outline_color", COL_INK)
			_lbl.add_theme_constant_override("outline_size", 5)
		_lbl.text = init

		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)

	func set_pill_text(v: String) -> void:
		if _lbl:
			_lbl.text = v
		else:
			text = v

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var rad := int(h * 0.48)
		draw_style_box(EditorialUi.make_flat_style(Color.TRANSPARENT, Color(1, 1, 1, 0.90), 3, rad),
				Rect2(0, 0, w, h))
		var col := fill_color
		if is_pressed():
			col = press_color
		elif is_hovered():
			col = hover_color
		draw_style_box(EditorialUi.make_flat_style(col, COL_INK, 4, rad - 4),
				Rect2(5, 5, w - 10, h - 10))
		draw_style_box(EditorialUi.make_flat_style(Color(1, 1, 1, 0.36), Color.TRANSPARENT, 0, int(h * 0.25)),
				Rect2(24, 11, w - 48, (h - 22) * 0.34))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 1) 풀블리드 타이틀 키아트 배경
	var bg_col := ColorRect.new()
	add_child(bg_col)
	bg_col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_col.color = COL_INDIGO
	bg_col.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg := TextureRect.new()
	add_child(bg)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.texture = EditorialUi.load_tex("res://images/ui/arena/title_keyart_bg.png")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# 2) 가로 중앙 720px UI 스테이지
	_stage_root = Control.new()
	add_child(_stage_root)
	_stage_root.anchor_left = 0.5
	_stage_root.anchor_right = 0.5
	_stage_root.anchor_top = 0.0
	_stage_root.anchor_bottom = 1.0
	_stage_root.offset_left = -360.0
	_stage_root.offset_right = 360.0
	_stage_root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_build_logo()
	_build_menu_buttons()
	_build_options_modal()

	GameState.notify_scene("title_menu")


func _build_logo() -> void:
	var hdr := TitleLogoHeader.new()
	_stage_root.add_child(hdr)
	hdr.position = Vector2(20, 22)
	hdr.size = Vector2(680, 198)
	hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var l1 := Label.new()
	hdr.add_child(l1)
	l1.text = "PUZZLE"
	l1.position = Vector2(0, 22)
	l1.size = Vector2(680, 74)
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l1.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l1.add_theme_font_size_override("font_size", 66)
	l1.add_theme_color_override("font_color", Color.WHITE)
	l1.add_theme_color_override("font_outline_color", COL_INK)
	l1.add_theme_constant_override("outline_size", 12)

	var l2 := Label.new()
	hdr.add_child(l2)
	l2.text = "SHOWDOWN"
	l2.position = Vector2(0, 96)
	l2.size = Vector2(680, 82)
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l2.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l2.add_theme_font_size_override("font_size", 70)
	l2.add_theme_color_override("font_color", Color("#FF3B8D"))
	l2.add_theme_color_override("font_outline_color", COL_INK)
	l2.add_theme_constant_override("outline_size", 12)


func _build_menu_buttons() -> void:
	if _btn_box != null:
		_btn_box.queue_free()

	_btn_box = VBoxContainer.new()
	_stage_root.add_child(_btn_box)
	_btn_box.anchor_top = 1.0
	_btn_box.anchor_bottom = 1.0
	_btn_box.offset_left = 74.0
	_btn_box.offset_top = -278.0
	_btn_box.offset_right = 646.0
	_btn_box.offset_bottom = -28.0
	_btn_box.alignment = BoxContainer.ALIGNMENT_END
	_btn_box.add_theme_constant_override("separation", 14)

	if GameState.has_saved_run():
		var ch := GameData.character(GameState.selected_character_id)
		var cleared_cnt := GameState.cleared_stages.size()
		var total_cnt := GameState.get_stages().size()
		var cont := GlossyPillButton.new()
		cont.name = "ContinueButton"
		cont.text = "이어 하기  ·  %s (%d/%d)" % [String(ch.get("name", "")), cleared_cnt, total_cnt]
		cont.font_sz = 28
		cont.custom_minimum_size = Vector2(0, 92)
		cont.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_btn_box.add_child(cont)
		cont.pressed.connect(continue_game)

		var row := HBoxContainer.new()
		_btn_box.add_child(row)
		row.add_theme_constant_override("separation", 14)

		var new_btn := GlossyPillButton.new()
		new_btn.name = "StartGameButton"
		new_btn.text = "새로 시작"
		new_btn.fill_color = COL_MAGENTA
		new_btn.hover_color = Color("#F43F8E")
		new_btn.press_color = Color("#BE185D")
		new_btn.text_color = Color.WHITE
		new_btn.font_sz = 24
		new_btn.custom_minimum_size = Vector2(0, 72)
		new_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(new_btn)
		new_btn.pressed.connect(start_new_game)

		var opt_btn := GlossyPillButton.new()
		opt_btn.name = "OptionsButton"
		opt_btn.text = "⚙  OPTIONS"
		opt_btn.fill_color = COL_CYAN
		opt_btn.hover_color = Color("#22D3EE")
		opt_btn.press_color = Color("#0891B2")
		opt_btn.text_color = Color.WHITE
		opt_btn.font_sz = 24
		opt_btn.custom_minimum_size = Vector2(0, 72)
		opt_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(opt_btn)
		opt_btn.pressed.connect(_open_options)
	else:
		var start_btn := GlossyPillButton.new()
		start_btn.name = "StartGameButton"
		start_btn.text = "START GAME"
		start_btn.font_sz = 40
		start_btn.custom_minimum_size = Vector2(0, 108)
		start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_btn_box.add_child(start_btn)
		start_btn.pressed.connect(start_new_game)

		var opt_wrap := CenterContainer.new()
		_btn_box.add_child(opt_wrap)
		var opt_btn := GlossyPillButton.new()
		opt_btn.name = "OptionsButton"
		opt_btn.text = "⚙  OPTIONS"
		opt_btn.fill_color = COL_CYAN
		opt_btn.hover_color = Color("#22D3EE")
		opt_btn.press_color = Color("#0891B2")
		opt_btn.text_color = Color.WHITE
		opt_btn.font_sz = 26
		opt_btn.custom_minimum_size = Vector2(360, 74)
		opt_wrap.add_child(opt_btn)
		opt_btn.pressed.connect(_open_options)


func _build_options_modal() -> void:
	_options_overlay = Control.new()
	add_child(_options_overlay)
	_options_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_options_overlay.visible = false

	var dim := ColorRect.new()
	_options_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.03, 0.12, 0.82)

	var panel := PanelContainer.new()
	_options_overlay.add_child(panel)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -280.0
	panel.offset_right = 280.0
	panel.offset_top = -250.0
	panel.offset_bottom = 250.0
	var sb := EditorialUi.make_flat_style(COL_INDIGO, COL_GOLD, 4, 24)
	sb.content_margin_left = 28
	sb.content_margin_top = 24
	sb.content_margin_right = 28
	sb.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	panel.add_child(vb)
	vb.add_theme_constant_override("separation", 16)

	var title := Label.new()
	vb.add_child(title)
	title.text = "⚙  OPTIONS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", COL_GOLD)

	_bgm_btn = GlossyPillButton.new()
	_bgm_btn.fill_color = COL_CYAN
	_bgm_btn.text_color = Color.WHITE
	_bgm_btn.font_sz = 22
	_bgm_btn.custom_minimum_size = Vector2(0, 62)
	vb.add_child(_bgm_btn)
	_bgm_btn.pressed.connect(func():
		GameState.bgm_enabled = not GameState.bgm_enabled
		GameState.save_run()
		_sync_options()
	)

	_sfx_btn = GlossyPillButton.new()
	_sfx_btn.fill_color = COL_CYAN
	_sfx_btn.text_color = Color.WHITE
	_sfx_btn.font_sz = 22
	_sfx_btn.custom_minimum_size = Vector2(0, 62)
	vb.add_child(_sfx_btn)
	_sfx_btn.pressed.connect(func():
		GameState.sfx_enabled = not GameState.sfx_enabled
		GameState.save_run()
		_sync_options()
	)

	_fast_btn = GlossyPillButton.new()
	_fast_btn.fill_color = COL_CYAN
	_fast_btn.text_color = Color.WHITE
	_fast_btn.font_sz = 22
	_fast_btn.custom_minimum_size = Vector2(0, 62)
	vb.add_child(_fast_btn)
	_fast_btn.pressed.connect(func():
		GameState.fast_battle_anim = not GameState.fast_battle_anim
		GameState.save_run()
		_sync_options()
	)

	var reset_btn := GlossyPillButton.new()
	reset_btn.text = "저장 데이터 초기화"
	reset_btn.fill_color = COL_MAGENTA
	reset_btn.hover_color = Color("#F43F8E")
	reset_btn.press_color = Color("#BE185D")
	reset_btn.text_color = Color.WHITE
	reset_btn.font_sz = 20
	reset_btn.custom_minimum_size = Vector2(0, 56)
	vb.add_child(reset_btn)
	reset_btn.pressed.connect(func():
		GameState.clear_save()
		_options_overlay.visible = false
		_build_menu_buttons()
	)

	var close_btn := GlossyPillButton.new()
	close_btn.text = "닫기"
	close_btn.font_sz = 24
	close_btn.custom_minimum_size = Vector2(0, 62)
	vb.add_child(close_btn)
	close_btn.pressed.connect(func(): _options_overlay.visible = false)

	_sync_options()


func _open_options() -> void:
	_sync_options()
	_options_overlay.visible = true


func _sync_options() -> void:
	if _bgm_btn:
		_bgm_btn.set_pill_text("배경음악 (BGM):  %s" % ("ON" if GameState.bgm_enabled else "OFF"))
	if _sfx_btn:
		_sfx_btn.set_pill_text("효과음 (SFX):  %s" % ("ON" if GameState.sfx_enabled else "OFF"))
	if _fast_btn:
		_fast_btn.set_pill_text("빠른 전투 연출:  %s" % ("ON" if GameState.fast_battle_anim else "OFF"))


func start_new_game() -> void:
	GameState.go("player_select")


func continue_game() -> void:
	if GameState.has_saved_run():
		GameState.go("world_tour")
	else:
		GameState.go("player_select")
