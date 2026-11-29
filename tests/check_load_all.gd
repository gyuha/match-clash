extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	count = 0
	var failures: Array[String] = []
	for root in ["res://scripts", "res://scenes"]:
		var dir := DirAccess.open(root)
		if dir == null:
			failures.append("cannot open " + root)
			continue
		_scan(root, failures)
	if failures.is_empty():
		print("LOAD_ALL_OK %d" % count)
		quit(0)
	else:
		for f in failures: printerr("LOAD_FAIL " + f)
		quit(1)

func _scan(path: String, failures: Array[String]) -> void:
	var d := DirAccess.open(path)
	if d == null:
		failures.append("cannot open " + path)
		return
	d.list_dir_begin()
	var name := d.get_next()
	while name != "":
		var full := path.path_join(name)
		if d.current_is_dir():
			if name != "." and name != "..": _scan(full, failures)
		elif name.ends_with(".gd"):
			var script := load(full)
			if script == null: failures.append("script " + full)
			else: _count_one()
		elif name.ends_with(".tscn"):
			var packed := load(full) as PackedScene
			if packed == null: failures.append("scene " + full)
			else:
				var node := packed.instantiate()
				if node == null: failures.append("instantiate " + full)
				else:
					get_root().add_child(node)
					node.queue_free()
					_count_one()
		name = d.get_next()
	d.list_dir_end()

var count := 0
func _count_one() -> void:
	count += 1
