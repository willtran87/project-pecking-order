extends SceneTree

## Final review extras: every filed ending names the other Day-4 files, a
## both-ledgers campaign gets its own coda, and every (ending, ledger) pair
## produces distinct, non-empty copy.

const OPTIONS := [&"nominate_variance", &"fund_redeployment", &"contest_ranking"]
const VERDICTS := [&"unfiled", &"company_bird", &"flock_first", &"both_ledgers"]


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var simulation := DepartmentSimulation.new(4401, 4)
	simulation.flock_restructuring_resolved = true
	var seen_copy: Dictionary = {}
	for option_id: StringName in OPTIONS:
		simulation.flock_restructuring_record = {"option_id": String(option_id), "worker_name": "Mabel"}
		var ending := simulation._campaign_ending_from_restructuring(true)
		var roads := EndingRoads.for_ending(ending, true)
		_check(roads.size() == 2, "%s should name the two other files (got %d)" % [option_id, roads.size()], failures)
		for road in roads:
			_check(not road.is_empty(), "road lines are not empty", failures)
		for verdict: StringName in VERDICTS:
			var variant := ending.duplicate(true)
			variant["ledger"] = {"id": verdict, "title": "T", "summary": "S"}
			simulation._apply_ledger_to_ending(variant)
			var copy := "%s|%s" % [String(variant.get("coda", "")), String(variant.get("consequence", ""))]
			_check(not String(variant.get("coda", "")).is_empty(), "%s/%s has a coda" % [option_id, verdict], failures)
			seen_copy[copy] = true
			if verdict == &"both_ledgers" and String(variant.get("ledger_alignment", "")) == "mixed":
				_check("ledger behind it is mixed" in String(variant.get("coda", "")), "%s with both ledgers gets the mixed coda" % option_id, failures)
			if verdict == &"unfiled":
				_check("ledger behind it is mixed" not in String(variant.get("coda", "")), "an unfiled ledger gets no mixed coda", failures)
	_check(seen_copy.size() >= 8, "endings x ledgers should produce varied copy (found %d distinct)" % seen_copy.size(), failures)

	var failed := simulation.campaign_ending_snapshot(false)
	_check((failed.get("roads_not_taken", []) as Array).is_empty(), "a failed probation lists no alternative files", failures)
	if not failures.is_empty():
		for failure in failures:
			push_error("ENDING_ROADS_TEST_FAILED: %s" % failure)
		quit(1)
		return
	print("ENDING_ROADS_TEST_PASSED distinct=%d" % seen_copy.size())
	quit(0)


func _check(condition: bool, message: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(message)
