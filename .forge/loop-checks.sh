#!/usr/bin/env bash
# fg-loop 멈춤 조건 검사 C1~C5. 사용: bash .forge/loop-checks.sh [C1|C2|C3|C4|C5|all]
# 각 검사는 "PASS Cn" 또는 "FAIL Cn: <증거>"를 출력한다. 하나라도 FAIL이면 exit 1.
set -u
cd "$(dirname "$0")/.." || exit 2
GODOT=${GODOT:-godot}
OUT=/tmp/mc-checks; mkdir -p "$OUT"
rc=0
pass(){ echo "PASS $1"; }
fail(){ echo "FAIL $1: $2"; rc=1; }

c1(){
  [ -f project.godot ] || { fail C1 "project.godot 없음"; return; }
  "$GODOT" --headless --path . --import >"$OUT/import.log" 2>&1
  [ -f tests/check_load_all.gd ] || { fail C1 "tests/check_load_all.gd 없음"; return; }
  "$GODOT" --headless --path . -s tests/check_load_all.gd >"$OUT/c1.log" 2>&1; local ec=$?
  local errs; errs=$(cat "$OUT/import.log" "$OUT/c1.log" | grep -cE "SCRIPT ERROR|Parse Error|Failed to load|Compile Error")
  local expected; expected=$(find scripts scenes -type f \( -name '*.gd' -o -name '*.tscn' \) 2>/dev/null | wc -l | tr -d ' ')
  local loaded; loaded=$(grep -oE '^LOAD_ALL_OK [0-9]+' "$OUT/c1.log" | awk '{print $2}')
  if [ "$ec" -eq 0 ] && [ "$errs" -eq 0 ] && [ -n "$loaded" ] && [ "$expected" -gt 0 ] && [ "$loaded" -ge "$expected" ]; then
    pass C1
  else
    fail C1 "exit=$ec errors=$errs loaded=${loaded:-none} expected=$expected (log $OUT/c1.log)"
  fi
}

C2_IDS="start_board_no_matches_200_seeds start_board_min_5_moves invalid_swap_restores_no_turn overlap_groups_no_double_remove special_line_h4 special_line_v4 special_area_tl special_color_5 special_spawn_priority special_protection_window bomb_combos_all bomb_board_edges chain_combo_bonus damage_doc_example_24_19 damage_fury_33_28 damage_softcap_raw80_55 damage_softcap_boundaries_30_60 resource_caps reshuffle_when_no_moves skill_cost_cooldown turn_lock_no_double_action ai_same_info_no_future_rng country_no_stat_diff data_counts_20_40_5 select_lists_scroll heal_skill_outside_cap heal_skill_max_hp_clamp gain_shield_cap_20 gain_energy_cap_30 seal_blocks_slot_one_turn shield_reflect_40pct_max8 passive_heal_block_bonus passive_guard_block_bonus passive_fury_gain_bonus passive_enemy_energy_reduce ai_never_uses_sealed_slot reflect_ko_no_revive_by_heal"
c2(){
  [ -f tests/run_tests.gd ] || { fail C2 "tests/run_tests.gd 없음"; return; }
  "$GODOT" --headless --path . -s tests/run_tests.gd >"$OUT/c2.log" 2>&1; local ec=$?
  local missing=""
  for id in $C2_IDS; do grep -qE "^PASS $id\$" "$OUT/c2.log" || missing="$missing $id"; done
  local fails; fails=$(grep -cE "^FAIL " "$OUT/c2.log")
  local errs; errs=$(grep -cE "SCRIPT ERROR|Parse Error" "$OUT/c2.log")
  if [ "$ec" -eq 0 ] && [ -z "$missing" ] && [ "$fails" -eq 0 ] && [ "$errs" -eq 0 ]; then pass C2
  else fail C2 "exit=$ec fails=$fails script_errors=$errs missing:${missing:- none} (log $OUT/c2.log)"; fi
}

c3(){
  [ -f tools/sim/run_sim.gd ] || { fail C3 "tools/sim/run_sim.gd 없음"; return; }
  "$GODOT" --headless --path . -s tools/sim/run_sim.gd -- --seeds 100 --out "$OUT/sim_a.json" >"$OUT/c3a.log" 2>&1; local ea=$?
  "$GODOT" --headless --path . -s tools/sim/run_sim.gd -- --seeds 100 --out "$OUT/sim_b.json" >"$OUT/c3b.log" 2>&1; local eb=$?
  if [ "$ea" -ne 0 ] || [ "$eb" -ne 0 ]; then fail C3 "exit a=$ea b=$eb"; return; fi
  cmp -s "$OUT/sim_a.json" "$OUT/sim_b.json" || { fail C3 "같은 시드인데 출력이 다름"; return; }
  local v; v=$(python3 -I - "$OUT/sim_a.json" <<'PY'
import json,sys
d=json.load(open(sys.argv[1]))
need=["games","first_player_win_rate","avg_rounds","median_rounds","one_turn_ko_rate","unfinished"]
miss=[k for k in need if k not in d]
if miss: print("missing keys",miss); sys.exit(1)
if d["games"]!=100: print("games",d["games"]); sys.exit(1)
if d["unfinished"]!=0: print("unfinished",d["unfinished"]); sys.exit(1)
if not (0<=d["first_player_win_rate"]<=1 and 0<=d["one_turn_ko_rate"]<=1 and d["avg_rounds"]>0): print("out of range",d); sys.exit(1)
print("ok fpwr=%.3f avg_rounds=%.2f median=%s otko=%.3f"%(d["first_player_win_rate"],d["avg_rounds"],d["median_rounds"],d["one_turn_ko_rate"]))
PY
); local ev=$?
  if [ "$ev" -eq 0 ]; then pass C3; echo "  $v"; else fail C3 "$v"; fi
}

c4(){
  [ -f tests/smoke_flow.gd ] || { fail C4 "tests/smoke_flow.gd 없음"; return; }
  "$GODOT" --headless --path . -s tests/smoke_flow.gd >"$OUT/c4.log" 2>&1; local ec=$?
  local missing=""
  for m in "SCENE country_select" "SCENE player_select" "SCENE world_tour" "SCENE battle" "BATTLE_END winner=" "SMOKE_FLOW_OK"; do
    grep -q "$m" "$OUT/c4.log" || missing="$missing [$m]"
  done
  local errs; errs=$(grep -cE "SCRIPT ERROR|Parse Error" "$OUT/c4.log")
  if [ "$ec" -eq 0 ] && [ -z "$missing" ] && [ "$errs" -eq 0 ]; then pass C4
  else fail C4 "exit=$ec script_errors=$errs missing:${missing:- none} (log $OUT/c4.log)"; fi
}

c5(){
  [ -d scripts/core ] || { fail C5 "scripts/core 없음"; return; }
  local scene_refs; scene_refs=$(grep -rnE 'extends (Node|Node2D|Control|CanvasItem|Sprite2D)\b|get_tree\(|get_node\(|\$[A-Za-z]|res://scenes' scripts/core scripts/ai 2>/dev/null | wc -l | tr -d ' ')
  local imgs; imgs=$(find . -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) -not -path './images/*' -not -path './.godot/*' -not -path './.git/*' | wc -l | tr -d ' ')
  local gd; gd=$(find scripts/core -name '*.gd' | wc -l | tr -d ' ')
  if [ "$scene_refs" -eq 0 ] && [ "$imgs" -eq 0 ] && [ "$gd" -gt 0 ]; then pass C5
  else fail C5 "scene_refs=$scene_refs images=$imgs core_gd=$gd"; fi
}

case "${1:-all}" in
  C1) c1;; C2) c2;; C3) c3;; C4) c4;; C5) c5;;
  all) c1; c2; c3; c4; c5;;
esac
exit $rc
