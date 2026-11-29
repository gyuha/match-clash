extends Control
## 월드투어 프롤로그(국내 예선 5스테이지): 잠금/해금 목록 → 대사 → 전투.

var _vs: Vector2
var _dialog_layer: Control
var _dialog_label: Label
var _dialog_title: Label
var _dialog_next: Button
var _dialog_lines: Array = []
var _dialog_index := 0
var _dialog_stage := ""


func _ready() -> void:
	_vs = get_viewport_rect().size
	UiUtil.rect(self, Vector2.ZERO, _vs, Color("#10131c"))
	var acct := GameData.find("countries", GameState.selected_country_id)
	var ch := GameData.character(GameState.selected_character_id)
	UiUtil.label(self, "월드투어 - 프롤로그: 국내 예선", Vector2(0, 30), Vector2(_vs.x, 60), 36)
	UiUtil.label(self, "%s %s · 선수 %s" % [acct.get("flag_text", "-"), acct.get("name", "-"),
			ch.get("name", "-")], Vector2(0, 90), Vector2(_vs.x, 36), 24, Color(0.75, 0.78, 0.85))
	var intro: Array = acct.get("intro_dialogue", [])
	UiUtil.label(self, "\n".join(intro), Vector2(30, 130), Vector2(_vs.x - 60, 110), 21,
			Color(0.9, 0.85, 0.6))
	var y := 255.0
	var all_clear := true
	for st in GameState.get_stages():
		var unlocked := GameState.is_stage_unlocked(st)
		var cleared := GameState.is_cleared(st.id)
		all_clear = all_clear and cleared
		var opp := GameData.character(st.opponent_character_id)
		var tag := "[클리어]" if cleared else ("" if unlocked else "[잠금]")
		var btn := UiUtil.button(self, "%d. %s %s\nvs %s (%s)" % [int(st.order), st.name, tag,
				opp.get("name", "?"), st.ai_difficulty], Vector2(40, y), Vector2(_vs.x - 80, 118), 26)
		btn.disabled = not unlocked
		btn.pressed.connect(show_stage_dialogue.bind(String(st.id)))
		y += 134.0
	if all_clear:
		UiUtil.label(self, "프롤로그 완료! 월드투어 본선 진출", Vector2(0, y), Vector2(_vs.x, 50), 28,
				Color(0.5, 1.0, 0.6))
	var back := UiUtil.button(self, "< 선수 선택", Vector2(20, _vs.y - 90), Vector2(200, 70), 26)
	back.pressed.connect(GameState.go.bind("player_select"))
	_build_dialog()
	GameState.notify_scene("world_tour")


func _build_dialog() -> void:
	_dialog_layer = Control.new()
	add_child(_dialog_layer)
	_dialog_layer.size = _vs
	_dialog_layer.visible = false
	var dim := ColorRect.new()
	_dialog_layer.add_child(dim)
	dim.size = _vs
	dim.color = Color(0, 0, 0, 0.75)
	UiUtil.rect(_dialog_layer, Vector2(40, 400), Vector2(_vs.x - 80, 440), Color("#222a40"))
	_dialog_title = UiUtil.label(_dialog_layer, "", Vector2(60, 415), Vector2(_vs.x - 120, 50), 30,
			Color(0.9, 0.85, 0.6))
	_dialog_label = UiUtil.label(_dialog_layer, "", Vector2(70, 480), Vector2(_vs.x - 140, 220), 28)
	_dialog_next = UiUtil.button(_dialog_layer, "다음", Vector2(_vs.x / 2 - 120, 740), Vector2(240, 70), 28)
	_dialog_next.pressed.connect(advance_dialogue)


## 스테이지 전 대사(2~4줄)를 보여준다. 마지막 줄 다음에 start_stage가 호출된다.
func show_stage_dialogue(stage_id: String) -> bool:
	var st := GameState.get_stage(stage_id)
	if st.is_empty() or not GameState.is_stage_unlocked(st):
		return false
	_dialog_stage = stage_id
	_dialog_lines = st.dialogue_before
	_dialog_index = 0
	_dialog_title.text = st.name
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
	_dialog_next.text = "전투 시작" if _dialog_index == _dialog_lines.size() - 1 else "다음"


## 대사 없이 곧바로 전투 진입. 잠긴 스테이지/없는 id는 false.
func start_stage(stage_id: String) -> bool:
	var st := GameState.get_stage(stage_id)
	if st.is_empty() or not GameState.is_stage_unlocked(st):
		return false
	GameState.current_stage_id = stage_id
	GameState.go("battle")
	return true
