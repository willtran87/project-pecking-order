extends SceneTree

## Performance and schema budgets that should fail loudly when they regress.
## - snapshot(): median under SNAPSHOT_BUDGET_MSEC (local ~22 ms after the
##   2026-11-27 memo pass; the budget leaves headroom for shared CI runners)
## - a save fixture exists for the current SAVE_STATE_VERSION

const SNAPSHOT_BUDGET_MSEC := 60.0
const SAMPLES := 15


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var simulation := DepartmentSimulation.new(290719)
	simulation.select_directive(&"shell_assurance")
	for worker in simulation.workers:
		if worker.employed:
			simulation.set_worker_at_workstation(worker.id, true)
	for _tick in 40:
		if simulation.shift_phase == DepartmentSimulation.ShiftPhase.RUNNING:
			simulation.advance_tick()
	simulation.snapshot()
	var samples: Array[float] = []
	for _sample in SAMPLES:
		var started := Time.get_ticks_usec()
		simulation.snapshot()
		samples.append(float(Time.get_ticks_usec() - started) / 1000.0)
	samples.sort()
	var median := samples[samples.size() / 2]
	_check(median <= SNAPSHOT_BUDGET_MSEC, "snapshot() median %.1f ms exceeds the %.0f ms budget" % [median, SNAPSHOT_BUDGET_MSEC], failures)

	var fixture := "res://tests/fixtures/saves/simulation_v%d_midshift.json" % DepartmentSimulation.SAVE_STATE_VERSION
	_check(FileAccess.file_exists(fixture), "bumping SAVE_STATE_VERSION needs a fixture: %s (see design/ARCHITECTURE.md)" % fixture, failures)
	if not failures.is_empty():
		for failure in failures:
			push_error("SNAPSHOT_BUDGET_TEST_FAILED: %s" % failure)
		quit(1)
		return
	print("SNAPSHOT_BUDGET_TEST_PASSED median_ms=%.1f" % median)
	quit(0)


func _check(condition: bool, message: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(message)
