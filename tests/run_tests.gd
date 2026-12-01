extends SceneTree

const IDS := ["start_board_no_matches_200_seeds", "start_board_min_5_moves", "invalid_swap_restores_no_turn", "overlap_groups_no_double_remove", "special_line_h4", "special_line_v4", "special_area_tl", "special_color_5", "special_spawn_priority", "special_protection_window", "bomb_combos_all", "bomb_board_edges", "chain_combo_bonus", "damage_doc_example_24_19", "damage_fury_33_28", "damage_softcap_raw80_55", "damage_softcap_boundaries_30_60", "resource_caps", "reshuffle_when_no_moves", "skill_cost_cooldown", "turn_lock_no_double_action", "ai_same_info_no_future_rng", "country_no_stat_diff", "data_counts_20_40_5", "select_lists_scroll", "heal_skill_outside_cap", "heal_skill_max_hp_clamp", "gain_shield_cap_20", "gain_energy_cap_30", "seal_blocks_slot_one_turn", "shield_reflect_40pct_max8", "passive_heal_block_bonus", "passive_guard_block_bonus", "passive_fury_gain_bonus", "passive_enemy_energy_reduce", "ai_never_uses_sealed_slot", "reflect_ko_no_revive_by_heal", "convert_blocks_deterministic", "convert_blocks_triggers_match", "spawn_special_owner_protection", "lock_blocks_blocks_swap_one_turn", "obstacle_adjacent_clear_not_counted", "obstacle_lock_reshuffle_playable", "clear_area_3x3_edges", "ai_requery_after_board_skill"]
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
	for c in GameData.list("countries"):
		gs.selected_country_id=String(c.id); gs.selected_character_id="bokssun"; gs.battle_seed=73
		var battle:=Battle.create([gs.selected_character_id,"bigmike"],gs.battle_seed)
		var pub:=battle.get_public_state(); states.append([pub.board.to_rows(),pub.sides[0].hp,pub.sides[1].hp,pub.sides[0].energy,pub.sides[1].energy,pub.sides[0].shield,pub.sides[1].shield])
	for st in states:
		if st!=states[0]: return "country changed battle state"
	return ""
func test_data_counts_20_40_5() -> String:
	var n:=[GameData.list("countries").size(),GameData.list("characters").size(),GameData.list("stages").size()]
	return "data counts %s"%[n] if n!=[20,40,5] else ""
func _open_scene(path: String) -> Node:
	var scene: Node=load(path).instantiate(); root.add_child(scene); return scene
func _close_scene(scene: Node) -> void:
	root.remove_child(scene); scene.free()
func test_select_lists_scroll() -> String:
	var gs:=root.get_node("GameState"); var err:=""
	var cs:=_open_scene("res://scenes/country_select.tscn")
	var clist:=cs.find_child("CountryList",true,false)
	if clist==null or not (clist.get_parent() is ScrollContainer): err="CountryList not in ScrollContainer"
	else:
		var btns:=clist.get_children().filter(func(n): return n is Button)
		if btns.size()!=20: err="country buttons %d"%btns.size()
		elif clist.get_child_count()!=20: err="CountryList children %d"%clist.get_child_count()
	_close_scene(cs)
	if err!="": return err
	gs.selected_country_id="th"
	var ps:=_open_scene("res://scenes/player_select.tscn")
	var plist:=ps.find_child("PlayerList",true,false)
	var ids:=[]
	if plist==null or not (plist.get_parent() is ScrollContainer): err="PlayerList not in ScrollContainer"
	else:
		for card in plist.get_children(): ids.append(String(card.get_meta("character_id","")))
	_close_scene(ps); gs.selected_country_id=""
	if err!="": return err
	if ids.size()!=40: return "player cards %d"%ids.size()
	var want:=GameData.list("characters").map(func(h): return String(h.id)); var got:=ids.duplicate()
	want.sort(); got.sort()
	if got!=want: return "player card ids differ from characters"
	for i in 2:
		var origin:=String(GameData.character(ids[i]).get("country_id",""))
		if origin!="th": return "card %d %s from %s, want th"%[i,ids[i],origin]
	return ""

# ---------------------------------------------------------------- 상태 효과 9종 (로스터 확장 2/3)
# 테스트 스킬은 실제 데이터에 의존하지 않도록 GameData 캐시에 "test_" id로 주입하고, side의 skill_ids/passive를 바꿔 끼운다.
# 고정 보드: 대각 패턴 "RBGYP"[(x+y)%5]에서 0~1행만 바꿔, (2,0)<->(2,1) 교환이 0행 x0..2에 같은 색 3개를 만들게 했다.
# 리필은 b._rng.queue_colors로 고정해 연쇄를 통제한다(열 왼→오, 열 안 위→아래 순 소비; 0행 3칸만 비므로 x0,x1,x2 순).
const FIX_G6 := ["G G B Y P R B G","B Y G P R B G Y","G Y P R B G Y P","Y P R B G Y P R","P R B G Y P R B","R B G Y P R B G","B G Y P R B G Y"]  # 리필 G,G,G → 2연쇄, 초록 6개
const FIX_B3 := ["B B R Y P R B G","B G B P R B G Y","G Y P R B G Y P","Y P R B G Y P R","P R B G Y P R B","R B G Y P R B G","B G Y P R B G Y"]  # 파랑 3개
const FIX_Y3 := ["Y Y R B P R B G","B G Y P R B G Y","G Y P R B G Y P","Y P R B G Y P R","P R B G Y P R B","R B G Y P R B G","B G Y P R B G Y"]  # 노랑 3개
const FIX_P3 := ["P P R Y B R B G","B G P Y R B G Y","G Y P R B G Y P","Y P R B G Y P R","P R B G Y P R B","R B G Y P R B G","B G Y P R B G Y"]  # 보라 3개
const FIX_A := Vector2i(2,0)
const FIX_B := Vector2i(2,1)

## 테스트 전용 스킬을 GameData 캐시에 등록(같은 id는 교체). 반환: id
func _reg_skill(id: String, cost: int, effect: Dictionary) -> String:
	var skills: Array = GameData.list("skills")
	for i in range(skills.size()-1,-1,-1):
		if skills[i].get("id")==id: skills.remove_at(i)
	skills.append({"id":id,"name":id,"kind":"skill","cost":cost,"cooldown":0,"description":"test","effect":effect})
	return id
## 미구현이어도 파싱이 깨지지 않게 Battle 상수를 동적으로 읽는다. 없으면 "".
func _battle_const(name: String) -> String:
	return String(load("res://scripts/core/battle.gd").get_script_constant_map().get(name,""))
## 데이터 패시브 영향 제거 + 시작 상태 고정.
func _clean_battle(rows, seed: int, first_actor := 0) -> Battle:
	var opts := {"first_actor":first_actor}
	if rows != null: opts.board_rows = rows
	var b := Battle.create(["bokssun","bigmike"],seed,opts)
	for s in b._sides: s.passive = {}; s.max_hp = 100; s.hp = 100; s.energy = 0; s.shields = []
	return b
## 스왑 이벤트에서 1연쇄 이상 제거된 특정 색 블록 수(고정 보드 검증용).
func _removed_color(events: Array, color: int) -> int:
	var n := 0
	for e in events:
		if e.type=="removed":
			for c in e.cells: if c.color==color: n += 1
	return n
## 시드 보드에서 forbid 색을 하나도 제거하지 않는 수를 찾는다(실제 전투와 같은 보드·RNG 복제로 시뮬레이션).
func _pick_move(b: Battle, actor: int, forbid: Array) -> Dictionary:
	for m in b._board.find_valid_moves(b.turn,actor):
		var r := PuzzleResolver.resolve_swap(b._board.duplicate(),m.a,m.b,b._rng.duplicate(),b.turn,actor)
		var clean: bool = r.totals.colorless_removed==0
		for c in forbid: if r.totals.removed_by_color[c]>0: clean = false
		if clean: return {"a":m.a,"b":m.b,"totals":r.totals}
	return {}

func test_heal_skill_outside_cap() -> String:
	# HP 50/100, heal_hp 15 → 65. 이어서 FIX_G6 스왑으로 초록 6개 → 블록 회복 6(상한 15 안) → 71.
	# 스킬 회복이 상한 15를 함께 쓰면 50+15=65에서 멈추므로 71이 상한 분리를 증명한다.
	var b := _clean_battle(FIX_G6,101); b._sides[0].hp = 50
	b._sides[0].skill_ids.skill = _reg_skill("test_heal15",5,{"type":"heal_hp","amount":15}); b._sides[0].energy = 5
	b._rng.queue_colors(["G","G","G","P","R","Y"])
	var u := b.use_skill(0,"skill"); if not u.ok: return "heal skill rejected: "+u.code
	var s := b.swap(0,FIX_A,FIX_B); if not s.ok: return "fixture swap rejected"
	var g := _removed_color(s.board_events,Board.VITAL); if g!=6: return "fixture removed %d green, want 6"%g
	return "HP %d, want 71"%b._sides[0].hp if b._sides[0].hp!=71 else ""
func test_heal_skill_max_hp_clamp() -> String:
	# HP 95/100, heal_hp 15 → 95+15=110 → 최대 HP 100에서 잘림.
	var b := _clean_battle(null,102); b._sides[0].hp = 95
	b._sides[0].skill_ids.skill = _reg_skill("test_heal15",5,{"type":"heal_hp","amount":15}); b._sides[0].energy = 5
	var u := b.use_skill(0,"skill"); if not u.ok: return "heal skill rejected: "+u.code
	return "HP %d, want 100"%b._sides[0].hp if b._sides[0].hp!=100 else ""
func test_gain_shield_cap_20() -> String:
	# 보호막 12 + gain_shield 15 = 27 → 최대 20.
	var b := _clean_battle(null,103); b._sides[0].shields = [{"amount":12,"expires_turn":3}]
	b._sides[0].skill_ids.skill = _reg_skill("test_shield15",5,{"type":"gain_shield","amount":15}); b._sides[0].energy = 5
	var u := b.use_skill(0,"skill"); if not u.ok: return "shield skill rejected: "+u.code
	var t := Battle.shield_total(b._sides[0])
	return "shield %d, want 20"%t if t!=20 else ""
func test_gain_energy_cap_30() -> String:
	# 에너지 30, 비용 5 차감 → 25, gain_energy 10 → 35 → 최대 30.
	var b := _clean_battle(null,104); b._sides[0].energy = 30
	b._sides[0].skill_ids.skill = _reg_skill("test_energy10",5,{"type":"gain_energy","amount":10})
	var u := b.use_skill(0,"skill"); if not u.ok: return "energy skill rejected: "+u.code
	return "energy %d, want 30"%b._sides[0].energy if b._sides[0].energy!=30 else ""
func test_seal_blocks_slot_one_turn() -> String:
	# 턴1 actor0이 seal_enemy_skill(ultimate, 1턴) → 턴2 actor1 필살기: ERR_SKILL_SEALED 거부·에너지 20 유지
	# → 턴4(actor1의 그다음 턴) 필살기 허용, 에너지 20-5=15.
	var sealed_code := _battle_const("ERR_SKILL_SEALED")
	var b := _clean_battle(null,105)
	b._sides[0].skill_ids.skill = _reg_skill("test_seal_ult",0,{"type":"seal_enemy_skill","slot":"ultimate","turns":1})
	b._sides[1].skill_ids.ultimate = _reg_skill("test_buff5",5,{"type":"attack_buff_turn","multiplier":0.1})
	var u := b.use_skill(0,"skill"); if not u.ok: return "seal skill rejected: "+u.code
	var m0: Dictionary = b._board.find_valid_moves(b.turn,0)[0]; if not b.swap(0,m0.a,m0.b).ok: return "turn1 swap failed"
	b._sides[1].energy = 20
	var r := b.use_skill(1,"ultimate")
	if r.ok: return "sealed ultimate accepted on turn %d"%b.turn
	if sealed_code=="": return "Battle.ERR_SKILL_SEALED not defined (got %s)"%r.code
	if r.code!=sealed_code: return "sealed code %s, want %s"%[r.code,sealed_code]
	if b._sides[1].energy!=20: return "energy %d after sealed attempt, want 20"%b._sides[1].energy
	var m1: Dictionary = b._board.find_valid_moves(b.turn,1)[0]; if not b.swap(1,m1.a,m1.b).ok: return "turn2 swap failed"
	var m2: Dictionary = b._board.find_valid_moves(b.turn,0)[0]; if not b.swap(0,m2.a,m2.b).ok: return "turn3 swap failed"
	b._sides[1].energy = 20
	var r2 := b.use_skill(1,"ultimate")
	if not r2.ok: return "ultimate still blocked on turn %d: %s"%[b.turn,r2.code]
	return "energy %d after allowed use, want 15"%b._sides[1].energy if b._sides[1].energy!=15 else ""
## shield_reflect(15, 0.4, 8) 시나리오 한 판. target_raw: actor1의 원시 피해(기본 + 직접 피해 스킬로 맞춤).
func _reflect_case(seed: int, pre_shield: int, want_shield: int, target_raw: int, want_final: int, want_reflect: int) -> String:
	var b := _clean_battle(null,seed)
	if pre_shield>0: b._sides[0].shields = [{"amount":pre_shield,"expires_turn":3}]
	b._sides[0].skill_ids.skill = _reg_skill("test_reflect",0,{"type":"shield_reflect","shield":15,"ratio":0.4,"max":8})
	var u := b.use_skill(0,"skill"); if not u.ok: return "reflect skill rejected: "+u.code
	if Battle.shield_total(b._sides[0])!=want_shield: return "shield %d after skill, want %d"%[Battle.shield_total(b._sides[0]),want_shield]
	var m0 := _pick_move(b,0,[Board.GUARD]); if m0.is_empty(): return "fixture: no guard-free move for actor0"
	if not b.swap(0,m0.a,m0.b).ok: return "turn1 swap failed"
	if Battle.shield_total(b._sides[0])!=want_shield: return "shield %d at foe turn, want %d"%[Battle.shield_total(b._sides[0]),want_shield]
	# actor1: 회복·보호막이 섞이지 않는 수 + 직접 피해로 원시 피해를 target_raw에 맞춘다(패시브·버프·투지 0).
	var m1 := _pick_move(b,1,[Board.GUARD,Board.VITAL]); if m1.is_empty(): return "fixture: no guard/vital-free move for actor1"
	var amt: int = target_raw - CombatMath.base_damage(m1.totals.n,m1.totals.r,m1.totals.chain)
	if amt<0: return "fixture: base damage exceeds %d"%target_raw
	b._sides[1].skill_ids.ultimate = _reg_skill("test_dd_%d"%seed,0,{"type":"direct_damage","amount":amt})
	if not b.use_skill(1,"ultimate").ok: return "direct damage skill rejected"
	var hp0: int = b._sides[0].hp; var hp1: int = b._sides[1].hp
	var s := b.swap(1,m1.a,m1.b); if not s.ok: return "turn2 swap failed"
	var dmg := {}
	for e in s.combat_events: if e.type=="damage" and e.actor==1: dmg = e
	if dmg.is_empty() or dmg.final!=want_final: return "fixture: actor1 final damage %s, want %d"%[dmg.get("final"),want_final]
	if dmg.absorbed!=want_shield: return "absorbed %d, want %d"%[dmg.absorbed,want_shield]
	if b._sides[0].hp!=hp0-(want_final-want_shield): return "actor0 HP %d, want %d"%[b._sides[0].hp,hp0-(want_final-want_shield)]
	return "reflected %d, want %d"%[hp1-b._sides[1].hp,want_reflect] if hp1-b._sides[1].hp!=want_reflect else ""
func test_shield_reflect_40pct_max8() -> String:
	# (1) 보호막 0 → 스킬 15. 상대 피해 30(원시 30 → 소프트캡 30) → 흡수 15, HP 피해 15, 반사 15×0.4=6.
	var err := _reflect_case(106,0,15,30,30,6); if err!="": return "case30: "+err
	# (2) 기존 보호막 5 + 스킬 15 = 20. 상대 피해 50(원시 66 → 30+18+6×0.35=50.1 → 50) → 흡수 20, 반사 min(20×0.4, 8)=8.
	err = _reflect_case(107,5,20,66,50,8); return "case50: "+err if err!="" else ""
func test_passive_heal_block_bonus() -> String:
	# FIX_G6: 초록 6개 제거. HP 50/100.
	# per_block 1: 6 + 6×1 = 12 (상한 15 안) → 62.  per_block 2: 6 + 6×2 = 18 → 턴당 상한 15 → 65.
	for c in [[1,62],[2,65]]:
		var b := _clean_battle(FIX_G6,108); b._sides[0].hp = 50
		b._sides[0].passive = {"type":"heal_block_bonus","per_block":c[0]}
		b._rng.queue_colors(["G","G","G","P","R","Y"])
		var s := b.swap(0,FIX_A,FIX_B); if not s.ok: return "fixture swap rejected"
		var g := _removed_color(s.board_events,Board.VITAL); if g!=6: return "fixture removed %d green, want 6"%g
		if b._sides[0].hp!=c[1]: return "per_block %d: HP %d, want %d"%[c[0],b._sides[0].hp,c[1]]
	return ""
func test_passive_guard_block_bonus() -> String:
	# FIX_B3: 파랑 3개 제거, 보호막 0. per_block 1 → 3 + 3×1 = 6 (최대 20 안).
	var b := _clean_battle(FIX_B3,109); b._sides[0].passive = {"type":"guard_block_bonus","per_block":1}
	b._rng.queue_colors(["Y","P","G"])
	var s := b.swap(0,FIX_A,FIX_B); if not s.ok: return "fixture swap rejected"
	var n := _removed_color(s.board_events,Board.GUARD); if n!=3: return "fixture removed %d guard, want 3"%n
	var t := Battle.shield_total(b._sides[0])
	return "shield %d, want 6"%t if t!=6 else ""
func test_passive_fury_gain_bonus() -> String:
	# FIX_Y3: 노랑 3개 제거, 투지 0. per_block 1 → 3 + 3×1 = 6 (최대 10 안).
	var b := _clean_battle(FIX_Y3,110); b._sides[0].fury = 0; b._sides[0].passive = {"type":"fury_gain_bonus","per_block":1}
	b._rng.queue_colors(["P","R","G"])
	var s := b.swap(0,FIX_A,FIX_B); if not s.ok: return "fixture swap rejected"
	var n := _removed_color(s.board_events,Board.FURY); if n!=3: return "fixture removed %d fury, want 3"%n
	return "fury %d, want 6"%b._sides[0].fury if b._sides[0].fury!=6 else ""
func test_passive_enemy_energy_reduce() -> String:
	# actor0 패시브 enemy_energy_gain_reduce 2, actor1 선공.
	# (1) FIX_P3: actor1 보라 3개 → 획득 3×2=6 - 2 = 4 → 에너지 0→4.
	var b := _clean_battle(FIX_P3,111,1); b._sides[0].passive = {"type":"enemy_energy_gain_reduce","amount":2}
	b._rng.queue_colors(["Y","R","G"])
	var s := b.swap(1,FIX_A,FIX_B); if not s.ok: return "fixture swap rejected"
	var n := _removed_color(s.board_events,Board.ENERGY); if n!=3: return "fixture removed %d energy, want 3"%n
	if b._sides[1].energy!=4: return "energy %d, want 4"%b._sides[1].energy
	# (2) FIX_Y3: actor1 보라 0개 → 획득 0 - 2 → 0 미만 불가 → 에너지 10 유지.
	var b2 := _clean_battle(FIX_Y3,112,1); b2._sides[0].passive = {"type":"enemy_energy_gain_reduce","amount":2}; b2._sides[1].energy = 10
	b2._rng.queue_colors(["P","R","G"])
	if not b2.swap(1,FIX_A,FIX_B).ok: return "fixture2 swap rejected"
	return "zero-gain energy %d, want 10"%b2._sides[1].energy if b2._sides[1].energy!=10 else ""
func test_ai_never_uses_sealed_slot() -> String:
	# actor1: 필살기 = 비용 0 직접 피해(평소엔 AI가 고르는 스킬), 일반 스킬 = 비용 99(항상 사용 불가).
	# 대조군(봉인 없음)에서 난이도마다 필살기를 최소 1회 고르는지 확인해 공허한 통과를 막고,
	# 봉인군(턴1 actor0이 필살기 봉인)에서는 한 번도 고르지 않아야 한다.
	var seal_id := _reg_skill("test_seal_ult",0,{"type":"seal_enemy_skill","slot":"ultimate","turns":1})
	var ult_id := _reg_skill("test_ai_ult",0,{"type":"direct_damage","amount":5})
	var never_id := _reg_skill("test_ai_never",99,{"type":"direct_damage","amount":5})
	for diff in AiPlayer.DIFFICULTIES:
		var control_used := 0
		for seed in 8:
			for sealed in [false,true]:
				var b := _clean_battle(null,300+seed)
				b._sides[0].skill_ids.skill = seal_id; b._sides[1].skill_ids.ultimate = ult_id; b._sides[1].skill_ids.skill = never_id
				if sealed and not b.use_skill(0,"skill").ok: return "seal skill rejected"
				var m: Dictionary = b._board.find_valid_moves(b.turn,0)[0]; if not b.swap(0,m.a,m.b).ok: return "turn1 swap failed"
				b._sides[1].energy = 30
				var act: Dictionary = AiPlayer.new(diff,seed).choose_action(b.get_public_state())
				var slot: String = act.skill.slot if act.skill != null else ""
				if sealed and slot=="ultimate": return "%s seed %d chose sealed ultimate"%[diff,seed]
				if not sealed and slot=="ultimate": control_used += 1
		if control_used==0: return "control: %s never chose ultimate (fixture vacuous)"%diff
	return ""

func test_reflect_ko_no_revive_by_heal() -> String:
	# 공격자 HP 1이 초록 6개를 맞춤(피해 6 이상). 상대 보호막 20이 전부 흡수, 반사 ratio 1.0·max 8 → 반사 ≥1 → 공격자 HP 0.
	# 같은 교환의 블록 회복으로 되살아나면 안 된다(docs/02 §6 부활 없음, core README 규칙 9).
	var b := _clean_battle(FIX_G6,113); b._sides[0].hp = 1
	b._sides[1].shields = [{"amount":20,"expires_turn":99}]
	b._sides[1].reflect = {"ratio":1.0,"max":8}
	b._rng.queue_colors(["G","G","G","P","R","Y"])
	var s := b.swap(0,FIX_A,FIX_B); if not s.ok: return "fixture swap rejected"
	var rf := 0
	for e in s.combat_events:
		if e.type == "reflect": rf = int(e.amount)
	if rf < 1: return "no reflect (fixture)"
	if b._sides[0].hp != 0: return "attacker revived to HP %d"%b._sides[0].hp
	return "battle not over / winner %d, want 1"%b.winner if not (b.over and b.winner == 1) else ""

# ---------------------------------------------------------------- 보드 효과 5종 (로스터 확장 3/3)
# S2/S3/S4가 구현할 계약(이 테스트가 정한다):
#   잠금: 셀 "locked_until": int — turn <= locked_until 동안 그 칸을 포함한 교환 불가(행동자 무관), 없음/-1 = 잠금 없음.
#         lock_blocks{count, turns}를 턴 t에 쓰면 locked_until = t + 2*turns - 1(상대의 다음 turns개 자기 턴까지).
#         거부는 기존 무효 교환과 같다: Battle.swap → code invalid_swap, reason "locked", 보드·턴 불변.
#   장애물: special == Board.SP_OBSTACLE("obstacle"), color == Board.NO_COLOR. 교환 불가, 스스로 매치 안 됨,
#         같은 단계 제거 칸과 상하좌우로 인접하면 함께 제거되며 N(피해)·색 집계에 들어가지 않는다.
#   convert_blocks{count, to_color}: to_color는 Board.COLOR_LETTERS 글자("R","B","G","Y","P").
#   spawn_special{special, count}, clear_area{size}: clear_area의 target.index = y*width + x(Board.cells 인덱스).
#   무작위 대상은 Battle._rng로만 고른다.
# 미구현 상수는 _board_const로 동적으로 읽어 파싱 오류 없이 FAIL로 처리한다.
const FIX_LOCK := ["G G B Y P R B G","B Y G P R B G Y","G Y P R B G Y P","Y P R B G Y P R","P R B G Y P R B","R B G Y P R B P","B G Y P R P P Y"]  # 유효 수: (2,0)-(2,1) G, (7,5)-(7,6) P 등

## Board 상수(미구현이면 null).
func _board_const(name: String) -> Variant:
	return load("res://scripts/core/board.gd").get_script_constant_map().get(name)
## keep 칸의 블록 id를 바꾸지 않는(제거·낙하 없음) 유효 수. 실제 전투와 같은 보드·RNG 복제로 시뮬레이션.
func _pick_keep(b: Battle, actor: int, keep: Array) -> Dictionary:
	for m in b._board.find_valid_moves(b.turn,actor):
		if keep.has(m.a) or keep.has(m.b): continue
		var c := b._board.duplicate()
		PuzzleResolver.resolve_swap(c,m.a,m.b,b._rng.duplicate(),b.turn,actor)
		var same := true
		for p in keep:
			if c.get_cell(p) == null or c.get_cell(p).id != b._board.get_cell(p).id: same = false
		if same: return m
	return {}
const DIRS4 := [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]

func test_convert_blocks_deterministic() -> String:
	# R/B 체커판((0,0)만 Rh 특수). convert_blocks(count 2, to_color G): 보드에 G가 없고 2개로는 3매치 불가 → 매치·리필 없음,
	# 그래서 보드 차이 = 변환된 칸. 기대: 시드마다 두 번 실행한 결과 동일, 바뀐 칸 정확히 2개이며 모두 "G", 특수 (0,0) 불변.
	# 시드 5개가 모두 같은 칸을 고르면 무작위가 아님(앞에서부터 고르기 등) → 실패.
	var sk := _reg_skill("test_convert2g",5,{"type":"convert_blocks","count":2,"to_color":"G"})
	var rows: Array = []
	for y in 7:
		var t: Array = []
		for x in 8: t.append("Rh" if x==0 and y==0 else "RB"[(x+y)%2])
		rows.append(" ".join(t))
	var outcomes := {}
	for seed in 5:
		var runs: Array = []
		for i in 2:
			var b := _clean_battle(rows,600+seed); b._sides[0].skill_ids.skill = sk; b._sides[0].energy = 5
			var u := b.use_skill(0,"skill"); if not u.ok: return "convert skill rejected: "+u.code
			runs.append(b._board.to_rows())
		if runs[0] != runs[1]: return "seed %d: same seed gave different boards"%seed
		var changed: Array = []
		for y in rows.size():
			var t0: PackedStringArray = rows[y].split(" "); var t1: PackedStringArray = runs[0][y].split(" ")
			for x in t0.size():
				if t0[x] == t1[x]: continue
				if t0[x] == "Rh": return "seed %d: special (0,0) converted"%seed
				if t1[x] != "G": return "seed %d: (%d,%d) became %s, want G"%[seed,x,y,t1[x]]
				changed.append(Vector2i(x,y))
		if changed.size() != 2: return "seed %d: converted %d cells, want 2"%[seed,changed.size()]
		outcomes[str(changed)] = true
	return "5 seeds chose identical cells (not random)" if outcomes.size() < 2 else ""
func test_convert_blocks_triggers_match() -> String:
	# 0행 "G G R", 나머지 무색 컬러 폭탄(일반 블록 아님 → 변환 대상 아님, 매치 안 됨). to_color G가 아닌 일반 블록은 (2,0)뿐.
	# count 1 → (2,0)이 G → G G G 매치(1연쇄) 제거 → 리필 큐 G,G,G → 2연쇄 제거 → 리필 R,B,Y → 매치 없음.
	# 기대: 제거된 G 6개, 최대 연쇄 2, 최종 0행 "R B Y * * * * *". 이미 G인 칸을 고르면 매치가 안 생겨 실패한다.
	var rows: Array = ["G G R * * * * *"]
	for y in 6: rows.append("* * * * * * * *")
	var b := _clean_battle(rows,610)
	b._sides[0].skill_ids.skill = _reg_skill("test_convert1g",5,{"type":"convert_blocks","count":1,"to_color":"G"}); b._sides[0].energy = 5
	b._rng.queue_colors(["G","G","G","R","B","Y"])
	var u := b.use_skill(0,"skill"); if not u.ok: return "convert skill rejected: "+u.code
	var g := _removed_color(u.board_events,Board.VITAL)
	var chain := 0
	for e in u.board_events: if e.type=="removed" and not e.cells.is_empty(): chain = maxi(chain,e.chain)
	if g != 6: return "removed %d green, want 6"%g
	if chain != 2: return "max chain %d, want 2"%chain
	var row0: String = b._board.to_rows()[0]
	return "row0 '%s', want 'R B Y * * * * *'"%row0 if row0 != "R B Y * * * * *" else ""
func test_spawn_special_owner_protection() -> String:
	# 턴1 actor0: spawn_special(area, count 2) → 무작위 일반 블록 2개가 area. 기존 보호 규칙: owner 0, created_turn 1, protected_until 3.
	# actor0이 교환해 턴2(actor1)로 넘긴 뒤, 그 칸을 포함한 모든 교환은 reason "protected"로 거부되고 턴을 쓰지 않는다.
	var b := _clean_battle(null,130)
	b._sides[0].skill_ids.skill = _reg_skill("test_spawn_area2",5,{"type":"spawn_special","special":"area","count":2}); b._sides[0].energy = 5
	var u := b.use_skill(0,"skill"); if not u.ok: return "spawn skill rejected: "+u.code
	var ids: Array = []
	for cell in b._board.cells:
		if cell == null or cell.special != Board.AREA: continue
		if cell.owner != 0 or cell.created_turn != 1 or cell.protected_until != 3:
			return "spawned owner/created/protected %d/%d/%d, want 0/1/3"%[cell.owner,cell.created_turn,cell.protected_until]
		ids.append(cell.id)
	if ids.size() != 2: return "spawned %d area, want 2"%ids.size()
	var m: Dictionary = b._board.find_valid_moves(b.turn,0)[0]; if not b.swap(0,m.a,m.b).ok: return "turn1 swap failed"
	var first := [Vector2i(-1,-1),Vector2i(-1,-1)]; var found := 0
	for y in b._board.height:
		for x in b._board.width:
			var p := Vector2i(x,y); var cell = b._board.get_cell(p)
			if cell == null or not ids.has(cell.id): continue
			found += 1
			for d in DIRS4:
				var q: Vector2i = p + d
				if not b._board.in_bounds(q): continue
				var r := b._board.check_swap(p,q,b.turn,1)
				if r.valid or r.reason != "protected": return "turn2 swap %s-%s: valid=%s reason=%s, want protected"%[p,q,r.valid,r.reason]
				if first[0].x < 0: first = [p,q]
	if found != 2: return "spawned specials on board after turn1: %d, want 2"%found
	var rows := b._board.to_rows()
	var s := b.swap(1,first[0],first[1])
	if s.ok or s.code != Battle.ERR_INVALID_SWAP or s.reason != "protected": return "battle swap ok=%s code=%s reason=%s, want invalid_swap/protected"%[s.ok,s.code,s.reason]
	return "rejected swap consumed turn" if b.turn != 2 or b.current_actor != 1 or b._board.to_rows() != rows else ""
func test_lock_blocks_blocks_swap_one_turn() -> String:
	# 엔진(S2)만으로 검증: 턴1 actor0이 lock_blocks(turns 1)로 (2,1)을 잠갔다고 보고 locked_until = 1+2*1-1 = 2를 직접 건다.
	# 턴1 actor0은 오른쪽 아래 (7,5)→(7,6)(6행 P P P)만 둬서 0~2열을 건드리지 않는다.
	# 턴2 actor1: (2,1)→(2,0)은 잠금이 없으면 G G G 유효 수인데 invalid_swap/"locked"로 거부, 턴·보드 불변, 유효 수 목록에서도 빠짐.
	# 턴3 actor0: 3 > 2라 해제 → 같은 교환 성공, G 3개 이상 제거.
	var b := _clean_battle(FIX_LOCK,120)
	var p := Vector2i(2,1); var q := Vector2i(2,0)
	b._board.get_cell(p)["locked_until"] = 2
	if not b.swap(0,Vector2i(7,5),Vector2i(7,6)).ok: return "turn1 fixture swap rejected"
	var free := b._board.duplicate(); free.get_cell(p)["locked_until"] = -1
	if not free.check_swap(p,q,2,1).valid: return "fixture: (2,1)->(2,0) invalid even unlocked"
	var rows := b._board.to_rows(); var energy: int = b._sides[1].energy
	var r := b.swap(1,p,q)
	if r.ok: return "locked swap accepted on turn 2"
	if r.code != Battle.ERR_INVALID_SWAP or r.reason != "locked": return "code=%s reason=%s, want invalid_swap/locked"%[r.code,r.reason]
	if b.turn != 2 or b.current_actor != 1 or b._board.to_rows() != rows or b._sides[1].energy != energy: return "rejected swap changed turn/board"
	for mv in b._board.find_valid_moves(2,1):
		if mv.a == p or mv.b == p: return "find_valid_moves lists locked cell: %s-%s"%[mv.a,mv.b]
	var m1 := _pick_keep(b,1,[Vector2i(0,0),Vector2i(1,0),q,p]); if m1.is_empty(): return "fixture: no actor1 move keeping (0..2,0),(2,1)"
	if not b.swap(1,m1.a,m1.b).ok: return "turn2 swap failed"
	var s := b.swap(0,p,q)
	if not s.ok: return "turn3 swap rejected after lock expired: %s/%s"%[s.code,s.reason]
	var g := _removed_color(s.board_events,Board.VITAL)
	return "turn3 removed %d green, want >= 3"%g if g < 3 else ""
func test_obstacle_adjacent_clear_not_counted() -> String:
	# FIX_B3: (2,0)→(2,1) 교환으로 0행 B B B(x0..2) 제거. (3,0)을 장애물로 → (2,0)과 인접 → 같은 단계에 제거, N에서 제외.
	# (5,4),(6,4),(7,4) 장애물 가로 3개 → 스스로 매치되지 않고 제거 칸과 인접하지 않아 남는다.
	# 리필 큐 Y,P,G,B: 열 왼→오 순으로 (0,0),(1,0),(2,0),(3,0), 매치가 생기지 않는 색 → 1연쇄로 끝.
	# 기대: damage n=3, chain 1, 피해 3+0+0=3 → 상대 HP 97, 보호막 3(파랑 3), (3,0)은 리필된 일반 블록.
	var obst = _board_const("SP_OBSTACLE"); if obst == null: return "Board.SP_OBSTACLE not defined"
	var b := _clean_battle(FIX_B3,140)
	for p in [Vector2i(3,0),Vector2i(5,4),Vector2i(6,4),Vector2i(7,4)]: b._board.set_cell(p,b._board.make_cell(Board.NO_COLOR,obst))
	b._rng.queue_colors(["Y","P","G","B"])
	var s := b.swap(0,FIX_A,FIX_B); if not s.ok: return "fixture swap rejected: "+s.reason
	var dmg := {}
	for e in s.combat_events: if e.type=="damage": dmg = e
	if dmg.is_empty(): return "no damage event"
	if dmg.n != 3 or dmg.chain != 1: return "damage n=%d chain=%d, want 3/1 (obstacle counted?)"%[dmg.n,dmg.chain]
	if b._sides[1].hp != 97: return "foe HP %d, want 97"%b._sides[1].hp
	if Battle.shield_total(b._sides[0]) != 3: return "shield %d, want 3"%Battle.shield_total(b._sides[0])
	var c30 = b._board.get_cell(Vector2i(3,0))
	if c30 == null or c30.special != Board.SP_NONE or c30.color < 0: return "adjacent obstacle (3,0) not cleared/refilled: %s"%[c30]
	for p in [Vector2i(5,4),Vector2i(6,4),Vector2i(7,4)]:
		if b._board.special_at(p) != obst: return "non-adjacent obstacle %s removed"%p
	return ""
func test_obstacle_lock_reshuffle_playable() -> String:
	# FIX_G6의 유효 수는 (2,0)-(2,1), (0,3)-(1,3) 두 개뿐(turn 2, actor 1 기준).
	# (2,0) 잠금(locked_until 2) + (0,3) 장애물 → 유효 수 0. ensure_playable → 재배치, 매치 없음, 유효 수 ≥ 1.
	var obst = _board_const("SP_OBSTACLE"); if obst == null: return "Board.SP_OBSTACLE not defined"
	var b := Board.from_rows(FIX_G6)
	var before := b.find_valid_moves(2,1); if before.size() != 2: return "fixture: %d moves, want 2"%before.size()
	b.get_cell(Vector2i(2,0))["locked_until"] = 2
	b.set_cell(Vector2i(0,3),b.make_cell(Board.NO_COLOR,obst))
	var left := b.find_valid_moves(2,1)
	if not left.is_empty(): return "lock+obstacle left %d moves %s (locked/obstacle cells must not swap)"%[left.size(),left]
	var r := PuzzleResolver.ensure_playable(b,PuzzleRng.new(5),2,1)
	if not r.reshuffled: return "no reshuffle with 0 moves"
	if b.has_match(2,1): return "reshuffled board has match"
	return "reshuffled board still has 0 moves" if b.find_valid_moves(2,1).is_empty() else ""
func test_clear_area_3x3_edges() -> String:
	# clear_area(size 3), target.index = y*8+x. 시드 시작판(특수·매치 없음)이라 1연쇄 removed = 정확히 그 3×3.
	# 중앙 (3,3) → x2..4,y2..4. 모서리 (0,0) → x0..2,y0..2. 모서리 (7,6) → 안쪽으로 밀어 x5..7,y4..6. 각 9칸.
	# index 없음/-1/56 → invalid_target, 에너지 5 유지.
	var sk := _reg_skill("test_clear_area3",5,{"type":"clear_area","size":3})
	for c in [[Vector2i(3,3),Vector2i(2,2)],[Vector2i(0,0),Vector2i(0,0)],[Vector2i(7,6),Vector2i(5,4)]]:
		var b := _clean_battle(null,150); b._sides[0].skill_ids.ultimate = sk; b._sides[0].energy = 5
		var u := b.use_skill(0,"ultimate",{"index":c[0].y*b._board.width+c[0].x}); if not u.ok: return "clear_area %s rejected: %s"%[c[0],u.code]
		var got: Array = []
		for e in u.board_events:
			if e.type=="removed" and e.chain==1:
				for cell in e.cells: got.append(cell.pos)
		var want: Array = []
		for y in range(c[1].y,c[1].y+3):
			for x in range(c[1].x,c[1].x+3): want.append(Vector2i(x,y))
		got.sort(); want.sort()
		if got != want: return "target %s removed %s, want %s"%[c[0],got,want]
	for t in [{},{"index":-1},{"index":56}]:
		var b := _clean_battle(null,151); b._sides[0].skill_ids.ultimate = sk; b._sides[0].energy = 5
		var u := b.use_skill(0,"ultimate",t)
		if u.code != Battle.ERR_INVALID_TARGET or b._sides[0].energy != 5: return "target %s: code=%s energy=%d, want invalid_target/5"%[t,u.code,b._sides[0].energy]
	return ""
func test_ai_requery_after_board_skill() -> String:
	# actor0: 일반 스킬 convert_blocks(3개 → R), 필살기 clear_area(3×3), 에너지 30.
	# 보드 효과 스킬을 고르면 swap은 null이어야 하고(무작위 변환은 AI가 예측 못 함 → 재질의 프로토콜),
	# 스킬 적용 후 새 공개 상태로 다시 물으면 스킬 없이 바뀐 보드에서 유효한 교환을 돌려줘야 한다(Battle.swap ok).
	# 대조: 난이도마다 8시드 중 보드 스킬을 최소 1회 써야 한다(공허한 통과 방지).
	var board_fx := ["convert_blocks","spawn_special","lock_blocks","place_obstacles","clear_area","clear_rows_adjacent"]
	var conv := _reg_skill("test_ai_convert",5,{"type":"convert_blocks","count":3,"to_color":"R"})
	var area := _reg_skill("test_ai_area",5,{"type":"clear_area","size":3})
	for diff in AiPlayer.DIFFICULTIES:
		var used := 0
		for seed in 8:
			var b := _clean_battle(null,400+seed)
			b._sides[0].skill_ids.skill = conv; b._sides[0].skill_ids.ultimate = area; b._sides[0].energy = 30
			var ai := AiPlayer.new(diff,seed)
			var act: Dictionary = ai.choose_action(b.get_public_state())
			if act.skill == null or not board_fx.has(String(GameData.skill(act.skill.id).effect.type)): continue
			used += 1
			var u := b.use_skill(0,act.skill.slot,act.skill.get("target",{}))
			if not u.ok: return "%s seed %d: %s rejected: %s"%[diff,seed,act.skill.id,u.code]
			if act.swap != null: return "%s seed %d: swap returned with board skill %s (stale board)"%[diff,seed,act.skill.id]
			var act2: Dictionary = ai.choose_action(b.get_public_state())
			if act2.skill != null: return "%s seed %d: requery chose a second skill"%[diff,seed]
			if act2.swap == null: return "%s seed %d: requery returned no swap"%[diff,seed]
			var s := b.swap(0,act2.swap.a,act2.swap.b)
			if not s.ok: return "%s seed %d: requery swap invalid on changed board: %s"%[diff,seed,s.reason]
		if used == 0: return "control: %s never used a board skill (fixture vacuous)"%diff
	return ""
