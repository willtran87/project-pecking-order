class_name TributeStageProps
extends Node3D

## Physicalizes drafted Relics (Disco Ball, Security Goose, Espresso IV Stand,
## 24K Trophy Plinth, Turbo Stamp), Boss Audit stage transformations, and
## 3D Basket Quota-Clear Confetti bursts inside the office diorama.

const SunbeamShader := preload("res://assets/shaders/sunbeam_gobo.gdshader")
const ContactShadowShader := preload("res://assets/shaders/contact_shadow.gdshader")
const BackdropShader := preload("res://assets/shaders/tribute_backdrop_stage.gdshader")
const WarmCarpetShader := preload("res://assets/shaders/warm_carpet_weave.gdshader")
const Signage := preload("res://features/office/environmental_signage.gd")
const Defs := preload("res://core/roguelike/tribute_run_defs.gd")

const BASKET_WORLD := Vector3(9.40, 0.92, -6.85)

var _disco_root: Node3D
var _disco_ball: Node3D
var _disco_floor_dots: Array[MeshInstance3D] = []
var _goose_bouncer_root: Node3D
var _goose_head_pivot: Node3D
var _iv_drip_root: Node3D
var _trophy_plinth_root: Node3D
var _trophy_egg: Node3D
var _turbo_stamp_root: Node3D

var _fox_window_eyes_root: Node3D
var _rooster_blitz_cone: MeshInstance3D
var _farmer_screen_root: Node3D
var _farmer_rec_dot: MeshInstance3D
var _backdrop_quad: MeshInstance3D
var _backdrop_mat: ShaderMaterial
var _warm_runners_root: Node3D
var _dust_motes: Array[MeshInstance3D] = []
var _dust_mote_origins: Array[Vector3] = []
var _shredder_prop_root: Node3D
var _desk_plaques: Dictionary = {}

var _confetti_pieces: Array[Dictionary] = []
var _confetti_active := false
var _confetti_elapsed := 0.0
var _elapsed := 0.0
var _fever_active := false
var _spotlight_root: Node3D
var _spotlight_cone_mat: ShaderMaterial
var _spotlight_outer_ring: MeshInstance3D
var _spotlight_inner_ring: MeshInstance3D
var _spotlight_ring_mat: StandardMaterial3D
var _basket_shockwave_ring: MeshInstance3D
var _basket_shockwave_mat: StandardMaterial3D
var _basket_shockwave_timer := 0.0


func _ready() -> void:
	name = "TributeStageProps"
	set_meta(&"visual_only", true)
	set_meta(&"collision_free", true)
	set_meta(&"navigation_free", true)
	_build_disco_ball_prop()
	_build_security_goose_prop()
	_build_espresso_iv_stand()
	_build_gold_trophy_plinth()
	_build_turbo_stamp_press()
	_build_shredder_prop()
	_build_living_backdrop()
	_build_warm_sisal_runners()
	_build_boss_stage_props()
	_build_active_perch_spotlight()
	_build_confetti_pool()


func sync_from_run(run_state: TributeRunState, office: Node, active: bool) -> void:
	visible = active and run_state != null
	if not visible:
		return
	_fever_active = run_state.fever_active
	if _disco_root != null:
		_disco_root.visible = run_state.relic_stacks(&"cluck_fever_disco") > 0 or _fever_active
	for dot in _disco_floor_dots:
		dot.visible = _fever_active
	if _goose_bouncer_root != null:
		_goose_bouncer_root.visible = run_state.relic_stacks(&"bouncer_goose_whistle") > 0
	if _iv_drip_root != null:
		_iv_drip_root.visible = run_state.relic_stacks(&"espresso_iv_drip") > 0
	if _trophy_plinth_root != null:
		_trophy_plinth_root.visible = (
			run_state.relic_stacks(&"golden_goose_cert") > 0
			or run_state.relic_stacks(&"compound_nest_egg") > 0
		)
	if _turbo_stamp_root != null:
		_turbo_stamp_root.visible = run_state.relic_stacks(&"rubber_stamp_turbo") > 0
	if _shredder_prop_root != null:
		_shredder_prop_root.visible = true

	var boss_id := run_state.active_boss_id()
	var reduced := bool(office.call("_prefers_reduced_motion")) if (office != null and office.has_method("_prefers_reduced_motion")) else false
	if _backdrop_mat != null:
		_backdrop_mat.set_shader_parameter("flow_speed", 0.0 if reduced else (0.78 if _fever_active else 0.38))
		_backdrop_mat.set_shader_parameter("fever_mix", 1.0 if _fever_active else 0.0)
		if boss_id != &"":
			_backdrop_mat.set_shader_parameter("color_a", Color("1e101c"))
			_backdrop_mat.set_shader_parameter("color_b", Color("3d1828"))
			_backdrop_mat.set_shader_parameter("accent_color", Color("e85d4a"))
		else:
			_backdrop_mat.set_shader_parameter("color_a", Color("162b34"))
			_backdrop_mat.set_shader_parameter("color_b", Color("264742"))
			_backdrop_mat.set_shader_parameter("accent_color", Color("e09d4c"))

	_sync_desk_plaques(run_state, office)
	if _fox_window_eyes_root != null:
		_fox_window_eyes_root.visible = boss_id in [&"fox_subpoena", &"farmers_harvest", &"overtime_audit"]
	if _farmer_screen_root != null:
		_farmer_screen_root.visible = boss_id in [&"farmers_harvest", &"overtime_audit"]
	if _rooster_blitz_cone != null:
		var show_cone := boss_id in [&"rooster_micro_blitz", &"overtime_audit"] and run_state.pinned_rooster_worker_id >= 0
		_rooster_blitz_cone.visible = show_cone
		if show_cone and office != null and office.get("_simulation") != null:
			var sim: Object = office.get("_simulation")
			for w_val in sim.workers:
				var w := w_val as ChickenState
				if w != null and w.id == run_state.pinned_rooster_worker_id and w.employed:
					var d_pos: Vector3 = office.call("desk_world_position", w.desk_index) as Vector3
					_rooster_blitz_cone.position = d_pos + Vector3(0.0, 1.65, 0.10)
					break


func set_active_perch_spotlight(world_pos: Vector3, tint: Color, intensity: float = 1.0) -> void:
	if _spotlight_root == null or not visible:
		return
	_spotlight_root.visible = true
	_spotlight_root.position = Vector3(world_pos.x, 0.0, world_pos.z)
	if _spotlight_cone_mat != null:
		_spotlight_cone_mat.set_shader_parameter("beam_color", Color(tint.r, tint.g, tint.b, clampf(0.18 * intensity, 0.08, 0.34)))
	if _spotlight_ring_mat != null:
		_spotlight_ring_mat.albedo_color = Color(tint.r, tint.g, tint.b, clampf(0.58 * intensity, 0.25, 0.88))
		_spotlight_ring_mat.emission = tint.lightened(0.18)
		_spotlight_ring_mat.emission_energy_multiplier = 1.15 * intensity


func clear_active_perch_spotlight() -> void:
	if _spotlight_root != null:
		_spotlight_root.visible = false


func pulse_basket_shockwave(reduced_motion: bool = false) -> void:
	if reduced_motion or _basket_shockwave_ring == null or not visible:
		return
	_basket_shockwave_timer = 0.65
	_basket_shockwave_ring.visible = true
	_basket_shockwave_ring.scale = Vector3.ONE * 0.45


func trigger_quota_confetti(reduced_motion: bool = false) -> void:
	if reduced_motion or not visible:
		return
	_confetti_active = true
	_confetti_elapsed = 0.0
	for idx in _confetti_pieces.size():
		var item := _confetti_pieces[idx] as Dictionary
		var node := item["node"] as MeshInstance3D
		var angle := float(idx) * 2.39996
		var radial := 1.45 + float(idx % 5) * 0.52
		node.visible = true
		node.position = BASKET_WORLD + Vector3(0.0, 0.55, 0.0)
		item["vel"] = Vector3(cos(angle) * radial, 4.2 + float(idx % 4) * 0.85, sin(angle) * radial)


func _process(delta: float) -> void:
	if not visible:
		return
	_elapsed += delta
	if _backdrop_quad != null and is_inside_tree():
		var cam := get_viewport().get_camera_3d()
		if cam != null and is_instance_valid(cam):
			var back_dist := 98.0 if cam.projection == Camera3D.PROJECTION_PERSPECTIVE else 60.5
			_backdrop_quad.global_transform = Transform3D(
				cam.global_transform.basis,
				cam.global_position - cam.global_transform.basis.z * back_dist,
			)
	if _disco_ball != null and _disco_root != null and _disco_root.visible:
		_disco_ball.rotation.y = fmod(_disco_ball.rotation.y + delta * (2.6 if _fever_active else 0.75), TAU)
	if _fever_active:
		for i in _disco_floor_dots.size():
			var dot := _disco_floor_dots[i]
			var a := _elapsed * 1.65 + float(i) * (TAU / float(_disco_floor_dots.size()))
			var r := 3.6 + sin(_elapsed * 2.2 + float(i)) * 1.8
			dot.position = Vector3(cos(a) * r, 0.036, sin(a) * (r * 0.72))
	if _goose_head_pivot != null and _goose_bouncer_root != null and _goose_bouncer_root.visible:
		_goose_head_pivot.rotation.y = sin(_elapsed * 1.4) * 0.28
	if _trophy_egg != null and _trophy_plinth_root != null and _trophy_plinth_root.visible:
		_trophy_egg.rotation.y = fmod(_trophy_egg.rotation.y + delta * 0.9, TAU)
		_trophy_egg.position.y = 1.18 + sin(_elapsed * 2.4) * 0.04
	if _farmer_rec_dot != null and _farmer_screen_root != null and _farmer_screen_root.visible:
		_farmer_rec_dot.visible = sin(_elapsed * 5.5) > -0.2
	if _spotlight_root != null and _spotlight_root.visible:
		if _spotlight_outer_ring != null:
			var sp_pulse := 1.0 + sin(_elapsed * 6.5) * 0.055
			_spotlight_outer_ring.scale = Vector3(sp_pulse, 1.0, sp_pulse)
		if _spotlight_inner_ring != null:
			_spotlight_inner_ring.rotation.y = fmod(_spotlight_inner_ring.rotation.y + delta * 1.4, TAU)
	if _basket_shockwave_timer > 0.0 and _basket_shockwave_ring != null:
		_basket_shockwave_timer = maxf(0.0, _basket_shockwave_timer - delta)
		var prog := 1.0 - (_basket_shockwave_timer / 0.65)
		_basket_shockwave_ring.scale = Vector3.ONE * lerpf(0.45, 2.85, prog)
		if _basket_shockwave_mat != null:
			_basket_shockwave_mat.albedo_color.a = (1.0 - prog) * 0.72
		if _basket_shockwave_timer <= 0.0:
			_basket_shockwave_ring.visible = false
	for m_i in _dust_motes.size():
		var mote := _dust_motes[m_i]
		if mote != null and is_instance_valid(mote):
			var orig := _dust_mote_origins[m_i]
			mote.position = orig + Vector3(
				sin(_elapsed * 0.48 + float(m_i) * 1.3) * 0.38,
				sin(_elapsed * 0.62 + float(m_i) * 0.9) * 0.24,
				cos(_elapsed * 0.41 + float(m_i) * 1.7) * 0.32,
			)

	if _confetti_active:
		_confetti_elapsed += delta
		var any_alive := false
		for item_val in _confetti_pieces:
			var item := item_val as Dictionary
			var node := item["node"] as MeshInstance3D
			if not node.visible:
				continue
			var vel := item["vel"] as Vector3
			vel.y -= 9.2 * delta
			vel.x *= (1.0 - delta * 1.4)
			vel.z *= (1.0 - delta * 1.4)
			item["vel"] = vel
			node.position += vel * delta
			node.rotation += Vector3(4.5, 6.2, 3.8) * delta
			if node.position.y <= 0.05 or _confetti_elapsed >= 1.85:
				node.visible = false
			else:
				any_alive = true
		if not any_alive:
			_confetti_active = false


func _build_disco_ball_prop() -> void:
	_disco_root = Node3D.new()
	_disco_root.name = "CluckFeverDiscoRig"
	_disco_root.visible = false
	add_child(_disco_root)

	var chrome := _mat(Color("eef4f8"), 0.16, 0.88)
	chrome.emission_enabled = true
	chrome.emission = Color("ffd6f5")
	chrome.emission_energy_multiplier = 0.28
	var brass := _mat(Color("d6ab54"), 0.34, 0.58)

	_cyl(_disco_root, "DiscoRod", 0.025, 0.55, Vector3(0.0, 3.55, 0.0), brass)
	_disco_ball = Node3D.new()
	_disco_ball.position = Vector3(0.0, 3.12, 0.0)
	_disco_root.add_child(_disco_ball)
	var ball := MeshInstance3D.new()
	ball.mesh = ProceduralPrimitiveCache.sphere(0.38, 0.76, 12, 8)
	ball.material_override = chrome
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_disco_ball.add_child(ball)

	var dot_colors: Array[Color] = [
		Color(1.0, 0.45, 0.82, 0.42),
		Color(0.45, 0.92, 0.98, 0.42),
		Color(1.0, 0.86, 0.38, 0.42),
		Color(0.62, 0.98, 0.68, 0.42),
	]
	var dot_quad := QuadMesh.new()
	dot_quad.size = Vector2(0.85, 0.85)
	for i in 8:
		var d_mat := ShaderMaterial.new()
		d_mat.shader = ContactShadowShader
		d_mat.set_shader_parameter("shadow_color", dot_colors[i % dot_colors.size()])
		d_mat.set_shader_parameter("softness", 0.85)
		var dot := MeshInstance3D.new()
		dot.mesh = dot_quad
		dot.material_override = d_mat
		dot.rotation_degrees.x = -90.0
		dot.visible = false
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dot)
		_disco_floor_dots.append(dot)


func _build_security_goose_prop() -> void:
	_goose_bouncer_root = Node3D.new()
	_goose_bouncer_root.name = "SecurityBouncerGoose"
	_goose_bouncer_root.position = Vector3(-10.10, 0.0, 5.75)
	_goose_bouncer_root.rotation_degrees.y = 112.0
	_goose_bouncer_root.visible = false
	add_child(_goose_bouncer_root)

	var white_plush := _mat(Color("f4f1e8"), 0.88, 0.0)
	var orange_beak := _mat(Color("eb8a34"), 0.48, 0.06)
	var shades_black := _mat(Color("141a1f"), 0.18, 0.62)
	var tie_red := _mat(Color("c43c35"), 0.68, 0.0)
	var vest_navy := _mat(Color("1e2f42"), 0.72, 0.0)

	# Chunky goose torso, webbed feet, security vest, long neck, sunglasses & tie!
	_sphere(_goose_bouncer_root, "GooseBody", 0.42, Vector3(0.0, 0.56, 0.0), white_plush).scale = Vector3(0.92, 1.05, 1.28)
	_sphere(_goose_bouncer_root, "GooseVest", 0.43, Vector3(0.0, 0.58, 0.04), vest_navy).scale = Vector3(0.94, 0.78, 0.85)
	_box(_goose_bouncer_root, "GooseTie", Vector3(0.10, 0.30, 0.05), Vector3(0.0, 0.62, 0.43), tie_red)
	for side_x in [-0.16, 0.16]:
		_cyl(_goose_bouncer_root, "GooseLeg", 0.045, 0.34, Vector3(side_x, 0.18, 0.0), orange_beak)
		_box(_goose_bouncer_root, "GooseWebFoot", Vector3(0.18, 0.04, 0.24), Vector3(side_x, 0.02, 0.06), orange_beak)

	_goose_head_pivot = Node3D.new()
	_goose_head_pivot.position = Vector3(0.0, 0.88, 0.24)
	_goose_bouncer_root.add_child(_goose_head_pivot)
	_cyl(_goose_head_pivot, "GooseNeck", 0.12, 0.56, Vector3(0.0, 0.26, 0.0), white_plush)
	_sphere(_goose_head_pivot, "GooseHead", 0.19, Vector3(0.0, 0.58, 0.04), white_plush)
	_box(_goose_head_pivot, "GooseShades", Vector3(0.32, 0.085, 0.12), Vector3(0.0, 0.61, 0.18), shades_black)
	_box(_goose_head_pivot, "GooseBill", Vector3(0.16, 0.08, 0.24), Vector3(0.0, 0.54, 0.26), orange_beak)


func _build_espresso_iv_stand() -> void:
	_iv_drip_root = Node3D.new()
	_iv_drip_root.name = "EspressoIVStandProp"
	_iv_drip_root.position = Vector3(-10.25, 0.0, -2.55)
	_iv_drip_root.visible = false
	add_child(_iv_drip_root)

	var chrome := _mat(Color("cad4d8"), 0.26, 0.72)
	var coffee_bag := _mat(Color("b86f35"), 0.38, 0.10)
	coffee_bag.emission_enabled = true
	coffee_bag.emission = Color("d98c45")
	coffee_bag.emission_energy_multiplier = 0.25

	_cyl(_iv_drip_root, "IVBase", 0.28, 0.05, Vector3(0.0, 0.03, 0.0), chrome)
	_cyl(_iv_drip_root, "IVPole", 0.032, 2.05, Vector3(0.0, 1.05, 0.0), chrome)
	_box(_iv_drip_root, "IVCrossbar", Vector3(0.52, 0.035, 0.035), Vector3(0.0, 2.04, 0.0), chrome)
	for side_x in [-0.18, 0.18]:
		_box(_iv_drip_root, "EspressoBag", Vector3(0.16, 0.28, 0.09), Vector3(side_x, 1.84, 0.0), coffee_bag)


func _build_gold_trophy_plinth() -> void:
	_trophy_plinth_root = Node3D.new()
	_trophy_plinth_root.name = "GoldGooseTrophyPlinth"
	_trophy_plinth_root.position = Vector3(7.45, 0.0, -6.85)
	_trophy_plinth_root.visible = false
	add_child(_trophy_plinth_root)

	var marble := _mat(Color("e8e1cf"), 0.45, 0.08)
	var gold_24k := _mat(Color("ffd24d"), 0.22, 0.82)
	gold_24k.emission_enabled = true
	gold_24k.emission = Color("ffbe3b")
	gold_24k.emission_energy_multiplier = 0.32
	var velvet_red := _mat(Color("9e2f34"), 0.78, 0.0)

	_cyl(_trophy_plinth_root, "PlinthColumn", 0.34, 0.92, Vector3(0.0, 0.46, 0.0), marble)
	_cyl(_trophy_plinth_root, "PlinthCap", 0.38, 0.08, Vector3(0.0, 0.94, 0.0), gold_24k)
	_trophy_egg = Node3D.new()
	_trophy_egg.position = Vector3(0.0, 1.18, 0.0)
	_trophy_plinth_root.add_child(_trophy_egg)
	var egg_mesh := _sphere(_trophy_egg, "GoldenEggTrophy", 0.22, Vector3.ZERO, gold_24k)
	egg_mesh.scale = Vector3(0.86, 1.24, 0.86)

	for sx in [-0.62, 0.62]:
		_cyl(_trophy_plinth_root, "VelvetPost", 0.035, 0.78, Vector3(sx, 0.39, 0.58), gold_24k)
	_box(_trophy_plinth_root, "VelvetRope", Vector3(1.24, 0.055, 0.055), Vector3(0.0, 0.64, 0.58), velvet_red)


func _build_turbo_stamp_press() -> void:
	_turbo_stamp_root = Node3D.new()
	_turbo_stamp_root.name = "TurboStampPressProp"
	_turbo_stamp_root.position = Vector3(8.75, 1.12, 4.42)
	_turbo_stamp_root.visible = false
	add_child(_turbo_stamp_root)

	var brass := _mat(Color("d9aa4e"), 0.30, 0.68)
	var crimson := _mat(Color("b53f38"), 0.55, 0.12)
	_box(_turbo_stamp_root, "PressBase", Vector3(0.46, 0.08, 0.46), Vector3(0.0, 0.04, 0.0), brass)
	_box(_turbo_stamp_root, "PressArch", Vector3(0.10, 0.48, 0.38), Vector3(0.0, 0.28, -0.12), crimson)
	_cyl(_turbo_stamp_root, "PressPiston", 0.11, 0.26, Vector3(0.0, 0.32, 0.04), brass)


func _build_boss_stage_props() -> void:
	# 1. Peering Fox Window Eyes (Shift 3 / 9)
	_fox_window_eyes_root = Node3D.new()
	_fox_window_eyes_root.name = "BossFoxWindowEyes"
	_fox_window_eyes_root.visible = false
	add_child(_fox_window_eyes_root)
	var eye_mat := _mat(Color("ffb838"), 0.2)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color("ffaa2b")
	eye_mat.emission_energy_multiplier = 1.6
	for wx in [-1.80, 5.50]:
		for ex in [-0.11, 0.11]:
			var eye := _sphere(_fox_window_eyes_root, "FoxEye", 0.055, Vector3(wx + ex, 1.48, -8.58), eye_mat)
			eye.scale = Vector3(1.2, 0.72, 0.4)

	# 2. Rooster Micro-Blitz Spotlight Cone (Shift 6)
	var cone_mat := ShaderMaterial.new()
	cone_mat.shader = SunbeamShader
	cone_mat.set_shader_parameter("light_color", Color(1.0, 0.44, 0.34, 0.18))
	cone_mat.set_shader_parameter("slat_count", 0.0)
	cone_mat.set_shader_parameter("edge_softness", 0.34)
	cone_mat.set_shader_parameter("length_falloff", 0.95)
	var cone_quad := QuadMesh.new()
	cone_quad.size = Vector2(2.35, 3.25)
	_rooster_blitz_cone = MeshInstance3D.new()
	_rooster_blitz_cone.name = "RoosterBlitzSpotlight"
	_rooster_blitz_cone.mesh = cone_quad
	_rooster_blitz_cone.material_override = cone_mat
	_rooster_blitz_cone.rotation_degrees = Vector3(0.0, 45.0, 0.0)
	_rooster_blitz_cone.visible = false
	_rooster_blitz_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rooster_blitz_cone)

	# 3. Farmer's Harvest Broadcast Screen (Shift 9)
	_farmer_screen_root = Node3D.new()
	_farmer_screen_root.name = "FarmerHarvestScreen"
	_farmer_screen_root.position = Vector3(-1.80, 2.55, -8.42)
	_farmer_screen_root.visible = false
	add_child(_farmer_screen_root)
	var bezel := _box(_farmer_screen_root, "ScreenBezel", Vector3(3.45, 1.15, 0.14), Vector3.ZERO, _mat(Color("1c262b"), 0.55, 0.25))
	Signage.add_panel(
		bezel,
		"FarmerLiveCopy",
		"FARMER LIVE  //  HARVEST AUDIT",
		Vector3(0.0, 0.0, 0.08),
		Vector2(3.15, 0.72),
		Color("2b1818"),
		Color("ffd678"),
		Vector3.ZERO,
		18,
		0.0052,
		&"primary",
		&"room",
	)
	var rec_mat := _mat(Color("ff4444"), 0.2)
	rec_mat.emission_enabled = true
	rec_mat.emission = Color("ff3b3b")
	rec_mat.emission_energy_multiplier = 1.8
	_farmer_rec_dot = _sphere(_farmer_screen_root, "FarmerRecDot", 0.075, Vector3(-1.45, 0.38, 0.10), rec_mat)


func _build_confetti_pool() -> void:
	var colors: Array[Color] = [
		Color("ffd859"),
		Color("7ef2b3"),
		Color("6fd4e8"),
		Color("ff7ec4"),
		Color("ffab5e"),
	]
	var c_mesh := BoxMesh.new()
	c_mesh.size = Vector3(0.14, 0.03, 0.22)
	for i in 24:
		var m := StandardMaterial3D.new()
		var col := colors[i % colors.size()]
		m.albedo_color = col
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 0.55
		var inst := MeshInstance3D.new()
		inst.mesh = c_mesh
		inst.material_override = m
		inst.visible = false
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(inst)
		_confetti_pieces.append({"node": inst, "vel": Vector3.ZERO})


func _build_living_backdrop() -> void:
	_backdrop_quad = MeshInstance3D.new()
	_backdrop_quad.name = "TributeLivingBackdrop"
	var qm := QuadMesh.new()
	qm.size = Vector2(140.0, 92.0)
	_backdrop_quad.mesh = qm
	_backdrop_mat = ShaderMaterial.new()
	_backdrop_mat.shader = BackdropShader
	_backdrop_quad.material_override = _backdrop_mat
	_backdrop_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_backdrop_quad.position = Vector3(-16.0, -13.0, -18.0)
	add_child(_backdrop_quad)


func _build_warm_sisal_runners() -> void:
	_warm_runners_root = Node3D.new()
	_warm_runners_root.name = "WarmSisalAisleRunners"
	add_child(_warm_runners_root)

	# Full-room painterly woven oatmeal-honey studio carpet over the cold gray office slab!
	var carpet_mesh := PlaneMesh.new()
	carpet_mesh.size = Vector2(23.72, 17.72)
	var carpet_inst := MeshInstance3D.new()
	carpet_inst.name = "WarmTabletopBoucleCarpet"
	carpet_inst.mesh = carpet_mesh
	carpet_inst.position = Vector3(0.0, 0.008, 0.0)
	var carpet_mat := ShaderMaterial.new()
	carpet_mat.shader = WarmCarpetShader
	carpet_inst.material_override = carpet_mat
	carpet_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_warm_runners_root.add_child(carpet_inst)

	var runner_velvet := _mat(Color("2b1d1b"), 0.86)
	var border := _mat(Color("d6ac56"), 0.42, 0.45)
	_box(_warm_runners_root, "CentralSisalRunner", Vector3(15.6, 0.012, 1.12), Vector3(0.2, 0.015, 0.12), runner_velvet)
	_box(_warm_runners_root, "CentralRunnerTrimN", Vector3(15.7, 0.014, 0.055), Vector3(0.2, 0.016, -0.45), border)
	_box(_warm_runners_root, "CentralRunnerTrimS", Vector3(15.7, 0.014, 0.055), Vector3(0.2, 0.016, 0.69), border)

	# Floating sunlit golden dust motes drifting across the diorama!
	_dust_motes.clear()
	_dust_mote_origins.clear()
	var mote_mat := StandardMaterial3D.new()
	mote_mat.albedo_color = Color(1.0, 0.91, 0.62, 0.62)
	mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mote_mesh := SphereMesh.new()
	mote_mesh.radius = 0.036
	mote_mesh.height = 0.072
	mote_mesh.radial_segments = 8
	mote_mesh.rings = 4
	for m_idx in 16:
		var mx := -7.5 + float(m_idx % 6) * 3.0 + float(m_idx % 2) * 0.7
		var my := 1.15 + float(m_idx % 4) * 0.48
		var mz := -4.8 + float(m_idx / 6) * 3.8
		var mote := MeshInstance3D.new()
		mote.name = "GoldenDustMote_%02d" % m_idx
		mote.mesh = mote_mesh
		mote.position = Vector3(mx, my, mz)
		mote.material_override = mote_mat
		mote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_warm_runners_root.add_child(mote)
		_dust_motes.append(mote)
		_dust_mote_origins.append(mote.position)


func _build_shredder_prop() -> void:
	_shredder_prop_root = Node3D.new()
	_shredder_prop_root.name = "ExecutiveClaimShredder"
	_shredder_prop_root.position = Vector3(8.15, 0.0, 5.35)
	add_child(_shredder_prop_root)
	var bin_dark := _mat(Color("283842"), 0.65, 0.22)
	var brass := _mat(Color("d9ae55"), 0.34, 0.62)
	var paper := _mat(Color("f7f0de"), 0.88)
	_box(_shredder_prop_root, "ShredderBin", Vector3(0.62, 0.72, 0.48), Vector3(0.0, 0.36, 0.0), bin_dark)
	_box(_shredder_prop_root, "ShredderHead", Vector3(0.68, 0.18, 0.52), Vector3(0.0, 0.78, 0.0), brass)
	_box(_shredder_prop_root, "ShredderSlot", Vector3(0.46, 0.03, 0.08), Vector3(0.0, 0.88, 0.0), _mat(Color("12191e"), 0.9))
	for s_i in 3:
		var strip := _box(_shredder_prop_root, "PaperStrip_%d" % s_i, Vector3(0.08, 0.18, 0.02), Vector3(-0.14 + float(s_i) * 0.14, 0.95, 0.0), paper)
		strip.rotation_degrees.z = -12.0 + float(s_i) * 12.0


func _build_active_perch_spotlight() -> void:
	_spotlight_root = Node3D.new()
	_spotlight_root.name = "ActivePerchTheaterSpotlight"
	_spotlight_root.visible = false
	add_child(_spotlight_root)

	_spotlight_cone_mat = ShaderMaterial.new()
	_spotlight_cone_mat.shader = SunbeamShader
	_spotlight_cone_mat.set_shader_parameter("beam_color", Color(1.0, 0.88, 0.45, 0.22))
	_spotlight_cone_mat.set_shader_parameter("vertical_fade", 1.35)
	_spotlight_cone_mat.set_shader_parameter("edge_softness", 0.72)

	var cone := MeshInstance3D.new()
	cone.name = "SpotlightCone"
	cone.mesh = ProceduralPrimitiveCache.cylinder(0.42, 1.15, 2.95, 18)
	cone.position = Vector3(0.0, 1.48, 0.0)
	cone.material_override = _spotlight_cone_mat
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spotlight_root.add_child(cone)

	_spotlight_ring_mat = StandardMaterial3D.new()
	_spotlight_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spotlight_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_spotlight_ring_mat.albedo_color = Color(1.0, 0.86, 0.38, 0.72)
	_spotlight_ring_mat.emission_enabled = true
	_spotlight_ring_mat.emission = Color("ffe278")
	_spotlight_ring_mat.emission_energy_multiplier = 1.35
	_spotlight_ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	_spotlight_outer_ring = MeshInstance3D.new()
	_spotlight_outer_ring.name = "SpotlightOuterHalo"
	var outer_torus := TorusMesh.new()
	outer_torus.inner_radius = 1.02
	outer_torus.outer_radius = 1.14
	outer_torus.rings = 36
	outer_torus.ring_segments = 10
	_spotlight_outer_ring.mesh = outer_torus
	_spotlight_outer_ring.position = Vector3(0.0, 0.044, 0.0)
	_spotlight_outer_ring.material_override = _spotlight_ring_mat
	_spotlight_outer_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spotlight_root.add_child(_spotlight_outer_ring)

	_spotlight_inner_ring = MeshInstance3D.new()
	_spotlight_inner_ring.name = "SpotlightInnerHalo"
	var inner_torus := TorusMesh.new()
	inner_torus.inner_radius = 0.68
	inner_torus.outer_radius = 0.75
	inner_torus.rings = 28
	inner_torus.ring_segments = 8
	_spotlight_inner_ring.mesh = inner_torus
	_spotlight_inner_ring.position = Vector3(0.0, 0.048, 0.0)
	_spotlight_inner_ring.material_override = _spotlight_ring_mat
	_spotlight_inner_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spotlight_root.add_child(_spotlight_inner_ring)

	_basket_shockwave_mat = StandardMaterial3D.new()
	_basket_shockwave_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_basket_shockwave_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_basket_shockwave_mat.albedo_color = Color(0.55, 0.98, 0.78, 0.72)
	_basket_shockwave_mat.emission_enabled = true
	_basket_shockwave_mat.emission = Color("8ef5c4")
	_basket_shockwave_mat.emission_energy_multiplier = 1.65
	_basket_shockwave_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	_basket_shockwave_ring = MeshInstance3D.new()
	_basket_shockwave_ring.name = "BasketQuotaShockwaveRing"
	var sw_torus := TorusMesh.new()
	sw_torus.inner_radius = 0.88
	sw_torus.outer_radius = 1.08
	sw_torus.rings = 36
	sw_torus.ring_segments = 10
	_basket_shockwave_ring.mesh = sw_torus
	_basket_shockwave_ring.position = Vector3(BASKET_WORLD.x, 0.12, BASKET_WORLD.z)
	_basket_shockwave_ring.material_override = _basket_shockwave_mat
	_basket_shockwave_ring.visible = false
	_basket_shockwave_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_basket_shockwave_ring)


func _sync_desk_plaques(run_state: TributeRunState, office: Node) -> void:
	if office == null or office.get("_simulation") == null:
		return
	var sim: Object = office.get("_simulation")
	for d_i in 6:
		var d_pos: Vector3 = office.call("desk_world_position", d_i) as Vector3
		if not _desk_plaques.has(d_i):
			var holder := Node3D.new()
			holder.name = "DeskBrassPlaque_%d" % d_i
			holder.position = d_pos + Vector3(0.24, 0.42, 0.76)
			holder.rotation_degrees = Vector3(-28.0, 26.0, 0.0)
			add_child(holder)
			var b_mat := _mat(Color("c99e4c"), 0.32, 0.55)
			var backing := _box(holder, "Backing", Vector3(1.88, 0.36, 0.05), Vector3.ZERO, b_mat)
			var lbl := Label3D.new()
			lbl.position = Vector3(0.0, 0.0, 0.034)
			lbl.pixel_size = 0.0038
			lbl.font_size = 36
			lbl.outline_size = 11
			lbl.modulate = Color("fff8e2")
			lbl.outline_modulate = Color("14100b")
			backing.add_child(lbl)
			_desk_plaques[d_i] = {"holder": holder, "lbl": lbl, "mat": b_mat}
		var entry: Dictionary = _desk_plaques[d_i] as Dictionary
		var h_node := entry["holder"] as Node3D
		h_node.position = d_pos + Vector3(0.24, 0.42, 0.76)
		h_node.rotation_degrees = Vector3(-28.0, 26.0, 0.0)
		var l_node := entry["lbl"] as Label3D
		var b_mat_ref := entry.get("mat") as StandardMaterial3D
		var occupant: ChickenState = null
		for w_val in sim.workers:
			var cand := w_val as ChickenState
			if cand != null and cand.employed and cand.desk_index == d_i:
				occupant = cand
				break
		if occupant == null:
			h_node.visible = false
		else:
			h_node.visible = true
			var arch: Dictionary = Defs.HEN_ARCHETYPES.get(occupant.id, {}) as Dictionary
			var suit_lbl := String(arch.get("suit_label", "AMBER"))
			var suit_col := Color(String(arch.get("color", "f0a824")))
			if b_mat_ref != null:
				b_mat_ref.albedo_color = suit_col.darkened(0.32)
			var pips := TributeRunState.stress_pips_for_value(occupant.stress)
			var pip_str := "○○○"
			var txt_col := Color("fff8e6")
			if pips == 1:
				pip_str = "●○○"
				txt_col = Color("ffe699")
			elif pips == 2:
				pip_str = "●●○"
				txt_col = Color("ffba66")
			elif pips >= 3:
				pip_str = "●●●!"
				txt_col = Color("ff7575")
			l_node.modulate = txt_col
			l_node.text = "%s · %s [%s]" % [suit_lbl, occupant.display_name.to_upper(), pip_str]


func _mat(col: Color, rough: float = 0.75, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


func _box(parent: Node3D, n: String, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.name = n
	i.mesh = ProceduralPrimitiveCache.box(size)
	i.position = pos
	i.material_override = mat
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(i)
	return i


func _cyl(parent: Node3D, n: String, r: float, h: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.name = n
	i.mesh = ProceduralPrimitiveCache.cylinder(r, r, h, 12)
	i.position = pos
	i.material_override = mat
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(i)
	return i


func _sphere(parent: Node3D, n: String, r: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.name = n
	i.mesh = ProceduralPrimitiveCache.sphere(r, r * 2.0, 12, 8)
	i.position = pos
	i.material_override = mat
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(i)
	return i
