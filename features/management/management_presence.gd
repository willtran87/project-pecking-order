class_name ManagementPresence
extends Node3D

## Visual-only management characters for the claims office. This node deliberately
## owns no physics bodies, so its patrol and review sequence cannot block workers.

signal review_finished

const ChickenModel: PackedScene = preload("res://assets/models/chicken_employee.glb")
const PlushFeatherSheenShader := preload("res://assets/shaders/plush_feather_sheen.gdshader")
const ContactShadowShader := preload("res://assets/shaders/contact_shadow.gdshader")
static var _rooster_trim_scene: PackedScene
static var _rooster_sheen_material: ShaderMaterial
static var _rooster_shadow_material: ShaderMaterial
static var _rooster_shadow_mesh: QuadMesh
static var _cached_trim_meshes: Dictionary = {}
static var _trim_meshes_initialized := false

const ANIMATION_IDLE: StringName = &"Chicken_Idle"
const ANIMATION_WALK: StringName = &"Chicken_Walk"
const MANAGER_PATROL_LEFT := Vector3(1.15, 0.0, -6.58)
const MANAGER_PATROL_RIGHT := Vector3(4.35, 0.0, -6.58)
const GATE_CENTER := Vector3(3.25, 0.0, -5.88)
const GATE_INSIDE_WAYPOINT := Vector3(3.25, 0.0, -6.38)
const GATE_OUTSIDE_WAYPOINT := Vector3(3.25, 0.0, -5.28)
const AUTO_INSPECTION_INTERVAL := 10.5
const MICROMANAGE_HOLD_SECONDS := 4.2
const DESK_POSITIONS_BY_INDEX: Array[Vector3] = [
	Vector3(0.0, 0.0, -2.8),
	Vector3(6.0, 0.0, -2.8),
	Vector3(0.0, 0.0, 3.0),
	Vector3(6.0, 0.0, 3.0),
	Vector3(-6.0, 0.0, -2.8),
	Vector3(-6.0, 0.0, 3.0),
]
var _desk_positions_by_index: Array[Vector3] = DESK_POSITIONS_BY_INDEX.duplicate()
const SHOULDER_STAND_OFFSET := Vector3(0.58, 0.0, -1.61)
const MONITOR_LOOK_OFFSET := Vector3(0.02, 0.0, -0.28)
const ROOSTER_MICROMANAGE_BARKS: Array[String] = [
	"WATCHING METRICS…",
	"PECK FASTER.",
	"EYES ON QUOTA.",
	"LOGGING KEYSTROKES",
	"NOTED ON LEDGER.",
	"PER MY LAST CLUCK",
]
const MANAGER_SPEED := 1.48
const MANAGER_SCALE := 1.13
const MANAGER_COMB_SCALE := 1.24
const MANAGER_PAUSE_SECONDS := 1.8
const FARMER_OFFSTAGE_POSITION := Vector3(13.8, 0.0, 4.3)
const FARMER_REVIEW_POSITION := Vector3(8.2, 0.0, 4.3)
const FARMER_REVIEW_DURATION := 2.4
const COMMAND_STATION_POSITION := Vector3(0.72, 0.0, -7.76)
const COMMAND_STATION_CHOICE_COLORS := {
	&"ring_bell": Color("d9ad46"),
	&"coffee_run": Color("a96d45"),
	&"emergency_review": Color("4d7f88"),
}
const COMMAND_STATION_PLAN_COLORS := {
	&"fast": Color("d58a3c"),
	&"safe": Color("4f8190"),
	&"flock": Color("8b6a8d"),
}

const MANAGER_ACCESSORIES: Array[StringName] = [
	&"AccessoryHead_RoundGlasses",
	&"AccessoryHead_SquareGlasses",
	&"AccessoryHead_AccountantVisor",
	&"AccessoryHead_Headset",
	&"AccessoryHead_NewsboyCap",
	&"AccessoryHead_ReadingGlassesChain",
	&"AccessoryHead_Earmuffs",
	&"AccessoryHead_SleepMask",
	&"AccessoryComb_Pencil",
	&"BowTie",
	&"AccessoryNeck_LongTie",
	&"AccessoryNeck_Lanyard",
	&"AccessoryNeck_KnitScarf",
	&"AccessoryNeck_CardiganCollar",
	&"AccessoryNeck_Neckerchief",
	&"AccessoryBody_SweaterVest",
	&"AccessoryBody_PocketProtector",
	&"AccessoryBody_Satchel",
	&"AccessoryBody_TeaMugCharm",
	&"AccessoryBody_QuiltedCapelet",
	&"AccessoryBadge_Nameplate",
	&"AccessoryBadge_GoldenEgg",
	&"AccessoryLeg_Watch",
]
const MANAGER_VISIBLE_ACCESSORIES: Array[StringName] = [
	&"BowTie",
	&"AccessoryBadge_Nameplate",
]
const MANAGER_SHADOW_HOSTS: Array[StringName] = [
	&"Feather_Torso",
	&"ArticulatedWing_L",
	&"ArticulatedWing_R",
	&"TailFeatherFan",
	&"LegLeftMesh",
	&"LegRightMesh",
]

var _manager_root: Node3D
var _manager_model: Node3D
var _manager_accessory_nodes: Dictionary[StringName, Node3D] = {}
var _manager_comb: Node3D
var _manager_comb_crown_anchor_local := Vector3.ZERO
var _manager_comb_crown_anchor_parent := Vector3.ZERO
var _manager_lower_beak: Node3D
var _manager_lower_beak_rest_basis := Basis.IDENTITY
var _manager_animation_player: AnimationPlayer
var _manager_animation_names: Dictionary[StringName, StringName] = {}
var _active_manager_animation: StringName = &""
var _manager_target := MANAGER_PATROL_RIGHT
var _manager_pause_remaining := 0.0
var _visit_active := false
var _visit_returning := false
var _visit_target := Vector3.ZERO
var _visit_hold_remaining := 0.0
var _visit_waypoints: Array[Vector3] = []
var _visit_waypoint_index := 0
var _auto_inspection_timer := 4.0
var _auto_inspection_slot := 0
var _pinned_micromanage_desk := -1
var _hold_pinned_hover := false
var _tribute_boss_mode := false
var _tribute_boss_target_pos := Vector3.ZERO
var _tribute_boss_badge: Label3D
var _inspection_interval_scale := 1.0
var _worker_views: Dictionary = {}
var _micromanage_visit_active := false
var _micromanage_desk_index := -1
var _micromanage_desk_pos := Vector3.ZERO
var _micromanage_look_local := Vector3.ZERO
var _micromanage_hen: Node3D
var _micromanage_hover_elapsed := 0.0
var _micromanage_lean_amount := 0.0
var _micromanage_barked := false
var _micromanage_inspection_count := 0
var _manager_bark_label: Label3D
var _manager_bark_tween: Tween
var _manager_gait_phase := 0.0
var _manager_walk_blend := 0.0
var _manager_body_pivot: Node3D
var _manager_leg_left: Node3D
var _manager_leg_right: Node3D
var _manager_leg_left_rest := Vector3.ZERO
var _manager_leg_right_rest := Vector3.ZERO
var _manager_tail_pivot: Node3D
var _manager_tail_rest_rot := Vector3.ZERO
var _manager_skeleton: Skeleton3D
var _manager_wing_left_bone := -1
var _manager_wing_right_bone := -1
var _manager_wing_left_tip_bone := -1
var _manager_wing_right_tip_bone := -1
var _manager_head_bone := -1
var _manager_pose_override_applied := false
var _manager_head_base_quat := Quaternion.IDENTITY
var _manager_wing_l_base_quat := Quaternion.IDENTITY
var _manager_wing_r_base_quat := Quaternion.IDENTITY
var _manager_wing_l_tip_base_quat := Quaternion.IDENTITY
var _manager_wing_r_tip_base_quat := Quaternion.IDENTITY
var _manager_clipboard_node: Node3D
var _manager_clipboard_rest_pos := Vector3.ZERO
var _manager_clipboard_rest_rot := Vector3.ZERO
var _gate_root: Node3D
var _gate_hinge: Node3D
var _gate_status_lamp: MeshInstance3D
var _gate_open_amount := 0.0
var _gate_swing_angle := 0.0
var _gate_swing_velocity := 0.0
var _additional_managers: Array[Dictionary] = []
var _visible_roster_ids: Array[StringName] = []

var _farmer_root: Node3D
var _farmer_torso: Node3D
var _farmer_head: Node3D
var _farmer_left_leg: Node3D
var _farmer_right_leg: Node3D
var _farmer_last_pos := FARMER_OFFSTAGE_POSITION
var _farmer_tween: Tween
var _farmer_is_reviewing := false
var _farmer_phase := 0.0
var _animation_speed_multiplier := 1.0
var _command_station_root: Node3D
var _command_station_choice_roots: Dictionary[StringName, Node3D] = {}
var _command_station_choice_lights: Dictionary[StringName, MeshInstance3D] = {}
var _command_station_plan_roots: Dictionary[StringName, Node3D] = {}
var _command_station_status_beacon: Node3D
var _command_station_status_light: MeshInstance3D
var _command_station_result_beacon: Node3D
var _command_station_hero_file: Node3D
var _command_station_tween: Tween
var _command_station_state: Dictionary = {}
var _command_station_fingerprint := ""
var _command_station_serial := 0


func _ready() -> void:
	name = "ManagementPresence"
	_build_command_station()
	_build_manager_gate()
	_build_manager()
	_build_farmer()


func _exit_tree() -> void:
	_release_micromanaged_hen()
	if _command_station_tween != null and _command_station_tween.is_valid():
		_command_station_tween.kill()
	if _farmer_tween != null and _farmer_tween.is_valid():
		_farmer_tween.kill()
	if _manager_bark_tween != null and _manager_bark_tween.is_valid():
		_manager_bark_tween.kill()


func bind_worker_views(worker_views: Dictionary) -> void:
	_worker_views = worker_views


func set_desk_positions(positions: Array[Vector3]) -> void:
	if positions.size() >= DESK_POSITIONS_BY_INDEX.size():
		_desk_positions_by_index = positions.duplicate()


func set_pinned_micromanage_desk(desk_index: int, trigger_immediately: bool = true) -> void:
	_pinned_micromanage_desk = desk_index
	if desk_index >= 0 and trigger_immediately:
		dispatch_micromanage_round(desk_index)
	elif desk_index < 0 and _hold_pinned_hover and _visit_active and not _visit_returning:
		_begin_return_through_gate()


func set_tribute_boss_supervision(active: bool, desk_world: Vector3 = Vector3.ZERO, mult_text: String = "BOSS ×2.0") -> void:
	_tribute_boss_mode = active
	if not active or _manager_root == null:
		if _tribute_boss_badge != null:
			_tribute_boss_badge.visible = false
		if _manager_root != null:
			_manager_root.scale = Vector3.ONE
		return
	_visit_active = false
	_visit_waypoints.clear()
	_manager_root.scale = Vector3.ONE * 1.38
	if _tribute_boss_badge == null:
		_tribute_boss_badge = Label3D.new()
		_tribute_boss_badge.name = "BossRoosterMultiplierBadge"
		_tribute_boss_badge.position = Vector3(0.0, 1.92, 0.0)
		_tribute_boss_badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_tribute_boss_badge.no_depth_test = true
		_tribute_boss_badge.font_size = 34
		_tribute_boss_badge.pixel_size = 0.0042
		_tribute_boss_badge.outline_size = 11
		_tribute_boss_badge.modulate = Color("ffe066")
		_tribute_boss_badge.outline_modulate = Color("1f140a")
		_manager_root.add_child(_tribute_boss_badge)
	_tribute_boss_badge.position = Vector3(0.0, 1.92, 0.0)
	_tribute_boss_badge.visible = true
	_tribute_boss_badge.text = "★ %s" % mult_text
	var target := (desk_world + Vector3(1.58, 0.0, -1.08)) if desk_world != Vector3.ZERO else Vector3(2.8, 0.0, -5.8)
	if _tribute_boss_target_pos == Vector3.ZERO or _manager_root.position.distance_to(target) > 9.5:
		_manager_root.position = target
	_tribute_boss_target_pos = target
	_manager_root.rotation_degrees.y = -48.0


func set_hold_pinned_hover(hold: bool) -> void:
	_hold_pinned_hover = hold


func set_inspection_interval_scale(scale: float) -> void:
	_inspection_interval_scale = clampf(scale, 0.30, 2.0)


func micromanage_snapshot() -> Dictionary:
	return {
		"active": _visit_active and _micromanage_visit_active and not _visit_returning,
		"hovering": _visit_active and _micromanage_visit_active and not _visit_returning and _visit_waypoint_index >= _visit_waypoints.size(),
		"desk_index": _micromanage_desk_index,
		"lean_amount": snappedf(_micromanage_lean_amount, 0.01),
		"inspection_count": _micromanage_inspection_count,
		"hen_bound": _micromanage_hen != null and is_instance_valid(_micromanage_hen),
	}


func _process(delta: float) -> void:
	_update_manager_patrol(delta)
	_update_additional_manager_patrol(delta)
	_update_farmer_walk(delta)


func apply_manager_roster(roster: Array) -> void:
	var roster_ids: Array[StringName] = []
	for manager_value in roster:
		if manager_value is Dictionary:
			roster_ids.append(StringName(String((manager_value as Dictionary).get("id", ""))))
	if roster_ids == _visible_roster_ids:
		return
	_visible_roster_ids = roster_ids
	for record in _additional_managers:
		var old_root := record.get("root") as Node3D
		if old_root != null and is_instance_valid(old_root):
			old_root.queue_free()
	_additional_managers.clear()
	for index in range(1, roster.size()):
		var manager_value: Variant = roster[index]
		if manager_value is Dictionary:
			_additional_managers.append(_build_additional_manager(manager_value as Dictionary, index))


## Plays the farmer's collection/review entrance once. Repeated calls while the
## sequence is active are ignored, preventing overlapping tweens and signals.
func play_review() -> void:
	if _farmer_is_reviewing or _farmer_root == null:
		return
	_farmer_is_reviewing = true
	_farmer_phase = 0.0
	_farmer_root.position = FARMER_OFFSTAGE_POSITION
	_farmer_root.visible = true
	_face_local_point(_farmer_root, Vector3(9.55, 0.0, 5.35))
	if _farmer_tween != null and _farmer_tween.is_valid():
		_farmer_tween.kill()
	_farmer_tween = create_tween()
	_farmer_tween.set_speed_scale(_animation_speed_multiplier)
	_farmer_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_farmer_tween.tween_property(_farmer_root, "position", FARMER_REVIEW_POSITION, 1.35)
	_farmer_tween.tween_interval(FARMER_REVIEW_DURATION)
	_farmer_tween.tween_callback(_begin_farmer_exit)
	_farmer_tween.tween_property(_farmer_root, "position", FARMER_OFFSTAGE_POSITION, 1.2)
	_farmer_tween.tween_callback(_finish_review)


func set_animation_speed_multiplier(multiplier: float) -> void:
	_animation_speed_multiplier = clampf(multiplier, 0.5, 2.0)
	if _farmer_tween != null and _farmer_tween.is_valid():
		_farmer_tween.set_speed_scale(_animation_speed_multiplier)


## Projects the existing authoritative playbook onto one compact physical
## command surface. The station never files a plan or intervention itself.
func apply_command_station_state(state: Dictionary) -> void:
	var selected_plan := StringName(state.get("selected_plan_id", &""))
	var intervention := state.get("intervention", {}) as Dictionary
	var hero_file := state.get("hero_file", {}) as Dictionary
	var fingerprint := "%s|%s|%s|%s|%s" % [
		String(selected_plan),
		str(bool(intervention.get("used", false))),
		String(intervention.get("id", "")),
		str(bool(hero_file.get("active", false))),
		String(hero_file.get("label", "")),
	]
	if fingerprint == _command_station_fingerprint:
		return
	_command_station_fingerprint = fingerprint
	_command_station_state = state.duplicate(true)
	for plan_id: StringName in _command_station_plan_roots:
		var plan_root := _command_station_plan_roots[plan_id]
		if plan_root == null:
			continue
		plan_root.scale = Vector3.ONE * (1.16 if plan_id == selected_plan else 0.94)
		plan_root.set_meta("selected", plan_id == selected_plan)
	var used := bool(intervention.get("used", false))
	var selected_intervention := StringName(intervention.get("id", &""))
	for choice_id: StringName in _command_station_choice_roots:
		var choice_root := _command_station_choice_roots[choice_id]
		if choice_root == null:
			continue
		var choice_light := _command_station_choice_lights.get(choice_id) as MeshInstance3D
		if choice_light != null:
			var light_color: Color = COMMAND_STATION_CHOICE_COLORS.get(choice_id, Color.WHITE)
			if used and choice_id != selected_intervention:
				light_color = Color("4f5358")
			choice_light.material_override = _make_emissive_material(
				light_color,
				0.72 if not used or choice_id == selected_intervention else 0.08,
			)
		choice_root.set_meta("available", not used)
		choice_root.set_meta("selected", used and choice_id == selected_intervention)
	if _command_station_hero_file != null:
		_command_station_hero_file.visible = bool(hero_file.get("active", false))
		_command_station_hero_file.set_meta("hero_file", hero_file.duplicate(true))
	if _command_station_status_light != null:
		_command_station_status_light.material_override = _make_emissive_material(
			Color("6f7780") if used else Color("f2c75b"),
			0.18 if used else 0.82,
		)


## Plays one concise CALL -> FLOCK -> RESULT world sequence after the
## simulation has already accepted the intervention. It is visual only.
func play_manager_intervention(choice_id: StringName) -> void:
	var choice_root := _command_station_choice_roots.get(choice_id) as Node3D
	if choice_root == null or _command_station_status_beacon == null or _command_station_result_beacon == null:
		return
	if _command_station_tween != null and _command_station_tween.is_valid():
		_command_station_tween.kill()
	_command_station_serial += 1
	_command_station_root.set_meta("cause_effect_sequence", ["CALL", "FLOCK", "RESULT"])
	_command_station_root.set_meta("last_intervention_id", choice_id)
	_command_station_root.set_meta("sequence_serial", _command_station_serial)
	choice_root.scale = Vector3.ONE
	_command_station_status_beacon.scale = Vector3.ONE
	_command_station_result_beacon.scale = Vector3.ONE
	_command_station_tween = create_tween().bind_node(self)
	_command_station_tween.set_speed_scale(_animation_speed_multiplier)
	_command_station_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_command_station_tween.tween_property(choice_root, "scale", Vector3.ONE * 1.34, 0.12)
	_command_station_tween.tween_property(choice_root, "scale", Vector3.ONE, 0.16)
	_command_station_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_command_station_tween.tween_property(_command_station_status_beacon, "scale", Vector3.ONE * 1.42, 0.14)
	_command_station_tween.tween_property(_command_station_status_beacon, "scale", Vector3.ONE, 0.18)
	_command_station_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_command_station_tween.tween_property(_command_station_result_beacon, "scale", Vector3.ONE * 1.55, 0.16)
	_command_station_tween.tween_property(_command_station_result_beacon, "scale", Vector3.ONE, 0.24)


## Universal FILE/ACTION -> FLOCK -> RESULT presentation for every accepted
## route or Playbook action. It never files the action or changes simulation.
func play_core_loop_sequence(action_id: StringName, result_id: StringName = &"result") -> void:
	if _command_station_root == null or _command_station_status_beacon == null or _command_station_result_beacon == null:
		return
	if _command_station_tween != null and _command_station_tween.is_valid():
		_command_station_tween.kill()
	_command_station_serial += 1
	var source: Node3D = _command_station_hero_file
	if source == null or not source.visible:
		source = _command_station_choice_roots.get(&"ring_bell") as Node3D
	if source == null:
		return
	_command_station_root.set_meta("cause_effect_sequence", ["ACTION", "FLOCK", "RESULT"])
	_command_station_root.set_meta("last_action_id", action_id)
	_command_station_root.set_meta("last_result_id", result_id)
	_command_station_root.set_meta("sequence_serial", _command_station_serial)
	source.scale = Vector3.ONE
	_command_station_status_beacon.scale = Vector3.ONE
	_command_station_result_beacon.scale = Vector3.ONE
	_command_station_tween = create_tween().bind_node(self)
	_command_station_tween.set_speed_scale(_animation_speed_multiplier)
	_command_station_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_command_station_tween.tween_property(source, "scale", Vector3.ONE * 1.24, 0.10)
	_command_station_tween.tween_property(source, "scale", Vector3.ONE, 0.14)
	_command_station_tween.tween_property(_command_station_status_beacon, "scale", Vector3.ONE * 1.36, 0.12)
	_command_station_tween.tween_property(_command_station_status_beacon, "scale", Vector3.ONE, 0.16)
	_command_station_tween.set_trans(Tween.TRANS_BACK)
	_command_station_tween.tween_property(_command_station_result_beacon, "scale", Vector3.ONE * 1.48, 0.14)
	_command_station_tween.tween_property(_command_station_result_beacon, "scale", Vector3.ONE, 0.20)


func apply_consolidated_loop_state(state: Dictionary) -> void:
	if _command_station_root == null:
		return
	_command_station_root.set_meta("consolidated_game_loop", state.duplicate(true))
	_command_station_root.set_meta("canonical_loop", true)
	_command_station_root.set_meta("unified_cue", (state.get("unified_cue", {}) as Dictionary).duplicate(true))


func command_station_snapshot() -> Dictionary:
	return {
		"physical": _command_station_root != null,
		"position": COMMAND_STATION_POSITION,
		"choice_count": _command_station_choice_roots.size(),
		"plan_count": _command_station_plan_roots.size(),
		"selected_plan_id": String(_command_station_state.get("selected_plan_id", "")),
		"hero_file": (_command_station_state.get("hero_file", {}) as Dictionary).duplicate(true),
		"intervention": (_command_station_state.get("intervention", {}) as Dictionary).duplicate(true),
		"sequence": ["CALL", "FLOCK", "RESULT"],
		"sequence_serial": _command_station_serial,
		"last_intervention_id": String(
			_command_station_root.get_meta("last_intervention_id", &"")
			if _command_station_root != null else
			&""
		),
		"last_action_id": String(
			_command_station_root.get_meta("last_action_id", &"")
			if _command_station_root != null else
			&""
		),
		"canonical_loop": bool(
			_command_station_root.get_meta("canonical_loop", false)
			if _command_station_root != null else
			false
		),
		"adds_collision": false,
		"presentation_only": true,
	}


func animation_speed_multiplier() -> float:
	return _animation_speed_multiplier


func _build_command_station() -> void:
	_command_station_root = Node3D.new()
	_command_station_root.name = "ManagerCommandStation"
	_command_station_root.position = COMMAND_STATION_POSITION
	_command_station_root.set_meta("interaction_language", "ICON_FIRST")
	_command_station_root.set_meta("authority", false)
	_command_station_root.set_meta("adds_collision", false)
	add_child(_command_station_root)

	_add_box(_command_station_root, "CommandStationBase", Vector3(3.45, 0.72, 0.82), Vector3(0.0, 0.36, 0.0), Color("38434b"), 0.74, 0.08)
	_add_box(_command_station_root, "CommandStationTop", Vector3(3.72, 0.12, 1.02), Vector3(0.0, 0.78, 0.04), Color("7f6648"), 0.64)
	_add_box(_command_station_root, "CommandStationBackboard", Vector3(3.52, 1.26, 0.12), Vector3(0.0, 1.48, -0.38), Color("28343c"), 0.78, 0.04)
	_add_box(_command_station_root, "CommandStationBrassRail", Vector3(3.12, 0.06, 0.08), Vector3(0.0, 2.10, -0.29), Color("c79c4c"), 0.34, 0.62)
	var podium_trim := _spawn_trim_mesh("SculptedCommandPodiumTrimMesh")
	if podium_trim != null:
		podium_trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_command_station_root.add_child(podium_trim)

	var choice_ids: Array[StringName] = [&"ring_bell", &"coffee_run", &"emergency_review"]
	for index in choice_ids.size():
		var choice_id := choice_ids[index]
		var choice_root := Node3D.new()
		choice_root.name = "Intervention_%s" % String(choice_id)
		choice_root.position = Vector3(-1.08 + float(index) * 1.08, 0.91, 0.18)
		choice_root.set_meta("intervention_id", choice_id)
		choice_root.set_meta("semantic_shape", ["bell", "cup", "stamp"][index])
		_command_station_root.add_child(choice_root)
		_command_station_choice_roots[choice_id] = choice_root
		var choice_color: Color = COMMAND_STATION_CHOICE_COLORS[choice_id]
		var light := _add_cylinder(choice_root, "ChoiceLight", 0.14, 0.055, Vector3(0.0, 0.035, 0.20), choice_color, 0.36)
		light.material_override = _make_emissive_material(choice_color, 0.72)
		_command_station_choice_lights[choice_id] = light
		match choice_id:
			&"ring_bell":
				var bell := _add_sphere(choice_root, "BellDome", 0.20, Vector3(0.0, 0.18, 0.0), choice_color, 0.28, 0.64)
				bell.scale = Vector3(1.15, 0.72, 1.15)
				_add_cylinder(choice_root, "BellButton", 0.055, 0.10, Vector3(0.0, 0.37, 0.0), Color("ead27b"), 0.24)
			&"coffee_run":
				_add_cylinder(choice_root, "CoffeeCup", 0.16, 0.29, Vector3(0.0, 0.18, 0.0), Color("eee4d0"), 0.76)
				_add_box(choice_root, "CoffeeHandle", Vector3(0.13, 0.16, 0.08), Vector3(0.17, 0.19, 0.0), choice_color, 0.72)
				_add_sphere(choice_root, "CoffeeSteam", 0.045, Vector3(-0.04, 0.39, 0.0), Color("d9e5e3"), 0.92)
			&"emergency_review":
				_add_box(choice_root, "ReviewStamp", Vector3(0.30, 0.17, 0.23), Vector3(0.0, 0.19, 0.0), choice_color, 0.66)
				_add_box(choice_root, "ReviewHandle", Vector3(0.13, 0.22, 0.13), Vector3(0.0, 0.38, 0.0), Color("d7c49e"), 0.74)

	var plan_ids: Array[StringName] = [&"fast", &"safe", &"flock"]
	for index in plan_ids.size():
		var plan_id := plan_ids[index]
		var plan_root := Node3D.new()
		plan_root.name = "MorningPlan_%s" % String(plan_id)
		plan_root.position = Vector3(-0.84 + float(index) * 0.84, 1.49, -0.29)
		plan_root.set_meta("plan_id", plan_id)
		plan_root.set_meta("semantic_shape", ["chevron", "shield", "flock"][index])
		_command_station_root.add_child(plan_root)
		_command_station_plan_roots[plan_id] = plan_root
		var plan_color: Color = COMMAND_STATION_PLAN_COLORS[plan_id]
		_add_box(plan_root, "PlanCard", Vector3(0.58, 0.68, 0.045), Vector3.ZERO, Color("efe6d2"), 0.92)
		match plan_id:
			&"fast":
				var arrow := _add_box(plan_root, "FastChevron", Vector3(0.28, 0.09, 0.035), Vector3(0.0, 0.0, 0.05), plan_color, 0.58)
				arrow.rotation_degrees.z = -24.0
			&"safe":
				_add_box(plan_root, "SafeShield", Vector3(0.25, 0.29, 0.035), Vector3(0.0, 0.0, 0.05), plan_color, 0.58)
			&"flock":
				_add_sphere(plan_root, "FlockMarkLeft", 0.10, Vector3(-0.08, 0.0, 0.06), plan_color, 0.58)
				_add_sphere(plan_root, "FlockMarkRight", 0.10, Vector3(0.08, 0.0, 0.06), plan_color.lightened(0.12), 0.58)

	_command_station_status_beacon = Node3D.new()
	_command_station_status_beacon.name = "FlockEffectBeacon"
	_command_station_status_beacon.position = Vector3(-1.48, 2.18, -0.30)
	_command_station_root.add_child(_command_station_status_beacon)
	_command_station_status_light = _add_sphere(_command_station_status_beacon, "FlockEffectLight", 0.13, Vector3.ZERO, Color("f2c75b"), 0.26)
	_command_station_status_light.material_override = _make_emissive_material(Color("f2c75b"), 0.82)

	_command_station_result_beacon = Node3D.new()
	_command_station_result_beacon.name = "ResultBeacon"
	_command_station_result_beacon.position = Vector3(1.48, 2.18, -0.30)
	_command_station_root.add_child(_command_station_result_beacon)
	var result_light := _add_sphere(_command_station_result_beacon, "ResultLight", 0.13, Vector3.ZERO, Color("71c7a5"), 0.26)
	result_light.material_override = _make_emissive_material(Color("71c7a5"), 0.76)

	_command_station_hero_file = Node3D.new()
	_command_station_hero_file.name = "HeroFile"
	_command_station_hero_file.position = Vector3(0.0, 2.24, -0.21)
	_command_station_root.add_child(_command_station_hero_file)
	_add_box(_command_station_hero_file, "HeroFileCover", Vector3(0.48, 0.34, 0.055), Vector3.ZERO, Color("bf473f"), 0.70)
	var hero_seal := _add_cylinder(_command_station_hero_file, "HeroFileSeal", 0.075, 0.025, Vector3(0.12, 0.0, 0.05), Color("f2c75b"), 0.30)
	hero_seal.rotation_degrees.x = 90.0
	_command_station_hero_file.visible = false

	apply_command_station_state({
		"selected_plan_id": "",
		"hero_file": {"active": false},
		"intervention": {"used": false, "id": ""},
	})


## World-space camera target for the visible farmer review position.
func review_focus_point() -> Vector3:
	return to_global(FARMER_REVIEW_POSITION + Vector3(0.0, 1.45, 0.0))


## On-demand verification for the imported manager binding contract. Keeping
## this separate from _process means diagnostics never add frame-time work.
func model_binding_diagnostics() -> Dictionary:
	var visible_accessory_count := 0
	for accessory in _manager_accessory_nodes.values():
		if (accessory as Node3D).visible:
			visible_accessory_count += 1
	return {
		"accessory_nodes_cached": _manager_accessory_nodes.size(),
		"accessory_nodes_expected": MANAGER_ACCESSORIES.size(),
		"visible_accessory_count": visible_accessory_count,
		"visible_accessory_expected": MANAGER_VISIBLE_ACCESSORIES.size(),
		"comb_cached": _manager_comb != null,
		"comb_scale": _manager_comb.scale.x if _manager_comb != null else 0.0,
		"comb_attachment_error": _manager_comb_attachment_error(),
		"animation_player_cached": _manager_animation_player != null,
		"visible_shadow_casters": _visible_shadow_caster_count(_manager_model),
		"gate_built": _gate_hinge != null,
		"gate_open_amount": _gate_open_amount,
		"gait_pivots_cached": _manager_leg_left != null and _manager_leg_right != null,
	}


func _build_manager_gate() -> void:
	_gate_root = Node3D.new()
	_gate_root.name = "ManagerPerchGate"
	_gate_root.position = GATE_CENTER
	add_child(_gate_root)

	# Tailored deep executive wool carpet & inlaid brass border inside the enclosed Management Bullpen
	# (spans world x = -1.45..+7.50, z = -8.72..-5.88 so the Command Station & Perch share one room!)
	_add_box(_gate_root, "ExecutiveBullpenCarpet", Vector3(8.88, 0.016, 2.78), Vector3(-0.225, 0.008, -1.42), Color("2b3c4a"), 0.94)
	_add_box(_gate_root, "ExecutiveBullpenInlayF", Vector3(8.52, 0.008, 0.032), Vector3(-0.225, 0.018, -0.20), Color("b89149"), 0.42, 0.45)
	_add_box(_gate_root, "ExecutiveBullpenInlayB", Vector3(8.52, 0.008, 0.032), Vector3(-0.225, 0.018, -2.64), Color("b89149"), 0.42, 0.45)
	_add_box(_gate_root, "ExecutiveBullpenInlayW", Vector3(0.032, 0.008, 2.48), Vector3(-4.48, 0.018, -1.42), Color("b89149"), 0.42, 0.45)
	_add_box(_gate_root, "ExecutiveBullpenInlayE", Vector3(0.032, 0.008, 2.48), Vector3(4.03, 0.018, -1.42), Color("b89149"), 0.42, 0.45)

	# Hinged swinging gate door pivoted at the left gateway column (-0.48, 0.0, 0.0).
	_gate_hinge = Node3D.new()
	_gate_hinge.name = "ManagerPerchGateHinge"
	_gate_hinge.position = Vector3(-0.48, 0.0, 0.0)
	_gate_root.add_child(_gate_hinge)

	_gate_status_lamp = _add_sphere(_gate_root, "GateStatusLamp", 0.068, Vector3(0.58, 1.062, 0.0), Color("e5b94e"), 0.24, 0.20)
	_gate_status_lamp.material_override = _make_emissive_material(Color("e5b94e"), 0.62)

	# Engraved brass bullpen identity plate mounted on the front-west wainscot bay
	_add_box(_gate_root, "BullpenIdentityBacking", Vector3(1.18, 0.24, 0.024), Vector3(-2.64, 0.46, 0.092), Color("233038"), 0.54)
	EnvironmentalSignage.add_panel(
		_gate_root,
		"BullpenIdentity",
		"EXECUTIVE ROOST\nMANAGEMENT ONLY",
		Vector3(-2.64, 0.46, 0.106),
		Vector2(1.12, 0.19),
		Color("c89d4c"),
		Color("241b12"),
		Vector3.ZERO,
		14,
		0.0024,
		&"secondary",
		&"room",
	)

	var frame_mesh := _spawn_trim_mesh("SculptedGateFrameMesh")
	var leaf_mesh := _spawn_trim_mesh("SculptedGateLeafMesh")
	if frame_mesh != null and leaf_mesh != null:
		_gate_root.add_child(frame_mesh)
		_gate_hinge.add_child(leaf_mesh)
	else:
		if frame_mesh != null:
			frame_mesh.free()
		if leaf_mesh != null:
			leaf_mesh.free()
		_add_box(_gate_root, "GateThresholdPlate", Vector3(1.14, 0.024, 0.24), Vector3(0.0, 0.012, 0.0), Color("b89047"), 0.34, 0.56)
		_add_box(_gate_root, "PerchFenceLeftWall", Vector3(4.02, 0.78, 0.15), Vector3(-2.64, 0.39, 0.0), Color("364249"), 0.74)
		_add_box(_gate_root, "PerchFenceRightWall", Vector3(3.57, 0.78, 0.15), Vector3(2.42, 0.39, 0.0), Color("364249"), 0.74)
		_add_box(_gate_root, "PerchFenceWestReturn", Vector3(0.15, 0.78, 2.84), Vector3(-4.70, 0.39, -1.42), Color("364249"), 0.74)
		_add_box(_gate_root, "PerchFenceEastReturn", Vector3(0.15, 0.78, 2.84), Vector3(4.25, 0.39, -1.42), Color("364249"), 0.74)
		_add_box(_gate_hinge, "GateDoorPanel", Vector3(0.96, 0.74, 0.10), Vector3(0.48, 0.42, 0.0), Color("7a5a3d"), 0.56)

	for geom_node in _gate_root.find_children("*", "GeometryInstance3D", true, false):
		var geom := geom_node as GeometryInstance3D
		if geom != null:
			geom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_manager() -> void:
	_manager_root = Node3D.new()
	_manager_root.name = "RoosterManager"
	_manager_root.position = MANAGER_PATROL_LEFT
	add_child(_manager_root)

	_manager_model = ChickenModel.instantiate() as Node3D
	_manager_model.name = "ManagerModel"
	_manager_model.scale = Vector3.ONE * MANAGER_SCALE
	_manager_root.add_child(_manager_model)
	_cache_manager_model_bindings()
	_recolor_manager_feathers()
	_configure_manager_accessories()
	_build_rooster_plumage_and_vest()
	_build_manager_clipboard()
	_build_manager_bark_label()
	_apply_manager_shadow_budget(_manager_model)
	_cache_manager_animations()


func _cache_manager_model_bindings() -> void:
	_manager_accessory_nodes.clear()
	_manager_body_pivot = _manager_model.find_child("BodyPivot", true, false) as Node3D
	_manager_leg_left = _manager_model.find_child("LegLeftPivot", true, false) as Node3D
	_manager_leg_right = _manager_model.find_child("LegRightPivot", true, false) as Node3D
	if _manager_leg_left != null:
		_manager_leg_left_rest = _manager_leg_left.position
	if _manager_leg_right != null:
		_manager_leg_right_rest = _manager_leg_right.position
	_manager_tail_pivot = _manager_model.find_child("TailFeatherPivot", true, false) as Node3D
	if _manager_tail_pivot != null:
		_manager_tail_rest_rot = _manager_tail_pivot.rotation
	_manager_skeleton = _manager_model.find_child("Skeleton3D", true, false) as Skeleton3D
	if _manager_skeleton != null:
		_manager_wing_left_bone = _manager_skeleton.find_bone("wing_L")
		_manager_wing_right_bone = _manager_skeleton.find_bone("wing_R")
		_manager_wing_left_tip_bone = _manager_skeleton.find_bone("wing_L_tip")
		_manager_wing_right_tip_bone = _manager_skeleton.find_bone("wing_R_tip")
		_manager_head_bone = _manager_skeleton.find_bone("head")
	for descendant in _all_children(_manager_model):
		if descendant is AnimationPlayer and _manager_animation_player == null:
			_manager_animation_player = descendant as AnimationPlayer
		if descendant.name == &"Comb" and descendant is Node3D:
			_manager_comb = descendant as Node3D
		if descendant.name == &"LowerBeak" and descendant is Node3D:
			_manager_lower_beak = descendant as Node3D
			_manager_lower_beak_rest_basis = _manager_lower_beak.basis
		if descendant.name == &"Wattles" and descendant is MeshInstance3D:
			var wattle_mesh := descendant as MeshInstance3D
			var w_bounds := wattle_mesh.get_aabb()
			var w_anchor_local := Vector3(w_bounds.get_center().x, w_bounds.position.y + w_bounds.size.y, w_bounds.get_center().z)
			var w_anchor_parent := wattle_mesh.transform * w_anchor_local
			wattle_mesh.scale *= 1.42
			wattle_mesh.position += w_anchor_parent - wattle_mesh.transform * w_anchor_local
		var descendant_name := StringName(descendant.name)
		if descendant_name in MANAGER_ACCESSORIES and descendant is Node3D:
			_manager_accessory_nodes[descendant_name] = descendant as Node3D
	assert(
		_manager_accessory_nodes.size() == MANAGER_ACCESSORIES.size(),
		"Manager model accessory bindings are incomplete: found %d of %d"
			% [_manager_accessory_nodes.size(), MANAGER_ACCESSORIES.size()]
	)


func _ensure_trim_meshes_cached() -> void:
	if _trim_meshes_initialized:
		return
	_trim_meshes_initialized = true
	if _rooster_trim_scene == null and ResourceLoader.exists("res://assets/models/rooster_manager_trim.glb"):
		_rooster_trim_scene = load("res://assets/models/rooster_manager_trim.glb") as PackedScene
	if _rooster_trim_scene == null:
		return
	var kit := _rooster_trim_scene.instantiate() as Node3D
	if kit == null:
		return
	for mesh_name in [
		"RoosterSickleTailMesh",
		"RoosterHackleCapeMesh",
		"RoosterWaistcoatMesh",
		"RoosterClipboardMesh",
		"SculptedGateFrameMesh",
		"SculptedGateLeafMesh",
		"RoosterTarsalSpurMesh",
		"SculptedCommandPodiumTrimMesh",
		"SculptedFarmerHatMesh",
		"SculptedFarmerBodyMesh",
		"SculptedFarmerHeadMesh",
		"SculptedFarmerBootLegMesh",
	]:
		var inst := kit.find_child(mesh_name, true, false) as MeshInstance3D
		if inst != null and inst.mesh != null:
			_cached_trim_meshes[mesh_name] = inst.mesh
	kit.free()


func _spawn_trim_mesh(mesh_name: String) -> MeshInstance3D:
	_ensure_trim_meshes_cached()
	var mesh_res := _cached_trim_meshes.get(mesh_name) as Mesh
	if mesh_res == null:
		return null
	var inst := MeshInstance3D.new()
	inst.name = mesh_name
	inst.mesh = mesh_res
	return inst


func _build_rooster_plumage_and_vest() -> void:
	var sickle := _spawn_trim_mesh("RoosterSickleTailMesh")
	if sickle != null and _manager_tail_pivot != null:
		_manager_tail_pivot.add_child(sickle)

	# Bind the tailored 360-degree waistcoat and hackle cape directly to the animated `chest`
	# deform bone (matching Feather_Torso, BowTie, and AccessoryBadge_Nameplate) so breathing,
	# strutting, and leaning over employee shoulders never shear or clip through the garment!
	var chest_bone := _manager_skeleton.find_bone("chest") if _manager_skeleton != null else -1
	var torso_mount: Node3D = _manager_body_pivot
	var mount_local_xform := Transform3D.IDENTITY
	if _manager_skeleton != null and chest_bone >= 0:
		var chest_attach := BoneAttachment3D.new()
		chest_attach.name = "RoosterChestAttachment"
		chest_attach.bone_name = "chest"
		chest_attach.bone_idx = chest_bone
		_manager_skeleton.add_child(chest_attach)
		torso_mount = chest_attach
		mount_local_xform = _manager_skeleton.get_bone_global_rest(chest_bone).affine_inverse()

	var cape := _spawn_trim_mesh("RoosterHackleCapeMesh")
	if cape != null and torso_mount != null:
		cape.transform = mount_local_xform
		torso_mount.add_child(cape)
	var vest := _spawn_trim_mesh("RoosterWaistcoatMesh")
	if vest != null and torso_mount != null:
		vest.transform = mount_local_xform
		torso_mount.add_child(vest)

	# Sculpted rooster tarsal spurs on both legs.
	for leg_pair in [[_manager_leg_left, "L"], [_manager_leg_right, "R"]]:
		var leg_node := leg_pair[0] as Node3D
		if leg_node != null:
			var sculpted_spur := _spawn_trim_mesh("RoosterTarsalSpurMesh")
			if sculpted_spur != null:
				sculpted_spur.name = "RoosterSpur_%s" % String(leg_pair[1])
				sculpted_spur.position = Vector3(0.0, -0.09, -0.065)
				leg_node.add_child(sculpted_spur)
			else:
				var spur := _add_sphere(leg_node, "RoosterSpur_%s" % String(leg_pair[1]), 0.042, Vector3(0.0, -0.09, -0.085), Color("dfc282"), 0.42)
				spur.scale = Vector3(0.50, 0.50, 1.55)
				spur.rotation_degrees.x = 18.0


func _recolor_manager_feathers() -> void:
	if _rooster_sheen_material == null:
		_rooster_sheen_material = ShaderMaterial.new()
		_rooster_sheen_material.shader = PlushFeatherSheenShader
		_rooster_sheen_material.set_shader_parameter("sheen_color", Color(0.88, 0.84, 0.72, 1.0))
		_rooster_sheen_material.set_shader_parameter("rim_power", 2.55)
		_rooster_sheen_material.set_shader_parameter("rim_strength", 0.19)
		_rooster_sheen_material.set_shader_parameter("crown_strength", 0.042)
	var charcoal := _make_material(Color("28303b"), 0.88, 0.0)
	charcoal.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	charcoal.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	charcoal.rim_enabled = true
	charcoal.rim = 0.44
	charcoal.rim_tint = 0.48
	charcoal.next_pass = _rooster_sheen_material
	var face := _make_material(Color("846042"), 0.88)
	face.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	face.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	face.rim_enabled = true
	face.rim = 0.40
	face.next_pass = _rooster_sheen_material
	var wing := _make_material(Color("192b34"), 0.84, 0.0)
	wing.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	wing.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	wing.rim_enabled = true
	wing.rim = 0.46
	wing.next_pass = _rooster_sheen_material
	if _manager_root != null and _manager_root.find_child("RoosterContactShadow", false, false) == null:
		if _rooster_shadow_mesh == null:
			_rooster_shadow_mesh = QuadMesh.new()
			_rooster_shadow_mesh.size = Vector2(1.06, 1.06)
		if _rooster_shadow_material == null:
			_rooster_shadow_material = ShaderMaterial.new()
			_rooster_shadow_material.shader = ContactShadowShader
			_rooster_shadow_material.set_shader_parameter("shadow_color", Color(0.06, 0.045, 0.035, 0.38))
			_rooster_shadow_material.set_shader_parameter("softness", 0.76)
			_rooster_shadow_material.render_priority = -4
		var r_shadow := MeshInstance3D.new()
		r_shadow.name = "RoosterContactShadow"
		r_shadow.mesh = _rooster_shadow_mesh
		r_shadow.material_override = _rooster_shadow_material
		r_shadow.rotation_degrees.x = -90.0
		r_shadow.position = Vector3(0.0, 0.012, 0.0)
		r_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_manager_root.add_child(r_shadow)
	for descendant in _all_children(_manager_model):
		if descendant is not MeshInstance3D or not descendant.name.begins_with("Feather_"):
			continue
		var mesh_instance := descendant as MeshInstance3D
		for surface_index in mesh_instance.mesh.get_surface_count():
			var source_material := mesh_instance.mesh.surface_get_material(surface_index)
			var zone_name := source_material.resource_name if source_material != null else ""
			var replacement := charcoal
			if "Cream" in zone_name or "Belly" in zone_name or "Face" in zone_name:
				replacement = face
			elif "Wing" in zone_name or "Tail" in zone_name:
				replacement = wing
			mesh_instance.set_surface_override_material(surface_index, replacement)


func _configure_manager_accessories() -> void:
	for accessory_name in MANAGER_ACCESSORIES:
		var accessory := _manager_accessory_nodes.get(accessory_name) as Node3D
		if accessory != null:
			accessory.visible = accessory_name in MANAGER_VISIBLE_ACCESSORIES
	var executive_navy := _make_material(Color("1d3654"), 0.44)
	for target_name in MANAGER_VISIBLE_ACCESSORIES:
		var target := _manager_accessory_nodes.get(target_name) as Node3D
		if target == null:
			continue
		for descendant in _all_children(target):
			if descendant is not MeshInstance3D:
				continue
			var mesh_instance := descendant as MeshInstance3D
			for surface_index in mesh_instance.mesh.get_surface_count():
				var source_material := mesh_instance.mesh.surface_get_material(surface_index)
				var material_name := source_material.resource_name if source_material != null else ""
				if "Corporate_Navy" in material_name or "Accessory_Cloth" in material_name:
					mesh_instance.set_surface_override_material(surface_index, executive_navy)
			if target_name == &"AccessoryBadge_Nameplate":
				# Seat the brass nameplate flush & angled along the curved right breast of the navy waistcoat!
				var b_center := mesh_instance.get_aabb().get_center()
				var rot_b := Basis(Vector3.UP, deg_to_rad(22.0))
				mesh_instance.basis = rot_b * mesh_instance.basis
				mesh_instance.position += (b_center - rot_b * b_center) + Vector3(-0.008, 0.0, -0.088)
	_scale_manager_comb_from_crown()


func _scale_manager_comb_from_crown() -> void:
	## Imported rigid face pieces keep their mesh vertices in armature space, so
	## scaling the Comb node around its object origin also scales its distance
	## from the head. Preserve the lower-center crown contact point while making
	## the rooster's comb larger, keeping it seated through idle and walk poses.
	if _manager_comb is not MeshInstance3D:
		return
	var comb_mesh := _manager_comb as MeshInstance3D
	var bounds := comb_mesh.get_aabb()
	_manager_comb_crown_anchor_local = Vector3(
		bounds.get_center().x,
		bounds.position.y,
		bounds.get_center().z,
	)
	_manager_comb_crown_anchor_parent = (
		_manager_comb.transform * _manager_comb_crown_anchor_local
	)
	_manager_comb.scale *= MANAGER_COMB_SCALE
	var scaled_anchor_parent := (
		_manager_comb.transform * _manager_comb_crown_anchor_local
	)
	_manager_comb.position += _manager_comb_crown_anchor_parent - scaled_anchor_parent


func _manager_comb_attachment_error() -> float:
	if _manager_comb == null:
		return INF
	return (
		(_manager_comb.transform * _manager_comb_crown_anchor_local)
		.distance_to(_manager_comb_crown_anchor_parent)
	)


func _cache_manager_animations() -> void:
	if _manager_animation_player == null:
		return
	_manager_animation_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_manager_animation_player.playback_default_blend_time = 0.16
	for available_name in _manager_animation_player.get_animation_list():
		for requested_name in [ANIMATION_IDLE, ANIMATION_WALK]:
			if String(available_name).ends_with(String(requested_name)):
				_manager_animation_names[requested_name] = available_name
	_play_manager_animation(ANIMATION_IDLE)


func _play_manager_animation(requested_name: StringName) -> void:
	if _manager_animation_player == null or not _manager_animation_names.has(requested_name):
		return
	if _active_manager_animation == requested_name and _manager_animation_player.is_playing():
		return
	_active_manager_animation = requested_name
	_manager_animation_player.play(_manager_animation_names[requested_name])


func _release_micromanaged_hen() -> void:
	if _micromanage_hen != null and is_instance_valid(_micromanage_hen):
		if _micromanage_hen.has_method("set_micromanaged_by_rooster"):
			_micromanage_hen.call("set_micromanaged_by_rooster", false)
	_micromanage_hen = null


func dispatch_rooster_visit(target_world: Vector3, hold_seconds: float = 1.35) -> void:
	if _manager_root == null or not is_inside_tree():
		return
	_release_micromanaged_hen()
	_micromanage_visit_active = false
	_micromanage_desk_index = -1
	var local_target := to_local(target_world)
	local_target.y = 0.0
	_visit_target = local_target
	_visit_hold_remaining = maxf(0.45, hold_seconds)
	_visit_waypoints.clear()
	if _manager_root.position.z < GATE_CENTER.z - 0.05:
		_visit_waypoints.append(GATE_INSIDE_WAYPOINT)
		_visit_waypoints.append(GATE_OUTSIDE_WAYPOINT)
	elif _manager_root.position.z < GATE_OUTSIDE_WAYPOINT.z:
		_visit_waypoints.append(GATE_OUTSIDE_WAYPOINT)
	_visit_waypoints.append(local_target)
	_visit_waypoint_index = 0
	_visit_active = true
	_visit_returning = false


func dispatch_micromanage_round(preferred_desk_index: int = -1) -> bool:
	if _manager_root == null or not is_inside_tree():
		return false
	var target_info := _select_micromanage_target(preferred_desk_index)
	if target_info.is_empty():
		return false
	_release_micromanaged_hen()
	_micromanage_desk_index = int(target_info["desk_index"])
	_micromanage_desk_pos = target_info["desk_pos"] as Vector3
	_micromanage_hen = target_info.get("hen") as Node3D
	_micromanage_look_local = _micromanage_desk_pos + MONITOR_LOOK_OFFSET
	var stand_spot := _micromanage_desk_pos + SHOULDER_STAND_OFFSET
	_visit_target = stand_spot
	_visit_hold_remaining = MICROMANAGE_HOLD_SECONDS
	_micromanage_hover_elapsed = 0.0
	_micromanage_barked = false
	_micromanage_visit_active = true
	_micromanage_inspection_count += 1
	_visit_waypoints.clear()
	if _manager_root.position.z < GATE_CENTER.z - 0.05:
		_visit_waypoints.append(GATE_INSIDE_WAYPOINT)
		_visit_waypoints.append(GATE_OUTSIDE_WAYPOINT)
	elif _manager_root.position.z < GATE_OUTSIDE_WAYPOINT.z:
		_visit_waypoints.append(GATE_OUTSIDE_WAYPOINT)
	for wp in _build_corridor_waypoints_to_shoulder(_micromanage_desk_pos, stand_spot):
		_visit_waypoints.append(wp)
	_visit_waypoint_index = 0
	_visit_active = true
	_visit_returning = false
	return true


func _select_micromanage_target(preferred_desk_index: int = -1) -> Dictionary:
	if preferred_desk_index >= 0 and preferred_desk_index < _desk_positions_by_index.size():
		var matched_hen: Node3D = null
		for view_val in _worker_views.values():
			var candidate := view_val as Node3D
			if candidate != null and is_instance_valid(candidate) and int(candidate.get("desk_index")) == preferred_desk_index:
				matched_hen = candidate
				break
		return {
			"desk_index": preferred_desk_index,
			"desk_pos": _desk_positions_by_index[preferred_desk_index],
			"hen": matched_hen,
		}

	if not _worker_views.is_empty():
		var working_seated: Array[Dictionary] = []
		var any_seated: Array[Dictionary] = []
		var worker_keys := _worker_views.keys()
		worker_keys.sort()
		for w_key in worker_keys:
			var hen := _worker_views.get(w_key) as Node3D
			if hen == null or not is_instance_valid(hen) or not hen.is_visible_in_tree():
				continue
			if not hen.has_method("is_seated_at_workstation") or not bool(hen.call("is_seated_at_workstation")):
				continue
			var d_idx := int(hen.get("desk_index"))
			if d_idx < 0 or d_idx >= _desk_positions_by_index.size():
				continue
			var entry := {
				"desk_index": d_idx,
				"desk_pos": _desk_positions_by_index[d_idx],
				"hen": hen,
			}
			any_seated.append(entry)
			if int(hen.get("_work_state")) == 1:
				working_seated.append(entry)
		var pool := working_seated if not working_seated.is_empty() else any_seated
		if not pool.is_empty():
			var chosen := pool[_auto_inspection_slot % pool.size()]
			_auto_inspection_slot += 1
			return chosen
		return {}

	# Standalone fallback (e.g. unit/smoke scene with no bound worker dictionary)
	var fallback_idx := _auto_inspection_slot % 4
	_auto_inspection_slot += 1
	return {
		"desk_index": fallback_idx,
		"desk_pos": _desk_positions_by_index[fallback_idx],
		"hen": null,
	}


func _build_corridor_waypoints_to_shoulder(desk_pos: Vector3, stand_spot: Vector3) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	if desk_pos.z < 0.0:
		# Row 0: glide along clear North Corridor behind Row 0 chairs, then step behind shoulder
		pts.append(Vector3(stand_spot.x, 0.0, -5.16))
		pts.append(stand_spot)
	else:
		# Row 1: take clear North-South Aisle down to Middle Cross-Corridor behind Row 1 chairs
		var aisle_x := -3.05 if desk_pos.x < -2.5 else 3.05
		pts.append(Vector3(aisle_x, 0.0, -5.16))
		pts.append(Vector3(aisle_x, 0.0, 0.72))
		pts.append(Vector3(stand_spot.x, 0.0, 0.72))
		pts.append(stand_spot)
	return pts


func _begin_return_through_gate() -> void:
	_release_micromanaged_hen()
	_visit_returning = true
	var return_pts: Array[Vector3] = []
	if _micromanage_visit_active:
		if _micromanage_desk_pos.z >= 0.0:
			var aisle_x := -3.05 if _micromanage_desk_pos.x < -2.5 else 3.05
			return_pts.append(Vector3(_manager_root.position.x, 0.0, 0.72))
			return_pts.append(Vector3(aisle_x, 0.0, 0.72))
			return_pts.append(Vector3(aisle_x, 0.0, -5.16))
		else:
			return_pts.append(Vector3(_manager_root.position.x, 0.0, -5.16))
	return_pts.append(GATE_OUTSIDE_WAYPOINT)
	return_pts.append(GATE_INSIDE_WAYPOINT)
	return_pts.append(MANAGER_PATROL_LEFT)
	_visit_waypoints = return_pts
	_visit_waypoint_index = 0


func _update_gate_swing(delta: float) -> void:
	if _gate_hinge == null or _manager_root == null:
		return
	var near_gate := Vector2(_manager_root.position.x - GATE_CENTER.x, _manager_root.position.z - GATE_CENTER.z).length() <= 1.25
	var outside_perch := _manager_root.position.z > GATE_CENTER.z - 0.12
	# Keep the executive bullpen gate latched shut during ordinary indoor pacing;
	# only unlatch and swing open when the Rooster Manager actually visits the floor!
	var should_open := _visit_active and (near_gate or outside_perch or _visit_waypoint_index <= 1)
	_gate_open_amount = move_toward(_gate_open_amount, 1.0 if should_open else 0.0, delta * 4.2 * _animation_speed_multiplier)
	var smooth_open := _gate_open_amount * _gate_open_amount * (3.0 - 2.0 * _gate_open_amount)
	var target_deg := lerpf(0.0, -88.0, smooth_open)
	var dt := minf(delta * _animation_speed_multiplier, 0.05)
	_gate_swing_velocity += ((target_deg - _gate_swing_angle) * 145.0 - _gate_swing_velocity * 14.5) * dt
	_gate_swing_angle = clampf(_gate_swing_angle + _gate_swing_velocity * dt, -104.0, 0.0)
	if _gate_open_amount <= 0.001 and absf(_gate_swing_angle) < 0.35:
		_gate_swing_angle = 0.0
		_gate_swing_velocity = 0.0
	_gate_hinge.rotation_degrees.y = _gate_swing_angle
	if _gate_status_lamp != null:
		var lamp_col := Color("69df9e") if _gate_open_amount > 0.25 else Color("e5b94e")
		_gate_status_lamp.material_override = _make_emissive_material(lamp_col, 0.85 if _gate_open_amount > 0.25 else 0.55)


func _apply_manager_gait(delta: float, speed_ratio: float, rallying: bool, micromanaging: bool = false) -> void:
	if _manager_pose_override_applied and _manager_skeleton != null:
		if _manager_head_bone >= 0:
			_manager_skeleton.set_bone_pose_rotation(_manager_head_bone, _manager_head_base_quat)
		if _manager_wing_left_bone >= 0:
			_manager_skeleton.set_bone_pose_rotation(_manager_wing_left_bone, _manager_wing_l_base_quat)
		if _manager_wing_right_bone >= 0:
			_manager_skeleton.set_bone_pose_rotation(_manager_wing_right_bone, _manager_wing_r_base_quat)
		if _manager_wing_left_tip_bone >= 0:
			_manager_skeleton.set_bone_pose_rotation(_manager_wing_left_tip_bone, _manager_wing_l_tip_base_quat)
		if _manager_wing_right_tip_bone >= 0:
			_manager_skeleton.set_bone_pose_rotation(_manager_wing_right_tip_bone, _manager_wing_r_tip_base_quat)
		_manager_pose_override_applied = false
	if _manager_animation_player != null:
		_manager_animation_player.advance(delta * _animation_speed_multiplier * (1.25 if speed_ratio > 0.05 else 1.0))
	if _manager_skeleton != null:
		if _manager_head_bone >= 0:
			_manager_head_base_quat = _manager_skeleton.get_bone_pose_rotation(_manager_head_bone)
		if _manager_wing_left_bone >= 0:
			_manager_wing_l_base_quat = _manager_skeleton.get_bone_pose_rotation(_manager_wing_left_bone)
		if _manager_wing_right_bone >= 0:
			_manager_wing_r_base_quat = _manager_skeleton.get_bone_pose_rotation(_manager_wing_right_bone)
		if _manager_wing_left_tip_bone >= 0:
			_manager_wing_l_tip_base_quat = _manager_skeleton.get_bone_pose_rotation(_manager_wing_left_tip_bone)
		if _manager_wing_right_tip_bone >= 0:
			_manager_wing_r_tip_base_quat = _manager_skeleton.get_bone_pose_rotation(_manager_wing_right_tip_bone)
		_manager_pose_override_applied = true
	_manager_walk_blend = move_toward(_manager_walk_blend, clampf(speed_ratio, 0.0, 1.35), delta * 7.5)
	if _manager_walk_blend > 0.01:
		_manager_gait_phase += delta * (8.6 + _manager_walk_blend * 2.8) * _animation_speed_multiplier
	else:
		_manager_gait_phase += delta * 2.2 * _animation_speed_multiplier

	var t_hover := _micromanage_hover_elapsed
	var lean_goal := 0.0
	if micromanaging:
		# Beats 1-2 (0..3.05s): loom deeply over the chicken's shoulder; Beat 3 (3.05..4.2s): draw up for judgmental nod
		lean_goal = 1.0 if t_hover < 3.05 else 0.24
	_micromanage_lean_amount = move_toward(_micromanage_lean_amount, lean_goal, delta * 4.8 * _animation_speed_multiplier)
	var lean := _micromanage_lean_amount
	var pointing_beat := smoothstep(1.35, 1.65, t_hover) * (1.0 - smoothstep(2.85, 3.15, t_hover)) if micromanaging else 0.0
	var judgment_beat := smoothstep(3.05, 3.28, t_hover) if micromanaging else 0.0

	var walk_amt := minf(1.0, _manager_walk_blend)
	var idle_amt := 1.0 - walk_amt
	var stride := sin(_manager_gait_phase) * walk_amt
	var left_lift := maxf(0.0, cos(_manager_gait_phase)) * walk_amt
	var right_lift := maxf(0.0, -cos(_manager_gait_phase)) * walk_amt
	var clipboard_check := (
		smoothstep(0.42, 0.86, sin(_manager_gait_phase * 0.72)) * idle_amt
		if (not rallying and not micromanaging) else 0.0
	)
	if _manager_leg_left != null:
		_manager_leg_left.rotation.x = stride * 0.82
		_manager_leg_left.position = _manager_leg_left_rest + Vector3(0.0, left_lift * 0.088, left_lift * 0.042)
	if _manager_leg_right != null:
		_manager_leg_right.rotation.x = -stride * 0.82
		_manager_leg_right.position = _manager_leg_right_rest + Vector3(0.0, right_lift * 0.088, right_lift * 0.042)
	if _manager_body_pivot != null:
		var double_beat := sin(_manager_gait_phase * 2.0) * walk_amt
		var rally_bounce := absf(sin(_manager_gait_phase * 3.2)) * 0.055 if rallying else 0.0
		var idle_poise := sin(_manager_gait_phase * 0.85) * 0.012 * idle_amt * (1.0 - lean)
		_manager_body_pivot.position = Vector3(
			-0.025 * lean,
			absf(stride) * 0.072 + rally_bounce + idle_poise - 0.028 * lean,
			double_beat * 0.036 + 0.115 * lean,
		)
		_manager_body_pivot.rotation = Vector3(
			-0.055 + double_beat * 0.080 + (0.07 if rallying else -clipboard_check * 0.045) + 0.24 * lean - 0.06 * judgment_beat,
			stride * 0.045 + sin(_manager_gait_phase * 0.55) * 0.06 * idle_amt * (1.0 - lean),
			stride * 0.074 - 0.04 * lean,
		)
	if _manager_skeleton != null and _manager_head_bone >= 0:
		var head_rot := Vector3.ZERO
		if micromanaging:
			if judgment_beat > 0.05:
				# Beat 3: two slow, skeptical executive nods while noting performance
				var nod_wave := sin((t_hover - 3.05) * TAU * 1.85)
				head_rot = Vector3(0.10 + nod_wave * 0.18 * judgment_beat, -0.06, 0.11 * judgment_beat)
			else:
				# Beats 1-2: crane down over chicken's shoulder & dart gaze between monitor, keyboard, and clipboard
				var screen_scan := sin(t_hover * 4.2) * 0.19
				var clip_glance := maxf(0.0, sin(t_hover * 2.8 - 0.6)) * 0.12
				head_rot = Vector3(
					0.28 * lean + clip_glance,
					screen_scan - clip_glance * 0.85,
					-0.09 * lean + sin(t_hover * 3.1) * 0.05,
				)
		elif rallying:
			head_rot = Vector3(-0.10 + sin(_manager_gait_phase * 6.4) * 0.12, sin(_manager_gait_phase * 3.2) * 0.20, 0.0)
		elif walk_amt > 0.15:
			# Proud avian strut head-thrust on each footfall
			head_rot = Vector3(cos(_manager_gait_phase * 2.0) * 0.085 * walk_amt, -stride * 0.06, 0.0)
		else:
			# Executive survey across the flock + glancing down at clipboard figures
			head_rot = Vector3(
				clipboard_check * 0.18 - 0.03,
				sin(_manager_gait_phase * 0.82) * 0.28 * (1.0 - clipboard_check * 0.65),
				cos(_manager_gait_phase * 0.54) * 0.075,
			)
		_manager_skeleton.set_bone_pose_rotation(
			_manager_head_bone,
			_manager_skeleton.get_bone_pose_rotation(_manager_head_bone) * Quaternion.from_euler(head_rot),
		)
	if _manager_lower_beak != null:
		var mgr_jaw := 0.0
		if _animation_speed_multiplier > 0.01:
			if micromanaging and pointing_beat > 0.05:
				mgr_jaw = pointing_beat * (0.08 + absf(sin(t_hover * 21.0)) * 0.24)
			elif rallying:
				mgr_jaw = 0.12 + absf(sin(_manager_gait_phase * 18.0)) * 0.28
			elif clipboard_check > 0.05:
				mgr_jaw = clipboard_check * absf(sin(_manager_gait_phase * 11.0)) * 0.14
		_manager_lower_beak.basis = _manager_lower_beak_rest_basis * Basis(Vector3.RIGHT, mgr_jaw) if mgr_jaw > 0.001 else _manager_lower_beak_rest_basis
	if _manager_tail_pivot != null:
		var tail_flare := (0.14 * lean + 0.10 * judgment_beat) if micromanaging else (0.12 if rallying else clipboard_check * 0.06)
		_manager_tail_pivot.rotation = _manager_tail_rest_rot + Vector3(
			sin(_manager_gait_phase * 2.0) * 0.085 * maxf(0.25, walk_amt) + tail_flare,
			stride * 0.15,
			-stride * 0.08,
		)
	if _manager_clipboard_node != null:
		var clip_lift := maxf(clipboard_check, lean * 0.92 + pointing_beat * 0.35)
		var scribble := sin(t_hover * 24.0) * 4.5 * pointing_beat
		_manager_clipboard_node.position = _manager_clipboard_rest_pos + Vector3(
			clip_lift * 0.07,
			clip_lift * 0.13,
			clip_lift * 0.08,
		)
		_manager_clipboard_node.rotation_degrees = _manager_clipboard_rest_rot + Vector3(
			(-16.0 * absf(sin(_manager_gait_phase * 3.2))) if rallying else (stride * 5.0 - clip_lift * 22.0 + scribble),
			clip_lift * 15.0,
			(-10.0 * sin(_manager_gait_phase * 3.2)) if rallying else (clip_lift * 8.0 + scribble * 0.6),
		)
	if _manager_skeleton != null:
		if micromanaging and (lean > 0.05 or pointing_beat > 0.05):
			# Left wing cradles the raised clipboard; right wing points sharply over her shoulder at the screen!
			if _manager_wing_left_bone >= 0:
				var l_cradle := Quaternion.from_euler(Vector3(0.14 * lean, 0.08 * lean, 0.28 * lean))
				_manager_skeleton.set_bone_pose_rotation(_manager_wing_left_bone, _manager_skeleton.get_bone_pose_rotation(_manager_wing_left_bone) * l_cradle)
			if _manager_wing_right_bone >= 0:
				var jab := absf(sin(t_hover * 8.5)) * pointing_beat
				var r_point := Quaternion.from_euler(Vector3(-0.46 * pointing_beat - 0.18 * jab, -0.16 * pointing_beat, -0.12 * lean - 0.56 * pointing_beat - 0.18 * jab))
				_manager_skeleton.set_bone_pose_rotation(_manager_wing_right_bone, _manager_skeleton.get_bone_pose_rotation(_manager_wing_right_bone) * r_point)
			if _manager_wing_right_tip_bone >= 0 and pointing_beat > 0.02:
				var r_tip := Quaternion.from_euler(Vector3(-0.22 * pointing_beat, 0.0, -0.34 * pointing_beat))
				_manager_skeleton.set_bone_pose_rotation(_manager_wing_right_tip_bone, _manager_skeleton.get_bone_pose_rotation(_manager_wing_right_tip_bone) * r_tip)
		elif rallying or clipboard_check > 0.05:
			var flap := (0.25 + 0.52 * absf(sin(_manager_gait_phase * 3.4))) if rallying else (clipboard_check * 0.24)
			for bone_pair in [[_manager_wing_left_bone, 1.0], [_manager_wing_right_bone, -1.0]]:
				var b_idx := int(bone_pair[0])
				var b_side := float(bone_pair[1])
				if b_idx >= 0:
					var wing_amt := flap if rallying or b_side > 0.0 else flap * 0.35
					_manager_skeleton.set_bone_pose_rotation(
						b_idx,
						_manager_skeleton.get_bone_pose_rotation(b_idx) * Quaternion(Vector3.BACK, b_side * wing_amt),
					)
			for tip_pair in [[_manager_wing_left_tip_bone, 1.0], [_manager_wing_right_tip_bone, -1.0]]:
				var t_idx := int(tip_pair[0])
				var t_side := float(tip_pair[1])
				if t_idx >= 0:
					var tip_amt := (flap * 0.58) if rallying or t_side > 0.0 else (flap * 0.20)
					_manager_skeleton.set_bone_pose_rotation(
						t_idx,
						_manager_skeleton.get_bone_pose_rotation(t_idx) * Quaternion(Vector3.BACK, t_side * tip_amt),
					)


func _update_manager_patrol(delta: float) -> void:
	if _manager_root == null:
		return
	if _tribute_boss_mode:
		var diff := _tribute_boss_target_pos - _manager_root.position
		diff.y = 0.0
		var dist := diff.length()
		if dist > 0.04:
			var step_len := minf(dist, maxf(11.5, dist * 9.0) * delta)
			_manager_root.position += diff.normalized() * step_len
			_apply_manager_gait(delta, 0.85, false, true)
		else:
			_manager_root.position = _tribute_boss_target_pos
			_manager_root.rotation_degrees.y = -48.0
			_apply_manager_gait(delta, 0.0, false, true)
		return
	_update_gate_swing(delta)
	if _visit_active:
		if _visit_waypoint_index < _visit_waypoints.size():
			var goal := _visit_waypoints[_visit_waypoint_index]
			var visit_offset := goal - _manager_root.position
			visit_offset.y = 0.0
			var step_speed := (3.15 if _micromanage_visit_active else 3.85) * _animation_speed_multiplier
			if visit_offset.length() <= 0.12:
				_manager_root.position = goal
				_visit_waypoint_index += 1
			else:
				var visit_dir := visit_offset.normalized()
				_manager_root.position += visit_dir * minf(step_speed * delta, visit_offset.length())
				_manager_root.rotation.y = lerp_angle(
					_manager_root.rotation.y,
					atan2(visit_dir.x, visit_dir.z),
					minf(1.0, delta * 12.0),
				)
				_play_manager_animation(ANIMATION_WALK)
				_apply_manager_gait(delta, 1.15 if _micromanage_visit_active else 1.25, false, false)
				return
		if _visit_returning:
			_visit_active = false
			_visit_returning = false
			_micromanage_visit_active = false
			_micromanage_desk_index = -1
			_visit_waypoints.clear()
			_manager_target = MANAGER_PATROL_RIGHT
			_manager_pause_remaining = 0.6
			_play_manager_animation(ANIMATION_IDLE)
			_apply_manager_gait(delta, 0.0, false, false)
			return
		if _micromanage_visit_active:
			var look_vec := _micromanage_look_local - _manager_root.position
			look_vec.y = 0.0
			if look_vec.length_squared() > 0.0001:
				_manager_root.rotation.y = lerp_angle(
					_manager_root.rotation.y,
					atan2(look_vec.x, look_vec.z),
					minf(1.0, delta * 10.0),
				)
			if _micromanage_hen != null and is_instance_valid(_micromanage_hen):
				if _micromanage_hen.has_method("is_seated_at_workstation") and not bool(_micromanage_hen.call("is_seated_at_workstation")):
					# Employee left for break or feed party mid-hover; wrap up immediately!
					_begin_return_through_gate()
					return
				if _micromanage_hen.has_method("set_micromanaged_by_rooster"):
					_micromanage_hen.call("set_micromanaged_by_rooster", true, _manager_root.global_position + Vector3(0.0, 1.55, 0.0))
			_micromanage_hover_elapsed += delta * _animation_speed_multiplier
			if _hold_pinned_hover and _pinned_micromanage_desk == _micromanage_desk_index:
				_micromanage_hover_elapsed = fmod(_micromanage_hover_elapsed, 5.4)
			if not _micromanage_barked and _micromanage_hover_elapsed >= 1.15:
				_micromanage_barked = true
				var bark_line := ROOSTER_MICROMANAGE_BARKS[posmod(_micromanage_inspection_count - 1, ROOSTER_MICROMANAGE_BARKS.size())]
				_show_manager_bark(bark_line)
			_play_manager_animation(ANIMATION_IDLE)
			_apply_manager_gait(delta, 0.0, false, true)
		else:
			_play_manager_animation(ANIMATION_IDLE)
			_apply_manager_gait(delta, 0.0, true, false)
		if not (_hold_pinned_hover and _micromanage_visit_active and _pinned_micromanage_desk == _micromanage_desk_index):
			_visit_hold_remaining -= delta * _animation_speed_multiplier
			if _visit_hold_remaining <= 0.0:
				_begin_return_through_gate()
		return

	_auto_inspection_timer -= delta * _animation_speed_multiplier
	if _auto_inspection_timer <= 0.0:
		if dispatch_micromanage_round(_pinned_micromanage_desk):
			_auto_inspection_timer = AUTO_INSPECTION_INTERVAL * _inspection_interval_scale
			return
		_auto_inspection_timer = 2.0

	if _manager_pause_remaining > 0.0:
		_manager_pause_remaining = maxf(0.0, _manager_pause_remaining - delta)
		_manager_root.rotation.y = lerp_angle(_manager_root.rotation.y, 0.0, minf(1.0, delta * 6.0))
		_play_manager_animation(ANIMATION_IDLE)
		_apply_manager_gait(delta, 0.0, false)
		return

	var offset := _manager_target - _manager_root.position
	offset.y = 0.0
	if offset.length() <= 0.04:
		_manager_root.position = _manager_target
		_manager_target = MANAGER_PATROL_LEFT if _manager_target == MANAGER_PATROL_RIGHT else MANAGER_PATROL_RIGHT
		_manager_pause_remaining = MANAGER_PAUSE_SECONDS
		_play_manager_animation(ANIMATION_IDLE)
		_apply_manager_gait(delta, 0.0, false)
		return

	var direction := offset.normalized()
	_manager_root.position += direction * minf(MANAGER_SPEED * _animation_speed_multiplier * delta, offset.length())
	_manager_root.rotation.y = lerp_angle(
		_manager_root.rotation.y,
		atan2(direction.x, direction.z),
		minf(1.0, delta * 9.0)
	)
	_play_manager_animation(ANIMATION_WALK)
	_apply_manager_gait(delta, 1.0, false)


func _build_additional_manager(manager: Dictionary, index: int) -> Dictionary:
	# Keep all recruited managers inside the enclosed Executive Bullpen (-1.45..+7.50, -8.72..-5.88)
	var route_z := -6.96 if index >= 2 else -6.48
	var route_column := index % 2
	var left := Vector3(-0.85 + route_column * 5.35, 0.0, route_z)
	var right := left + Vector3(1.45, 0.0, 0.0)
	var root := Node3D.new()
	root.name = "RoosterManager_%s" % String(manager.get("id", index))
	root.position = left
	add_child(root)
	var model := ChickenModel.instantiate() as Node3D
	model.name = "ManagerModel"
	model.scale = Vector3.ONE * (MANAGER_SCALE - 0.03 + 0.02 * float(index % 2))
	root.add_child(model)
	var accessory_name := StringName(String(manager.get("accessory", "BowTie")))
	var player: AnimationPlayer = null
	var animation_names: Dictionary[StringName, StringName] = {}
	for descendant in _all_children(model):
		if descendant is AnimationPlayer and player == null:
			player = descendant as AnimationPlayer
		var descendant_name := StringName(descendant.name)
		if descendant_name in MANAGER_ACCESSORIES and descendant is Node3D:
			(descendant as Node3D).visible = descendant_name in [accessory_name, &"AccessoryBadge_Nameplate"]
		if descendant.name == &"Comb" and descendant is MeshInstance3D:
			_scale_comb_from_crown(descendant as MeshInstance3D)
	_recolor_manager_model(model, Color(String(manager.get("color", "343941"))))
	_apply_manager_shadow_budget(model)
	if player != null:
		player.playback_default_blend_time = 0.16
		for available_name in player.get_animation_list():
			for requested_name in [ANIMATION_IDLE, ANIMATION_WALK]:
				if String(available_name).ends_with(String(requested_name)):
					animation_names[requested_name] = available_name
		if animation_names.has(ANIMATION_IDLE):
			player.play(animation_names[ANIMATION_IDLE])
	_build_roster_clipboard(root, index)
	var body_piv := model.find_child("BodyPivot", true, false) as Node3D
	var leg_l := model.find_child("LegLeftPivot", true, false) as Node3D
	var leg_r := model.find_child("LegRightPivot", true, false) as Node3D
	return {
		"root": root,
		"player": player,
		"animations": animation_names,
		"active_animation": ANIMATION_IDLE,
		"left": left,
		"right": right,
		"target": right,
		"pause": float(index) * 0.35,
		"gait_phase": float(index) * 1.1,
		"body_pivot": body_piv,
		"leg_left": leg_l,
		"leg_right": leg_r,
		"leg_left_rest": leg_l.position if leg_l != null else Vector3.ZERO,
		"leg_right_rest": leg_r.position if leg_r != null else Vector3.ZERO,
	}


func _apply_manager_shadow_budget(model: Node3D) -> void:
	for candidate in model.find_children("*", "GeometryInstance3D", true, false):
		var geometry := candidate as GeometryInstance3D
		if geometry == null:
			continue
		geometry.cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if StringName(geometry.name) in MANAGER_SHADOW_HOSTS
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		)


func _visible_shadow_caster_count(root_node: Node) -> int:
	var count := 0
	if root_node == null:
		return count
	for candidate in root_node.find_children("*", "GeometryInstance3D", true, false):
		var geometry := candidate as GeometryInstance3D
		if (
			geometry != null
			and geometry.is_visible_in_tree()
			and geometry.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		):
			count += 1
	return count


func _recolor_manager_model(model: Node3D, base_color: Color) -> void:
	var charcoal := _make_material(base_color, 0.86)
	var face := _make_material(base_color.lightened(0.24), 0.88)
	var wing := _make_material(base_color.darkened(0.30), 0.82)
	for descendant in _all_children(model):
		if descendant is not MeshInstance3D or not descendant.name.begins_with("Feather_"):
			continue
		var mesh_instance := descendant as MeshInstance3D
		for surface_index in mesh_instance.mesh.get_surface_count():
			var source_material := mesh_instance.mesh.surface_get_material(surface_index)
			var zone_name := source_material.resource_name if source_material != null else ""
			var replacement := charcoal
			if "Cream" in zone_name or "Belly" in zone_name or "Face" in zone_name:
				replacement = face
			elif "Wing" in zone_name or "Tail" in zone_name:
				replacement = wing
			mesh_instance.set_surface_override_material(surface_index, replacement)


func _scale_comb_from_crown(comb: MeshInstance3D) -> void:
	var bounds := comb.get_aabb()
	var anchor_local := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	var anchor_parent := comb.transform * anchor_local
	comb.scale *= MANAGER_COMB_SCALE
	comb.position += anchor_parent - comb.transform * anchor_local


func _build_roster_clipboard(root: Node3D, index: int) -> void:
	var clipboard := Node3D.new()
	clipboard.name = "ManagerReportFolder"
	clipboard.position = Vector3(-0.58 if index % 2 == 0 else 0.58, 1.03, 0.28)
	clipboard.rotation_degrees = Vector3(-8.0, 5.0, -10.0 if index % 2 == 0 else 10.0)
	root.add_child(clipboard)
	var sculpted_clip := _spawn_trim_mesh("RoosterClipboardMesh")
	if sculpted_clip != null:
		sculpted_clip.scale = Vector3.ONE * 0.90
		sculpted_clip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		clipboard.add_child(sculpted_clip)
		return
	_add_box(clipboard, "ReportFolder", Vector3(0.34, 0.46, 0.05), Vector3.ZERO, Color("786044"), 0.74)
	_add_box(clipboard, "ReportPaper", Vector3(0.28, 0.35, 0.015), Vector3(0.0, 0.01, 0.034), Color("ede5d2"), 0.94)


func _update_additional_manager_patrol(delta: float) -> void:
	for record in _additional_managers:
		var root := record.get("root") as Node3D
		if root == null or not is_instance_valid(root):
			continue
		var leg_l := record.get("leg_left") as Node3D
		var leg_r := record.get("leg_right") as Node3D
		var body_piv := record.get("body_pivot") as Node3D
		var leg_l_rest := record.get("leg_left_rest", Vector3.ZERO) as Vector3
		var leg_r_rest := record.get("leg_right_rest", Vector3.ZERO) as Vector3
		var pause := float(record.get("pause", 0.0))
		if pause > 0.0:
			record["pause"] = maxf(0.0, pause - delta)
			if leg_l != null:
				leg_l.rotation.x = move_toward(leg_l.rotation.x, 0.0, delta * 6.0)
				leg_l.position = leg_l_rest
			if leg_r != null:
				leg_r.rotation.x = move_toward(leg_r.rotation.x, 0.0, delta * 6.0)
				leg_r.position = leg_r_rest
			if body_piv != null:
				body_piv.position = Vector3.ZERO
				body_piv.rotation = Vector3(-0.04, 0.0, 0.0)
			_play_roster_animation(record, ANIMATION_IDLE)
			continue
		var target := record.get("target", root.position) as Vector3
		var offset := target - root.position
		offset.y = 0.0
		if offset.length() <= 0.04:
			root.position = target
			var left := record.get("left", root.position) as Vector3
			var right := record.get("right", root.position) as Vector3
			record["target"] = left if target.distance_to(right) < 0.05 else right
			record["pause"] = MANAGER_PAUSE_SECONDS + float(_additional_managers.find(record)) * 0.25
			_play_roster_animation(record, ANIMATION_IDLE)
			continue
		var direction := offset.normalized()
		root.position += direction * minf((MANAGER_SPEED - 0.08) * _animation_speed_multiplier * delta, offset.length())
		root.rotation.y = lerp_angle(root.rotation.y, atan2(direction.x, direction.z), minf(1.0, delta * 8.0))
		var g_phase := float(record.get("gait_phase", 0.0)) + delta * 10.5 * _animation_speed_multiplier
		record["gait_phase"] = g_phase
		var stride := sin(g_phase)
		if leg_l != null:
			leg_l.rotation.x = stride * 0.76
			leg_l.position = leg_l_rest + Vector3(0.0, maxf(0.0, cos(g_phase)) * 0.075, 0.0)
		if leg_r != null:
			leg_r.rotation.x = -stride * 0.76
			leg_r.position = leg_r_rest + Vector3(0.0, maxf(0.0, -cos(g_phase)) * 0.075, 0.0)
		if body_piv != null:
			body_piv.position = Vector3(0.0, absf(stride) * 0.065, sin(g_phase * 2.0) * 0.03)
			body_piv.rotation = Vector3(-0.05 + sin(g_phase * 2.0) * 0.07, 0.0, stride * 0.065)
		_play_roster_animation(record, ANIMATION_WALK)


func _play_roster_animation(record: Dictionary, requested_name: StringName) -> void:
	var player := record.get("player") as AnimationPlayer
	var animations := record.get("animations", {}) as Dictionary
	if player == null or not animations.has(requested_name):
		return
	if StringName(record.get("active_animation", &"")) == requested_name and player.is_playing():
		return
	record["active_animation"] = requested_name
	player.play(StringName(animations[requested_name]))


func _build_manager_clipboard() -> void:
	var clipboard := Node3D.new()
	clipboard.name = "ManagerClipboard"
	var inv_scale := 1.0 / MANAGER_SCALE
	clipboard.position = Vector3(-0.56, 1.04, 0.34) * inv_scale
	clipboard.scale = Vector3.ONE * inv_scale
	clipboard.rotation_degrees = Vector3(-12.0, 5.0, -13.0)
	_manager_clipboard_node = clipboard
	_manager_clipboard_rest_pos = clipboard.position
	_manager_clipboard_rest_rot = clipboard.rotation_degrees
	var host: Node3D = _manager_body_pivot if _manager_body_pivot != null else _manager_root
	host.add_child(clipboard)
	var sculpted_clip := _spawn_trim_mesh("RoosterClipboardMesh")
	if sculpted_clip != null:
		sculpted_clip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		clipboard.add_child(sculpted_clip)
		return
	_add_box(clipboard, "ClipboardBoard", Vector3(0.38, 0.52, 0.055), Vector3.ZERO, Color("8b6944"), 0.72)
	_add_box(clipboard, "ClipboardPaper", Vector3(0.31, 0.40, 0.018), Vector3(0.0, 0.015, 0.038), Color("f0ead9"), 0.94)
	_add_box(clipboard, "ClipboardClip", Vector3(0.13, 0.075, 0.035), Vector3(0.0, 0.24, 0.064), Color("d4aa4f"), 0.26, 0.72)
	_add_cylinder(clipboard, "ExecutiveGoldPen", 0.014, 0.28, Vector3(0.14, 0.02, 0.058), Color("dfb451"), 0.26)
	for line_y in [-0.10, 0.0, 0.10]:
		_add_box(clipboard, "ClaimLine", Vector3(0.22, 0.018, 0.012), Vector3(0.0, line_y, 0.058), Color("75838a"), 0.78)


func _build_manager_bark_label() -> void:
	_manager_bark_label = Label3D.new()
	_manager_bark_label.name = "RoosterBarkLabel"
	_manager_bark_label.position = Vector3(0.0, 2.38, 0.0)
	_manager_bark_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_manager_bark_label.no_depth_test = true
	_manager_bark_label.render_priority = 26
	_manager_bark_label.font_size = 32
	_manager_bark_label.pixel_size = 0.0052
	_manager_bark_label.outline_size = 9
	_manager_bark_label.modulate = Color("f6d67a")
	_manager_bark_label.outline_modulate = Color("16202b")
	_manager_bark_label.visible = false
	_manager_bark_label.set_meta(&"world_feedback", true)
	_manager_root.add_child(_manager_bark_label)


func _show_manager_bark(copy: String) -> void:
	if _manager_bark_label == null or copy.is_empty():
		return
	if _manager_bark_tween != null and _manager_bark_tween.is_valid():
		_manager_bark_tween.kill()
	_manager_bark_label.text = copy
	_manager_bark_label.modulate.a = 1.0
	_manager_bark_label.visible = true
	_manager_bark_label.scale = Vector3(0.84, 0.84, 0.84)
	_manager_bark_tween = create_tween().bind_node(_manager_bark_label)
	_manager_bark_tween.set_speed_scale(_animation_speed_multiplier)
	_manager_bark_tween.tween_property(_manager_bark_label, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_manager_bark_tween.tween_interval(1.35)
	_manager_bark_tween.tween_property(_manager_bark_label, "modulate:a", 0.0, 0.28)
	_manager_bark_tween.tween_callback(func() -> void:
		if _manager_bark_label != null:
			_manager_bark_label.visible = false
			_manager_bark_label.modulate.a = 1.0
	)


func _build_farmer() -> void:
	_farmer_root = Node3D.new()
	_farmer_root.name = "FarmerReviewer"
	_farmer_root.position = FARMER_OFFSTAGE_POSITION
	_farmer_root.visible = false
	add_child(_farmer_root)

	_farmer_left_leg = _build_farmer_leg("LeftLeg", -0.32)
	_farmer_right_leg = _build_farmer_leg("RightLeg", 0.32)

	var torso := Node3D.new()
	torso.name = "FarmerTorso"
	torso.position = Vector3(0.0, 2.05, 0.0)
	_farmer_torso = torso
	_farmer_root.add_child(torso)
	var sculpted_body := _spawn_trim_mesh("SculptedFarmerBodyMesh")
	if sculpted_body != null:
		sculpted_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		torso.add_child(sculpted_body)
	else:
		var shirt := _add_sphere(torso, "PlaidShirt", 0.72, Vector3.ZERO, Color("8c3e35"), 0.86)
		shirt.scale = Vector3(1.08, 0.92, 0.72)
		_add_box(torso, "ShirtPlaidVerticalL", Vector3(0.08, 1.04, 0.035), Vector3(-0.43, 0.02, 0.55), Color("b95b47"), 0.88)
		_add_box(torso, "ShirtPlaidVerticalR", Vector3(0.08, 1.04, 0.035), Vector3(0.43, 0.02, 0.55), Color("b95b47"), 0.88)
		for stripe_y in [-0.34, 0.05, 0.42]:
			_add_box(torso, "ShirtPlaidHorizontal", Vector3(1.12, 0.07, 0.035), Vector3(0.0, stripe_y, 0.56), Color("6f302b"), 0.88)
		_add_box(torso, "OverallBib", Vector3(0.82, 0.96, 0.13), Vector3(0.0, -0.03, 0.61), Color("3e6075"), 0.82)
		_add_box(torso, "OverallPocket", Vector3(0.40, 0.29, 0.06), Vector3(0.0, -0.05, 0.71), Color("52768b"), 0.80)
		_add_box(torso, "LeftStrap", Vector3(0.16, 0.82, 0.075), Vector3(-0.34, 0.27, 0.68), Color("36586d"), 0.78)
		_add_box(torso, "RightStrap", Vector3(0.16, 0.82, 0.075), Vector3(0.34, 0.27, 0.68), Color("36586d"), 0.78)
		_add_sphere(torso, "LeftButton", 0.075, Vector3(-0.34, 0.56, 0.75), Color("d7b04f"), 0.36, 0.68)
		_add_sphere(torso, "RightButton", 0.075, Vector3(0.34, 0.56, 0.75), Color("d7b04f"), 0.36, 0.68)
		for side in [-1.0, 1.0]:
			var sleeve := _add_sphere(torso, "ShirtSleeve", 0.30, Vector3(side * 0.72, 0.20, 0.02), Color("9f493d"), 0.86)
			sleeve.scale = Vector3(0.82, 1.05, 0.82)
			var arm := _add_box(torso, "FarmerArm", Vector3(0.28, 0.88, 0.34), Vector3(side * 0.79, -0.31, 0.32), Color("bd7f5c"), 0.88)
			arm.rotation_degrees.z = side * -8.0
			_add_sphere(torso, "FarmerHand", 0.19, Vector3(side * 0.73, -0.76, 0.61), Color("c98e68"), 0.88)
		_add_box(torso, "ReviewLedger", Vector3(1.34, 0.64, 0.08), Vector3(0.0, -0.56, 0.78), Color("e5dcc5"), 0.88)
		_add_box(torso, "ReviewLedgerBand", Vector3(0.16, 0.66, 0.04), Vector3(0.0, -0.56, 0.83), Color("a3473b"), 0.62)

	var head := Node3D.new()
	head.name = "FarmerHead"
	head.position = Vector3(0.0, 3.12, 0.0)
	_farmer_head = head
	_farmer_root.add_child(head)
	var sculpted_head := _spawn_trim_mesh("SculptedFarmerHeadMesh")
	if sculpted_head != null:
		sculpted_head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		head.add_child(sculpted_head)
	else:
		_add_sphere(head, "Head", 0.53, Vector3.ZERO, Color("c98e68"), 0.88)
		_add_sphere(head, "LeftEye", 0.075, Vector3(-0.18, 0.08, 0.49), Color("161719"), 0.20)
		_add_sphere(head, "RightEye", 0.075, Vector3(0.18, 0.08, 0.49), Color("161719"), 0.20)
		_add_sphere(head, "Nose", 0.12, Vector3(0.0, -0.04, 0.55), Color("b87858"), 0.82)
		var moustache_left := _add_sphere(head, "MoustacheL", 0.13, Vector3(-0.09, -0.16, 0.52), Color("5a3928"), 0.92)
		moustache_left.scale = Vector3(1.15, 0.42, 0.48)
		var moustache_right := _add_sphere(head, "MoustacheR", 0.13, Vector3(0.09, -0.16, 0.52), Color("5a3928"), 0.92)
		moustache_right.scale = Vector3(1.15, 0.42, 0.48)
	var sculpted_hat := _spawn_trim_mesh("SculptedFarmerHatMesh")
	if sculpted_hat != null:
		sculpted_hat.position = Vector3(0.0, 0.44, 0.0)
		sculpted_hat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		head.add_child(sculpted_hat)
	else:
		_add_box(head, "HatBrim", Vector3(1.48, 0.10, 0.88), Vector3(0.0, 0.47, 0.0), Color("b78b48"), 0.82)
		_add_cylinder(head, "HatCrown", 0.43, 0.52, Vector3(0.0, 0.69, 0.0), Color("c59a55"), 0.82)
		_add_box(head, "HatBand", Vector3(0.88, 0.13, 0.88), Vector3(0.0, 0.55, 0.0), Color("584538"), 0.72)

func _build_farmer_leg(leg_name: String, x_position: float) -> Node3D:
	var leg := Node3D.new()
	leg.name = leg_name
	leg.position = Vector3(x_position, 1.12, 0.0)
	_farmer_root.add_child(leg)
	var sculpted_boot_leg := _spawn_trim_mesh("SculptedFarmerBootLegMesh")
	if sculpted_boot_leg != null:
		sculpted_boot_leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		leg.add_child(sculpted_boot_leg)
	else:
		_add_box(leg, "DenimLeg", Vector3(0.52, 1.44, 0.58), Vector3(0.0, 0.0, 0.0), Color("35596e"), 0.86)
		_add_box(leg, "WorkBoot", Vector3(0.67, 0.40, 0.92), Vector3(0.0, -0.83, 0.16), Color("4a3328"), 0.72)
		_add_box(leg, "BootSole", Vector3(0.71, 0.10, 0.96), Vector3(0.0, -1.02, 0.17), Color("211c1a"), 0.90)
	return leg


func _update_farmer_walk(delta: float) -> void:
	if _farmer_root == null or _farmer_left_leg == null or _farmer_right_leg == null:
		return
	if not _farmer_is_reviewing:
		_farmer_last_pos = _farmer_root.position
		return
	_farmer_phase += delta * 7.2 * _animation_speed_multiplier
	var moved := _farmer_root.position.distance_to(_farmer_last_pos) > 0.002
	_farmer_last_pos = _farmer_root.position
	if moved:
		var stride := sin(_farmer_phase) * 0.28
		_farmer_left_leg.rotation.x = stride
		_farmer_right_leg.rotation.x = -stride
		if _farmer_torso != null:
			_farmer_torso.position.y = 2.05 + absf(sin(_farmer_phase)) * 0.065
			_farmer_torso.rotation = Vector3(0.04, 0.0, sin(_farmer_phase) * 0.035)
		if _farmer_head != null:
			_farmer_head.rotation = Vector3(0.0, -sin(_farmer_phase) * 0.04, 0.0)
	else:
		_farmer_left_leg.rotation.x = move_toward(_farmer_left_leg.rotation.x, 0.0, delta * 8.0)
		_farmer_right_leg.rotation.x = move_toward(_farmer_right_leg.rotation.x, 0.0, delta * 8.0)
		if _farmer_torso != null:
			_farmer_torso.position.y = move_toward(_farmer_torso.position.y, 2.05, delta * 4.0)
			_farmer_torso.rotation = Vector3(0.08 + sin(_farmer_phase * 0.45) * 0.025, sin(_farmer_phase * 0.32) * 0.06, 0.0)
		if _farmer_head != null:
			_farmer_head.rotation = Vector3(0.14 + sin(_farmer_phase * 0.95) * 0.08, sin(_farmer_phase * 0.48) * 0.22, 0.0)


func _begin_farmer_exit() -> void:
	if _farmer_root != null:
		_face_local_point(_farmer_root, FARMER_OFFSTAGE_POSITION)


func _finish_review() -> void:
	_farmer_is_reviewing = false
	if _farmer_root != null:
		_farmer_root.position = FARMER_OFFSTAGE_POSITION
		_farmer_root.visible = false
	if _farmer_left_leg != null:
		_farmer_left_leg.rotation.x = 0.0
	if _farmer_right_leg != null:
		_farmer_right_leg.rotation.x = 0.0
	review_finished.emit()


func _face_local_point(subject: Node3D, point: Vector3) -> void:
	var direction := point - subject.position
	direction.y = 0.0
	if direction.length_squared() > 0.0001:
		subject.rotation.y = atan2(direction.x, direction.z)


func _add_box(
	parent: Node3D,
	mesh_name: String,
	size: Vector3,
	position: Vector3,
	color: Color,
	roughness: float = 0.82,
	metallic: float = 0.0
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = mesh_name
	instance.mesh = ProceduralPrimitiveCache.box(size)
	instance.position = position
	instance.material_override = _make_material(color, roughness, metallic)
	parent.add_child(instance)
	return instance


func _add_sphere(
	parent: Node3D,
	mesh_name: String,
	radius: float,
	position: Vector3,
	color: Color,
	roughness: float = 0.82,
	metallic: float = 0.0
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = mesh_name
	instance.mesh = ProceduralPrimitiveCache.sphere(radius, radius * 2.0, 16, 8)
	instance.position = position
	instance.material_override = _make_material(color, roughness, metallic)
	parent.add_child(instance)
	return instance


func _add_cylinder(
	parent: Node3D,
	mesh_name: String,
	radius: float,
	height: float,
	position: Vector3,
	color: Color,
	roughness: float = 0.82
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = mesh_name
	instance.mesh = ProceduralPrimitiveCache.cylinder(radius, radius, height, 16)
	instance.position = position
	instance.material_override = _make_material(color, roughness)
	parent.add_child(instance)
	return instance


func _make_material(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _make_emissive_material(color: Color, energy: float) -> StandardMaterial3D:
	var material := _make_material(color, 0.34, 0.10)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = maxf(0.0, energy)
	return material


func _all_children(parent: Node) -> Array[Node]:
	var results: Array[Node] = []
	for child in parent.get_children():
		results.append(child)
		results.append_array(_all_children(child))
	return results
