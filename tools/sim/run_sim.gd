extends SceneTree

func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds := 100
	var out_path := "/tmp/match-clash-sim.json"
	var difficulty := "advanced"
	var i := 0
	while i < args.size():
		match args[i]:
			"--seeds": i += 1; seeds = int(args[i])
			"--out": i += 1; out_path = args[i]
			"--difficulty": i += 1; difficulty = args[i]
		i += 1
	var wins := {}
	var rounds: Array[int] = []
	var first_wins := 0
	var draws := 0
	var ko_one_turn := 0
	var max_damage := 0
	var damage_total := 0
	var turns := 0
	var unfinished := 0
	var chars := GameData.list("characters")
	for s in seeds:
		var a := String(chars[s % chars.size()].id)
		var b := String(chars[(s + 1) % chars.size()].id)
		var first := s % 2
		var battle := Battle.create([a,b], s, {"first_actor":first})
		var ai := [AiPlayer.new(difficulty,s*2), AiPlayer.new(difficulty,s*2+1)]
		var guard := 0
		while not battle.over and guard < 120:
			var action: Dictionary = ai[battle.current_actor].choose_action(battle.get_public_state())
			var tries := 0
			while action.swap == null and tries < 4:
				if action.skill != null: battle.use_skill(battle.current_actor, action.skill.slot, action.skill.get("target", {}))
				action = ai[battle.current_actor].choose_action(battle.get_public_state())
				tries += 1
			if action.swap == null:
				var m: Dictionary = battle.get_public_state().board.find_valid_moves(battle.turn,battle.current_actor)[0]
				action = {"swap":{"a":m.a,"b":m.b}}
			var actor := battle.current_actor
			var before_hp: int = battle.get_public_state().sides[1-actor].hp
			var result: Dictionary = battle.swap(actor, action.swap.a, action.swap.b)
			if result.ok:
				for e in result.combat_events:
					if e.type == "damage":
						var dealt := int(e.final)
						max_damage = maxi(max_damage,dealt); damage_total += dealt; turns += 1
						# One-turn KO: a single action removes all remaining HP from target at >=50% HP.
						if battle.over and dealt >= before_hp and before_hp >= 50: ko_one_turn += 1
			guard += 1
		if not battle.over: unfinished += 1; continue
		rounds.append(battle.get_round())
		if battle.winner < 0: draws += 1
		elif battle.winner == first: first_wins += 1
		wins[a] = int(wins.get(a,0)) + (1 if battle.winner==0 else 0)
		wins[b] = int(wins.get(b,0)) + (1 if battle.winner==1 else 0)
	rounds.sort()
	var median := 0.0 if rounds.is_empty() else float(rounds[rounds.size()/2])
	var rates := {}
	for c in chars: rates[c.id] = float(wins.get(c.id,0)) / maxf(1.0,float(seeds))
	var obj := {"games":seeds,"first_player_win_rate":float(first_wins)/maxi(1,seeds),"avg_rounds":_avg(rounds),"median_rounds":median,"one_turn_ko_rate":float(ko_one_turn)/maxi(1,seeds),"draws":draws,"unfinished":unfinished,"per_character_win_rate":rates,"max_single_turn_damage":max_damage,"avg_single_turn_damage":float(damage_total)/maxi(1,turns)}
	var f := FileAccess.open(out_path,FileAccess.WRITE)
	if f == null: printerr("cannot write " + out_path); quit(1); return
	f.store_string(JSON.stringify(obj,"\t") + "\n"); f.close()
	print(JSON.stringify(obj))
	quit(0)

func _avg(values: Array) -> float:
	var total := 0.0
	for v in values: total += float(v)
	return total / maxf(1.0,float(values.size()))
