extends Control
## 국가 선택 화면 (Concept 1 — 에디토리얼 2열 네이션 그리드 + 상단 스포트라이트).
## 국가는 국기·색·대사에만 쓰이고 능력치와 무관하다.

var _selected_id: String = ""
var _cards: Dictionary = {}
var _countries: Array = []

var _spotlight_bg: Control
var _seoul_bg_tex: TextureRect
var _kr_duo_tex: TextureRect
var _spotlight_flag: TextureRect
var _spotlight_plate: EditorialUi.SlantedPlate
var _spotlight_name_label: Label
var _spotlight_fighters_label: Label
var _spotlight_quote_label: Label
var _confirm_btn: EditorialUi.PrimaryCtaButton


## 스포트라이트 배경의 대각선 보라/골드 에디토리얼 스트로크 캔버스.
class SpotlightBackdrop extends Control:
	var primary_slash: Color = EditorialUi.PURPLE_BRIGHT
	var secondary_slash: Color = EditorialUi.GOLD_BRIGHT

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 4.0 or h <= 4.0:
			return
		draw_rect(Rect2(Vector2.ZERO, size), EditorialUi.GALLERY_WHITE, true)
		# 중앙 대각선 메인 브러시 슬래시
		draw_colored_polygon(PackedVector2Array([
			Vector2(w * 0.16, h),
			Vector2(w * 0.56, 0.0),
			Vector2(w * 0.72, 0.0),
			Vector2(w * 0.34, h),
		]), primary_slash)
		# 우측 대각선 골드 브러시 슬래시
		draw_colored_polygon(PackedVector2Array([
			Vector2(w * 0.68, h),
			Vector2(w * 0.96, 0.0),
			Vector2(w, 0.0),
			Vector2(w, h * 0.65),
			Vector2(w * 0.84, h),
		]), secondary_slash)
		# 상/하 얇은 구분 라인
		draw_line(Vector2(0, 0), Vector2(w, 0), Color(0.08, 0.09, 0.12, 0.12), 2.0)
		draw_line(Vector2(0, h - 2.0), Vector2(w, h - 2.0), EditorialUi.CHARCOAL, 4.0)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_countries = GameData.list("countries")

	# 전체 배경 (Gallery Off-White)
	var bg := ColorRect.new()
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = EditorialUi.GALLERY_WHITE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# 세로 4단 루트 레이아웃 (헤더 / 스포트라이트 / 2열 그리드 / 하단 CTA 독)
	var root := VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)

	_build_header(root)
	_build_spotlight(root)
	_build_grid_section(root)
	_build_bottom_dock(root)

	if not _countries.is_empty():
		_preview_country(String(_countries[0].id))

	GameState.notify_scene("country_select")


func _build_header(parent: VBoxContainer) -> void:
	var header := Control.new()
	parent.add_child(header)
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.custom_minimum_size = Vector2(0, 126)
	header.clip_contents = true

	# 좌/우 상단 브러시 스트로크 슬라이스
	var tl_tex := EditorialUi.load_tex("res://images/ui/country_select/brush_top_left.png")
	if tl_tex != null:
		var tl := TextureRect.new()
		header.add_child(tl)
		tl.texture = tl_tex
		tl.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tl.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tl.anchor_left = 0.0
		tl.anchor_top = 0.0
		tl.anchor_right = 0.0
		tl.anchor_bottom = 1.0
		tl.offset_right = 115.0

	var tr_tex := EditorialUi.load_tex("res://images/ui/country_select/brush_top_right.png")
	if tr_tex != null:
		var tr := TextureRect.new()
		header.add_child(tr)
		tr.texture = tr_tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.anchor_left = 1.0
		tr.anchor_top = 0.0
		tr.anchor_right = 1.0
		tr.anchor_bottom = 1.0
		tr.offset_left = -115.0

	var title := Label.new()
	header.add_child(title)
	title.text = "SELECT YOUR NATION"
	title.anchor_left = 0.0
	title.anchor_top = 0.0
	title.anchor_right = 1.0
	title.anchor_bottom = 0.0
	title.offset_top = 20.0
	title.offset_bottom = 78.0
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", EditorialUi.INK_DARK)

	var sub_row := HBoxContainer.new()
	header.add_child(sub_row)
	sub_row.anchor_left = 0.08
	sub_row.anchor_top = 0.0
	sub_row.anchor_right = 0.92
	sub_row.anchor_bottom = 0.0
	sub_row.offset_top = 82.0
	sub_row.offset_bottom = 114.0
	sub_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sub_row.add_theme_constant_override("separation", 12)
	sub_row.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var line_l := ColorRect.new()
	sub_row.add_child(line_l)
	line_l.custom_minimum_size = Vector2(46, 3)
	line_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line_l.color = EditorialUi.PURPLE_BRIGHT
	line_l.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var subtitle := Label.new()
	sub_row.add_child(subtitle)
	subtitle.text = "국기·색·대사만 달라지며 능력치는 같습니다"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", EditorialUi.INK_DARK)

	var line_r := ColorRect.new()
	sub_row.add_child(line_r)
	line_r.custom_minimum_size = Vector2(46, 3)
	line_r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line_r.color = EditorialUi.PURPLE_BRIGHT
	line_r.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build_spotlight(parent: VBoxContainer) -> void:
	var spot := Control.new()
	parent.add_child(spot)
	spot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spot.custom_minimum_size = Vector2(0, 272)
	spot.clip_contents = true

	_spotlight_bg = SpotlightBackdrop.new()
	spot.add_child(_spotlight_bg)
	_spotlight_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_spotlight_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# 서울 야시장 은은한 좌측 배경 (대한민국 선택 시 표시)
	_seoul_bg_tex = TextureRect.new()
	spot.add_child(_seoul_bg_tex)
	_seoul_bg_tex.texture = EditorialUi.load_tex("res://images/ui/country_select/spotlight_seoul_bg.png")
	_seoul_bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_seoul_bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_seoul_bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seoul_bg_tex.anchor_left = 0.0
	_seoul_bg_tex.anchor_top = 0.0
	_seoul_bg_tex.anchor_right = 0.45
	_seoul_bg_tex.anchor_bottom = 0.72
	_seoul_bg_tex.modulate = Color(1, 1, 1, 0.88)

	# 중앙 워터마크 엠블럼
	var wm_tex := EditorialUi.load_tex("res://images/ui/country_select/emblem_watermark.png")
	if wm_tex != null:
		var wm := TextureRect.new()
		spot.add_child(wm)
		wm.texture = wm_tex
		wm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		wm.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		wm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wm.anchor_left = 0.34
		wm.anchor_top = 0.06
		wm.anchor_right = 0.56
		wm.anchor_bottom = 0.62
		wm.modulate = Color(1, 1, 1, 0.45)

	# 우측 대표 선수 듀오 (대한민국 선택 시 철수 & 복순 일러스트 표시)
	_kr_duo_tex = TextureRect.new()
	spot.add_child(_kr_duo_tex)
	_kr_duo_tex.texture = EditorialUi.load_tex("res://images/ui/country_select/spotlight_kr_duo.png")
	_kr_duo_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_kr_duo_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_kr_duo_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kr_duo_tex.anchor_left = 0.40
	_kr_duo_tex.anchor_top = 0.0
	_kr_duo_tex.anchor_right = 1.0
	_kr_duo_tex.anchor_bottom = 1.0

	# 좌측 국기 프레임 (화이트 보더 + 그림자)
	var flag_holder := PanelContainer.new()
	spot.add_child(flag_holder)
	flag_holder.anchor_left = 0.0
	flag_holder.anchor_top = 0.0
	flag_holder.anchor_right = 0.0
	flag_holder.anchor_bottom = 0.0
	flag_holder.offset_left = 24.0
	flag_holder.offset_top = 48.0
	flag_holder.offset_right = 176.0
	flag_holder.offset_bottom = 148.0
	flag_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var flag_sb := EditorialUi.make_flat_style(Color.WHITE, EditorialUi.CHARCOAL, 3, 6)
	flag_sb.content_margin_left = 4
	flag_sb.content_margin_top = 4
	flag_sb.content_margin_right = 4
	flag_sb.content_margin_bottom = 4
	flag_holder.add_theme_stylebox_override("panel", flag_sb)

	_spotlight_flag = TextureRect.new()
	flag_holder.add_child(_spotlight_flag)
	_spotlight_flag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_spotlight_flag.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_spotlight_flag.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# 사선 국가 이름표 배너 (SOUTH KOREA · KR / 대한민국 · KR)
	_spotlight_plate = EditorialUi.SlantedPlate.new()
	spot.add_child(_spotlight_plate)
	_spotlight_plate.fill_color = EditorialUi.CHARCOAL
	_spotlight_plate.accent_color = EditorialUi.PURPLE_BRIGHT
	_spotlight_plate.skew_x = 14.0
	_spotlight_plate.accent_width = 12.0
	_spotlight_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spotlight_plate.anchor_left = 0.0
	_spotlight_plate.anchor_top = 0.0
	_spotlight_plate.anchor_right = 0.0
	_spotlight_plate.anchor_bottom = 0.0
	_spotlight_plate.offset_left = 14.0
	_spotlight_plate.offset_top = 160.0
	_spotlight_plate.offset_right = 330.0
	_spotlight_plate.offset_bottom = 208.0

	_spotlight_name_label = Label.new()
	_spotlight_plate.add_child(_spotlight_name_label)
	_spotlight_name_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_spotlight_name_label.offset_left = 26.0
	_spotlight_name_label.offset_right = -18.0
	_spotlight_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_spotlight_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spotlight_name_label.add_theme_font_size_override("font_size", 26)
	_spotlight_name_label.add_theme_color_override("font_color", Color.WHITE)

	# 대표 선수 이름 + 인트로 한 줄 (스포트라이트 하단)
	var info_plate := EditorialUi.SlantedPlate.new()
	spot.add_child(info_plate)
	info_plate.fill_color = Color(0.08, 0.09, 0.12, 0.86)
	info_plate.accent_color = EditorialUi.GOLD_BRIGHT
	info_plate.skew_x = 10.0
	info_plate.accent_width = 6.0
	info_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_plate.anchor_left = 0.0
	info_plate.anchor_top = 0.0
	info_plate.anchor_right = 0.0
	info_plate.anchor_bottom = 0.0
	info_plate.offset_left = 14.0
	info_plate.offset_top = 214.0
	info_plate.offset_right = 376.0
	info_plate.offset_bottom = 262.0

	var info_vb := VBoxContainer.new()
	info_plate.add_child(info_vb)
	info_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	info_vb.offset_left = 18.0
	info_vb.offset_top = 3.0
	info_vb.offset_right = -14.0
	info_vb.offset_bottom = -3.0
	info_vb.add_theme_constant_override("separation", 0)
	info_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_spotlight_fighters_label = Label.new()
	info_vb.add_child(_spotlight_fighters_label)
	_spotlight_fighters_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spotlight_fighters_label.clip_text = true
	_spotlight_fighters_label.add_theme_font_size_override("font_size", 15)
	_spotlight_fighters_label.add_theme_color_override("font_color", EditorialUi.GOLD_BRIGHT)

	_spotlight_quote_label = Label.new()
	info_vb.add_child(_spotlight_quote_label)
	_spotlight_quote_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spotlight_quote_label.clip_text = true
	_spotlight_quote_label.add_theme_font_size_override("font_size", 14)
	_spotlight_quote_label.add_theme_color_override("font_color", Color(0.92, 0.93, 0.96))


func _build_grid_section(parent: VBoxContainer) -> void:
	var frame := EditorialUi.StageFrame.new()
	parent.add_child(frame)
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var sc := ScrollContainer.new()
	frame.add_child(sc)
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.offset_left = 20.0
	sc.offset_top = 20.0
	sc.offset_right = -20.0
	sc.offset_bottom = -16.0
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	var grid := GridContainer.new()
	sc.add_child(grid)
	grid.name = "CountryList"
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)

	for c in _countries:
		var cid := String(c.id)
		var card := EditorialUi.NationCardButton.new()
		card.country_id = cid
		card.country_name = String(c.name)
		card.flag_code = String(c.flag_text)
		card.accent_color = UiUtil.hex(String(c.primary_color))
		card.flag_tex = EditorialUi.load_tex("res://images/flags/%s.png" % cid)
		card.custom_minimum_size = Vector2(0, 96)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.set_meta("country_id", cid)
		grid.add_child(card)
		card.pressed.connect(_on_card_pressed.bind(cid))
		_cards[cid] = card


func _build_bottom_dock(parent: VBoxContainer) -> void:
	var dock := Control.new()
	parent.add_child(dock)
	dock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dock.custom_minimum_size = Vector2(0, 126)

	var dock_bg := ColorRect.new()
	dock.add_child(dock_bg)
	dock_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dock_bg.color = EditorialUi.CHARCOAL_DEEP
	dock_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_confirm_btn = EditorialUi.PrimaryCtaButton.new()
	dock.add_child(_confirm_btn)
	_confirm_btn.name = "ConfirmButton"
	_confirm_btn.anchor_left = 0.0
	_confirm_btn.anchor_top = 0.5
	_confirm_btn.anchor_right = 1.0
	_confirm_btn.anchor_bottom = 0.5
	_confirm_btn.offset_left = 26.0
	_confirm_btn.offset_top = -40.0
	_confirm_btn.offset_right = -26.0
	_confirm_btn.offset_bottom = 40.0
	_confirm_btn.pressed.connect(_on_confirm_pressed)


func _on_card_pressed(id: String) -> void:
	if _selected_id == id:
		select_country(id)
		return
	_preview_country(id)


func _on_confirm_pressed() -> void:
	if not _selected_id.is_empty():
		select_country(_selected_id)


func _preview_country(id: String) -> void:
	var c := GameData.find("countries", id)
	if c.is_empty():
		return
	_selected_id = id
	for cid in _cards:
		var card: EditorialUi.NationCardButton = _cards[cid]
		card.is_selected = (cid == id)

	var accent := UiUtil.hex(String(c.primary_color))
	var backdrop := _spotlight_bg as SpotlightBackdrop
	if backdrop != null:
		backdrop.primary_slash = EditorialUi.PURPLE_BRIGHT if id == "kr" else accent
		backdrop.secondary_slash = EditorialUi.GOLD_BRIGHT
		backdrop.queue_redraw()

	_seoul_bg_tex.visible = (id == "kr")
	_kr_duo_tex.visible = (id == "kr")

	_spotlight_flag.texture = EditorialUi.load_tex("res://images/flags/%s.png" % id)
	_spotlight_plate.accent_color = EditorialUi.PURPLE_BRIGHT if id == "kr" else accent
	_spotlight_plate.queue_redraw()
	_spotlight_name_label.text = "%s · %s" % [String(c.name), String(c.flag_text)]

	# 해당 국가 대표 선수 2인 요약
	var fighter_names: Array[String] = []
	for ch in GameData.list("characters"):
		if String(ch.country_id) == id:
			fighter_names.append(String(ch.name))
	_spotlight_fighters_label.text = "대표 선수: " + " · ".join(fighter_names)

	var lines: Array = c.get("intro_dialogue", [])
	_spotlight_quote_label.text = String(lines[0]) if not lines.is_empty() else ""

	_confirm_btn.set_cta_text("국가 확정 · %s (%s)  →" % [String(c.name), String(c.flag_text)])


## 국가를 고르고 선수 선택으로 이동. 새 진행이 시작된다(클리어 기록 초기화).
func select_country(id: String) -> bool:
	if GameData.find("countries", id).is_empty():
		return false
	GameState.new_run(id)
	GameState.go("player_select")
	return true
