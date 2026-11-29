extends Node
## 전역 진행 상태 + 씬 전환 허브 (autoload "GameState").
## 국가(selected_country_id)는 국기·색·대사 표시용이며 전투 엔진에 전달하지 않는다.

signal scene_changed(scene_name: String)

const SCENES := {
	"country_select": "res://scenes/country_select.tscn",
	"player_select": "res://scenes/player_select.tscn",
	"world_tour": "res://scenes/world_tour.tscn",
	"battle": "res://scenes/battle.tscn",
}

var selected_country_id := ""
var selected_character_id := ""
var cleared_stages: Array = []
var current_stage_id := ""
var current_scene_name := ""
## 0 이상이면 전투 시드 고정 (테스트용). -1이면 무작위.
var battle_seed := -1


func reset() -> void:
	selected_country_id = ""
	selected_character_id = ""
	cleared_stages = []
	current_stage_id = ""


## 국가 선택 = 새 진행 시작.
func new_run(country_id: String) -> void:
	reset()
	selected_country_id = country_id


func go(scene_name: String) -> void:
	if not SCENES.has(scene_name):
		push_error("GameState.go: 알 수 없는 씬 %s" % scene_name)
		return
	get_tree().change_scene_to_file(SCENES[scene_name])


## 각 씬이 _ready 끝에서 호출: SCENE 출력 + scene_changed 방출.
func notify_scene(scene_name: String) -> void:
	current_scene_name = scene_name
	print("SCENE %s" % scene_name)
	scene_changed.emit(scene_name)


func get_stages() -> Array:
	var out: Array = GameData.list("stages").duplicate()
	out.sort_custom(func(a, b): return int(a.order) < int(b.order))
	return out


func get_stage(stage_id: String) -> Dictionary:
	return GameData.find("stages", stage_id)


func is_stage_unlocked(stage: Dictionary) -> bool:
	var req = stage.get("unlock_requires")
	return req == null or cleared_stages.has(req)


func is_cleared(stage_id: String) -> bool:
	return cleared_stages.has(stage_id)


func mark_cleared(stage_id: String) -> void:
	if not cleared_stages.has(stage_id):
		cleared_stages.append(stage_id)
