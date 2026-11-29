class_name GameData
extends RefCounted
## res://data/*.json 순수 로더 (FileAccess). 처음 접근 시 읽어 캐시한다.

const FILES := {
	"characters": "res://data/characters.json",
	"countries": "res://data/countries.json",
	"skills": "res://data/skills.json",
	"items": "res://data/items.json",
	"stages": "res://data/stages.json",
	"events": "res://data/events.json",
}

static var _cache := {}  # key -> Array


## 배열 전체 (예: list("characters")).
static func list(key: String) -> Array:
	if not _cache.has(key):
		var text := FileAccess.get_file_as_string(FILES[key])
		var parsed = JSON.parse_string(text)
		if parsed == null or not parsed is Dictionary or not parsed.has(key):
			push_error("GameData: %s 로드 실패" % FILES[key])
			_cache[key] = []
		else:
			_cache[key] = parsed[key]
	return _cache[key]


## id로 항목 검색. 없으면 빈 Dictionary.
static func find(key: String, id: String) -> Dictionary:
	for e in list(key):
		if e.get("id") == id:
			return e
	return {}


static func character(id: String) -> Dictionary:
	return find("characters", id)


static func skill(id: String) -> Dictionary:
	return find("skills", id)


static func item(id: String) -> Dictionary:
	return find("items", id)


## {characters, countries, skills, items, stages, events} 개수.
static func counts() -> Dictionary:
	var out := {}
	for k in FILES:
		out[k] = list(k).size()
	return out


static func clear_cache() -> void:
	_cache.clear()
