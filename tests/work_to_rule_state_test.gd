extends SceneTree

## WorkToRuleState lifecycle, typed record round trip and save validation.


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var state := WorkToRuleState.new()

	# Petition denied on day 2 schedules day 3; a second action queues behind it.
	_check(state.schedule(&"petition_denied", 1, "Pip", 2, 3, 2), "a next-day action should schedule", failures)
	_check(state.active_day == 3 and state.record.status == &"scheduled", "the first action takes the active slot", failures)
	_check(not state.is_active(2) and is_equal_approx(state.work_multiplier(2), 1.0), "a scheduled action does not slow today", failures)
	_check(state.schedule(&"petition_denied", 1, "Pip", 2, 3, 2), "re-filing the same day is idempotent", failures)
	_check(not state.schedule(&"compact_breached", 2, "Dot", 2, 4, 2), "a different day cannot queue before the active day runs", failures)

	state.activate_for_day(3)
	_check(state.is_active(3) and state.record.status == &"active", "the action activates on its day", failures)
	_check(
		is_equal_approx(state.work_multiplier(3), DepartmentSimulation.WORK_TO_RULE_WORK_MULTIPLIER)
		and is_equal_approx(state.crack_modifier(3), DepartmentSimulation.WORK_TO_RULE_CRACK_MODIFIER),
		"an active action applies the tuned modifiers",
		failures,
	)
	_check(state.schedule(&"compact_breached", 2, "Dot", 2, 4, 3), "a later action queues behind the active day", failures)
	_check(state.queued_day == 4 and state.queued_record.sponsor_worker_name == "Dot", "the queued slot holds the second action", failures)

	var saved := JSON.parse_string(JSON.stringify(state.to_save_data())) as Dictionary
	var restored := WorkToRuleState.validated(saved, 3, 6)
	_check(restored != null, "a live mid-action slice should validate", failures)
	if restored != null:
		_check(JSON.parse_string(JSON.stringify(restored.to_save_data())) == saved, "the typed slice should round-trip exactly", failures)

	var finished := state.finish_day(3, 3)
	_check(bool(finished.get("completed", false)) and int(finished.get("day", 0)) == 3, "finishing returns the completed snapshot", failures)
	_check(state.active_day == 0 and state.record.status == &"completed" and state.record.completed_day == 3, "the record closes as completed", failures)
	_check((state.record_dictionary() as Dictionary).has("completed_day"), "completed records carry completed_day", failures)
	_check(state.finish_day(3, 3).is_empty(), "finishing twice is a no-op", failures)
	state.activate_for_day(4)
	_check(state.active_day == 4 and state.queued_day == 0 and state.record.sponsor_worker_name == "Dot", "the queued action is promoted on its day", failures)

	# Validation fails closed without touching anything.
	var bad_trigger := saved.duplicate(true)
	(bad_trigger["last_work_to_rule_record"] as Dictionary)["trigger"] = "strike"
	_check(WorkToRuleState.validated(bad_trigger, 3, 6) == null, "unknown triggers are rejected", failures)
	var mismatched_day := saved.duplicate(true)
	mismatched_day["work_to_rule_day"] = 4
	_check(WorkToRuleState.validated(mismatched_day, 3, 6) == null, "a day that disagrees with its record is rejected", failures)
	var fractional := saved.duplicate(true)
	fractional["queued_work_to_rule_day"] = 4.5
	_check(WorkToRuleState.validated(fractional, 3, 6) == null, "fractional days are rejected", failures)
	var orphan_queue := saved.duplicate(true)
	orphan_queue["queued_work_to_rule_record"] = {}
	_check(WorkToRuleState.validated(orphan_queue, 3, 6) == null, "a queued day without its record is rejected", failures)
	_check(WorkToRuleState.validated(saved, 3, 2) == null, "sponsors outside the roster are rejected", failures)
	var empty := WorkToRuleState.new().to_save_data()
	_check(WorkToRuleState.validated(empty, 1, 6) != null, "an empty slice is valid", failures)

	if not failures.is_empty():
		for failure in failures:
			push_error("WORK_TO_RULE_STATE_TEST_FAILED: %s" % failure)
		quit(1)
		return
	print("WORK_TO_RULE_STATE_TEST_PASSED")
	quit(0)


func _check(condition: bool, message: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(message)
