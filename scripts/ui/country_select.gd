extends Control
## 국가 선택. 국가는 국기·색·대사에만 쓰이고 능력치와 무관하다.


func _ready() -> void:
	var vs := get_viewport_rect().size
	UiUtil.rect(self, Vector2.ZERO, vs, Color("#10131c"))
	UiUtil.label(self, "World Match\nPuzzle Fighters", Vector2(0, 90), Vector2(vs.x, 160), 52)
	UiUtil.label(self, "국가를 선택하세요\n(국기·색·대사만 달라지며 능력치는 같습니다)", Vector2(0, 280),
			Vector2(vs.x, 110), 26, Color(0.75, 0.78, 0.85))
	var y := 440.0
	for c in GameData.list("countries"):
		var btn := UiUtil.button(self, "%s   %s" % [c.flag_text, c.name], Vector2(60, y),
				Vector2(vs.x - 120, 170), 42)
		UiUtil.rect(btn, Vector2(0, 0), Vector2(20, 170), UiUtil.hex(c.primary_color))
		btn.pressed.connect(select_country.bind(String(c.id)))
		y += 210.0
	GameState.notify_scene("country_select")


## 국가를 고르고 선수 선택으로 이동. 새 진행이 시작된다(클리어 기록 초기화).
func select_country(id: String) -> bool:
	if GameData.find("countries", id).is_empty():
		return false
	GameState.new_run(id)
	GameState.go("player_select")
	return true
