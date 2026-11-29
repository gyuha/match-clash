class_name PuzzleRng
extends RefCounted
## 시드 기반 결정적 RNG. 상태 저장/복원/복제 지원.
## 테스트용으로 리필 색 큐(queue_colors)를 주입할 수 있다. 큐가 비면 시드 RNG를 사용한다.

const COLOR_COUNT := 5

var _rng := RandomNumberGenerator.new()
var _queue: Array = []  # 다음 next_color() 호출에 우선 반환할 색 (int)


func _init(seed_value: int = 0) -> void:
	_rng.seed = seed_value


## 정수 [from, to] 균등.
func randi_range(from: int, to: int) -> int:
	return _rng.randi_range(from, to)


## 신규 블록 색. 5색 각 20%. 큐가 있으면 큐에서 꺼낸다.
func next_color() -> int:
	if not _queue.is_empty():
		return _queue.pop_front()
	return _rng.randi_range(0, COLOR_COUNT - 1)


## 리필 색을 미리 주입 (int 0..4 또는 "R","B","G","Y","P").
func queue_colors(colors: Array) -> void:
	for c in colors:
		_queue.append(c if c is int else "RBGYP".find(String(c)))


## Fisher-Yates 셔플 (제자리).
func shuffle(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var t = arr[i]
		arr[i] = arr[j]
		arr[j] = t


func get_state() -> Dictionary:
	return {"seed": _rng.seed, "state": _rng.state, "queue": _queue.duplicate()}


func set_state(s: Dictionary) -> void:
	_rng.seed = s["seed"]
	_rng.state = s["state"]
	_queue = s.get("queue", []).duplicate()


func duplicate() -> PuzzleRng:
	var r := PuzzleRng.new()
	r.set_state(get_state())
	return r
