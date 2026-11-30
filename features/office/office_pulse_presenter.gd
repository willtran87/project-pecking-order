class_name OfficePulsePresenter
extends RefCounted

## Decluttered live-shift HUD presenter.
## Keeps the shift header calm (clock, cash, one quota bar, active policy icon,
## optional clean-egg streak, and a single next-step hint) while populating the
## hold-H inspection strip without competing Playbook or multi-pass overlays.

var office: Office


func _init(owner_node: Office) -> void:
	office = owner_node


func _compact_gameplay_pulse_diagnostic(source: Dictionary) -> Dictionary:
	return office._web_bridge._compact_gameplay_pulse_diagnostic(source)


func _campaign_pulse_projection() -> Dictionary:
	if office._campaign_state == null:
		return {}
	return {
		"available_milestones": office._campaign_state.available_milestone_choices(),
		"active_doctrine": office._campaign_state.active_doctrine(),
		"final_evaluation": office._campaign_state.final_evaluation(),
	}


func _playbook_for_presentation(snapshot: Dictionary, focused_worker_id: int) -> Dictionary:
	if focused_worker_id < 0 and snapshot.get("active_playbook") is Dictionary:
		return snapshot["active_playbook"]
	return office._simulation.playbook_snapshot(focused_worker_id) if office._simulation != null else {}


func _refresh_gameplay_pulse(snapshot: Dictionary) -> void:
	var pulse_started := Time.get_ticks_usec()
	if office._gameplay_pulse_director == null:
		office._gameplay_pulse.clear()
		return
	var routing_lifecycle := (
		office._routing_ui.routing_lifecycle_state()
		if office._routing_ui != null and office._routing_ui.has_method("routing_lifecycle_state") else
		{}
	)
	var on_track := int(
		office._campaign_objectives_label.get_meta("orders_on_track", 0)
		if office._campaign_objectives_label != null else
		0
	)
	var order_total := int(
		office._campaign_objectives_label.get_meta("orders_total", 0)
		if office._campaign_objectives_label != null else
		0
	)
	var completed: int = office._campaign_state.completed_shifts if office._campaign_state != null else 0
	var focused_worker_id := (
		office._routing_ui.focused_worker_id()
		if office._routing_ui != null and office._routing_ui.has_method("focused_worker_id") else
		-1
	)
	var active_playbook := _playbook_for_presentation(snapshot, focused_worker_id)
	var pulse_context := {
		"simulation": snapshot,
		"next_action": _next_action_diagnostic_state(),
		"routing_lifecycle": routing_lifecycle,
		"action_feedback": office._latest_action_outcome_receipt,
		"momentum_brief": (
			office._campaign_state.momentum_brief() if office._campaign_state != null else {}
		),
		"rival": (
			office._simulation.rival_coop_snapshot(office._campaign_state.probation_score, completed)
			if office._simulation != null and office._campaign_state != null else
			{}
		),
		"chapter": (
			office._campaign_state.current_chapter() if office._campaign_state != null else {}
		),
		"first_session_funnel": office._first_session_funnel.snapshot(),
		"adaptive": office._adaptive_route_recovery_diagnostic_state(),
		"order_pulse": {"on_track": on_track, "total": order_total},
		"focused_worker_id": focused_worker_id,
		"active_playbook": active_playbook,
		"tactical_route_plan": office._tactical_route_plan_snapshot(),
		"challenge_contract_catalog": Office.CampaignStateScript.challenge_contract_catalog(),
		"scenario_catalog": DepartmentSimulation.replay_scenario_catalog(),
		"campaign": _campaign_pulse_projection(),
		"scenario": (office._simulation.scenario_identity_snapshot() if office._simulation != null else {}),
		"cause_replay": office._last_cause_replay.duplicate(true),
	}
	var context_ready := Time.get_ticks_usec()
	office._gameplay_pulse = office._gameplay_pulse_director.compose(pulse_context, true, true)
	var pulse_composed := Time.get_ticks_usec()
	office._gameplay_pulse["active_playbook"] = active_playbook.duplicate(true)

	_refresh_active_playbook_menu(active_playbook, focused_worker_id)
	_apply_explain_strip_and_floor_rhythm(
		office._gameplay_pulse.get("complete_game_loop", {}) as Dictionary,
		snapshot,
	)
	_apply_readable_loop_hud(snapshot, active_playbook)

	office._gameplay_pulse_timing = {
		"context_usec": context_ready - pulse_started,
		"director_usec": pulse_composed - context_ready,
		"compose_usec": pulse_composed - pulse_started,
		"apply_usec": Time.get_ticks_usec() - pulse_composed,
	}


func _apply_explain_strip_and_floor_rhythm(loop: Dictionary, snapshot: Dictionary) -> void:
	if loop.is_empty():
		return
	var explain := loop.get("explain_mode", {}) as Dictionary
	var chips := explain.get("chips", []) as Array
	for index in mini(office._explain_chip_labels.size(), chips.size()):
		var chip := chips[index] as Dictionary
		var label := office._explain_chip_labels[index]
		if label == null:
			continue
		var value := String(chip.get("value", "")).strip_edges()
		if value.length() > 18:
			value = value.left(17).trim_suffix(" ") + "…"
		label.text = "%s\n%s" % [String(chip.get("label", "LOOK")), value]
		label.tooltip_text = "%s: %s" % [String(chip.get("label", "LOOK")), String(chip.get("value", ""))]
		label.accessibility_name = label.tooltip_text
	if office._explain_strip != null:
		office._explain_strip.set_meta("projection", explain)
		office._explain_strip.set_meta("chip_count", chips.size())

	var rhythm := loop.get("shift_rhythm", {}) as Dictionary
	var stage := StringName(String(rhythm.get("stage", "calm")))
	var accent := Color("d9c47d")
	match stage:
		&"flow": accent = Color("8fd1b0")
		&"pressure": accent = Color("e4c36e")
		&"incident": accent = Color("ed927a")
		&"final_push": accent = Color("f4cd66")
		&"celebration": accent = Color("9ccfc2")
	if office._shift_goal_status_icon != null:
		office._shift_goal_status_icon.configure(&"egg", accent)
	if stage != office._last_shift_rhythm_stage:
		var previous_stage := office._last_shift_rhythm_stage
		office._last_shift_rhythm_stage = stage
		if previous_stage != &"" and int(snapshot.get("shift_phase", 0)) == DepartmentSimulation.ShiftPhase.RUNNING:
			var bark := ""
			if stage == &"flow":
				bark = "IN THE GROOVE!"
			elif stage == &"pressure":
				bark = "QUEUE'S RISING!"
			elif stage == &"final_push":
				bark = "FINAL PUSH!"
			if (
				not bark.is_empty()
				and not office._blocking_management_surface_open()
				and not office._first_clutch_tracking_active()
				and Time.get_ticks_msec() >= office._payoff_quiet_until_msec
				and Time.get_ticks_msec() - office._last_optional_floor_beat_msec >= 8000
			):
				office._last_optional_floor_beat_msec = Time.get_ticks_msec()
				office._character_dialogue_ui.hold_ambient(3.0)
				var story := loop.get("emergent_story", {}) as Dictionary
				var worker_id := int(story.get("worker_id", -1))
				var view := office._worker_views.get(worker_id) as ChickenView
				if view != null and is_instance_valid(view):
					office._hen_bark(view, bark, &"team")
			if stage == &"final_push" and office._audio_feedback != null:
				office._audio_feedback.play_shift_alert(float(rhythm.get("intensity", 0.9)))


func _apply_readable_loop_hud(snapshot: Dictionary, _playbook: Dictionary) -> void:
	var eggs := maxi(0, int(snapshot.get("eggs_today", 0)))
	var guidance_enabled := (
		not bool(office._first_clutch.get("dismissed", true))
		and not (
			bool(office._first_clutch.get("route_first_lesson", false))
			and office._first_clutch_reinvestment_resolved()
		)
	)
	if not guidance_enabled:
		office._sync_authoritative_shift_objective_display()
	var opening := guidance_enabled and int(snapshot.get("day", 1)) == 1 and eggs <= 3
	var first_egg := guidance_enabled and bool(office._first_clutch.get("route_first_lesson", false)) and not office._first_clutch_reinvestment_resolved()
	var opening_target := 1 if first_egg else 3
	var opening_count := int(bool(office._first_clutch.get("delivery_laid", false))) if first_egg else mini(eggs, 3)
	opening = opening or first_egg
	var running := int(snapshot.get("shift_phase", 0)) == DepartmentSimulation.ShiftPhase.RUNNING

	office._opening_header_goal.visible = opening and running and not office._shift_objective_row.visible
	office._live_title_label.visible = not office._compact_physical_hud and not office._opening_header_goal.visible
	if office._opening_header_goal.visible:
		office._opening_header_slots.show_goal(opening_count, opening_target)
		office._opening_header_label.text = "FIRST EGG" if first_egg else ("FIRST 3 EGGS" if eggs < 3 else "CLUTCH FILED")
		office._opening_header_goal.tooltip_text = "Opening goal: %d of %d eggs. Route, watch work, then collect." % [opening_count, opening_target]
		office._opening_header_goal.accessibility_name = office._opening_header_goal.tooltip_text
	office._opening_egg_slots.visible = opening and running
	if office._opening_egg_slots.visible:
		office._opening_egg_slots.show_goal(opening_count, opening_target)
		var opening_complete := not first_egg and eggs >= 3
		if first_egg:
			office._quota_progress_label.text = "FIRST EGG · %d/1" % opening_count
		elif opening_complete:
			office._quota_progress_label.text = "QUOTA  ·  %d / %d" % [eggs, maxi(1, int(snapshot.get("quota_target", 1)))]
		else:
			office._quota_progress_label.text = "FILE 3 EGGS · %d/3" % eggs
		var detail := "Opening goal: %d of %d eggs laid." % [opening_count, opening_target]
		if opening_complete:
			var quota := maxi(1, int(snapshot.get("quota_target", 1)))
			detail = "First clutch complete. Shift quota: %d of %d eggs laid; %d remaining before 5:00 PM." % [eggs, quota, maxi(0, quota - eggs)]
			office._quota_progress.max_value = quota
			office._quota_progress.value = mini(eggs, quota)
		office._quota_progress.tooltip_text = detail
		office._quota_progress.accessibility_name = detail
		office._quota_progress_label.tooltip_text = detail
		office._quota_progress_label.accessibility_name = detail
		office._shift_goal_status_host.set_meta("accessible_text", detail)

	# Retired secondary counter clusters and Playbook badges stay hidden so the
	# shift objective bar shows only quota, active policy, clean streak, and hint.
	var inspecting := office._explain_strip != null and office._explain_strip.visible
	if office._active_playbook_button != null:
		office._active_playbook_button.visible = false
		office._active_playbook_button.disabled = true
	if office._consequence_icon_host != null:
		office._consequence_icon_host.visible = false
	if office._rival_pulse_label != null:
		office._rival_pulse_label.visible = false
	if office._core_loop_host != null:
		office._core_loop_host.visible = false
	if office._reward_loop_host != null:
		office._reward_loop_host.visible = false
	if office._clutch_carton_host != null:
		office._clutch_carton_host.visible = false
	if office._shift_egg_goal_label != null:
		office._shift_egg_goal_label.visible = false
	if office._flockwatch_toggle != null:
		office._flockwatch_toggle.modulate.a = 1.0

	office._directive_badge_host.visible = (inspecting or running) and not office._compact_physical_hud
	if office._directive_badge != null:
		office._directive_badge.visible = inspecting
		if inspecting:
			office._apply_live_policy_scale(float(office._player_preferences.get("ui_scale", 1.0)))
		else:
			office._directive_badge_host.custom_minimum_size.x = 0.0

	if office._quality_streak_label != null:
		if opening or not running or office._compact_physical_hud:
			office._quality_streak_label.visible = false
		else:
			var chain := maxi(0, int(snapshot.get("quality_streak", 0)))
			var ladder := office._clutch_reward_ladder_snapshot(chain)
			office._quality_streak_label.text = "CLEAN ×%d · +$%.2f" % [
				chain,
				float(ladder.get("current_bonus_cents", 0)) / 100.0,
			]
			office._quality_streak_label.visible = chain > 0

	if not office._upgrade_demonstration.is_empty() and int(office._upgrade_demonstration.get("day", 0)) < int(snapshot.get("day", 1)) - 1:
		office._upgrade_demonstration.clear()


func _scheduled_playbook_options(_options: Array) -> Array:
	return []


func _refresh_active_playbook_menu(_playbook: Dictionary, focused_worker_id: int) -> void:
	office._active_playbook_focused_worker_id = focused_worker_id
	if office._active_playbook_button == null:
		return
	office._active_playbook_button.visible = false
	office._active_playbook_button.disabled = true


func _next_action_diagnostic_state() -> Dictionary:
	var held_confirmation_action := office._active_held_confirmation_primary_action_state()
	if not held_confirmation_action.is_empty():
		return held_confirmation_action
	if office._settings_ui != null:
		var settings_action: Dictionary = office._settings_ui.primary_action_state()
		if not settings_action.is_empty():
			return settings_action
	var management_overlay_action := office._management_overlay_primary_action_state()
	if not management_overlay_action.is_empty():
		return management_overlay_action
	var decision_action := office._decision_primary_action_state()
	if not decision_action.is_empty():
		return decision_action
	var campaign_action := office._campaign_modal_primary_action_state()
	if not campaign_action.is_empty():
		return campaign_action
	var flockwatch_action := office._flockwatch_context_primary_action_state()
	if not flockwatch_action.is_empty():
		return flockwatch_action
	return {
		"copy": office._guidance_label.text if office._guidance_label != null else "",
		"action_id": String(office._guidance_action_id),
		"actionable": office._guidance_action_id != &"",
		"semantic_icon": (
			String(office._guidance_icon.get_meta("semantic_icon", "goal"))
			if office._guidance_icon != null else
			"goal"
		),
		"icon_visible": (
			office._guidance_icon.is_visible_in_tree()
			if office._guidance_icon != null else
			false
		),
		"accessible_text": (
			String(office._guidance_action_button.get_meta("accessible_text", ""))
			if office._guidance_action_button != null else
			""
		),
		"activation_behavior": (
			String(office._guidance_action_button.get_meta("activation_behavior", "none"))
			if office._guidance_action_button != null else
			"none"
		),
	}


func _pulse_action_target(target: Control) -> void:
	if target == null or not is_instance_valid(target) or not target.is_visible_in_tree():
		return
	if office._prefers_reduced_motion():
		target.modulate = Color.WHITE
		return
	target.modulate = Color("ffe6a0")
	var tween := office._presentation_tween(target)
	tween.tween_property(target, "modulate", Color.WHITE, 0.34)
