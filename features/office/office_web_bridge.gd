class_name OfficeWebBridge
extends RefCounted

## Browser mirror: serializes runtime, preferences, accessibility, and Tribute
## run state for the Web wrapper without probation/Senior-Roost overhead.

const FloorToyActionsScript := preload("res://core/simulation/floor_toy_actions.gd")

var office: Office


func _init(owner_node: Office) -> void:
	office = owner_node


func boot_timing_snapshot() -> Dictionary:
	var snapshot := office._boot_timing.duplicate(true)
	if office._office_storytelling != null:
		snapshot["optional_visuals"] = office._office_storytelling.optional_visual_build_snapshot()
	return snapshot


func _load_web_player_preferences() -> Dictionary:
	if not OS.has_feature("web"):
		office._web_preferences_mirror_status = "not_applicable"
		return {}
	var bridge := JavaScriptBridge.get_interface("__pecking_order_preferences_bridge")
	if bridge == null:
		office._web_preferences_mirror_status = "bridge_unavailable"
		return {}
	var payload_value: Variant = bridge.call("load")
	if typeof(payload_value) != TYPE_STRING:
		office._web_preferences_mirror_status = "bridge_invalid_result"
		return {}
	var payload := String(payload_value)
	if payload.is_empty():
		office._web_preferences_mirror_status = "missing"
		return {}
	var preferences: Dictionary = office._web_preferences_mirror.decode(payload)
	if preferences.is_empty():
		office._web_preferences_mirror_status = "invalid"
		push_warning(office._web_preferences_mirror.last_error)
		return {}
	office._web_preferences_mirror_status = "loaded"
	return preferences


func _save_web_player_preferences() -> bool:
	if not OS.has_feature("web"):
		office._web_preferences_mirror_status = "not_applicable"
		return true
	var payload: String = office._web_preferences_mirror.encode(office._player_preferences)
	if payload.is_empty():
		office._web_preferences_mirror_status = "failed"
		push_warning(office._web_preferences_mirror.last_error)
		return false
	var bridge := JavaScriptBridge.get_interface("__pecking_order_preferences_bridge")
	if bridge == null:
		office._web_preferences_mirror_status = "bridge_unavailable"
		return false
	var saved := bool(bridge.call("save", payload))
	office._web_preferences_mirror_status = "saved" if saved else "failed"
	return saved


func _install_web_checkpoint_bridge() -> void:
	if not OS.has_feature("web"):
		return
	var window := JavaScriptBridge.get_interface("window")
	if window == null:
		return
	office._web_mobile_action_callback = JavaScriptBridge.create_callback(
		_on_web_mobile_action_requested
	)
	window.set("__pecking_order_mobile_action", office._web_mobile_action_callback)
	office._web_focus_pause_callback = JavaScriptBridge.create_callback(
		_on_web_focus_pause_requested
	)
	window.set("__pecking_order_set_focus_paused", office._web_focus_pause_callback)
	office._web_diagnostic_request_callback = JavaScriptBridge.create_callback(
		_on_web_diagnostic_requested
	)
	window.set("__pecking_order_request_diagnostic", office._web_diagnostic_request_callback)
	office._web_accessibility_request_callback = JavaScriptBridge.create_callback(
		_on_web_accessibility_state_requested
	)
	window.set(
		"__pecking_order_request_accessibility_state",
		office._web_accessibility_request_callback,
	)


func _on_web_diagnostic_requested(_arguments: Array) -> void:
	var snapshot := office._pending_web_diagnostic_snapshot
	if snapshot.is_empty() and office._simulation != null:
		snapshot = office._simulation.snapshot(true)
	office._serialize_web_diagnostic_state(snapshot)


func _on_web_accessibility_state_requested(_arguments: Array) -> void:
	if not OS.has_feature("web"):
		return
	var snapshot := office._pending_web_diagnostic_snapshot
	if snapshot.is_empty() and office._simulation != null:
		snapshot = office._simulation.snapshot(true)
	var summary := _web_accessibility_summary(snapshot)
	var announcement := _web_accessibility_announcement(snapshot, summary)
	var window := JavaScriptBridge.get_interface("window")
	if window != null:
		window.set("__pecking_order_accessibility_state", JSON.stringify({
			"loaded": true,
			"accessibility_summary": summary,
			"accessibility_announcement": announcement,
		}))


func _on_web_mobile_action_requested(arguments: Array) -> void:
	if arguments.is_empty():
		return
	var action := StringName(String(arguments[0]).strip_edges().to_lower())
	match action:
		&"settings":
			office._on_settings_requested()
		&"overview":
			if office._settings_ui != null and office._settings_ui.is_open():
				office._on_settings_close_requested()
			elif office._camera_controller != null and not office._blocking_management_surface_open():
				office._camera_controller.show_overview()
		&"flockwatch":
			var toys := office.find_child("OfficeFloorToys", true, false)
			if toys != null and toys.has_method("toggle_hub"):
				toys.call("toggle_hub")
		&"zoom_in", &"zoom_out":
			if (
				office._camera_controller != null
				and office._camera_controller.is_processing_unhandled_input()
				and not office._blocking_management_surface_open()
			):
				office._camera_controller.request_zoom_step(action == &"zoom_in")
		&"cycle_hen":
			if (
				office._camera_controller != null
				and office._camera_controller.is_processing_unhandled_input()
				and not office._blocking_management_surface_open()
			):
				office._camera_controller.cycle_worker(1)
		_:
			return
	if office._simulation != null:
		_publish_web_diagnostic_state(office._simulation.snapshot())


func _on_web_focus_pause_requested(arguments: Array) -> void:
	if arguments.is_empty() or typeof(arguments[0]) != TYPE_BOOL:
		return
	var unfocused := bool(arguments[0])
	office._set_audio_focus_paused(unfocused)
	office._set_application_focus_paused(unfocused)


func office_physical_presentation_snapshot() -> Dictionary:
	return office._office_physical_presentation_state(office._displayed_office_capacity).duplicate(true)


func capacity_commissioning_snapshot() -> Dictionary:
	return office._capacity_commissioning_state.duplicate(true)


func _web_accessibility_summary(snapshot: Dictionary) -> String:
	var held_confirmation := _active_held_confirmation_accessibility_event()
	if not held_confirmation.is_empty():
		var safe_return := office._active_held_confirmation_primary_action_state()
		return _web_accessibility_text(
			"%s Objective: %s" % [
				String(held_confirmation.get("text", "")),
				String(safe_return.get(
					"accessible_text",
					"Review the irreversible filing or choose the safe return; no change occurs until confirmation.",
				)),
			],
			2200,
		)
	if office._settings_ui != null and office._settings_ui.is_open():
		return "%s Return to the Floor when finished." % office._settings_ui.accessible_text()
	if office._dispatch_lane != &"":
		var recommended := office._dispatch_candidate_for(office._dispatch_recommended_worker_id)
		return (
			"%s %s file selected. %s Choose a hen in the office. Star: %s, best fit, adds one flow. Check marks are safe alternatives and hold flow; warning triangles are risky alternatives and reset flow. Hover a hen for pace and shell-risk forecast. Other marked hens remain valid choices. Cancel returns the tray."
			% [
				String(office._dispatch_file_preview.get("symbol", "")),
				String(office._dispatch_file_preview.get("label", office._dispatch_lane_label(office._dispatch_lane))),
				String(office._dispatch_file_preview.get("reason", "")),
				String(recommended.get("worker_name", "unknown")),
			]
		)
	if office._workstation_feedback != null:
		var landing := office._workstation_feedback.dispatch_landing_snapshot()
		if bool(landing.get("active", false)):
			if bool(landing.get("work_started", false)):
				var work_copy := (
					"%s began peckwork on the best-fit %s file. Fit chain x%d."
					if bool(landing.get("recommended", false)) else
					"%s began peckwork on the routed %s file. The best-fit chain did not advance."
				)
				return work_copy % [
					String(landing.get("worker_name", "The selected hen")),
					office._dispatch_lane_label(StringName(landing.get("lane", &""))),
					int(landing.get("fit_chain", 0)),
				] if bool(landing.get("recommended", false)) else work_copy % [
					String(landing.get("worker_name", "The selected hen")),
					office._dispatch_lane_label(StringName(landing.get("lane", &""))),
				]
			var landing_copy := (
				"Best-fit %s file landed at %s's desk. Fit chain x%d."
				if bool(landing.get("recommended", false)) else
				"%s file routed to %s's desk. The best-fit chain did not advance."
			)
			return landing_copy % [
				office._dispatch_lane_label(StringName(landing.get("lane", &""))),
				String(landing.get("worker_name", "the selected hen")),
				int(landing.get("fit_chain", 0)),
			] if bool(landing.get("recommended", false)) else landing_copy % [
				office._dispatch_lane_label(StringName(landing.get("lane", &""))),
				String(landing.get("worker_name", "the selected hen")),
			]
	if office._simulation != null:
		var run := FloorToyActionsScript.tribute_run_state(office._simulation)
		if run != null:
			var hud := office.find_child("TributeRunHud", true, false) as TributeRunHud
			if hud != null and hud.is_main_menu_open():
				return "Rotisserie Tribute main menu open. Choose a starter deck and begin a run."
			return "Shift %d. Quota %d of %d points. %d of %d Work Bells remaining. Cash $%.2f." % [
				run.shift_number,
				run.quota_pts,
				run.quota_target_pts,
				run.bells_left,
				run.bells_max,
				float(office._simulation.revenue_cents) / 100.0,
			]
	return "Coop active. Cash $%.2f." % (float(int(snapshot.get("revenue_cents", 0))) / 100.0)


func _active_status_accessible_detail() -> String:
	if (
		office._ticker_last_text.is_empty()
		or office._ticker_last_publish_msec < 0
		or Time.get_ticks_msec() - office._ticker_last_publish_msec > office._status_toast_hold_msec()
		or office._status_priority(office._ticker_last_text) != &"action"
		or not office._should_present_status_toast(office._ticker_last_text)
	):
		return ""
	return (
		office._ticker_last_accessible_text
		if not office._ticker_last_accessible_text.is_empty() else
		office._ticker_last_text
	)


func _held_confirmation_surface_id(dialog: ConfirmationDialog) -> String:
	match dialog.name:
		&"ClaimResolutionConfirmation":
			return "claimant_path"
		&"StaffReleaseConfirmation":
			return "hen_release"
		&"ManagerRecruitConfirmation":
			return "manager_succession"
		&"FlockRelationsDispositionConfirmation":
			return "flock_relations_disposition"
		&"FarmerRelationsCampaignConfirmation":
			return "public_campaign"
		_:
			return String(dialog.name).to_snake_case()


func _active_held_confirmation_accessibility_event() -> Dictionary:
	if office.get_tree() == null:
		return {}
	for node: Node in office.get_tree().get_nodes_in_group(&"held_confirmation_dialogs"):
		var dialog := node as ConfirmationDialog
		if dialog == null or not office.is_ancestor_of(dialog) or not dialog.visible:
			continue
		var surface_id := _held_confirmation_surface_id(dialog)
		var accessible_text := String(dialog.get_meta("accessible_text", "")).strip_edges()
		if accessible_text.is_empty():
			accessible_text = "%s. %s Confirm: %s. Safe return: %s. No change until you confirm." % [
				dialog.title,
				dialog.dialog_text.replace("\n", " "),
				dialog.get_ok_button().text,
				dialog.get_cancel_button().text,
			]
		return {
			"kind": "held_confirmation_%s" % surface_id,
			"text": accessible_text,
		}
	return {}


func _web_accessibility_text(value: String, limit: int) -> String:
	var compact := value.replace("\n", " ").replace("\t", " ").strip_edges()
	while "  " in compact:
		compact = compact.replace("  ", " ")
	if compact.length() > limit:
		return compact.substr(0, maxi(0, limit - 1)).strip_edges() + "…"
	return compact


func _web_accessibility_announcement(snapshot: Dictionary, summary: String = "") -> Dictionary:
	var kind: StringName = &""
	var text := summary if not summary.is_empty() else _web_accessibility_summary(snapshot)
	var action_status_detail := _active_status_accessible_detail()
	var action_status_suffix := (
		" Latest action: %s" % action_status_detail
		if not action_status_detail.is_empty() else
		""
	)
	var held_confirmation := _active_held_confirmation_accessibility_event()
	if not held_confirmation.is_empty():
		kind = StringName(held_confirmation.get("kind", "held_confirmation"))
		text = String(held_confirmation.get("text", ""))
	elif office._settings_ui != null and office._settings_ui.is_open():
		kind = &"settings"
		text = (
			"Coop Settings and Controls opened. Objective: adjust a preference or "
			+ "control binding, then choose Return to the Floor."
		)
	elif (
		office._campus_portfolio_reveal_ui != null
		and bool(office._campus_portfolio_reveal_ui.call("is_reveal_visible"))
	):
		kind = &"campus_portfolio_reveal"
		var campus_reveal_action := (
			office._campus_portfolio_reveal_ui.call("primary_action_state") as Dictionary
		)
		text = "Campus build reveal opened. Objective: %s Receipt: %s" % [
			String(campus_reveal_action.get(
				"accessible_text",
				"Acknowledge the campus receipt and return to the prior office surface.",
			)),
			_web_accessibility_text(
				String(office._campus_portfolio_reveal_ui.call("accessible_text")),
				700,
			),
		]
	elif office._dispatch_lane != &"":
		kind = &"route_selection"
		text = _web_accessibility_text(text, 520)
	elif office._workstation_feedback != null and bool(
		office._workstation_feedback.dispatch_landing_snapshot().get("active", false)
	):
		kind = &"route_receipt"
		text = _web_accessibility_text(text, 520)
	elif office._decision_host != null and office._decision_host.visible and not office._active_decision.is_empty():
		kind = &"management_decision"
		var decision_title := (
			office._decision_title.text
			if office._decision_title != null else
			String(office._active_decision.get("title", "Decision required"))
		)
		var decision_selection := ""
		if not office._selected_decision_option.is_empty():
			decision_selection = " Selected response: %s." % String(office._selected_decision_option).replace("_", " ")
		var decision_preview := (
			_web_accessibility_text(String(office._decision_preview.get_meta(
				"accessible_text",
				office._decision_preview.text,
			)), 420)
			if office._decision_preview != null else
			""
		)
		var decision_action := office._decision_primary_action_state()
		var decision_objective := (
			"Objective: %s" % String(decision_action.get("accessible_text", ""))
			if not office._selected_decision_option.is_empty() else
			"Objective: review the response, then authorize or stay paused."
		)
		text = "%s.%s %s %s" % [
			decision_title,
			decision_selection,
			decision_preview,
			decision_objective,
		]
	elif office._flockwatch_open and office._flockwatch_navigation != null:
		kind = &"flockwatch"
		var required_flockwatch_action := office._flockwatch_navigation.context_action_accessible_text()
		var flockwatch_feedback := (
			action_status_detail
			if not action_status_detail.is_empty() else
			office._flockwatch_navigation.last_feedback()
		)
		if required_flockwatch_action.is_empty():
			text = "Flockwatch opened to %s. %s Objective: review the open filing, then close Flockwatch to return to the floor." % [
				office._flockwatch_navigation.current_page_title(),
				_web_accessibility_text(flockwatch_feedback, 360),
			]
		else:
			text = "Flockwatch opened to %s. %s Required action: %s Objective: complete it when ready, or review another filing first." % [
				office._flockwatch_navigation.current_page_title(),
				_web_accessibility_text(flockwatch_feedback, 360),
				_web_accessibility_text(required_flockwatch_action, 360),
			]
	elif office._capital_blueprint_ui != null and bool(office._capital_blueprint_ui.call("is_open")):
		kind = &"capital_plan"
		text = "Capital Blueprint opened. Objective: compare the selected facility, file an affordable plan, or return.%s" % action_status_suffix
	elif office._campus_expansion_ui != null and bool(office._campus_expansion_ui.call("is_open")):
		kind = &"campus_expansion"
		text = "Campus Expansion opened. Objective: review the selected socket, file it, or return.%s" % action_status_suffix
	elif office._campus_portfolio_ui != null and bool(office._campus_portfolio_ui.call("is_open")):
		kind = &"campus_portfolio"
		text = "Campus Portfolio opened. Objective: review the selected parcel and module, file it, or return.%s" % action_status_suffix
	elif (
		office._commissioning_reveal_ui != null
		and bool(office._commissioning_reveal_ui.call("is_reveal_visible"))
	):
		kind = &"commissioning_receipt"
		text = "Facility commissioning receipt opened. Objective: review the filed effects, then acknowledge the receipt."
	elif office._character_dialogue_ui != null and office._character_dialogue_ui.is_presenting():
		kind = &"character_dialogue"
		text = _web_accessibility_text(
			"%s Objective: read or file away this character aside."
			% office._character_dialogue_ui.accessibility_text(),
			700,
		)
	elif bool(office._latest_action_outcome_receipt.get("visible", false)):
		kind = &"action_feedback"
		text = String(office._latest_action_outcome_receipt.get(
			"accessible_text",
			"Decision consequences filed.",
		))
	elif office._ticker_panel != null and office._ticker_panel.visible and not office._ticker_visible_copy.is_empty():
		kind = &"notification"
		text = String(
			office._ticker_label.get_meta("accessible_text", office._ticker_visible_copy)
			if office._ticker_label != null else
			office._ticker_visible_copy
		)
	else:
		return {"kind": "", "key": "", "text": ""}
	text = _web_accessibility_text(text, 1000)
	if text.is_empty():
		return {"kind": "", "key": "", "text": ""}
	return {
		"kind": String(kind),
		"key": "%s:%s" % [String(kind), str(hash(text))],
		"text": text,
	}


func _publish_web_diagnostic_state(snapshot: Dictionary) -> void:
	office._pending_web_diagnostic_snapshot = snapshot
	office._web_diagnostic_dirty = true
	if not OS.has_feature("web"):
		return
	_serialize_web_diagnostic_state(snapshot)


func _serialize_web_diagnostic_state(snapshot: Dictionary) -> void:
	if not OS.has_feature("web"):
		office._web_diagnostic_dirty = false
		return
	var summary := _web_accessibility_summary(snapshot)
	var announcement := _web_accessibility_announcement(snapshot, summary)
	var tribute_info := {}
	var active_stage := "active"
	if office._simulation != null:
		var run := FloorToyActionsScript.tribute_run_state(office._simulation)
		if run != null:
			var hud := office.find_child("TributeRunHud", true, false) as TributeRunHud
			if hud != null and hud.is_main_menu_open():
				active_stage = "title"
			tribute_info = {
				"shift_number": run.shift_number,
				"quota_pts": run.quota_pts,
				"quota_target_pts": run.quota_target_pts,
				"bells_left": run.bells_left,
				"bells_max": run.bells_max,
				"shift_mult": run.shift_mult,
				"phase": int(run.phase),
				"deck_id": String(run.launched_deck_id),
			}
	var state := {
		"loaded": true,
		"campaign_stage": active_stage,
		"boot": boot_timing_snapshot(),
		"settings": {
			"visible": office._settings_ui != null and office._settings_ui.is_open(),
			"visual_quality": String(office._player_preferences.get("visual_quality", "balanced")),
			"accessible_text": office._settings_ui.accessible_text() if office._settings_ui != null and office._settings_ui.is_open() else "",
		},
		"tribute": tribute_info,
		"revenue_cents": int(snapshot.get("revenue_cents", 0)),
		"eggs_today": int(snapshot.get("eggs_today", 0)),
		"accessibility_summary": summary,
		"accessibility_announcement": announcement,
	}
	var window := JavaScriptBridge.get_interface("window")
	if window != null:
		var serialized := JSON.stringify(office._json_safe_variant(state))
		window.set("__pecking_order_state", serialized)
		window.set("__pecking_order_accessibility_state", JSON.stringify({
			"loaded": true,
			"accessibility_summary": summary,
			"accessibility_announcement": announcement,
		}))
	office._web_diagnostic_dirty = false


func settlement_destination_ack_snapshot() -> Dictionary:
	var pulses: Array[Dictionary] = []
	var active_count := 0
	for visual in office._settlement_destination_ack_pool:
		if visual.active:
			active_count += 1
		pulses.append(office._settlement_destination_ack_receipt(
			visual,
			office._prefers_reduced_motion(),
		))
	return {
		"pooled_count": office._settlement_destination_ack_pool.size(),
		"active_count": active_count,
		"started_total": office._settlement_destination_ack_total,
		"merged_total": office._settlement_destination_ack_merged_total,
		"bounded_by_kind": true,
		"reduced_motion": office._prefers_reduced_motion(),
		"pulses": pulses,
		"last_by_kind": office._settlement_destination_ack_last_by_kind.duplicate(true),
	}


func fund_debit_feedback_snapshot() -> Dictionary:
	var active: Array[Dictionary] = []
	for visual in office._fund_debit_chip_pool:
		if visual.active:
			active.append(office._fund_debit_receipt(visual, office._prefers_reduced_motion()))
	return {
		"pooled_count": office._fund_debit_chip_pool.size(),
		"active_count": active.size(),
		"started_total": office._fund_debit_started_total,
		"merged_total": office._fund_debit_merged_total,
		"recycled_total": office._fund_debit_recycled_total,
		"bounded": true,
		"source_id": "feed_fund_counter",
		"reduced_motion": office._prefers_reduced_motion(),
		"active_debits": active,
		"last_receipt": office._fund_debit_last_receipt.duplicate(true),
	}


func fund_credit_batch_snapshot() -> Dictionary:
	var batches: Array[Dictionary] = []
	var total_eggs := 0
	var total_value_cents := 0
	for visual in office._active_fund_credit_chips:
		if not visual.active:
			continue
		total_eggs += visual.egg_count
		total_value_cents += visual.value_cents
		var panel_rect := visual.panel.get_global_rect()
		panel_rect.position -= office._ui_root.get_global_rect().position
		batches.append({
			"batch_serial": int(visual.panel.get_meta("batch_serial", 0)),
			"egg_count": visual.egg_count,
			"value_cents": visual.value_cents,
			"quality": String(visual.quality),
			"quality_counts": visual.quality_counts.duplicate(true),
			"label": visual.label.text,
			"elapsed": visual.elapsed,
			"animated": not office._prefers_reduced_motion(),
			"capture_staged": visual.capture_staged,
			"visible": visual.panel.visible,
			"deferred": visual.deferred,
			"deferred_elapsed": visual.deferred_elapsed,
			"deferred_reason": String(visual.deferred_reason),
			"released_after_defer": visual.released_after_defer,
			"release_serial": visual.release_serial,
			"desired_source_center": visual.desired_source_center,
			"safe_source_center": visual.safe_source_center,
			"placement_clamped": visual.placement_clamped,
			"panel_rect": panel_rect,
			"accessible_text": String(visual.panel.get_meta("accessible_text", "")),
		})
	return {
		"pooled_chip_count": office._fund_credit_chip_pool.size(),
		"active_batch_count": batches.size(),
		"total_eggs": total_eggs,
		"total_value_cents": total_value_cents,
		"merge_window_seconds": Office.FUND_CREDIT_CHIP_MERGE_SECONDS,
		"reduced_motion": office._prefers_reduced_motion(),
		"placement": office._last_settlement_feedback_placement.duplicate(true),
		"arbitration": settlement_feedback_arbitration_snapshot(),
		"batches": batches,
	}


func auxiliary_settlement_snapshot() -> Dictionary:
	var batches: Array[Dictionary] = []
	var stock_eggs := 0
	var stock_value_cents := 0
	var pecks_restored := 0
	for visual in office._active_auxiliary_settlement_chips:
		if not visual.active:
			continue
		if visual.kind == &"refund":
			pecks_restored += visual.item_count
		else:
			stock_eggs += visual.item_count
			stock_value_cents += visual.value_cents
		var panel_rect := visual.panel.get_global_rect()
		panel_rect.position -= office._ui_root.get_global_rect().position
		batches.append({
			"batch_serial": int(visual.panel.get_meta("batch_serial", 0)),
			"kind": String(visual.kind),
			"item_count": visual.item_count,
			"value_cents": visual.value_cents,
			"charges_after": visual.charges_after,
			"quality": String(visual.quality),
			"quality_counts": visual.quality_counts.duplicate(true),
			"label": visual.label.text,
			"elapsed": visual.elapsed,
			"animated": not office._prefers_reduced_motion(),
			"capture_staged": visual.capture_staged,
			"visible": visual.panel.visible,
			"deferred": visual.deferred,
			"deferred_elapsed": visual.deferred_elapsed,
			"deferred_reason": String(visual.deferred_reason),
			"released_after_defer": visual.released_after_defer,
			"release_serial": visual.release_serial,
			"desired_source_center": visual.desired_source_center,
			"safe_source_center": visual.safe_source_center,
			"placement_clamped": visual.placement_clamped,
			"panel_rect": panel_rect,
			"accessible_text": String(visual.panel.get_meta("accessible_text", "")),
		})
	return {
		"pooled_chip_count": office._auxiliary_settlement_chip_pool.size(),
		"active_batch_count": batches.size(),
		"stock_eggs": stock_eggs,
		"stock_value_cents": stock_value_cents,
		"pecks_restored": pecks_restored,
		"merge_window_seconds": Office.AUXILIARY_SETTLEMENT_CHIP_MERGE_SECONDS,
		"reduced_motion": office._prefers_reduced_motion(),
		"placement": office._last_settlement_feedback_placement.duplicate(true),
		"arbitration": settlement_feedback_arbitration_snapshot(),
		"batches": batches,
	}


func settlement_feedback_arbitration_snapshot() -> Dictionary:
	var deferred_count := 0
	var visible_count := 0
	var released_count := 0
	for visual in office._active_fund_credit_chips:
		if not visual.active:
			continue
		if visual.deferred:
			deferred_count += 1
		if visual.panel != null and visual.panel.visible:
			visible_count += 1
		if visual.released_after_defer:
			released_count += 1
	for visual in office._active_auxiliary_settlement_chips:
		if not visual.active:
			continue
		if visual.deferred:
			deferred_count += 1
		if visual.panel != null and visual.panel.visible:
			visible_count += 1
		if visual.released_after_defer:
			released_count += 1
	return {
		"attention": office._settlement_feedback_attention_state(),
		"active_batch_count": (
			office._active_fund_credit_chips.size()
			+ office._active_auxiliary_settlement_chips.size()
		),
		"visible_batch_count": visible_count,
		"deferred_batch_count": deferred_count,
		"released_batch_count": released_count,
		"deferred_total": office._settlement_feedback_deferred_total,
		"released_total": office._settlement_feedback_released_total,
		"suppressed_total": office._settlement_feedback_suppressed_total,
		"max_defer_seconds": Office.SETTLEMENT_FEEDBACK_MAX_DEFER_SECONDS,
		"last_suppressed": office._settlement_feedback_last_suppressed.duplicate(true),
		"release_serial": office._settlement_feedback_release_serial,
		"release_cue_count": office._settlement_feedback_release_cue_count,
		"last_release": office._settlement_feedback_last_release.duplicate(true),
		"route_handoff": office._settlement_feedback_route_handoff.duplicate(true),
		"last_route_handoff": office._settlement_feedback_last_route_handoff.duplicate(true),
		"route_handoff_timeout_seconds": Office.SETTLEMENT_ROUTE_HANDOFF_TIMEOUT_SECONDS,
		"receipt_surfaces": [
			"feed_fund_counter",
			"flockwatch_inventory_ledger",
			"priority_peck_meter",
			"workstation_acknowledgment",
			"selected_hen_last_egg",
			"shift_record",
		],
	}


func settlement_feedback_placement_snapshot() -> Dictionary:
	var cards: Array[Dictionary] = []
	var root_size := office._ui_root.get_global_rect().size if office._ui_root != null else Vector2.ZERO
	var root_origin := office._ui_root.get_global_rect().position if office._ui_root != null else Vector2.ZERO
	for visual in office._active_fund_credit_chips:
		if not visual.active or visual.panel == null:
			continue
		var panel_rect := visual.panel.get_global_rect()
		panel_rect.position -= root_origin
		cards.append({
			"id": "fund",
			"rect": panel_rect,
			"visible": visual.panel.visible,
			"deferred": visual.deferred,
			"placement_clamped": visual.placement_clamped,
			"desired_source_center": visual.desired_source_center,
			"safe_source_center": visual.safe_source_center,
		})
	for visual in office._active_auxiliary_settlement_chips:
		if not visual.active or visual.panel == null:
			continue
		var panel_rect := visual.panel.get_global_rect()
		panel_rect.position -= root_origin
		cards.append({
			"id": String(visual.kind),
			"rect": panel_rect,
			"visible": visual.panel.visible,
			"deferred": visual.deferred,
			"placement_clamped": visual.placement_clamped,
			"desired_source_center": visual.desired_source_center,
			"safe_source_center": visual.safe_source_center,
		})
	var placement := office._last_settlement_feedback_placement.duplicate(true)
	var top_boundary := float(placement.get("top_boundary", 0.0))
	var bottom_boundary := float(placement.get("bottom_boundary", root_size.y))
	var safe := true
	var reasons: Array[String] = []
	var clamped_count := 0
	var visible_count := 0
	var deferred_count := 0
	for card in cards:
		var card_id := String(card.get("id", "card"))
		var rect := card.get("rect", Rect2()) as Rect2
		if bool(card.get("deferred", false)):
			deferred_count += 1
		if not bool(card.get("visible", false)):
			continue
		visible_count += 1
		if bool(card.get("placement_clamped", false)):
			clamped_count += 1
		if (
			rect.position.x < -0.5
			or rect.end.x > root_size.x + 0.5
			or rect.position.y < -0.5
			or rect.end.y > root_size.y + 0.5
		):
			safe = false
			reasons.append("%s_offscreen" % card_id)
		if rect.position.y < top_boundary + Office.SETTLEMENT_FEEDBACK_SURFACE_GAP - 0.5:
			safe = false
			reasons.append("%s_overlaps_top_surfaces" % card_id)
		if rect.end.y > bottom_boundary - Office.SETTLEMENT_FEEDBACK_SURFACE_GAP + 0.5:
			safe = false
			reasons.append("%s_overlaps_bottom_surface" % card_id)
	for first_index in cards.size():
		if not bool(cards[first_index].get("visible", false)):
			continue
		var first_rect := cards[first_index].get("rect", Rect2()) as Rect2
		for second_index in range(first_index + 1, cards.size()):
			if not bool(cards[second_index].get("visible", false)):
				continue
			var second_rect := cards[second_index].get("rect", Rect2()) as Rect2
			if first_rect.intersects(second_rect):
				safe = false
				reasons.append("%s_overlaps_%s" % [
					String(cards[first_index].get("id", "card")),
					String(cards[second_index].get("id", "card")),
				])
	return {
		"all_safe": safe,
		"reasons": reasons,
		"card_count": cards.size(),
		"visible_card_count": visible_count,
		"deferred_card_count": deferred_count,
		"clamped_count": clamped_count,
		"cards": cards,
		"placement": placement,
		"arbitration": settlement_feedback_arbitration_snapshot(),
	}


func _pending_decision_diagnostic_state() -> Dictionary:
	if office._decision_host == null or not office._decision_host.visible or office._active_decision.is_empty():
		return {"visible": false}
	var spendable_cents := office._simulation.spendable_fund_cents() if office._simulation != null else 0
	var options: Array[Dictionary] = []
	var option_index := 0
	for option_value: Variant in office._active_decision.get("options", []):
		if option_index >= 3 or not option_value is Dictionary:
			break
		var option := option_value as Dictionary
		var cost_cents := maxi(0, int(option.get("cost_cents", 0)))
		var authored_available := bool(option.get("can_select", true))
		var available := authored_available and cost_cents <= spendable_cents
		options.append({
			"index": option_index + 1,
			"id": String(option.get("id", "")),
			"label": String(option.get("label", "RESPONSE")),
			"short_label": String(option.get("short_label", option.get("label", "RESPONSE"))),
			"glance": String(option.get("glance", "")),
			"tagline": String(option.get("tagline", "")),
			"preview": String(option.get("preview", "Consequence pending.")),
			"effect_chips": _json_safe_variant(option.get("effect_chips", [])),
			"tone": String(option.get("tone", "")),
			"cost_cents": cost_cents,
			"case_memory_active": bool(option.get("case_memory_active", false)),
			"case_memory_label": String(option.get("case_memory_label", "")),
			"precedent": (option.get("precedent", {}) as Dictionary).duplicate(true),
			"available": available,
			"order_fit": {},
			"unavailable_reason": (
				"" if available else String(option.get(
					"unavailable_reason",
					"Requires $%.2f Feed Fund; only $%.2f is available." % [
						cost_cents / 100.0,
						spendable_cents / 100.0,
					],
				))
			),
		})
		option_index += 1
	return {
		"visible": true,
		"serial": int(office._active_decision.get("serial", -1)),
		"kind": String(office._active_decision.get("kind", "")),
		"id": String(office._active_decision.get("id", "")),
		"category": String(office._active_decision.get("category", "")),
		"eyebrow": String(office._active_decision.get("eyebrow", "")),
		"title": String(office._active_decision.get("title", "CHOOSE A RESPONSE")),
		"body": String(office._active_decision.get(
			"body",
			"A measurable variance requires management attention.",
		)),
		"case_memory": (office._active_decision.get("case_memory", {}) as Dictionary).duplicate(true),
		"prompt": (
			office._decision_preview.text
			if office._decision_preview != null else
			String(office._active_decision.get(
				"selection_prompt",
				"Choose a response card, then authorize it.",
			))
		),
		"selected_option_id": String(office._selected_decision_option),
		"confirm_enabled": office._decision_confirm_button != null and not office._decision_confirm_button.disabled,
		"confirm_label": (
			office._decision_confirm_button.text
			if office._decision_confirm_button != null else
			String(office._active_decision.get("confirm_label", "AUTHORIZE RESPONSE"))
		),
		"spendable_fund_cents": spendable_cents,
		"options": options,
	}


func _diagnostic_subset(source: Dictionary, keys: Array) -> Dictionary:
	var result: Dictionary = {}
	for key_value: Variant in keys:
		var key := String(key_value)
		if source.has(key):
			result[key] = source[key]
	return result


func _compact_work_progress_diagnostic(source: Dictionary) -> Dictionary:
	if int(source.get("visible_count", 0)) > 0:
		return source.duplicate(true)
	var result := _diagnostic_subset(source, [
		"deadline_risk_count", "hovered_count", "paused_count", "pip_count_per_rail",
		"pooled_affordance_count", "pooled_rail_count", "reduced_motion",
		"selected_count", "visible_count",
	])
	result["desks"] = []
	return result


func _notification_diagnostic_state() -> Dictionary:
	var recent: Array[Dictionary] = []
	for entry: String in office._status_history.slice(0, mini(5, office._status_history.size())):
		recent.append({
			"priority": String(office._status_priority(entry)),
			"label": office._status_priority_label(entry),
			"copy": entry,
		})
	var toast_copy := ""
	if office._ticker_panel != null and office._ticker_panel.visible:
		toast_copy = office._ticker_visible_copy
	var now_msec := Time.get_ticks_msec()
	return {
		"level": String(office._player_preferences.get("notice_level", "all")),
		"toast_visible": office._ticker_panel != null and office._ticker_panel.visible,
		"toast_copy": toast_copy,
		"toast_priority": (
			String(office._status_priority(toast_copy))
			if not toast_copy.is_empty() else
			""
		),
		"toast_now_msec": now_msec,
		"toast_hide_at_msec": office._ticker_hide_at_msec,
		"toast_hold_remaining_msec": maxi(0, office._ticker_hide_at_msec - now_msec),
		"duration": String(office._player_preferences.get("notice_duration", "standard")),
		"configured_hold_msec": office._status_toast_hold_msec(),
		"ticker_label_copy": office._ticker_label.text if office._ticker_label != null else "",
		"latest_copy": office._ticker_last_text,
		"latest_priority": (
			String(office._status_priority(office._ticker_last_text))
			if not office._ticker_last_text.is_empty() else
			""
		),
		"history_expanded": office._status_history_expanded,
		"recent": recent,
		"handoff": office._latest_notification_handoff.duplicate(true),
	}


func _dispatch_diagnostic_state() -> Dictionary:
	var candidate_ids: Array[int] = []
	var candidate_previews: Array[Dictionary] = []
	for candidate in office._dispatch_candidates:
		candidate_ids.append(int(candidate.get("worker_id", -1)))
		candidate_previews.append({
			"worker_id": int(candidate.get("worker_id", -1)),
			"fit_tier": String(candidate.get("fit_tier", "risky")),
			"fit_label": String(candidate.get("fit_label", "RISKY")),
			"fit_shape": String(candidate.get("fit_shape", "triangle")),
			"pace": String(candidate.get("pace_preview", "slow")),
			"shell_risk": String(candidate.get("shell_risk_preview", "high")),
			"reward": String(candidate.get("reward_preview", "recovery")),
			"strategy": String(candidate.get("strategy_label", "GAMBIT")),
			"consequence": String(candidate.get("consequence_preview", "FLOW RESETS")),
		})
	var recommendation_handoff := {}
	var recommended_view := office._worker_views.get(office._dispatch_recommended_worker_id) as ChickenView
	if recommended_view != null:
		recommendation_handoff = recommended_view.dispatch_candidate_snapshot()
	var work_progress_source := (
		office._workstation_feedback.work_progress_snapshot()
		if office._workstation_feedback != null else
		{}
	)
	return {
		"active": office._dispatch_lane != &"",
		"lane": String(office._dispatch_lane),
		"candidate_ids": candidate_ids,
		"candidate_previews": candidate_previews,
		"file_preview": office._dispatch_file_preview.duplicate(true),
		"fit_legend": {
			"best": {"shape": "star", "meaning": "FAST / LOW RISK / MOMENTUM"},
			"safe": {"shape": "check", "meaning": "STEADY / GUARDED / STABLE"},
			"risky": {"shape": "triangle", "meaning": "SLOW / HIGH RISK / RECOVERY"},
			"color_only": false,
		},
		"recommended_worker_id": office._dispatch_recommended_worker_id,
		"recommendation_handoff": recommendation_handoff,
		"drag_feedback": (
			office._routing_ui.dispatch_drag_feedback_state()
			if office._routing_ui != null and office._routing_ui.has_method("dispatch_drag_feedback_state") else
			{}
		),
		"momentum_chain": office._dispatch_momentum_chain,
		"momentum": office._simulation.routing_momentum_snapshot(),
		"reward_label": office._dispatch_reward_label,
		"last_receipt": office._dispatch_last_receipt.duplicate(true),
		"team_lift": office._last_team_lift_presentation.duplicate(true),
		"mastery_record": office._last_routing_mastery_presentation.duplicate(true),
		"mastery_ui": (
			office._routing_ui.routing_mastery_state()
			if office._routing_ui != null and office._routing_ui.has_method("routing_mastery_state") else
			{}
		),
		"break_serial": int(office._routing_ui.get_meta("dispatch_break_serial", 0)) if office._routing_ui != null else 0,
		"break_active": bool(office._routing_ui.get_meta("dispatch_break_active", false)) if office._routing_ui != null else false,
		"break_animated": bool(office._routing_ui.get_meta("dispatch_break_animated", false)) if office._routing_ui != null else false,
		"break_chain": int(office._routing_ui.get_meta("dispatch_break_chain", 0)) if office._routing_ui != null else 0,
		"break_source": String(office._routing_ui.get_meta("dispatch_break_source", &"")) if office._routing_ui != null else "",
		"break_capture_staged": bool(office._routing_ui.get_meta("dispatch_break_capture_staged", false)) if office._routing_ui != null else false,
		"recovery_serial": int(office._routing_ui.get_meta("dispatch_recovery_serial", 0)) if office._routing_ui != null else 0,
		"recovery_authority_serial": int(office._routing_ui.get_meta("dispatch_recovery_authority_serial", 0)) if office._routing_ui != null else 0,
		"recovery_break_serial": int(office._routing_ui.get_meta("dispatch_recovery_break_serial", 0)) if office._routing_ui != null else 0,
		"recovery_active": bool(office._routing_ui.get_meta("dispatch_recovery_active", false)) if office._routing_ui != null else false,
		"recovery_animated": bool(office._routing_ui.get_meta("dispatch_recovery_animated", false)) if office._routing_ui != null else false,
		"recovery_lane": String(office._routing_ui.get_meta("dispatch_recovery_lane", &"")) if office._routing_ui != null else "",
		"recovery_worker_name": String(office._routing_ui.get_meta("dispatch_recovery_worker_name", "")) if office._routing_ui != null else "",
		"recovery_capture_staged": bool(office._routing_ui.get_meta("dispatch_recovery_capture_staged", false)) if office._routing_ui != null else false,
		"active_folder_deliveries": (
			office._workstation_feedback.active_dispatch_delivery_count()
			if office._workstation_feedback != null else
			0
		),
		"active_reward_bursts": (
			office._workstation_feedback.active_routing_reward_burst_count()
			if office._workstation_feedback != null else
			0
		),
		"reward_world": (
			office._workstation_feedback.routing_reward_snapshot()
			if office._workstation_feedback != null else
			{}
		),
		"landing": (
			office._workstation_feedback.dispatch_landing_snapshot()
			if office._workstation_feedback != null else
			{}
		),
		"priority_peck_charge": (
			office._routing_ui.priority_peck_charge_state()
			if office._routing_ui != null else
			{}
		),
		"golden_file_ui": (
			office._routing_ui.golden_file_state()
			if office._routing_ui != null else
			{}
		),
		"workstation_pace": (
			office._workstation_feedback.routing_pace_snapshot()
			if office._workstation_feedback != null else
			{}
		),
		"work_progress": _compact_work_progress_diagnostic(work_progress_source),
		"work_progress_action": office._last_work_progress_action.duplicate(true),
		"work_progress_dossier": (
			office._routing_ui.context_action_state()
			if office._routing_ui != null else
			{}
		),
	}


func _flockwatch_diagnostic_state() -> Dictionary:
	var current_page := ""
	var current_page_title := ""
	var available_pages: Array[String] = []
	var accessible_copy := ""
	var last_feedback := office._ticker_last_text
	if office._flockwatch_navigation != null:
		current_page = String(office._flockwatch_navigation.current_page_id())
		current_page_title = office._flockwatch_navigation.current_page_title()
		for page_id: StringName in office._flockwatch_navigation.available_page_ids():
			available_pages.append(String(page_id))
		accessible_copy = office._flockwatch_navigation.accessible_text()
		last_feedback = office._flockwatch_navigation.last_feedback()
	return {
		"visible": office._flockwatch_open,
		"current_page": current_page,
		"current_page_title": current_page_title,
		"available_pages": available_pages,
		"accessible_text": accessible_copy if office._flockwatch_open else "",
		"last_feedback": last_feedback,
	}


func _next_moment_diagnostic_state(snapshot: Dictionary = {}) -> Dictionary:
	var target_state := office._next_moment_target_state(snapshot)
	return {
		"active": office._next_moment_active,
		"target": String(target_state.get("id", "next_management_moment")),
		"target_label": String(target_state.get("label", "DECISION / PECK / REVIEW")),
		"target_worker_id": int(target_state.get("worker_id", -1)),
		"camera_focus_on_stop": true,
		"previous_speed_index": office._next_moment_previous_speed,
		"stop_reason": office._next_moment_stop_reason,
		"binding": office._action_hint(Office.NEXT_MOMENT_ACTION),
		"button_text": office._next_moment_button.text if office._next_moment_button != null else "",
	}


func _routing_return_cue_diagnostic_state() -> Dictionary:
	var focus_state := (
		office._routing_ui.return_cue_focus_state()
		if office._routing_ui != null and office._routing_ui.has_method("return_cue_focus_state") else
		{}
	) as Dictionary
	var result := {
		"active": not office._routing_return_cue.is_empty(),
		"visible": not office._routing_return_cue.is_empty() and office._guidance_action_id == &"routing_chase",
		"dismissal": office._last_routing_return_cue_dismissal.duplicate(true),
		"focus": focus_state.duplicate(true),
	}
	if not office._routing_return_cue.is_empty():
		result.merge(office._routing_return_cue.duplicate(true), true)
	return result


func _runtime_performance_diagnostic() -> Dictionary:
	return {
		"fps": int(round(Performance.get_monitor(Performance.TIME_FPS))),
		"process_usec": int(round(Performance.get_monitor(Performance.TIME_PROCESS) * 1000000.0)),
		"physics_process_usec": int(round(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000000.0)),
		"static_memory_bytes": int(Performance.get_monitor(Performance.MEMORY_STATIC)),
		"static_memory_peak_bytes": int(Performance.get_monitor(Performance.MEMORY_STATIC_MAX)),
		"object_count": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"node_count": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"orphan_node_count": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"rendered_objects": int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		"rendered_primitives": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
	}


func _json_safe_variant(value: Variant) -> Variant:
	if value is StringName:
		return String(value)
	if value is Array:
		var out: Array = []
		for item: Variant in value:
			out.append(_json_safe_variant(item))
		return out
	if value is Dictionary:
		var out_dict: Dictionary = {}
		for k: Variant in value:
			out_dict[String(k)] = _json_safe_variant(value[k])
		return out_dict
	return value
