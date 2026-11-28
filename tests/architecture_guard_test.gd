extends SceneTree

## Ratchets for the rules in design/ARCHITECTURE.md. Lower a budget when a
## refactor shrinks a file; never raise it to make room for new code.

const LINE_BUDGETS := {
	"res://features/office/office.gd": 16604,
	"res://core/simulation/department_simulation.gd": 13263,
	"res://core/simulation/simulation_save_codec.gd": 6635,
}
## Wall-clock reads allowed in core/simulation: cache ageing and profiling,
## never game state. file -> allowed count.
const TIME_ALLOWED := {
	"res://core/simulation/department_simulation.gd": 13263,
	"res://core/simulation/runtime_cost_probe.gd": 2,
	"res://core/simulation/simulation_clock.gd": 1,
}
const PREVIEW_RUNNER := "res://features/office/office_preview_runner.gd"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	for path: String in LINE_BUDGETS:
		var lines := _read(path).count("\n") + 1
		_check(lines <= int(LINE_BUDGETS[path]), "%s has %d lines, over its budget of %d: move new code into its own class" % [path, lines, LINE_BUDGETS[path]], failures)

	var unseeded := RegEx.create_from_string("(^|[^._a-zA-Z])(randi|randf|randi_range|randf_range|randomize)\\(")
	var clock := RegEx.create_from_string("Time\\.get_(ticks|unix|datetime)")
	for path in _scripts("res://core/simulation"):
		var text := _code_only(_read(path))
		_check(unseeded.search(text) == null, "%s uses unseeded randomness; use the simulation's seeded RNG" % path, failures)
		var clock_uses := clock.search_all(text).size()
		_check(clock_uses <= int(TIME_ALLOWED.get(path, 0)), "%s reads the wall clock %d times (allowed %d); simulation state must be deterministic" % [path, clock_uses, TIME_ALLOWED.get(path, 0)], failures)

	var direct_write := RegEx.create_from_string("_simulation\\.[a-z_]+(\\[[^\\]]*\\])?\\s*(=|\\+=|-=)[^=]")
	for path in _scripts("res://features"):
		if path == PREVIEW_RUNNER:
			continue
		var match := direct_write.search(_code_only(_read(path)))
		_check(match == null, "%s writes simulation state directly (%s); call a DepartmentSimulation command" % [path, match.get_string() if match != null else ""], failures)

	if not failures.is_empty():
		for failure in failures:
			push_error("ARCHITECTURE_GUARD_TEST_FAILED: %s" % failure)
		quit(1)
		return
	print("ARCHITECTURE_GUARD_TEST_PASSED")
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
		found.append_array(_scripts(directory.path_join(sub)))
	return found


func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path).replace("\r\n", "\n")


## Drops comment lines so rules are not tripped by documentation.
func _code_only(text: String) -> String:
	var kept: PackedStringArray = []
	for line in text.split("\n"):
		if not line.strip_edges().begins_with("#"):
			kept.append(line)
	return "\n".join(kept)


func _check(condition: bool, message: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(message)
