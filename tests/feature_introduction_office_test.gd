extends SceneTree

## The live Office applies the probation feature schedule at its chokepoints:
## retired Playbook dropdowns stay permanently hidden, Feed Party / overtime
## arrive on shift 2, Flock Ties / Operations / Records on shift 3, and Capital
## on shift 4.


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var failures: Array[String] = []
	var office := Office.new()
	root.add_child(office)
	await process_frame
	await process_frame
	(office.get("_campaign_ui") as ProbationCampaignUI).show_title(false)
	(office.find_child("NewCampaignButton", true, false) as Button).pressed.emit()
	await process_frame
	await process_frame
	(office.find_child("FirstClutchReturnToHen", true, false) as Button).pressed.emit()
	await process_frame
	office.call("_select_decision_option_by_index", 2)
	office.call("_on_decision_confirm_pressed")
	await process_frame
	var dialogue := office.get("_character_dialogue_ui") as CharacterDialogueUI
	while dialogue.is_blocking():
		dialogue.dismiss_current()
		await process_frame
	var simulation := office.get("_simulation") as DepartmentSimulation
	office.call("_apply_snapshot_presentation", simulation.snapshot())
	await process_frame

	_check(simulation.day == 1, "fixture should be on probation shift 1", failures)
	_check(not bool(office.call("_feature_introduced", &"plan_menu")), "retired PLAN menu stays disabled on shift 1", failures)
	_check(
		not (office.get("_active_playbook_button") as Control).visible,
		"the retired PLAN button stays hidden",
		failures,
	)
	_check(
		not bool(office.call("_open_shift_challenge_choices", "workshop")),
		"the retired Career Workshop cannot open",
		failures,
	)
	office.call("_open_flock_ties")
	_check(office.get("_flock_ties_ui") == null, "Flock Ties cannot open on shift 1", failures)
	_check(
		not (office.get("_feed_button") as Control).visible
		and not (office.get("_overtime_button") as Control).visible,
		"Feed Party and overtime controls stay hidden on shift 1",
		failures,
	)
	var hidden_pages := office.call("_scheduled_flockwatch_hidden_pages") as Array
	_check(
		FlockwatchNavigation.PAGE_CAPITAL in hidden_pages
		and FlockwatchNavigation.PAGE_OPERATIONS in hidden_pages,
		"Capital and Operations pages are scheduled for later shifts",
		failures,
	)

	# Shift 2: Feed Party and Overtime arrive; retired PLAN stays off.
	simulation.day = 2
	_check(
		bool(office.call("_feature_introduced", &"feed_party"))
		and bool(office.call("_feature_introduced", &"overtime"))
		and not bool(office.call("_feature_introduced", &"plan_menu"))
		and not bool(office.call("_feature_introduced", &"flock_ties")),
		"shift 2 introduces Feed Party and Overtime while holding Shift 3 tools",
		failures,
	)

	# Shift 3: Flock Ties, Operations, and Records join; Capital waits for Shift 4.
	simulation.day = 3
	_check(
		bool(office.call("_feature_introduced", &"flock_ties"))
		and (office.call("_scheduled_flockwatch_hidden_pages") as Array) == [FlockwatchNavigation.PAGE_CAPITAL],
		"shift 3 introduces the remaining floor layers but still holds capital",
		failures,
	)

	# Shift 4: the capital layer (facilities, treasury terms, campus) arrives.
	simulation.day = 4
	_check(
		bool(office.call("_feature_introduced", &"capital_blueprint"))
		and (office.call("_scheduled_flockwatch_hidden_pages") as Array).is_empty(),
		"shift 4 introduces capital and the build plan",
		failures,
	)

	# Opting out shows scheduled features on shift 1 while keeping retired menus off.
	simulation.day = 1
	office.progressive_feature_introduction = false
	_check(
		bool(office.call("_feature_introduced", &"feed_party"))
		and bool(office.call("_feature_introduced", &"flock_ties"))
		and not bool(office.call("_feature_introduced", &"plan_menu"))
		and (office.call("_scheduled_flockwatch_hidden_pages") as Array).is_empty(),
		"switching the schedule off restores active layers immediately while keeping retired menus off",
		failures,
	)

	if not failures.is_empty():
		for failure in failures:
			push_error("FEATURE_INTRODUCTION_OFFICE_TEST_FAILED: %s" % failure)
		quit(1)
		return
	print("FEATURE_INTRODUCTION_OFFICE_TEST_PASSED")
	quit(0)


func _check(condition: bool, message: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(message)
