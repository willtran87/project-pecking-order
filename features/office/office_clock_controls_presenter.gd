class_name OfficeClockControlsPresenter
extends RefCounted

## The floor clock controls: who owns the current pause and why, the speed
## button copy, and Next Moment (advance safely to the next decision, review
## or Priority Peck window).
##
## Extracted from office.gd; holds no state of its own. Office keeps thin
## wrappers for the entry points other code calls.

var office: Office


func _init(owner_node: Office) -> void:
	office = owner_node


func _pause_context_state() -> Dictionary:
	if office._clock == null:
		return {"active": false}
	var clock_stopped := office._clock.speed_index == 0 or office._clock.interaction_hold_active()
	if not clock_stopped:
		return {"active": false}

	var owner_id: StringName = &"player"
	var owner_label := "PLAYER"
	var reason := "You paused the running shift."
	var next_action := "RESUME 1×"
	var resume_behavior := "manual"
	var speed_button_actionable: bool = (
		office._simulation != null
		and office._simulation.shift_phase == DepartmentSimulation.ShiftPhase.RUNNING
		and not office._feed_party_active
		and not office._blocking_management_surface_open()
		and (office._character_dialogue_ui == null or not office._character_dialogue_ui.is_blocking())
		and not office._focus_pause_active
	)

	if office._focus_pause_active:
		owner_id = &"window_focus"
		owner_label = "WINDOW"
		reason = "The game paused because another window or tab has focus."
		next_action = "RETURN TO GAME"
		resume_behavior = "automatic"
		speed_button_actionable = false
	else:
		var held_action := office._active_held_confirmation_primary_action_state()
		if not held_action.is_empty():
			owner_id = &"held_confirmation"
			owner_label = "FILING REVIEW"
			reason = "An irreversible filing is held for confirmation; no change has occurred."
			next_action = String(held_action.get("visible_label", "SAFE RETURN")).strip_edges()
			resume_behavior = "confirmation"
			speed_button_actionable = false
		elif office._settings_ui != null and office._settings_ui.is_open():
			var settings_action: Dictionary = office._settings_ui.primary_action_state()
			owner_id = &"settings"
			owner_label = "SETTINGS"
			reason = "Settings owns input while the floor remains safely stopped."
			next_action = String(settings_action.get("visible_label", "RETURN TO THE FLOOR")).strip_edges()
			resume_behavior = "return"
			speed_button_actionable = false
		else:
			var management_action := office._management_overlay_primary_action_state()
			if not management_action.is_empty():
				owner_id = &"management_file"
				owner_label = "MANAGEMENT FILE"
				reason = "A management filing owns input while authoritative time is held."
				next_action = String(management_action.get("visible_label", management_action.get("copy", "CONTINUE"))).strip_edges()
				resume_behavior = "confirmation"
				speed_button_actionable = false
			elif office._decision_host != null and office._decision_host.visible:
				var decision_action := office._decision_primary_action_state()
				var pending_kind := StringName(office._active_decision.get("kind", &"incident"))
				match pending_kind:
					&"incident":
						owner_id = &"incident"
						owner_label = "INCIDENT"
						reason = "An incident auto-paused the shift before any response was filed."
					Office.FIRST_CLUTCH_REINVESTMENT_KIND:
						owner_id = &"first_egg"
						owner_label = "FIRST EGG"
						reason = "The first-egg filing paused progression until its reward is recorded."
					&"directive":
						owner_id = &"flock_rule"
						owner_label = "FLOCK RULE"
						reason = "The morning rule must be filed before the shift can run."
					&"credit_allocation", &"major_event":
						owner_id = &"closing_file"
						owner_label = "CLOSING FILE"
						reason = "The closing file holds time until the flock's work is attributed."
					_:
						owner_id = &"decision"
						owner_label = "DECISION"
						reason = "A management decision holds time until a response is filed."
				next_action = String(decision_action.get("visible_label", decision_action.get("copy", "CHOOSE A RESPONSE"))).strip_edges()
				resume_behavior = "confirmation"
				speed_button_actionable = false
			elif office._campaign_ui != null and office._campaign_ui.is_modal_open():
				var campaign_action := office._campaign_modal_primary_action_state()
				owner_id = &"campaign_record"
				owner_label = office._campaign_modal_accessibility_name().to_upper()
				reason = "The campaign record owns progression while the office clock is safe."
				next_action = String(campaign_action.get("visible_label", campaign_action.get("copy", "CONTINUE"))).strip_edges()
				resume_behavior = "confirmation"
				speed_button_actionable = false
			elif office._day_review_scrim != null and office._day_review_scrim.visible:
				owner_id = &"shift_review"
				owner_label = "SHIFT REVIEW"
				reason = "The completed shift is frozen while its results and next plan are reviewed."
				if office._begin_next_shift_button != null and office._begin_next_shift_button.is_visible_in_tree():
					next_action = office._begin_next_shift_button.text.strip_edges()
				elif office._continue_shift_button != null and office._continue_shift_button.is_visible_in_tree():
					next_action = office._continue_shift_button.text.strip_edges()
				else:
					next_action = "CONTINUE REVIEW"
				resume_behavior = "confirmation"
				speed_button_actionable = false
			elif office._character_dialogue_ui != null and office._character_dialogue_ui.is_blocking():
				var dialogue_button := office._character_dialogue_ui.find_child("CharacterDialogueDismiss", true, false) as Button
				owner_id = &"flock_message"
				owner_label = "FLOCK MESSAGE"
				reason = "A flock message paused the shift so its consequence is not missed."
				next_action = dialogue_button.text.strip_edges() if dialogue_button != null else "FILE AWAY"
				resume_behavior = "automatic"
				speed_button_actionable = false
			elif office._feed_party_active:
				owner_id = &"feed_party"
				owner_label = "FEED PARTY"
				reason = "Feed Party attendance temporarily owns the clock."
				next_action = "WAIT FOR RETURN"
				resume_behavior = "automatic" if office._feed_party_previous_speed > 0 else "manual"
				speed_button_actionable = false

	if owner_id == &"player" and not office._next_moment_stop_reason.is_empty():
		owner_id = &"next_moment"
		owner_label = "NEXT MOMENT"
		reason = office._next_moment_stop_reason
		next_action = "PECK OR RESUME" if "PECK" in reason else "CONTINUE"
	if owner_id == &"player" and office._first_clutch_tracking_active() and not bool(office._first_clutch.get("specialty_routed", false)):
		owner_id = &"opening_route"
		owner_label = "READY TO ROUTE"
		reason = "The first route has not started. Route and Start begins automatic work."
		next_action = "ROUTE & START"
	if next_action.is_empty():
		next_action = "CONTINUE"
	var compact_action := next_action.to_upper().replace("  ", " ")
	if ":" in compact_action:
		compact_action = compact_action.get_slice(":", compact_action.get_slice_count(":") - 1).strip_edges()
	if compact_action.length() > 28:
		compact_action = compact_action.left(27).rstrip(" ,.;:") + "…"
	var accessible_text := "Pause owner: %s. %s Time and route progress are safe. Next action: %s." % [
		owner_label.capitalize(),
		reason,
		next_action.replace("  ", " "),
	]
	return {
		"active": true,
		"owner_id": String(owner_id),
		"owner_label": owner_label,
		"reason": reason,
		"next_action": next_action,
		"resume_behavior": resume_behavior,
		"speed_button_actionable": speed_button_actionable,
		"compact_copy": "PAUSED  ·  %s  ·  %s" % [owner_label, compact_action],
		"accessible_text": accessible_text,
	}


func _refresh_speed_button_copy(snapshot: Dictionary = {}) -> void:
	if office._speed_buttons.is_empty():
		return
	var pause_context := _pause_context_state()
	var paused := bool(pause_context.get("active", false))
	var resume_available := paused and bool(pause_context.get("speed_button_actionable", false))
	var controls_available: bool = (
		office._simulation != null
		and office._simulation.shift_phase == DepartmentSimulation.ShiftPhase.RUNNING
		and not office._feed_party_active
		and not office._blocking_management_surface_open()
		and (office._character_dialogue_ui == null or not office._character_dialogue_ui.is_blocking())
		and not office._focus_pause_active
	)
	var pause_label := "RESUME" if resume_available else "PAUSED"
	if office._time_label != null:
		var clock_copy := String(office._time_label.get_meta("clock_text", "8:00 AM"))
		office._time_label.set_meta("full_text", clock_copy)
		office._time_label.set_meta("compact_text", clock_copy)
		office._time_label.text = clock_copy
		office._refresh_clock_accessibility()
	var labels := [pause_label if paused else "PAUSE", "1×", "3×", "10×"]
	var pause_tooltip := String(pause_context.get(
		"accessible_text",
		"Resume simulation at normal 1× speed.",
	))
	var tooltips := [
		pause_tooltip if paused else "Pause simulation.",
		"Run simulation at normal 1× speed.",
		"Run simulation at fast 3× speed.",
		"Run simulation at ultra 10× speed.",
	]
	var limiting := office._clock != null and office._clock.precision_focus_limiting()
	for index in office._speed_buttons.size():
		var button := office._speed_buttons[index]
		button.disabled = not controls_available
		button.text = labels[index]
		button.tooltip_text = tooltips[index]
		button.accessibility_name = (
			"%s Press Space." % tooltips[index]
			if index == 0
			else tooltips[index]
		)
		if index == 0:
			button.set_meta("clock_action", &"resume" if resume_available else (&"blocked" if paused else &"pause"))
			button.set_meta("pause_owner_id", StringName(String(pause_context.get("owner_id", ""))))
			button.set_meta("pause_context", pause_context.duplicate(true))
		if limiting and index == office._clock.speed_index:
			# Show the speed actually running; the tooltip names the held choice.
			button.text = "1× HOLD"
			button.tooltip_text = (
				"%s remains selected. Inspecting this approaching Priority Peck "
				+ "temporarily holds the effective clock at 1×; the selected speed resumes automatically."
			) % labels[index]
	if office._compact_speed_menu != null:
		office._compact_speed_menu.disabled = not controls_available
		office._compact_speed_menu.text = (
			"PACE" if office._clock == null or paused else
			["PACE", "1× PACE", "3× PACE", "10× PACE"][office._clock.speed_index]
		)
	if office._next_moment_button != null:
		var next_hint := office._action_hint(Office.NEXT_MOMENT_ACTION)
		var primary_hint := next_hint.split(" / ", false)[0]
		var target_state := _next_moment_target_state(snapshot)
		var target_label := String(target_state.get(
			"label",
			"DECISION / PECK / REVIEW",
		))
		office._next_moment_button.text = (
			"STOP  [%s]" % primary_hint
			if office._next_moment_active else
		"NEXT  [%s]" % primary_hint
		)
		office._next_moment_button.disabled = not controls_available and not office._next_moment_active
		office._next_moment_button.theme_type_variation = (
			&"ActiveSpeedButton" if office._next_moment_active else &"SpeedButton"
		)
		office._next_moment_button.tooltip_text = (
			"Seeking %s. Stop advancing and return to the speed selected before Next Moment."
			% target_label.to_lower()
			if office._next_moment_active else
			String(target_state.get(
				"detail",
				"Advance safely at 10× until the next decision, shift review, or open Priority Peck window.",
			))
		)
		office._next_moment_button.accessibility_name = "%s Binding: %s." % [
			office._next_moment_button.tooltip_text,
			next_hint,
		]


func _on_next_moment_pressed() -> void:
	if office._next_moment_active:
		_finish_next_moment("NEXT MOMENT CANCELED  ·  MANUAL PACE RESTORED", false)
		return
	if (
		office._simulation == null
		or office._clock == null
		or office._simulation.shift_phase != DepartmentSimulation.ShiftPhase.RUNNING
		or office._feed_party_active
		or office._blocking_management_surface_open()
		or (office._character_dialogue_ui != null and office._character_dialogue_ui.is_blocking())
	):
		office._publish_status_copy(
			"NEXT MOMENT HELD  ·  FINISH THE OPEN FILE",
			true,
			"Next Moment is available during an active shift after the current management file is closed.",
		)
		return
	office._first_session_funnel.observe_signal(&"next_moment_used")
	office._next_moment_previous_speed = office._clock.speed_index if office._clock.speed_index > 0 else 1
	office._next_moment_stop_reason = ""
	office._next_moment_active = true
	office._clock.set_speed(3)
	_refresh_speed_button_copy()
	var target_state := _next_moment_target_state()
	office._publish_status_copy(
		"NEXT MOMENT  ·  SEEKING %s" % String(target_state.get(
			"label",
			"DECISION / PECK / REVIEW",
		)).to_upper(),
		true,
		String(target_state.get(
			"detail",
			"Advancing safely at ten times speed. The clock will stop at the next decision, shift review, or open Priority Peck window.",
		)),
	)


func _finish_next_moment(copy: String, pause_at_moment: bool) -> void:
	if not office._next_moment_active:
		return
	var restore_speed := clampi(office._next_moment_previous_speed, 1, 3)
	office._next_moment_active = false
	office._next_moment_previous_speed = 1
	office._next_moment_stop_reason = copy if pause_at_moment else ""
	if office._clock != null:
		office._clock.set_speed(0 if pause_at_moment else restore_speed)
	_refresh_speed_button_copy()
	if not copy.is_empty():
		office._publish_status_copy(copy)


func _next_moment_target_state(snapshot: Dictionary = {}) -> Dictionary:
	var source := snapshot
	if source.is_empty() and office._simulation != null:
		source = office._simulation.snapshot(true, true)
	var candidate := office._priority_peck_precision_candidate(source)
	if not candidate.is_empty():
		var worker_name := String(candidate.get("worker_name", "HEN")).to_upper()
		return {
			"id": "priority_peck",
			"label": "%s'S PRIORITY PECK" % worker_name,
			"worker_id": int(candidate.get("worker_id", -1)),
			"detail": (
				"Advance safely at 10× to %s's next Priority Peck window. "
				+ "The clock will pause and the camera will center the ready hen."
			) % worker_name.capitalize(),
		}
	return {
		"id": "next_management_moment",
		"label": "DECISION / PECK / REVIEW",
		"worker_id": -1,
		"detail": (
			"Advance safely at 10× until the next decision, shift review, or open "
			+ "Priority Peck window. The clock stops before player input is required."
		),
	}
