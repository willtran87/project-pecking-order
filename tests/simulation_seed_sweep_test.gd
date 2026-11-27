extends SceneTree

## Property-style sweep: many seeds, every morning policy, two full shifts
## with automatic choices. Instead of frozen numbers it checks invariants that
## must hold for any tuning:
##   - every shift reaches review within a bounded number of ticks (no hang)
##   - money and stats stay finite and inside their legal ranges
##   - egg totals add up
##   - a review checkpoint round-trips exactly
## Add seeds freely; do not add expected literals.

const SEEDS := [11, 23, 37, 41, 59, 73, 89, 97, 113, 131, 149, 167]
const SHIFTS := 2
const MAX_TICKS_PER_SHIFT := 600
const MAX_DECISIONS_PER_SHIFT := 12


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var runs := 0
	for seed_index in SEEDS.size():
		var seed: int = SEEDS[seed_index]
		var directive: StringName = DepartmentSimulation.DIRECTIVE_ORDER[seed_index % DepartmentSimulation.DIRECTIVE_ORDER.size()]
		var sim := DepartmentSimulation.new(seed, 4)
		for shift in SHIFTS:
			var label := "seed %d shift %d (%s)" % [seed, shift + 1, directive]
			if shift > 0 and not sim.begin_next_shift_briefing():
				_resolve_pending(sim, label, failures)
				if not sim.begin_next_shift_briefing():
					failures.append("%s: could not open the next shift briefing" % label)
					break
			if not sim.select_directive(directive):
				failures.append("%s: directive was not accepted in phase %d" % [label, sim.shift_phase])
				break
			if not _run_to_review(sim, label, failures):
				break
			_check_invariants(sim, label, failures)
			_check_round_trip(sim, label, failures)
			runs += 1
	if not failures.is_empty():
		for failure in failures.slice(0, 40):
			push_error("SIMULATION_SEED_SWEEP_TEST_FAILED: %s" % failure)
		quit(1)
		return
	print("SIMULATION_SEED_SWEEP_TEST_PASSED seeds=%d shifts=%d" % [SEEDS.size(), runs])
	quit(0)


func _run_to_review(sim: DepartmentSimulation, label: String, failures: Array[String]) -> bool:
	var ticks := 0
	var decisions := 0
	while sim.shift_phase != DepartmentSimulation.ShiftPhase.REVIEW:
		match sim.shift_phase:
			DepartmentSimulation.ShiftPhase.RUNNING:
				sim.advance_tick()
				ticks += 1
			_:
				if not _resolve_pending(sim, label, failures):
					failures.append("%s: stuck in phase %d with no resolvable decision" % [label, sim.shift_phase])
					return false
				decisions += 1
		if ticks > MAX_TICKS_PER_SHIFT or decisions > MAX_DECISIONS_PER_SHIFT:
			failures.append("%s: did not reach review (ticks=%d decisions=%d)" % [label, ticks, decisions])
			return false
	return true


## Resolves whatever decision is pending with the cheapest affordable option.
func _resolve_pending(sim: DepartmentSimulation, label: String, failures: Array[String]) -> bool:
	var decision := sim.pending_decision_snapshot()
	if decision.is_empty():
		return sim.shift_phase != DepartmentSimulation.ShiftPhase.AWAITING_INCIDENT
	var best_id: StringName = &""
	var best_cost := 1 << 40
	for option_value in decision.get("options", []):
		var option := option_value as Dictionary
		if not bool(option.get("available", true)):
			continue
		var cost := int(option.get("cost_cents", 0))
		if cost < best_cost and cost <= sim.revenue_cents:
			best_cost = cost
			best_id = StringName(option.get("id", &""))
	if best_id == &"":
		failures.append("%s: decision %s offered no affordable option" % [label, String(decision.get("kind", "?"))])
		return false
	return sim.resolve_decision(int(decision.get("serial", -1)), best_id)


func _check_invariants(sim: DepartmentSimulation, label: String, failures: Array[String]) -> void:
	_expect(sim.revenue_cents >= 0, "%s: Feed Fund went negative (%d)" % [label, sim.revenue_cents], failures)
	_expect(sim.wage_arrears_cents >= 0, "%s: wage arrears negative" % label, failures)
	_expect(sim.spendable_fund_cents() >= 0 and sim.spendable_fund_cents() <= sim.revenue_cents, "%s: spendable outside 0..fund" % label, failures)
	_expect(sim.eggs_total >= sim.golden_eggs + sim.cracked_eggs, "%s: golden + cracked exceed total eggs" % label, failures)
	_expect(sim.eggs_today <= sim.eggs_total, "%s: eggs today exceed lifetime eggs" % label, failures)
	for value_name in ["compliance", "executive_confidence", "solidarity"]:
		var value := float(sim.get(value_name))
		_expect(is_finite(value) and value >= 0.0 and value <= 100.0, "%s: %s out of range (%s)" % [label, value_name, value], failures)
	for worker: ChickenState in sim.workers:
		for stat in ["fatigue", "stress", "morale", "manager_trust", "grievance"]:
			var stat_value := float(worker.get(stat))
			_expect(is_finite(stat_value) and stat_value >= 0.0 and stat_value <= 100.0, "%s: %s %s out of range (%s)" % [label, worker.display_name, stat, stat_value], failures)


func _check_round_trip(sim: DepartmentSimulation, label: String, failures: Array[String]) -> void:
	var state: Dictionary = JSON.parse_string(JSON.stringify(sim.export_save_state()))
	var restored := DepartmentSimulation.new(1, 4)
	if not restored.restore_save_state(state):
		failures.append("%s: review checkpoint rejected at %s" % [label, restored.last_restore_rejection()])
		return
	var again: Dictionary = JSON.parse_string(JSON.stringify(restored.export_save_state()))
	_expect(state == again, "%s: review checkpoint does not round-trip" % label, failures)


func _expect(condition: bool, message: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(message)
