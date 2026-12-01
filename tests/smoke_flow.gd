extends SceneTree

var gs

func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	gs = get_root().get_node("GameState")
	gs.reset()
	# 1회차: 데이터 첫 국가·첫 선수.
	if not await _play(false):
		return
	# 2회차: 목록 마지막 국가·마지막 선수.
	if not await _play(true):
		return
	print("SMOKE_FLOW_OK")
	quit(0)

## 국가 선택부터 전투 종료까지 한 번 진행. use_last면 화면 목록의 마지막 항목을 고른다.
func _play(use_last: bool) -> bool:
	gs.go("country_select")
	await _enter("country_select")
	var country = current_scene
	if use_last:
		var buttons: Array = country.find_child("CountryList", true, false).get_children()
		buttons[buttons.size() - 1].pressed.emit()
		var confirm := country.find_child("ConfirmButton", true, false) as Button
		if confirm != null:
			confirm.pressed.emit()
	else:
		country.select_country(String(GameData.list("countries")[0].id))
	await _enter("player_select")
	var char_id := String(GameData.list("characters")[0].id)
	if use_last:
		var cards: Array = current_scene.find_child("PlayerList", true, false).get_children()
		char_id = String(cards[cards.size() - 1].get_meta("character_id"))
	print("SMOKE_PICK country=%s character=%s" % [gs.selected_country_id, char_id])
	current_scene.select_player(char_id)
	await _enter("world_tour")
	var tour = current_scene
	var stages := GameData.list("stages")
	var stage_id := String(stages[0].id)
	if not tour.start_stage(stage_id):
		printerr("stage start rejected")
		quit(1)
		return false
	await _enter("battle")
	var scene = current_scene
	scene.set_fast_mode(true)
	var battle: Battle = scene.get_battle()
	var guard := 0
	while not battle.over and guard < 200:
		var moves: Array = battle.get_public_state().board.find_valid_moves(battle.turn, battle.current_actor)
		if moves.is_empty(): break
		var m: Dictionary = moves[0]
		if not scene.perform_swap(m.a, m.b):
			await process_frame
		guard += 1
	if not battle.over:
		printerr("battle did not end within %d swaps" % guard)
		quit(1)
		return false
	return true


func _enter(name: String) -> void:
	for i in 120:
		if gs.current_scene_name == name:
			await process_frame
			return
		await process_frame
	push_error("scene timeout: " + name)
	quit(1)
