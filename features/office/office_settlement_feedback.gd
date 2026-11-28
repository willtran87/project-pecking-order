class_name OfficeSettlementFeedback
extends RefCounted

## Feed Fund and settlement feedback for the office floor.
##
## Owns the animated Fund counter, the pooled debit chips (money leaving for a
## purchase), the pooled credit chips (egg value arriving), the auxiliary
## settlement chips (farmgate stock, Priority Peck refunds) and the destination
## acknowledgements that close each hand-off.
##
## Extracted from office.gd. Like the other office presenters it holds no state
## of its own: it reads and writes the owning Office's fields, so diagnostics,
## tests and the Web bridge observe the same values. Office keeps thin wrappers
## for the entry points other code calls.

var office: Office


func _init(owner_node: Office) -> void:
	office = owner_node


func _tween_fund_to(target_cents: int) -> void:
	var start_cents := maxi(0, office._displayed_revenue_cents)
	office._fund_visual_target_cents = target_cents
	var distance := absi(target_cents - start_cents)
	if distance == 0:
		office._fund_counter_active = false
		office._displayed_revenue_cents = target_cents
		_update_fund_label()
		return
	office._fund_counter_start_cents = start_cents
	office._fund_counter_duration = clampf(0.22 + distance / 8000.0, 0.22, 0.62)
	office._fund_counter_elapsed = 0.0
	office._fund_counter_active = true


func _process_fund_counter(delta: float) -> void:
	if not office._fund_counter_active:
		return
	office._fund_counter_elapsed += delta * office._animation_speed_multiplier
	var progress := clampf(
		office._fund_counter_elapsed / office._fund_counter_duration,
		0.0,
		1.0,
	)
	var eased := 1.0 - pow(1.0 - progress, 3.0)
	office._displayed_revenue_cents = roundi(lerpf(
		float(office._fund_counter_start_cents),
		float(office._fund_visual_target_cents),
		eased,
	))
	_update_fund_label()
	if progress >= 1.0:
		office._fund_counter_active = false
		office._displayed_revenue_cents = office._fund_visual_target_cents
		_update_fund_label()


func _update_fund_label() -> void:
	if office._revenue_label != null:
		office._update_fund_status_copy(office._displayed_revenue_cents)


func _settlement_feedback_attention_state() -> Dictionary:
	var blockers: Array[Dictionary] = []
	var now_msec := Time.get_ticks_msec()
	if office._blocking_management_surface_open():
		blockers.append({
			"id": "management_surface",
			"priority": "action",
			"accessible_text": "A management decision owns the reading surface.",
		})
	if office._character_dialogue_ui != null and office._character_dialogue_ui.is_presenting():
		blockers.append({
			"id": "character_dialogue",
			"priority": "action",
			"accessible_text": "A character moment owns the reading surface.",
		})
	if office._flockwatch_open:
		blockers.append({
			"id": "flockwatch",
			"priority": "action",
			"accessible_text": "Flockwatch is open for management review.",
		})
	if (
		office._ticker_panel != null
		and office._ticker_panel.visible
		and not office._ticker_visible_copy.is_empty()
		and now_msec < office._ticker_hide_at_msec
		and office._status_priority(office._ticker_visible_copy) != &"routine"
	):
		blockers.append({
			"id": "status_toast",
			"priority": String(office._status_priority(office._ticker_visible_copy)),
			"copy": office._ticker_visible_copy,
			"accessible_text": office._ticker_visible_copy,
		})
	if not office._routing_return_cue.is_empty() and office._guidance_action_id == &"routing_chase":
		blockers.append({
			"id": "routing_return",
			"priority": "action",
			"copy": String(office._routing_return_cue.get("copy", "ROUTING RECORD")),
			"accessible_text": String(office._routing_return_cue.get(
				"accessible_text",
				"Choose an intake tray before reviewing routine receipts.",
			)),
		})
	if (
		not office._settlement_feedback_route_handoff.is_empty()
		and String(office._settlement_feedback_route_handoff.get("status", ""))
		== "awaiting_folder_landing"
	):
		blockers.append({
			"id": "routing_delivery",
			"priority": "routine",
			"copy": "ACCEPTED FOLDER CROSSING TO DESK",
			"accessible_text": (
				"The accepted folder is crossing to its desk. Consolidated routine "
				+ "receipts will follow its physical landing."
			),
		})
	if (
		office._priority_peck_result_hold_worker_id >= 0
		and now_msec < office._priority_peck_result_hold_until_msec
	):
		blockers.append({
			"id": "priority_peck_result",
			"priority": "milestone",
			"accessible_text": "A Priority Peck outcome is still being presented.",
		})
	var primary := {} if blockers.is_empty() else blockers[0].duplicate(true)
	return {
		"active": not blockers.is_empty(),
		"primary_id": String(primary.get("id", "")),
		"accessible_text": String(primary.get("accessible_text", "")),
		"blockers": blockers,
	}


func _settlement_feedback_safe_placement(desired_center: Vector2) -> Dictionary:
	if office._ui_root == null:
		return {
			"desired_center": desired_center,
			"safe_center": desired_center,
			"clamped": false,
		}
	var root_rect := office._ui_root.get_global_rect()
	var root_size := root_rect.size
	var top_boundary := 0.0
	var top_surfaces: Array[Dictionary] = []
	for surface_value in [
		{"id": "live_hud", "control": office._top_hud_panel},
		{"id": "flockwatch_toggle", "control": office._flockwatch_toggle},
	]:
		var surface := surface_value as Dictionary
		var control := surface.get("control") as Control
		if control == null or not control.visible:
			continue
		var local_rect := control.get_global_rect()
		local_rect.position -= root_rect.position
		top_boundary = maxf(top_boundary, local_rect.end.y)
		top_surfaces.append({
			"id": String(surface.get("id", "")),
			"rect": local_rect,
		})
	if office._routing_ui != null and office._routing_ui.has_method("settlement_feedback_top_rect"):
		var routing_top_rect := office._routing_ui.settlement_feedback_top_rect()
		if routing_top_rect.size != Vector2.ZERO:
			routing_top_rect.position -= root_rect.position
			top_boundary = maxf(top_boundary, routing_top_rect.end.y)
			top_surfaces.append({"id": "routing_queue", "rect": routing_top_rect})
	var bottom_boundary := root_size.y
	var bottom_surface := {}
	if office._routing_ui != null and office._routing_ui.has_method("settlement_feedback_bottom_rect"):
		var routing_bottom_rect := office._routing_ui.settlement_feedback_bottom_rect()
		if routing_bottom_rect.size != Vector2.ZERO:
			routing_bottom_rect.position -= root_rect.position
			bottom_boundary = minf(bottom_boundary, routing_bottom_rect.position.y)
			bottom_surface = {"id": "focused_dossier", "rect": routing_bottom_rect}
	var half_width := maxf(
		Office.FUND_CREDIT_CHIP_SIZE.x,
		Office.AUXILIARY_SETTLEMENT_CHIP_SIZE.x,
	) * 0.5
	var safe_min := Vector2(
		Office.SETTLEMENT_FEEDBACK_EDGE_MARGIN + half_width,
		top_boundary
		+ Office.SETTLEMENT_FEEDBACK_SURFACE_GAP
		+ Office.SETTLEMENT_FEEDBACK_STACK_TOP_OFFSET,
	)
	var safe_max := Vector2(
		root_size.x - Office.SETTLEMENT_FEEDBACK_EDGE_MARGIN - half_width,
		bottom_boundary
		- Office.SETTLEMENT_FEEDBACK_SURFACE_GAP
		+ Office.SETTLEMENT_FEEDBACK_STACK_BOTTOM_OFFSET,
	)
	# On an impossible tiny layout, collapse that axis to the available midpoint;
	# cards remain on-screen and diagnostics explicitly expose the constraint.
	var constrained_axes: Array[String] = []
	if safe_max.x < safe_min.x:
		var midpoint_x := root_size.x * 0.5
		safe_min.x = midpoint_x
		safe_max.x = midpoint_x
		constrained_axes.append("horizontal")
	if safe_max.y < safe_min.y:
		var midpoint_y := (top_boundary + bottom_boundary) * 0.5
		safe_min.y = midpoint_y
		safe_max.y = midpoint_y
		constrained_axes.append("vertical")
	var safe_center := Vector2(
		clampf(desired_center.x, safe_min.x, safe_max.x),
		clampf(desired_center.y, safe_min.y, safe_max.y),
	)
	var placement := {
		"desired_center": desired_center,
		"safe_center": safe_center,
		"clamped": not safe_center.is_equal_approx(desired_center),
		"safe_center_rect": Rect2(safe_min, safe_max - safe_min),
		"top_boundary": top_boundary,
		"bottom_boundary": bottom_boundary,
		"top_surfaces": top_surfaces,
		"bottom_surface": bottom_surface,
		"constrained_axes": constrained_axes,
		"root_size": root_size,
	}
	office._last_settlement_feedback_placement = placement.duplicate(true)
	return placement


func _settlement_feedback_source_center() -> Vector2:
	if (
		not office._settlement_feedback_route_handoff.is_empty()
		and String(office._settlement_feedback_route_handoff.get("status", ""))
		== "folder_landed"
		and office._management_camera != null
	):
		var landing_point_value: Variant = office._settlement_feedback_route_handoff.get(
			"landing_world_point",
			Vector3.ZERO,
		)
		if landing_point_value is Vector3:
			return office._management_camera.unproject_position(landing_point_value as Vector3)
	var presentation_point := (
		office._office_storytelling.presentation_focus_point_global()
		if office._office_storytelling != null else Vector3(9.4, 1.25, -6.85)
	)
	return office._management_camera.unproject_position(presentation_point)


func _configure_fund_credit_chip_path(visual: Office.FundCreditChipVisual) -> void:
	var desired_source_center := _settlement_feedback_source_center()
	var placement := _settlement_feedback_safe_placement(desired_source_center)
	var safe_source_center: Vector2 = placement.get("safe_center", desired_source_center)
	var chip_half_size := Office.FUND_CREDIT_CHIP_SIZE * 0.5
	visual.desired_source_center = desired_source_center
	visual.safe_source_center = safe_source_center
	visual.placement_clamped = bool(placement.get("clamped", false))
	visual.start_position = safe_source_center - chip_half_size
	visual.rise_position = safe_source_center - chip_half_size - Vector2(0.0, 36.0)
	visual.target_position = (
		_settlement_destination_target_center(&"fund")
		- chip_half_size
	)


func _configure_auxiliary_settlement_chip_path(
	visual: Office.AuxiliarySettlementChipVisual,
) -> void:
	var desired_source_center := _settlement_feedback_source_center()
	var placement := _settlement_feedback_safe_placement(desired_source_center)
	var safe_source_center: Vector2 = placement.get("safe_center", desired_source_center)
	var chip_half_size := Office.AUXILIARY_SETTLEMENT_CHIP_SIZE * 0.5
	var lane_offset := 86.0 if visual.kind == &"refund" else 42.0
	visual.desired_source_center = desired_source_center
	visual.safe_source_center = safe_source_center
	visual.placement_clamped = bool(placement.get("clamped", false))
	visual.start_position = safe_source_center - chip_half_size - Vector2(0.0, lane_offset)
	visual.rise_position = visual.start_position - Vector2(0.0, 36.0)
	visual.target_position = (
		_settlement_destination_target_center(visual.kind)
		- chip_half_size
	)


func _settlement_destination_target(kind: StringName) -> Control:
	match kind:
		&"fund":
			return office._revenue_label
		&"stock":
			return office._flockwatch_toggle if office._flockwatch_toggle != null else office._today_clutch_label
		&"refund":
			if (
				office._routing_ui != null
				and office._routing_ui.has_method("settlement_feedback_peck_target")
			):
				var peck_target := office._routing_ui.call("settlement_feedback_peck_target") as Control
				if peck_target != null:
					return peck_target
			return office._flockwatch_toggle if office._flockwatch_toggle != null else office._guidance_label
	return office._guidance_label


func _settlement_destination_target_id(kind: StringName, target: Control) -> StringName:
	if kind == &"fund":
		return &"feed_fund_counter"
	if kind == &"stock":
		return &"flockwatch_inventory_ledger"
	if (
		kind == &"refund"
		and target != null
		and String(target.name) == "PriorityPeckChargeMeter"
	):
		return &"priority_peck_meter"
	return &"flockwatch_resource_ledger"


func _settlement_destination_target_rect(kind: StringName) -> Rect2:
	var target := _settlement_destination_target(kind)
	if target == null or office._ui_root == null:
		return Rect2()
	var target_rect := target.get_global_rect()
	target_rect.position -= office._ui_root.get_global_rect().position
	return target_rect


func _settlement_destination_target_center(kind: StringName) -> Vector2:
	var target_rect := _settlement_destination_target_rect(kind)
	if target_rect.size != Vector2.ZERO:
		return target_rect.get_center()
	return office._ui_root.get_global_rect().size * 0.5 if office._ui_root != null else Vector2.ZERO


func _play_settlement_destination_ack(
	kind: StringName,
	item_count: int,
	value_cents: int,
	charges_after: int,
	release_serial: int,
) -> bool:
	var visual := office._settlement_destination_ack_by_kind.get(kind) as Office.SettlementDestinationAckVisual
	var target := _settlement_destination_target(kind)
	if visual == null or visual.panel == null or target == null or office._ui_root == null:
		return false
	var merged := visual.active
	if visual.tween != null and visual.tween.is_valid():
		visual.tween.kill()
	if merged:
		office._settlement_destination_ack_merged_total += 1
		visual.merge_count += 1
	else:
		visual.merge_count = 0
	visual.active = true
	visual.capture_staged = false
	if merged:
		visual.item_count += maxi(1, item_count)
		visual.value_cents += maxi(0, value_cents)
		visual.charges_after = maxi(visual.charges_after, charges_after)
		visual.release_serial = maxi(visual.release_serial, release_serial)
	else:
		visual.item_count = maxi(1, item_count)
		visual.value_cents = maxi(0, value_cents)
		visual.charges_after = maxi(0, charges_after)
		visual.release_serial = maxi(0, release_serial)
	office._settlement_destination_ack_serial += 1
	office._settlement_destination_ack_total += 1
	visual.serial = office._settlement_destination_ack_serial
	visual.target_id = _settlement_destination_target_id(kind, target)
	visual.target_name = String(target.name)
	visual.target_rect = _settlement_destination_target_rect(kind).grow(
		Office.SETTLEMENT_DESTINATION_ACK_MARGIN
	)
	visual.accessible_text = _settlement_destination_accessible_text(visual)
	var panel := visual.panel
	panel.position = visual.target_rect.position
	panel.size = visual.target_rect.size
	panel.pivot_offset = panel.size * 0.5
	panel.add_theme_stylebox_override("panel", office._settlement_destination_ack_styles[kind])
	panel.set_meta("kind", kind)
	panel.set_meta("serial", visual.serial)
	panel.set_meta("target_id", visual.target_id)
	panel.set_meta("accessible_text", visual.accessible_text)
	panel.visible = true
	panel.modulate = Color.WHITE
	var reduced_motion := office._prefers_reduced_motion()
	panel.scale = Vector2.ONE if reduced_motion else Vector2(0.84, 0.84)
	var receipt := _settlement_destination_ack_receipt(visual, reduced_motion)
	office._settlement_destination_ack_last_by_kind[String(kind)] = receipt
	_record_completed_settlement_destination_handoff(release_serial)
	var tween := office._presentation_tween(panel)
	visual.tween = tween
	if reduced_motion:
		tween.tween_interval(
			Office.SETTLEMENT_DESTINATION_ACK_IN_SECONDS
			+ Office.SETTLEMENT_DESTINATION_ACK_HOLD_SECONDS
		)
		tween.tween_property(
			panel,
			"modulate:a",
			0.0,
			Office.SETTLEMENT_DESTINATION_ACK_OUT_SECONDS,
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:
		tween.tween_property(
			panel,
			"scale",
			Vector2.ONE,
			Office.SETTLEMENT_DESTINATION_ACK_IN_SECONDS,
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(
			panel,
			"modulate:a",
			1.0,
			Office.SETTLEMENT_DESTINATION_ACK_IN_SECONDS,
		)
		tween.tween_interval(Office.SETTLEMENT_DESTINATION_ACK_HOLD_SECONDS)
		tween.tween_property(
			panel,
			"scale",
			Vector2(1.06, 1.06),
			Office.SETTLEMENT_DESTINATION_ACK_OUT_SECONDS,
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(
			panel,
			"modulate:a",
			0.0,
			Office.SETTLEMENT_DESTINATION_ACK_OUT_SECONDS,
		)
	tween.tween_callback(
		_finish_settlement_destination_ack.bind(visual, visual.serial)
	)
	return true


func _record_completed_settlement_destination_handoff(release_serial: int) -> void:
	if (
		release_serial <= 0
		or int(office._settlement_feedback_last_release.get("serial", 0)) != release_serial
	):
		return
	var acknowledged: Array[String] = []
	for kind in [&"fund", &"stock", &"refund"]:
		var receipt := office._settlement_destination_ack_last_by_kind.get(
			String(kind),
			{},
		) as Dictionary
		if int(receipt.get("release_serial", 0)) == release_serial:
			acknowledged.append(String(receipt.get("target_id", "")))
	if acknowledged.size() != 3:
		return
	office._settlement_feedback_last_release["destination_status"] = "acknowledged"
	office._settlement_feedback_last_release["destination_acknowledgment_count"] = 3
	office._settlement_feedback_last_release["acknowledged_destination_ids"] = acknowledged
	office._settlement_feedback_last_release["completed_causal_path"] = (
		"%s>destination_surfaces"
		% String(office._settlement_feedback_last_release.get(
			"causal_path",
			"settlement>receipt_fan",
		))
	)


func _settlement_destination_accessible_text(
	visual: Office.SettlementDestinationAckVisual,
) -> String:
	match visual.kind:
		&"fund":
			return "Feed Fund counter acknowledged %d eggs worth $%.2f." % [
				visual.item_count,
				float(visual.value_cents) / 100.0,
			]
		&"stock":
			return "Flockwatch inventory acknowledged %d stored eggs worth $%.2f." % [
				visual.item_count,
				float(visual.value_cents) / 100.0,
			]
		&"refund":
			return "Priority Peck meter acknowledged %d restored charges; %d of %d are ready." % [
				visual.item_count,
				visual.charges_after,
				DepartmentSimulation.PECK_ASSIST_LIMIT,
			]
	return "Settlement destination acknowledged."


func _settlement_destination_ack_receipt(
	visual: Office.SettlementDestinationAckVisual,
	reduced_motion: bool,
) -> Dictionary:
	return {
		"serial": visual.serial,
		"kind": String(visual.kind),
		"target_id": String(visual.target_id),
		"target_name": visual.target_name,
		"target_rect": visual.target_rect,
		"item_count": visual.item_count,
		"value_cents": visual.value_cents,
		"charges_after": visual.charges_after,
		"release_serial": visual.release_serial,
		"merge_count": visual.merge_count,
		"active": visual.active,
		"animated": not reduced_motion,
		"reduced_motion": reduced_motion,
		"capture_staged": visual.capture_staged,
		"symbol": visual.glyph.text if visual.glyph != null else "",
		"motion": "target_outline_pulse",
		"causal_path": "receipt_card>%s" % String(visual.target_id),
		"accessible_text": visual.accessible_text,
	}


func _finish_settlement_destination_ack(
	visual: Office.SettlementDestinationAckVisual,
	serial: int,
) -> void:
	if visual == null or visual.serial != serial or visual.capture_staged:
		return
	visual.active = false
	visual.tween = null
	if visual.panel != null and is_instance_valid(visual.panel):
		visual.panel.visible = false
		visual.panel.modulate = Color.WHITE
		visual.panel.scale = Vector2.ONE
	var receipt := office._settlement_destination_ack_last_by_kind.get(
		String(visual.kind),
		{},
	) as Dictionary
	if int(receipt.get("serial", -1)) == serial:
		receipt["active"] = false
		receipt["status"] = "settled"
		office._settlement_destination_ack_last_by_kind[String(visual.kind)] = receipt


func stage_settlement_destination_ack_capture() -> int:
	var staged := 0
	for visual in office._settlement_destination_ack_pool:
		if not visual.active or visual.panel == null:
			continue
		if visual.tween != null and visual.tween.is_valid():
			visual.tween.kill()
		visual.tween = null
		visual.capture_staged = true
		visual.panel.scale = Vector2.ONE
		visual.panel.modulate = Color.WHITE
		visual.panel.visible = true
		var receipt := _settlement_destination_ack_receipt(
			visual,
			office._prefers_reduced_motion(),
		)
		office._settlement_destination_ack_last_by_kind[String(visual.kind)] = receipt
		staged += 1
	return staged


func _fund_debit_control_center(control: Control) -> Vector2:
	if control == null or office._ui_root == null:
		return Vector2.ZERO
	var rect := control.get_global_rect()
	return rect.get_center() - office._ui_root.get_global_rect().position


func _fund_debit_target(preferred: Control) -> Control:
	if (
		preferred != null
		and is_instance_valid(preferred)
		and preferred.is_visible_in_tree()
		and preferred.get_global_rect().size != Vector2.ZERO
		and _fund_debit_control_is_actually_visible(preferred)
	):
		return preferred
	if (
		office._flockwatch_toggle != null
		and office._flockwatch_toggle.is_visible_in_tree()
		and office._flockwatch_toggle.get_global_rect().size != Vector2.ZERO
	):
		return office._flockwatch_toggle
	return preferred


func _fund_debit_control_is_actually_visible(control: Control) -> bool:
	if control == null or office._ui_root == null:
		return false
	var center := control.get_global_rect().get_center()
	if not office._ui_root.get_global_rect().grow(1.0).has_point(center):
		return false
	var ancestor := control.get_parent()
	while ancestor != null and ancestor != office._ui_root:
		if (
			ancestor is ScrollContainer
			and not (ancestor as ScrollContainer).get_global_rect().grow(1.0).has_point(center)
		):
			return false
		ancestor = ancestor.get_parent()
	return true


func _acquire_fund_debit_chip(target_id: StringName) -> Office.FundDebitChipVisual:
	for visual in office._fund_debit_chip_pool:
		if visual.active and visual.target_id == target_id:
			office._fund_debit_merged_total += 1
			visual.merge_count += 1
			return visual
	for visual in office._fund_debit_chip_pool:
		if not visual.active:
			visual.merge_count = 0
			return visual
	var oldest: Office.FundDebitChipVisual = null
	for visual in office._fund_debit_chip_pool:
		if oldest == null or visual.serial < oldest.serial:
			oldest = visual
	if oldest != null:
		office._fund_debit_recycled_total += 1
		oldest.merge_count = 0
	return oldest


func _play_fund_debit_feedback(
	cost_cents: int,
	transaction_kind: StringName,
	target_id: StringName,
	preferred_target: Control,
) -> bool:
	var target := _fund_debit_target(preferred_target)
	if (
		cost_cents <= 0
		or office._ui_root == null
		or office._revenue_label == null
		or target == null
	):
		return false
	var visual := _acquire_fund_debit_chip(target_id)
	if visual == null or visual.panel == null:
		return false
	var merged := visual.active and visual.target_id == target_id
	if visual.tween != null and visual.tween.is_valid():
		visual.tween.kill()
	visual.active = true
	visual.capture_staged = false
	visual.cost_cents = visual.cost_cents + cost_cents if merged else cost_cents
	visual.transaction_kind = transaction_kind
	visual.target_id = target_id
	visual.target_name = String(target.name)
	visual.source_center = _fund_debit_control_center(office._revenue_label)
	visual.target_center = _fund_debit_control_center(target)
	visual.accessible_text = "$%.2f left the Feed Fund for %s." % [
		float(visual.cost_cents) / 100.0,
		String(target_id).replace("_", " "),
	]
	office._fund_debit_serial += 1
	office._fund_debit_started_total += 1
	visual.serial = office._fund_debit_serial
	visual.label.text = "-$%.2f  >" % (float(visual.cost_cents) / 100.0)
	var panel := visual.panel
	panel.set_meta("transaction_kind", transaction_kind)
	panel.set_meta("target_id", target_id)
	panel.set_meta("accessible_text", visual.accessible_text)
	panel.size = Office.FUND_DEBIT_CHIP_SIZE
	panel.pivot_offset = Office.FUND_DEBIT_CHIP_SIZE * 0.5
	panel.modulate = Color.WHITE
	panel.visible = true
	var start_position := visual.source_center - Office.FUND_DEBIT_CHIP_SIZE * 0.5
	var target_position := visual.target_center - Office.FUND_DEBIT_CHIP_SIZE * 0.5
	var reduced_motion := office._prefers_reduced_motion()
	panel.position = target_position if reduced_motion else start_position
	panel.scale = Vector2.ONE if reduced_motion else Vector2(0.82, 0.82)
	office._fund_debit_last_receipt = _fund_debit_receipt(visual, reduced_motion)
	var tween := office._presentation_tween(panel)
	visual.tween = tween
	if reduced_motion:
		panel.modulate.a = 0.0
		tween.tween_property(panel, "modulate:a", 1.0, Office.FUND_DEBIT_LIFT_SECONDS)
		tween.tween_interval(Office.FUND_DEBIT_HOLD_SECONDS + Office.FUND_DEBIT_TRAVEL_SECONDS)
	else:
		var midpoint := start_position.lerp(target_position, 0.34) + Vector2(0.0, -18.0)
		tween.tween_property(
			panel,
			"position",
			midpoint,
			Office.FUND_DEBIT_LIFT_SECONDS,
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(
			panel,
			"scale",
			Vector2(0.92, 0.92),
			Office.FUND_DEBIT_LIFT_SECONDS,
		)
		tween.tween_property(
			panel,
			"position",
			target_position,
			Office.FUND_DEBIT_TRAVEL_SECONDS,
		).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(
			panel,
			"scale",
			Vector2(1.05, 1.05),
			Office.FUND_DEBIT_TRAVEL_SECONDS,
		)
		tween.tween_property(panel, "scale", Vector2.ONE, Office.FUND_DEBIT_HOLD_SECONDS)
	tween.tween_property(
		panel,
		"modulate:a",
		0.0,
		Office.FUND_DEBIT_FADE_SECONDS,
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_finish_fund_debit_feedback.bind(visual, visual.serial))
	return true


func _play_fund_debit_from_result(
	result: Dictionary,
	transaction_kind: StringName,
	target_id: StringName,
	preferred_target: Control,
) -> bool:
	if not bool(result.get("accepted", false)):
		return false
	var cost_cents := 0
	for field in [
		"net_cost_cents",
		"total_cost_cents",
		"cost_cents",
		"capital_cost_cents",
	]:
		if result.has(field):
			cost_cents = maxi(0, int(result.get(field, 0)))
			break
	return _play_fund_debit_feedback(
		cost_cents,
		transaction_kind,
		target_id,
		preferred_target,
	)


func _fund_debit_receipt(
	visual: Office.FundDebitChipVisual,
	reduced_motion: bool,
) -> Dictionary:
	return {
		"serial": visual.serial,
		"pool_index": visual.pool_index,
		"active": visual.active,
		"cost_cents": visual.cost_cents,
		"transaction_kind": String(visual.transaction_kind),
		"source_id": "feed_fund_counter",
		"target_id": String(visual.target_id),
		"target_name": visual.target_name,
		"source_center": visual.source_center,
		"target_center": visual.target_center,
		"merge_count": visual.merge_count,
		"capture_staged": visual.capture_staged,
		"animated": not reduced_motion,
		"reduced_motion": reduced_motion,
		"symbol": visual.label.text if visual.label != null else "",
		"motion": "counter_to_purchase" if not reduced_motion else "destination_pulse",
		"shape": "clipped_debit_docket",
		"audio_cue_owned": false,
		"accessible_text": visual.accessible_text,
	}


func _finish_fund_debit_feedback(
	visual: Office.FundDebitChipVisual,
	serial: int,
) -> void:
	if visual == null or visual.serial != serial or visual.capture_staged:
		return
	visual.active = false
	visual.tween = null
	if visual.panel != null and is_instance_valid(visual.panel):
		visual.panel.visible = false
		visual.panel.modulate = Color.WHITE
		visual.panel.scale = Vector2.ONE
	if int(office._fund_debit_last_receipt.get("serial", -1)) == serial:
		office._fund_debit_last_receipt["active"] = false
		office._fund_debit_last_receipt["status"] = "settled"


func stage_fund_debit_feedback_capture() -> bool:
	for visual in office._fund_debit_chip_pool:
		if not visual.active or visual.panel == null:
			continue
		if visual.tween != null and visual.tween.is_valid():
			visual.tween.kill()
		visual.tween = null
		visual.capture_staged = true
		visual.panel.position = (
			visual.source_center.lerp(visual.target_center, 0.62)
			- Office.FUND_DEBIT_CHIP_SIZE * 0.5
		)
		visual.panel.scale = Vector2.ONE
		visual.panel.modulate = Color.WHITE
		visual.panel.visible = true
		office._fund_debit_last_receipt = _fund_debit_receipt(
			visual,
			office._prefers_reduced_motion(),
		)
		return true
	return false


func _spawn_fund_credit_chip(value_cents: int, quality: StringName) -> void:
	if office._ui_root == null or office._revenue_label == null or office._management_camera == null:
		_on_fund_credit_chip_arrived(value_cents, quality)
		return
	var merge_target := _mergeable_fund_credit_chip()
	if merge_target != null:
		merge_target.value_cents += maxi(0, value_cents)
		merge_target.egg_count += 1
		var quality_key := String(quality)
		merge_target.quality_counts[quality_key] = int(
			merge_target.quality_counts.get(quality_key, 0)
		) + 1
		merge_target.quality = _fund_credit_batch_quality(merge_target.quality_counts)
		_update_fund_credit_chip_copy(merge_target)
		return
	var visual := _acquire_fund_credit_chip()
	if visual == null:
		_on_fund_credit_chip_arrived(value_cents, quality)
		return
	var chip := visual.panel
	var chip_half_size := Office.FUND_CREDIT_CHIP_SIZE * 0.5
	_configure_fund_credit_chip_path(visual)
	visual.value_cents = maxi(0, value_cents)
	visual.quality = quality
	visual.quality_counts = {String(quality): 1}
	visual.egg_count = 1
	visual.elapsed = 0.0
	visual.capture_staged = false
	visual.deferred_elapsed = 0.0
	visual.released_after_defer = false
	visual.release_serial = 0
	var attention_state := _settlement_feedback_attention_state()
	visual.deferred = bool(attention_state.get("active", false))
	visual.deferred_reason = StringName(String(attention_state.get("primary_id", "")))
	if visual.deferred:
		office._settlement_feedback_deferred_total += 1
	office._fund_credit_batch_serial += 1
	chip.set_meta("batch_serial", office._fund_credit_batch_serial)
	chip.set_meta("capture_staged", false)
	_update_fund_credit_chip_copy(visual)
	chip.position = visual.rise_position if office._prefers_reduced_motion() else visual.start_position
	chip.pivot_offset = chip_half_size
	chip.scale = Vector2.ONE if office._prefers_reduced_motion() else Vector2(0.78, 0.78)
	chip.modulate = Color.WHITE
	chip.visible = not visual.deferred


func _mergeable_fund_credit_chip() -> Office.FundCreditChipVisual:
	for active_index in range(office._active_fund_credit_chips.size() - 1, -1, -1):
		var visual := office._active_fund_credit_chips[active_index]
		if (
			visual.active
			and not visual.capture_staged
			and visual.elapsed <= Office.FUND_CREDIT_CHIP_MERGE_SECONDS
		):
			return visual
	return null


func _fund_credit_batch_quality(quality_counts: Dictionary) -> StringName:
	if quality_counts.size() != 1:
		return &"mixed"
	return StringName(String(quality_counts.keys()[0]))


func _update_fund_credit_chip_copy(visual: Office.FundCreditChipVisual) -> void:
	if visual == null or visual.panel == null or visual.label == null:
		return
	var accent := Color("8fd1a1")
	match visual.quality:
		&"golden":
			accent = Color("f1c75f")
		&"cracked":
			accent = Color("d98a72")
		&"mixed":
			accent = Color("b9d9ee")
	var dense_layout := float(office._player_preferences.get("ui_scale", 1.0)) >= 1.25
	visual.label.text = (
		"+$%.2f  >  FUND" % (visual.value_cents / 100.0)
		if visual.egg_count <= 1 else
		"x%d  |  +$%.2f  >  FUND" % [
			visual.egg_count,
			visual.value_cents / 100.0,
		]
		if dense_layout else
		"x%d EGGS  |  +$%.2f  >  FUND" % [
			visual.egg_count,
			visual.value_cents / 100.0,
		]
	)
	visual.label.add_theme_color_override("font_color", accent)
	var accessible_text := (
		"One egg added $%.2f to the Feed Fund." % (visual.value_cents / 100.0)
		if visual.egg_count <= 1 else
		"%d eggs added $%.2f total to the Feed Fund." % [
			visual.egg_count,
			visual.value_cents / 100.0,
		]
	)
	visual.panel.set_meta("egg_count", visual.egg_count)
	visual.panel.set_meta("value_cents", visual.value_cents)
	visual.panel.set_meta("quality", visual.quality)
	visual.panel.set_meta("quality_counts", visual.quality_counts.duplicate(true))
	visual.panel.set_meta("accessible_text", accessible_text)
	visual.label.tooltip_text = accessible_text


func stage_fund_credit_batch_capture() -> bool:
	if office._active_fund_credit_chips.is_empty():
		return false
	var visual: Office.FundCreditChipVisual = office._active_fund_credit_chips.back()
	if visual == null or not visual.active:
		return false
	visual.elapsed = Office.FUND_CREDIT_CHIP_RISE_SECONDS
	visual.capture_staged = true
	if visual.deferred:
		visual.panel.visible = false
	else:
		visual.panel.position = visual.rise_position
		visual.panel.scale = Vector2.ONE
		visual.panel.modulate = Color.WHITE
		visual.panel.visible = true
	visual.panel.set_meta("capture_staged", true)
	return true


func _acquire_fund_credit_chip() -> Office.FundCreditChipVisual:
	var selected: Office.FundCreditChipVisual
	for visual in office._fund_credit_chip_pool:
		if visual.active:
			continue
		selected = visual
		break
	if selected == null:
		if office._active_fund_credit_chips.is_empty():
			return null
		selected = office._active_fund_credit_chips[0]
		for visual in office._active_fund_credit_chips:
			if visual.elapsed > selected.elapsed:
				selected = visual
		# Preserve the semantic payout confirmation if an impossible burst
		# exceeds the bounded presentation capacity.
		_on_fund_credit_chip_arrived(
			selected.value_cents,
			selected.quality,
			false,
			selected.egg_count,
			selected.release_serial,
		)
	else:
		selected.active = true
		office._active_fund_credit_chips.append(selected)
	var exact_name_available := office._ui_root.find_child(
		"FundCreditChip",
		false,
		false,
	) == null
	selected.panel.name = (
		"FundCreditChip"
		if exact_name_available else
		"FundCreditChipActive_%02d" % selected.pool_index
	)
	return selected


func _process_fund_credit_chip_pool(delta: float) -> void:
	if office._active_fund_credit_chips.is_empty():
		return
	_release_deferred_settlement_feedback_if_ready()
	var scaled_delta := delta * office._animation_speed_multiplier
	var total_duration := Office.FUND_CREDIT_CHIP_RISE_SECONDS + Office.FUND_CREDIT_CHIP_TRAVEL_SECONDS
	for active_index in range(office._active_fund_credit_chips.size() - 1, -1, -1):
		var visual := office._active_fund_credit_chips[active_index]
		if visual.panel == null or not is_instance_valid(visual.panel):
			visual.active = false
			office._active_fund_credit_chips.remove_at(active_index)
			continue
		if visual.deferred:
			visual.panel.visible = false
			if visual.capture_staged:
				continue
			visual.deferred_elapsed += maxf(0.0, delta)
			var attention_state := _settlement_feedback_attention_state()
			if bool(attention_state.get("active", false)):
				if visual.deferred_elapsed < Office.SETTLEMENT_FEEDBACK_MAX_DEFER_SECONDS:
					continue
				_record_settlement_feedback_suppression(
					&"fund",
					visual.egg_count,
					visual.value_cents,
					String(visual.panel.get_meta("accessible_text", "")),
					visual.deferred_reason,
				)
				visual.active = false
				visual.deferred = false
				visual.panel.name = "FundCreditChipPool_%02d" % visual.pool_index
				office._active_fund_credit_chips.remove_at(active_index)
				continue
			continue
		if visual.capture_staged:
			continue
		visual.elapsed += scaled_delta
		if office._prefers_reduced_motion():
			visual.panel.position = visual.rise_position
			visual.panel.scale = Vector2.ONE
			visual.panel.modulate = Color.WHITE
		elif visual.elapsed < Office.FUND_CREDIT_CHIP_RISE_SECONDS:
			var rise_progress := clampf(
				visual.elapsed / Office.FUND_CREDIT_CHIP_RISE_SECONDS,
				0.0,
				1.0,
			)
			var rise_eased := (
				_ease_cubic_in_out(rise_progress)
				if visual.released_after_defer else
				_ease_back_out(rise_progress)
			)
			var entry_scale := Vector2(0.88, 0.88) if visual.released_after_defer else Vector2(0.78, 0.78)
			visual.panel.position = visual.start_position.lerp(
				visual.rise_position,
				rise_eased,
			)
			visual.panel.scale = entry_scale.lerp(Vector2.ONE, rise_eased)
		else:
			var travel_elapsed := visual.elapsed - Office.FUND_CREDIT_CHIP_RISE_SECONDS
			var travel_progress := clampf(
				travel_elapsed / Office.FUND_CREDIT_CHIP_TRAVEL_SECONDS,
				0.0,
				1.0,
			)
			visual.panel.position = visual.rise_position.lerp(
				visual.target_position,
				_ease_cubic_in_out(travel_progress),
			)
			visual.panel.scale = Vector2.ONE
			var fade_progress := clampf(
				(travel_elapsed - 0.26) / 0.28,
				0.0,
				1.0,
			)
			visual.panel.modulate.a = lerpf(
				1.0,
				0.15,
				_ease_cubic_in_out(fade_progress),
			)
		if visual.elapsed < total_duration:
			continue
		_on_fund_credit_chip_arrived(
			visual.value_cents,
			visual.quality,
			visual.released_after_defer,
			visual.egg_count,
			visual.release_serial,
		)
		visual.active = false
		visual.panel.visible = false
		visual.panel.modulate = Color.WHITE
		visual.panel.name = "FundCreditChipPool_%02d" % visual.pool_index
		visual.capture_staged = false
		visual.panel.set_meta("capture_staged", false)
		office._active_fund_credit_chips.remove_at(active_index)


func _ease_back_out(value: float) -> float:
	var shifted := value - 1.0
	return 1.0 + 2.70158 * shifted * shifted * shifted + 1.70158 * shifted * shifted


func _ease_cubic_in_out(value: float) -> float:
	if value < 0.5:
		return 4.0 * value * value * value
	return 1.0 - pow(-2.0 * value + 2.0, 3.0) * 0.5


func _spawn_farmgate_stock_chip(value_cents: int, quality: StringName) -> void:
	_spawn_auxiliary_settlement_chip(&"stock", value_cents, quality, {})


func _spawn_attention_refund_chip(receipt: Dictionary, quality: StringName) -> void:
	_spawn_auxiliary_settlement_chip(&"refund", 0, quality, receipt)


func _spawn_auxiliary_settlement_chip(
	kind: StringName,
	value_cents: int,
	quality: StringName,
	receipt: Dictionary,
) -> void:
	if (
		office._ui_root == null
		or office._management_camera == null
		or (kind == &"refund" and office._guidance_label == null)
	):
		if kind == &"refund" and office._audio_feedback != null:
			office._audio_feedback.play_attention_restored()
		return
	var merge_target := _mergeable_auxiliary_settlement_chip(kind)
	if merge_target != null:
		merge_target.item_count += 1
		merge_target.value_cents += maxi(0, value_cents)
		merge_target.charges_after = maxi(
			merge_target.charges_after,
			int(receipt.get("charges_after", 0)),
		)
		var quality_key := String(quality)
		merge_target.quality_counts[quality_key] = int(
			merge_target.quality_counts.get(quality_key, 0)
		) + 1
		merge_target.quality = _fund_credit_batch_quality(merge_target.quality_counts)
		_update_auxiliary_settlement_chip_copy(merge_target)
		return
	var visual := _acquire_auxiliary_settlement_chip()
	if visual == null:
		if kind == &"refund" and office._audio_feedback != null:
			office._audio_feedback.play_attention_restored()
		return
	visual.kind = kind
	visual.value_cents = maxi(0, value_cents)
	visual.item_count = 1
	visual.charges_after = int(receipt.get("charges_after", 0))
	visual.quality = quality
	visual.quality_counts = {String(quality): 1}
	visual.elapsed = 0.0
	visual.capture_staged = false
	visual.deferred_elapsed = 0.0
	visual.released_after_defer = false
	visual.release_serial = 0
	var attention_state := _settlement_feedback_attention_state()
	visual.deferred = bool(attention_state.get("active", false))
	visual.deferred_reason = StringName(String(attention_state.get("primary_id", "")))
	if visual.deferred:
		office._settlement_feedback_deferred_total += 1
	office._auxiliary_settlement_batch_serial += 1
	var chip := visual.panel
	chip.add_theme_stylebox_override(
		"panel",
		office._refund_chip_style if kind == &"refund" else office._stock_chip_style,
	)
	chip.name = _available_auxiliary_settlement_chip_name(kind, visual.pool_index)
	chip.set_meta("batch_serial", office._auxiliary_settlement_batch_serial)
	chip.set_meta("capture_staged", false)
	var chip_half_size := Office.AUXILIARY_SETTLEMENT_CHIP_SIZE * 0.5
	_configure_auxiliary_settlement_chip_path(visual)
	_update_auxiliary_settlement_chip_copy(visual)
	chip.position = visual.rise_position if office._prefers_reduced_motion() else visual.start_position
	chip.pivot_offset = chip_half_size
	chip.scale = Vector2.ONE if office._prefers_reduced_motion() else Vector2(0.74, 0.74)
	chip.modulate = Color.WHITE
	chip.visible = not visual.deferred


func _mergeable_auxiliary_settlement_chip(
	kind: StringName,
) -> Office.AuxiliarySettlementChipVisual:
	for active_index in range(office._active_auxiliary_settlement_chips.size() - 1, -1, -1):
		var visual := office._active_auxiliary_settlement_chips[active_index]
		if (
			visual.active
			and visual.kind == kind
			and not visual.capture_staged
			and visual.elapsed <= Office.AUXILIARY_SETTLEMENT_CHIP_MERGE_SECONDS
		):
			return visual
	return null


func _acquire_auxiliary_settlement_chip() -> Office.AuxiliarySettlementChipVisual:
	var selected: Office.AuxiliarySettlementChipVisual
	for visual in office._auxiliary_settlement_chip_pool:
		if visual.active:
			continue
		selected = visual
		break
	if selected == null:
		if office._active_auxiliary_settlement_chips.is_empty():
			return null
		selected = office._active_auxiliary_settlement_chips[0]
		for visual in office._active_auxiliary_settlement_chips:
			if visual.elapsed > selected.elapsed:
				selected = visual
		_on_auxiliary_settlement_chip_arrived(selected)
	else:
		selected.active = true
		office._active_auxiliary_settlement_chips.append(selected)
	return selected


func _available_auxiliary_settlement_chip_name(kind: StringName, pool_index: int) -> String:
	var exact_name := "PriorityPeckRefundChip" if kind == &"refund" else "FarmgateStockChip"
	if office._ui_root.find_child(exact_name, false, false) == null:
		return exact_name
	return "%sActive_%02d" % [exact_name, pool_index]


func _update_auxiliary_settlement_chip_copy(
	visual: Office.AuxiliarySettlementChipVisual,
) -> void:
	if visual == null or visual.panel == null or visual.label == null:
		return
	var accent := Color("8fd2c1")
	if visual.kind == &"refund":
		accent = Color("f4d471") if visual.quality == &"golden" else Color("91d4b2")
	elif visual.quality == &"golden":
		accent = Color("f1c75f")
	elif visual.quality == &"mixed":
		accent = Color("b9d9ee")
	var dense_layout := float(office._player_preferences.get("ui_scale", 1.0)) >= 1.25
	if visual.kind == &"refund":
		visual.label.text = (
			"+1 PECK  |  %d/%d READY" % [
				visual.charges_after, DepartmentSimulation.PECK_ASSIST_LIMIT,
			]
			if visual.item_count <= 1 else
			"+%d PECKS  |  %d/%d" % [
				visual.item_count,
				visual.charges_after,
				DepartmentSimulation.PECK_ASSIST_LIMIT,
			]
			if dense_layout else
			"+%d PECKS  |  %d/%d READY" % [
				visual.item_count,
				visual.charges_after,
				DepartmentSimulation.PECK_ASSIST_LIMIT,
			]
		)
	else:
		visual.label.text = (
			"+1 LOT  |  $%.2f  >  STORE" % (visual.value_cents / 100.0)
			if visual.item_count <= 1 else
			"x%d  |  $%.2f  >  STORE" % [
				visual.item_count,
				visual.value_cents / 100.0,
			]
			if dense_layout else
			"x%d LOTS  |  $%.2f  >  STORE" % [
				visual.item_count,
				visual.value_cents / 100.0,
			]
		)
	visual.label.add_theme_color_override("font_color", accent)
	var accessible_text := (
		"%d Priority Pecks restored; %d of %d charges are ready." % [
			visual.item_count,
			visual.charges_after,
			DepartmentSimulation.PECK_ASSIST_LIMIT,
		]
		if visual.kind == &"refund" else
		"%d eggs added to cold storage, worth $%.2f total." % [
			visual.item_count,
			visual.value_cents / 100.0,
		]
	)
	visual.panel.set_meta("kind", visual.kind)
	visual.panel.set_meta("item_count", visual.item_count)
	visual.panel.set_meta("value_cents", visual.value_cents)
	visual.panel.set_meta("charges_after", visual.charges_after)
	visual.panel.set_meta("quality", visual.quality)
	visual.panel.set_meta("quality_counts", visual.quality_counts.duplicate(true))
	visual.panel.set_meta("accessible_text", accessible_text)
	visual.label.tooltip_text = accessible_text


func _release_deferred_settlement_feedback_if_ready() -> bool:
	office._expire_route_settlement_handoff_if_needed()
	if bool(_settlement_feedback_attention_state().get("active", false)):
		return false
	var fund_batches: Array[Office.FundCreditChipVisual] = []
	var auxiliary_batches: Array[Office.AuxiliarySettlementChipVisual] = []
	var item_count := 0
	var total_value_cents := 0
	var pecks_restored := 0
	for visual in office._active_fund_credit_chips:
		if visual.active and visual.deferred:
			fund_batches.append(visual)
			item_count += visual.egg_count
			total_value_cents += visual.value_cents
	for visual in office._active_auxiliary_settlement_chips:
		if not visual.active or not visual.deferred:
			continue
		auxiliary_batches.append(visual)
		if visual.kind == &"refund":
			pecks_restored += visual.item_count
		else:
			item_count += visual.item_count
			total_value_cents += visual.value_cents
	var batch_count := fund_batches.size() + auxiliary_batches.size()
	if batch_count <= 0:
		return false
	var route_linked := (
		not office._settlement_feedback_route_handoff.is_empty()
		and String(office._settlement_feedback_route_handoff.get("status", "")) == "folder_landed"
	)
	var source_kind := "dispatch_landing" if route_linked else "presentation_counter"
	var source_worker_id := int(office._settlement_feedback_route_handoff.get("worker_id", -1))
	var source_lane := String(office._settlement_feedback_route_handoff.get("lane", ""))
	var source_world_point: Variant = office._settlement_feedback_route_handoff.get(
		"landing_world_point",
		Vector3.ZERO,
	)
	var physical_landing_cue_played := bool(
		office._settlement_feedback_route_handoff.get("physical_landing_cue_played", false)
	)
	office._settlement_feedback_release_serial += 1
	for visual in fund_batches:
		visual.deferred = false
		visual.released_after_defer = true
		visual.release_serial = office._settlement_feedback_release_serial
		visual.elapsed = 0.0
		office._settlement_feedback_released_total += 1
		_configure_fund_credit_chip_path(visual)
		visual.panel.position = visual.rise_position if office._prefers_reduced_motion() else visual.start_position
		visual.panel.scale = Vector2.ONE if office._prefers_reduced_motion() else Vector2(0.88, 0.88)
		visual.panel.modulate = Color.WHITE
		visual.panel.visible = true
	for visual in auxiliary_batches:
		visual.deferred = false
		visual.released_after_defer = true
		visual.release_serial = office._settlement_feedback_release_serial
		visual.elapsed = 0.0
		office._settlement_feedback_released_total += 1
		_configure_auxiliary_settlement_chip_path(visual)
		visual.panel.position = visual.rise_position if office._prefers_reduced_motion() else visual.start_position
		visual.panel.scale = Vector2.ONE if office._prefers_reduced_motion() else Vector2(0.88, 0.88)
		visual.panel.modulate = Color.WHITE
		visual.panel.visible = true
	var cue_played := false
	if office._audio_feedback != null:
		cue_played = office._audio_feedback.play_settlement_release(
			batch_count,
			total_value_cents,
			pecks_restored,
		)
	if cue_played:
		office._settlement_feedback_release_cue_count += 1
	office._settlement_feedback_last_release = {
		"serial": office._settlement_feedback_release_serial,
		"batch_count": batch_count,
		"item_count": item_count,
		"total_value_cents": total_value_cents,
		"pecks_restored": pecks_restored,
		"cue": "settlement_release" if cue_played else "",
		"cue_played": cue_played,
		"motion": "synchronized_calm_fan",
		"source": source_kind,
		"source_worker_id": source_worker_id,
		"source_lane": source_lane,
		"source_world_point": source_world_point,
		"source_screen_center": _settlement_feedback_source_center(),
		"route_handoff_serial": int(
			office._settlement_feedback_route_handoff.get("serial", 0)
		),
		"causal_path": (
			"accepted_route>folder_landing>receipt_fan"
			if route_linked else
			"settlement>receipt_fan"
		),
		"physical_landing_cue_suppressed": (
			route_linked and not physical_landing_cue_played
		),
		"destination_ids": [
			"feed_fund_counter",
			"flockwatch_inventory_ledger",
			"priority_peck_meter",
		],
	}
	if route_linked:
		office._settlement_feedback_route_handoff["status"] = "receipts_released"
		office._settlement_feedback_route_handoff["release_serial"] = (
			office._settlement_feedback_release_serial
		)
		office._settlement_feedback_route_handoff["physical_landing_cue_suppressed"] = (
			not physical_landing_cue_played
		)
		office._settlement_feedback_route_handoff["released_at_msec"] = Time.get_ticks_msec()
		office._settlement_feedback_last_route_handoff = (
			office._settlement_feedback_route_handoff.duplicate(true)
		)
		office._settlement_feedback_route_handoff.clear()
	return true


func _record_settlement_feedback_suppression(
	kind: StringName,
	item_count: int,
	value_cents: int,
	accessible_text: String,
	reason: StringName,
) -> void:
	office._settlement_feedback_suppressed_total += 1
	office._settlement_feedback_last_suppressed.push_front({
		"kind": String(kind),
		"item_count": item_count,
		"value_cents": value_cents,
		"reason": String(reason),
		"accessible_text": accessible_text,
		"receipt_recoverable": true,
	})
	if office._settlement_feedback_last_suppressed.size() > 3:
		office._settlement_feedback_last_suppressed.resize(3)


func stage_auxiliary_settlement_capture() -> bool:
	if office._active_auxiliary_settlement_chips.is_empty():
		return false
	for visual in office._active_auxiliary_settlement_chips:
		if not visual.active:
			continue
		visual.elapsed = Office.AUXILIARY_SETTLEMENT_CHIP_RISE_SECONDS
		visual.capture_staged = true
		if visual.deferred:
			visual.panel.visible = false
		else:
			visual.panel.position = visual.rise_position
			visual.panel.scale = Vector2.ONE
			visual.panel.modulate = Color.WHITE
			visual.panel.visible = true
		visual.panel.set_meta("capture_staged", true)
	return true


func _process_auxiliary_settlement_chip_pool(delta: float) -> void:
	if office._active_auxiliary_settlement_chips.is_empty():
		return
	_release_deferred_settlement_feedback_if_ready()
	var scaled_delta := delta * office._animation_speed_multiplier
	var total_duration := (
		Office.AUXILIARY_SETTLEMENT_CHIP_RISE_SECONDS
		+ Office.AUXILIARY_SETTLEMENT_CHIP_TRAVEL_SECONDS
	)
	for active_index in range(office._active_auxiliary_settlement_chips.size() - 1, -1, -1):
		var visual := office._active_auxiliary_settlement_chips[active_index]
		if visual.panel == null or not is_instance_valid(visual.panel):
			visual.active = false
			office._active_auxiliary_settlement_chips.remove_at(active_index)
			continue
		if visual.deferred:
			visual.panel.visible = false
			if visual.capture_staged:
				continue
			visual.deferred_elapsed += maxf(0.0, delta)
			var attention_state := _settlement_feedback_attention_state()
			if bool(attention_state.get("active", false)):
				if visual.deferred_elapsed < Office.SETTLEMENT_FEEDBACK_MAX_DEFER_SECONDS:
					continue
				_record_settlement_feedback_suppression(
					visual.kind,
					visual.item_count,
					visual.value_cents,
					String(visual.panel.get_meta("accessible_text", "")),
					visual.deferred_reason,
				)
				visual.active = false
				visual.deferred = false
				visual.panel.name = "AuxiliarySettlementChipPool_%02d" % visual.pool_index
				office._active_auxiliary_settlement_chips.remove_at(active_index)
				continue
			continue
		if visual.capture_staged:
			continue
		visual.elapsed += scaled_delta
		if office._prefers_reduced_motion():
			visual.panel.position = visual.rise_position
			visual.panel.scale = Vector2.ONE
			visual.panel.modulate = Color.WHITE
		elif visual.elapsed < Office.AUXILIARY_SETTLEMENT_CHIP_RISE_SECONDS:
			var rise_progress := clampf(
				visual.elapsed / Office.AUXILIARY_SETTLEMENT_CHIP_RISE_SECONDS,
				0.0,
				1.0,
			)
			var rise_eased := (
				_ease_cubic_in_out(rise_progress)
				if visual.released_after_defer else
				_ease_back_out(rise_progress)
			)
			var entry_scale := Vector2(0.88, 0.88) if visual.released_after_defer else Vector2(0.74, 0.74)
			visual.panel.position = visual.start_position.lerp(visual.rise_position, rise_eased)
			visual.panel.scale = entry_scale.lerp(Vector2.ONE, rise_eased)
		else:
			var travel_elapsed := visual.elapsed - Office.AUXILIARY_SETTLEMENT_CHIP_RISE_SECONDS
			var travel_progress := clampf(
				travel_elapsed / Office.AUXILIARY_SETTLEMENT_CHIP_TRAVEL_SECONDS,
				0.0,
				1.0,
			)
			visual.panel.position = visual.rise_position.lerp(
				visual.target_position,
				_ease_cubic_in_out(travel_progress),
			)
			visual.panel.scale = Vector2.ONE
			var fade_progress := clampf((travel_elapsed - 0.30) / 0.32, 0.0, 1.0)
			visual.panel.modulate.a = lerpf(
				1.0,
				0.12,
				_ease_cubic_in_out(fade_progress),
			)
		if visual.elapsed < total_duration:
			continue
		_on_auxiliary_settlement_chip_arrived(visual, visual.released_after_defer)
		visual.active = false
		visual.capture_staged = false
		visual.panel.visible = false
		visual.panel.modulate = Color.WHITE
		visual.panel.name = "AuxiliarySettlementChipPool_%02d" % visual.pool_index
		visual.panel.set_meta("capture_staged", false)
		office._active_auxiliary_settlement_chips.remove_at(active_index)


func _on_auxiliary_settlement_chip_arrived(
	visual: Office.AuxiliarySettlementChipVisual,
	suppress_audio := false,
) -> void:
	if visual == null:
		return
	_play_settlement_destination_ack(
		visual.kind,
		visual.item_count,
		visual.value_cents,
		visual.charges_after,
		visual.release_serial,
	)
	if visual.kind == &"refund" and not suppress_audio and office._audio_feedback != null:
		office._audio_feedback.play_attention_restored()


func _on_fund_credit_chip_arrived(
	value_cents: int,
	quality: StringName,
	suppress_audio := false,
	item_count := 1,
	release_serial := 0,
) -> void:
	_play_settlement_destination_ack(
		&"fund",
		item_count,
		value_cents,
		0,
		release_serial,
	)
	if not suppress_audio and office._audio_feedback != null:
		office._audio_feedback.play_payout_confirmation(value_cents, quality)
