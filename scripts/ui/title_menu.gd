extends Control
## 첫 메뉴 (타이틀 화면, MATCH CLASH) — 공식 참고 이미지: images/references/style-ref-title.jpg
## 저장된 캐릭터가 없으면 [START GAME] / [OPTIONS],
## 저장된 진행 기록이 있으면 [CONTINUE · 이어 하기] / [NEW GAME] / [OPTIONS]를 표시한다.

const COL_MAGENTA := Color("#E11D74")
const COL_CYAN := Color("#06B6D4")
const COL_GOLD := Color("#FACC15")
const COL_GOLD_DEEP := Color("#EAB308")
const COL_INK := Color("#23112B")
const COL_INDIGO := Color("#1E1B4B")

const BG_PATH := "res://assets/art/title/title_keyart_bg.png"
const BG_FALLBACK_PATH := "res://images/ui/arena/title_keyart_bg.png"
const LOGO_PATH := "res://assets/art/title/match_clash_logo.png"

var _stage_root: Control
var _bg_front: TextureRect
var _options_overlay: Control
var _bgm_btn: Button
var _sfx_btn: Button
var _fast_btn: Button
var _btn_box: VBoxContainer


## 기본 폰트에 굵게 + 기울임(skew)을 입힌 FontVariation (폰트 파일 없이 레퍼런스의 볼드 이탤릭 느낌).
class SkewFont:
	static func make(embolden: float = 0.9, skew: float = 0.32) -> FontVariation:
		var f := FontVariation.new()
		f.base_font = ThemeDB.fallback_font
		f.variation_embolden = embolden
		f.variation_transform = Transform2D(Vector2(1, 0), Vector2(skew, 1), Vector2.ZERO)
		return f


## 글로시 라운드 필 메뉴 버튼 (골드 / 마젠타 / 시안).
class GlossyPillButton extends Button:
	var fill_color: Color = COL_GOLD
	var hover_color: Color = Color("#FDE047")
	var press_color: Color = COL_GOLD_DEEP
	var text_color: Color = COL_INK
	var font_sz: int = 34
	var sparks: bool = false  # 양옆 노란 스파크 라인 (START GAME)
	var gear: bool = false  # 왼쪽 톱니 아이콘 (OPTIONS)
	var fill_ratio: float = 0.0  # >0: 라벨 폭이 버튼 폭의 이 비율이 되도록 글자 크기를 맞춤 (font_sz가 상한)
	var _lbl: Label
	var _cur_sz: int = 0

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
		_lbl.offset_left = 18.0 + (44.0 if gear else 0.0)
		_lbl.offset_right = -18.0
		_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lbl.add_theme_font_override("font", SkewFont.make(1.5, 0.34))
		_lbl.add_theme_color_override("font_color", text_color)
		# 어두운 글자: 같은 색 외곽선으로 한 번 더 굵게 + 살짝 드롭섀도. 흰 글자: 두꺼운 잉크 외곽선.
		_lbl.add_theme_color_override("font_outline_color", COL_INK)
		_lbl.add_theme_color_override("font_shadow_color", Color(COL_INK, 0.4))
		_lbl.add_theme_constant_override("shadow_offset_x", 2)
		_lbl.add_theme_constant_override("shadow_offset_y", 4)
		_lbl.text = init
		_apply_font_size(font_sz)
		resized.connect(_fit_label)

		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)

	func _apply_font_size(sz: int) -> void:
		_cur_sz = sz
		_lbl.add_theme_font_size_override("font_size", sz)
		var ol := int(round(sz * (0.16 if text_color == Color.WHITE else 0.09)))
		_lbl.add_theme_constant_override("outline_size", ol)

	func _fit_label() -> void:
		if fill_ratio <= 0.0 or _lbl == null or _lbl.text.is_empty():
			return
		var font := _lbl.get_theme_font("font")
		var tw := font.get_string_size(_lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz).x
		if tw <= 0.0:
			return
		var sz := int(float(font_sz) * (size.x * fill_ratio) / tw)
		_apply_font_size(clampi(sz, 12, font_sz))
		queue_redraw()

	func set_pill_text(v: String) -> void:
		if _lbl:
			_lbl.text = v
			_fit_label()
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
		if sparks:
			_draw_sparks(w, h)
		if gear:
			_draw_gear(w, h)

	## 버튼 좌/우 바깥에 방사형 스파크 3줄씩 (끝이 뾰족한 굵은 노란 쐐기 + 잉크 외곽선).
	func _draw_sparks(w: float, h: float) -> void:
		var cy := h * 0.5
		for side in [-1, 1]:
			var x0 := -10.0 if side < 0 else w + 10.0
			for a in [-0.62, 0.0, 0.62]:
				var dir := Vector2(float(side) * cos(a), sin(a))
				var perp := Vector2(-dir.y, dir.x)
				var len := 50.0 if a == 0.0 else 42.0
				var base := Vector2(x0, cy) + dir * 6.0
				var tip := base + dir * len
				for pass_i in 2:
					var grow := 3.5 if pass_i == 0 else 0.0
					var pts := PackedVector2Array([
						base + perp * (7.5 + grow) - dir * grow,
						tip + dir * grow,
						base - perp * (7.5 + grow) - dir * grow,
					])
					draw_colored_polygon(pts, COL_INK if pass_i == 0 else COL_GOLD)

	## 흰색 톱니 + 잉크 외곽선, 텍스트 왼쪽에 배치.
	func _draw_gear(w: float, h: float) -> void:
		var font := _lbl.get_theme_font("font")
		var tw := font.get_string_size(_lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _cur_sz).x
		var r := h * 0.27
		var c := Vector2(w * 0.5 + 22.0 - tw * 0.5 - r - 12.0, h * 0.5)
		var pts := PackedVector2Array()
		for i in 8:
			var a0 := TAU * float(i) / 8.0
			var step := TAU / 8.0
			for k in [[-0.22, 0.78], [-0.14, 1.0], [0.14, 1.0], [0.22, 0.78]]:
				pts.append(c + Vector2.from_angle(a0 + step * k[0]) * r * k[1])
		draw_colored_polygon(pts, COL_INK)
		var inner := PackedVector2Array()
		for p in pts:
			inner.append(c + (p - c) * 0.84)
		draw_colored_polygon(inner, Color.WHITE)
		draw_circle(c, r * 0.36, COL_CYAN)
		draw_arc(c, r * 0.36, 0, TAU, 20, COL_INK, 2.5, true)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 1) 풀블리드 타이틀 키아트 배경
	var bg_col := ColorRect.new()
	add_child(bg_col)
	bg_col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_col.color = COL_INDIGO
	bg_col.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg_tex := EditorialUi.load_tex(BG_PATH)
	if bg_tex == null:
		bg_tex = EditorialUi.load_tex(BG_FALLBACK_PATH)

	# 뒷판: 키아트 좌/우 가장자리 평균색으로 만든 세로 그라데이션 (가로로 넓은 화면의 좌우 여백용.
	# 같은 그림을 cover로 깔면 얼굴이 이중으로 겹쳐 보이므로 쓰지 않는다)
	var bg := TextureRect.new()
	add_child(bg)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.texture = _edge_gradient_tex(bg_tex)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# 앞판: 세로 전체가 보이도록 높이에 맞춘 키아트 (상단/하단 밴드가 UI와 항상 정렬됨).
	# 화면이 키아트보다 넓을 때만 contain, 같거나 더 좁으면 cover. 좌우 가장자리는 뒷판으로 페더링.
	_bg_front = TextureRect.new()
	add_child(_bg_front)
	_bg_front.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_front.texture = bg_tex
	_bg_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float feather = 0.05;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	c.a *= smoothstep(0.0, feather, UV.x) * smoothstep(0.0, feather, 1.0 - UV.x);
	COLOR = c;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_bg_front.material = mat
	resized.connect(_update_bg_fit)
	_update_bg_fit()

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


## 2x64 텍스처: 왼쪽 열 = 키아트 왼쪽 가장자리 띠의 세로 평균색, 오른쪽 열 = 오른쪽 가장자리.
func _edge_gradient_tex(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	var img := tex.get_image()
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		img.decompress()
	var iw := img.get_width()
	var ih := img.get_height()
	var strip := maxi(8, iw / 25)
	var out := Image.create(2, 8, false, Image.FORMAT_RGBA8)
	for side in 2:
		var x0 := 0 if side == 0 else iw - strip
		var col_img := img.get_region(Rect2i(x0, 0, strip, ih))
		var mean := col_img.duplicate() as Image
		mean.resize(1, 1, Image.INTERPOLATE_LANCZOS)
		col_img.resize(1, 8, Image.INTERPOLATE_LANCZOS)
		for y in 8:
			# 세로 8단계로 뭉갠 뒤 평균색과 섞어 채도 튐을 줄인다
			out.set_pixel(side, y, Color(col_img.get_pixel(0, y).lerp(mean.get_pixel(0, 0), 0.5), 1.0))
	return ImageTexture.create_from_image(out)


## 키아트 비율보다 가로로 넓은 화면이면 높이에 맞춰(contain) 상/하단 밴드를 보존, 아니면 cover.
func _update_bg_fit() -> void:
	if _bg_front == null or _bg_front.texture == null:
		return
	var tex_size := _bg_front.texture.get_size()
	var wide := size.y > 0.0 and (size.x / size.y) > (tex_size.x / tex_size.y) + 0.001
	_bg_front.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if wide \
			else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	(_bg_front.material as ShaderMaterial).set_shader_parameter("feather", 0.05 if wide else 0.0)


func _build_logo() -> void:
	var logo_tex := EditorialUi.load_tex(LOGO_PATH)
	if logo_tex != null:
		var logo := TextureRect.new()
		_stage_root.add_child(logo)
		logo.texture = logo_tex
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		# 세로 비율 앵커: 키아트 상단 고요 밴드(~18%) 안에 로고가 머물도록 화면 높이 기준으로 배치
		logo.anchor_top = 0.012
		logo.anchor_bottom = 0.185
		logo.anchor_left = 0.0
		logo.anchor_right = 1.0
		logo.offset_left = 10.0
		logo.offset_right = -10.0
		logo.offset_top = 0.0
		logo.offset_bottom = 0.0
		logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return

	# 폴백: 텍스트로 그린 MATCH / CLASH (흰색 + 핑크, 굵은 기울임, 두꺼운 #23112B 외곽선)
	var box := Control.new()
	_stage_root.add_child(box)
	box.position = Vector2(20, 22)
	box.size = Vector2(680, 210)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_logo_word(box, "MATCH", Color.WHITE, 0.0, 96)
	_add_logo_word(box, "CLASH", Color("#FF3B8D"), 88.0, 104)


func _add_logo_word(parent: Control, word: String, col: Color, y: float, sz: int) -> void:
	var l := Label.new()
	parent.add_child(l)
	l.text = word
	l.position = Vector2(0, y)
	l.size = Vector2(680, 110)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", SkewFont.make(1.0, 0.34))
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", COL_INK)
	l.add_theme_constant_override("outline_size", 22)


func _build_menu_buttons() -> void:
	if _btn_box != null:
		_btn_box.queue_free()

	_btn_box = VBoxContainer.new()
	_stage_root.add_child(_btn_box)
	# 키아트 하단 무(無)얼굴 밴드(~20%) 안에 머물도록 화면 높이 기준으로 배치
	_btn_box.anchor_top = 0.805
	_btn_box.anchor_bottom = 0.985
	_btn_box.offset_left = 74.0
	_btn_box.offset_top = 0.0
	_btn_box.offset_right = 646.0
	_btn_box.offset_bottom = 0.0
	_btn_box.alignment = BoxContainer.ALIGNMENT_END
	_btn_box.add_theme_constant_override("separation", 14)

	if GameState.has_saved_run():
		var ch := GameData.character(GameState.selected_character_id)
		var cleared_cnt := GameState.cleared_stages.size()
		var total_cnt := GameState.get_stages().size()
		var cont := GlossyPillButton.new()
		cont.name = "ContinueButton"
		cont.text = "이어 하기  ·  %s (%d/%d)" % [String(ch.get("name", "")), cleared_cnt, total_cnt]
		cont.font_sz = 36
		cont.fill_ratio = 0.8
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
		new_btn.font_sz = 34
		new_btn.fill_ratio = 0.7
		new_btn.custom_minimum_size = Vector2(0, 72)
		new_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(new_btn)
		new_btn.pressed.connect(start_new_game)

		var opt_btn := GlossyPillButton.new()
		opt_btn.name = "OptionsButton"
		opt_btn.text = "OPTIONS"
		opt_btn.gear = true
		opt_btn.fill_color = COL_CYAN
		opt_btn.hover_color = Color("#22D3EE")
		opt_btn.press_color = Color("#0891B2")
		opt_btn.text_color = Color.WHITE
		opt_btn.font_sz = 34
		opt_btn.fill_ratio = 0.5
		opt_btn.custom_minimum_size = Vector2(0, 72)
		opt_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(opt_btn)
		opt_btn.pressed.connect(_open_options)
	else:
		var start_btn := GlossyPillButton.new()
		start_btn.name = "StartGameButton"
		start_btn.text = "START GAME"
		start_btn.font_sz = 96
		start_btn.fill_ratio = 0.70
		start_btn.sparks = true
		start_btn.custom_minimum_size = Vector2(0, 108)
		start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_btn_box.add_child(start_btn)
		start_btn.pressed.connect(start_new_game)

		var opt_wrap := CenterContainer.new()
		_btn_box.add_child(opt_wrap)
		var opt_btn := GlossyPillButton.new()
		opt_btn.name = "OptionsButton"
		opt_btn.text = "OPTIONS"
		opt_btn.gear = true
		opt_btn.fill_color = COL_CYAN
		opt_btn.hover_color = Color("#22D3EE")
		opt_btn.press_color = Color("#0891B2")
		opt_btn.text_color = Color.WHITE
		opt_btn.font_sz = 44
		opt_btn.fill_ratio = 0.46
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
