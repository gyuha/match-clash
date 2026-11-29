extends Control
## 전투 화면. 규칙/피해/자원 계산은 하지 않고 Battle 엔진 결과 이벤트를 재생·표시만 한다.
## 내 쪽 = 엔진 actor 0, 상대(AI) = actor 1.

signal battle_finished(winner: int)  # 0 플레이어, 1 상대, -1 무승부

const PLAYER := 0
const OPPONENT := 1
const AI_DELAY := 0.6
const TYPE_NAMES := {"chain": "연쇄형", "attack": "공격형"}
const MESSAGES := {
	"not_enough_energy": "에너지가 부족합니다",
	"cooldown": "쿨다운 중입니다",
	"skill_already_used": "이번 턴에 이미 스킬을 썼습니다",
	"invalid_swap": "교환할 수 없는 수입니다",
	"not_your_turn": "상대 턴입니다",
	"invalid_target": "대상이 올바르지 않습니다",
}

var _battle: Battle
var _ai: AiPlayer
var _stage: Dictionary
var _fast := false
var _locked := false
var _over := false
var _targeting_slot := ""
var _vs: Vector2
var _view: BoardView
var _hud: Array = [{}, {}]
var _round_label: Label
var _msg_label: Label
var _combo_label: Label
var _energy_fill: ColorRect
var _energy_text: Label
var _fury_fill: ColorRect
var _fury_text: Label
var _gauge_w := 0.0
var _skill_buttons := {}
var _popup_count := 0


func _ready() -> void:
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


## slot: "skill"|"ultimate". 줄 제거 스킬은 target에 줄 번호(int) 또는 {index} 필요.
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
		# swap == null: 스킬로 보드가 바뀜 → 새 공개 상태로 재질의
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


# ------------------------------------------------------------------ UI 구성

func _build_ui() -> void:
	_vs = get_viewport_rect().size
	var w := _vs.x
	var h := _vs.y
	var y_top := 0.0
	var h_top := h * 0.10
	var y_char := y_top + h_top
	var h_char := h * 0.26
	var y_turn := y_char + h_char
	var h_turn := h * 0.05
	var y_board := y_turn + h_turn
	var h_board := h * 0.45
	var y_bot := y_board + h_board
	var h_bot := h - y_bot
	UiUtil.rect(self, Vector2.ZERO, _vs, Color("#10131c"))

	# 상단 상태 10%
	for i in 2:
		_build_status(i, i * w / 2.0, y_top, w / 2.0, h_top)
	# 캐릭터 영역 26%
	UiUtil.label(self, _stage.name, Vector2(0, y_char + 4), Vector2(w, 30), 20, Color(0.7, 0.72, 0.8))
	for i in 2:
		_build_char_box(i, y_char, h_char, w)
	_combo_label = UiUtil.label(self, "", Vector2(0, y_char + h_char * 0.05), Vector2(w, 70), 52,
			Color(1, 0.85, 0.2))
	_combo_label.visible = false
	# 턴 정보 5%
	_round_label = UiUtil.label(self, "", Vector2(10, y_turn), Vector2(w * 0.45, h_turn), 22,
			Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	_msg_label = UiUtil.label(self, "", Vector2(w * 0.45, y_turn), Vector2(w * 0.55 - 10, h_turn), 20,
			Color(1, 0.8, 0.5), HORIZONTAL_ALIGNMENT_RIGHT)
	# 보드 45%
	var cell := floorf(minf(w / 8.0, h_board / 7.0))
	_view = BoardView.new()
	add_child(_view)
	_view.setup(8, 7, cell)
	_view.position = Vector2((w - cell * 8) / 2.0, y_board + (h_board - cell * 7) / 2.0)
	_view.swap_requested.connect(_on_view_swap)
	_view.cell_tapped.connect(_on_view_tap)
	_view.input_enabled = true
	# 하단 14%
	_gauge_w = w / 2.0 - 24
	_build_gauge("에너지", 16.0, y_bot + 6, Color(0.62, 0.35, 0.78), true)
	_build_gauge("투지", w / 2.0 + 8, y_bot + 6, Color(0.9, 0.75, 0.2), false)
	var bw := (w - 48) / 2.0
	var bh := h_bot - 50
	var slot_names := ["skill", "ultimate"]
	for k in 2:
		var b := UiUtil.button(self, "", Vector2(16 + k * (bw + 16), y_bot + 44), Vector2(bw, bh), 22)
		b.pressed.connect(_on_skill_button.bind(slot_names[k]))
		_skill_buttons[slot_names[k]] = b


func _flag_info(side: int) -> Dictionary:
	var ch := GameData.character(_battle.get_public_state().sides[side].character_id)
	var country_id: String = ch.country_id
	if side == PLAYER and GameState.selected_country_id != "":
		country_id = GameState.selected_country_id  # 계정 국가(표시용)
	return GameData.find("countries", country_id)


func _build_status(i: int, x0: float, y0: float, pw: float, ph: float) -> void:
	var ch := GameData.character(_battle.get_public_state().sides[i].character_id)
	var country := _flag_info(i)
	var hud: Dictionary = _hud[i]
	UiUtil.rect(self, Vector2(x0 + 2, y0 + 2), Vector2(pw - 4, ph - 4), Color("#1b2030"))
	var flag := UiUtil.rect(self, Vector2(x0 + 8, y0 + 8), Vector2(52, 30),
			UiUtil.hex(country.get("primary_color", "#888888")))
	UiUtil.label(flag, country.get("flag_text", "--"), Vector2.ZERO, flag.size, 20)
	UiUtil.label(self, ch.name, Vector2(x0 + 66, y0 + 6), Vector2(pw - 74, 34), 22, Color.WHITE,
			HORIZONTAL_ALIGNMENT_LEFT)
	var bar_w := pw - 20
	UiUtil.rect(self, Vector2(x0 + 10, y0 + 44), Vector2(bar_w, 28), Color(0.25, 0.1, 0.1))
	hud.hp_fill = UiUtil.rect(self, Vector2(x0 + 10, y0 + 44), Vector2(bar_w, 28), Color(0.8, 0.2, 0.2))
	hud.hp_w = bar_w
	hud.hp_text = UiUtil.label(self, "", Vector2(x0 + 10, y0 + 44), Vector2(bar_w, 28), 18)
	hud.shield = UiUtil.label(self, "", Vector2(x0 + 10, y0 + 76), Vector2(bar_w * 0.5, 40), 20,
			Color(0.5, 0.8, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
	hud.fury = UiUtil.label(self, "", Vector2(x0 + 10 + bar_w * 0.5, y0 + 76), Vector2(bar_w * 0.5, 40),
			20, Color(1, 0.85, 0.2), HORIZONTAL_ALIGNMENT_RIGHT)


func _build_char_box(i: int, y0: float, ph: float, w: float) -> void:
	var ch := GameData.character(_battle.get_public_state().sides[i].character_id)
	var country := _flag_info(i)
	var hud: Dictionary = _hud[i]
	var bw := w * 0.42
	var bx := w * 0.06 if i == PLAYER else w * 0.52
	var box := UiUtil.rect(self, Vector2(bx, y0 + ph * 0.20), Vector2(bw, ph * 0.72),
			UiUtil.hex(country.get("primary_color", "#555555")).darkened(0.3))
	UiUtil.label(box, ch.name, Vector2(0, 10), Vector2(bw, 50), 32)
	UiUtil.label(box, TYPE_NAMES.get(ch.type, ch.type), Vector2(0, 60), Vector2(bw, 30), 20,
			Color(0.9, 0.9, 0.95))
	UiUtil.label(box, ch.lines[0], Vector2(10, 100), Vector2(bw - 20, box.size.y - 110), 20,
			Color(0.95, 0.95, 0.8))
	hud.box = box


func _build_gauge(title: String, x: float, y: float, color: Color, is_energy: bool) -> void:
	UiUtil.rect(self, Vector2(x, y), Vector2(_gauge_w, 30), color.darkened(0.7))
	var fill := UiUtil.rect(self, Vector2(x, y), Vector2(_gauge_w, 30), color)
	var txt := UiUtil.label(self, title, Vector2(x, y), Vector2(_gauge_w, 30), 20)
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
		hud.shield.text = "보호막 %d" % s.shield if s.shield > 0 else ""
		hud.fury.text = "투지 준비!" if s.fury_ready else ""
		hud.box.modulate = Color.WHITE if (st.current_actor == i and not st.over) else Color(0.65, 0.65, 0.65)
	var me: Dictionary = st.sides[PLAYER]
	_energy_fill.size.x = _gauge_w * float(me.energy) / float(CombatMath.MAX_ENERGY)
	_energy_text.text = "에너지 %d/%d" % [me.energy, CombatMath.MAX_ENERGY]
	_fury_fill.size.x = _gauge_w * float(me.fury) / float(CombatMath.MAX_FURY)
	_fury_text.text = "투지 %d/%d" % [me.fury, CombatMath.MAX_FURY]
	for slot in _skill_buttons:
		var sk := GameData.skill(me.skill_ids[slot])
		var cd: int = me.cooldowns[slot]
		var b: Button = _skill_buttons[slot]
		b.text = "%s\n비용 %d%s" % [sk.name, int(sk.cost), ("  쿨다운 %d" % cd) if cd > 0 else ""]
		b.modulate = Color(0.6, 0.6, 0.6) if (cd > 0 or me.energy < int(sk.cost)) else Color.WHITE
	var who := "내 턴" if st.current_actor == PLAYER else "상대 턴"
	_round_label.text = "라운드 %d/%d · %s" % [st.round, st.max_rounds, "종료" if st.over else who]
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
	var eff: Dictionary = GameData.skill(me.skill_ids[slot]).effect
	if eff.type == "clear_rows_adjacent":
		if _targeting_slot == slot:
			_cancel_targeting()
		else:
			_targeting_slot = slot
			_view.target_mode = true
			_show_message("제거할 줄을 탭하세요")
		return
	use_skill(slot)


func _on_view_tap(p: Vector2i) -> void:
	if _targeting_slot == "":
		return
	var slot := _targeting_slot
	var me: Dictionary = _battle.get_public_state().sides[PLAYER]
	var eff: Dictionary = GameData.skill(me.skill_ids[slot]).effect
	use_skill(slot, p.x if eff.get("orientation", "horizontal") == "vertical" else p.y)


func _cancel_targeting() -> void:
	_targeting_slot = ""
	_view.target_mode = false
	_show_message("")


# ------------------------------------------------------------------ 연출 (이벤트 재생만)

func _play_combat(events: Array) -> void:
	var shown := false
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
					_popup(txt, ev.target, Color(1, 0.4, 0.35))
					shown = true
			"heal":
				if ev.delta > 0:
					_popup("+%d" % ev.delta, ev.actor, Color(0.4, 1, 0.5))
			"shield":
				if ev.delta > 0:
					_popup("보호막 +%d" % ev.delta, ev.actor, Color(0.5, 0.8, 1))
			"skill":
				_show_message("%s: %s" % ["나" if ev.actor == PLAYER else "상대", ev.name])
	if shown:
		await get_tree().create_timer(0.5).timeout


func _show_combo(text: String) -> void:
	_combo_label.text = text
	_combo_label.visible = true
	_combo_label.modulate = Color.WHITE
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(_combo_label, "modulate:a", 0.0, 0.4)


func _popup(text: String, side: int, color: Color) -> void:
	var box: ColorRect = _hud[side].box
	var l := UiUtil.label(self, text, box.global_position - global_position + Vector2(0, -10 - 28 * (_popup_count % 3)),
			Vector2(box.size.x, 40), 30, color)
	_popup_count += 1
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 50, 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.9)
	tw.chain().tween_callback(l.queue_free)


func _build_result(winner: int) -> void:
	var layer := Control.new()
	add_child(layer)
	layer.size = _vs
	var dim := ColorRect.new()
	layer.add_child(dim)
	dim.size = _vs
	dim.color = Color(0, 0, 0, 0.8)
	var title := "승리!" if winner == PLAYER else ("패배" if winner == OPPONENT else "무승부")
	UiUtil.label(layer, title, Vector2(0, 360), Vector2(_vs.x, 120), 80,
			Color(1, 0.9, 0.3) if winner == PLAYER else Color(0.8, 0.8, 0.85))
	var body := "\n".join(_stage.dialogue_after) if winner == PLAYER else "다시 도전해 보세요."
	UiUtil.label(layer, body, Vector2(40, 500), Vector2(_vs.x - 80, 140), 28)
	var back := UiUtil.button(layer, "월드투어로", Vector2(_vs.x / 2 - 150, 700), Vector2(300, 80), 30)
	back.pressed.connect(GameState.go.bind("world_tour"))
	if winner != PLAYER:
		var retry := UiUtil.button(layer, "재도전", Vector2(_vs.x / 2 - 150, 800), Vector2(300, 80), 30)
		retry.pressed.connect(GameState.go.bind("battle"))
