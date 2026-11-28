extends SceneTree

## Loads every game script so a parse or type error fails CI even when no
## behavioural test happens to touch the broken file.

const ROOTS := ["res://core", "res://features", "res://tools"]


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var count := 0
	for root_dir in ROOTS:
		for path in _scripts(root_dir):
			count += 1
			var script := ResourceLoader.load(path, "GDScript", ResourceLoader.CACHE_MODE_REUSE) as GDScript
			if script == null or not script.can_instantiate():
				failures.append("%s failed to load or compile" % path)
	if count < 120:
		failures.append("expected the whole codebase, found only %d scripts" % count)
	if not failures.is_empty():
		for failure in failures:
			push_error("SCRIPT_PARSE_SWEEP_TEST_FAILED: %s" % failure)
		quit(1)
		return
	print("SCRIPT_PARSE_SWEEP_TEST_PASSED scripts=%d" % count)
	quit(0)


func _scripts(directory: String) -> Array[String]:
	var found: Array[String] = []
	var dir := DirAccess.open(directory)
	if dir == null:
		return found
	for file in dir.get_files():
		if file.ends_with(".gd"):
			found.append(directory.path_join(file))
	for sub in dir.get_directories():
		if not sub.begins_with("."):
			found.append_array(_scripts(directory.path_join(sub)))
	return found
