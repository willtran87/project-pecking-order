extends SceneTree


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var failures: Array[String] = []
	var chicken := ChickenView.new()
	chicken.configure({
		"id": 0,
		"name": "Mabel",
		"desk_index": 0,
		"state": ChickenState.WorkState.WORKING,
		"state_label": "PECKING",
		"progress": 18.0,
		"stress": 20.0,
	})
	root.add_child(chicken)
	await physics_frame
	chicken.set_presentation_update_rate_hz(30.0)
	var presentation_samples_before := int(
		chicken.model_binding_diagnostics().get("presentation_update_count", 0)
	)
	for _frame in 12:
		await physics_frame
	var presentation_samples_after := int(
		chicken.model_binding_diagnostics().get("presentation_update_count", 0)
	)
	_check(
		presentation_samples_after - presentation_samples_before in [5, 6, 7],
		"30 Hz presentation should evaluate roughly every other 60 Hz physics frame",
		failures,
	)

	var chicken_bindings := chicken.model_binding_diagnostics()
	_check(
		int(chicken_bindings["accessory_nodes_cached"])
			== int(chicken_bindings["accessory_nodes_expected"]),
		"ChickenView should bind every authored accessory exactly once",
		failures,
	)
	_check(
		int(chicken_bindings["visible_accessory_nodes_cached"])
			== chicken.visible_accessory_names().size(),
		"visible accessory names and cached nodes should remain aligned",
		failures,
	)
	_check(
		int(chicken_bindings["secondary_motion_accessories_cached"])
			== chicken.visible_accessory_names().size(),
		"secondary motion should use the stable visible-accessory bindings",
		failures,
	)
	_check(bool(chicken_bindings["skeleton_cached"]), "chicken skeleton should be cached", failures)
	_check(
		StringName(chicken_bindings.get("temperament_id", &"")) == &"bright_eyed"
		and int(chicken_bindings.get("temperament_idle_style", -1)) == 0,
		"ChickenView should bind the authoritative stable temperament to its visible idle cadence",
		failures,
	)
	_check(int(chicken_bindings["wing_bones_cached"]) == 4, "all four articulated wing bones should be cached", failures)
	_check(
		int(chicken_bindings["visible_shadow_casters"]) <= ChickenView.CHARACTER_SHADOW_HOSTS.size(),
		"the connected chicken silhouette should use a bounded animated shadow budget",
		failures,
	)
	var rig := chicken.find_child("ChickenRig", true, false)
	var render_profile := _render_profile(rig)
	_check(
		int(render_profile.meshes) <= 40,
		"the chicken GLB should consolidate rigid detail into at most 40 mesh nodes",
		failures,
	)
	_check(
		int(render_profile.surfaces) <= 70,
		"the chicken GLB should keep its detailed material silhouette within 70 surfaces",
		failures,
	)
	for accessory_name in ChickenView.ACCESSORY_NAMES:
		var accessory_root := chicken.find_child(String(accessory_name), true, false)
		if accessory_root == null or accessory_root is MeshInstance3D:
			continue
		_check(
			_count_meshes(accessory_root) <= 1,
			"accessory %s should submit one consolidated mesh" % accessory_name,
			failures,
		)

	# Culling model writes must not pause logical travel or workstation presence.
	chicken.assign_office_route(
		Vector3(-1.0, 0.0, 0.0),
		Vector3.ZERO,
		Vector3(0.0, 0.0, 1.0),
		[Vector3.ZERO],
		[Vector3(0.0, 0.0, 1.0)],
	)
	chicken.visible = false
	for _frame in 120:
		await physics_frame
	_check(
		chicken.global_position.distance_to(Vector3.ZERO) < 0.06,
		"hidden chickens should still complete their collision-safe route",
		failures,
	)
	_check(
		chicken.is_seated_at_workstation(),
		"hidden chickens should still complete their gameplay-facing seat blend",
		failures,
	)
	chicken.visible = true
	await physics_frame
	var body := chicken.find_child("BodyPivot", true, false) as Node3D
	var resumed_pose := chicken.contact_snapshot()
	_check(
		body != null and float(resumed_pose.seat) >= 0.99
		and absf((resumed_pose.left_foot as Vector3).y - chicken.global_position.y - 0.60) < 0.005
		and absf((resumed_pose.right_foot as Vector3).y - chicken.global_position.y - 0.60) < 0.005,
		"a culled chicken should derive its complete current pose when shown again",
		failures,
	)

	var presence := ManagementPresence.new()
	root.add_child(presence)
	await process_frame
	var manager_bindings := presence.model_binding_diagnostics()
	_check(
		int(manager_bindings["accessory_nodes_cached"])
			== int(manager_bindings["accessory_nodes_expected"]),
		"manager should cache the complete current accessory catalog",
		failures,
	)
	_check(
		int(manager_bindings["visible_accessory_count"])
			== int(manager_bindings["visible_accessory_expected"]),
		"manager should show only the executive bow tie and nameplate",
		failures,
	)
	_check(bool(manager_bindings["comb_cached"]), "manager comb should be cached", failures)
	_check(
		is_equal_approx(float(manager_bindings["comb_scale"]), ManagementPresence.MANAGER_COMB_SCALE),
		"manager comb should retain its larger rooster silhouette",
		failures,
	)
	_check(
		float(manager_bindings["comb_attachment_error"]) <= 0.0001,
		"manager comb scaling should preserve its exact crown contact anchor",
		failures,
	)
	_check(bool(manager_bindings["animation_player_cached"]), "manager animation player should be cached", failures)
	_check(
		int(manager_bindings["visible_shadow_casters"]) <= ManagementPresence.MANAGER_SHADOW_HOSTS.size(),
		"manager should use the same connected silhouette shadow budget as the flock",
		failures,
	)
	await create_timer(0.65).timeout
	manager_bindings = presence.model_binding_diagnostics()
	_check(
		float(manager_bindings["comb_attachment_error"]) <= 0.0001,
		"manager comb should remain seated on the crown during its walk animation",
		failures,
	)
	for accessory_name in ManagementPresence.MANAGER_ACCESSORIES:
		var accessory := presence.find_child(String(accessory_name), true, false) as Node3D
		var expected_visible := accessory_name in ManagementPresence.MANAGER_VISIBLE_ACCESSORIES
		_check(accessory != null, "manager should include %s" % accessory_name, failures)
		_check(
			accessory != null and accessory.visible == expected_visible,
			"manager accessory %s should have its authored executive visibility" % accessory_name,
			failures,
		)
	_check(bool(manager_bindings.get("gate_built", false)), "manager perch should build a physical swinging gate", failures)
	_check(bool(manager_bindings.get("gait_pivots_cached", false)), "manager should cache leg pivots for articulated strutting gait", failures)

	# Verify active hen wing actuation during seated pecking & boost.
	var chicken_skel := chicken.find_child("Skeleton3D", true, false) as Skeleton3D
	var wing_l_idx := chicken_skel.find_bone("wing_L") if chicken_skel != null else -1
	var rest_wing_rot := chicken_skel.get_bone_pose_rotation(wing_l_idx) if wing_l_idx >= 0 else Quaternion.IDENTITY
	chicken.play_peck_assist_feedback(&"perfect")
	var max_wing_swing := 0.0
	for _f in 24:
		await physics_frame
		if chicken_skel != null and wing_l_idx >= 0:
			max_wing_swing = maxf(max_wing_swing, rest_wing_rot.angle_to(chicken_skel.get_bone_pose_rotation(wing_l_idx)))
	_check(max_wing_swing > 0.25, "chicken wings should visibly actuate during pecking/boost (swing=%.3f)" % max_wing_swing, failures)

	# Verify manager gait leg actuation and physical gate opening on floor visit.
	var manager_model := presence.find_child("ManagerModel", true, false) as Node3D
	var mgr_leg_l := manager_model.find_child("LegLeftPivot", true, false) as Node3D if manager_model != null else null
	var gate_hinge := presence.find_child("ManagerPerchGateHinge", true, false) as Node3D
	presence.dispatch_rooster_visit(Vector3(0.4, 0.0, -3.55), 0.8)
	var max_leg_stride := 0.0
	var max_gate_angle := 0.0
	for _f in 40:
		await process_frame
		if mgr_leg_l != null:
			max_leg_stride = maxf(max_leg_stride, absf(mgr_leg_l.rotation.x))
		if gate_hinge != null:
			max_gate_angle = maxf(max_gate_angle, absf(gate_hinge.rotation_degrees.y))
	_check(max_leg_stride > 0.15, "manager rooster should walk with an articulated leg gait (stride=%.3f)" % max_leg_stride, failures)
	_check(max_gate_angle > 25.0, "manager perch gate should swing open when exiting onto the coop floor (angle=%.1f)" % max_gate_angle, failures)

	# Verify chest-bone attached 360-degree waistcoat and over-the-shoulder micro-management.
	var waistcoat := manager_model.find_child("RoosterWaistcoatMesh", true, false) as MeshInstance3D if manager_model != null else null
	_check(
		waistcoat != null and waistcoat.get_parent() is BoneAttachment3D and waistcoat.mesh != null and waistcoat.mesh.get_surface_count() >= 5,
		"manager waistcoat should be a multi-surface 360-degree garment attached to the chest BoneAttachment3D",
		failures,
	)
	presence.bind_worker_views({0: chicken})
	presence.set_animation_speed_multiplier(2.0)
	_check(presence.dispatch_micromanage_round(0), "manager should dispatch an over-the-shoulder micro-management round to desk 0", failures)
	var observed_hover := false
	var observed_hen_reaction := false
	for _f in 140:
		await physics_frame
		await process_frame
		var mm := presence.micromanage_snapshot()
		if bool(mm.get("hovering", false)) and float(mm.get("lean_amount", 0.0)) > 0.45:
			observed_hover = true
		if chicken.is_micromanaged():
			observed_hen_reaction = true
		if observed_hover and observed_hen_reaction:
			break
	_check(observed_hover, "manager rooster should stand behind the employee chair and lean over her shoulder", failures)
	_check(observed_hen_reaction, "seated chicken should visibly react when micro-managed over her shoulder", failures)

	chicken.queue_free()
	presence.queue_free()
	await process_frame
	if not failures.is_empty():
		for failure in failures:
			push_error("CHICKEN_RENDER_HOT_PATH_TEST_FAILED: %s" % failure)
		quit(1)
		return
	print(
		"CHICKEN_RENDER_HOT_PATH_TEST_PASSED accessories=%d meshes=%d surfaces=%d shadows=%d wing_bones=4 manager_accessories=%d hidden_routes=active"
			% [
				int(chicken_bindings["accessory_nodes_cached"]),
				int(render_profile.meshes),
				int(render_profile.surfaces),
				int(chicken_bindings["visible_shadow_casters"]),
				int(manager_bindings["accessory_nodes_cached"]),
			]
	)
	quit(0)


func _render_profile(node: Node) -> Dictionary:
	var profile := {"meshes": 0, "surfaces": 0}
	if node == null:
		return profile
	for candidate in node.find_children("*", "MeshInstance3D", true, false):
		profile.meshes += 1
		var mesh := (candidate as MeshInstance3D).mesh
		if mesh != null:
			profile.surfaces += mesh.get_surface_count()
	return profile


func _count_meshes(node: Node) -> int:
	return node.find_children("*", "MeshInstance3D", true, false).size()


func _check(condition: bool, message: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(message)
