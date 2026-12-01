class_name PredatorEncounter
extends Node3D

## Debug-playable office encounter and live basket-raid predator using the
## multi-bone digitigrade fox rig. The jaw socket carries an employee during
## debug encounters while velocity-matched gaits and turn-banking ground every step.

signal victim_carried_away(worker_id: int)
signal victim_captured(worker_id: int, threat_origin: Vector3)
signal raid_shooed(world_position: Vector3)
signal raid_succeeded(world_position: Vector3)

const FOX_MODEL := preload("res://assets/models/predator_fox.glb")
const APPROACH_SPEED := 3.8
const EXIT_SPEED := 4.6
const RAID_APPROACH_SPEED := 1.65
const RAID_FLEE_SPEED := 5.8
const CONTACT_DISTANCE := 0.30
const BASE_FOX_SCALE := 1.10

enum Phase { INACTIVE, APPROACH, CLAMP, GRAB_SEQUENCE, EXIT }
enum RaidMode { NONE, APPROACHING_BASKET, LURKING_AT_BASKET, FLEEING }

var _phase := Phase.INACTIVE
var _raid_mode := RaidMode.NONE
var _raid_lurk_mode := false
var _raid_waypoints: Array[Vector3] = []
var _raid_flee_waypoints: Array[Vector3] = []
var _raid_waypoint_index := 0
var _raid_hits_remaining := 3
var _raid_flinch_timer := 0.0
var _raid_elapsed := 0.0
var _raid_badge: Label3D
var _fox_root: Node3D
var _fox_model: Node3D
var _fox_animation: AnimationPlayer
var _fox_animation_map: Dictionary[StringName, StringName] = {}
var _active_fox_clip: StringName = &""
var _jaw_grip: BoneAttachment3D
var _limp_pivot: Node3D
var _victim: ChickenView
var _sequence_elapsed := 0.0
var _sequence_duration := 2.1
var _exit_elapsed := 0.0
var _exit_target := Vector3.ZERO
var _approach_waypoints: Array[Vector3] = []
var _exit_waypoints: Array[Vector3] = []
var _approach_waypoint_index := 0
var _exit_waypoint_index := 0
var _swing := Vector2.ZERO
var _swing_velocity := Vector2.ZERO
var _previous_fox_roll := 0.0
var _previous_yaw := 0.0
var _turn_bank_roll := 0.0
var _clamp_elapsed := 0.0
var _clamp_duration := 0.48
var _clamp_start_position := Vector3.ZERO
var _clamp_start_rotation := Vector3.ZERO
var _jaw_held_chicken_position := Vector3.ZERO


func play(victim: ChickenView, entry_point: Vector3, approach_route: Array[Vector3], exit_route: Array[Vector3]) -> bool:
	if _phase != Phase.INACTIVE or _raid_mode != RaidMode.NONE or victim == null or not is_instance_valid(victim):
		return false
	_victim = victim
	_build_fox()
	_approach_waypoints = approach_route.duplicate()
	_exit_waypoints = exit_route.duplicate()
	_approach_waypoint_index = 0
	_exit_waypoint_index = 0
	_fox_root.global_position = entry_point
	_snap_face_point(_approach_waypoints[0] if not _approach_waypoints.is_empty() else _victim.global_position)
	_play_fox_animation(&"Fox_CarryWalk", 1.36, 0.10)
	_phase = Phase.APPROACH
	return true


func is_raid_active() -> bool:
	return _raid_mode in [RaidMode.APPROACHING_BASKET, RaidMode.LURKING_AT_BASKET]


func raid_world_position() -> Vector3:
	if _fox_root != null and is_instance_valid(_fox_root):
		return _fox_root.global_position + Vector3(0.0, 0.72, 0.0)
	return Vector3(INF, INF, INF)


func start_basket_raid(entry_point: Vector3, route: Array[Vector3], hits_required: int = 3, lurk_at_basket: bool = false) -> bool:
	if _phase != Phase.INACTIVE or _raid_mode != RaidMode.NONE or route.is_empty():
		return false
	_build_fox()
	if _fox_root == null:
		return false
	_raid_lurk_mode = lurk_at_basket
	_raid_waypoints = route.duplicate()
	_raid_flee_waypoints = [Vector3(1.5, 0.0, 3.65), entry_point]
	_raid_waypoint_index = 0
	_raid_hits_remaining = maxi(1, hits_required)
	_raid_flinch_timer = 0.0
	_raid_elapsed = 0.0
	_fox_root.global_position = entry_point
	_snap_face_point(_raid_waypoints[0])
	_raid_badge = Label3D.new()
	_raid_badge.name = "FoxRaidShooBadge"
	_raid_badge.position = Vector3(0.0, 1.38, 0.0)
	_raid_badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_raid_badge.font_size = 40
	_raid_badge.pixel_size = 0.0055
	_raid_badge.outline_size = 11
	_raid_badge.modulate = Color("ffd97d")
	_raid_badge.outline_modulate = Color("281814")
	_raid_badge.text = "CLICK FOX (%d) BEFORE BELL!" % _raid_hits_remaining if lurk_at_basket else "CLICK FOX TO SHOO! (%d)" % _raid_hits_remaining
	_fox_root.add_child(_raid_badge)
	_play_fox_animation(&"Fox_SneakProwl", 1.15, 0.12)
	_raid_mode = RaidMode.APPROACHING_BASKET
	return true


func trigger_lurk_heist() -> void:
	if not is_raid_active() or _fox_root == null or not is_instance_valid(_fox_root):
		return
	if _raid_badge != null:
		_raid_badge.text = "HEISTED PTS!"
		_raid_badge.modulate = Color("f28472")
	_raid_mode = RaidMode.FLEEING
	_raid_waypoint_index = 0
	_play_fox_animation(&"Fox_SprintRun", 1.48, 0.12)


func shoo_hit(instant_banish: bool = false) -> Dictionary:
	if not is_raid_active() or _fox_root == null or not is_instance_valid(_fox_root):
		return {"hit": false}
	_raid_hits_remaining = 0 if instant_banish else maxi(0, _raid_hits_remaining - 1)
	_raid_flinch_timer = 0.24
	_fox_root.global_position -= _fox_root.global_transform.basis.z * 0.42
	if _raid_hits_remaining <= 0:
		if _raid_badge != null:
			_raid_badge.text = "YIPE!!"
			_raid_badge.modulate = Color("9be3c2")
		_raid_mode = RaidMode.FLEEING
		_raid_waypoint_index = 0
		_play_fox_animation(&"Fox_SprintRun", 1.48, 0.12)
		raid_shooed.emit(raid_world_position())
		return {"hit": true, "banished": true, "remaining": 0}
	if _raid_badge != null:
		_raid_badge.text = "SHOO! (%d)" % _raid_hits_remaining
	return {"hit": true, "banished": false, "remaining": _raid_hits_remaining}


func cancel_raid() -> void:
	if _raid_mode != RaidMode.NONE:
		_finish()


func focus_point() -> Vector3:
	if _fox_root != null and is_instance_valid(_fox_root):
		return _fox_root.global_position + Vector3(0.0, 0.95, 0.0)
	return Vector3.ZERO


func _process(delta: float) -> void:
	if _raid_mode != RaidMode.NONE:
		_process_raid(delta)
		return
	if _phase == Phase.INACTIVE:
		return
	if _victim == null or not is_instance_valid(_victim):
		_finish()
		return
	match _phase:
		Phase.APPROACH:
			_advance_approach(delta)
		Phase.CLAMP:
			_advance_clamp(delta)
		Phase.GRAB_SEQUENCE:
			_advance_grab_sequence(delta)
		Phase.EXIT:
			_advance_exit(delta)


func _build_fox() -> void:
	_fox_root = Node3D.new()
	_fox_root.name = "PredatorFoxEncounter"
	add_child(_fox_root)
	_fox_model = FOX_MODEL.instantiate() as Node3D
	_fox_model.name = "PredatorFoxModel"
	_fox_model.scale = Vector3.ONE * BASE_FOX_SCALE
	_fox_root.add_child(_fox_model)
	_turn_bank_roll = 0.0
	for child_name in [
		"LimpChickenBeak", "LimpChickenBody", "LimpChickenHead", "LimpChickenNeck",
		"LimpChickenWingL", "LimpChickenWingR",
	]:
		var placeholder_part := _fox_model.find_child(child_name, true, false) as Node3D
		if placeholder_part != null:
			placeholder_part.visible = false
	_fox_animation = _fox_model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_fox_animation_map.clear()
	_active_fox_clip = &""
	if _fox_animation != null:
		_fox_animation.playback_default_blend_time = 0.14
		for available_name in _fox_animation.get_animation_list():
			for canonical in [&"Fox_Idle", &"Fox_CarryWalk", &"Fox_SneakProwl", &"Fox_SprintRun", &"Fox_NeckGrabShake", &"Fox_PickupRotateShake"]:
				if String(available_name).ends_with(String(canonical)):
					_fox_animation_map[canonical] = available_name
	var skeleton := _fox_model.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null:
		push_error("Predator fox is missing the FoxArmature skeleton")
		return
	_jaw_grip = skeleton.find_child("jaw", true, false) as BoneAttachment3D
	if _jaw_grip == null:
		push_error("Predator fox is missing the jaw bone attachment")
		return
	var jaw_grip_socket := _fox_model.find_child("JawGripSocket", true, false) as Node3D
	if jaw_grip_socket == null:
		push_error("Predator fox is missing the JawGripSocket")
		return
	_limp_pivot = Node3D.new()
	_limp_pivot.name = "NeckRagdollPivot"
	jaw_grip_socket.add_child(_limp_pivot)


func _advance_approach(delta: float) -> void:
	var target := _victim.global_position + Vector3(0.0, 0.0, 0.34)
	if _approach_waypoint_index < _approach_waypoints.size():
		target = _approach_waypoints[_approach_waypoint_index]
	var offset := target - _fox_root.global_position
	offset.y = 0.0
	if offset.length() <= CONTACT_DISTANCE:
		if _approach_waypoint_index < _approach_waypoints.size():
			_approach_waypoint_index += 1
			return
		_begin_grab_sequence()
		return
	_fox_root.global_position += offset.normalized() * minf(APPROACH_SPEED * delta, offset.length())
	_steer_toward(target, delta, 11.5, true)
	_play_fox_animation(&"Fox_CarryWalk", 1.36, 0.14)


func _begin_grab_sequence() -> void:
	_victim.begin_predator_capture()
	victim_captured.emit(_victim.worker_id, _fox_root.global_position)
	_victim.reparent(_limp_pivot, true)
	_clamp_start_position = _victim.position
	_clamp_start_rotation = _victim.rotation
	_jaw_held_chicken_position = -_victim.predator_neck_local_offset()
	_clamp_elapsed = 0.0
	_limp_pivot.rotation = Vector3.ZERO
	_sequence_elapsed = 0.0
	_swing = Vector2.ZERO
	_swing_velocity = Vector2.ZERO
	_previous_fox_roll = 0.0
	if _fox_model != null:
		_fox_model.rotation = Vector3.ZERO
		_fox_model.position = Vector3.ZERO
	_turn_bank_roll = 0.0
	_play_fox_animation(&"Fox_PickupRotateShake", 1.0, 0.08)
	if _fox_animation != null:
		_sequence_duration = _fox_animation.current_animation_length
	_phase = Phase.CLAMP


func _advance_clamp(delta: float) -> void:
	_clamp_elapsed += delta
	var linear := clampf(_clamp_elapsed / _clamp_duration, 0.0, 1.0)
	var blend := linear * linear * (3.0 - 2.0 * linear)
	_victim.position = _clamp_start_position.lerp(_jaw_held_chicken_position, blend)
	_victim.rotation = _clamp_start_rotation.lerp(Vector3.ZERO, blend)
	_victim.apply_predator_limp_pose(Vector2.ZERO, blend * 0.16)
	if linear >= 1.0:
		_sequence_elapsed = _clamp_elapsed
		_phase = Phase.GRAB_SEQUENCE


func _advance_grab_sequence(delta: float) -> void:
	_sequence_elapsed += delta
	var normalized := clampf(_sequence_elapsed / maxf(_sequence_duration, 0.01), 0.0, 1.0)
	var pickup := clampf(normalized / 0.42, 0.0, 1.0)
	var fox_roll := _jaw_grip.global_rotation.z
	var angular_impulse := wrapf(fox_roll - _previous_fox_roll, -PI, PI)
	_previous_fox_roll = fox_roll
	var shake_gain := clampf((normalized - 0.48) / 0.36, 0.0, 1.0)
	_swing_velocity.y += -angular_impulse * (11.0 + shake_gain * 22.0)
	_swing_velocity.x += sin(_sequence_elapsed * 18.0) * shake_gain * 0.68
	_swing_velocity += -_swing * (9.0 + shake_gain * 6.0) * delta
	_swing_velocity *= pow(0.11, delta)
	_swing += _swing_velocity * delta
	_swing.x = clampf(_swing.x, -0.38, 0.38)
	_swing.y = clampf(_swing.y, -0.62, 0.62)
	var pickup_roll := sin(pickup * PI) * 0.58
	_limp_pivot.rotation = Vector3(_swing.x, 0.0, pickup_roll + _swing.y)
	var neck_actuation := (sin(_sequence_elapsed * 16.0) * 0.26 + _swing.x * 0.85) * pickup
	_victim.apply_predator_limp_pose(_swing, neck_actuation)
	if normalized >= 1.0:
		_begin_exit()


func _begin_exit() -> void:
	_play_fox_animation(&"Fox_CarryWalk", 1.56, 0.14)
	_exit_waypoint_index = 0
	_exit_elapsed = 0.0
	_exit_target = _exit_waypoints[0] if not _exit_waypoints.is_empty() else _fox_root.global_position
	_previous_yaw = _fox_root.rotation.y
	_phase = Phase.EXIT


func _advance_exit(delta: float) -> void:
	_exit_elapsed += delta
	if _exit_waypoint_index < _exit_waypoints.size():
		_exit_target = _exit_waypoints[_exit_waypoint_index]
	var offset := _exit_target - _fox_root.global_position
	offset.y = 0.0
	if offset.length() <= 0.14:
		if _exit_waypoint_index < _exit_waypoints.size():
			_exit_waypoint_index += 1
			return
		victim_carried_away.emit(_victim.worker_id)
		_victim.queue_free()
		_finish()
		return
	_fox_root.global_position += offset.normalized() * minf(EXIT_SPEED * delta, offset.length())
	_steer_toward(_exit_target, delta, 11.5, true)
	# Deterministic stride-synced pendulum + centrifugal turn-sway on the carried employee
	var target_swing_x := sin(_exit_elapsed * 9.8) * 0.09
	var target_swing_y := clampf(-_turn_bank_roll * 1.45, -0.28, 0.28)
	_swing.x = lerpf(_swing.x, target_swing_x, minf(1.0, delta * 5.0))
	_swing.y = lerpf(_swing.y, target_swing_y, minf(1.0, delta * 4.5))
	_limp_pivot.rotation = Vector3(_swing.x, 0.0, _swing.y)
	_victim.apply_predator_limp_pose(_swing, _swing.x * 0.48)


func _play_fox_animation(requested_name: StringName, speed: float = 1.0, blend: float = 0.14) -> void:
	if _fox_animation == null:
		return
	var target_key := requested_name
	if not _fox_animation_map.has(target_key):
		target_key = &"Fox_CarryWalk"
	if not _fox_animation_map.has(target_key):
		return
	var clip_name := _fox_animation_map[target_key]
	_fox_animation.speed_scale = speed
	if _active_fox_clip != clip_name or not _fox_animation.is_playing():
		_active_fox_clip = clip_name
		_fox_animation.play(clip_name, blend)


func _snap_face_point(point: Vector3) -> void:
	var direction := point - _fox_root.global_position
	direction.y = 0.0
	if direction.length_squared() > 0.0001:
		_fox_root.rotation.y = atan2(direction.x, direction.z)
		_previous_yaw = _fox_root.rotation.y


func _steer_toward(point: Vector3, delta: float, turn_rate: float, apply_bank: bool = true) -> void:
	var direction := point - _fox_root.global_position
	direction.y = 0.0
	if direction.length_squared() > 0.0001:
		var target_yaw := atan2(direction.x, direction.z)
		_fox_root.rotation.y = lerp_angle(_fox_root.rotation.y, target_yaw, minf(1.0, delta * turn_rate))
	if delta > 0.0001:
		var yaw_vel := wrapf(_fox_root.rotation.y - _previous_yaw, -PI, PI) / maxf(delta, 0.005)
		_previous_yaw = _fox_root.rotation.y
		var bank_goal := clampf(-yaw_vel * 0.042, -0.18, 0.18) if apply_bank else 0.0
		_turn_bank_roll = lerpf(_turn_bank_roll, bank_goal, minf(1.0, delta * 10.0))
		if _fox_model != null and _raid_flinch_timer <= 0.0:
			_fox_model.rotation.z = _turn_bank_roll


func _process_raid(delta: float) -> void:
	if _fox_root == null or not is_instance_valid(_fox_root):
		_finish()
		return
	_raid_elapsed += delta
	if _raid_flinch_timer > 0.0:
		_raid_flinch_timer = maxf(0.0, _raid_flinch_timer - delta)
		if _fox_model != null:
			var flinch_t := clampf(_raid_flinch_timer / 0.24, 0.0, 1.0)
			var arc := sin(flinch_t * PI)
			_fox_model.scale = Vector3.ONE * BASE_FOX_SCALE
			_fox_model.position = Vector3(0.0, arc * 0.15, 0.0)
			_fox_model.rotation = Vector3(-arc * 0.20, 0.0, sin(_raid_flinch_timer * 38.0) * 0.09 * arc)
	elif _fox_model != null:
		_fox_model.scale = Vector3.ONE * BASE_FOX_SCALE
		_fox_model.position = _fox_model.position.lerp(Vector3.ZERO, minf(1.0, delta * 12.0))
		_fox_model.rotation.x = move_toward(_fox_model.rotation.x, 0.0, delta * 6.0)
		_fox_model.rotation.y = 0.0

	if _raid_mode == RaidMode.APPROACHING_BASKET:
		var target := _raid_waypoints[_raid_waypoint_index]
		var offset := target - _fox_root.global_position
		offset.y = 0.0
		if offset.length() <= 0.25:
			_raid_waypoint_index += 1
			if _raid_waypoint_index >= _raid_waypoints.size():
				if _raid_lurk_mode:
					_raid_mode = RaidMode.LURKING_AT_BASKET
					if _raid_badge != null:
						_raid_badge.text = "LURKING! CLICK (%d)!" % _raid_hits_remaining
						_raid_badge.modulate = Color("ffbe6b")
					_play_fox_animation(&"Fox_Idle", 1.0, 0.22)
					return
				if _raid_badge != null:
					_raid_badge.text = "STOLE EGGS!"
					_raid_badge.modulate = Color("f28472")
				_raid_mode = RaidMode.FLEEING
				_raid_waypoint_index = 0
				_play_fox_animation(&"Fox_SprintRun", 1.48, 0.12)
				raid_succeeded.emit(raid_world_position())
				return
			target = _raid_waypoints[_raid_waypoint_index]
			offset = target - _fox_root.global_position
			offset.y = 0.0
		if offset.length() > 0.001:
			_fox_root.global_position += offset.normalized() * minf(RAID_APPROACH_SPEED * delta, offset.length())
			_steer_toward(target, delta, 9.5, true)
		_play_fox_animation(&"Fox_SneakProwl", 1.15, 0.16)
	elif _raid_mode == RaidMode.LURKING_AT_BASKET:
		_steer_toward(Vector3(9.40, 0.0, -6.85), delta, 6.0, false)
		_play_fox_animation(&"Fox_Idle", 1.05, 0.20)
	elif _raid_mode == RaidMode.FLEEING:
		var exit_pt := _raid_flee_waypoints[_raid_waypoint_index]
		var out_offset := exit_pt - _fox_root.global_position
		out_offset.y = 0.0
		if out_offset.length() <= 0.28:
			_raid_waypoint_index += 1
			if _raid_waypoint_index >= _raid_flee_waypoints.size():
				_finish()
				return
			exit_pt = _raid_flee_waypoints[_raid_waypoint_index]
			out_offset = exit_pt - _fox_root.global_position
			out_offset.y = 0.0
		if out_offset.length() > 0.001:
			_fox_root.global_position += out_offset.normalized() * minf(RAID_FLEE_SPEED * delta, out_offset.length())
			_steer_toward(exit_pt, delta, 13.0, true)
		_play_fox_animation(&"Fox_SprintRun", 1.48, 0.12)


func _finish() -> void:
	_phase = Phase.INACTIVE
	_raid_mode = RaidMode.NONE
	_raid_badge = null
	_fox_animation_map.clear()
	_active_fox_clip = &""
	if _fox_root != null and is_instance_valid(_fox_root):
		_fox_root.queue_free()
	_fox_root = null
	_fox_model = null
	_fox_animation = null
	_jaw_grip = null
	_limp_pivot = null
	_victim = null
