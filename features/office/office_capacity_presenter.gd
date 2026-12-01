class_name OfficeCapacityPresenter
extends RefCounted

## How the office floor shows its staffing capacity: which desks and markers are
## visible, the fill-light stage for each capacity, the hand-off animation when
## capacity grows, and the commissioning beat that celebrates a new desk.
##
## Extracted from office.gd; holds no state of its own. Office keeps thin
## wrappers for the entry points other code calls.

var office: Office


func _init(owner_node: Office) -> void:
	office = owner_node


func _office_capacity_from_snapshot(snapshot: Dictionary) -> int:
	return clampi(
		int(snapshot.get("office_capacity", Office.MAXIMUM_OFFICE_CAPACITY)),
		0,
		Office.MAXIMUM_OFFICE_CAPACITY,
	)


func _active_desk_positions(capacity: int) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for index in mini(clampi(capacity, 0, Office.MAXIMUM_OFFICE_CAPACITY), office._desk_positions.size()):
		result.append(office._desk_positions[index])
	return result


func _apply_office_capacity_visibility(capacity: int, animate_reveal: bool = true) -> void:
	capacity = clampi(capacity, 0, Office.MAXIMUM_OFFICE_CAPACITY)
	var previous_capacity := office._displayed_office_capacity
	if previous_capacity == capacity and animate_reveal:
		return
	for index in Office.MAXIMUM_OFFICE_CAPACITY:
		var workstation: Node3D = office._workstations_by_index.get(index)
		var marker: Node3D = office._capacity_markers_by_index.get(index)
		var active := index < capacity
		var newly_active := active and index >= previous_capacity
		if workstation != null:
			workstation.visible = active
			if active:
				workstation.position.y = 0.0
				workstation.scale = Vector3.ONE
				if animate_reveal and newly_active and previous_capacity >= 0:
					workstation.position.y = -0.30
					workstation.scale = Vector3(0.96, 0.96, 0.96)
					var reveal := office._presentation_tween(workstation).set_parallel(true)
					reveal.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					reveal.tween_property(workstation, "position:y", 0.0, 0.62)
					reveal.tween_property(workstation, "scale", Vector3.ONE, 0.62)
		if marker != null:
			# The next construction crate is useful only after staffing has become a
			# live question. Orientation therefore begins with the working pod alone.
			marker.visible = _capacity_marker_should_be_visible(capacity, index)
	office._displayed_office_capacity = capacity
	_apply_office_physical_presentation(capacity)
	if animate_reveal and previous_capacity >= 0 and capacity > previous_capacity:
		# The authority changes immediately, while the presentation handoff is
		# deferred until the current snapshot has also refreshed lighting and labels.
		# This avoids a one-frame flash of the mature west wing before commissioning.
		_animate_capacity_stage_handoff.call_deferred(previous_capacity, capacity)
	if (
		office._office_storytelling != null
		and previous_capacity != capacity
		and not (office._simulation != null and office._simulation.continuous_economy_mode)
	):
		# Rebuilding from the active prefix visually extends the collection rail as
		# each capacity requisition is approved; hidden desks never leave floating
		# trays behind.
		office._office_storytelling.configure(
			_active_desk_positions(capacity),
			Vector3(9.55, 0.0, 5.35),
			Vector3(9.4, 0.0, -6.85),
		)


func _apply_office_physical_presentation(capacity: int) -> void:
	capacity = clampi(capacity, 0, Office.MAXIMUM_OFFICE_CAPACITY)
	var continuous_grid: bool = office._simulation != null and office._simulation.continuous_economy_mode
	var dormant_visible := (
		not continuous_grid
		and office._capacity_marker_context_revealed
		and capacity < Office.MAXIMUM_OFFICE_CAPACITY
	)
	if office._office_physical_presentation != null:
		office._office_physical_presentation.visible = true
	if office._core_office_presentation != null:
		office._core_office_presentation.visible = true
	if office._west_lease_partition != null:
		office._west_lease_partition.visible = not continuous_grid and capacity < 5
	if office._west_second_perch_flex_furnishings != null:
		office._west_second_perch_flex_furnishings.visible = not continuous_grid and capacity < Office.MAXIMUM_OFFICE_CAPACITY
	if office._dormant_west_presentation != null:
		office._dormant_west_presentation.visible = dormant_visible
	if office._west_perch_04_presentation != null:
		office._west_perch_04_presentation.visible = continuous_grid or capacity >= 5
	if office._west_perch_05_presentation != null:
		office._west_perch_05_presentation.visible = continuous_grid or capacity >= Office.MAXIMUM_OFFICE_CAPACITY
	if office._archive_presentation != null:
		office._archive_presentation.visible = continuous_grid or capacity >= Office.MAXIMUM_OFFICE_CAPACITY
	if office._intake_presentation != null:
		office._intake_presentation.visible = true
	_apply_office_fill_light_stage(MAXIMUM_STAGE_LIGHT if continuous_grid else capacity)
	if office._office_storytelling != null:
		office._office_storytelling.set_office_physical_presentation(
			Office.MAXIMUM_OFFICE_CAPACITY if continuous_grid else capacity,
			dormant_visible,
		)
	office.set_meta(&"office_physical_presentation", _office_physical_presentation_state(capacity))


const MAXIMUM_STAGE_LIGHT := 6


func _apply_office_fill_light_stage(capacity: int) -> void:
	if office._office_fill_lights.is_empty():
		return
	var continuous_grid: bool = office._simulation != null and office._simulation.continuous_economy_mode
	office._office_fill_lights[0].visible = continuous_grid or capacity >= 5


func _office_physical_presentation_state(capacity: int) -> Dictionary:
	capacity = clampi(capacity, 0, Office.MAXIMUM_OFFICE_CAPACITY)
	var stage: StringName = &"core"
	if capacity >= Office.MAXIMUM_OFFICE_CAPACITY:
		stage = &"full_bureau"
	elif capacity >= 5:
		stage = &"west_front"
	var dormant_visible := (
		office._dormant_west_presentation != null
		and office._dormant_west_presentation.visible
	)
	return {
		"capacity": capacity,
		"stage": stage,
		"core_visible": office._core_office_presentation != null and office._core_office_presentation.visible,
		"west_partition_visible": office._west_lease_partition != null and office._west_lease_partition.visible,
		"dormant_west_visible": dormant_visible,
		"west_perch_04_visible": office._west_perch_04_presentation != null and office._west_perch_04_presentation.visible,
		"west_perch_05_visible": office._west_perch_05_presentation != null and office._west_perch_05_presentation.visible,
		"archive_visible": office._archive_presentation != null and office._archive_presentation.visible,
		"intake_visible": office._intake_presentation != null and office._intake_presentation.visible,
		"next_perch_index": capacity if dormant_visible and capacity < Office.MAXIMUM_OFFICE_CAPACITY else -1,
	}


func _animate_capacity_stage_handoff(previous_capacity: int, capacity: int) -> void:
	if office._simulation != null and office._simulation.continuous_economy_mode:
		return
	if previous_capacity < 0 or capacity <= previous_capacity or not office.is_inside_tree():
		return
	if office._capacity_stage_tween != null:
		office._capacity_stage_tween.kill()
	office._capacity_stage_tween = null

	var staged_roots: Array[Node3D] = []
	if previous_capacity < 5 and capacity >= 5 and office._west_perch_04_presentation != null:
		staged_roots.append(office._west_perch_04_presentation)
	if previous_capacity < Office.MAXIMUM_OFFICE_CAPACITY and capacity >= Office.MAXIMUM_OFFICE_CAPACITY:
		if office._west_perch_05_presentation != null:
			staged_roots.append(office._west_perch_05_presentation)
		if office._archive_presentation != null:
			staged_roots.append(office._archive_presentation)
	if staged_roots.is_empty():
		return

	# Reduced motion keeps the same final state and transient receipt, but avoids
	# moving architecture or ramping the fluorescent fixture.
	if office._prefers_reduced_motion():
		return
	office._capacity_stage_tween = office._presentation_tween(office).set_parallel(true)
	office._capacity_stage_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for stage_root: Node3D in staged_roots:
		var final_position := stage_root.position
		stage_root.position = final_position + Vector3(0.0, -0.22, 0.0)
		stage_root.scale = Vector3(0.985, 0.92, 0.985)
		office._capacity_stage_tween.tween_property(
			stage_root, "position", final_position, Office.CAPACITY_COMMISSIONING_REVEAL_SECONDS,
		).set_delay(0.12)
		office._capacity_stage_tween.tween_property(
			stage_root, "scale", Vector3.ONE, Office.CAPACITY_COMMISSIONING_REVEAL_SECONDS,
		).set_delay(0.12)

	if previous_capacity < 5 and capacity >= 5 and office._west_lease_partition != null:
		var partition_home := office._west_lease_partition.position
		office._west_lease_partition.visible = true
		office._west_lease_partition.position = partition_home
		office._capacity_stage_tween.tween_property(
			office._west_lease_partition,
			"position",
			partition_home + Vector3(0.0, -0.62, 0.0),
			Office.CAPACITY_COMMISSIONING_REVEAL_SECONDS,
		).set_delay(0.04)
		office._capacity_stage_tween.tween_callback(
			func() -> void:
				if office._west_lease_partition != null:
					office._west_lease_partition.visible = false
					office._west_lease_partition.position = partition_home
		).set_delay(Office.CAPACITY_COMMISSIONING_REVEAL_SECONDS + 0.05)
	if previous_capacity < 5 and capacity >= 5 and not office._office_fill_lights.is_empty():
		var west_fill := office._office_fill_lights[0]
		west_fill.light_energy = 0.0
		office._capacity_stage_tween.tween_property(
			west_fill,
			"light_energy",
			Office.OFFICE_FILL_LIGHT_ENERGY,
			Office.CAPACITY_COMMISSIONING_REVEAL_SECONDS + 0.20,
		).set_delay(0.16)


func _begin_capacity_commissioning_beat(result: Dictionary) -> void:
	_stop_capacity_commissioning_beat()
	var capacity := clampi(
		int(result.get("office_capacity", office._displayed_office_capacity)),
		1,
		Office.MAXIMUM_OFFICE_CAPACITY,
	)
	var perch_index := capacity - 1
	var cost_cents := maxi(0, int(result.get("cost_cents", 0)))
	var daily_cents := maxi(0, int(result.get("added_daily_operating_cents", 0)))
	var reduced_motion := office._prefers_reduced_motion()
	office._capacity_commissioning_state = {
		"active": true,
		"phase": &"commissioning",
		"capacity": capacity,
		"perch_index": perch_index,
		"cost_cents": cost_cents,
		"added_daily_operating_cents": daily_cents,
		"reduced_motion": reduced_motion,
	}

	var beat := Node3D.new()
	beat.name = "CapacityCommissioningBeat"
	beat.position = office.desk_position(perch_index)
	beat.set_meta(&"visual_only", true)
	beat.set_meta(&"collision_free", true)
	beat.set_meta(&"navigation_free", true)
	office.add_child(beat)
	office._capacity_commissioning_root = beat

	var filed_color := Color("6ccfba")
	var filed_material := StandardMaterial3D.new()
	filed_material.albedo_color = filed_color.darkened(0.46)
	filed_material.roughness = 0.42
	filed_material.emission_enabled = true
	filed_material.emission = filed_color
	filed_material.emission_energy_multiplier = 1.7
	for side_z in [-1.0, 1.0]:
		var rail_z := office._add_box(
			beat,
			"CommissioningRailZ",
			Vector3(2.78, 0.035, 0.07),
			Vector3(0.0, 0.052, side_z * 0.79),
			filed_color,
		)
		rail_z.material_override = filed_material
		rail_z.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side_x in [-1.0, 1.0]:
		var rail_x := office._add_box(
			beat,
			"CommissioningRailX",
			Vector3(0.07, 0.035, 1.58),
			Vector3(side_x * 1.39, 0.052, 0.0),
			filed_color,
		)
		rail_x.material_override = filed_material
		rail_x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var filed_label := Label3D.new()
	filed_label.name = "CapacityCommissioningLabel"
	filed_label.text = "PERCH %d  /  COMMISSIONED\n$%.2f FILED  •  +$%.2f / SHIFT" % [
		capacity,
		float(cost_cents) / 100.0,
		float(daily_cents) / 100.0,
	]
	filed_label.position = Vector3(0.0, 2.52, 0.72)
	filed_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	filed_label.fixed_size = false
	filed_label.pixel_size = 0.012
	filed_label.font_size = 24
	filed_label.outline_size = 5
	filed_label.modulate = Color("e9f5df")
	filed_label.outline_modulate = Color("173138")
	filed_label.no_depth_test = true
	beat.add_child(filed_label)

	beat.scale = Vector3.ONE if reduced_motion else Vector3(0.84, 0.84, 0.84)
	office._capacity_commissioning_tween = office._presentation_tween(beat)
	if not reduced_motion:
		office._capacity_commissioning_tween.tween_property(
			beat,
			"scale",
			Vector3.ONE,
			Office.CAPACITY_COMMISSIONING_REVEAL_SECONDS,
		).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	office._capacity_commissioning_tween.tween_interval(Office.CAPACITY_COMMISSIONING_HOLD_SECONDS)
	if not reduced_motion:
		office._capacity_commissioning_tween.tween_property(
			beat,
			"scale",
			Vector3(1.035, 0.90, 1.035),
			Office.CAPACITY_COMMISSIONING_SETTLE_SECONDS,
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	office._capacity_commissioning_tween.tween_callback(_complete_capacity_commissioning_beat)
	office._publish_web_diagnostic_state(office._simulation.snapshot())


func _complete_capacity_commissioning_beat() -> void:
	office._capacity_commissioning_state["active"] = false
	office._capacity_commissioning_state["phase"] = &"complete"
	if office._capacity_commissioning_root != null and is_instance_valid(office._capacity_commissioning_root):
		office._capacity_commissioning_root.queue_free()
	office._capacity_commissioning_root = null
	office._capacity_commissioning_tween = null
	office._publish_web_diagnostic_state(office._simulation.snapshot())


func _stop_capacity_commissioning_beat() -> void:
	if office._capacity_commissioning_tween != null:
		office._capacity_commissioning_tween.kill()
	office._capacity_commissioning_tween = null
	if office._capacity_commissioning_root != null and is_instance_valid(office._capacity_commissioning_root):
		office._capacity_commissioning_root.free()
	office._capacity_commissioning_root = null
	if bool(office._capacity_commissioning_state.get("active", false)):
		office._capacity_commissioning_state["active"] = false
		office._capacity_commissioning_state["phase"] = &"interrupted"


func _capacity_marker_should_be_visible(capacity: int, index: int) -> bool:
	if office._simulation != null and office._simulation.continuous_economy_mode:
		return false
	if capacity >= Office.MAXIMUM_OFFICE_CAPACITY or index != capacity:
		return false
	if office.has_method("_first_clutch_tracking_active") and bool(office.call("_first_clutch_tracking_active")):
		return false
	return office._capacity_marker_context_revealed


func _set_capacity_marker_context_revealed(revealed: bool) -> void:
	if revealed and office.has_method("_first_clutch_tracking_active") and bool(office.call("_first_clutch_tracking_active")):
		revealed = false
	if office._capacity_marker_context_revealed == revealed or office._simulation == null:
		return
	office._capacity_marker_context_revealed = revealed
	_apply_office_capacity_visibility(
		_office_capacity_from_snapshot(office._simulation.snapshot()),
		false,
	)


func _reveal_capacity_marker_context() -> void:
	_set_capacity_marker_context_revealed(true)
