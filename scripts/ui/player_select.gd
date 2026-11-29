extends Control
## 선수(캐릭터) 선택. 출신 국가와 계정 국가는 별개로 표시한다.

const TYPE_NAMES := {"chain": "연쇄형", "attack": "공격형"}


func _ready() -> void:
	var vs := get_viewport_rect().size
	UiUtil.rect(self, Vector2.ZERO, vs, Color("#10131c"))
	var acct := GameData.find("countries", GameState.selected_country_id)
	UiUtil.label(self, "선수를 선택하세요", Vector2(0, 40), Vector2(vs.x, 70), 40)
	UiUtil.label(self, "계정 국가: %s %s" % [acct.get("flag_text", "-"), acct.get("name", "미선택")],
			Vector2(0, 110), Vector2(vs.x, 40), 26, Color(0.75, 0.78, 0.85))
	var y := 170.0
	for ch in GameData.list("characters"):
		_build_card(ch, y, vs.x)
		y += 450.0
	var back := UiUtil.button(self, "< 국가 선택", Vector2(20, vs.y - 90), Vector2(200, 70), 26)
	back.pressed.connect(GameState.go.bind("country_select"))
	GameState.notify_scene("player_select")


func _build_card(ch: Dictionary, y: float, w: float) -> void:
	var origin := GameData.find("countries", ch.country_id)
	UiUtil.rect(self, Vector2(20, y), Vector2(w - 40, 430), Color("#1b2030"))
	UiUtil.rect(self, Vector2(20, y), Vector2(14, 430), UiUtil.hex(origin.get("primary_color", "#888888")))
	UiUtil.label(self, "%s  (%s)" % [ch.name, TYPE_NAMES.get(ch.type, ch.type)], Vector2(50, y + 8),
			Vector2(w - 100, 50), 34, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	UiUtil.label(self, "출신: %s %s   HP %d" % [origin.get("flag_text", "-"), origin.get("name", "-"),
			int(ch.max_hp)], Vector2(50, y + 58), Vector2(w - 100, 34), 22, Color(0.75, 0.78, 0.85),
			HORIZONTAL_ALIGNMENT_LEFT)
	var lines := ""
	for key in ["passive_id", "skill_id", "ultimate_id"]:
		var sk := GameData.skill(ch[key])
		var cost := "" if sk.kind == "passive" else " [비용 %d / 쿨다운 %d]" % [int(sk.cost), int(sk.cooldown)]
		lines += "%s%s\n  %s\n" % [sk.name, cost, sk.description]
	UiUtil.label(self, lines, Vector2(50, y + 96), Vector2(w - 100, 250), 21, Color.WHITE,
			HORIZONTAL_ALIGNMENT_LEFT)
	var pick := UiUtil.button(self, "이 선수로 시작", Vector2(50, y + 355), Vector2(w - 100, 60), 26)
	pick.pressed.connect(select_player.bind(String(ch.id)))


## 선수를 고르고 월드투어로 이동.
func select_player(id: String) -> bool:
	if GameData.character(id).is_empty():
		return false
	GameState.selected_character_id = id
	GameState.go("world_tour")
	return true
