extends Control
## 전투 화면 (Concept A-v2 — 에디토리얼 스트리트 포스터 × 스테이지 중심 세로 롱 UI).
## 규칙/피해/자원 계산은 하지 않고 Battle 엔진 결과 이벤트를 재생·표시만 한다.
## 내 쪽 = 엔진 actor 0, 상대(AI) = actor 1.

signal battle_finished(winner: int)  # 0 플레이어, 1 상대, -1 무승부

const PLAYER := 0
const OPPONENT := 1
const AI_DELAY := 0.6
const TYPE_NAMES := preload("res://scripts/ui/player_select.gd").TYPE_NAMES
const MESSAGES := {
	"not_enough_energy": "에너지가 부족합니다",
	"cooldown": "쿨다운 중입니다",
	"skill_already_used": "이번 턴에 이미 스킬을 썼습니다",
	"invalid_swap": "교환할 수 없는 수입니다",
	"not_your_turn": "상대 턴입니다",
	"invalid_target": "대상이 올바르지 않습니다",
	"skill_sealed": "봉인된 스킬입니다",
}
const SLOT_NAMES := {"skill": "스킬", "ultimate": "필살기"}

var _battle: Battle
var _ai: AiPlayer
var _stage: Dictionary
var _fast := false
var _locked := false
var _over := false
var _targeting_slot := ""
var _stage_root: Control
var _view: BoardView
var _hud: Array = [{}, {}]
var _round_crest_num: Label
var _turn_label: Label
var _round_pill_label: Label
var _msg_label: Label
var _combo_label: Label
var _energy_fill: ColorRect
var _energy_text: Label
var _fury_fill: ColorRect
var _fury_text: Label
var _gauge_w := 0.0
var _skill_buttons := {}
var _popup_count := 0


## 상단 캐릭터 대치 영역의 대각선 보라/골드 브러시 배경.
class ArenaStripBg extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 4.0 or h <= 4.0:
			return
		draw_rect(Rect2(Vector2.ZERO, size), EditorialUi.GALLERY_WHITE, true)
		# 중앙 대각선 보라 브러시 슬래시
		draw_colored_polygon(PackedVector2Array([
			Vector2(w * 0.14, h),
			Vector2(w * 0.72, 0.0),
			Vector2(w * 0.84, 0.0),
			Vector2(w * 0.30, h),
		]), EditorialUi.PURPLE_BRIGHT)
		# 우측 대각선 골드 브러시 슬래시
		draw_colored_polygon(PackedVector2Array([
			Vector2(w * 0.68, h),
			Vector2(w * 0.94, 0.0),
			Vector2(w, 0.0),
			Vector2(w, h * 0.60),
			Vector2(w * 0.84, h),
		]), EditorialUi.GOLD_BRIGHT)


## 중앙 ROUND 다이아몬드 크레스트.
class RoundCrest extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var pts := PackedVector2Array([
			Vector2(6, 0), Vector2(w - 6, 0), Vector2(w, h * 0.68),
			Vector2(w * 0.5, h), Vector2(0, h * 0.68),
		])
		draw_colored_polygon(pts, EditorialUi.CHARCOAL)
		var line := pts.duplicate()
		line.append(pts[0])
		draw_polyline(line, EditorialUi.GOLD_BRIGHT, 3.0, true)


## 하단 사선 스킬 버튼 (일반 스킬 = 다크 잉크 / 필살기 = 화이트+골드).
class SkillActionButton extends Button:
	var is_ultimate := false
	var is_ready := false:
		set(v):
			if is_ready != v:
				is_ready = v
				queue_redraw()
	var _tag_lbl: Label
	var _name_lbl: Label
	var _cost_lbl: Label

	func _ready() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		text = ""
		var empty := StyleBoxEmpty.new()
		add_theme_stylebox_override("normal", empty)
		add_theme_stylebox_override("hover", empty)
		add_theme_stylebox_override("pressed", empty)
		add_theme_stylebox_override("focus", empty)

		_tag_lbl = Label.new()
		add_child(_tag_lbl)
		_tag_lbl.text = "ULTIMATE · 필살기" if is_ultimate else "NORMAL SKILL · 일반"
		_tag_lbl.position = Vector2(22, 8)
		_tag_lbl.size = Vector2(210, 20)
		_tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tag_lbl.add_theme_font_size_override("font_size", 12)
		_tag_lbl.add_theme_color_override("font_color", EditorialUi.MUTED_INK if is_ultimate else Color(0.72, 0.75, 0.84))

		_name_lbl = Label.new()
		add_child(_name_lbl)
		_name_lbl.position = Vector2(22, 26)
		_name_lbl.size = Vector2(220, 34)
		_name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_name_lbl.clip_text = true
		_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_name_lbl.add_theme_font_size_override("font_size", 21)
		_name_lbl.add_theme_color_override("font_color", EditorialUi.INK_DARK if is_ultimate else Color.WHITE)

		_cost_lbl = Label.new()
		add_child(_cost_lbl)
		_cost_lbl.anchor_left = 1.0
		_cost_lbl.anchor_right = 1.0
		_cost_lbl.anchor_bottom = 1.0
		_cost_lbl.offset_left = -96.0
		_cost_lbl.offset_right = -18.0
		_cost_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_cost_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_cost_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cost_lbl.add_theme_font_size_override("font_size", 22)
		_cost_lbl.add_theme_color_override("font_color", EditorialUi.INK_DARK if is_ultimate else EditorialUi.GOLD_BRIGHT)

		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func set_skill_info(skill_name: String, cost_text: String, status_tag: String) -> void:
		if _name_lbl:
			_name_lbl.text = skill_name
		if _cost_lbl:
			_cost_lbl.text = cost_text
		if _tag_lbl:
			var base := "ULTIMATE · 필살기" if is_ultimate else "NORMAL SKILL · 일반"
			_tag_lbl.text = base if status_tag.is_empty() else "%s  [%s]" % [base, status_tag]

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 8.0 or h <= 8.0:
			return
		var sk := 14.0
		var poly := PackedVector2Array([
			Vector2(sk, 2), Vector2(w - 2, 2), Vector2(w - sk, h - 2), Vector2(2, h - 2)
		])
		var bg := EditorialUi.CARD_WHITE if is_ultimate else Color("#202533")
		if is_hovered() and is_ready:
			bg = Color.WHITE if is_ultimate else Color("#2C3347")
		draw_colored_polygon(poly, bg)

		var outline := poly.duplicate()
		outline.append(poly[0])
		if is_ready:
			draw_polyline(outline, EditorialUi.GOLD_BRIGHT if is_ultimate else EditorialUi.PURPLE_BRIGHT, 3.0, true)
		else:
			draw_polyline(outline, Color(1, 1, 1, 0.16), 1.5, true)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage = GameState.get_stage(GameState.current_stage_id)
	if _stage.is_empty():
		_stage = GameState.get_stages()[0]
		GameState.current_stage_id = _stage.id
	var pc: String = GameState.selected_character_id
	if pc == "":
		pc = GameData.list("characters")[0].id
	var seed_value: int = GameState.battle_seed if GameState.battle_seed >= 0 else randi()
	_battle = Battle.create([pc, _stage.opponent_character_id], seed_value)
	_ai = AiPlayer.new(_stage.ai_difficulty, seed_value + 1)
	_build_ui()
	_refresh_all()
	GameState.notify_scene("battle")


# ------------------------------------------------------------------ 공개 API (스모크용)

func get_battle() -> Battle:
	return _battle


func set_fast_mode(v: bool) -> void:
	_fast = v


## 플레이어가 지금 입력할 수 없으면 true (이벤트 재생 중, 상대 턴, 전투 종료).
func is_input_locked() -> bool:
	return _locked or _over


## a의 블록을 b로 교환. 유효하면 true (이후 재생/AI 턴은 비동기로 진행).
func perform_swap(a: Vector2i, b: Vector2i) -> bool:
	if is_input_locked():
		return false
	_cancel_targeting()
	var res := _battle.swap(PLAYER, a, b)
	if not res.ok:
		_show_message(MESSAGES.get(res.code, res.code))
		if res.code == Battle.ERR_INVALID_SWAP and not _fast:
			_play_invalid(a, b)
		return false
	_locked = true
	_swap_flow(res)
	return true


## slot: "skill"|"ultimate". 줄 제거 스킬은 target에 줄 번호(int), clear_area는 칸 인덱스(y*width+x)
## (int) 또는 {index} 필요.
func use_skill(slot: String, target = null) -> bool:
	if is_input_locked():
		return false
	_cancel_targeting()
	var tgt := {}
	if target is int:
		tgt = {"index": target}
	elif target is Dictionary:
		tgt = target
	var res := _battle.use_skill(PLAYER, slot, tgt)
	if not res.ok:
		_show_message(MESSAGES.get(res.code, res.code))
		return false
	_locked = true
	_skill_flow(res)
	return true


# ------------------------------------------------------------------ 흐름

func _play_invalid(a: Vector2i, b: Vector2i) -> void:
	_locked = true
	await _view.shake(a, b)
	_locked = false


func _skill_flow(res: Dictionary) -> void:
	await _replay(res)
	_locked = false


func _swap_flow(res: Dictionary) -> void:
	await _replay(res)
	if res.over:
		_finish(res.winner)
		return
	if _battle.current_actor == OPPONENT:
		await _run_ai_turn()
	else:
		_locked = false


func _run_ai_turn() -> void:
	var guard := 0
	while not _over and guard < 4:
		guard += 1
		if not _fast:
			await get_tree().create_timer(AI_DELAY).timeout
		var st := _battle.get_public_state()
		if st.over or st.current_actor != OPPONENT:
			break
		var act := _ai.choose_action(st)
		if act.skill != null:
			var r := _battle.use_skill(OPPONENT, act.skill.slot, act.skill.get("target", {}))
			if r.ok:
				await _replay(r)
			else:
				push_error("AI skill rejected: %s" % r.code)
		if act.swap != null:
			var r2 := _battle.swap(OPPONENT, act.swap.a, act.swap.b)
			if not r2.ok:
				push_error("AI swap rejected: %s" % r2.code)
				break
			await _replay(r2)
			if r2.over:
				_finish(r2.winner)
				return
			break
	if not _over:
		_locked = false


func _replay(res: Dictionary) -> void:
	if not _fast:
		await _view.play(res.board_events)
		await _play_combat(res.combat_events)
	_refresh_all()


func _finish(winner: int) -> void:
	_over = true
	_locked = true
	_view.input_enabled = false
	_refresh_all()
	print("BATTLE_END winner=%s" % ("draw" if winner < 0 else str(winner)))
	if winner == PLAYER:
		GameState.mark_cleared(_stage.id)
	_build_result(winner)
	battle_finished.emit(winner)


# ------------------------------------------------------------------ UI 구성 (Concept A-v2)

func _build_ui() -> void:
	# 풀블리드 배경 (상단 오프화이트 / 하단 딥 차콜)
	var bg_bot := ColorRect.new()
	add_child(bg_bot)
	bg_bot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_bot.color = EditorialUi.CHARCOAL_DEEP
	bg_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg_top := ColorRect.new()
	add_child(bg_top)
	bg_top.anchor_right = 1.0
	bg_top.offset_bottom = 392.0
	bg_top.color = EditorialUi.GALLERY_WHITE
	bg_top.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# 가로 중앙 720x1280 기준 전투 스테이지 컨테이너 (와이드 화면 균형 유지)
	_stage_root = Control.new()
	add_child(_stage_root)
	_stage_root.anchor_left = 0.5
	_stage_root.anchor_right = 0.5
	_stage_root.anchor_top = 0.0
	_stage_root.anchor_bottom = 1.0
	_stage_root.offset_left = -360.0
	_stage_root.offset_right = 360.0
	_stage_root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var w := 720.0

	# 1) 상단 상태 HUD (y: 0..96, ~7.5%)
	_build_status(PLAYER, 12.0, 8.0, 294.0, 82.0)
	_build_status(OPPONENT, w - 306.0, 8.0, 294.0, 82.0)
	_build_round_crest(w * 0.5 - 50.0, 4.0, 100.0, 88.0)

	# 2) 컴팩트 캐릭터 대치 스트립 (y: 96..384, ~22.5% — 화면의 약 1/4)
	var arena := Control.new()
	_stage_root.add_child(arena)
	arena.position = Vector2(0, 96)
	arena.size = Vector2(w, 288)
	arena.clip_contents = true
	arena.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var arena_bg := ArenaStripBg.new()
	arena.add_child(arena_bg)
	arena_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	arena_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var seoul_tex := EditorialUi.load_tex("res://images/ui/country_select/spotlight_seoul_bg.png")
	if seoul_tex != null:
		var sbg := TextureRect.new()
		arena.add_child(sbg)
		sbg.texture = seoul_tex
		sbg.position = Vector2(0, 0)
		sbg.size = Vector2(310, 220)
		sbg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sbg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		sbg.modulate = Color(1, 1, 1, 0.72)
		sbg.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var wm_tex := EditorialUi.load_tex("res://images/ui/country_select/emblem_watermark.png")
	if wm_tex != null:
		var wm := TextureRect.new()
		arena.add_child(wm)
		wm.texture = wm_tex
		wm.position = Vector2(w * 0.5 - 95, 16)
		wm.size = Vector2(190, 190)
		wm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		wm.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		wm.modulate = Color(1, 1, 1, 0.36)
		wm.mouse_filter = Control.MOUSE_FILTER_IGNORE

	for i in 2:
		_build_char_actor(arena, i, w)

	_combo_label = UiUtil.label(arena, "", Vector2(0, 96), Vector2(w, 84), 56, EditorialUi.GOLD_BRIGHT)
	_combo_label.add_theme_color_override("font_outline_color", EditorialUi.CHARCOAL)
	_combo_label.add_theme_constant_override("outline_size", 10)
	_combo_label.visible = false

	# 3) 슬림 턴·콤보 티커 바 (y: 384..434, ~3.9%)
	var ticker := EditorialUi.SlantedPlate.new()
	_stage_root.add_child(ticker)
	ticker.fill_color = EditorialUi.GALLERY_WHITE
	ticker.accent_color = EditorialUi.PURPLE_BRIGHT
	ticker.skew_x = 14.0
	ticker.accent_width = 14.0
	ticker.position = Vector2(8, 384)
	ticker.size = Vector2(w - 16, 48)
	ticker.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_turn_label = UiUtil.label(ticker, "YOUR TURN", Vector2(30, 0), Vector2(210, 48), 26,
			EditorialUi.INK_DARK, HORIZONTAL_ALIGNMENT_LEFT)
	_round_pill_label = UiUtil.label(ticker, "R 1/30", Vector2(246, 8), Vector2(124, 32), 18,
			EditorialUi.INK_DARK, HORIZONTAL_ALIGNMENT_CENTER)
	_msg_label = UiUtil.label(ticker, "", Vector2(376, 0), Vector2(310, 48), 18,
			EditorialUi.PURPLE, HORIZONTAL_ALIGNMENT_RIGHT)

	# 4) 메인 주인공: 8×7 퍼즐 스테이지 (y: 440..1098, ~51.4%)
	var stage_frame := EditorialUi.StageFrame.new()
	_stage_root.add_child(stage_frame)
	stage_frame.position = Vector2(12, 440)
	stage_frame.size = Vector2(w - 24, 656)
	stage_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var stage_hdr := UiUtil.label(stage_frame, "STAGE 0%d  ·  %s" % [int(_stage.order), String(_stage.name)],
			Vector2(20, 10), Vector2(w - 64, 32), 20, Color(0.92, 0.94, 0.98))
	stage_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var cell := 80.0
	_view = BoardView.new()
	stage_frame.add_child(_view)
	_view.setup(8, 7, cell)
	_view.position = Vector2((stage_frame.size.x - cell * 8.0) * 0.5, 48.0)
	_view.swap_requested.connect(_on_view_swap)
	_view.cell_tapped.connect(_on_view_tap)
	_view.input_enabled = true

	# 5) 하단 스킬·자원 독 (y: 1106..1280, ~13.6%)
	_gauge_w = 336.0
	_build_gauge("ENERGY", 18.0, 1110.0, EditorialUi.PURPLE_BRIGHT, true)
	_build_gauge("FURY", 366.0, 1110.0, EditorialUi.GOLD_BRIGHT, false)

	var slot_names := ["skill", "ultimate"]
	for k in 2:
		var sb := SkillActionButton.new()
		sb.is_ultimate = (k == 1)
		_stage_root.add_child(sb)
		sb.position = Vector2(16.0 + k * 348.0, 1154.0)
		sb.size = Vector2(340.0, 74.0)
		sb.pressed.connect(_on_skill_button.bind(slot_names[k]))
		_skill_buttons[slot_names[k]] = sb


func _build_round_crest(x: float, y: float, w: float, h: float) -> void:
	var crest := RoundCrest.new()
	_stage_root.add_child(crest)
	crest.position = Vector2(x, y)
	crest.size = Vector2(w, h)
	crest.mouse_filter = Control.MOUSE_FILTER_IGNORE

	UiUtil.label(crest, "ROUND", Vector2(0, 8), Vector2(w, 22), 14, EditorialUi.GOLD_BRIGHT)
	_round_crest_num = UiUtil.label(crest, "1", Vector2(0, 26), Vector2(w, 52), 34, EditorialUi.GOLD_BRIGHT)
	_round_crest_num.clip_text = false


func _flag_info(side: int) -> Dictionary:
	var ch := GameData.character(_battle.get_public_state().sides[side].character_id)
	var country_id: String = ch.country_id
	if side == PLAYER and GameState.selected_country_id != "":
		country_id = GameState.selected_country_id
	return GameData.find("countries", country_id)


func _build_status(i: int, x0: float, y0: float, pw: float, ph: float) -> void:
	var ch := GameData.character(_battle.get_public_state().sides[i].character_id)
	var country := _flag_info(i)
	var hud: Dictionary = _hud[i]
	var is_left := (i == PLAYER)

	# 국기 이미지 + 이름
	var flag_rect := TextureRect.new()
	_stage_root.add_child(flag_rect)
	flag_rect.texture = EditorialUi.load_tex("res://images/flags/%s.png" % String(country.get("id", "kr")))
	flag_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	flag_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	flag_rect.position = Vector2(x0 if is_left else x0 + pw - 54.0, y0 + 2.0)
	flag_rect.size = Vector2(54, 36)
	flag_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var name_x := (x0 + 62.0) if is_left else x0
	UiUtil.label(_stage_root, String(ch.name), Vector2(name_x, y0 + 2.0), Vector2(pw - 62.0, 36.0),
			24, EditorialUi.INK_DARK, HORIZONTAL_ALIGNMENT_LEFT if is_left else HORIZONTAL_ALIGNMENT_RIGHT)

	# HP 바 (아군 틸 그린 / 적군 코랄 레드)
	var bar_w := pw
	var bar_y := y0 + 42.0
	UiUtil.rect(_stage_root, Vector2(x0, bar_y), Vector2(bar_w, 26.0), EditorialUi.CHARCOAL)
	var fill_col := Color("#10B981") if is_left else Color("#EF4444")
	hud.hp_fill = UiUtil.rect(_stage_root, Vector2(x0 + 2.0, bar_y + 2.0), Vector2(bar_w - 4.0, 22.0), fill_col)
	hud.hp_w = bar_w - 4.0
	hud.hp_text = UiUtil.label(_stage_root, "", Vector2(x0 + 8.0, bar_y), Vector2(bar_w - 16.0, 26.0),
			16, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT if is_left else HORIZONTAL_ALIGNMENT_LEFT)
	hud.hp_text.add_theme_color_override("font_outline_color", Color.BLACK)
	hud.hp_text.add_theme_constant_override("outline_size", 3)

	# 보호막 & 투지 상태 표시
	hud.shield = UiUtil.label(_stage_root, "", Vector2(x0, bar_y + 26.0), Vector2(bar_w * 0.55, 22.0),
			15, Color("#2563EB"), HORIZONTAL_ALIGNMENT_LEFT)
	hud.fury = UiUtil.label(_stage_root, "", Vector2(x0 + bar_w * 0.45, bar_y + 26.0), Vector2(bar_w * 0.55, 22.0),
			15, EditorialUi.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)


func _build_char_actor(arena: Control, i: int, w: float) -> void:
	var ch := GameData.character(_battle.get_public_state().sides[i].character_id)
	var country := _flag_info(i)
	var hud: Dictionary = _hud[i]
	var is_left := (i == PLAYER)

	var holder := Control.new()
	arena.add_child(holder)
	holder.position = Vector2(18.0 if is_left else w - 338.0, 4.0)
	holder.size = Vector2(320.0, 284.0)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var tex := EditorialUi.load_tex("res://images/ui/fighters/%s.png" % String(ch.id))
	if tex != null:
		# 전신/3/4 투명 PNG의 상반신이 1/4 스트립 안에 시원하게 들어오도록 배치
		var tr := TextureRect.new()
		holder.add_child(tr)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture = tex
		tr.position = Vector2(10, 4)
		tr.size = Vector2(300, 450)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		# 전용 일러스트 미제작 선수는 깔끔한 에디토리얼 배지 카드
		var plate := EditorialUi.SlantedPlate.new()
		holder.add_child(plate)
		plate.fill_color = EditorialUi.CHARCOAL
		plate.accent_color = UiUtil.hex(country.get("primary_color", "#6D28D9"))
		plate.position = Vector2(20, 46)
		plate.size = Vector2(280, 190)
		UiUtil.label(plate, String(ch.name), Vector2(20, 26), Vector2(240, 46), 30, Color.WHITE)
		UiUtil.label(plate, TYPE_NAMES.get(ch.type, String(ch.type)), Vector2(20, 74), Vector2(240, 32),
				20, EditorialUi.GOLD_BRIGHT)
		UiUtil.label(plate, String(ch.lines[0]), Vector2(20, 112), Vector2(240, 66), 17, Color(0.9, 0.92, 0.96))

	hud.box = holder
	hud.base_pos = holder.position


func _build_gauge(title: String, x: float, y: float, color: Color, is_energy: bool) -> void:
	UiUtil.rect(_stage_root, Vector2(x, y), Vector2(_gauge_w, 30.0), Color("#1E2332"))
	var fill := UiUtil.rect(_stage_root, Vector2(x + 2.0, y + 2.0), Vector2(_gauge_w - 4.0, 26.0), color)
	var txt := UiUtil.label(_stage_root, title, Vector2(x + 10.0, y), Vector2(_gauge_w - 20.0, 30.0),
			17, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	txt.add_theme_color_override("font_outline_color", Color.BLACK)
	txt.add_theme_constant_override("outline_size", 3)
	if is_energy:
		_energy_fill = fill
		_energy_text = txt
	else:
		_fury_fill = fill
		_fury_text = txt


# ------------------------------------------------------------------ 표시 갱신

func _refresh_all() -> void:
	var st := _battle.get_public_state()
	for i in 2:
		var s: Dictionary = st.sides[i]
		var hud: Dictionary = _hud[i]
		hud.hp_fill.size.x = hud.hp_w * float(s.hp) / float(s.max_hp)
		hud.hp_text.text = "HP %d/%d" % [s.hp, s.max_hp]
		hud.shield.text = "🛡 보호막 %d" % s.shield if s.shield > 0 else ""
		hud.fury.text = "⚡ 투지 준비!" if s.fury_ready else ""
		hud.box.modulate = Color.WHITE if (st.current_actor == i and not st.over) else Color(0.76, 0.76, 0.80)

	var me: Dictionary = st.sides[PLAYER]
	_energy_fill.size.x = (_gauge_w - 4.0) * float(me.energy) / float(CombatMath.MAX_ENERGY)
	_energy_text.text = "⚡ ENERGY   %d / %d" % [me.energy, CombatMath.MAX_ENERGY]
	_fury_fill.size.x = (_gauge_w - 4.0) * float(me.fury) / float(CombatMath.MAX_FURY)
	_fury_text.text = "🔥 FURY   %d / %d" % [me.fury, CombatMath.MAX_FURY]

	for slot in _skill_buttons:
		var sk := GameData.skill(me.skill_ids[slot])
		var cd: int = me.cooldowns[slot]
		var sealed: int = me.sealed.get(slot, 0)
		var b: SkillActionButton = _skill_buttons[slot]
		var status_tag := ""
		if sealed > 0:
			status_tag = "봉인 %d" % sealed
		elif cd > 0:
			status_tag = "쿨 %d" % cd
		var ready: bool = (cd == 0 and sealed == 0 and me.energy >= int(sk.cost) and st.current_actor == PLAYER and not st.over)
		b.is_ready = ready
		b.set_skill_info(String(sk.name), "⚡%d" % int(sk.cost), status_tag)
		b.modulate = Color.WHITE if ready else Color(0.62, 0.64, 0.70)

	_round_crest_num.text = str(st.round)
	_turn_label.text = "BATTLE END" if st.over else ("YOUR TURN" if st.current_actor == PLAYER else "ENEMY TURN")
	_round_pill_label.text = "R %d/%d" % [st.round, st.max_rounds]
	_view.sync_board(st.board, st.turn, st.current_actor)


func _show_message(text: String) -> void:
	_msg_label.text = text


# ------------------------------------------------------------------ 입력 연결

func _on_view_swap(a: Vector2i, b: Vector2i) -> void:
	perform_swap(a, b)


func _on_skill_button(slot: String) -> void:
	if is_input_locked():
		_show_message(MESSAGES.not_your_turn)
		return
	var me: Dictionary = _battle.get_public_state().sides[PLAYER]
	if me.sealed.get(slot, 0) > 0:
		_cancel_targeting()
		_show_message(MESSAGES[Battle.ERR_SKILL_SEALED])
		return
	var eff: Dictionary = GameData.skill(me.skill_ids[slot]).effect
	if eff.type == "clear_rows_adjacent" or eff.type == "clear_area":
		if _targeting_slot == slot:
			_cancel_targeting()
		else:
			_targeting_slot = slot
			_view.target_mode = true
			_show_message("제거할 줄을 탭하세요" if eff.type == "clear_rows_adjacent" else "중심 칸을 탭하세요")
		return
	use_skill(slot)


func _on_view_tap(p: Vector2i) -> void:
	if _targeting_slot == "":
		return
	var slot := _targeting_slot
	var me: Dictionary = _battle.get_public_state().sides[PLAYER]
	var eff: Dictionary = GameData.skill(me.skill_ids[slot]).effect
	if eff.type == "clear_area":
		use_skill(slot, p.y * _view.cols + p.x)
		return
	use_skill(slot, p.x if eff.get("orientation", "horizontal") == "vertical" else p.y)


func _cancel_targeting() -> void:
	_targeting_slot = ""
	_view.target_mode = false
	_show_message("")


# ------------------------------------------------------------------ 연출 (이벤트 재생만)

func _play_combat(events: Array) -> void:
	var shown := false
	var from_skill := events.any(func(e): return e.type == "skill")
	for ev in events:
		match ev.type:
			"combo":
				if ev.label != "":
					_show_combo(ev.label)
					shown = true
			"damage":
				if ev.final > 0:
					var txt := "-%d" % ev.hp_damage
					if ev.absorbed > 0:
						txt += " (막 %d)" % ev.absorbed
					_popup(txt, ev.target, Color("#EF4444"))
					_hit_shake(ev.target)
					shown = true
			"heal":
				if ev.delta > 0:
					_popup("+%d" % ev.delta, ev.actor, Color("#10B981"))
			"shield":
				if ev.delta > 0:
					_popup("보호막 +%d" % ev.delta, ev.actor, Color("#38BDF8"))
			"energy":
				if from_skill and ev.delta != 0:
					_popup("에너지 %+d" % ev.delta, ev.actor, EditorialUi.PURPLE_BRIGHT)
			"seal":
				_popup("%s 봉인 %d턴" % [SLOT_NAMES.get(ev.slot, ev.slot), ev.turns], ev.target,
						EditorialUi.PURPLE_BRIGHT)
				shown = true
			"reflect":
				if ev.amount > 0:
					_popup("반사 -%d" % ev.amount, ev.target, EditorialUi.GOLD_BRIGHT)
					shown = true
			"skill":
				_show_message("%s: %s" % ["나" if ev.actor == PLAYER else "상대", ev.name])
	if shown:
		await get_tree().create_timer(0.5).timeout


func _hit_shake(side: int) -> void:
	var hud: Dictionary = _hud[side]
	var box: Control = hud.box
	var base: Vector2 = hud.base_pos
	var tw := create_tween()
	tw.tween_property(box, "position:x", base.x + 14.0, 0.05)
	tw.tween_property(box, "position:x", base.x - 10.0, 0.05)
	tw.tween_property(box, "position:x", base.x, 0.06)


func _show_combo(text: String) -> void:
	_combo_label.text = text
	_combo_label.visible = true
	_combo_label.modulate = Color.WHITE
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(_combo_label, "modulate:a", 0.0, 0.4)


func _popup(text: String, side: int, color: Color) -> void:
	var box: Control = _hud[side].box
	var l := UiUtil.label(_stage_root, text,
			Vector2(box.position.x, 120.0 + 30.0 * (_popup_count % 3)),
			Vector2(box.size.x, 42.0), 34, color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	_popup_count += 1
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 52.0, 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.9)
	tw.chain().tween_callback(l.queue_free)


func _build_result(winner: int) -> void:
	var layer := Control.new()
	add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	layer.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.05, 0.08, 0.84)

	var card := EditorialUi.StageFrame.new()
	layer.add_child(card)
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -310.0
	card.offset_right = 310.0
	card.offset_top = -250.0
	card.offset_bottom = 250.0

	UiUtil.label(card, "WORLD MATCH DAILY · 속보", Vector2(20, 26), Vector2(580, 30), 18, EditorialUi.PURPLE_BRIGHT)
	var title := "VICTORY!" if winner == PLAYER else ("DEFEAT" if winner == OPPONENT else "DRAW")
	UiUtil.label(card, title, Vector2(20, 62), Vector2(580, 96), 70,
			EditorialUi.GOLD_BRIGHT if winner == PLAYER else Color(0.85, 0.88, 0.94))
	var body := "\n".join(_stage.dialogue_after) if winner == PLAYER else "아쉽게 패배했습니다. 다시 도전해 보세요!"
	UiUtil.label(card, body, Vector2(40, 174), Vector2(540, 140), 24, Color.WHITE)

	var back := EditorialUi.PrimaryCtaButton.new()
	back.text = "월드투어로 돌아가기  →"
	card.add_child(back)
	back.position = Vector2(110, 326)
	back.size = Vector2(400, 68)
	back.pressed.connect(GameState.go.bind("world_tour"))

	if winner != PLAYER:
		var retry := EditorialUi.SecondaryActionButton.new()
		retry.text = "다시 도전"
		card.add_child(retry)
		retry.position = Vector2(190, 410)
		retry.size = Vector2(240, 58)
		retry.pressed.connect(GameState.go.bind("battle"))
