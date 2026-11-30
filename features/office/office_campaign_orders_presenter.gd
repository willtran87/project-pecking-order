class_name OfficeCampaignOrdersPresenter
extends RefCounted

## The three scored campaign orders on the HUD ("orders glance"): their tiles,
## live status, cause receipts, focus and activation, and the drill-down into the
## Flockwatch page that drives each order.
##
## Extracted from office.gd. Like the other office presenters it holds no state
## of its own; Office keeps thin wrappers for the entry points other code calls.

var office: Office


func _init(owner_node: Office) -> void:
	office = owner_node


func _update_campaign_objectives_label(snapshot: Dictionary = {}) -> void:
	if office._campaign_objectives_label == null or office._campaign_state == null:
		return
	_set_campaign_orders_glance_visible(false)
	var active_snapshot := snapshot if not snapshot.is_empty() else office._simulation.snapshot()
	var live_metrics := office._campaign_live_metrics(active_snapshot)
	var senior_mode: bool = office._campaign_senior_roost and office._senior_roost_state != null and office._senior_roost_state.is_active()
	office._update_campaign_doctrine_label(senior_mode)
	office._update_probation_safeguard_label()
	var career_forecast := office._senior_career_forecast(active_snapshot)
	office._campaign_objectives_label.set_meta("career_forecast_visible", false)
	office._campaign_objectives_label.set_meta("career_forecast_score", 0)
	office._campaign_objectives_label.set_meta("career_forecast_marks", 0)
	if office._campaign_orders_heading_label != null:
		office._campaign_orders_heading_label.text = (
			"SENIOR CAREER + BOARD FORECAST"
			if bool(career_forecast.get("visible", false)) else
			("THIS QUARTER'S SENIOR ORDERS" if senior_mode else "TODAY'S GOALS")
		)
		office._campaign_orders_heading_label.tooltip_text = ""
		office._campaign_orders_heading_label.set_meta(
			"accessible_text",
			office._campaign_orders_heading_label.text,
		)
	if senior_mode and office._senior_roost_state.status == Office.SeniorRoostStateScript.STATUS_QUARTER_CHOICE:
		_sync_live_order_badge(0, 0, senior_mode)
		if office._senior_roost_state.requires_annual_mandate():
			var mandate_tier: Dictionary = office._senior_roost_state.mandate_tier_eligibility()
			office._campaign_objectives_label.text = "ANNUAL MANDATE REQUIRED  ·  3 FROZEN BOOKS  ·  %d SEAL%s  ·  TIER %d" % [
				int(mandate_tier.get("mandate_seals", 0)),
				"" if int(mandate_tier.get("mandate_seals", 0)) == 1 else "S",
				int(mandate_tier.get("eligible_tier", 0)),
			]
			office._campaign_objectives_label.tooltip_text = "Choose the twelve-shift annual Board Mandate before Q1 policy. The Standard Board Book never stakes marks; harder tiers disclose their targets, reward, and failure cost."
			office._campaign_objectives_label.set_meta("orders_on_track", 0)
			office._campaign_objectives_label.set_meta("orders_total", 1)
			return
		var sponsorship_window: bool = (
			office._senior_roost_state.completed_quarters > 0
			and bool(office._senior_roost_state.snapshot().get("sponsorship_available_this_gate", true))
		)
		office._campaign_objectives_label.text = (
			"POLICY REQUIRED  ·  SPONSORSHIP OPTIONAL  ·  BANK OR INVEST MARKS"
			if sponsorship_window else
			"POLICY  ·  REQUIRED  ·  FILE ONE QUARTER TRADEOFF"
		)
		office._campaign_objectives_label.tooltip_text = (
			"File one capital policy. The optional Career Sponsorship below it can invest three available Roost Marks in one accredited hen before this quarter opens."
			if sponsorship_window else
			"Every three-shift Senior quarter begins with Merit Grants, a Flock Dividend, or an Executive Harvest Forecast."
		)
		office._campaign_objectives_label.set_meta("orders_on_track", 0)
		office._campaign_objectives_label.set_meta("orders_total", 1)
		return
	if senior_mode and office._senior_roost_state.status == Office.SeniorRoostStateScript.STATUS_ANNUAL_REVIEW:
		_sync_live_order_badge(0, 0, senior_mode)
		var annual_passed := bool(office._senior_roost_state.last_annual_review.get("passed", false))
		var mandate_settlement: Dictionary = office._senior_roost_state.last_mandate_settlement
		office._campaign_objectives_label.text = "ANNUAL  ·  %s  ·  %d / 100  ·  BOARD %s  ·  %d SEAL%s" % [
			"PASSED" if annual_passed else "IMPROVEMENT YEAR",
			int(office._senior_roost_state.last_annual_review.get("score", 0)),
			"SEALED" if bool(mandate_settlement.get("success", false)) else "HELD",
			int(mandate_settlement.get("seal_reward", 0)),
			"" if int(mandate_settlement.get("seal_reward", 0)) == 1 else "S",
		]
		office._campaign_objectives_label.tooltip_text = "%s\n\nAcknowledge the annual review to continue the optional post-campaign Senior file. The authored probation ending is already preserved; this closed-quarter gate also permits one optional Career Sponsorship." % String(
			mandate_settlement.get("outcome", "The annual Board Mandate has settled."),
		)
		office._campaign_objectives_label.set_meta("orders_on_track", 1 if annual_passed else 0)
		office._campaign_objectives_label.set_meta("orders_total", 1)
		return
	var objectives: Array[Dictionary] = (
		office._senior_roost_state.current_objective_progress(live_metrics)
		if senior_mode else
		office._campaign_state.current_objective_progress(live_metrics)
	)
	if objectives.is_empty():
		_sync_live_order_badge(0, 0, senior_mode)
		office._campaign_objectives_label.text = (
			"Senior quarter awaiting its first filed shift."
			if senior_mode else
			"Probation file closed. Final ledgers determine the roost."
		)
		office._campaign_objectives_label.set_meta("orders_on_track", 0)
		office._campaign_objectives_label.set_meta("orders_total", 0)
		return
	if not senior_mode and office._campaign_orders_heading_label != null:
		var available_score := 0
		for objective: Dictionary in objectives:
			available_score += maxi(0, int(objective.get("score_award", 0)))
		office._campaign_orders_heading_label.text = "%d ACTIVE GOAL%s  ·  +%d SCORE" % [
			objectives.size(),
			"" if objectives.size() == 1 else "S",
			available_score,
		]
		office._campaign_orders_heading_label.tooltip_text = (
			"All %d goal%s are active. Together they award +%d score; a clean sweep adds +3 more. Select any goal card to inspect its strongest live driver. The top HUD quota is a separate operating target."
			% [
				objectives.size(),
				"" if objectives.size() == 1 else "s",
				available_score,
			]
		)
		office._campaign_orders_heading_label.set_meta(
			"accessible_text",
			"%s. %s" % [
				office._campaign_orders_heading_label.text,
				office._campaign_orders_heading_label.tooltip_text,
			],
		)
	var lines: Array[String] = []
	var tooltip_lines: Array[String] = []
	var live_order_states: Array[Dictionary] = []
	var on_track := 0
	var eggs_today := int(live_metrics.get("eggs", 0))
	for objective in objectives:
		var metric := StringName(objective.get("metric", &""))
		var actual := int(objective.get("actual", 0))
		var projected_met := bool(objective.get("projected_met", false))
		if projected_met:
			on_track += 1
		var status := "TRACK" if projected_met else "NEEDS"
		var measure_text := office._campaign_objective_measure_text(
			metric,
			StringName(objective.get("comparison", &"minimum")),
			actual,
			int(objective.get("target", 0)),
			eggs_today,
		)
		lines.append("%s  ·  %s  ·  %s  ·  +%d" % [
			status,
			office._campaign_objective_short_label(metric),
			measure_text,
			int(objective.get("score_award", 0)),
		])
		if not senior_mode:
			live_order_states.append({
				"id": String(objective.get("id", "order_%d" % (live_order_states.size() + 1))),
				"label": String(objective.get("title", "Probation order")),
				"metric": String(metric),
				"icon": String(office._campaign_objective_icon(metric)),
				"on_track": projected_met,
				"detail": "%s  //  %s  //  %s" % [
					"ON TRACK" if projected_met else "NEEDS ACTION",
					String(objective.get("title", "Probation order")).to_upper(),
					measure_text,
				],
			})
		tooltip_lines.append("%s  ·  %s\n%s" % [
			"ON TRACK" if projected_met else "NEEDS ACTION",
			String(objective.get("title", "Probation order")).to_upper(),
			String(objective.get("description", "Filed against the closing ledger.")),
		])
	office._campaign_objectives_label.set_meta("orders_on_track", on_track)
	office._campaign_objectives_label.set_meta("orders_total", objectives.size())
	_sync_live_order_badge(on_track, objectives.size(), senior_mode, live_order_states)
	if bool(career_forecast.get("visible", false)):
		office._apply_senior_career_forecast_label(career_forecast)
		return
	tooltip_lines.append(
		"Filed at quarter close; live measures can still move. A 60+ quarter earns promotion progress."
		if senior_mode else
		"Filed at review; live measures can still move. Each completed order pays its listed score, and a clean sweep adds +3."
	)
	office._campaign_objectives_label.tooltip_text = "\n\n".join(tooltip_lines)
	office._campaign_objectives_label.text = "\n".join(lines)
	office._campaign_objectives_label.set_meta(
		"accessible_text",
		"%s\n\n%s" % [
			office._campaign_objectives_label.text,
			office._campaign_objectives_label.tooltip_text,
		],
	)
	if not senior_mode:
		_apply_campaign_orders_glance(objectives, eggs_today)


func _set_campaign_orders_glance_visible(visible: bool) -> void:
	if office._campaign_orders_glance_grid != null:
		office._campaign_orders_glance_grid.visible = visible
	if office._campaign_objectives_label != null:
		office._campaign_objectives_label.visible = not visible


func _apply_campaign_orders_glance(
	objectives: Array[Dictionary],
	eggs_today: int,
) -> void:
	_set_campaign_orders_glance_visible(not objectives.is_empty())
	var active_objective_ids: Array[StringName] = []
	for index in range(office._campaign_order_glances.size()):
		var glance := office._campaign_order_glances[index]
		var tile := office._flockwatch_glance_tile(glance)
		var has_order := index < objectives.size()
		if tile != null:
			tile.visible = has_order
		if not has_order:
			var removed_objective_id := StringName(glance.get_meta("objective_id", &""))
			if glance.has_focus():
				glance.release_focus()
			if office._focused_campaign_order_id == removed_objective_id:
				office._focused_campaign_order_id = &""
				_clear_campaign_order_driver_action()
			glance.focus_mode = Control.FOCUS_NONE
			glance.set_meta("objective_id", "")
			glance.set_meta("cause_receipt", {})
			glance.set_meta("cause_source_available", false)
			glance.mouse_default_cursor_shape = Control.CURSOR_ARROW
			continue
		var objective := objectives[index]
		var objective_id := StringName(objective.get("id", "order_%d" % (index + 1)))
		active_objective_ids.append(objective_id)
		var metric := StringName(objective.get("metric", &""))
		var comparison := StringName(objective.get("comparison", &"minimum"))
		var actual := int(objective.get("actual", 0))
		var target := int(objective.get("target", 0))
		var on_track := bool(objective.get("projected_met", false))
		var pending_first_egg := metric == &"crack_rate_basis_points" and eggs_today == 0
		var accent := (
			Color("efcf83")
			if pending_first_egg else
			(Color("a7dbc9") if on_track else Color("f0aa95"))
		)
		var glance_copy := _campaign_objective_action_glance(
			metric,
			comparison,
			actual,
			target,
			eggs_today,
			on_track,
		)
		if objective_id == &"opening_clutch":
			# This score award is a stretch target, separate from the daily quota.
			glance_copy = glance_copy.replace("LAY %d EGGS" % target, "BONUS AT %d" % target)
		var cause_receipt := (
			office._campaign_order_cause_receipts.get(objective_id, {}) as Dictionary
		).duplicate(true)
		var cause_source_available := _campaign_order_cause_source_available(cause_receipt)
		if not cause_receipt.is_empty():
			var cause_copy := String(cause_receipt.get("copy", "CHANGE FILED"))
			if cause_source_available and StringName(cause_receipt.get("cause_kind", &"")) == &"routed_egg":
				var source_label := String(
					(cause_receipt.get("source", {}) as Dictionary).get("source_label", "HEN")
				).strip_edges().to_upper()
				cause_copy = cause_copy.replace(
					String(cause_receipt.get("cause_label", source_label)),
					source_label,
				)
			glance_copy += "\n%s%s" % [
				cause_copy,
				"  ↗" if cause_source_available else "",
			]
		glance.text = glance_copy
		glance.max_lines_visible = 3 if not cause_receipt.is_empty() else 2
		glance.custom_minimum_size.y = 52.0 if not cause_receipt.is_empty() else 40.0
		office._set_hud_font_color(glance, accent)
		office._set_flockwatch_glance_icon(glance, office._campaign_objective_icon(metric), accent)
		var detail := "%s  ·  %s\n%s" % [
			(
				"PENDING FIRST EGG"
				if pending_first_egg else
				("ON TRACK" if on_track else "NEEDS ACTION")
			),
			String(objective.get("title", "PROBATION ORDER")).to_upper(),
			String(objective.get("description", "Filed against the closing ledger.")),
		]
		if not cause_receipt.is_empty():
			detail += "\nLATEST CAUSE  ·  %s" % String(cause_receipt.get(
				"detail",
				"A filed action changed this live goal.",
			))
			if cause_source_available:
				detail += "\nACTIVATE AGAIN  ·  FIND %s  ·  NO ACTION FILED" % String(
					(cause_receipt.get("source", {}) as Dictionary).get(
						"source_label",
						"SOURCE HEN",
					)
				).to_upper()
		glance.tooltip_text = detail
		glance.focus_mode = Control.FOCUS_ALL
		glance.set_meta("objective_id", String(objective_id))
		glance.set_meta("objective_title", String(objective.get("title", "PROBATION ORDER")))
		glance.set_meta("metric", String(metric))
		glance.set_meta("on_track", on_track)
		glance.set_meta("focus_accent", accent)
		glance.set_meta("cause_receipt", cause_receipt)
		glance.set_meta("cause_source_available", cause_source_available)
		# Every order is a real navigation affordance: the first activation exposes
		# its driver, while a later cause receipt can still be activated directly.
		glance.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if tile != null:
			tile.tooltip_text = detail
			tile.set_meta("objective_id", String(glance.get_meta("objective_id", "")))
			tile.set_meta("cause_receipt", cause_receipt)
			tile.set_meta("cause_source_available", cause_source_available)
		glance.set_meta("accessible_text", "%s\n%s" % [glance.text, detail])
		_refresh_campaign_order_glance_focus_style(glance)
		if glance.has_focus():
			_configure_campaign_order_driver_action(glance)
	if objectives.is_empty():
		_clear_campaign_order_driver_action()
		office._campaign_order_return_cue.clear()
		office._campaign_order_cause_receipts.clear()
	elif not office._campaign_order_return_cue.is_empty():
		var return_objective_id := StringName(office._campaign_order_return_cue.get("objective_id", &""))
		var return_goal_exists := false
		for objective in objectives:
			if StringName(objective.get("id", &"")) == return_objective_id:
				return_goal_exists = true
				break
		if not return_goal_exists:
			office._campaign_order_return_cue.clear()
	for receipt_id_value in office._campaign_order_cause_receipts.keys():
		var receipt_id := StringName(receipt_id_value)
		if receipt_id not in active_objective_ids:
			office._campaign_order_cause_receipts.erase(receipt_id_value)


func _record_campaign_order_cause_receipts(
	before_snapshot: Dictionary,
	after_snapshot: Dictionary,
	cause_label: String,
	cause_kind: StringName,
	event_label: String = "",
	source: Dictionary = {},
) -> int:
	if (
		office._campaign_state == null
		or office._campaign_senior_roost
		or before_snapshot.is_empty()
		or after_snapshot.is_empty()
	):
		return 0
	var before_metrics := office._campaign_live_metrics(before_snapshot)
	var after_metrics := office._campaign_live_metrics(after_snapshot)
	var before_rows: Array[Dictionary] = office._campaign_state.current_objective_progress(
		before_metrics
	)
	var after_rows: Array[Dictionary] = office._campaign_state.current_objective_progress(
		after_metrics
	)
	if before_rows.is_empty() or after_rows.is_empty():
		return 0
	var before_by_id: Dictionary = {}
	for before_row: Dictionary in before_rows:
		before_by_id[StringName(before_row.get("id", &""))] = before_row
	var compact_cause := _compact_campaign_order_cause_label(cause_label)
	var changed_count := 0
	for after_row: Dictionary in after_rows:
		var objective_id := StringName(after_row.get("id", &""))
		var before_row := before_by_id.get(objective_id, {}) as Dictionary
		if objective_id == &"" or before_row.is_empty():
			continue
		var metric := StringName(after_row.get("metric", &""))
		var actual_before := int(before_row.get("actual", 0))
		var actual_after := int(after_row.get("actual", actual_before))
		var status_changed := (
			bool(before_row.get("projected_met", false))
			!= bool(after_row.get("projected_met", false))
		)
		var first_shell_result := (
			metric == &"crack_rate_basis_points"
			and int(before_metrics.get("eggs", 0)) == 0
			and int(after_metrics.get("eggs", 0)) > 0
		)
		if actual_before == actual_after and not status_changed and not first_shell_result:
			continue
		office._campaign_order_cause_serial += 1
		var comparison := StringName(after_row.get("comparison", &"minimum"))
		var target := int(after_row.get("target", 0))
		var before_measure := office._campaign_objective_measure_text(
			metric,
			comparison,
			actual_before,
			target,
			int(before_metrics.get("eggs", 0)),
		)
		var after_measure := office._campaign_objective_measure_text(
			metric,
			comparison,
			actual_after,
			target,
			int(after_metrics.get("eggs", 0)),
		)
		office._campaign_order_cause_receipts[objective_id] = {
			"serial": office._campaign_order_cause_serial,
			"objective_id": String(objective_id),
			"metric": String(metric),
			"cause_kind": String(cause_kind),
			"cause_label": compact_cause,
			"copy": _campaign_order_cause_copy(
				metric,
				actual_before,
				actual_after,
				compact_cause,
				event_label,
			),
			"before": actual_before,
			"after": actual_after,
			"on_track_before": bool(before_row.get("projected_met", false)),
			"on_track_after": bool(after_row.get("projected_met", false)),
			"detail": "%s changed %s from %s to %s." % [
				compact_cause,
				String(after_row.get("title", "this goal")),
				before_measure,
				after_measure,
			],
			"source": source.duplicate(true),
		}
		changed_count += 1
	if changed_count > 0:
		_update_campaign_objectives_label(after_snapshot)
	return changed_count


func _compact_campaign_order_cause_label(cause_label: String) -> String:
	var compact := cause_label.strip_edges().to_upper()
	if compact.is_empty():
		compact = "FILED ACTION"
	if compact.length() > 16:
		compact = "%s…" % compact.left(15).strip_edges()
	return compact


func _campaign_order_cause_copy(
	metric: StringName,
	actual_before: int,
	actual_after: int,
	cause_label: String,
	event_label: String,
) -> String:
	if metric == &"quota_met":
		return "%s · %s" % ["MET" if actual_after > 0 else "OPEN", cause_label]
	if metric == &"crack_rate_basis_points" and not event_label.is_empty():
		return "%s %s" % [
			"!" if event_label.strip_edges().to_lower() == "cracked" else "✓",
			cause_label,
		]
	var delta := actual_after - actual_before
	var delta_copy := "%s%d" % ["+" if delta > 0 else "", delta]
	if metric == &"crack_rate_basis_points":
		delta_copy = "%s%.1fPT" % [
			"+" if delta > 0 else "",
			float(delta) / 100.0,
		]
	return "%s · %s" % [delta_copy, cause_label]


func _campaign_order_cause_source_available(receipt: Dictionary) -> bool:
	if receipt.is_empty():
		return false
	var source := receipt.get("source", {}) as Dictionary
	var worker_id := int(source.get("worker_id", -1))
	if worker_id < 0 or not office._worker_views.has(worker_id):
		return false
	var worker_view := office._worker_views.get(worker_id) as ChickenView
	return worker_view != null and is_instance_valid(worker_view) and worker_view.is_visible_in_tree()


func _activate_campaign_order_cause_source(glance: Label) -> bool:
	if glance == null or not is_instance_valid(glance):
		return false
	var receipt := glance.get_meta("cause_receipt", {}) as Dictionary
	if not _campaign_order_cause_source_available(receipt):
		return false
	var source := receipt.get("source", {}) as Dictionary
	var worker_id := int(source.get("worker_id", -1))
	var worker_view := office._worker_views.get(worker_id) as ChickenView
	if worker_view == null or not is_instance_valid(worker_view):
		return false
	var source_label := String(source.get("source_label", "HEN")).strip_edges().to_upper()
	var objective_id := StringName(glance.get_meta("objective_id", &""))
	var objective_title := String(
		glance.get_meta("objective_title", "TODAY'S GOAL")
	).strip_edges().to_upper()
	var metric := StringName(glance.get_meta("metric", &""))
	var order_index := office._campaign_order_glances.find(glance)
	office._campaign_order_cause_activation_serial += 1
	if office._flockwatch_open:
		office._set_flockwatch_open(false)
	# A landmark focus deliberately emits worker_id = -1, so an armed dispatch tray
	# can never interpret this locator as a route filing. The dossier focus is then
	# applied independently as presentation state.
	if office._office_atmosphere != null:
		office._office_atmosphere.pulse_egg_laid(worker_view.global_position + Vector3.UP * 0.82, &"sound")
	if office._camera_controller != null:
		if office._dispatch_lane == &"":
			office._camera_controller.select_worker(worker_id, false)
		else:
			office._camera_controller.focus_point(
				worker_view.global_position + Vector3.UP * 0.82,
				"%s · LATEST CAUSE" % source_label,
				0.0,
				office._camera_controller.desired_size(),
			)
	var requested_claim_id := int(source.get("claim_id", -1))
	var claim_available := false
	var focus_target: Control
	if office._routing_ui != null:
		office._routing_ui.set_focus(worker_id)
		if requested_claim_id >= 0:
			focus_target = office._routing_ui.focus_claim_file(requested_claim_id)
			claim_available = focus_target != null
		if not claim_available and office._routing_ui.has_method("focus_hen_dossier"):
			focus_target = office._routing_ui.focus_hen_dossier(worker_id)
	var handoff_kind := &"claim_file" if claim_available else &"hen_dossier"
	_set_campaign_order_return_cue({
		"objective_id": String(objective_id),
		"objective_title": objective_title,
		"order_index": order_index,
		"metric": String(metric),
		"icon_kind": "files" if claim_available else "flock",
		"handoff_kind": String(handoff_kind),
		"source_label": source_label,
	})
	office._last_campaign_order_cause_focus_result = {
		"serial": office._campaign_order_cause_activation_serial,
		"source_serial": int(receipt.get("serial", 0)),
		"objective_id": String(objective_id),
		"order_index": order_index,
		"worker_id": worker_id,
		"worker_name": source_label,
		"source_kind": String(source.get("source_kind", "worker")),
		"claim_id": requested_claim_id,
		"claim_available": claim_available,
		"target_kind": String(handoff_kind),
		"dossier_tab": (
			String(office._routing_ui.active_dossier_tab()) if office._routing_ui != null else ""
		),
		"focus_target": String(focus_target.name) if focus_target != null else "",
		"target_available": focus_target != null,
		"filed_choice": false,
	}
	office._publish_status_copy("LATEST CAUSE  ·  %s" % source_label, false)
	if office._simulation != null:
		var snapshot := office._simulation.snapshot()
		office._update_guidance(snapshot)
		office._publish_web_diagnostic_state(snapshot)
	return true


func _on_campaign_order_glance_focus_changed(glance: Label, focused: bool) -> void:
	if glance == null or not is_instance_valid(glance):
		return
	if focused:
		office._focused_campaign_order_id = StringName(glance.get_meta("objective_id", &""))
		office._campaign_order_focus_serial += 1
		_configure_campaign_order_driver_action(glance)
		# Pointer focus must publish the same global action contract as live-mark,
		# keyboard, and controller focus. The shift is commonly paused here, so no
		# later simulation snapshot can be relied on to repair stale HUD guidance.
		if office._simulation != null:
			var snapshot := office._simulation.snapshot()
			office._update_guidance(snapshot)
			office._publish_web_diagnostic_state(snapshot)
	elif office._focused_campaign_order_id == StringName(glance.get_meta("objective_id", &"")):
		office._focused_campaign_order_id = &""
	_refresh_campaign_order_glance_focus_style(glance)


func _on_campaign_order_glance_gui_input(event: InputEvent, glance: Label) -> void:
	if glance == null or not is_instance_valid(glance):
		return
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			var objective_id := StringName(glance.get_meta("objective_id", &""))
			var was_pointer_armed := (
				objective_id != &"" and office._campaign_order_pointer_armed_id == objective_id
			)
			office._campaign_order_pointer_armed_id = objective_id
			glance.grab_focus()
			if was_pointer_armed:
				_activate_campaign_order_cause_source(glance)
			glance.accept_event()
		return
	if not event.is_action_pressed(&"ui_accept"):
		return
	if event is InputEventKey and (event as InputEventKey).echo:
		return
	glance.accept_event()
	if _activate_campaign_order_cause_source(glance):
		return
	_configure_campaign_order_driver_action(glance)
	_on_campaign_order_driver_pressed()


func _configure_campaign_order_driver_action(glance: Label) -> void:
	if office._campaign_order_driver_button == null or glance == null:
		return
	var objective_id := StringName(glance.get_meta("objective_id", &""))
	var metric := StringName(glance.get_meta("metric", &""))
	if objective_id == &"" or metric == &"":
		_clear_campaign_order_driver_action()
		return
	var driver := _campaign_order_driver_for_metric(metric)
	driver["objective_id"] = String(objective_id)
	driver["objective_title"] = String(glance.get_meta("objective_title", "PROBATION ORDER"))
	driver["metric"] = String(metric)
	driver["on_track"] = bool(glance.get_meta("on_track", false))
	driver["order_index"] = office._campaign_order_glances.find(glance)
	office._campaign_order_driver_action = driver
	var accent: Color = glance.get_meta("focus_accent", Color("d9c47d"))
	var label := String(driver.get("label", "SHOW DRIVER"))
	var title := String(driver.get("objective_title", "PROBATION ORDER")).to_upper()
	var exact_detail := (
		"%s  //  %s\nShows the live control that most directly affects this goal. "
		+ "No choice is filed automatically."
	) % [title, label]
	office._campaign_order_driver_button.visible = true
	office._campaign_order_driver_button.tooltip_text = exact_detail
	office._campaign_order_driver_button.set_meta("objective_id", String(objective_id))
	office._campaign_order_driver_button.set_meta("metric", String(metric))
	office._campaign_order_driver_button.set_meta("driver_action_id", String(driver.get("action_id", "")))
	office._campaign_order_driver_button.set_meta("accessible_text", exact_detail)
	office._campaign_order_driver_label.text = label
	office._set_hud_font_color(office._campaign_order_driver_label, accent)
	office._campaign_order_driver_icon.configure(StringName(driver.get("icon_kind", &"goal")), accent)
	# The live label/action above must stay current even when its paint is unchanged.
	if office._campaign_order_driver_button.has_meta("paint_accent") and office._campaign_order_driver_button.get_meta("paint_accent") == accent:
		return
	office._campaign_order_driver_button.set_meta("paint_accent", accent)
	office._campaign_order_driver_button.begin_bulk_theme_override()
	var normal_style := office._panel_style(Color("17252f"), 0.82, 6, 1)
	normal_style.border_color = Color(accent, 0.34)
	var hover_style := office._panel_style(Color("22343f"), 0.96, 6, 1)
	hover_style.border_color = Color(accent, 0.72)
	var focus_style := office._panel_style(Color("22343f"), 0.98, 6, 2)
	focus_style.border_color = accent
	office._campaign_order_driver_button.add_theme_stylebox_override("normal", normal_style)
	office._campaign_order_driver_button.add_theme_stylebox_override("hover", hover_style)
	office._campaign_order_driver_button.add_theme_stylebox_override("pressed", hover_style)
	office._campaign_order_driver_button.add_theme_stylebox_override("focus", focus_style)
	office._campaign_order_driver_button.end_bulk_theme_override()


func _clear_campaign_order_driver_action() -> void:
	office._campaign_order_driver_action.clear()
	if office._campaign_order_driver_button == null:
		return
	if office._campaign_order_driver_button.has_focus():
		office._campaign_order_driver_button.release_focus()
	office._campaign_order_driver_button.visible = false
	office._campaign_order_driver_button.set_meta("objective_id", "")
	office._campaign_order_driver_button.set_meta("metric", "")
	office._campaign_order_driver_button.set_meta("driver_action_id", "")


func _campaign_order_driver_for_metric(metric: StringName) -> Dictionary:
	match metric:
		&"quota_met", &"eggs":
			return {
				"label": "SHOW HEN ROUTES",
				"action_id": "hen_routes",
				"icon_kind": "egg",
			}
		&"rework", &"overdue_files", &"crack_rate_basis_points":
			return {
				"label": "SHOW LIVE FILES",
				"action_id": "file_trays",
				"icon_kind": "files",
			}
		&"welfare", &"average_welfare":
			return {
				"label": "SHOW FLOCK CARE",
				"action_id": "flock_care",
				"icon_kind": "flock",
			}
		&"farmer_favor", &"average_farmer_favor":
			return {
				"label": "SHOW FARMER STANDING",
				"action_id": "farmer_standing",
				"icon_kind": "cash",
			}
		&"compliance", &"average_compliance":
			return {
				"label": "SHOW COMPLIANCE EXPOSURE",
				"action_id": "coop_controls",
				"icon_kind": "shield",
			}
	return {
		"label": "SHOW TODAY'S DRIVER",
		"action_id": "today_driver",
		"icon_kind": "goal",
	}


func _on_campaign_order_driver_pressed() -> void:
	if office._campaign_order_driver_action.is_empty():
		return
	var driver := office._campaign_order_driver_action.duplicate(true)
	var action_id := StringName(driver.get("action_id", &""))
	office._campaign_order_driver_activation_serial += 1
	var target_name := ""
	var target_available := false
	var live_file_available := true
	match action_id:
		&"hen_routes":
			office._focus_guidance_hen()
			var route_target: Control
			if office._routing_ui != null:
				var worker_id := office._routing_ui.focused_worker_id()
				if worker_id >= 0 and office._routing_ui.has_method("focus_hen_dossier"):
					route_target = office._routing_ui.focus_hen_dossier(worker_id)
			target_name = String(route_target.name) if route_target != null else ""
			target_available = (
				route_target != null
				and office._camera_controller != null
				and office._camera_controller.is_focused()
			)
		&"file_trays":
			if office._flockwatch_open:
				office._set_flockwatch_open(false)
			if office._routing_ui != null:
				# `_process` normally restores this surface after the drawer closes,
				# but this handoff resolves in the same input frame. Make the promised
				# trays visible before selecting an exact live target.
				office._routing_ui.visible = not office._blocking_management_surface_open()
				var tray := office._routing_ui.focus_priority_dispatch_tray()
				if tray != null:
					target_name = String(tray.name)
					target_available = true
					live_file_available = bool(
						office._routing_ui.return_cue_focus_state().get("available", false)
					)
		&"flock_care":
			var care_target := _open_campaign_order_driver_page(
				FlockwatchNavigation.PAGE_FLOCK,
				PackedStringArray(["FlockCareSection", "FlockwatchFlockSection"]),
			)
			target_name = String(care_target.name) if care_target != null else ""
			target_available = care_target != null
		&"farmer_standing":
			var standing_target := _open_campaign_order_driver_page(
				FlockwatchNavigation.PAGE_TODAY,
				PackedStringArray(["FlockwatchTodayCashGlanceTile"]),
			)
			target_name = String(standing_target.name) if standing_target != null else ""
			target_available = standing_target != null
		&"coop_controls":
			var operations_target := _open_campaign_order_driver_page(
				FlockwatchNavigation.PAGE_OPERATIONS,
				PackedStringArray([
					"RoosterOperationsExposureGlancePanel",
					"RoosterOperationsSection",
					"FlockwatchOperationsSection",
				]),
			)
			target_name = (
				String(operations_target.name) if operations_target != null else ""
			)
			target_available = operations_target != null
		_:
			var today_target := _open_campaign_order_driver_page(
				FlockwatchNavigation.PAGE_TODAY,
				PackedStringArray(["CampaignOrdersHeading", "FlockwatchTodaySection"]),
			)
			target_name = String(today_target.name) if today_target != null else ""
			target_available = today_target != null
	if target_available:
		_set_campaign_order_return_cue(driver)
		office._update_flockwatch_toggle()
	office._last_campaign_order_driver_result = {
		"serial": office._campaign_order_driver_activation_serial,
		"objective_id": String(driver.get("objective_id", "")),
		"metric": String(driver.get("metric", "")),
		"action_id": String(action_id),
		"target": target_name,
		"target_available": target_available,
		"live_file_available": live_file_available,
		"filed_choice": false,
	}
	if office._audio_feedback != null:
		office._audio_feedback.play_ui_tick()
	if office._simulation != null:
		var snapshot := office._simulation.snapshot()
		office._update_guidance(snapshot)
		office._publish_web_diagnostic_state(snapshot)


func _set_campaign_order_return_cue(driver: Dictionary) -> void:
	var objective_id := StringName(driver.get("objective_id", &""))
	if objective_id == &"":
		return
	office._campaign_order_return_serial += 1
	var title := String(driver.get("objective_title", "TODAY'S GOAL")).strip_edges().to_upper()
	var icon_kind := StringName(driver.get("icon_kind", &"goal"))
	var handoff_kind := StringName(driver.get("handoff_kind", &""))
	var source_label := String(driver.get("source_label", "")).strip_edges().to_upper()
	var handoff_context := ""
	match handoff_kind:
		&"claim_file":
			handoff_context = " Returning from %s's exact file." % source_label
		&"hen_dossier":
			handoff_context = " Returning from %s's hen dossier." % source_label
	office._campaign_order_return_cue = {
		"serial": office._campaign_order_return_serial,
		"objective_id": String(objective_id),
		"objective_title": title,
		"order_index": int(driver.get("order_index", -1)),
		"metric": String(driver.get("metric", "")),
		"icon_kind": String(icon_kind),
		"driver_action_id": String(driver.get("action_id", "")),
		"handoff_kind": String(handoff_kind),
		"copy": "RETURN: %s" % title,
		"accessible_text": (
			"Return to Flockwatch Today and focus %s.%s "
			+ "This only restores context; no gameplay choice is filed."
		) % [title, handoff_context],
	}


func _activate_campaign_order_return_cue() -> void:
	if office._campaign_order_return_cue.is_empty():
		return
	_clear_campaign_order_page_arrival()
	if office._routing_ui != null and office._routing_ui.has_method("clear_dispatch_tray_arrival"):
		office._routing_ui.clear_dispatch_tray_arrival()
	var cue := office._campaign_order_return_cue.duplicate(true)
	var objective_id := StringName(cue.get("objective_id", &""))
	var order_index := int(cue.get("order_index", -1))
	office._campaign_order_return_activation_serial += 1
	office._campaign_order_return_cue.clear()
	office._open_flockwatch_page(FlockwatchNavigation.PAGE_TODAY)
	var target_available := false
	for glance in office._campaign_order_glances:
		if (
			StringName(glance.get_meta("objective_id", &"")) == objective_id
			and glance.is_visible_in_tree()
		):
			target_available = true
			break
	office._last_campaign_order_return_result = {
		"serial": office._campaign_order_return_activation_serial,
		"source_serial": int(cue.get("serial", 0)),
		"objective_id": String(objective_id),
		"order_index": order_index,
		"icon_kind": String(cue.get("icon_kind", "goal")),
		"handoff_kind": String(cue.get("handoff_kind", "")),
		"target_available": target_available,
		"filed_choice": false,
	}
	office.call_deferred("_focus_campaign_order_glance", objective_id, order_index)
	if office._simulation != null:
		office._update_guidance(office._simulation.snapshot())


func _open_campaign_order_driver_page(
	page_id: StringName,
	target_names: PackedStringArray,
) -> Control:
	office._open_flockwatch_page(page_id)
	if office._flockwatch_navigation == null or office._flockwatch_navigation.current_page_id() != page_id:
		return null
	var target: Control
	for target_name: String in target_names:
		var candidate := office.find_child(target_name, true, false) as Control
		if candidate != null and candidate.is_visible_in_tree():
			target = candidate
			break
	if target == null:
		return null
	var scroll := office._flockwatch_navigation.page_scroll(page_id)
	if scroll != null:
		# A large section can already intersect the viewport while its meaningful
		# heading remains far above it, causing ensure_control_visible() to retain
		# stale reading context. Land the exact driver target at the reading edge.
		var component_offset := (
			target.global_position.y
			- scroll.global_position.y
			+ float(scroll.scroll_vertical)
			- 8.0
		)
		scroll.scroll_vertical = maxi(0, int(component_offset))
	office._flockwatch_navigation.focus_current_tab()
	_acknowledge_campaign_order_page_arrival(target, page_id)
	return target


func _acknowledge_campaign_order_page_arrival(
	target: Control,
	page_id: StringName,
) -> void:
	if target == null or not is_instance_valid(target) or not target.is_visible_in_tree():
		return
	_clear_campaign_order_page_arrival()
	office._campaign_order_page_arrival_serial += 1
	office._campaign_order_page_arrival_target = target
	office._campaign_order_page_arrival_target_name = String(target.name)
	office._campaign_order_page_arrival_page_id = page_id
	office._campaign_order_page_arrival_active = true
	office._campaign_order_page_arrival_reduced_motion = office._prefers_reduced_motion()
	office._campaign_order_page_arrival_animated = not office._campaign_order_page_arrival_reduced_motion
	if target is PanelContainer:
		office._campaign_order_page_arrival_had_panel_override = target.has_theme_stylebox_override(
			"panel"
		)
		office._campaign_order_page_arrival_original_style = target.get_theme_stylebox("panel")
		if office._campaign_order_page_arrival_original_style != null:
			var arrival_style := (
				office._campaign_order_page_arrival_original_style.duplicate() as StyleBox
			)
			if arrival_style is StyleBoxFlat:
				var arrival_flat := arrival_style as StyleBoxFlat
				arrival_flat.border_color = Color("f4d27b")
				arrival_flat.set_border_width_all(2)
				target.add_theme_stylebox_override("panel", arrival_flat)
	target.modulate = Color("fff0bd")
	var arrival_serial := office._campaign_order_page_arrival_serial
	if not office._campaign_order_page_arrival_reduced_motion:
		office._campaign_order_page_arrival_tween = office._presentation_tween(target)
		office._campaign_order_page_arrival_tween.tween_interval(0.12)
		office._campaign_order_page_arrival_tween.tween_property(
			target,
			"modulate",
			Color.WHITE,
			0.42,
		)
	office.get_tree().create_timer(0.62).timeout.connect(
		_settle_campaign_order_page_arrival.bind(arrival_serial)
	)


func _settle_campaign_order_page_arrival(arrival_serial: int) -> void:
	if (
		arrival_serial != office._campaign_order_page_arrival_serial
		or not office._campaign_order_page_arrival_active
	):
		return
	if (
		office._campaign_order_page_arrival_target is PanelContainer
		and office._campaign_order_page_arrival_original_style is StyleBoxFlat
	):
		if (
			office._campaign_order_page_arrival_tween != null
			and office._campaign_order_page_arrival_tween.is_valid()
		):
			office._campaign_order_page_arrival_tween.kill()
		office._campaign_order_page_arrival_tween = null
		office._campaign_order_page_arrival_target.modulate = Color.WHITE
		var pinned_style := (
			office._campaign_order_page_arrival_original_style.duplicate() as StyleBoxFlat
		)
		var pinned_border := Color("d9c47d")
		pinned_border.a = 0.72
		pinned_style.border_color = pinned_border
		if (
			pinned_style.border_width_left
			+ pinned_style.border_width_top
			+ pinned_style.border_width_right
			+ pinned_style.border_width_bottom
			== 0
		):
			pinned_style.set_border_width_all(1)
		office._campaign_order_page_arrival_target.add_theme_stylebox_override(
			"panel",
			pinned_style,
		)
		office._campaign_order_page_arrival_active = false
		office._campaign_order_page_arrival_pinned = true
		return
	_clear_campaign_order_page_arrival()


func _clear_campaign_order_page_arrival() -> void:
	if (
		office._campaign_order_page_arrival_tween != null
		and office._campaign_order_page_arrival_tween.is_valid()
	):
		office._campaign_order_page_arrival_tween.kill()
	office._campaign_order_page_arrival_tween = null
	if (
		office._campaign_order_page_arrival_target != null
		and is_instance_valid(office._campaign_order_page_arrival_target)
	):
		if office._campaign_order_page_arrival_target is PanelContainer:
			if (
				office._campaign_order_page_arrival_had_panel_override
				and office._campaign_order_page_arrival_original_style != null
			):
				office._campaign_order_page_arrival_target.add_theme_stylebox_override(
					"panel",
					office._campaign_order_page_arrival_original_style,
				)
			else:
				office._campaign_order_page_arrival_target.remove_theme_stylebox_override(
					"panel"
				)
		office._campaign_order_page_arrival_target.modulate = Color.WHITE
	office._campaign_order_page_arrival_target = null
	office._campaign_order_page_arrival_original_style = null
	office._campaign_order_page_arrival_had_panel_override = false
	office._campaign_order_page_arrival_active = false
	office._campaign_order_page_arrival_pinned = false


func _refresh_campaign_order_glance_focus_style(glance: Label) -> void:
	var tile := office._flockwatch_glance_tile(glance)
	if tile == null:
		return
	var accent: Color = glance.get_meta("focus_accent", Color("71838b"))
	var focused := (
		glance.has_focus()
		or office._focused_campaign_order_id == StringName(glance.get_meta("objective_id", &""))
	)
	# Goal counts change every tick; the panel only changes with focus or status.
	if tile.has_meta("paint_accent") and tile.get_meta("paint_accent") == accent and bool(tile.get_meta("direct_focus", false)) == focused:
		return
	tile.set_meta("paint_accent", accent)
	var style := office._panel_style(Color("182530"), 0.96, 6, 2 if focused else 1)
	style.border_color = Color(accent, 0.96 if focused else 0.34)
	style.content_margin_left = 6.0
	style.content_margin_right = 6.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	tile.add_theme_stylebox_override("panel", style)
	tile.set_meta("direct_focus", focused)


func _campaign_objective_action_glance(
	metric: StringName,
	comparison: StringName,
	actual: int,
	target: int,
	eggs_today: int,
	on_track: bool,
) -> String:
	match metric:
		&"eggs":
			var remaining := maxi(0, target - actual)
			return "LAY %d EGGS\n%d / %d  ·  %s" % [
				target,
				actual,
				target,
				"DONE" if remaining == 0 else "%d LEFT" % remaining,
			]
		&"crack_rate_basis_points":
			if eggs_today == 0:
				return "CRACKS ≤ %.0f%%\nEGG 1 PENDING" % (float(target) / 100.0)
			return "CRACKS ≤ %.0f%%\n%.1f%%  ·  %s" % [
				float(target) / 100.0,
				float(actual) / 100.0,
				"SAFE" if on_track else "OVER",
			]
		&"welfare", &"average_welfare":
			return "WELFARE %d+\n%d NOW  ·  %s" % [
				target,
				actual,
				"SAFE" if on_track else "NEED %d" % maxi(0, target - actual),
			]
		&"farmer_favor", &"average_farmer_favor":
			return "FAVOR %d+\n%d  ·  %s" % [
				target,
				actual,
				"SAFE" if on_track else "NEED %d" % maxi(0, target - actual),
			]
	var label := office._campaign_objective_short_label(metric)
	var difference := (
		maxi(0, actual - target)
		if comparison == &"maximum" else
		maxi(0, target - actual)
	)
	return "%s %s %d\n%d NOW  ·  %s" % [
		label,
		"≤" if comparison == &"maximum" else "≥",
		target,
		actual,
		"SAFE" if on_track else ("OVER %d" if comparison == &"maximum" else "NEED %d") % difference,
	]


func _sync_live_order_badge(
	on_track: int,
	total: int,
	senior_mode: bool,
	order_states: Array[Dictionary] = [],
) -> void:
	if office._campaign_ui == null or not office._campaign_ui.has_method("set_live_order_progress"):
		return
	var context := StringName("probation:%d" % (office._campaign_state.completed_shifts + 1))
	if senior_mode and office._senior_roost_state != null:
		context = StringName("senior:%d:%d" % [
			office._senior_roost_state.current_year_number(),
			office._senior_roost_state.current_quarter_in_year(),
		])
	var delta := int(office._campaign_ui.set_live_order_progress(on_track,
		total,
		context,
		order_states,
	))
	if delta == 0 or office._audio_feedback == null:
		return
	if delta > 0:
		office._audio_feedback.play_policy_stamp()
	else:
		office._audio_feedback.play_shift_alert(0.28)
