extends Node3D

## A minimal, playable fox-motion sandbox. Run fox_sandbox.tscn directly
## (F6 in Godot) to inspect the digitigrade walk, sneak prowl, and sprint gaits.

const FOX_MODEL := preload("res://assets/models/predator_fox.glb")
const WALK_SPEED := 3.6
const SNEAK_SPEED := 1.75
const SPRINT_SPEED := 5.8
const TURN_SPEED := 10.5
const CAMERA_OFFSET := Vector3(3.8, 4.0, 5.0)

var _fox_root: Node3D
var _fox_model: Node3D
var _fox_animation: AnimationPlayer
var _camera: Camera3D
var _current_velocity := Vector3.ZERO
var _prev_yaw := 0.0
var _bank_roll := 0.0


func _ready() -> void:
	_build_empty_space()
	_build_fox()
	_build_overlay()
	if "--capture-fox-sandbox" in OS.get_cmdline_user_args():
		call_deferred("_capture_preview")


func _process(delta: float) -> void:
	var input := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_key_pressed(KEY_A):
		input.x = -1.0
	if Input.is_key_pressed(KEY_D):
		input.x = 1.0
	if Input.is_key_pressed(KEY_W):
		input.y = -1.0
	if Input.is_key_pressed(KEY_S):
		input.y = 1.0
	if Input.is_key_pressed(KEY_R):
		_fox_root.global_position = Vector3.ZERO
		_current_velocity = Vector3.ZERO

	var sneaking := Input.is_key_pressed(KEY_CTRL)
	var sprinting := Input.is_key_pressed(KEY_SHIFT) and not sneaking
	var top_speed := SNEAK_SPEED if sneaking else (SPRINT_SPEED if sprinting else WALK_SPEED)
	var desired_vel := Vector3(input.x, 0.0, input.y).normalized() * top_speed if input.length_squared() > 0.001 else Vector3.ZERO
	_current_velocity = _current_velocity.move_toward(desired_vel, delta * 16.0)
	var speed := _current_velocity.length()

	if speed > 0.08:
		_fox_root.global_position += _current_velocity * delta
		var target_yaw := atan2(_current_velocity.x, _current_velocity.z)
		_fox_root.rotation.y = lerp_angle(_fox_root.rotation.y, target_yaw, minf(TURN_SPEED * delta, 1.0))
		if sneaking:
			_play_fox_animation(&"Fox_SneakProwl", clampf(speed / SNEAK_SPEED, 0.65, 1.25))
		elif sprinting and speed > 4.1:
			_play_fox_animation(&"Fox_SprintRun", clampf(speed / SPRINT_SPEED * 1.45, 0.95, 1.65))
		else:
			_play_fox_animation(&"Fox_CarryWalk", clampf(speed / 2.65, 0.75, 1.55))
	else:
		_play_fox_animation(&"Fox_Idle", 1.0)

	if delta > 0.0001 and _fox_model != null:
		var yaw_rate := wrapf(_fox_root.rotation.y - _prev_yaw, -PI, PI) / maxf(delta, 0.005)
		_prev_yaw = _fox_root.rotation.y
		_bank_roll = lerpf(_bank_roll, clampf(-yaw_rate * 0.042, -0.18, 0.18) * clampf(speed / WALK_SPEED, 0.0, 1.2), minf(1.0, delta * 10.0))
		_fox_model.rotation.z = _bank_roll

	var target_camera_position := _fox_root.global_position + CAMERA_OFFSET
	_camera.global_position = _camera.global_position.lerp(target_camera_position, minf(delta * 4.5, 1.0))
	_camera.look_at(_fox_root.global_position + Vector3(0.0, 0.75, 0.0), Vector3.UP)


func _build_empty_space() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("182533")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("91a9c9")
	environment.ambient_light_energy = 0.78
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)

	var floor_inst := MeshInstance3D.new()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(42.0, 42.0)
	floor_inst.mesh = floor_mesh
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color("2b4250")
	floor_material.roughness = 0.88
	floor_inst.material_override = floor_material
	add_child(floor_inst)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-55.0, -32.0, 0.0)
	key_light.light_color = Color("ffe4b3")
	key_light.light_energy = 1.15
	key_light.shadow_enabled = true
	add_child(key_light)

	var fill_light := OmniLight3D.new()
	fill_light.position = Vector3(-4.0, 4.0, 3.0)
	fill_light.light_color = Color("88b8ff")
	fill_light.light_energy = 3.0
	fill_light.omni_range = 13.0
	add_child(fill_light)

	_camera = Camera3D.new()
	_camera.position = CAMERA_OFFSET
	_camera.current = true
	add_child(_camera)


func _build_fox() -> void:
	_fox_root = Node3D.new()
	_fox_root.name = "ControllableFox"
	add_child(_fox_root)
	_fox_model = FOX_MODEL.instantiate() as Node3D
	_fox_root.add_child(_fox_model)
	for child_name in ["LimpChickenBody", "LimpChickenNeck", "LimpChickenHead", "LimpChickenBeak", "LimpChickenWingL", "LimpChickenWingR"]:
		var prop := _fox_model.find_child(child_name, true, false) as Node3D
		if prop != null:
			prop.visible = false
	_fox_animation = _fox_model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_play_fox_animation(&"Fox_Idle", 1.0)


func _play_fox_animation(requested_name: StringName, speed: float = 1.0) -> void:
	if _fox_animation == null:
		return
	_fox_animation.speed_scale = speed
	for available_name in _fox_animation.get_animation_list():
		if String(available_name).ends_with(String(requested_name)):
			if _fox_animation.current_animation != available_name:
				_fox_animation.play(available_name, 0.16)
			return


func _build_overlay() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	var panel := ColorRect.new()
	panel.color = Color(0.035, 0.060, 0.090, 0.88)
	panel.position = Vector2(24.0, 24.0)
	panel.size = Vector2(490.0, 118.0)
	canvas.add_child(panel)
	var label := Label.new()
	label.position = Vector2(22.0, 14.0)
	label.size = Vector2(450.0, 92.0)
	label.text = "FOX MOTION SANDBOX\nWASD / Arrows: trot · Ctrl: sneak prowl · Shift: sprint\nR: reset position"
	label.add_theme_font_size_override("font_size", 19)
	label.add_theme_color_override("font_color", Color("f5d58a"))
	panel.add_child(label)


func _capture_preview() -> void:
	await get_tree().create_timer(0.35).timeout
	var image := get_viewport().get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("res://captures/fox_sandbox.png"))
	get_tree().quit()
