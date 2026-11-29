extends Control
## 시작 허브: country_select로 진입한다.


func _ready() -> void:
	GameState.go.call_deferred("country_select")
