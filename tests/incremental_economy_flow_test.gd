extends SceneTree


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var sim := DepartmentSimulation.new(1701, 4, 4242)
	sim.enable_continuous_economy()
	_check(sim.continuous_economy_mode, "continuous economy mode should activate", failures)
	_check(sim.office_capacity == 1 and sim.active_worker_count() == 1, "continuous economy should start with 1 hen on Square 1", failures)
	_check(sim.shift_phase == DepartmentSimulation.ShiftPhase.RUNNING, "continuous economy should start directly in RUNNING without directive stop", failures)
	_check(sim.pending_decision.is_empty(), "continuous economy must clear blocking pending_decision modals", failures)

	# Advance across an entire workday (past 11am, 2pm, and 5pm) with 1 starting hen and verify zero rigid stops!
	for _tick in 300:
		sim.advance_tick(false)
		if sim.shift_phase != DepartmentSimulation.ShiftPhase.RUNNING or not sim.pending_decision.is_empty():
			failures.append("continuous economy hit a rigid stop at minute %d (phase=%d)" % [sim.minute_of_day, sim.shift_phase])
			break
	_check(sim.day >= 2, "continuous economy should roll over seamlessly to Day 2+ without stopping", failures)
	_check(sim.eggs_total > 0, "solo starting hen should produce eggs continuously across all lanes", failures)

	var boost_res := sim.perform_floor_toy_action(&"click_peck_boost", 0)
	_check(bool(boost_res.get("accepted", false)), "clicking a working hen should grant an instant peck boost", failures)

	# Live 3D Office scene verification: 6 uniform squares, no partition wall, 1 -> 2 -> 3 -> 4 -> 5 -> 6!
	root.size = Vector2i(1280, 800)
	var office := Office.new()
	root.add_child(office)
	await process_frame
	var toys := office.find_child("OfficeFloorToys", true, false)
	toys.call("boot_continuous_economy")
	await process_frame

	var live_sim := office.get("_simulation") as DepartmentSimulation
	var views := office.get("_worker_views") as Dictionary
	var workstations := office.get("_workstations_by_index") as Dictionary
	var partition := office.get("_west_lease_partition") as Node3D
	var plots_root := office.find_child("UniformHenPlotGrid", true, false) as Node3D

	_check(
		plots_root != null and plots_root.visible and plots_root.get_child_count() == 6,
		"all 6 uniform individual hen plot squares should render on the coop floor",
		failures,
	)
	_check(
		partition == null or not partition.visible,
		"west partition wall must be hidden so all 6 squares share one open coop grid",
		failures,
	)
	_check(
		live_sim.office_capacity == 1
		and views.size() == 1
		and _visible_workstation_count(workstations) == 1
		and (workstations[0] as Node3D).visible,
		"starting floor should show exactly 1 active square, 1 desk, and 1 hen (1/6)",
		failures,
	)

	live_sim.revenue_cents = 200000
	var buy_btn := office.find_child("BuyIncremental_expand_flock", true, false) as Button
	for target_count in [2, 3, 4, 5, 6]:
		buy_btn.pressed.emit()
		await process_frame
		_check(
			live_sim.office_capacity == target_count
			and views.size() == target_count
			and _visible_workstation_count(workstations) == target_count
			and (workstations[target_count - 1] as Node3D).visible
			and (partition == null or not partition.visible),
			"Expand Flock step should unlock Square %d with matching desk & hen (%d/6)" % [target_count, target_count],
			failures,
		)

	_check(
		buy_btn.text == "MAX" and buy_btn.disabled,
		"Expand Flock should reach MAX once all 6 squares are active",
		failures,
	)

	# Verify Settings Clear & Restart Coop resets cleanly back to Square 1 (1/6, $25.00)
	office.call("_on_settings_requested")
	await process_frame
	var settings_reset_btn := office.find_child("SettingsClearRestartButton", true, false) as Button
	_check(settings_reset_btn != null, "Settings should expose SettingsClearRestartButton", failures)
	if settings_reset_btn != null:
		settings_reset_btn.pressed.emit()
		settings_reset_btn.pressed.emit()
		await process_frame
		_check(
			live_sim.day == 1
			and live_sim.revenue_cents == 2500
			and live_sim.office_capacity == 1
			and views.size() == 1
			and _visible_workstation_count(workstations) == 1
			and buy_btn.text != "MAX",
			"confirmed Clear & Restart must reset coop to Day 1, $25.00, and Square 1 (1/6)",
			failures,
		)

	office.queue_free()
	await process_frame

	if not failures.is_empty():
		for f in failures:
			push_error("INCREMENTAL_ECONOMY_FLOW_TEST_FAILED: %s" % f)
		quit(1)
		return
	print("INCREMENTAL_ECONOMY_FLOW_TEST_PASSED day=%d eggs=%d squares=1->2->3->4->5->6" % [sim.day, sim.eggs_total])
	quit(0)


func _visible_workstation_count(workstations: Dictionary) -> int:
	var count := 0
	for k in workstations.keys():
		var ws := workstations[k] as Node3D
		if ws != null and ws.visible:
			count += 1
	return count


func _check(cond: bool, msg: String, failures: Array[String]) -> void:
	if not cond:
		failures.append(msg)
