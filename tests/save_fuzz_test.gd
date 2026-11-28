extends SceneTree

## Seeded fuzzing of the v30 fixture save. Each case mutates one value deep in
## the save (wrong type, out of range, deleted, or random). A restore must
## either succeed and round-trip exactly, or reject without touching the live
## simulation. Never crash.

const FIXTURE := "res://tests/fixtures/saves/simulation_v30_midshift.json"
const CASES := 500
const SEED := 20261128


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var source := JSON.parse_string(FileAccess.get_file_as_string(FIXTURE)) as Dictionary
	if source == null or source.is_empty():
		push_error("SAVE_FUZZ_TEST_FAILED: fixture missing")
		quit(1)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var accepted := 0
	var rejected := 0
	for case_index in CASES:
		var mutated := source.duplicate(true)
		var description := _mutate(mutated, rng)
		var sim := DepartmentSimulation.new(7, 4)
		var before := JSON.stringify(sim.export_save_state())
		var ok := sim.restore_save_state(JSON.parse_string(JSON.stringify(mutated)) as Dictionary)
		if ok:
			accepted += 1
			var first: Dictionary = JSON.parse_string(JSON.stringify(sim.export_save_state()))
			var again_sim := DepartmentSimulation.new(7, 4)
			if not again_sim.restore_save_state(first):
				failures.append("case %d (%s): accepted save did not reload (%s)" % [case_index, description, again_sim.last_restore_rejection()])
			elif JSON.parse_string(JSON.stringify(again_sim.export_save_state())) != first:
				failures.append("case %d (%s): accepted save does not round-trip" % [case_index, description])
		else:
			rejected += 1
			if JSON.stringify(sim.export_save_state()) != before:
				failures.append("case %d (%s): a rejected save changed the live simulation" % [case_index, description])
		if failures.size() > 10:
			break
	if rejected == 0:
		failures.append("no mutation was rejected; the fuzzer is not reaching the validators")
	if not failures.is_empty():
		for failure in failures:
			push_error("SAVE_FUZZ_TEST_FAILED: %s" % failure)
		quit(1)
		return
	print("SAVE_FUZZ_TEST_PASSED cases=%d accepted=%d rejected=%d" % [CASES, accepted, rejected])
	quit(0)


## Picks a random leaf (or container) in the save and corrupts it.
func _mutate(state: Dictionary, rng: RandomNumberGenerator) -> String:
	var container: Variant = state
	var path := "state"
	var key: Variant = null
	for _depth in rng.randi_range(1, 4):
		var keys: Array = (container as Dictionary).keys() if container is Dictionary else range((container as Array).size()) if container is Array else []
		if keys.is_empty():
			break
		key = keys[rng.randi_range(0, keys.size() - 1)]
		var child: Variant = container[key]
		path += ".%s" % str(key)
		if (child is Dictionary or child is Array) and rng.randf() < 0.7 and not (child as Variant is Array and (child as Array).is_empty()):
			if child is Dictionary and (child as Dictionary).is_empty():
				break
			container = child
			key = null
		else:
			break
	if key == null:
		return "no-op at %s" % path
	var choice := rng.randi_range(0, 5)
	match choice:
		0:
			if container is Dictionary:
				(container as Dictionary).erase(key)
				return "delete %s" % path
			container[key] = null
			return "null %s" % path
		1:
			container[key] = "corrupt"
			return "string %s" % path
		2:
			container[key] = -999999
			return "negative %s" % path
		3:
			container[key] = 1e12
			return "huge %s" % path
		4:
			container[key] = 0.5
			return "fraction %s" % path
		_:
			container[key] = {"unexpected": true}
			return "object %s" % path
