class_name EditorialUi
extends RefCounted
## Concept A-v2 (Editorial Street Poster) 공통 컬러 토큰 및 사선 UI 컴포넌트.

const GALLERY_WHITE := Color("#F6F5F0")
const CARD_WHITE := Color("#F3F2EC")
const CHARCOAL := Color("#15171E")
const CHARCOAL_PANEL := Color("#1C202B")
const CHARCOAL_DEEP := Color("#11131A")
const INK_DARK := Color("#12141B")
const MUTED_INK := Color("#555B6E")
const PURPLE := Color("#6D28D9")
const PURPLE_BRIGHT := Color("#7C3AED")
const GOLD := Color("#F59E0B")
const GOLD_BRIGHT := Color("#FACC15")


static func make_flat_style(bg: Color, border := Color.TRANSPARENT, border_width := 0, radius := 4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	return sb


static func load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


## 파이터 전신 이미지: assets/art/fighters/<id>.png 우선, 없으면 images/ui/fighters/<id>.png.
static func load_fighter_tex(id: String) -> Texture2D:
	var tex := load_tex("res://assets/art/fighters/%s.png" % id)
	if tex == null:
		tex = load_tex("res://images/ui/fighters/%s.png" % id)
	return tex


## 사선 컷이 들어간 딥 차콜 프레임 + 보라(좌)/골드(우) 코너 브래킷.
class StageFrame extends Control:
	var fill_color: Color = CHARCOAL_PANEL
	var outer_color: Color = CHARCOAL_DEEP
	var left_accent: Color = PURPLE_BRIGHT
	var right_accent: Color = GOLD_BRIGHT

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 4.0 or h <= 4.0:
			return
		draw_rect(Rect2(Vector2.ZERO, size), outer_color, true)
		var inset := 8.0
		var cut := 20.0
		var inner := PackedVector2Array([
			Vector2(inset + cut, inset),
			Vector2(w - inset - cut, inset),
			Vector2(w - inset, inset + cut),
			Vector2(w - inset, h - inset - cut),
			Vector2(w - inset - cut, h - inset),
			Vector2(inset + cut, h - inset),
			Vector2(inset, h - inset - cut),
			Vector2(inset, inset + cut),
		])
		draw_colored_polygon(inner, fill_color)
		# 상/하 얇은 보더
		var outline := inner.duplicate()
		outline.append(inner[0])
		draw_polyline(outline, Color(1, 1, 1, 0.08), 2.0, true)

		# 좌측 상단 보라 브래킷
		draw_colored_polygon(PackedVector2Array([
			Vector2(0, 0), Vector2(46, 0), Vector2(36, 8), Vector2(10, 8), Vector2(8, 36), Vector2(0, 46)
		]), left_accent)
		# 우측 상단 골드 브래킷
		draw_colored_polygon(PackedVector2Array([
			Vector2(w, 0), Vector2(w - 46, 0), Vector2(w - 36, 8), Vector2(w - 10, 8), Vector2(w - 8, 36), Vector2(w, 46)
		]), right_accent)
		# 좌측 하단 보라 브래킷
		draw_colored_polygon(PackedVector2Array([
			Vector2(0, h), Vector2(46, h), Vector2(36, h - 8), Vector2(10, h - 8), Vector2(8, h - 36), Vector2(0, h - 46)
		]), left_accent)
		# 우측 하단 골드 브래킷
		draw_colored_polygon(PackedVector2Array([
			Vector2(w, h), Vector2(w - 46, h), Vector2(w - 36, h - 8), Vector2(w - 10, h - 8), Vector2(w - 8, h - 36), Vector2(w, h - 46)
		]), right_accent)


## 사선 평행사변형 배지/플레이트 (이름표, 태그, 브러시 스트라이프 등).
class SlantedPlate extends Control:
	var fill_color: Color = CHARCOAL
	var accent_color: Color = PURPLE_BRIGHT
	var skew_x: float = 14.0
	var accent_width: float = 8.0

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 4.0 or h <= 4.0:
			return
		var sk := minf(skew_x, w * 0.25)
		var body := PackedVector2Array([
			Vector2(sk, 0),
			Vector2(w, 0),
			Vector2(w - sk, h),
			Vector2(0, h),
		])
		draw_colored_polygon(body, fill_color)
		if accent_width > 0.0:
			var aw := minf(accent_width, w * 0.2)
			var bar := PackedVector2Array([
				Vector2(sk, 0),
				Vector2(sk + aw, 0),
				Vector2(aw, h),
				Vector2(0, h),
			])
			draw_colored_polygon(bar, accent_color)


## 국가 선택 2열 그리드용 사선 카드 버튼.
class NationCardButton extends Button:
	var country_id: String = ""
	var country_name: String = ""
	var flag_code: String = ""
	var accent_color: Color = PURPLE
	var flag_tex: Texture2D = null
	var is_selected: bool = false:
		set(value):
			if is_selected != value:
				is_selected = value
				_update_selected_tag()
				queue_redraw()

	var _flag_rect: TextureRect
	var _name_label: Label
	var _code_label: Label
	var _selected_tag: Control
	var _selected_label: Label

	func _ready() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_PASS
		clip_contents = false
		text = ""
		var empty := StyleBoxEmpty.new()
		add_theme_stylebox_override("normal", empty)
		add_theme_stylebox_override("hover", empty)
		add_theme_stylebox_override("pressed", empty)
		add_theme_stylebox_override("focus", empty)

		_flag_rect = TextureRect.new()
		add_child(_flag_rect)
		_flag_rect.texture = flag_tex
		_flag_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_flag_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_flag_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flag_rect.anchor_left = 0.0
		_flag_rect.anchor_top = 0.5
		_flag_rect.anchor_right = 0.0
		_flag_rect.anchor_bottom = 0.5
		_flag_rect.offset_left = 26.0
		_flag_rect.offset_top = -27.0
		_flag_rect.offset_right = 108.0
		_flag_rect.offset_bottom = 27.0

		_name_label = Label.new()
		add_child(_name_label)
		_name_label.text = country_name
		_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_name_label.anchor_left = 0.0
		_name_label.anchor_top = 0.0
		_name_label.anchor_right = 1.0
		_name_label.anchor_bottom = 0.55
		_name_label.offset_left = 118.0
		_name_label.offset_top = 12.0
		_name_label.offset_right = -18.0
		_name_label.offset_bottom = 0.0
		_name_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_name_label.clip_text = true
		_name_label.add_theme_font_size_override("font_size", 24)
		_name_label.add_theme_color_override("font_color", INK_DARK)

		_code_label = Label.new()
		add_child(_code_label)
		_code_label.text = flag_code
		_code_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_code_label.anchor_left = 0.0
		_code_label.anchor_top = 0.55
		_code_label.anchor_right = 1.0
		_code_label.anchor_bottom = 1.0
		_code_label.offset_left = 118.0
		_code_label.offset_top = 2.0
		_code_label.offset_right = -18.0
		_code_label.offset_bottom = -10.0
		_code_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		_code_label.add_theme_font_size_override("font_size", 17)
		_code_label.add_theme_color_override("font_color", MUTED_INK)

		_selected_tag = SlantedPlate.new()
		add_child(_selected_tag)
		_selected_tag.fill_color = GOLD_BRIGHT
		_selected_tag.accent_width = 0.0
		_selected_tag.skew_x = 8.0
		_selected_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_selected_tag.anchor_left = 1.0
		_selected_tag.anchor_top = 1.0
		_selected_tag.anchor_right = 1.0
		_selected_tag.anchor_bottom = 1.0
		_selected_tag.offset_left = -112.0
		_selected_tag.offset_top = -30.0
		_selected_tag.offset_right = -12.0
		_selected_tag.offset_bottom = -6.0

		_selected_label = Label.new()
		_selected_tag.add_child(_selected_label)
		_selected_label.text = "SELECTED"
		_selected_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_selected_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_selected_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_selected_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_selected_label.add_theme_font_size_override("font_size", 13)
		_selected_label.add_theme_color_override("font_color", INK_DARK)

		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)
		_update_selected_tag()

	func _update_selected_tag() -> void:
		if _selected_tag != null:
			_selected_tag.visible = is_selected

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 8.0 or h <= 8.0:
			return
		var sk := 11.0
		var pad := 3.0
		var poly := PackedVector2Array([
			Vector2(pad + sk, pad),
			Vector2(w - pad, pad),
			Vector2(w - pad - sk, h - pad),
			Vector2(pad, h - pad),
		])

		# 선택 시 골드 외곽 글로우
		if is_selected:
			var glow := PackedVector2Array([
				Vector2(sk - 1.0, 0.0),
				Vector2(w + 1.0, 0.0),
				Vector2(w - sk + 1.0, h),
				Vector2(-1.0, h),
			])
			draw_colored_polygon(glow, Color(GOLD_BRIGHT.r, GOLD_BRIGHT.g, GOLD_BRIGHT.b, 0.35))

		var bg := CARD_WHITE
		if is_pressed():
			bg = Color("#E4E2D8")
		elif is_hovered():
			bg = Color("#FFFFFF")
		draw_colored_polygon(poly, bg)

		# 좌측 국가 대표 컬러 사선 바
		var bar_w := 12.0
		var bar := PackedVector2Array([
			Vector2(pad + sk, pad),
			Vector2(pad + sk + bar_w, pad),
			Vector2(pad + bar_w, h - pad),
			Vector2(pad, h - pad),
		])
		draw_colored_polygon(bar, accent_color)

		# 중앙 얇은 구분선 (이름/코드 사이)
		draw_line(Vector2(118.0, h * 0.56), Vector2(w - 22.0, h * 0.56), Color(0.08, 0.09, 0.12, 0.14), 1.5)

		# 테두리
		var outline := poly.duplicate()
		outline.append(poly[0])
		if is_selected:
			draw_polyline(outline, GOLD_BRIGHT, 3.5, true)
		else:
			draw_polyline(outline, Color(0.08, 0.09, 0.12, 0.25), 1.5, true)


## 하단 메인 확정 버튼 (골드 + 블랙 사선 CTA).
class PrimaryCtaButton extends Button:
	var fill_color: Color = GOLD_BRIGHT
	var hover_color: Color = Color("#FDE047")
	var press_color: Color = GOLD
	var _label: Label

	func _ready() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		var initial := text
		text = ""
		var empty := StyleBoxEmpty.new()
		add_theme_stylebox_override("normal", empty)
		add_theme_stylebox_override("hover", empty)
		add_theme_stylebox_override("pressed", empty)
		add_theme_stylebox_override("focus", empty)

		_label = Label.new()
		add_child(_label)
		_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_label.offset_left = 20.0
		_label.offset_right = -20.0
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_label.add_theme_font_size_override("font_size", 26)
		_label.add_theme_color_override("font_color", INK_DARK)
		_label.text = initial

		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)

	func set_cta_text(value: String) -> void:
		if _label != null:
			_label.text = value
		else:
			text = value

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 8.0 or h <= 8.0:
			return
		var sk := 16.0
		var outer := PackedVector2Array([
			Vector2(sk, 0),
			Vector2(w, 0),
			Vector2(w - sk, h),
			Vector2(0, h),
		])
		var col := fill_color
		if is_pressed():
			col = press_color
		elif is_hovered():
			col = hover_color
		draw_colored_polygon(outer, col)

		var inset := 5.0
		var inner := PackedVector2Array([
			Vector2(sk + inset, inset),
			Vector2(w - inset - 2.0, inset),
			Vector2(w - sk - inset, h - inset),
			Vector2(inset + 2.0, h - inset),
			Vector2(sk + inset, inset),
		])
		draw_polyline(inner, Color(INK_DARK.r, INK_DARK.g, INK_DARK.b, 0.45), 2.0, true)


## 보조 사선 버튼 (뒤로가기 등 다크 차콜 버튼).
class SecondaryActionButton extends Button:
	var fill_color: Color = Color("#242938")
	var hover_color: Color = Color("#31384D")
	var press_color: Color = Color("#1B1F2B")
	var _label: Label

	func _ready() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		var initial := text
		text = ""
		var empty := StyleBoxEmpty.new()
		add_theme_stylebox_override("normal", empty)
		add_theme_stylebox_override("hover", empty)
		add_theme_stylebox_override("pressed", empty)
		add_theme_stylebox_override("focus", empty)

		_label = Label.new()
		add_child(_label)
		_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_label.offset_left = 14.0
		_label.offset_right = -14.0
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_label.add_theme_font_size_override("font_size", 21)
		_label.add_theme_color_override("font_color", Color.WHITE)
		_label.text = initial

		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 8.0 or h <= 8.0:
			return
		var sk := 12.0
		var poly := PackedVector2Array([
			Vector2(sk, 0),
			Vector2(w, 0),
			Vector2(w - sk, h),
			Vector2(0, h),
		])
		var col := fill_color
		if is_pressed():
			col = press_color
		elif is_hovered():
			col = hover_color
		draw_colored_polygon(poly, col)
		var outline := poly.duplicate()
		outline.append(poly[0])
		draw_polyline(outline, Color(1, 1, 1, 0.25), 2.0, true)


## 선수 선택 2열 그리드용 사선 카드 버튼.
class FighterCardButton extends Button:
	var character_id: String = ""
	var fighter_name: String = ""
	var type_label: String = ""
	var job_label: String = ""
	var accent_color: Color = PURPLE
	var flag_tex: Texture2D = null
	var is_mine: bool = false
	var is_selected: bool = false:
		set(value):
			if is_selected != value:
				is_selected = value
				_update_selected_tag()
				queue_redraw()

	var _flag_rect: TextureRect
	var _name_label: Label
	var _meta_label: Label
	var _selected_tag: Control

	func _ready() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_PASS
		clip_contents = false
		text = ""
		var empty := StyleBoxEmpty.new()
		add_theme_stylebox_override("normal", empty)
		add_theme_stylebox_override("hover", empty)
		add_theme_stylebox_override("pressed", empty)
		add_theme_stylebox_override("focus", empty)

		_flag_rect = TextureRect.new()
		add_child(_flag_rect)
		_flag_rect.texture = flag_tex
		_flag_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_flag_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_flag_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flag_rect.anchor_left = 0.0
		_flag_rect.anchor_top = 0.5
		_flag_rect.anchor_right = 0.0
		_flag_rect.anchor_bottom = 0.5
		_flag_rect.offset_left = 24.0
		_flag_rect.offset_top = -22.0
		_flag_rect.offset_right = 90.0
		_flag_rect.offset_bottom = 22.0

		_name_label = Label.new()
		add_child(_name_label)
		_name_label.text = fighter_name
		_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_name_label.anchor_left = 0.0
		_name_label.anchor_top = 0.0
		_name_label.anchor_right = 1.0
		_name_label.anchor_bottom = 0.52
		_name_label.offset_left = 100.0
		_name_label.offset_top = 10.0
		_name_label.offset_right = -16.0
		_name_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_name_label.clip_text = true
		_name_label.add_theme_font_size_override("font_size", 22)
		_name_label.add_theme_color_override("font_color", INK_DARK)

		_meta_label = Label.new()
		add_child(_meta_label)
		_meta_label.text = "%s · %s" % [type_label, job_label]
		_meta_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_meta_label.anchor_left = 0.0
		_meta_label.anchor_top = 0.54
		_meta_label.anchor_right = 1.0
		_meta_label.anchor_bottom = 1.0
		_meta_label.offset_left = 100.0
		_meta_label.offset_top = 2.0
		_meta_label.offset_right = -16.0
		_meta_label.offset_bottom = -8.0
		_meta_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		_meta_label.clip_text = true
		_meta_label.add_theme_font_size_override("font_size", 15)
		_meta_label.add_theme_color_override("font_color", MUTED_INK)

		_selected_tag = SlantedPlate.new()
		add_child(_selected_tag)
		_selected_tag.fill_color = GOLD_BRIGHT
		_selected_tag.accent_width = 0.0
		_selected_tag.skew_x = 8.0
		_selected_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_selected_tag.anchor_left = 1.0
		_selected_tag.anchor_top = 0.0
		_selected_tag.anchor_right = 1.0
		_selected_tag.anchor_bottom = 0.0
		_selected_tag.offset_left = -92.0
		_selected_tag.offset_top = 4.0
		_selected_tag.offset_right = -10.0
		_selected_tag.offset_bottom = 24.0

		var sel_lbl := Label.new()
		_selected_tag.add_child(sel_lbl)
		sel_lbl.text = "PICKED"
		sel_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sel_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sel_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		sel_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sel_lbl.add_theme_font_size_override("font_size", 12)
		sel_lbl.add_theme_color_override("font_color", INK_DARK)

		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)
		_update_selected_tag()

	func _update_selected_tag() -> void:
		if _selected_tag != null:
			_selected_tag.visible = is_selected

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 8.0 or h <= 8.0:
			return
		var sk := 11.0
		var pad := 3.0
		var poly := PackedVector2Array([
			Vector2(pad + sk, pad),
			Vector2(w - pad, pad),
			Vector2(w - pad - sk, h - pad),
			Vector2(pad, h - pad),
		])

		if is_selected:
			var glow := PackedVector2Array([
				Vector2(sk - 1.0, 0.0),
				Vector2(w + 1.0, 0.0),
				Vector2(w - sk + 1.0, h),
				Vector2(-1.0, h),
			])
			draw_colored_polygon(glow, Color(GOLD_BRIGHT.r, GOLD_BRIGHT.g, GOLD_BRIGHT.b, 0.35))

		var bg := CARD_WHITE
		if is_pressed():
			bg = Color("#E4E2D8")
		elif is_hovered():
			bg = Color("#FFFFFF")
		draw_colored_polygon(poly, bg)

		var bar_w := 11.0
		var bar := PackedVector2Array([
			Vector2(pad + sk, pad),
			Vector2(pad + sk + bar_w, pad),
			Vector2(pad + bar_w, h - pad),
			Vector2(pad, h - pad),
		])
		draw_colored_polygon(bar, accent_color)

		draw_line(Vector2(100.0, h * 0.54), Vector2(w - 20.0, h * 0.54), Color(0.08, 0.09, 0.12, 0.14), 1.5)

		var outline := poly.duplicate()
		outline.append(poly[0])
		if is_selected:
			draw_polyline(outline, GOLD_BRIGHT, 3.5, true)
		elif is_mine:
			draw_polyline(outline, PURPLE_BRIGHT, 2.0, true)
		else:
			draw_polyline(outline, Color(0.08, 0.09, 0.12, 0.25), 1.5, true)
