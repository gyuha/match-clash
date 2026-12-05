extends Control
## 시작 허브: 타이틀 메뉴(title_menu)로 진입한다.


func _ready() -> void:
	GameState.go.call_deferred("title_menu")
