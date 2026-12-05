extends Control
## 대표 선수 선택 화면 — Pop-Anime World Championship 3단 포디움 캐러셀
## 공식 참고 이미지: images/references/style-ref-character-select.jpg

const TYPE_NAMES := {"attack": "공격형", "chain": "연쇄형", "bomb": "폭탄형", "area": "범위형",
		"heal": "회복형", "defense": "방어형", "counter": "반격형", "control": "조작형",
		"disrupt": "방해형", "energy": "에너지형"}

const COL_MAGENTA := Color("#E11D74")
const COL_PINK_BRIGHT := Color("#F43F8E")
const COL_CYAN := Color("#06B6D4")
const COL_GOLD := Color("#FACC15")
const COL_GOLD_DEEP := Color("#EAB308")
const COL_INDIGO := Color("#1E1B4B")
const COL_INK := Color("#23112B")

var _ordered: Array = []
var _carousel: Array = []
var _center_idx: int = 0
var _selected_id: String = ""
var _roster_cards: Dictionary = {}
var _anim_tween: Tween
var _ambient_t: float = 0.0

var _stage_root: Control
var _spotlight_beam: SpotlightBeam
var _slot_left: PodiumActor
var _slot_center: PodiumActor
var _slot_right: PodiumActor
var _dots_row: HBoxContainer
var _name_flag: TextureRect
var _name_main: Label
var _name_sub: Label
var _skill_bar: Label
var _start_btn: ShowdownCtaButton
var _roster_overlay: Control


## 중앙 황금 포디움 수직 스포트라이트 광선 (은은한 호흡 애니메이션).
class SpotlightBeam extends Control:
	var pulse: float = 0.0:
		set(v):
			pulse = v
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var a := 0.22 + pulse * 0.06
		draw_colored_polygon(PackedVector2Array([
			Vector2(w * 0.24, 0), Vector2(w * 0.76, 0),
			Vector2(w * 0.92, h), Vector2(w * 0.08, h),
		]), Color(1.0, 0.88, 0.35, a))


## 상단 노란 사선 배너 (SELECT YOUR REPRESENTATIVE).
class YellowBanner extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var sk := 16.0
		# 마젠타 사이드 슬래시
		draw_colored_polygon(PackedVector2Array([
			Vector2(sk, 0), Vector2(sk + 14, 0), Vector2(14, h), Vector2(0, h)
		]), COL_MAGENTA)
		draw_colored_polygon(PackedVector2Array([
			Vector2(w - 14, 0), Vector2(w, 0), Vector2(w - sk, h), Vector2(w - sk - 14, h)
		]), COL_MAGENTA)
		# 메인 골드 옐로 배너
		var body := PackedVector2Array([
			Vector2(sk + 22, 0), Vector2(w - 22, 0), Vector2(w - sk - 22, h), Vector2(22, h)
		])
		draw_colored_polygon(body, COL_GOLD)
		# 상단 글로시 하이라이트
		draw_colored_polygon(PackedVector2Array([
			Vector2(sk + 26, 4), Vector2(w - 28, 4), Vector2(w - sk * 0.4 - 28, h * 0.42), Vector2(26 + sk * 0.6, h * 0.42)
		]), Color(1, 1, 1, 0.35))
		var out := body.duplicate()
		out.append(body[0])
		draw_polyline(out, COL_INK, 3.5, true)


## 글로시 마젠타+골드 좌/우 삼각형 화살표 버튼.
class ArrowPillButton extends Button:
	var dir: int = -1  # -1 왼쪽, +1 오른쪽

	func _ready() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		text = ""
		var empty := StyleBoxEmpty.new()
		add_theme_stylebox_override("normal", empty)
		add_theme_stylebox_override("hover", empty)
		add_theme_stylebox_override("pressed", empty)
		add_theme_stylebox_override("focus", empty)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var cy := h * 0.5
		var pts: PackedVector2Array
		var inner: PackedVector2Array
		if dir < 0:
			pts = PackedVector2Array([Vector2(6, cy), Vector2(w - 6, 8), Vector2(w - 6, h - 8)])
			inner = PackedVector2Array([Vector2(22, cy), Vector2(w - 16, 22), Vector2(w - 16, h - 22)])
		else:
			pts = PackedVector2Array([Vector2(w - 6, cy), Vector2(6, 8), Vector2(6, h - 8)])
			inner = PackedVector2Array([Vector2(w - 22, cy), Vector2(16, 22), Vector2(16, h - 22)])
		var fill := COL_PINK_BRIGHT if is_hovered() else COL_MAGENTA
		if is_pressed():
			fill = Color("#BE185D")
		draw_colored_polygon(pts, fill)
		var out := pts.duplicate()
		out.append(pts[0])
		draw_polyline(out, COL_GOLD, 4.5, true)
		draw_colored_polygon(inner, Color.WHITE)


## 황금 월계관 + 글로시 핫핑크 네임플레이트.
class LaurelNameplate extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var rx := 54.0
		var rw := w - 108.0
		# 드롭 섀도
		draw_style_box(EditorialUi.make_flat_style(Color(0.08, 0.03, 0.14, 0.72), Color.TRANSPARENT, 0, 26),
				Rect2(rx, 8, rw, h - 6))
		# 메인 핫핑크 필
		draw_style_box(EditorialUi.make_flat_style(COL_MAGENTA, COL_INK, 4, 26),
				Rect2(rx, 2, rw, h - 8))
		# 상단 글로시 광택
		draw_style_box(EditorialUi.make_flat_style(Color(1, 1, 1, 0.25), Color.TRANSPARENT, 0, 18),
				Rect2(rx + 12, 8, rw - 24, (h - 14) * 0.36))
		# 하단 화이트 국가명 띠
		draw_style_box(EditorialUi.make_flat_style(Color.WHITE, COL_INK, 2, 10),
				Rect2(rx + 116, h * 0.56, rw - 140, h * 0.32))

		# 좌/우 황금 월계관 잎 장식
		for side in [-1, 1]:
			var bx := (rx + 6.0) if side < 0 else (w - rx - 6.0)
			for i in 5:
				var t := float(i) / 4.0
				var ly := h * 0.80 - t * (h * 0.68)
				var lx := bx + float(side) * (12.0 + sin(t * PI) * 16.0)
				draw_circle(Vector2(lx, ly), 9.0, COL_GOLD)
				draw_arc(Vector2(lx, ly), 9.0, 0, TAU, 12, COL_INK, 2.0, true)


## 초대형 글로시 옐로-골드 START WORLD TOUR 버튼.
class ShowdownCtaButton extends Button:
	var _lbl: Label

	func _ready() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		var init_txt := text
		text = ""
		var empty := StyleBoxEmpty.new()
		add_theme_stylebox_override("normal", empty)
		add_theme_stylebox_override("hover", empty)
		add_theme_stylebox_override("pressed", empty)
		add_theme_stylebox_override("focus", empty)

		_lbl = Label.new()
		add_child(_lbl)
		_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_lbl.offset_left = 20.0
		_lbl.offset_right = -20.0
		_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lbl.add_theme_font_size_override("font_size", 30)
		_lbl.add_theme_color_override("font_color", COL_INK)
		_lbl.text = init_txt

		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)

	func set_cta_text(v: String) -> void:
		if _lbl:
			_lbl.text = v
		else:
			text = v

	func _draw() -> void:
		var w := size.x
		var h := size.y
		# 외곽 화이트/마젠타 글로우 링
		draw_style_box(EditorialUi.make_flat_style(Color.TRANSPARENT, Color(1, 1, 1, 0.85), 3, int(h * 0.5)),
				Rect2(0, 0, w, h))
		var fill := Color("#FDE047") if is_hovered() else COL_GOLD
		if is_pressed():
			fill = COL_GOLD_DEEP
		draw_style_box(EditorialUi.make_flat_style(fill, COL_INK, 4, int(h * 0.45)),
				Rect2(6, 6, w - 12, h - 12))
		# 상단 글로시 광택 바
		draw_style_box(EditorialUi.make_flat_style(Color(1, 1, 1, 0.36), Color.TRANSPARENT, 0, int(h * 0.25)),
				Rect2(24, 12, w - 48, (h - 24) * 0.34))


## 포디움 위 대표 선수 슬롯 (전신 투명 PNG 또는 깔끔한 팝애니 메달리온 폴백).
class PodiumActor extends Button:
	var _tex_rect: TextureRect
	var _fallback_card: PanelContainer
	var _fb_flag: TextureRect
	var _fb_name: Label
	var _fb_type: Label

	func _ready() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		text = ""
		var empty := StyleBoxEmpty.new()
		add_theme_stylebox_override("normal", empty)
		add_theme_stylebox_override("hover", empty)
		add_theme_stylebox_override("pressed", empty)
		add_theme_stylebox_override("focus", empty)

		_tex_rect = TextureRect.new()
		add_child(_tex_rect)
		_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

		_fallback_card = PanelContainer.new()
		add_child(_fallback_card)
		_fallback_card.anchor_left = 0.14
		_fallback_card.anchor_top = 0.24
		_fallback_card.anchor_right = 0.86
		_fallback_card.anchor_bottom = 0.78
		_fallback_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fallback_card.add_theme_stylebox_override("panel",
				EditorialUi.make_flat_style(Color(0.14, 0.11, 0.30, 0.92), COL_GOLD, 4, 22))

		var vb := VBoxContainer.new()
		_fallback_card.add_child(vb)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 10)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE

		_fb_flag = TextureRect.new()
		vb.add_child(_fb_flag)
		_fb_flag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_fb_flag.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_fb_flag.custom_minimum_size = Vector2(110, 74)
		_fb_flag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_fb_flag.mouse_filter = Control.MOUSE_FILTER_IGNORE

		_fb_name = Label.new()
		vb.add_child(_fb_name)
		_fb_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_fb_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fb_name.add_theme_font_size_override("font_size", 24)
		_fb_name.add_theme_color_override("font_color", Color.WHITE)

		_fb_type = Label.new()
		vb.add_child(_fb_type)
		_fb_type.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_fb_type.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fb_type.add_theme_font_size_override("font_size", 16)
		_fb_type.add_theme_color_override("font_color", COL_GOLD)

	func set_fighter(ch: Dictionary) -> void:
		if ch.is_empty():
			visible = false
			return
		visible = true
		var id := String(ch.id)
		var tex := EditorialUi.load_tex("res://images/ui/fighters/%s.png" % id)
		if tex != null:
			_tex_rect.texture = tex
			_tex_rect.visible = true
			_fallback_card.visible = false
		else:
			_tex_rect.visible = false
			_fallback_card.visible = true
			_fb_flag.texture = EditorialUi.load_tex("res://images/flags/%s.png" % String(ch.country_id))
			_fb_name.text = String(ch.name)
			_fb_type.text = TYPE_NAMES.get(ch.type, String(ch.type))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ordered = _ordered_characters()
	_carousel = _ordered.duplicate()

	# 1) 풀블리드 팝애니 월드 챔피언십 스타디움 배경
	var bg_fallback := ColorRect.new()
	add_child(bg_fallback)
	bg_fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_fallback.color = COL_INDIGO
	bg_fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg_tex := TextureRect.new()
	add_child(bg_tex)
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_tex.texture = EditorialUi.load_tex("res://images/ui/arena/stadium_select_bg.png")
	bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# 2) 가로 중앙 720px 스테이지 컨테이너 (넓은 화면 균형 유지)
	_stage_root = Control.new()
	add_child(_stage_root)
	_stage_root.anchor_left = 0.5
	_stage_root.anchor_right = 0.5
	_stage_root.anchor_top = 0.0
	_stage_root.anchor_bottom = 1.0
	_stage_root.offset_left = -360.0
	_stage_root.offset_right = 360.0
	_stage_root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_build_header()
	_build_podium_carousel()
	_build_footer()
	_build_full_roster_drawer()

	if not _carousel.is_empty():
		_center_idx = 0
		_sync_carousel(false)

	GameState.notify_scene("player_select")


func _process(delta: float) -> void:
	_ambient_t += delta
	if _spotlight_beam != null:
		_spotlight_beam.pulse = sin(_ambient_t * 2.2)


## 국가별 1인 대표 선수 순서 (20개국 × 1명 대표, docs/09-title-and-nation-roster.md 기준).
const NATION_REP_IDS := [
	"cheolsu", "bigmike", "takumi", "xiaolin", "chloe",
	"luca", "luna", "arjun", "greta", "oliver",
	"eltaco", "maddie", "doug", "mateo", "rocio",
	"bjorn", "nour", "emeka", "elif", "somchai",
]


## 20개국 대표 선수 1명씩을 반환한다.
func _ordered_characters() -> Array:
	var out: Array = []
	for id in NATION_REP_IDS:
		var ch := GameData.character(id)
		if not ch.is_empty():
			out.append(ch)
	if out.is_empty():
		var seen := {}
		for ch in GameData.list("characters"):
			var cid := String(ch.country_id)
			if not seen.has(cid):
				seen[cid] = true
				out.append(ch)
	return out


func _build_header() -> void:
	# 상단 로고: PUZZLE SHOWDOWN
	var logo := Label.new()
	_stage_root.add_child(logo)
	logo.text = "PUZZLE SHOWDOWN"
	logo.position = Vector2(130, 10)
	logo.size = Vector2(460, 44)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	logo.add_theme_font_size_override("font_size", 32)
	logo.add_theme_color_override("font_color", COL_GOLD)
	logo.add_theme_color_override("font_outline_color", COL_INK)
	logo.add_theme_constant_override("outline_size", 8)

	# 좌측 상단 타이틀로 / 우측 상단 20개국 전체 보기 버튼
	var back_btn := EditorialUi.SecondaryActionButton.new()
	back_btn.text = "← 타이틀"
	_stage_root.add_child(back_btn)
	back_btn.position = Vector2(12, 12)
	back_btn.size = Vector2(114, 38)
	back_btn.pressed.connect(GameState.go.bind("title_menu"))

	var all_btn := EditorialUi.SecondaryActionButton.new()
	all_btn.text = "20개국 목록"
	_stage_root.add_child(all_btn)
	all_btn.position = Vector2(582, 12)
	all_btn.size = Vector2(126, 38)
	all_btn.pressed.connect(func(): _roster_overlay.visible = true)

	# 노란 사선 배너: SELECT YOUR REPRESENTATIVE
	var banner := YellowBanner.new()
	_stage_root.add_child(banner)
	banner.position = Vector2(14, 62)
	banner.size = Vector2(692, 54)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var b_lbl := Label.new()
	banner.add_child(b_lbl)
	b_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b_lbl.text = "SELECT YOUR REPRESENTATIVE"
	b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b_lbl.add_theme_font_size_override("font_size", 28)
	b_lbl.add_theme_color_override("font_color", COL_INK)


func _build_podium_carousel() -> void:
	# 중앙 황금 스포트라이트 광선
	_spotlight_beam = SpotlightBeam.new()
	_stage_root.add_child(_spotlight_beam)
	_spotlight_beam.position = Vector2(180, 120)
	_spotlight_beam.size = Vector2(360, 740)
	_spotlight_beam.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# 좌/우 사이드 포디움 선수 (뒤쪽 레이어)
	_slot_left = PodiumActor.new()
	_stage_root.add_child(_slot_left)
	_slot_left.position = Vector2(8, 316)
	_slot_left.size = Vector2(264, 490)
	_slot_left.modulate = Color(0.92, 0.95, 1.0, 0.96)
	_slot_left.pressed.connect(_rotate.bind(-1))

	_slot_right = PodiumActor.new()
	_stage_root.add_child(_slot_right)
	_slot_right.position = Vector2(448, 316)
	_slot_right.size = Vector2(264, 490)
	_slot_right.modulate = Color(0.92, 0.95, 1.0, 0.96)
	_slot_right.pressed.connect(_rotate.bind(1))

	# 중앙 메인 포디움 히어로 선수 (앞쪽 레이어)
	_slot_center = PodiumActor.new()
	_stage_root.add_child(_slot_center)
	_slot_center.position = Vector2(124, 152)
	_slot_center.size = Vector2(472, 720)
	_slot_center.pivot_offset = Vector2(236, 560)

	# 좌/우 글로시 화살표 버튼
	var prev_btn := ArrowPillButton.new()
	prev_btn.dir = -1
	_stage_root.add_child(prev_btn)
	prev_btn.position = Vector2(10, 504)
	prev_btn.size = Vector2(68, 80)
	prev_btn.pressed.connect(_rotate.bind(-1))

	var next_btn := ArrowPillButton.new()
	next_btn.dir = 1
	_stage_root.add_child(next_btn)
	next_btn.position = Vector2(642, 504)
	next_btn.size = Vector2(68, 80)
	next_btn.pressed.connect(_rotate.bind(1))


func _build_footer() -> void:
	# 페이지네이션 점 5개
	_dots_row = HBoxContainer.new()
	_stage_root.add_child(_dots_row)
	_dots_row.position = Vector2(250, 916)
	_dots_row.size = Vector2(220, 22)
	_dots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_dots_row.add_theme_constant_override("separation", 12)
	for i in 5:
		var dot := Panel.new()
		_dots_row.add_child(dot)
		dot.custom_minimum_size = Vector2(16, 16)
		dot.add_theme_stylebox_override("panel",
				EditorialUi.make_flat_style(COL_GOLD if i == 2 else Color(0.15, 0.12, 0.25, 0.8), Color.WHITE, 2, 8))

	# 황금 월계관 + 핫핑크 네임플레이트
	var plate := LaurelNameplate.new()
	_stage_root.add_child(plate)
	plate.position = Vector2(82, 948)
	plate.size = Vector2(556, 108)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_name_flag = TextureRect.new()
	plate.add_child(_name_flag)
	_name_flag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_name_flag.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_name_flag.position = Vector2(80, 22)
	_name_flag.size = Vector2(80, 54)

	_name_main = Label.new()
	plate.add_child(_name_main)
	_name_main.position = Vector2(174, 10)
	_name_main.size = Vector2(290, 48)
	_name_main.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_main.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name_main.add_theme_font_size_override("font_size", 34)
	_name_main.add_theme_color_override("font_color", Color.WHITE)
	_name_main.add_theme_color_override("font_outline_color", COL_INK)
	_name_main.add_theme_constant_override("outline_size", 6)

	_name_sub = Label.new()
	plate.add_child(_name_sub)
	_name_sub.position = Vector2(174, 60)
	_name_sub.size = Vector2(290, 32)
	_name_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name_sub.add_theme_font_size_override("font_size", 17)
	_name_sub.add_theme_color_override("font_color", COL_INK)

	# 스킬 한 줄 요약 바
	var sk_bg := PanelContainer.new()
	_stage_root.add_child(sk_bg)
	sk_bg.position = Vector2(46, 1064)
	sk_bg.size = Vector2(628, 44)
	sk_bg.add_theme_stylebox_override("panel",
			EditorialUi.make_flat_style(Color(0.10, 0.08, 0.24, 0.88), COL_CYAN, 2, 12))

	_skill_bar = Label.new()
	sk_bg.add_child(_skill_bar)
	_skill_bar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skill_bar.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_skill_bar.clip_text = true
	_skill_bar.add_theme_font_size_override("font_size", 16)
	_skill_bar.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))

	# 하단 초대형 START WORLD TOUR 골드 필 버튼
	_start_btn = ShowdownCtaButton.new()
	_start_btn.name = "ConfirmFighterButton"
	_start_btn.text = "🌐  START WORLD TOUR  >>"
	_stage_root.add_child(_start_btn)
	_start_btn.position = Vector2(56, 1122)
	_start_btn.size = Vector2(608, 116)
	_start_btn.pressed.connect(func(): select_player(_selected_id))


func _build_full_roster_drawer() -> void:
	_roster_overlay = Control.new()
	add_child(_roster_overlay)
	_roster_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_roster_overlay.visible = false

	var dim := ColorRect.new()
	_roster_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.06, 0.04, 0.14, 0.84)

	var frame := EditorialUi.StageFrame.new()
	_roster_overlay.add_child(frame)
	frame.left_accent = COL_MAGENTA
	frame.right_accent = COL_CYAN
	frame.anchor_left = 0.03
	frame.anchor_top = 0.06
	frame.anchor_right = 0.97
	frame.anchor_bottom = 0.94

	var title := Label.new()
	frame.add_child(title)
	title.text = "WORLD REPRESENTATIVES · 20개국 대표"
	title.position = Vector2(26, 20)
	title.size = Vector2(460, 40)
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", COL_GOLD)

	var close_btn := EditorialUi.SecondaryActionButton.new()
	close_btn.text = "✕ 닫기"
	frame.add_child(close_btn)
	close_btn.anchor_left = 1.0
	close_btn.anchor_right = 1.0
	close_btn.offset_left = -132.0
	close_btn.offset_top = 16.0
	close_btn.offset_right = -22.0
	close_btn.offset_bottom = 58.0
	close_btn.pressed.connect(func(): _roster_overlay.visible = false)

	var sc := ScrollContainer.new()
	frame.add_child(sc)
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.offset_left = 20.0
	sc.offset_top = 72.0
	sc.offset_right = -20.0
	sc.offset_bottom = -20.0
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	var grid := GridContainer.new()
	sc.add_child(grid)
	grid.name = "PlayerList"
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)

	for i in _ordered.size():
		var ch: Dictionary = _ordered[i]
		var cid := String(ch.id)
		var origin := GameData.find("countries", ch.country_id)
		var card := EditorialUi.FighterCardButton.new()
		card.character_id = cid
		card.fighter_name = String(ch.name)
		card.type_label = TYPE_NAMES.get(ch.type, String(ch.type))
		card.job_label = String(ch.get("job", ""))
		card.accent_color = UiUtil.hex(origin.get("primary_color", "#E11D74"))
		card.flag_tex = EditorialUi.load_tex("res://images/flags/%s.png" % String(ch.country_id))
		card.is_mine = (String(ch.country_id) == GameState.selected_country_id)
		card.custom_minimum_size = Vector2(0, 88)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.set_meta("character_id", cid)
		grid.add_child(card)
		card.pressed.connect(_on_roster_picked.bind(i))
		_roster_cards[cid] = card


func _rotate(step: int) -> void:
	if _carousel.is_empty():
		return
	_center_idx = posmod(_center_idx + step, _carousel.size())
	_sync_carousel(true)


func _on_roster_picked(idx: int) -> void:
	_roster_overlay.visible = false
	_center_idx = idx
	_sync_carousel(true)


func _sync_carousel(animate: bool) -> void:
	var n := _carousel.size()
	if n == 0:
		return
	var ch: Dictionary = _carousel[_center_idx]
	var prev_ch: Dictionary = _carousel[posmod(_center_idx - 1, n)]
	var next_ch: Dictionary = _carousel[posmod(_center_idx + 1, n)]

	_selected_id = String(ch.id)
	_slot_left.set_fighter(prev_ch)
	_slot_center.set_fighter(ch)
	_slot_right.set_fighter(next_ch)

	for cid in _roster_cards:
		(_roster_cards[cid] as EditorialUi.FighterCardButton).is_selected = (cid == _selected_id)

	var origin := GameData.find("countries", ch.country_id)
	_name_flag.texture = EditorialUi.load_tex("res://images/flags/%s.png" % String(ch.country_id))
	_name_main.text = String(ch.name)
	_name_sub.text = "%s · %s" % [String(origin.get("name", "")), TYPE_NAMES.get(ch.type, String(ch.type))]

	var ps := GameData.skill(ch.passive_id)
	var sk := GameData.skill(ch.skill_id)
	var ult := GameData.skill(ch.ultimate_id)
	_skill_bar.text = "특성: %s  |  기본: %s(%d)  |  특수: %s(%d)" % [
		String(ps.name), String(sk.name), int(sk.cost), String(ult.name), int(ult.cost)
	]

	if animate:
		if _anim_tween != null and _anim_tween.is_valid():
			_anim_tween.kill()
		_slot_center.scale = Vector2(0.84, 0.84)
		_slot_center.modulate.a = 0.45
		_anim_tween = create_tween().set_parallel(true)
		_anim_tween.tween_property(_slot_center, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_anim_tween.tween_property(_slot_center, "modulate:a", 1.0, 0.16)


## 국가 대표 선수를 고르고 월드투어로 이동 (국가 선택 통합 + 자동 저장).
func select_player(id: String) -> bool:
	var ch := GameData.character(id)
	if ch.is_empty():
		return false
	GameState.new_run(String(ch.country_id), id)
	GameState.go("world_tour")
	return true
