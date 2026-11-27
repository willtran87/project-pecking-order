extends SceneTree

## Every schema version a player may still have must keep loading.
##
## - tests/fixtures/saves/ holds one real checkpoint per schema version
##   (simulation_v<N>_*.json). Each must restore, and a restore -> export ->
##   restore round trip must be stable.
## - Every version from the end of the legacy migration chain up to the
##   current schema needs a registered step in SimulationSaveCodec.
## - Truncated or corrupted fixtures must be rejected without mutating the
##   target simulation, and the rejection must name its source line.

const FIXTURE_DIR := "res://tests/fixtures/saves"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	_check_registry(failures)
	var fixtures := _fixture_paths()
	_check(not fixtures.is_empty(), "at least one save fixture should exist", failures)
	var current_version_covered := false
	for path in fixtures:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not parsed is Dictionary:
			failures.append("%s is not a JSON object" % path)
			continue
		var state := parsed as Dictionary
		if int(state.get("state_version", -1)) == DepartmentSimulation.SAVE_STATE_VERSION:
			current_version_covered = true
		_check_fixture(path, state, failures)
	_check(current_version_covered, "a fixture for the current schema v%d should exist (generate one when bumping)" % DepartmentSimulation.SAVE_STATE_VERSION, failures)

	if not failures.is_empty():
		for failure in failures:
			push_error("SAVE_MIGRATION_REGISTRY_TEST_FAILED: %s" % failure)
		quit(1)
		return
	print("SAVE_MIGRATION_REGISTRY_TEST_PASSED fixtures=%d schema=%d" % [fixtures.size(), DepartmentSimulation.SAVE_STATE_VERSION])
	quit(0)


func _check_registry(failures: Array[String]) -> void:
	var codec_script := load("res://core/simulation/simulation_save_codec.gd") as GDScript
	var constants := codec_script.get_script_constant_map()
	var legacy_last := int(constants.get("LEGACY_MIGRATION_LAST_VERSION", 0))
	var steps := constants.get("MIGRATION_STEP_METHODS", {}) as Dictionary
	var method_names := {}
	for method: Dictionary in codec_script.get_script_method_list():
		method_names[String(method.get("name", ""))] = true
	for version in range(legacy_last, DepartmentSimulation.SAVE_STATE_VERSION):
		var method := String(steps.get(version, ""))
		_check(not method.is_empty(), "schema v%d -> v%d needs a MIGRATION_STEP_METHODS entry" % [version, version + 1], failures)
		_check(method.is_empty() or method_names.has(method), "migration step %s should exist on SimulationSaveCodec" % method, failures)


func _check_fixture(path: String, state: Dictionary, failures: Array[String]) -> void:
	var restored := DepartmentSimulation.new(1, 4)
	if not restored.restore_save_state(state.duplicate(true)):
		failures.append("%s should restore (rejected at %s)" % [path, restored.last_restore_rejection()])
		return
	var exported := JSON.parse_string(JSON.stringify(restored.export_save_state())) as Dictionary
	var again := DepartmentSimulation.new(2, 4)
	_check(again.restore_save_state(exported), "%s re-export should restore" % path, failures)
	var exported_again := JSON.parse_string(JSON.stringify(again.export_save_state())) as Dictionary
	_check(exported == exported_again, "%s should round-trip stably after migration" % path, failures)

	# Corruption fails closed: drop a required section, then break a type.
	var target := DepartmentSimulation.new(3, 4)
	var before := JSON.stringify(target.export_save_state())
	var truncated := state.duplicate(true)
	truncated.erase("workers")
	_check(not target.restore_save_state(truncated), "%s without workers should be rejected" % path, failures)
	_check(not target.last_restore_rejection().is_empty(), "%s truncated rejection should name its check" % path, failures)
	var mistyped := state.duplicate(true)
	mistyped["revenue_cents"] = "lots"
	_check(not target.restore_save_state(mistyped), "%s with a string fund should be rejected" % path, failures)
	var future := state.duplicate(true)
	future["state_version"] = DepartmentSimulation.SAVE_STATE_VERSION + 1
	_check(not target.restore_save_state(future), "%s claiming a future schema should be rejected" % path, failures)
	_check(JSON.stringify(target.export_save_state()) == before, "%s rejections should leave the target untouched" % path, failures)


func _fixture_paths() -> Array[String]:
	var paths: Array[String] = []
	for file in DirAccess.get_files_at(FIXTURE_DIR):
		if file.begins_with("simulation_v") and file.ends_with(".json"):
			paths.append("%s/%s" % [FIXTURE_DIR, file])
	paths.sort()
	return paths


func _check(condition: bool, message: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(message)
