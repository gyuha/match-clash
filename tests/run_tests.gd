extends SceneTree

const IDS := ["start_board_no_matches_200_seeds", "start_board_min_5_moves", "invalid_swap_restores_no_turn", "overlap_groups_no_double_remove", "special_line_h4", "special_line_v4", "special_area_tl", "special_color_5", "special_spawn_priority", "special_protection_window", "bomb_combos_all", "bomb_board_edges", "chain_combo_bonus", "damage_doc_example_24_19", "damage_fury_33_28", "damage_softcap_raw80_55", "damage_softcap_boundaries_30_60", "resource_caps", "reshuffle_when_no_moves", "skill_cost_cooldown", "turn_lock_no_double_action", "ai_same_info_no_future_rng", "country_no_stat_diff", "data_counts_2_2_5"]
var failed := false

func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	for id in IDS:
		var err: String = call("test_" + id)
		if err == "": print("PASS " + id)
		else: print("FAIL %s: %s" % [id, err]); failed = true
	quit(1 if failed else 0)

func _test_special(rows: Array, expected: String) -> String:
	var b := Board.from_rows(rows)
	var moves: Array = b.find_valid_moves()
	if moves.is_empty(): return "fixture has no valid swap"
	for m in moves:
		var copy := b.duplicate()
		var r := PuzzleResolver.resolve_swap(copy, m.a, m.b, PuzzleRng.new(123), 1, 0)
		for ev in r.events:
			if ev.type == "special_created" and ev.special == expected and copy.special_at(ev.pos) == expected: return ""
	return "swap did not create " + expected

func test_start_board_no_matches_200_seeds() -> String:
	for seed in 200:
		if Board.create_start(PuzzleRng.new(seed)).has_match(): return "seed %d starts matched" % seed
	return ""
func test_start_board_min_5_moves() -> String:
	for seed in 200:
		if Board.create_start(PuzzleRng.new(seed)).find_valid_moves().size() < 5: return "seed %d has <5 moves" % seed
	return ""
func test_invalid_swap_restores_no_turn() -> String:
	var b := Battle.create(["bokssun","bigmike"], 41)
	var before := b._board.to_rows(); var turn := b.turn; var energy := [b._sides[0].energy,b._sides[1].energy]
	var bad_a := Vector2i(-1,-1); var bad_b := Vector2i(-1,-1)
	for y in b._board.height:
		for x in b._board.width:
			for d in [Vector2i(1,0),Vector2i(0,1)]:
				var a:=Vector2i(x,y); var q:Vector2i=a+d
				if b._board.in_bounds(q) and b._board.check_swap(a,q,turn,0).reason == "no_match": bad_a=a; bad_b=q; break
			if bad_a.x>=0: break
		if bad_a.x>=0: break
	if bad_a.x<0: return "no no_match adjacent pair"
	var rejected:=b.swap(0,bad_a,bad_b)
	if rejected.ok or b._board.to_rows()!=before or b.turn!=turn or b.current_actor!=0 or b._sides[0].energy!=energy[0] or b._sides[1].energy!=energy[1]: return "invalid swap mutated state"
	var moves: Array=b._board.find_valid_moves(turn,0); if moves.is_empty(): return "no valid swap"
	var ok:=b.swap(0,moves[0].a,moves[0].b)
	return "valid swap did not advance actor" if not ok.ok or b.current_actor!=1 else ""
func test_overlap_groups_no_double_remove() -> String:
	var b:=Board.from_rows(["B G R B G Y P R","G Y R B G Y P R","R R G G B Y P R","B G R Y P R B G","G Y P R B G Y P","Y P R B G Y P R","P R B G Y P R B"])
	for m in b.find_valid_moves():
		var c:=b.duplicate(); var r:=PuzzleResolver.resolve_swap(c,m.a,m.b,PuzzleRng.new(4),1,0)
		var ids:=[]; for e in r.events:
			if e.type=="removed" and e.chain==1:
				for cell in e.cells: ids.append(cell.id)
		if ids.size()>0:
			var seen:={}; for id in ids: seen[id]=true
			return "duplicate removed id" if seen.size()!=ids.size() else ""
	return "fixture has no resolving swap"
func test_special_line_h4() -> String: return _test_special(["B G R B G Y P R","G B Y P R B G Y","R R G R B Y P R","B G R G P R B G","G Y P R B G Y P","Y P R B G Y P R","P R B G Y P R B"],Board.LINE_H)
func test_special_line_v4() -> String: return _test_special(["R B G Y P R B G","R G B Y P R B G","R B Y G P R B G","R G B Y P R B G","B G Y P R B G Y","G Y P R B G Y P","Y P R B G Y P R"],Board.LINE_V)
func test_special_area_tl() -> String: return _test_special(["B P R B G Y P R","G Y R B G Y P R","R R R G B Y P R","B G R Y P R B G","G Y P R B G Y P","Y P R B G Y P R","P R B G Y P R B"],Board.AREA)
func test_special_color_5() -> String: return _test_special(["B G R B G Y P R","G B Y P R B G Y","R R G R R B Y P","B G R G P R B G","G Y P R B G Y P","Y P R B G Y P R","P R B G Y P R B"],Board.COLOR_BOMB)
func test_special_spawn_priority() -> String:
	var h4 := ["B G R B G Y P R","G B Y P R B G Y","R R G R B Y P R","B G R G P R B G","G Y P R B G Y P","Y P R B G Y P R","P R B G Y P R B"]
	var err := _test_special(h4, Board.LINE_H)
	if err != "": return "moved-position priority: " + err
	# Exercise documented partner fallback directly with a match-group fixture.
	var board := Board.new(4,1)
	for x in 4: board.set_cell(Vector2i(x,0),board.make_cell(Board.POWER))
	var group := {"cells":[Vector2i(0,0),Vector2i(1,0),Vector2i(2,0),Vector2i(3,0)],"h_runs":[[Vector2i(0,0),Vector2i(1,0),Vector2i(2,0),Vector2i(3,0)]],"v_runs":[]}
	var pos = PuzzleResolver._spawn_pos(board,group,Vector2i(9,0),Vector2i(1,0))
	return "partner fallback chose %s"%pos if pos!=Vector2i(1,0) else ""

func test_special_protection_window() -> String:
	var b:=Board.new(3,3); for y in 3:
		for x in 3: b.set_cell(Vector2i(x,y),b.make_cell((x+y)%5))
	b.place_special(Vector2i(1,1),Board.AREA,0,0,1); var cell:Dictionary=b.get_cell(Vector2i(1,1))
	if not Board.is_fresh(cell,1) or not Board.is_locked(cell,2,1) or Board.is_protected(cell,3,0): return "fresh/locked/unlocked predicate mismatch"
	var check:=b.check_swap(Vector2i(1,1),Vector2i(1,2),2,1); if check.reason!="protected": return "locked swap accepted"
	var events:Array=PuzzleResolver.resolve_removal(b,[Vector2i(1,1)],PuzzleRng.new(),2,1).events
	for e in events:
		if e.type=="special_triggered" and e.pos==Vector2i(1,1): return ""
	return "locked special did not trigger from indirect removal"
func test_bomb_combos_all() -> String:
	var want:=[14,36,25,0,0,56]
	for i in 6:
		var rows:Array=[]
		for y in 7:
			var line:=[]
			for x in 8: line.append("RBGYP"[(x+y)%5])
			rows.append(" ".join(line))
		var b:=Board.from_rows(rows); var color_before:=b.color_at(Vector2i(4,3)); var specs:Array=[[Board.LINE_H,Board.LINE_V],[Board.LINE_H,Board.AREA],[Board.AREA,Board.AREA],[Board.COLOR_BOMB,Board.LINE_H],[Board.COLOR_BOMB,Board.AREA],[Board.COLOR_BOMB,Board.COLOR_BOMB]][i]
		b.place_special(Vector2i(3,3),specs[0],0); b.place_special(Vector2i(4,3),specs[1],1)
		var r:=PuzzleResolver.resolve_swap(b,Vector2i(3,3),Vector2i(4,3),PuzzleRng.new(2),1,0)
		var removed:=0; var removed_colors:=[]
		for e in r.events:
			if e.type=="removed" and e.chain==1:
				removed+=e.cells.size()
				for cell in e.cells: removed_colors.append(cell.color)
		if want[i]>0 and removed!=want[i]: return "combo %d expected %d removed %d"%[i,want[i],removed]
		if (i==3 or i==4) and removed_colors.count(color_before)<8: return "colored target cells not all removed"
	return ""
func test_bomb_board_edges() -> String:
	var b:=Board.new(8,7)
	for p in [Vector2i(0,0),Vector2i(7,6)]:
		var a:=PuzzleResolver.effect_cells(b,Board.AREA,p); if a.size()!=4: return "edge area %s size %d"%[p,a.size()]
	var area:=PuzzleResolver._rect(b,3,3,5,5); if area.size()!=9: return "edge combo center"
	for spec in [Board.LINE_H,Board.LINE_V]:
		var cells:=PuzzleResolver.effect_cells(b,spec,Vector2i(0,0)); var expected:=8 if spec==Board.LINE_H else 7
		if cells.size()!=expected: return "line size"
		for p in cells: if not b.in_bounds(p): return "out of bounds"
	return ""
func test_chain_combo_bonus() -> String:
	for n in 1: if CombatMath.combo_bonus(n)!=0: return "combo 1"
	for n in range(2,7): if CombatMath.combo_bonus(n)!=n-1: return "combo %d"%n
	var b:=Board.from_rows(["R R G B Y P G B","B G Y P R G B Y","G Y P R B G Y P","Y P R B G Y P R","P R B G Y P R B","R B G Y P R B G","B G Y P R B G Y"])
	var m:Dictionary=b.find_valid_moves()[0]; var rng:=PuzzleRng.new(9); rng.queue_colors(["R","R","R","B","G","Y","P","B"])
	var r:=PuzzleResolver.resolve_swap(b,m.a,m.b,rng,1,0)
	var t:Dictionary=r.totals; if t.chain<2: return "fixture did not cascade"
	var base:=CombatMath.base_damage(t.n,t.r,t.chain)
	return "combo base mismatch" if base!=t.n+t.r+(t.chain-1) else ""
func test_damage_doc_example_24_19() -> String:
	var d:=CombatMath.compute({"n":15,"r":6,"chain":4,"target_shield":5}); return "expected 24/19 got %d/%d"%[d.final,d.hp_damage] if d.final!=24 or d.hp_damage!=19 else ""
func test_damage_fury_33_28() -> String:
	var d:=CombatMath.compute({"n":15,"r":6,"chain":4,"fury_active":true,"target_shield":5}); return "expected 33/28" if d.final!=33 or d.hp_damage!=28 else ""
func test_damage_softcap_raw80_55() -> String: return "raw80" if CombatMath.final_damage(80)!=55 else ""
func test_damage_softcap_boundaries_30_60() -> String:
	for p in [[30,30],[31,30],[60,48],[61,48]]: if CombatMath.final_damage(p[0])!=p[1]: return "raw %d"%p[0]
	return ""
func test_resource_caps() -> String:
	if CombatMath.shield_gain(18,5)!=2 or CombatMath.energy_after(28,8)!=30 or CombatMath.fury_after(8,5)!=10 or CombatMath.heal_amount(0,100,20)!=15: return "function cap"
	var vital_rows := ["G G R B Y P R B","B G G Y P R B Y","Y P R B G Y P R","P R B G Y P R B","R B G Y P R B G","B G Y P R B G Y","G Y P R B G Y P"]
	var b:=Battle.create(["bokssun","bigmike"],8,{"board_rows":vital_rows}); b._sides[0].hp=80
	var vg:=b.swap(0,Vector2i(2,0),Vector2i(2,1))
	if not vg.ok: return "vital swap rejected"
	var healed:int=b._sides[0].hp-80
	if healed>15 or b._sides[0].hp>100: return "vital swap healed %d"%healed
	var guard_rows := ["B B R G Y P R B","R G B Y P R B G","Y P R B G Y P R","P R B G Y P R B","R B G Y P R B G","B G Y P R B G Y","G Y P R B G Y P"]
	var shield_b:=Battle.create(["bokssun","bigmike"],9,{"board_rows":guard_rows}); shield_b._sides[0].shields=[{"amount":19,"expires_turn":3}]
	var gb:=shield_b.swap(0,Vector2i(2,0),Vector2i(2,1))
	if not gb.ok: return "guard swap rejected"
	return "shield exceeded 20" if Battle.shield_total(shield_b._sides[0])>20 else ""
func test_reshuffle_when_no_moves() -> String:
	var b := Board.from_rows(["RBGYPRBG","BGYPRBGY","GYPRBGYP","YPRBGYPR","PRBGYPRB","RBGYPRBG","BGYPRBGY"])
	b.place_special(Vector2i(0,0),Board.LINE_H,Board.POWER,0,1)
	if not b.find_valid_moves(2,1).is_empty(): return "fixture unexpectedly playable before reshuffle"
	var before_count := 0
	for cell in b.cells:
		if cell != null and cell.special == Board.LINE_H: before_count += 1
	var r := PuzzleResolver.ensure_playable(b,PuzzleRng.new(3),2,1)
	var after_count := 0
	for cell in b.cells:
		if cell != null and cell.special == Board.LINE_H: after_count += 1
	return "reshuffle=%s match=%s moves=%d specials=%d/%d"%[r.reshuffled,b.has_match(2,1),b.find_valid_moves(2,1).size(),before_count,after_count] if not r.reshuffled or b.has_match(2,1) or b.find_valid_moves(2,1).is_empty() or before_count != 1 or after_count != 1 else ""

func test_skill_cost_cooldown() -> String:
	var b:=Battle.create(["bokssun","bigmike"],3); if b.use_skill(0,"skill").code!=Battle.ERR_NOT_ENOUGH_ENERGY: return "energy shortage accepted"
	var cost:=int(GameData.skill("bokssun_skill").cost); b._sides[0].energy=cost
	var r:=b.use_skill(0,"skill"); if not r.ok or b._sides[0].energy!=0: return "skill cost not applied"
	if b.use_skill(0,"ultimate").code!=Battle.ERR_SKILL_ALREADY_USED: return "second skill accepted"
	var m:Dictionary=b._board.find_valid_moves(b.turn,0)[0]; if not b.swap(0,m.a,m.b).ok: return "actor swap failed"
	var opp:Dictionary=b._board.find_valid_moves(b.turn,1)[0]; if not b.swap(1,opp.a,opp.b).ok: return "opponent swap failed"
	b._sides[0].energy=30
	if b.use_skill(0,"skill").code!=Battle.ERR_COOLDOWN: return "cooldown not enforced on next own turn"
	var m2:Dictionary=b._board.find_valid_moves(b.turn,0)[0]; b.swap(0,m2.a,m2.b)
	var opp2:Dictionary=b._board.find_valid_moves(b.turn,1)[0]; b.swap(1,opp2.a,opp2.b)
	b._sides[0].energy=30
	if not b.use_skill(0,"skill").ok: return "skill not ready on following own turn"
	# The documented row-clearing ultimate removes ENERGY blocks without charging them as match energy.
	var row_b:=Battle.create(["bokssun","bigmike"],12,{"board_rows":["P P P P P P P P","R B G Y R B G Y","B G Y R B G Y R","G Y R B G Y R B","Y R B G Y R B G","R B G Y R B G Y","B G Y R B G Y R"]})
	row_b._sides[0].energy=30
	var energy_before:int=row_b._sides[0].energy
	var ult:=row_b.use_skill(0,"ultimate",{"index":0})
	return "ultimate rejected" if not ult.ok else ("skill ENERGY blocks granted energy" if row_b._sides[0].energy!=energy_before-int(GameData.skill("bokssun_ultimate").cost) else "")
func test_turn_lock_no_double_action() -> String:
	var b:=Battle.create(["bokssun","bigmike"],4); var m:Dictionary=b._board.find_valid_moves(1,0)[0]
	if b.swap(1,m.a,m.b).code!=Battle.ERR_NOT_YOUR_TURN: return "wrong actor accepted"
	if not b.swap(0,m.a,m.b).ok: return "valid swap rejected"
	if b.swap(0,m.a,m.b).ok: return "double action accepted"
	b._busy=true; var busy:=b.swap(b.current_actor,m.a,m.b); b._busy=false
	if busy.code!=Battle.ERR_BUSY: return "busy action accepted"
	var ko:=Battle.create(["bokssun","bigmike"],23); ko._sides[1].hp=1
	var chosen:Dictionary={}; var found:=false
	for move in ko._board.find_valid_moves(1,0):
		var copy:=ko._board.duplicate(); var resolved:=PuzzleResolver.resolve_swap(copy,move.a,move.b,ko._rng.duplicate(),1,0)
		var n:int=resolved.totals.n; var power:int=resolved.totals.r; var chain:int=resolved.totals.chain
		var dmg:=CombatMath.compute({"n":n,"r":power,"chain":chain})
		if dmg.hp_damage>=1: chosen=move; found=true; break
	if not found: return "no KO fixture move"
	var done:=ko.swap(0,chosen.a,chosen.b)
	if not done.ok or not ko.over: return "KO swap did not end battle"
	if ko.swap(ko.current_actor,chosen.a,chosen.b).code!=Battle.ERR_BATTLE_OVER: return "post-KO swap accepted"
	return "post-KO skill accepted" if ko.use_skill(ko.current_actor,"skill").code!=Battle.ERR_BATTLE_OVER else ""
func test_ai_same_info_no_future_rng() -> String:
	for diff in AiPlayer.DIFFICULTIES:
		var b:=Battle.create(["bokssun","bigmike"],11); var state:=b.get_public_state(); var before:=b._rng.get_state(); var ai:=AiPlayer.new(diff,99)
		if ai.choose_action(state)!=ai.choose_action(state) or before!=b._rng.get_state(): return "unstable/future RNG: "+diff
	return ""
func test_country_no_stat_diff() -> String:
	for c in GameData.list("countries"):
		for k in c.keys():
			var low:=String(k).to_lower()
			if ["hp","max_hp","attack","defense","stat","stats","bonus"].any(func(x): return low.contains(x)): return "country stat key "+k
	var gs:=root.get_node("GameState"); var states:=[]
	for id in ["kr","us"]:
		gs.selected_country_id=id; gs.selected_character_id="bokssun"; gs.battle_seed=73
		var battle:=Battle.create([gs.selected_character_id,"bigmike"],gs.battle_seed)
		var pub:=battle.get_public_state(); states.append([pub.board.to_rows(),pub.sides[0].hp,pub.sides[1].hp,pub.sides[0].energy,pub.sides[1].energy,pub.sides[0].shield,pub.sides[1].shield])
	return "country changed battle state" if states[0]!=states[1] else ""
func test_data_counts_2_2_5() -> String:
	return "data counts" if GameData.list("countries").size()!=2 or GameData.list("characters").size()!=2 or GameData.list("stages").size()!=5 else ""
