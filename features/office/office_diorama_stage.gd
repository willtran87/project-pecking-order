class_name OfficeDioramaStage
extends Node3D

## Builds the tabletop museum cutaway plinth, northwest exterior farm pasture,
## window sunbeam shafts + Venetian-blind floor gobos, and furniture contact shadows.
## Purely visual, collision-free, navigation-free, and gl_compatibility safe.

const ContactShadowShader := preload("res://assets/shaders/contact_shadow.gdshader")
const SunbeamGoboShader := preload("res://assets/shaders/sunbeam_gobo.gdshader")
const Signage := preload("res://features/office/environmental_signage.gd")

const WINDOW_X_POSITIONS: Array[float] = [-9.1, -5.45, -1.8, 1.85, 5.5, 9.15]

var office: Node
var _sunbeam_material: ShaderMaterial
var _gobo_material: ShaderMaterial
var _west_04_sun_nodes: Array[Node3D] = []
var _west_05_sun_nodes: Array[Node3D] = []
var _externalities_root: Node3D
var _windmill_blades: Node3D
var _elapsed := 0.0
var _target_sun_color := Color(1.0, 0.89, 0.65, 0.115)
var _current_sun_color := Color(1.0, 0.89, 0.65, 0.115)
var _reduced_motion := false


func configure(owner_office: Node) -> void:
	office = owner_office
	name = "OfficeDioramaStage"
	set_meta(&"visual_only", true)
	set_meta(&"collision_free", true)
	set_meta(&"navigation_free", true)
	_build_walnut_cutaway_plinth()
	_build_exterior_farm_terrace()
	_build_window_sunbeams_and_gobos()
	_build_room_contact_shadows()
	if office != null and office.get("_simulation") != null:
		var sim: Object = office.get("_simulation")
		if sim.has_signal("snapshot_changed"):
			sim.connect("snapshot_changed", _on_snapshot_changed)
		if sim.has_method("snapshot"):
			_on_snapshot_changed(sim.call("snapshot") as Dictionary)


func _process(delta: float) -> void:
	_elapsed += delta
	if office != null and office.has_method("_prefers_reduced_motion"):
		_reduced_motion = bool(office.call("_prefers_reduced_motion"))
	if _windmill_blades != null and not _reduced_motion:
		_windmill_blades.rotation.z = fmod(_windmill_blades.rotation.z - delta * 0.65, TAU)
	var blend := 1.0 - exp(-delta * 3.0)
	_current_sun_color = _current_sun_color.lerp(_target_sun_color, blend)
	if _sunbeam_material != null:
		_sunbeam_material.set_shader_parameter("light_color", _current_sun_color)
	if _gobo_material != null:
		var gobo_col := Color(
			_current_sun_color.r,
			_current_sun_color.g,
			_current_sun_color.b,
			_current_sun_color.a * 0.82
		)
		_gobo_material.set_shader_parameter("light_color", gobo_col)


func _on_snapshot_changed(snapshot: Dictionary) -> void:
	var cap := int(snapshot.get("office_capacity", 4))
	for n in _west_04_sun_nodes:
		if is_instance_valid(n):
			n.visible = cap >= 5
	for n in _west_05_sun_nodes:
		if is_instance_valid(n):
			n.visible = cap >= 6

	var day_num := int(snapshot.get("day", 1))
	var total_eggs := int(snapshot.get("eggs_total", snapshot.get("eggs_today", 0)))
	if _externalities_root != null:
		_externalities_root.visible = day_num >= 3 or total_eggs >= 18

	var overtime := bool(snapshot.get("overtime_enabled", false))
	var minute := float(snapshot.get("minute_of_day", 540.0))
	var day_t := clampf(inverse_lerp(480.0, 1020.0, minute), 0.0, 1.0)
	if overtime:
		_target_sun_color = Color(0.95, 0.48, 0.38, 0.075)
	elif day_t < 0.42:
		# Crisp golden morning pasture sun
		_target_sun_color = Color(1.0, 0.90, 0.66, 0.125).lerp(Color(0.99, 0.93, 0.78, 0.105), day_t / 0.42)
	else:
		# Warm late-afternoon amber harvest glow
		var aft_t := (day_t - 0.42) / 0.58
		_target_sun_color = Color(0.99, 0.93, 0.78, 0.105).lerp(Color(0.98, 0.72, 0.44, 0.135), aft_t)


func _build_walnut_cutaway_plinth() -> void:
	var plinth := Node3D.new()
	plinth.name = "TabletopWalnutPlinth"
	add_child(plinth)

	var walnut_dark := _matte_material(Color("2d211a"), 0.64, 0.04)
	var walnut_mid := _matte_material(Color("433024"), 0.56, 0.06)
	var brass_trim := _matte_material(Color("c99e52"), 0.34, 0.62)
	var felt_base := _matte_material(Color("192428"), 0.95, 0.0)

	# Upper molded walnut lip framing the floor slab
	_box(plinth, "PlinthUpperTier", Vector3(24.76, 0.28, 18.76), Vector3(0.0, -0.32, 0.0), walnut_mid)
	# Stepped museum base
	_box(plinth, "PlinthLowerTier", Vector3(25.32, 0.36, 19.32), Vector3(0.0, -0.62, 0.0), walnut_dark)
	_box(plinth, "PlinthFeltPad", Vector3(25.56, 0.08, 19.56), Vector3(0.0, -0.83, 0.0), felt_base)

	# Gleaming brass inlay strips along the visible front (+Z) and right (+X) bevels
	_box(plinth, "BrassFrontBead", Vector3(24.84, 0.045, 0.055), Vector3(0.0, -0.21, 9.40), brass_trim)
	_box(plinth, "BrassRightBead", Vector3(0.055, 0.045, 18.84), Vector3(12.40, -0.21, 0.0), brass_trim)

	# Four corner brass miter brackets
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(
				plinth,
				"BrassCornerCap",
				Vector3(0.46, 0.30, 0.46),
				Vector3(sx * 12.22, -0.32, sz * 9.22),
				brass_trim,
			)

	# Front-center museum diorama plaque
	var plaque_backing := _box(
		plinth,
		"DioramaBrassPlaque",
		Vector3(4.20, 0.24, 0.08),
		Vector3(2.20, -0.56, 9.68),
		brass_trim,
	)
	Signage.add_panel(
		plaque_backing,
		"DioramaPlaqueCopy",
		"CORNFIELDS MUTUAL  ·  DEPT. 4B",
		Vector3(0.0, 0.0, 0.046),
		Vector2(3.85, 0.18),
		Color("3b2a1d"),
		Color("f5e3b2"),
		Vector3.ZERO,
		15,
		0.0042,
		&"secondary",
		&"stencil",
	)


func _build_exterior_farm_terrace() -> void:
	# Strictly occupies z < -9.0 (behind BackWall) and x < -12.0 (behind LeftWall)
	# so east (x >= 13) and south (z >= 10) expansion parcels never intersect it.
	var farm := Node3D.new()
	farm.name = "ExteriorFarmTerrace"
	add_child(farm)

	var oat_turf := _matte_material(Color("6c8458"), 0.92)
	var clover_patch := _matte_material(Color("5b754e"), 0.94)
	var dirt_lane := _matte_material(Color("8c7352"), 0.90)
	var fence_wood := _matte_material(Color("cbb386"), 0.78)
	var barn_red := _matte_material(Color("98473c"), 0.72)
	var barn_trim := _matte_material(Color("eae2ce"), 0.74)
	var roof_slate := _matte_material(Color("3c3735"), 0.68)
	var silo_tin := _matte_material(Color("9aa5a4"), 0.42, 0.38)
	var hay_gold := _matte_material(Color("d6ae5c"), 0.86)
	var pine_dark := _matte_material(Color("3f6148"), 0.86)
	var pine_light := _matte_material(Color("527856"), 0.84)
	var trunk_mat := _matte_material(Color("5c4332"), 0.88)

	# North pasture strip (behind BackWall: z = -9.02 .. -12.10)
	_box(farm, "NorthPastureStrip", Vector3(27.2, 0.24, 3.10), Vector3(-1.35, -0.14, -10.55), oat_turf)
	_box(farm, "NorthEarthCutaway", Vector3(27.3, 0.56, 3.14), Vector3(-1.35, -0.54, -10.55), _matte_material(Color("38291f"), 0.72))

	# West pasture strip (behind LeftWall: x = -12.02 .. -14.85)
	_box(farm, "WestPastureStrip", Vector3(2.85, 0.24, 18.20), Vector3(-13.42, -0.14, 0.0), clover_patch)
	_box(farm, "WestEarthCutaway", Vector3(2.89, 0.56, 18.24), Vector3(-13.42, -0.54, 0.0), _matte_material(Color("38291f"), 0.72))
	_box(farm, "WestFarmTrack", Vector3(1.05, 0.025, 16.8), Vector3(-13.55, -0.01, 0.3), dirt_lane)

	# Split-rail wooden pasture fence along north and west outer rims
	for i in 11:
		var post_x := -13.8 + float(i) * 2.52
		_box(farm, "NorthFencePost_%02d" % i, Vector3(0.11, 0.78, 0.11), Vector3(post_x, 0.36, -11.75), fence_wood)
	_box(farm, "NorthFenceRailTop", Vector3(25.4, 0.075, 0.065), Vector3(-1.1, 0.58, -11.75), fence_wood)
	_box(farm, "NorthFenceRailMid", Vector3(25.4, 0.075, 0.065), Vector3(-1.1, 0.32, -11.75), fence_wood)

	for j in 7:
		var post_z := -8.6 + float(j) * 2.85
		_box(farm, "WestFencePost_%02d" % j, Vector3(0.11, 0.78, 0.11), Vector3(-14.55, 0.36, post_z), fence_wood)
	_box(farm, "WestFenceRailTop", Vector3(0.065, 0.075, 17.4), Vector3(-14.55, 0.58, 0.0), fence_wood)
	_box(farm, "WestFenceRailMid", Vector3(0.065, 0.075, 17.4), Vector3(-14.55, 0.32, 0.0), fence_wood)

	# Cozy Red Executive Barn & Grain Silo on the northwest knoll (x = -13.3, z = -10.5)
	var barn := Node3D.new()
	barn.name = "ExecutiveRedBarn"
	barn.position = Vector3(-13.15, 0.0, -10.45)
	barn.rotation_degrees.y = 14.0
	farm.add_child(barn)
	_box(barn, "BarnBody", Vector3(2.35, 1.85, 1.95), Vector3(0.0, 0.92, 0.0), barn_red)
	var roof_l := _box(barn, "BarnRoofL", Vector3(1.48, 0.14, 2.15), Vector3(-0.62, 2.14, 0.0), roof_slate)
	roof_l.rotation_degrees.z = 32.0
	var roof_r := _box(barn, "BarnRoofR", Vector3(1.48, 0.14, 2.15), Vector3(0.62, 2.14, 0.0), roof_slate)
	roof_r.rotation_degrees.z = -32.0
	_box(barn, "BarnLoftDoor", Vector3(0.56, 0.62, 0.08), Vector3(0.0, 1.42, 0.98), barn_trim)
	_box(barn, "BarnCrossTrimA", Vector3(0.52, 0.06, 0.09), Vector3(0.0, 1.42, 1.00), barn_red)

	var silo := _cylinder(farm, "ExecutiveGrainSilo", 0.68, 2.95, Vector3(-10.85, 1.46, -10.75), silo_tin)
	silo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sphere(farm, "ExecutiveSiloDome", 0.69, Vector3(-10.85, 2.94, -10.75), silo_tin)

	# Gentle farm windmill beside the east-north pasture
	var mill := Node3D.new()
	mill.name = "PastureWindmill"
	mill.position = Vector3(7.65, 0.0, -10.85)
	farm.add_child(mill)
	_cylinder(mill, "WindmillMast", 0.14, 3.15, Vector3(0.0, 1.56, 0.0), fence_wood)
	_windmill_blades = Node3D.new()
	_windmill_blades.name = "WindmillBlades"
	_windmill_blades.position = Vector3(0.0, 2.95, 0.18)
	mill.add_child(_windmill_blades)
	for b_idx in 4:
		var blade := _box(_windmill_blades, "Blade_%d" % b_idx, Vector3(0.16, 1.55, 0.04), Vector3.ZERO, barn_trim)
		blade.rotation_degrees.z = float(b_idx) * 90.0 + 22.0

	# Golden hay bales & stylized cypress/pine trees
	for hay_pos in [Vector3(-13.35, 0.28, -5.6), Vector3(-13.65, 0.28, -4.75), Vector3(3.4, 0.28, -10.55)]:
		var bale := _cylinder(farm, "HayBale", 0.42, 0.62, hay_pos, hay_gold)
		bale.rotation_degrees.z = 90.0
		bale.rotation_degrees.y = 28.0

	for tree_pos in [
		Vector3(-13.55, 0.0, -7.55),
		Vector3(-13.70, 0.0, 2.35),
		Vector3(-13.40, 0.0, 7.20),
		Vector3(-3.60, 0.0, -10.85),
		Vector3(10.35, 0.0, -10.65),
	]:
		var tree := Node3D.new()
		tree.position = tree_pos
		farm.add_child(tree)
		_cylinder(tree, "Trunk", 0.13, 0.68, Vector3(0.0, 0.34, 0.0), trunk_mat)
		_sphere(tree, "CanopyLower", 0.68, Vector3(0.0, 1.02, 0.0), pine_dark).scale = Vector3(1.0, 1.28, 1.0)
		_sphere(tree, "CanopyUpper", 0.48, Vector3(0.0, 1.66, 0.0), pine_light).scale = Vector3(1.0, 1.35, 1.0)

	# Satirical Environmental Externalities (visible from Day 3+ or 18+ eggs):
	# Cracked-shell dump crates tucked behind a cheerful greenwashing billboard!
	_externalities_root = Node3D.new()
	_externalities_root.name = "SatiricalExternalities"
	_externalities_root.visible = false
	farm.add_child(_externalities_root)
	var crate_mat := _matte_material(Color("8b7250"), 0.86)
	var shell_waste_mat := _matte_material(Color("e6dec8"), 0.82)
	var greenwash_mat := _matte_material(Color("3f7a5c"), 0.68)
	for c_idx in 3:
		var cx := -13.35 + float(c_idx % 2) * 0.48
		var cz := -1.85 + float(c_idx) * 0.78
		_box(_externalities_root, "ShellWasteCrate_%d" % c_idx, Vector3(0.68, 0.44, 0.62), Vector3(cx, 0.22, cz), crate_mat)
		_sphere(_externalities_root, "DiscardedShells_%d" % c_idx, 0.28, Vector3(cx, 0.48, cz), shell_waste_mat).scale = Vector3(1.1, 0.55, 1.0)
	var sign_board := _box(
		_externalities_root,
		"GreenwashBillboard",
		Vector3(0.10, 0.82, 2.25),
		Vector3(-12.72, 0.92, -1.10),
		greenwash_mat,
	)
	Signage.add_panel(
		sign_board,
		"GreenwashCopy",
		"100% NET-ZERO SHELLS*",
		Vector3(0.06, 0.04, 0.0),
		Vector2(1.98, 0.42),
		Color("3f7a5c"),
		Color("f2edd7"),
		Vector3(0.0, 90.0, 0.0),
		16,
		0.0046,
		&"utility",
		&"room",
	)


func _build_window_sunbeams_and_gobos() -> void:
	var sun_root := Node3D.new()
	sun_root.name = "WindowSunbeamsAndGobos"
	add_child(sun_root)

	_sunbeam_material = ShaderMaterial.new()
	_sunbeam_material.shader = SunbeamGoboShader
	_sunbeam_material.set_shader_parameter("light_color", _current_sun_color)
	_sunbeam_material.set_shader_parameter("slat_count", 0.0)
	_sunbeam_material.set_shader_parameter("edge_softness", 0.28)
	_sunbeam_material.set_shader_parameter("length_falloff", 1.45)
	_sunbeam_material.render_priority = 4

	_gobo_material = ShaderMaterial.new()
	_gobo_material.shader = SunbeamGoboShader
	_gobo_material.set_shader_parameter("light_color", Color(1.0, 0.89, 0.65, 0.095))
	_gobo_material.set_shader_parameter("slat_count", 6.0)
	_gobo_material.set_shader_parameter("edge_softness", 0.22)
	_gobo_material.set_shader_parameter("length_falloff", 1.0)
	_gobo_material.render_priority = -2

	var beam_quad := QuadMesh.new()
	beam_quad.size = Vector2(2.32, 3.15)

	var gobo_quad := QuadMesh.new()
	gobo_quad.size = Vector2(2.48, 3.10)

	for win_x in WINDOW_X_POSITIONS:
		var beam := MeshInstance3D.new()
		beam.name = "WindowSunbeam_%d" % roundi((win_x + 12.0) * 10.0)
		beam.mesh = beam_quad
		beam.material_override = _sunbeam_material
		beam.position = Vector3(win_x + 0.48, 1.02, -6.78)
		beam.rotation_degrees = Vector3(-52.0, 14.0, 0.0)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sun_root.add_child(beam)

		var gobo := MeshInstance3D.new()
		gobo.name = "WindowBlindGobo_%d" % roundi((win_x + 12.0) * 10.0)
		gobo.mesh = gobo_quad
		gobo.material_override = _gobo_material
		gobo.position = Vector3(win_x + 0.68, 0.022, -6.10)
		gobo.rotation_degrees = Vector3(-90.0, 12.0, 0.0)
		gobo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sun_root.add_child(gobo)

		if is_equal_approx(win_x, -5.45):
			_west_04_sun_nodes.append(beam)
			_west_04_sun_nodes.append(gobo)
		elif is_equal_approx(win_x, -9.1):
			_west_05_sun_nodes.append(beam)
			_west_05_sun_nodes.append(gobo)


func _build_room_contact_shadows() -> void:
	var shadows := Node3D.new()
	shadows.name = "FurnitureContactShadows"
	add_child(shadows)

	var box_shadow_mat := ShaderMaterial.new()
	box_shadow_mat.shader = ContactShadowShader
	box_shadow_mat.set_shader_parameter("shadow_color", Color(0.05, 0.04, 0.035, 0.34))
	box_shadow_mat.set_shader_parameter("box_roundness", Vector2(0.56, 0.56))
	box_shadow_mat.set_shader_parameter("softness", 0.58)
	box_shadow_mat.render_priority = -5

	var round_shadow_mat := ShaderMaterial.new()
	round_shadow_mat.shader = ContactShadowShader
	round_shadow_mat.set_shader_parameter("shadow_color", Color(0.05, 0.04, 0.035, 0.32))
	round_shadow_mat.set_shader_parameter("box_roundness", Vector2.ZERO)
	round_shadow_mat.set_shader_parameter("softness", 0.76)
	round_shadow_mat.render_priority = -5

	# Key room fixtures: [center_x, center_z, size_x, size_z, is_box]
	var fixtures := [
		[9.55, 5.35, 2.75, 2.70, true],    # Intake counter
		[9.40, -6.85, 3.05, 2.45, true],   # Executive egg basket plinth
		[10.25, 0.0, 1.85, 1.32, true],    # Copier
		[11.10, 0.58, 0.88, 0.88, false],  # Shred bin
		[-11.05, -3.15, 1.05, 0.98, true], # Water cooler
		[-11.28, 1.18, 1.15, 2.15, true],  # Breakroom sofa
		[-10.68, 1.18, 0.92, 0.92, false], # Breakroom pouf
		[-8.82, 1.55, 0.95, 0.95, false],  # Breakroom side table
		[8.20, -8.25, 1.32, 1.12, true],   # East file cabinet
		[10.70, -7.80, 0.92, 0.92, false], # East planter
	]
	for idx in fixtures.size():
		var f: Array = fixtures[idx]
		var q := QuadMesh.new()
		q.size = Vector2(float(f[2]), float(f[3]))
		var inst := MeshInstance3D.new()
		inst.name = "PropContactShadow_%02d" % idx
		inst.mesh = q
		inst.material_override = box_shadow_mat if bool(f[4]) else round_shadow_mat
		inst.position = Vector3(float(f[0]), 0.010, float(f[1]))
		inst.rotation_degrees.x = -90.0
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shadows.add_child(inst)


func _matte_material(color: Color, roughness: float = 0.84, metallic: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	return mat


func _box(parent: Node3D, node_name: String, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var inst := MeshInstance3D.new()
	inst.name = node_name
	inst.mesh = ProceduralPrimitiveCache.box(size)
	inst.position = pos
	inst.material_override = mat
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(inst)
	return inst


func _cylinder(parent: Node3D, node_name: String, radius: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var inst := MeshInstance3D.new()
	inst.name = node_name
	inst.mesh = ProceduralPrimitiveCache.cylinder(radius, radius, height, 14)
	inst.position = pos
	inst.material_override = mat
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(inst)
	return inst


func _sphere(parent: Node3D, node_name: String, radius: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var inst := MeshInstance3D.new()
	inst.name = node_name
	inst.mesh = ProceduralPrimitiveCache.sphere(radius, radius * 2.0, 12, 6)
	inst.position = pos
	inst.material_override = mat
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(inst)
	return inst
