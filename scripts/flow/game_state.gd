extends Node
## 전역 진행 상태 + 씬 전환 허브 (autoload "GameState").
## 대표 선수 선택 = 국가 선택(selected_country_id는 선택한 선수의 출신 국가로 자동 설정).

signal scene_changed(scene_name: String)

const SAVE_PATH := "user://save_run.json"
const SCENES := {
	"title_menu": "res://scenes/title_menu.tscn",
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
## 옵션 설정 (타이틀 메뉴 옵션 모달에서 변경 가능).
var bgm_enabled := true
var sfx_enabled := true
var fast_battle_anim := false


func _ready() -> void:
	load_run()


func reset() -> void:
	selected_country_id = ""
	selected_character_id = ""
	cleared_stages = []
	current_stage_id = ""


## 새 진행 시작 (대표 선수 선택 시 호출).
func new_run(country_id: String, character_id := "") -> void:
	reset()
	selected_country_id = country_id
	selected_character_id = character_id
	if not character_id.is_empty():
		save_run()


func has_saved_run() -> bool:
	return not selected_character_id.is_empty() and not GameData.character(selected_character_id).is_empty()


func save_run() -> void:
	var data := {
		"selected_country_id": selected_country_id,
		"selected_character_id": selected_character_id,
		"cleared_stages": cleared_stages,
		"bgm_enabled": bgm_enabled,
		"sfx_enabled": sfx_enabled,
		"fast_battle_anim": fast_battle_anim,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))
		f.close()


func load_run() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return
	selected_country_id = String(parsed.get("selected_country_id", ""))
	selected_character_id = String(parsed.get("selected_character_id", ""))
	cleared_stages = parsed.get("cleared_stages", []).duplicate()
	bgm_enabled = bool(parsed.get("bgm_enabled", true))
	sfx_enabled = bool(parsed.get("sfx_enabled", true))
	fast_battle_anim = bool(parsed.get("fast_battle_anim", false))


func clear_save() -> void:
	reset()
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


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
		save_run()
