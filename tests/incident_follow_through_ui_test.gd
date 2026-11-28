extends SceneTree


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var failures: Array[String] = []
	var test_viewport := SubViewport.new()
	test_viewport.size = Vector2i(390, 844)
	test_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(test_viewport)
	var office := Office.new()
	test_viewport.add_child(office)
	await process_frame
	await process_frame
	var simulation := office.get("_simulation") as DepartmentSimulation
	simulation._decision_serial = 3
	simulation._record_standard_incident_response(&"ledger_molt", &"patch", 1, 1)
	simulation._record_standard_incident_response(&"wellness_request", &"grant_breaks", 1, 2)
	simulation._record_standard_incident_response(&"credit_town_hall", &"credit_layers", 1, 3)
	office.call("_on_snapshot_changed", simulation.snapshot())
	await process_frame
	var memory := simulation.incident_follow_through_snapshot(&"calendar_overflow")
	var decision := {
		"serial": 4,
		"kind": &"incident",
		"id": &"calendar_overflow",
		"day": 1,
		"eyebrow": "INCIDENT / AUTO-PAUSED / 11:30 AM",
		"title": "THE ROOSTERS HAVE SCHEDULED A MEETING ABOUT MEETINGS",
		"body": "Every manager has added a status sync to explain why the flock has too many status syncs.",
		"case_memory": memory,
		"options": simulation._incident_choices(&"calendar_overflow"),
	}
	# Keep the fixture authoritative so the selected response can exercise the
	# real synchronous simulation -> Office resolution feedback chain.
	simulation._decision_serial = 4
	simulation.pending_decision = decision.duplicate(true)
	simulation.shift_phase = DepartmentSimulation.ShiftPhase.AWAITING_INCIDENT
	office.call("_on_decision_requested", decision)
	await process_frame
	var body := office.find_child("DecisionBody", true, false) as Label
	var attend_button := office.find_child("DecisionOption_attend_status_sync", true, false) as Button
	var options := office.find_child("DecisionOptions", true, false) as GridContainer
	var decision_panel := office.find_child("ManagementDecisionCard", true, false) as PanelContainer
	var decision_preview := office.find_child("DecisionPreview", true, false) as Label
	var confirm_button := office.find_child("ConfirmDecisionButton", true, false) as Button
	var stay_paused_button := office.find_child("ResolveStayPausedButton", true, false) as Button
	var precedent_label := office.find_child("FlockwatchTodayPrecedent", true, false) as Label
	var flockwatch_navigation := office.get("_flockwatch_navigation") as FlockwatchNavigation
	var diagnostic := office.call("_pending_decision_diagnostic_state") as Dictionary
	var diagnostic_memory := diagnostic.get("case_memory", {}) as Dictionary
	_check(
		options != null
		and options.columns == 1
		and decision_panel != null
		and decision_panel.custom_minimum_size.x <= 338.0
		and decision_panel.get_global_rect().position.x >= -0.5
		and decision_panel.get_global_rect().end.x <= 390.5,
		"390x844 incident decisions should stack readable touch cards inside the portrait viewport (columns=%s minimum=%s rect=%s)" % [
			options.columns if options != null else -1,
			decision_panel.custom_minimum_size if decision_panel != null else Vector2.ZERO,
			decision_panel.get_global_rect() if decision_panel != null else Rect2(),
		],
		failures,
	)
	_check(
		int(office.call("_decision_option_column_count", &"incident", &"", 2, 760.0)) == 2
		and int(office.call("_decision_option_column_count", &"directive", &"", 3, 940.0)) == 3,
		"desktop incident and directive decisions should retain their efficient multi-column layouts",
		failures,
	)
	_check(
		body != null
		and "PIVOT OPPORTUNITY" in body.text
		and "PRIOR CREDIT FILE / LAYERS NAMED" in body.text
		and "attending every sync worth +2 more farmer favor" in body.text,
		"the incident card should present the prior case and its exact causal bonus",
		failures,
	)
	_check(
		attend_button != null
		and "PIVOT OPPORTUNITY // ACTIVE" in attend_button.tooltip_text
		and "+10 farmer favor" in attend_button.tooltip_text,
		"the affected response card should identify the active pivot and its exact modified total",
		failures,
	)
	if attend_button != null:
		attend_button.emit_signal("pressed")
		await process_frame
	_check(
		decision_preview != null
		and body != null
		and not body.is_visible_in_tree()
		and "Gain executive favor; lose production time" not in decision_preview.text
		and "ACTIVE BONUS" in decision_preview.text
		and "-7% speed this shift" in decision_preview.text
		and "+10 farmer favor" in decision_preview.text
		and "NEXT CLAIM" in decision_preview.text
		and "meeting minutes discount CREDIT THE LAYERS from $10 to $6" in decision_preview.text,
		"compact selection should retire repeated setup prose but retain exact current and future consequences [body_vis=%s text=%s]" % [body.is_visible_in_tree() if body else null, decision_preview.text if decision_preview else ""],
		failures,
	)
	_check(
		confirm_button != null
		and stay_paused_button != null
		and confirm_button.get_global_rect().end.y <= 844.5
		and stay_paused_button.get_global_rect().end.y <= 844.5,
		"both incident authorization paths should remain visible without scrolling after a portrait selection",
		failures,
	)
	_check(
		precedent_label != null
		and precedent_label.visible
		and "OPEN PRECEDENTS" in precedent_label.text
		and "NEXT MEETING OVERFLOW" in precedent_label.text
		and "NEXT FEED SHORTFALL" in precedent_label.text
		and "NEXT FARMER STORY" in precedent_label.text
		and "PIVOT OPPORTUNITY" in precedent_label.text
		and "from +8 to +10 farmer favor" in precedent_label.text,
		"Flockwatch Today should retain all three bounded open precedents without another menu",
		failures,
	)
	_check(
		flockwatch_navigation != null
		and "Open pivot opportunity for NEXT MEETING OVERFLOW" in flockwatch_navigation.accessible_text(),
		"Flockwatch narration should announce the newest open precedent on its Today page",
		failures,
	)
	_check(
		StringName(diagnostic_memory.get("id", &"")) == &"layer_results_to_syncs"
		and StringName(diagnostic_memory.get("affected_option_id", &"")) == &"attend_status_sync",
		"diagnostics should expose sanitized structured case memory for Web narration",
		failures,
	)
	var diagnostic_options := diagnostic.get("options", []) as Array
	_check(
		diagnostic_options.size() == 2
		and bool((diagnostic_options[1] as Dictionary).get("case_memory_active", false))
		and String(((diagnostic_options[1] as Dictionary).get("precedent", {}) as Dictionary).get("target_label", "")) == "NEXT CREDIT TOWN HALL",
		"decision diagnostics should expose the active pivot and selected response precedent for Web narration",
		failures,
	)

	if "--capture-incident-follow-through" in OS.get_cmdline_user_args():
		DirAccess.make_dir_recursive_absolute("res://output/web-game/incident-follow-through-v1")
		await process_frame
		var image := test_viewport.get_texture().get_image()
		image.save_png("res://output/web-game/incident-follow-through-v1/case-memory.png")

	if confirm_button != null:
		confirm_button.emit_signal("pressed")
		await process_frame
		await process_frame
	var ticker_label := office.get("_ticker_label") as Label
	var status_history := office.get("_status_history") as Array[String]
	var audio_feedback := office.get("_audio_feedback") as OfficeAudioFeedback
	var feedback_snapshot := audio_feedback.feedback_snapshot() if audio_feedback != null else {}
	var accessible_resolution := (
		flockwatch_navigation.accessible_text()
		if flockwatch_navigation != null else
		""
	)
	_check(
		ticker_label != null
		and "PRECEDENT FILED / NEXT CREDIT TOWN HALL" in ticker_label.text
		and "from $10 to $6" in ticker_label.text,
		"authorization should confirm the exact filed precedent in the existing status surface",
		failures,
	)
	_check(
		not status_history.is_empty()
		and "PRECEDENT FILED / NEXT CREDIT TOWN HALL" in status_history[0],
		"the existing shift record should durably retain the precedent filing without another overlay",
		failures,
	)
	_check(
		# This resolution also cashes an active case pivot, whose cue replaces the
		# ordinary precedent stamp (one cue per resolution, never both).
		String(feedback_snapshot.get("last_cue", "")) in ["precedent_filed", "case_pivot"]
		and int(feedback_snapshot.get("active_voice_count", 0)) <= 1,
		"a precedent resolution should use one distinct pooled confirmation cue [%s]" % feedback_snapshot,
		failures,
	)
	_check(
		precedent_label != null
		and "OPEN PRECEDENT" in precedent_label.text
		and "NEXT CREDIT TOWN HALL" in precedent_label.text
		and "NEXT FEED SHORTFALL" in precedent_label.text
		and "NEXT FARMER STORY" in precedent_label.text
		and "from $10 to $6" in precedent_label.text,
		"Flockwatch Today should replace only the consumed pair while retaining the other two precedents",
		failures,
	)
	_check(
		"Latest notice:" in accessible_resolution
		and "PRECEDENT FILED / NEXT CREDIT TOWN HALL" in accessible_resolution
		and "Open pivot opportunity for NEXT CREDIT TOWN HALL" in accessible_resolution,
		"assistive narration should confirm both the filed receipt and the newly open precedent",
		failures,
	)
	office.queue_free()
	test_viewport.queue_free()
	await process_frame
	if failures.is_empty():
		print("INCIDENT_FOLLOW_THROUGH_UI_TEST_PASSED card=true preview=true resolution=true responsive=390x844+desktop audio=precedent_filed")
		quit(0)
		return
	for failure in failures:
		push_error("INCIDENT_FOLLOW_THROUGH_UI_TEST_FAILED: %s" % failure)
	quit(1)


func _check(condition: bool, message: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(message)
