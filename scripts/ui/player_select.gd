extends Control
## 대표 선수 선택 화면 — 잡지 커버 형식 (images/style-reference.png 영감).
## 선택한 국가의 남/여 대표 선수를 잡지 이슈처럼 전환("탁 들어가고 탁 나오는" 스냅 연출)하며,
## 배경 브러시 스트로크와 엠블럼이 애니메이션으로 진입·호흡한다.
## 우측 상단 "전체 40명" 버튼으로 타 국가 선수 포함 전체 로스터(PlayerList)도 선택 가능하다.

const TYPE_NAMES := {"attack": "공격형", "chain": "연쇄형", "bomb": "폭탄형", "area": "범위형",
		"heal": "회복형", "defense": "방어형", "counter": "반격형", "control": "조작형",
		"disrupt": "방해형", "energy": "에너지형"}
const TYPE_EN := {"attack": "POWER\nSTRIKE\nIMPACT", "chain": "CHAIN\nCOMBO\nRUSH",
		"bomb": "BLAST\nSPARK\nBOOM", "area": "WIDE\nSWEEP\nCLEAR",
		"heal": "VITAL\nRECOVERY\nGRACE", "defense": "IRON\nSHIELD\nGUARD",
		"counter": "MIRROR\nPARRY\nCOUNTER", "control": "TACTIC\nSHIFT\nMASTER",
		"disrupt": "SEAL\nJAMMER\nCHAOS", "energy": "TURBO\nCHARGE\nSURGE"}
const GENDER_NAMES := {"male": "남", "female": "여"}

var _selected_id: String = ""
var _nation_fighters: Array = [] # [male_or_first, female_or_second]
var _active_slot: int = 0
var _ordered: Array = []
var _roster_cards: Dictionary = {}
var _transition_tween: Tween
var _ambient_time: float = 0.0
var _base_title_pos: Vector2
var _base_left_col_pos: Vector2
var _base_hero_pos: Vector2
var _base_skill_pos: Vector2
var _base_right_col_pos: Vector2

# 배경 & 잡지 레이어
var _backdrop: MagazineBackdrop
var _watermark: TextureRect
var _flash_rect: ColorRect
var _cover_root: Control

# 잡지 요소
var _stars_label: Label
var _big_title_label: Label
var _sub_title_label: Label
var _barcode: BarcodeGraphic
var _flag_tex: TextureRect
var _left_col: Control
var _keywords_label: Label
var _motto_label: Label
var _big_vertical_name: Label

var _right_col: Control
var _trait_stack_label: Label
var _spine_label: Label

var _hero_holder: Control
var _hero_frame: HeroPosterFrame
var _hero_portrait: TextureRect
var _hero_fallback_flag: TextureRect
var _hero_fallback_code: Label
var _hero_name_plate: EditorialUi.SlantedPlate
var _hero_name_plate_lbl: Label

var _skill_panel: PanelContainer
var _skill_lines: Label

# 남/여 잡지 전환 탭 & 하단 독
var _tab_buttons: Array = []
var _confirm_btn: EditorialUi.PrimaryCtaButton

# 전체 40명 로스터 서랍 (PlayerList 유지 및 타국 선수 선택용)
var _roster_overlay: Control


## 배경 대각선 브러시 스트로크 + 에디토리얼 그리드 캔버스 (진입 슬래시 & 미세 호흡 애니메이션).
class MagazineBackdrop extends Control:
	var primary_color: Color = EditorialUi.PURPLE_BRIGHT
	var secondary_color: Color = EditorialUi.GOLD_BRIGHT
	var slash_progress: float = 1.0:
		set(v):
			slash_progress = clampf(v, 0.0, 1.2)
			queue_redraw()
	var drift_offset: float = 0.0:
		set(v):
			drift_offset = v
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 4.0 or h <= 4.0:
			return
		# 갤러리 오프화이트 지면
		draw_rect(Rect2(Vector2.ZERO, size), EditorialUi.GALLERY_WHITE, true)

		# 은은한 잡지 그리드 가이드라인
		var grid_col := Color(0.08, 0.09, 0.12, 0.045)
		draw_line(Vector2(w * 0.06, 0), Vector2(w * 0.06, h), grid_col, 1.5)
		draw_line(Vector2(w * 0.94, 0), Vector2(w * 0.94, h), grid_col, 1.5)
		draw_line(Vector2(0, h * 0.24), Vector2(w, h * 0.24), grid_col, 1.5)

		# 진입 슬래시 오프셋 (0.0 = 화면 밖에서 대기, 1.0 = 정위치 착지)
		var p := slash_progress
		var slide_a := (1.0 - p) * (w * 1.15)
		var slide_b := (1.0 - p) * (w * 1.35)
		var d := drift_offset

		# 1) 메인 대각선 브러시 스트로크 (좌하 → 우상 관통)
		var p1 := PackedVector2Array([
			Vector2(-w * 0.12 - slide_a, h * 0.86 + d),
			Vector2(w * 1.08 - slide_a, h * 0.20 + d),
			Vector2(w * 1.18 - slide_a, h * 0.44 + d),
			Vector2(-w * 0.02 - slide_a, h * 1.05 + d),
		])
		draw_colored_polygon(p1, primary_color)

		# 거친 잉크 엣지 느낌의 보조 슬래시 라인
		var p1_thin := PackedVector2Array([
			Vector2(-w * 0.05 - slide_a * 1.1, h * 0.80 + d),
			Vector2(w * 1.05 - slide_a * 1.1, h * 0.16 + d),
			Vector2(w * 1.08 - slide_a * 1.1, h * 0.185 + d),
			Vector2(-w * 0.02 - slide_a * 1.1, h * 0.825 + d),
		])
		draw_colored_polygon(p1_thin, Color(primary_color.r, primary_color.g, primary_color.b, 0.55))

		# 2) 서브 골드 대각선 스트로크 (우상 → 중앙)
		var p2 := PackedVector2Array([
			Vector2(w * 0.34 + slide_b, h * 0.72 - d * 0.8),
			Vector2(w * 1.12 + slide_b, h * 0.08 - d * 0.8),
			Vector2(w * 1.16 + slide_b, h * 0.22 - d * 0.8),
			Vector2(w * 0.44 + slide_b, h * 0.80 - d * 0.8),
		])
		draw_colored_polygon(p2, secondary_color)

		# 3) 대각선 방향 플로팅 스파크 샤드 (style-reference.png 하단 이펙트 감성)
		if p > 0.3:
			var spark_a := clampf((p - 0.3) / 0.7, 0.0, 1.0)
			var sc1 := Color(primary_color.r, primary_color.g, primary_color.b, 0.85 * spark_a)
			var sc2 := Color(secondary_color.r, secondary_color.g, secondary_color.b, 0.90 * spark_a)
			draw_colored_polygon(PackedVector2Array([
				Vector2(w * 0.14, h * 0.76 + d), Vector2(w * 0.21, h * 0.72 + d),
				Vector2(w * 0.22, h * 0.735 + d), Vector2(w * 0.15, h * 0.775 + d),
			]), sc2)
			draw_colored_polygon(PackedVector2Array([
				Vector2(w * 0.82, h * 0.64 - d), Vector2(w * 0.91, h * 0.59 - d),
				Vector2(w * 0.92, h * 0.605 - d), Vector2(w * 0.83, h * 0.655 - d),
			]), sc1)
			draw_colored_polygon(PackedVector2Array([
				Vector2(w * 0.08, h * 0.84 + d), Vector2(w * 0.14, h * 0.81 + d),
				Vector2(w * 0.148, h * 0.822 + d), Vector2(w * 0.088, h * 0.852 + d),
			]), sc1)


## style-reference.png 감성의 잡지 바코드 그래픽.
class BarcodeGraphic extends Control:
	var bar_color: Color = EditorialUi.INK_DARK

	func _draw() -> void:
		var pattern := [3, 1, 2, 1, 4, 2, 1, 3, 1, 2, 2, 1, 3, 1, 4, 1, 2, 1, 3, 2, 1, 2]
		var x := 0.0
		var h := size.y
		for i in pattern.size():
			var bw: float = float(pattern[i]) * 2.2
			if i % 2 == 0:
				draw_rect(Rect2(x, 0, bw, h), bar_color, true)
			x += bw + 1.8
			if x > size.x:
				break


## 캐릭터 히어로 포스터 프레임 (사선 화이트 매트 + 다크 그림자 + 컬러 브래킷).
class HeroPosterFrame extends Control:
	var accent_color: Color = EditorialUi.PURPLE_BRIGHT
	var secondary_color: Color = EditorialUi.GOLD_BRIGHT

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 8.0 or h <= 8.0:
			return
		# 오프셋 딥 차콜 그림자
		var shadow := PackedVector2Array([
			Vector2(18, 12), Vector2(w, 12), Vector2(w - 14, h), Vector2(4, h)
		])
		draw_colored_polygon(shadow, Color(0.08, 0.09, 0.13, 0.85))

		# 메인 사선 포스터 카드
		var body := PackedVector2Array([
			Vector2(14, 0), Vector2(w - 6, 0), Vector2(w - 20, h - 10), Vector2(0, h - 10)
		])
		draw_colored_polygon(body, EditorialUi.CHARCOAL)

		var outline := body.duplicate()
		outline.append(body[0])
		draw_polyline(outline, secondary_color, 3.5, true)

		# 좌측 상단 액센트 코너 컷
		draw_colored_polygon(PackedVector2Array([
			Vector2(14, 0), Vector2(74, 0), Vector2(64, 10), Vector2(22, 10), Vector2(14, 56), Vector2(6, 56)
		]), accent_color)


## 잡지 이슈 전환 탭 (MALE 01 / FEMALE 02).
class MagazineTabButton extends Button:
	var issue_num: String = "01"
	var gender_tag: String = "MALE"
	var fighter_name: String = ""
	var accent_color: Color = EditorialUi.PURPLE_BRIGHT
	var is_active: bool = false:
		set(v):
			if is_active != v:
				is_active = v
				_sync_colors()
				queue_redraw()

	var _top_lbl: Label
	var _name_lbl: Label

	func _ready() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		text = ""
		var empty := StyleBoxEmpty.new()
		add_theme_stylebox_override("normal", empty)
		add_theme_stylebox_override("hover", empty)
		add_theme_stylebox_override("pressed", empty)
		add_theme_stylebox_override("focus", empty)

		_top_lbl = Label.new()
		add_child(_top_lbl)
		_top_lbl.text = "ISSUE %s · %s" % [issue_num, gender_tag]
		_top_lbl.anchor_right = 1.0
		_top_lbl.offset_left = 24.0
		_top_lbl.offset_top = 8.0
		_top_lbl.offset_right = -16.0
		_top_lbl.offset_bottom = 28.0
		_top_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_top_lbl.add_theme_font_size_override("font_size", 13)

		_name_lbl = Label.new()
		add_child(_name_lbl)
		_name_lbl.text = fighter_name
		_name_lbl.anchor_right = 1.0
		_name_lbl.anchor_bottom = 1.0
		_name_lbl.offset_left = 24.0
		_name_lbl.offset_top = 26.0
		_name_lbl.offset_right = -16.0
		_name_lbl.offset_bottom = -6.0
		_name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_name_lbl.clip_text = true
		_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_name_lbl.add_theme_font_size_override("font_size", 22)

		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		_sync_colors()

	func _sync_colors() -> void:
		if _top_lbl == null or _name_lbl == null:
			return
		if is_active:
			_top_lbl.add_theme_color_override("font_color", EditorialUi.GOLD_BRIGHT)
			_name_lbl.add_theme_color_override("font_color", Color.WHITE)
		else:
			_top_lbl.add_theme_color_override("font_color", EditorialUi.MUTED_INK)
			_name_lbl.add_theme_color_override("font_color", EditorialUi.INK_DARK)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 8.0 or h <= 8.0:
			return
		var sk := 12.0
		var poly := PackedVector2Array([
			Vector2(sk, 0), Vector2(w, 0), Vector2(w - sk, h), Vector2(0, h)
		])
		var bg := EditorialUi.CHARCOAL if is_active else EditorialUi.CARD_WHITE
		if not is_active and is_hovered():
			bg = Color.WHITE
		draw_colored_polygon(poly, bg)

		# 좌측 액센트 바
		var bar := PackedVector2Array([
			Vector2(sk, 0), Vector2(sk + 10.0, 0), Vector2(10.0, h), Vector2(0, h)
		])
		draw_colored_polygon(bar, EditorialUi.GOLD_BRIGHT if is_active else accent_color)

		var outline := poly.duplicate()
		outline.append(poly[0])
		draw_polyline(outline, EditorialUi.GOLD_BRIGHT if is_active else Color(0.08, 0.09, 0.12, 0.25), 3.0 if is_active else 1.5, true)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ordered = _ordered_characters()
	_nation_fighters = _pick_nation_pair()

	# 1) 애니메이션 배경 레이어
	_backdrop = MagazineBackdrop.new()
	add_child(_backdrop)
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# 거대 워터마크 엠블럼 (배경 호흡 연출)
	_watermark = TextureRect.new()
	add_child(_watermark)
	_watermark.texture = EditorialUi.load_tex("res://images/ui/country_select/emblem_watermark.png")
	_watermark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_watermark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_watermark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_watermark.anchor_left = 0.28
	_watermark.anchor_top = 0.08
	_watermark.anchor_right = 0.98
	_watermark.anchor_bottom = 0.56
	_watermark.modulate = Color(1, 1, 1, 0.36)

	# 2) 잡지 커버 콘텐츠 레이어 (넓은 화면에서도 720px 기준 구도가 정중앙에 균형 있게 배치)
	_cover_root = Control.new()
	add_child(_cover_root)
	_cover_root.anchor_left = 0.5
	_cover_root.anchor_right = 0.5
	_cover_root.anchor_top = 0.0
	_cover_root.anchor_bottom = 1.0
	_cover_root.offset_left = -360.0
	_cover_root.offset_right = 360.0
	_cover_root.offset_top = 0.0
	_cover_root.offset_bottom = 0.0
	_cover_root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_build_magazine_cover()
	_build_top_bar()
	_build_bottom_controls()

	# 전환 순간의 스냅 플래시 레이어
	_flash_rect = ColorRect.new()
	add_child(_flash_rect)
	_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash_rect.color = Color(1, 1, 1, 0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# 3) 전체 40명 로스터 서랍 (기본 숨김, PlayerList 테스트 계약 100% 유지)
	_build_full_roster_drawer()

	# 기본 기준 위치 기록
	_base_title_pos = _big_title_label.position
	_base_left_col_pos = _left_col.position
	_base_hero_pos = _hero_holder.position
	_base_skill_pos = _skill_panel.position
	_base_right_col_pos = _right_col.position

	# 첫 캐릭터 적용 + 입장 애니메이션 실행
	if not _nation_fighters.is_empty():
		_apply_fighter_data(String(_nation_fighters[0].id))
		_play_enter_animation()

	GameState.notify_scene("player_select")


func _process(delta: float) -> void:
	_ambient_time += delta
	if _backdrop != null:
		_backdrop.drift_offset = sin(_ambient_time * 1.45) * 10.0
	if _watermark != null:
		_watermark.modulate.a = 0.30 + sin(_ambient_time * 1.1) * 0.06


## 계정 국가 출신 선수를 맨 앞에, 나머지는 데이터 순서대로.
func _ordered_characters() -> Array:
	var mine := []
	var rest := []
	for ch in GameData.list("characters"):
		(mine if ch.country_id == GameState.selected_country_id else rest).append(ch)
	return mine + rest


## 현재 선택 국가의 남/여 2인 대표 선수를 반환 (남자 01, 여자 02 순서).
func _pick_nation_pair() -> Array:
	var cid := GameState.selected_country_id
	if cid.is_empty():
		cid = "kr"
	var male: Dictionary = {}
	var female: Dictionary = {}
	var others: Array = []
	for ch in GameData.list("characters"):
		if String(ch.country_id) == cid:
			if String(ch.get("gender", "")) == "male" and male.is_empty():
				male = ch
			elif String(ch.get("gender", "")) == "female" and female.is_empty():
				female = ch
			else:
				others.append(ch)
	var out: Array = []
	if not male.is_empty():
		out.append(male)
	if not female.is_empty():
		out.append(female)
	for o in others:
		if out.size() < 2:
			out.append(o)
	if out.is_empty() and not _ordered.is_empty():
		out.append(_ordered[0])
	return out


func _build_top_bar() -> void:
	var acct := GameData.find("countries", GameState.selected_country_id)
	var top_tag := EditorialUi.SlantedPlate.new()
	add_child(top_tag)
	top_tag.fill_color = EditorialUi.CHARCOAL
	top_tag.accent_color = EditorialUi.GOLD_BRIGHT
	top_tag.skew_x = 10.0
	top_tag.accent_width = 8.0
	top_tag.position = Vector2(18, 18)
	top_tag.size = Vector2(360, 42)
	top_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var top_lbl := Label.new()
	top_tag.add_child(top_lbl)
	top_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top_lbl.offset_left = 20.0
	top_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_lbl.text = "WORLD MATCH · %s %s" % [acct.get("flag_text", "KR"), acct.get("name", "대한민국")]
	top_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_lbl.add_theme_font_size_override("font_size", 17)
	top_lbl.add_theme_color_override("font_color", Color.WHITE)

	# 우측 상단 "전체 40명" 로스터 열기 버튼
	var all_btn := EditorialUi.SecondaryActionButton.new()
	all_btn.text = "전체 40명"
	add_child(all_btn)
	all_btn.anchor_left = 1.0
	all_btn.anchor_right = 1.0
	all_btn.offset_left = -162.0
	all_btn.offset_top = 18.0
	all_btn.offset_right = -18.0
	all_btn.offset_bottom = 60.0
	all_btn.pressed.connect(func(): _roster_overlay.visible = true)


func _build_magazine_cover() -> void:
	# 상단 별 장식 + 초대형 잡지 타이틀 (style-reference.png "RUMI" 감성)
	_stars_label = Label.new()
	_cover_root.add_child(_stars_label)
	_stars_label.text = "✦   ✦   ✦"
	_stars_label.position = Vector2(28, 72)
	_stars_label.size = Vector2(260, 26)
	_stars_label.add_theme_font_size_override("font_size", 18)
	_stars_label.add_theme_color_override("font_color", EditorialUi.PURPLE_BRIGHT)

	_big_title_label = Label.new()
	_cover_root.add_child(_big_title_label)
	_big_title_label.position = Vector2(24, 92)
	_big_title_label.size = Vector2(460, 82)
	_big_title_label.add_theme_font_size_override("font_size", 62)
	_big_title_label.add_theme_color_override("font_color", EditorialUi.PURPLE)

	# 좌측 에디토리얼 컬럼 (서브타이틀 + 바코드 + 국기 + 키워드 스택 + 좌우명 + 대형 세로 한글명)
	_left_col = Control.new()
	_cover_root.add_child(_left_col)
	_left_col.position = Vector2(28, 178)
	_left_col.size = Vector2(250, 620)
	_left_col.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_sub_title_label = Label.new()
	_left_col.add_child(_sub_title_label)
	_sub_title_label.position = Vector2(0, 0)
	_sub_title_label.size = Vector2(250, 46)
	_sub_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_title_label.add_theme_font_size_override("font_size", 18)
	_sub_title_label.add_theme_color_override("font_color", EditorialUi.INK_DARK)

	_barcode = BarcodeGraphic.new()
	_left_col.add_child(_barcode)
	_barcode.position = Vector2(0, 50)
	_barcode.size = Vector2(146, 22)

	var flag_box := PanelContainer.new()
	_left_col.add_child(flag_box)
	flag_box.position = Vector2(0, 88)
	flag_box.size = Vector2(104, 68)
	var fsb := EditorialUi.make_flat_style(Color.WHITE, EditorialUi.CHARCOAL, 3, 4)
	fsb.content_margin_left = 3
	fsb.content_margin_top = 3
	fsb.content_margin_right = 3
	fsb.content_margin_bottom = 3
	flag_box.add_theme_stylebox_override("panel", fsb)

	_flag_tex = TextureRect.new()
	flag_box.add_child(_flag_tex)
	_flag_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_flag_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

	_keywords_label = Label.new()
	_left_col.add_child(_keywords_label)
	_keywords_label.position = Vector2(0, 174)
	_keywords_label.size = Vector2(230, 108)
	_keywords_label.add_theme_font_size_override("font_size", 24)
	_keywords_label.add_theme_color_override("font_color", EditorialUi.PURPLE)

	_motto_label = Label.new()
	_left_col.add_child(_motto_label)
	_motto_label.position = Vector2(0, 290)
	_motto_label.size = Vector2(170, 82)
	_motto_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_motto_label.add_theme_font_size_override("font_size", 16)
	_motto_label.add_theme_color_override("font_color", EditorialUi.INK_DARK)

	_big_vertical_name = Label.new()
	_left_col.add_child(_big_vertical_name)
	_big_vertical_name.position = Vector2(-4, 376)
	_big_vertical_name.size = Vector2(180, 230)
	_big_vertical_name.add_theme_font_size_override("font_size", 58)
	_big_vertical_name.add_theme_color_override("font_color", Color(0.43, 0.16, 0.85, 0.92))

	# 우측 상단 에디토리얼 컬럼 (왕관 엠블럼 + 3줄 특성 + 우측 세로 스파인)
	_right_col = Control.new()
	_cover_root.add_child(_right_col)
	_right_col.position = Vector2(540, 74)
	_right_col.size = Vector2(162, 540)
	_right_col.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var crown := Label.new()
	_right_col.add_child(crown)
	crown.text = "♛"
	crown.position = Vector2(0, 0)
	crown.size = Vector2(150, 32)
	crown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	crown.add_theme_font_size_override("font_size", 26)
	crown.add_theme_color_override("font_color", EditorialUi.PURPLE_BRIGHT)

	_trait_stack_label = Label.new()
	_right_col.add_child(_trait_stack_label)
	_trait_stack_label.position = Vector2(0, 34)
	_trait_stack_label.size = Vector2(150, 96)
	_trait_stack_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_trait_stack_label.add_theme_font_size_override("font_size", 17)
	_trait_stack_label.add_theme_color_override("font_color", EditorialUi.INK_DARK)

	_spine_label = Label.new()
	_right_col.add_child(_spine_label)
	_spine_label.position = Vector2(126, 200)
	_spine_label.size = Vector2(260, 28)
	_spine_label.rotation_degrees = 90.0
	_spine_label.add_theme_font_size_override("font_size", 16)
	_spine_label.add_theme_color_override("font_color", EditorialUi.INK_DARK)

	# 중앙~우측 로우 앵글 히어로 캐릭터 (머리 위 한 머리 분량의 시원한 여백 확보 + 하단 스킬 바 뒤로 자연스럽게 연결)
	_hero_holder = Control.new()
	_cover_root.add_child(_hero_holder)
	_hero_holder.position = Vector2(142, 162)
	_hero_holder.size = Vector2(560, 810)
	_hero_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_hero_frame = HeroPosterFrame.new()
	_hero_holder.add_child(_hero_frame)
	_hero_frame.position = Vector2(146, 184)
	_hero_frame.size = Vector2(414, 494)
	_hero_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_hero_portrait = TextureRect.new()
	_hero_holder.add_child(_hero_portrait)
	_hero_portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hero_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hero_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# 전용 일러스트가 아직 없는 국가 선수용 잡지 엠블럼 폴백
	_hero_fallback_flag = TextureRect.new()
	_hero_frame.add_child(_hero_fallback_flag)
	_hero_fallback_flag.position = Vector2(88, 108)
	_hero_fallback_flag.size = Vector2(230, 154)
	_hero_fallback_flag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_fallback_flag.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hero_fallback_flag.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_hero_fallback_code = Label.new()
	_hero_frame.add_child(_hero_fallback_code)
	_hero_fallback_code.position = Vector2(24, 276)
	_hero_fallback_code.size = Vector2(360, 110)
	_hero_fallback_code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hero_fallback_code.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hero_fallback_code.add_theme_font_size_override("font_size", 42)
	_hero_fallback_code.add_theme_color_override("font_color", EditorialUi.GOLD_BRIGHT)

	# 엠블럼 폴백용 이름표 (전신 히어로 일러스트 표시 시에는 소품을 가리지 않도록 숨김)
	_hero_name_plate = EditorialUi.SlantedPlate.new()
	_hero_frame.add_child(_hero_name_plate)
	_hero_name_plate.fill_color = EditorialUi.GOLD_BRIGHT
	_hero_name_plate.accent_color = EditorialUi.CHARCOAL
	_hero_name_plate.skew_x = 12.0
	_hero_name_plate.accent_width = 10.0
	_hero_name_plate.position = Vector2(14, 430)
	_hero_name_plate.size = Vector2(382, 46)

	_hero_name_plate_lbl = Label.new()
	_hero_name_plate.add_child(_hero_name_plate_lbl)
	_hero_name_plate_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hero_name_plate_lbl.offset_left = 22.0
	_hero_name_plate_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hero_name_plate_lbl.add_theme_font_size_override("font_size", 21)
	_hero_name_plate_lbl.add_theme_color_override("font_color", EditorialUi.INK_DARK)

	# 하단 스킬 요약 스트립 (잡지 하단 반투명 캡션 박스)
	_skill_panel = PanelContainer.new()
	_cover_root.add_child(_skill_panel)
	_skill_panel.position = Vector2(22, 886)
	_skill_panel.size = Vector2(676, 110)
	_skill_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sp_sb := EditorialUi.make_flat_style(Color(0.08, 0.09, 0.13, 0.90), EditorialUi.GOLD_BRIGHT, 2, 4)
	sp_sb.content_margin_left = 16
	sp_sb.content_margin_top = 10
	sp_sb.content_margin_right = 16
	sp_sb.content_margin_bottom = 10
	_skill_panel.add_theme_stylebox_override("panel", sp_sb)

	_skill_lines = Label.new()
	_skill_panel.add_child(_skill_lines)
	_skill_lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skill_lines.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_skill_lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_skill_lines.clip_text = true
	_skill_lines.add_theme_font_size_override("font_size", 16)
	_skill_lines.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98))


func _build_bottom_controls() -> void:
	# 1) 남/여 잡지 이슈 전환 탭 영역
	var tab_row := HBoxContainer.new()
	add_child(tab_row)
	tab_row.anchor_left = 0.0
	tab_row.anchor_top = 1.0
	tab_row.anchor_right = 1.0
	tab_row.anchor_bottom = 1.0
	tab_row.offset_left = 22.0
	tab_row.offset_top = -258.0
	tab_row.offset_right = -22.0
	tab_row.offset_bottom = -182.0
	tab_row.add_theme_constant_override("separation", 14)

	_tab_buttons.clear()
	for i in _nation_fighters.size():
		var ch: Dictionary = _nation_fighters[i]
		var origin := GameData.find("countries", ch.country_id)
		var g_en := "MALE · 남" if String(ch.get("gender", "")) == "male" else "FEMALE · 여"
		var tb := MagazineTabButton.new()
		tb.issue_num = "0%d" % (i + 1)
		tb.gender_tag = g_en
		tb.fighter_name = String(ch.name)
		tb.accent_color = UiUtil.hex(origin.get("primary_color", "#6D28D9"))
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tab_row.add_child(tb)
		tb.pressed.connect(_on_gender_tab_pressed.bind(i))
		_tab_buttons.append(tb)

	# 2) 최하단 딥 차콜 확정 독
	var dock := Control.new()
	add_child(dock)
	dock.anchor_left = 0.0
	dock.anchor_top = 1.0
	dock.anchor_right = 1.0
	dock.anchor_bottom = 1.0
	dock.offset_top = -152.0
	dock.offset_bottom = 0.0

	var dock_bg := ColorRect.new()
	dock.add_child(dock_bg)
	dock_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dock_bg.color = EditorialUi.CHARCOAL_DEEP
	dock_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var back := EditorialUi.SecondaryActionButton.new()
	back.text = "← 국가"
	dock.add_child(back)
	back.anchor_top = 0.5
	back.anchor_bottom = 0.5
	back.offset_left = 22.0
	back.offset_top = -38.0
	back.offset_right = 178.0
	back.offset_bottom = 38.0
	back.pressed.connect(GameState.go.bind("country_select"))

	_confirm_btn = EditorialUi.PrimaryCtaButton.new()
	dock.add_child(_confirm_btn)
	_confirm_btn.name = "ConfirmFighterButton"
	_confirm_btn.anchor_left = 0.0
	_confirm_btn.anchor_top = 0.5
	_confirm_btn.anchor_right = 1.0
	_confirm_btn.anchor_bottom = 0.5
	_confirm_btn.offset_left = 192.0
	_confirm_btn.offset_top = -38.0
	_confirm_btn.offset_right = -22.0
	_confirm_btn.offset_bottom = 38.0
	_confirm_btn.pressed.connect(_on_confirm_pressed)


func _build_full_roster_drawer() -> void:
	_roster_overlay = Control.new()
	add_child(_roster_overlay)
	_roster_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_roster_overlay.visible = false

	var dim := ColorRect.new()
	_roster_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.06, 0.09, 0.82)

	var frame := EditorialUi.StageFrame.new()
	_roster_overlay.add_child(frame)
	frame.anchor_left = 0.03
	frame.anchor_top = 0.06
	frame.anchor_right = 0.97
	frame.anchor_bottom = 0.94

	var title := Label.new()
	frame.add_child(title)
	title.text = "ALL FIGHTERS · 전체 40명 로스터"
	title.position = Vector2(26, 20)
	title.size = Vector2(460, 40)
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", EditorialUi.GOLD_BRIGHT)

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

	for ch in _ordered:
		var cid := String(ch.id)
		var origin := GameData.find("countries", ch.country_id)
		var card := EditorialUi.FighterCardButton.new()
		card.character_id = cid
		card.fighter_name = String(ch.name)
		card.type_label = TYPE_NAMES.get(ch.type, String(ch.type))
		card.job_label = String(ch.get("job", ""))
		card.accent_color = UiUtil.hex(origin.get("primary_color", "#6D28D9"))
		card.flag_tex = EditorialUi.load_tex("res://images/flags/%s.png" % String(ch.country_id))
		card.is_mine = (String(ch.country_id) == GameState.selected_country_id)
		card.custom_minimum_size = Vector2(0, 88)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.set_meta("character_id", cid)
		grid.add_child(card)
		card.pressed.connect(_on_roster_card_pressed.bind(cid))
		_roster_cards[cid] = card


func _on_gender_tab_pressed(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= _nation_fighters.size():
		return
	var target_id := String(_nation_fighters[slot_idx].id)
	if target_id == _selected_id:
		return
	var dir := 1 if slot_idx > _active_slot else -1
	_active_slot = slot_idx
	_transition_to_fighter(target_id, dir)


func _on_roster_card_pressed(cid: String) -> void:
	_roster_overlay.visible = false
	if cid == _selected_id:
		return
	for i in _nation_fighters.size():
		if String(_nation_fighters[i].id) == cid:
			_active_slot = i
			break
	_transition_to_fighter(cid, 1)


func _on_confirm_pressed() -> void:
	if not _selected_id.is_empty():
		select_player(_selected_id)


func _apply_fighter_data(id: String) -> void:
	var ch := GameData.character(id)
	if ch.is_empty():
		return
	_selected_id = id

	for i in _tab_buttons.size():
		var tb: MagazineTabButton = _tab_buttons[i]
		tb.is_active = (i < _nation_fighters.size() and String(_nation_fighters[i].id) == id)
	for cid in _roster_cards:
		var card: EditorialUi.FighterCardButton = _roster_cards[cid]
		card.is_selected = (cid == id)

	var origin := GameData.find("countries", ch.country_id)
	var is_kr := (String(ch.country_id) == "kr")
	var accent := EditorialUi.PURPLE_BRIGHT if is_kr else UiUtil.hex(origin.get("primary_color", "#6D28D9"))
	var issue_no := "01" if String(ch.get("gender", "")) == "male" else "02"

	_backdrop.primary_color = accent
	_backdrop.secondary_color = EditorialUi.GOLD_BRIGHT
	_backdrop.queue_redraw()

	_stars_label.add_theme_color_override("font_color", accent)
	_big_title_label.text = String(ch.id).to_upper()
	_big_title_label.add_theme_color_override("font_color", accent)

	var g_txt: String = GENDER_NAMES.get(ch.get("gender", ""), "")
	_sub_title_label.text = "%s · %s (%s)" % [String(origin.get("name", "")), String(ch.get("job", "")), g_txt]
	_flag_tex.texture = EditorialUi.load_tex("res://images/flags/%s.png" % String(ch.country_id))

	_keywords_label.text = TYPE_EN.get(ch.type, "FIGHT\nMATCH\nCLASH")
	_keywords_label.add_theme_color_override("font_color", accent)
	var motto := str(ch.get("motto", "")).strip_edges()
	_motto_label.text = "\"%s\"" % motto if not motto.is_empty() else ""

	# 좌측 하단 대형 세로 한글 이름 (style-reference.png "루미" 감성 — 마지막 2글자 임팩트)
	var parts := String(ch.name).split(" ", false)
	var short_name := parts[parts.size() - 1] if parts.size() >= 2 else String(ch.name)
	if short_name == "이모":
		short_name = parts[0]
	var v_chars: PackedStringArray = []
	for idx in mini(short_name.length(), 3):
		v_chars.append(short_name.substr(idx, 1))
	_big_vertical_name.text = "\n".join(v_chars)
	_big_vertical_name.add_theme_color_override("font_color", Color(accent.r, accent.g, accent.b, 0.92))

	_trait_stack_label.text = "%s\nHP %d\nISSUE %s" % [
		TYPE_NAMES.get(ch.type, String(ch.type)),
		int(ch.max_hp),
		issue_no,
	]
	_spine_label.text = "WORLD MATCH · %s - %s" % [String(origin.get("flag_text", "KR")), issue_no]

	# 히어로 전신 캐릭터 또는 엠블럼 폴백
	_hero_frame.accent_color = accent
	_hero_frame.queue_redraw()
	var portrait := EditorialUi.load_tex("res://images/ui/fighters/%s.png" % id)
	if portrait != null:
		_hero_portrait.texture = portrait
		_hero_portrait.visible = true
		_hero_frame.visible = false
	else:
		_hero_portrait.visible = false
		_hero_frame.visible = true
		_hero_fallback_flag.texture = EditorialUi.load_tex("res://images/flags/%s.png" % String(ch.country_id))
		_hero_fallback_code.text = "%s\n%s" % [String(ch.name), TYPE_NAMES.get(ch.type, String(ch.type))]

	_hero_name_plate_lbl.text = "%s  ·  %s" % [String(ch.name), TYPE_NAMES.get(ch.type, String(ch.type))]

	var lines: Array[String] = []
	var labels := {"passive_id": "패시브", "skill_id": "스킬", "ultimate_id": "필살기"}
	for key in ["passive_id", "skill_id", "ultimate_id"]:
		var sk := GameData.skill(ch[key])
		var tag: String = labels[key]
		var cost := "" if sk.kind == "passive" else " (에너지 %d / 쿨 %d)" % [int(sk.cost), int(sk.cooldown)]
		lines.append("[%s] %s%s — %s" % [tag, String(sk.name), cost, String(sk.description)])
	_skill_lines.text = "\n".join(lines)

	_confirm_btn.set_cta_text("%s 출전 확정  →" % String(ch.name))


## 첫 진입 시 배경 브러시 스트로크와 잡지 요소가 힘차게 슬래시 인.
func _play_enter_animation() -> void:
	if _transition_tween != null and _transition_tween.is_valid():
		_transition_tween.kill()

	_backdrop.slash_progress = 0.0
	_watermark.modulate.a = 0.0
	_big_title_label.position = _base_title_pos + Vector2(-90, 0)
	_big_title_label.modulate.a = 0.0
	_left_col.position = _base_left_col_pos + Vector2(-80, 0)
	_left_col.modulate.a = 0.0
	_hero_holder.position = _base_hero_pos + Vector2(120, -24)
	_hero_holder.modulate.a = 0.0
	_right_col.position = _base_right_col_pos + Vector2(60, 0)
	_right_col.modulate.a = 0.0
	_skill_panel.position = _base_skill_pos + Vector2(0, 48)
	_skill_panel.modulate.a = 0.0

	_transition_tween = create_tween().set_parallel(true)
	_transition_tween.tween_property(_backdrop, "slash_progress", 1.0, 0.34).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_transition_tween.tween_property(_watermark, "modulate:a", 0.36, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_transition_tween.tween_property(_big_title_label, "position", _base_title_pos, 0.28).set_delay(0.04).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_transition_tween.tween_property(_big_title_label, "modulate:a", 1.0, 0.18).set_delay(0.04)
	_transition_tween.tween_property(_left_col, "position", _base_left_col_pos, 0.30).set_delay(0.08).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_transition_tween.tween_property(_left_col, "modulate:a", 1.0, 0.20).set_delay(0.08)
	_transition_tween.tween_property(_hero_holder, "position", _base_hero_pos, 0.32).set_delay(0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_transition_tween.tween_property(_hero_holder, "modulate:a", 1.0, 0.20).set_delay(0.05)
	_transition_tween.tween_property(_right_col, "position", _base_right_col_pos, 0.26).set_delay(0.10).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_transition_tween.tween_property(_right_col, "modulate:a", 1.0, 0.18).set_delay(0.10)
	_transition_tween.tween_property(_skill_panel, "position", _base_skill_pos, 0.28).set_delay(0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_transition_tween.tween_property(_skill_panel, "modulate:a", 1.0, 0.20).set_delay(0.12)


## 남/여 전환 시 잡지 커버가 "탁 들어가고 탁 나오는" 스냅 아웃 → 스냅 인 연출.
func _transition_to_fighter(target_id: String, dir: int) -> void:
	if _transition_tween != null and _transition_tween.is_valid():
		_transition_tween.kill()

	var exit_x := -150.0 * float(dir)
	var enter_x := 170.0 * float(dir)

	# 1단계: 스냅 아웃 (0.13초 빠르게 탁 들어감 — 전체 병렬)
	var out_t := create_tween().set_parallel(true)
	_transition_tween = out_t
	out_t.tween_property(_backdrop, "slash_progress", 0.15, 0.13).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	out_t.tween_property(_hero_holder, "position:x", _base_hero_pos.x + exit_x, 0.13).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	out_t.tween_property(_hero_holder, "modulate:a", 0.0, 0.11)
	out_t.tween_property(_big_title_label, "position:x", _base_title_pos.x + exit_x * 0.7, 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	out_t.tween_property(_big_title_label, "modulate:a", 0.0, 0.10)
	out_t.tween_property(_left_col, "position:x", _base_left_col_pos.x + exit_x * 0.6, 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	out_t.tween_property(_left_col, "modulate:a", 0.0, 0.10)
	out_t.tween_property(_skill_panel, "modulate:a", 0.0, 0.10)

	# 2~3단계: 아웃 완료 즉시 데이터 교체 + 화이트 플래시 + 스냅 인 (0.26초 찰지게 탁 튀어나옴)
	out_t.finished.connect(func():
		_apply_fighter_data(target_id)
		_hero_holder.position = _base_hero_pos + Vector2(enter_x, -16.0)
		_big_title_label.position = _base_title_pos + Vector2(enter_x * 0.65, 0.0)
		_left_col.position = _base_left_col_pos + Vector2(enter_x * 0.55, 0.0)
		_skill_panel.position = _base_skill_pos + Vector2(0.0, 26.0)
		_flash_rect.color = Color(1, 1, 1, 0.28)

		var in_t := create_tween().set_parallel(true)
		_transition_tween = in_t
		in_t.tween_property(_flash_rect, "color:a", 0.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		in_t.tween_property(_backdrop, "slash_progress", 1.0, 0.26).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		in_t.tween_property(_hero_holder, "position", _base_hero_pos, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		in_t.tween_property(_hero_holder, "modulate:a", 1.0, 0.16)
		in_t.tween_property(_big_title_label, "position", _base_title_pos, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		in_t.tween_property(_big_title_label, "modulate:a", 1.0, 0.15)
		in_t.tween_property(_left_col, "position", _base_left_col_pos, 0.26).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		in_t.tween_property(_left_col, "modulate:a", 1.0, 0.16)
		in_t.tween_property(_skill_panel, "position", _base_skill_pos, 0.24).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		in_t.tween_property(_skill_panel, "modulate:a", 1.0, 0.18)
	)


## 선수를 고르고 월드투어로 이동.
func select_player(id: String) -> bool:
	if GameData.character(id).is_empty():
		return false
	GameState.selected_character_id = id
	GameState.go("world_tour")
	return true
