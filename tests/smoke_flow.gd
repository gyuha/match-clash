extends SceneTree

var gs

func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	gs = get_root().get_node("GameState")
	gs.reset()
	gs.go("country_select")
	await _enter("country_select")
	var country = current_scene
	country.select_country(String(GameData.list("countries")[0].id))
	await _enter("player_select")
	current_scene.select_player(String(GameData.list("characters")[0].id))
	await _enter("world_tour")
	var tour = current_scene
	var stages := GameData.list("stages")
	var stage_id := String(stages[0].id)
	if not tour.start_stage(stage_id):
		printerr("stage start rejected")
		quit(1)
		return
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
		return
	print("SMOKE_FLOW_OK")
	quit(0)

func _enter(name: String) -> void:
	for i in 120:
		if gs.current_scene_name == name:
			await process_frame
			return
		await process_frame
	push_error("scene timeout: " + name)
	quit(1)
