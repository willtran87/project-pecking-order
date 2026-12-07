class_name OfficeFloorToys
extends Control

## Unified Continuous Incremental Coop HUD, Hub & Floor Toys Coordinator:
## - Consolidates top HUD into one clean single-row bar ($ Cash, +$/s, Eggs, Speed, Coop Hub [V], Settings)
## - Merges Flockwatch + Coop Upgrades into one cohesive 3-tab COOP HUB (UPGRADES · FLOCK · STATS)
## - Boots directly onto the running floor (no Mabel intro, no rigid shift/incident stops)
## - Keeps manual Pause (Space / Pause button) & 1x/3x/10x speed 100% under player control
## - Supports single-click hen peck boosts, Auto-Sweeper + cursor-sweep eggs, 2-slot desk inboxes & Fox raids

const Palette := preload("res://core/settings/semantic_color_palette.gd")
const SurfaceFinish := preload("res://features/office/office_surface_finish.gd")
const FloorToyActionsScript := preload("res://core/simulation/floor_toy_actions.gd")
const TributeRunDefsScript := preload("res://core/roguelike/tribute_run_defs.gd")
const TributeRunStateScript := preload("res://core/roguelike/tribute_run_state.gd")
const TributeRunHudScript := preload("res://features/roguelike/tribute_run_hud.gd")
const TributeStagePropsScript := preload("res://features/office/tribute_stage_props.gd")
static var _coop_plot_kit_scene: PackedScene
static var _cached_plot_frame_mesh: Mesh
static var _cached_blueprint_props_mesh: Mesh
static var _cached_banker_lamp_mesh: Mesh
static var _cached_egg_nest_mesh: Mesh
static var _cached_egg_shell_mesh: Mesh
static var _cached_coffee_urn_mesh: Mesh
static var _cached_water_cooler_trim_mesh: Mesh
static var _cached_egg_scale_trim_mesh: Mesh
static var _cached_basket_trim_mesh: Mesh
static var _cached_copier_detail_mesh: Mesh
static var _cached_copier_lid_handle_mesh: Mesh
static var _cached_break_sofa_trim_mesh: Mesh
static var _cached_windmill_rotor_mesh: Mesh
static var _cached_ceiling_fan_hub_mesh: Mesh
static var _cached_ceiling_fan_rotor_mesh: Mesh
static var _cached_intake_counter_trim_mesh: Mesh
static var _cached_file_cabinet_trim_mesh: Mesh
static var _cached_open_file_drawer_mesh: Mesh
static var _kit_meshes_initialized := false

const COFFEE_URN_WORLD := Vector3(-10.85, 1.35, -2.35)
const DRINKING_BIRD_COUNTER_WORLD := Vector3(-10.82, 1.16, -1.48)
const BREAK_COUCH_WORLD := Vector3(-9.80, 0.35, 0.0)
const EGG_BASKET_WORLD := Vector3(9.40, 0.92, -6.85)
const INTAKE_STACK_WORLD := Vector3(9.50, 1.35, 5.25)
const COPIER_WORLD := Vector3(10.25, 1.15, 0.0)
const FOX_ENTRY_WORLD := Vector3(-10.40, 0.0, 4.95)
const FOX_RAID_ROUTE: Array[Vector3] = [
	Vector3(-4.20, 0.0, 4.35),
	Vector3(2.80, 0.0, 3.85),
	Vector3(7.60, 0.0, 0.40),
	Vector3(8.65, 0.0, -5.40),
]
const FOX_LURK_ROUTE: Array[Vector3] = [
	Vector3(-4.20, 0.0, 4.35),
	Vector3(-0.60, 0.0, 2.35),
	Vector3(1.55, 0.0, 0.65),
]
const HUB_TABS: Array[StringName] = [&"upgrades", &"flock", &"stats"]

var office: Node
var _continuous_active := false
var _desk_specialty_cache: Dictionary = {}
var _desk_inbox_meshes: Dictionary = {}
var _hen_plots_root: Node3D
var _hen_plot_squares: Array[Dictionary] = []
var _worker_tell_labels: Dictionary = {}
var _seated_worker_ids: Dictionary = {}

var _intake_stack_root: Node3D
var _intake_stack_layers: Array[MeshInstance3D] = []
var _intake_stack_materials: Array[StandardMaterial3D] = []
var _intake_overdue_ring: MeshInstance3D
var _intake_overdue_count := 0
var _intake_pred_overdue_count := 0
var _queue_total_cached := 0
var _eggs_total_cached := 0
var _current_day_cached := 1
var _elapsed := 0.0

var _top_rate_panel: PanelContainer
var _rate_readout: Label
var _top_speed_button: Button
var _tribute_speed_mult := 1.0
var _top_menu_button: Button
var _top_hub_button: Button
var _last_cash_cents := -1
var _income_samples: Array[Dictionary] = []
var _smoothed_cents_per_sec := 0.0
var _affordable_upgrades_cached := 0

var _upgrade_dock: PanelContainer
var _hub_open := true
var _active_tab: StringName = &"upgrades"
var _tab_buttons: Dictionary = {}
var _upgrades_page: VBoxContainer
var _flock_page: VBoxContainer
var _flock_list_vbox: VBoxContainer
var _flock_header_label: Label
var _feed_party_btn: Button
var _flock_rows: Dictionary = {}
var _stats_page: VBoxContainer
var _stats_ledger_label: Label
var _stats_mult_label: Label
var _stats_restart_btn: Button
var _stats_restart_armed_until_msec := 0
var _upgrade_rows: Dictionary = {}

var _hover_pill: PanelContainer
var _hover_pill_label: Label
var _drag_ghost: PanelContainer
var _drag_ghost_label: Label

var _collectible_eggs: Array[Dictionary] = []
var _coffee_dragging := false
var _coffee_press_active := false
var _coffee_press_origin := Vector2.ZERO

var _click_press_active := false
var _click_press_origin := Vector2.ZERO
var _rooster_boost_visit_counter := 0

var _copier_jam_root: Node3D
var _copier_smoke_puffs: Array[MeshInstance3D] = []
var _copier_jam_active := false
var _copier_jam_hits_left := 0
var _copier_jammed_this_shift := false
var _copier_shift_elapsed := 0.0

var _clock_hour_hand: Node3D
var _clock_minute_hand: Node3D
var _copier_lid: Node3D
var _copier_lid_rest_pos := Vector3.ZERO
var _copier_lid_rest_rot := Vector3.ZERO
var _egg_scale_needle: Node3D
var _egg_scale_pan: Node3D
var _egg_scale_pan_rest_pos := Vector3.ZERO
var _intake_bell: Node3D
var _intake_bell_rest_pos := Vector3.ZERO
var _intake_stamp: Node3D
var _intake_stamp_rest_pos := Vector3.ZERO
var _egg_weigh_pulse := 0.0
var _office_plant_leaves: Array[Node3D] = []
var _office_plant_leaf_rests: Array[Vector3] = []
var _windmill_rotor: Node3D
var _window_clouds: Array[Node3D] = []
var _window_cloud_rest_positions: Array[Vector3] = []
var _ceiling_fan_rotors: Array[Node3D] = []
var _open_file_drawers: Array[Node3D] = []
var _open_file_drawer_rests: Array[Vector3] = []
var _desk_mug_steams: Array[Dictionary] = []
var _feed_scoop_node: Node3D
var _feed_scoop_rest_rot := Vector3.ZERO
var _feed_waterer_node: Node3D
var _feed_waterer_rest_rot := Vector3.ZERO

var _overdue_pressure_seconds := 0.0
var _fox_raid_cooldown := 12.0
var _tribute_hud: TributeRunHud
var _boss_farmer_watch_timer := 0.0
var _resolving_bell_sequence := false
var _ambient_hen_life_timer := 1.8
var _bell_generation := 0
var _rooster_spotlight_ring: MeshInstance3D
var _swap_source_worker_id := -1
var _hovered_hen_worker_id := -1
var _synergy_arcs_root: Node3D
var _synergy_arc_edges: Array[Dictionary] = []
var _drinking_bird_root: Node3D
var _drinking_bird_pivot: Node3D
var _drinking_bird_deployed_desk := -1
var _stage_props: TributeStageProps


func configure(owner_office: Node) -> void:
	office = owner_office
	name = "OfficeFloorToys"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_coop_hub()
	_build_tribute_hud()
	_build_hover_pill()
	_build_drag_ghost()
	_build_dynamic_intake_stack()
	_build_hen_plot_squares()
	_build_rooster_spotlight_ring()
	_build_synergy_adjacency_arcs()
	_build_drinking_bird_decoy()
	if office != null and _stage_props == null:
		_stage_props = TributeStagePropsScript.new()
		office.add_child(_stage_props)
	_build_desk_inbox_props()
	_build_room_hero_props_and_actuators()
	_build_copier_jam_prop()
	if office != null and office._simulation != null:
		office._simulation.snapshot_changed.connect(_on_snapshot_changed)
		office._simulation.egg_laid.connect(_on_egg_produced)
		_on_snapshot_changed(office._simulation.snapshot())
	if office != null and office._predator_encounter != null:
		office._predator_encounter.raid_shooed.connect(_on_fox_raid_shooed)
		office._predator_encounter.raid_succeeded.connect(_on_fox_raid_succeeded)


func _build_rooster_spotlight_ring() -> void:
	if office == null:
		return
	var torus := TorusMesh.new()
	torus.inner_radius = 1.18
	torus.outer_radius = 1.34
	torus.rings = 28
	torus.ring_segments = 10
	_rooster_spotlight_ring = MeshInstance3D.new()
	_rooster_spotlight_ring.name = "RoosterPinnedDeskRing"
	_rooster_spotlight_ring.mesh = torus
	_rooster_spotlight_ring.material_override = office._emissive_material(Color("ffad52"), 0.85)
	_rooster_spotlight_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rooster_spotlight_ring.visible = false
	office.add_child(_rooster_spotlight_ring)


func _build_synergy_adjacency_arcs() -> void:
	if office == null:
		return
	_synergy_arcs_root = Node3D.new()
	_synergy_arcs_root.name = "SynergyAdjacencyArcs"
	_synergy_arcs_root.visible = false
	office.add_child(_synergy_arcs_root)

	var edges := [
		[0, 1], [1, 2],
		[3, 4], [4, 5],
		[0, 3], [1, 4], [2, 5],
	]
	var bead_mesh := CylinderMesh.new()
	bead_mesh.top_radius = 0.042
	bead_mesh.bottom_radius = 0.042
	bead_mesh.height = 0.28
	bead_mesh.radial_segments = 8

	for pair in edges:
		var da := int(pair[0])
		var db := int(pair[1])
		var p_a: Vector3 = Office.desk_position(da, true) + Vector3(0.0, 0.055, 0.10)
		var p_b: Vector3 = Office.desk_position(db, true) + Vector3(0.0, 0.055, 0.10)
		var edge_node := Node3D.new()
		edge_node.name = "SynergyEdge_%d_%d" % [da, db]
		edge_node.visible = false
		_synergy_arcs_root.add_child(edge_node)

		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.98, 0.82, 0.42, 0.82)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.no_depth_test = false

		var seg_count := 9
		var seg_nodes: Array[MeshInstance3D] = []
		for s_i in seg_count:
			var u := (float(s_i) + 0.5) / float(seg_count)
			if u < 0.16 or u > 0.84:
				continue
			var pt := p_a.lerp(p_b, u)
			pt.y += sin(u * PI) * 0.22
			var tangent := (p_b - p_a).normalized()
			var seg := MeshInstance3D.new()
			seg.mesh = bead_mesh
			seg.material_override = mat
			seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			seg.position = pt
			edge_node.add_child(seg)
			if absf(tangent.x) > absf(tangent.z):
				seg.rotation_degrees.z = 90.0
			else:
				seg.rotation_degrees.x = 90.0
			seg_nodes.append(seg)
		_synergy_arc_edges.append({
			"da": da,
			"db": db,
			"node": edge_node,
			"mat": mat,
			"segs": seg_nodes,
		})


func _build_drinking_bird_decoy() -> void:
	if office == null:
		return
	_drinking_bird_root = Node3D.new()
	_drinking_bird_root.name = "DrinkingBirdDecoyProp"
	_drinking_bird_root.position = DRINKING_BIRD_COUNTER_WORLD
	_drinking_bird_root.visible = false
	office.add_child(_drinking_bird_root)

	var brass_mat := StandardMaterial3D.new()
	brass_mat.albedo_color = Color("d4a84f")
	brass_mat.roughness = 0.34
	brass_mat.metallic = 0.58
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color("6fdbe8")
	glass_mat.roughness = 0.28
	glass_mat.emission_enabled = true
	glass_mat.emission = Color("6fdbe8")
	glass_mat.emission_energy_multiplier = 0.32
	var red_felt := StandardMaterial3D.new()
	red_felt.albedo_color = Color("c9483b")
	red_felt.roughness = 0.72
	var hat_black := StandardMaterial3D.new()
	hat_black.albedo_color = Color("222a30")
	hat_black.roughness = 0.65
	var beak_gold := StandardMaterial3D.new()
	beak_gold.albedo_color = Color("f5c547")
	beak_gold.roughness = 0.44

	# Brass tripod stand & bottom bulb
	var base := MeshInstance3D.new()
	base.mesh = ProceduralPrimitiveCache.cylinder(0.13, 0.15, 0.035, 12)
	base.material_override = brass_mat
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drinking_bird_root.add_child(base)

	for side_x in [-0.075, 0.075]:
		var leg := MeshInstance3D.new()
		leg.mesh = ProceduralPrimitiveCache.cylinder(0.014, 0.014, 0.24, 8)
		leg.position = Vector3(side_x, 0.12, 0.0)
		leg.material_override = brass_mat
		leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_drinking_bird_root.add_child(leg)

	_drinking_bird_pivot = Node3D.new()
	_drinking_bird_pivot.name = "Pivot"
	_drinking_bird_pivot.position = Vector3(0.0, 0.23, 0.0)
	_drinking_bird_root.add_child(_drinking_bird_pivot)

	var lower_bulb := MeshInstance3D.new()
	lower_bulb.mesh = ProceduralPrimitiveCache.sphere(0.082, 0.164, 12, 8)
	lower_bulb.position = Vector3(0.0, -0.11, 0.0)
	lower_bulb.material_override = glass_mat
	lower_bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drinking_bird_pivot.add_child(lower_bulb)

	var neck := MeshInstance3D.new()
	neck.mesh = ProceduralPrimitiveCache.cylinder(0.022, 0.022, 0.26, 10)
	neck.position = Vector3(0.0, 0.04, 0.0)
	neck.material_override = glass_mat
	neck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drinking_bird_pivot.add_child(neck)

	var head := MeshInstance3D.new()
	head.mesh = ProceduralPrimitiveCache.sphere(0.072, 0.144, 12, 8)
	head.position = Vector3(0.0, 0.19, 0.0)
	head.material_override = red_felt
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drinking_bird_pivot.add_child(head)

	var hat_brim := MeshInstance3D.new()
	hat_brim.mesh = ProceduralPrimitiveCache.cylinder(0.082, 0.082, 0.018, 12)
	hat_brim.position = Vector3(0.0, 0.255, 0.0)
	hat_brim.material_override = hat_black
	hat_brim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drinking_bird_pivot.add_child(hat_brim)

	var hat_top := MeshInstance3D.new()
	hat_top.mesh = ProceduralPrimitiveCache.cylinder(0.052, 0.048, 0.078, 12)
	hat_top.position = Vector3(0.0, 0.298, 0.0)
	hat_top.material_override = hat_black
	hat_top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drinking_bird_pivot.add_child(hat_top)

	var beak := MeshInstance3D.new()
	beak.mesh = ProceduralPrimitiveCache.cylinder(0.004, 0.032, 0.11, 8)
	beak.position = Vector3(0.0, 0.185, 0.095)
	beak.rotation_degrees.x = 90.0
	beak.material_override = beak_gold
	beak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drinking_bird_pivot.add_child(beak)


func _build_tribute_hud() -> void:
	_tribute_hud = TributeRunHudScript.new()
	_tribute_hud.visible = false
	add_child(_tribute_hud)
	_tribute_hud.ring_bell_requested.connect(_on_tribute_ring_bell)
	_tribute_hud.claim_reward_requested.connect(_on_tribute_claim_reward)
	_tribute_hud.shoo_fox_requested.connect(_on_tribute_shoo_fox)
	_tribute_hud.quick_coffee_requested.connect(_on_tribute_quick_coffee)
	_tribute_hud.quick_rest_requested.connect(_on_tribute_quick_rest)
	_tribute_hud.hen_coffee_requested.connect(_on_tribute_hen_coffee)
	_tribute_hud.hen_rest_requested.connect(_on_tribute_hen_rest)
	_tribute_hud.buy_offer_requested.connect(_on_tribute_buy_offer)
	_tribute_hud.reroll_shop_requested.connect(_on_tribute_reroll_shop)
	_tribute_hud.buy_hen_plot_requested.connect(_on_tribute_buy_hen_plot)
	_tribute_hud.start_next_shift_requested.connect(_on_tribute_start_next_shift)
	_tribute_hud.enter_overtime_requested.connect(_on_tribute_enter_overtime)
	_tribute_hud.restart_run_requested.connect(clear_and_restart_coop)
	_tribute_hud.start_tutorial_run_requested.connect(_on_tribute_start_tutorial_run)
	_tribute_hud.start_quick_run_requested.connect(_on_tribute_start_quick_run)
	_tribute_hud.open_settings_requested.connect(_on_tribute_open_settings)
	_tribute_hud.rooster_target_requested.connect(_on_tribute_rooster_target)
	_tribute_hud.swap_hen_requested.connect(_on_tribute_swap_hen)
	_tribute_hud.cycle_deck_requested.connect(_on_tribute_cycle_deck)
	_tribute_hud.use_memo_requested.connect(_on_tribute_use_memo)
	_tribute_hud.buy_memo_requested.connect(_on_tribute_buy_memo)
	_tribute_hud.toggle_card_requested.connect(_on_tribute_toggle_card)
	_tribute_hud.shred_claims_requested.connect(_on_tribute_shred_claims)
	_tribute_hud.move_relic_requested.connect(_on_tribute_move_relic)
	_tribute_hud.skip_shift_requested.connect(_on_tribute_skip_shift)
	_tribute_hud.buy_stamp_requested.connect(_on_tribute_buy_stamp)
	_tribute_hud.buy_policy_requested.connect(_on_tribute_buy_policy)
	_tribute_hud.buy_voucher_requested.connect(_on_tribute_buy_voucher)
	_tribute_hud.open_pack_requested.connect(_on_tribute_open_pack)
	_tribute_hud.pick_pack_requested.connect(_on_tribute_pick_pack)
	_tribute_hud.skip_pack_requested.connect(_on_tribute_skip_pack)
	_tribute_hud.hover_card_changed.connect(_on_tribute_hover_card_changed)
	_tribute_hud.open_hr_draft_requested.connect(_on_tribute_open_hr_draft)
	_tribute_hud.pick_hr_candidate_requested.connect(_on_tribute_pick_hr_candidate)
	_tribute_hud.close_hr_draft_requested.connect(_on_tribute_close_hr_draft)


func _set_legacy_top_clock_visible(show_legacy: bool) -> void:
	if office == null:
		return
	if office._shift_clock_status_host != null:
		office._shift_clock_status_host.visible = show_legacy
	if office._shift_goal_status_host != null:
		office._shift_goal_status_host.visible = show_legacy
	if office._speed_control != null:
		office._speed_control.visible = show_legacy
	if office._compact_speed_menu != null and not show_legacy:
		office._compact_speed_menu.visible = false
	if office._routing_ui != null:
		office._routing_ui.visible = show_legacy
	if office._ticker_panel != null and not show_legacy:
		office._ticker_panel.visible = false
	if office._character_dialogue_ui != null:
		office._character_dialogue_ui.set_suspended(not show_legacy)
	if _rooster_spotlight_ring != null and show_legacy:
		_rooster_spotlight_ring.visible = false


func _sync_pinned_rooster_from_run() -> void:
	if office == null or office._simulation == null or office._management_presence == null:
		return
	var run := FloorToyActionsScript.tribute_run_state(office._simulation)
	if run == null:
		office._management_presence.set_tribute_boss_supervision(false)
		if _rooster_spotlight_ring != null:
			_rooster_spotlight_ring.visible = false
		return
	var desk_idx := -1
	if run.pinned_rooster_worker_id >= 0:
		for w_val in office._simulation.workers:
			var w := w_val as ChickenState
			if w != null and w.id == run.pinned_rooster_worker_id and w.employed:
				desk_idx = w.desk_index
				break
	var r_mult := 2.0 + float(run.relic_stacks(&"rooster_megaphone")) * 0.60
	var d_world: Vector3 = office.desk_world_position(desk_idx) if desk_idx >= 0 else Vector3.ZERO
	office._management_presence.set_tribute_boss_supervision(_continuous_active, d_world, "BOSS ×%.1f" % r_mult)
	if _rooster_spotlight_ring != null:
		_rooster_spotlight_ring.visible = _continuous_active and desk_idx >= 0
		if desk_idx >= 0:
			_rooster_spotlight_ring.position = d_world + Vector3(0.0, 0.045, 0.35)


func boot_continuous_economy(show_main_menu: bool = false) -> void:
	if office == null or office._simulation == null:
		return
	_continuous_active = true
	_resolving_bell_sequence = false
	_bell_generation += 1
	_desk_specialty_cache.clear()
	office._set_flockwatch_open(false)
	if office._decision_host != null:
		office._decision_host.visible = false
	if office._day_review_scrim != null:
		office._day_review_scrim.visible = false
	if office._flockwatch_toggle != null:
		office._flockwatch_toggle.visible = false
	if office._next_moment_button != null:
		office._next_moment_button.visible = false
	if office._camera_controller != null:
		office._camera_controller.click_zoom_enabled = false
		office._camera_controller.show_overview()
	if office._character_dialogue_ui != null:
		office._character_dialogue_ui.ambient_only = true
		office._character_dialogue_ui.ambient_bottom_left = true
		office._character_dialogue_ui.call("_apply_responsive_layout")
	if int(office._simulation.day) == 1 and int(office._simulation.eggs_total) == 0 and not office._simulation.continuous_economy_mode:
		_purge_worker_views_from(0)
	office.apply_continuous_desk_layout()
	office._simulation.enable_continuous_economy()
	if office._office_storytelling != null and (office._office_storytelling.get("_desk_positions") as Array).size() < 6:
		office._office_storytelling.configure(
			office._desk_positions,
			Vector3(9.55, 0.0, 5.35),
			Vector3(9.4, 0.0, -6.85),
		)
	office._apply_office_capacity_visibility(int(office._simulation.office_capacity), false)
	if office._character_dialogue_previous_snapshot is Dictionary:
		(office._character_dialogue_previous_snapshot as Dictionary).clear()
	if office._character_dialogue_ui != null:
		office._character_dialogue_ui.clear_session()
	_sync_uniform_plot_zones()
	if _hen_plots_root != null:
		_hen_plots_root.visible = true
	if _synergy_arcs_root != null:
		_synergy_arcs_root.visible = true
	_swap_source_worker_id = -1
	_drinking_bird_deployed_desk = -1
	if _drinking_bird_root != null:
		_drinking_bird_root.visible = true
		_drinking_bird_root.position = DRINKING_BIRD_COUNTER_WORLD
		_drinking_bird_root.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	if office._west_lease_partition != null:
		office._west_lease_partition.visible = false
	if office._west_second_perch_flex_furnishings != null:
		office._west_second_perch_flex_furnishings.visible = false
	office._hud_layout_key = ""
	office._apply_live_hud_presentation(true)
	office._measure_live_hud_canvas()
	_install_unified_top_bar()
	_snap_employed_hens_to_desks()
	_hub_open = false
	_upgrade_dock.visible = false
	if _tribute_hud != null:
		_tribute_hud.visible = true
		_tribute_hud.set_dock_open(false)
		if show_main_menu:
			_tribute_hud.open_main_menu(false)
		else:
			_tribute_hud.close_main_menu()
	_fox_raid_cooldown = 24.0
	_last_cash_cents = int(office._simulation.revenue_cents)
	if office._clock != null:
		office._clock.set_speed(0)
	_frame_tribute_toybox_camera(0.0)
	_set_legacy_top_clock_visible(false)
	_sync_pinned_rooster_from_run()
	_sync_top_hub_button()
	_update_hen_plot_squares(office._simulation.snapshot())
	_refresh_incremental_ui(office._simulation.snapshot())


func toggle_main_menu() -> void:
	if not _continuous_active or _tribute_hud == null:
		return
	if _tribute_hud.is_main_menu_open():
		_tribute_hud.close_main_menu()
	else:
		_tribute_hud.open_main_menu(true)
	if office != null and office._audio_feedback != null:
		office._audio_feedback.play_ui_tick()
	_refresh_tribute_ui()


func _on_tribute_start_tutorial_run() -> void:
	if office == null or office._simulation == null:
		return
	var run := FloorToyActionsScript.tribute_run_state(office._simulation)
	if run != null and (
		run.selected_deck_id != run.launched_deck_id
		or run.shifts_cleared > 0
		or run.quota_pts > 0
		or run.bells_left < run.bells_max
	):
		clear_and_restart_coop()
	if _tribute_hud != null:
		_tribute_hud.begin_tutorial()
	if office._audio_feedback != null:
		office._audio_feedback.play_policy_stamp()
	_refresh_tribute_ui()


func _on_tribute_start_quick_run() -> void:
	if office == null or office._simulation == null:
		return
	var run := FloorToyActionsScript.tribute_run_state(office._simulation)
	if run != null and (
		run.selected_deck_id != run.launched_deck_id
		or run.shifts_cleared > 0
		or run.quota_pts > 0
		or run.bells_left < run.bells_max
	):
		clear_and_restart_coop()
	if _tribute_hud != null:
		_tribute_hud.skip_tutorial()
		_tribute_hud.close_main_menu()
	if office._audio_feedback != null:
		office._audio_feedback.play_policy_stamp()
	_refresh_tribute_ui()


func _on_tribute_open_settings() -> void:
	if office != null and office.has_method("_on_settings_requested"):
		office.call("_on_settings_requested")


func toggle_hub() -> void:
	if not _continuous_active:
		return
	if _tribute_hud != null and _tribute_hud.is_main_menu_open():
		return
	if _tribute_hud != null and _tribute_hud.visible:
		_hub_open = not _tribute_hud.is_dock_open()
		_tribute_hud.set_dock_open(_hub_open)
	elif _upgrade_dock != null:
		_hub_open = not _hub_open
		_upgrade_dock.visible = _hub_open
	_sync_top_hub_button()
	if office != null and office._audio_feedback != null:
		office._audio_feedback.play_ui_tick()


func clear_and_restart_coop() -> void:
	if office == null or office._simulation == null:
		return
	_resolving_bell_sequence = false
	_bell_generation += 1
	if office._predator_encounter != null:
		office._predator_encounter.cancel_raid()
	for i in range(_collectible_eggs.size() - 1, -1, -1):
		var item := _collectible_eggs[i] as Dictionary
		var node := item.get("node") as Node3D
		if node != null and is_instance_valid(node):
			node.queue_free()
	_collectible_eggs.clear()
	_set_copier_jam(false)
	_copier_jammed_this_shift = false
	_copier_shift_elapsed = 0.0
	_overdue_pressure_seconds = 0.0
	_fox_raid_cooldown = 22.0
	_income_samples.clear()
	_smoothed_cents_per_sec = 0.0
	_last_cash_cents = -1
	_seated_worker_ids.clear()
	_desk_specialty_cache.clear()
	_stats_restart_armed_until_msec = 0
	if office._management_presence != null:
		office._management_presence.set_pinned_micromanage_desk(-1, false)
		office._management_presence.set_inspection_interval_scale(1.0)
	if _stats_restart_btn != null:
		_stats_restart_btn.text = "CLEAR & RESTART COOP"

	_purge_worker_views_from(0)

	if office._character_dialogue_ui != null:
		office._character_dialogue_ui.clear_session()
	if office._office_storytelling != null:
		office._office_storytelling.set("_displayed_clutch_day", -1)

	office._simulation.reset_continuous_economy()
	office._reset_campaign_session_visuals()
	if office._settings_ui != null and bool(office._settings_ui.is_open()):
		office._on_settings_close_requested()
	boot_continuous_economy()


func _on_tribute_ring_bell() -> void:
	if _resolving_bell_sequence or office == null or office._simulation == null:
		return
	var cam := get_viewport().get_camera_3d()
	var reduced_motion := bool(office._prefers_reduced_motion())
	var run_pre := FloorToyActionsScript.tribute_run_state(office._simulation)
	if (
		_tribute_hud != null
		and run_pre != null
		and run_pre.phase == TributeRunStateScript.Phase.PLANNING
		and run_pre.bells_left > 0
		and not run_pre.selected_card_uids.is_empty()
	):
		var ordered_hens: Array[ChickenState] = []
		for w_val in office._simulation.workers:
			var w := w_val as ChickenState
			if w != null and w.employed:
				ordered_hens.append(w)
		ordered_hens.sort_custom(func(a: ChickenState, b: ChickenState) -> bool: return a.desk_index < b.desk_index)
		var desk_worlds: Array[Vector3] = []
		for oh in ordered_hens:
			desk_worlds.append(office.desk_position(oh.desk_index) + Vector3(0.0, 1.15, 0.0))
		_tribute_hud.animate_played_cards_to_desks(cam, desk_worlds, reduced_motion)
	var fox_lurking: bool = office._predator_encounter != null and bool(office._predator_encounter.is_raid_active())
	var bell_res: Dictionary = FloorToyActionsScript.ring_tribute_bell(office._simulation, fox_lurking)
	if not bool(bell_res.get("accepted", false)):
		if office._audio_feedback != null:
			office._audio_feedback.play_denied(&"routing")
		return
	var my_gen: int = _bell_generation
	_resolving_bell_sequence = true
	_swap_source_worker_id = -1
	var hand_title_played := String(bell_res.get("hand_title", "WORK BELL FILED"))
	if _tribute_hud != null:
		_tribute_hud.set_swap_source_worker_id(-1)
		_tribute_hud.play_stamp("%s!" % hand_title_played, Color("ffd86b"), 0.21, reduced_motion)
	_egg_weigh_pulse = 1.0
	if office._audio_feedback != null:
		office._audio_feedback.play_manager_intervention(&"ring_bell")
	if fox_lurking and office._predator_encounter != null:
		office._predator_encounter.trigger_lurk_heist()
		var stolen_pts: int = int(bell_res.get("fox_stolen_pts", 0))
		if _tribute_hud != null and stolen_pts > 0:
			_tribute_hud.spawn_world_combo_popup(
				cam,
				EGG_BASKET_WORLD + Vector3(0.0, 1.45, 0.0),
				"FOX STOLE -%d PTS!" % stolen_pts,
				Color("ff7a7a"),
				true,
			)
	_refresh_tribute_ui()
	if not reduced_motion and is_inside_tree():
		await get_tree().create_timer(0.16).timeout
		if my_gen != _bell_generation or not is_inside_tree() or office == null:
			return
		cam = get_viewport().get_camera_3d()

	var steps: Array = bell_res.get("steps", []) as Array
	var cascade_idx := 0
	var live_chips := 0
	for step_val in steps:
		var step: Dictionary = step_val as Dictionary
		var wid: int = int(step.get("worker_id", -1))
		var d_idx: int = int(step.get("desk_index", 0))
		var qual := StringName(step.get("quality", &"sound"))
		var egg_var := StringName(step.get("egg_variant", &"standard"))
		var pts: int = int(step.get("pts", 0))
		var step_base: int = int(step.get("base_pts", 25))
		var step_mult: float = float(step.get("mult", 1.0))
		live_chips += step_base
		var popup_txt: String = String(step.get("popup", ""))
		var view := office._worker_views.get(wid) as ChickenView
		var desk_world: Vector3 = office.desk_world_position(d_idx)
		var start_pos: Vector3 = (
			view.home_world_position() + Vector3(0.45, 1.15, -0.20)
			if view != null and is_instance_valid(view) else
			desk_world + Vector3(0.45, 1.15, -0.20)
		)
		if _tribute_hud != null:
			_tribute_hud.set_live_tumblers(
				live_chips,
				step_mult,
				clampf(0.25 + float(cascade_idx) * 0.16, 0.25, 1.15),
			)
		if view != null and is_instance_valid(view):
			view.play_peck_assist_feedback(&"steady")
			view.play_emotion(&"strain" if qual == &"cracked" else (&"proud" if (qual == &"golden" or egg_var == &"porcelain") else &"relief"))
			if qual != &"cracked":
				view.trigger_joy_hop(1.22 if (qual == &"golden" or egg_var == &"porcelain") else 0.92)
		if qual == &"cracked":
			if office._office_atmosphere != null:
				office._office_atmosphere.pulse_egg_laid(start_pos, &"cracked")
		else:
			_spawn_bell_arc_egg(start_pos, qual, egg_var)
			if office._office_atmosphere != null:
				office._office_atmosphere.pulse_egg_laid(start_pos, &"golden" if egg_var == &"porcelain" else qual)
		_egg_weigh_pulse = 1.0
		if office._audio_feedback != null:
			office._audio_feedback.play_bell_cascade_egg(cascade_idx, &"golden" if egg_var == &"porcelain" else qual)
		if bool(step.get("ignited_fever", false)) and _tribute_hud != null:
			_tribute_hud.play_stamp("CLUCK FEVER ×1.75!", Color("ff78d4"), 0.25, reduced_motion)
		if _tribute_hud != null:
			if pts > 0:
				_tribute_hud.pulse_quota_hit(qual == &"golden" or egg_var == &"porcelain" or pts >= 80, reduced_motion)
			var pop_col := (
				Color("ff8585") if pts <= 0 else (
					Color("dff8ff") if egg_var == &"porcelain" else (
						Color("ffb84d") if egg_var == &"double_yolk" else (
							Color("ffe066") if qual == &"golden" else Color("8ef2be")
						)
					)
				)
			)
			if _stage_props != null:
				_stage_props.set_active_perch_spotlight(desk_world, pop_col, 1.35)
			var esc_scale := 1.0 + minf(0.30, float(cascade_idx) * 0.05)
			_tribute_hud.pulse_active_cascade_card(cascade_idx, cam, desk_world, pop_col, reduced_motion)
			_tribute_hud.spawn_world_combo_popup(
				cam,
				start_pos + Vector3(-0.35, 0.72, 0.0),
				popup_txt,
				pop_col,
				qual == &"golden" or egg_var == &"porcelain" or pts >= 40,
				esc_scale,
			)
			var splashed_desks: Array = step.get("splashed_desks", []) as Array
			for sp_d_val in splashed_desks:
				var sp_pos: Vector3 = office.desk_world_position(int(sp_d_val)) + Vector3(0.0, 1.65, 0.0)
				_tribute_hud.spawn_world_combo_popup(
					cam,
					sp_pos,
					"GOSSIP +15 PTS!",
					Color("ffd678"),
				)
		cascade_idx += 1
		var step_delay := clampf((0.22 * pow(0.86, float(cascade_idx))) / maxf(1.0, _tribute_speed_mult), 0.025, 0.24)
		await get_tree().create_timer(step_delay).timeout
		if my_gen != _bell_generation or not is_inside_tree() or not _continuous_active:
			return

	# Left-to-Right Relic Shelf Chain Climax!
	var relic_events: Array = bell_res.get("relic_chain", []) as Array
	for r_ev_val in relic_events:
		var r_ev: Dictionary = r_ev_val as Dictionary
		var r_id := StringName(r_ev.get("relic_id", &""))
		var r_tag := String(r_ev.get("tag", "×MULT!"))
		if _tribute_hud != null:
			_tribute_hud.pulse_relic_card(r_id, r_tag, reduced_motion)
			_tribute_hud.set_live_tumblers(
				int(bell_res.get("bell_chips", live_chips)),
				float(bell_res.get("bell_mult", 2.0)),
				1.25,
			)
		if office._audio_feedback != null:
			office._audio_feedback.play_bell_cascade_egg(cascade_idx, &"golden")
		cascade_idx += 1
		await get_tree().create_timer(0.15 / maxf(1.0, _tribute_speed_mult)).timeout
		if my_gen != _bell_generation or not is_inside_tree() or not _continuous_active:
			return

	if bool(bell_res.get("quota_just_crossed", false)):
		if _stage_props != null:
			_stage_props.pulse_basket_shockwave(reduced_motion)
			_stage_props.trigger_quota_confetti(reduced_motion)
		if _tribute_hud != null:
			_tribute_hud.play_stamp("QUOTA SMASHED!", Color("7ef2b3"), 0.21, reduced_motion)
		if office._office_atmosphere != null:
			office._office_atmosphere.pulse_strategy_reward()

	await get_tree().create_timer(0.20).timeout
	if my_gen != _bell_generation or not is_inside_tree() or not _continuous_active:
		return
	if _stage_props != null:
		_stage_props.clear_active_perch_spotlight()

	_resolving_bell_sequence = false
	var run_after := FloorToyActionsScript.tribute_run_state(office._simulation)
	var will_settle: bool = bool(bell_res.get("will_settle", false))
	if not will_settle and run_after != null:
		if bool(bell_res.get("spawn_fox", false)) and office._predator_encounter != null and not bool(office._predator_encounter.is_raid_active()):
			office._predator_encounter.start_basket_raid(FOX_ENTRY_WORLD, FOX_LURK_ROUTE, run_after.fox_hits_required(), true)
		if bool(bell_res.get("spawn_copier", false)) and not _copier_jam_active:
			_set_copier_jam(true)

	var settlement: Dictionary = FloorToyActionsScript.settle_tribute_after_bell(office._simulation)
	if not settlement.is_empty():
		_handle_tribute_shift_settled(settlement)
	else:
		_refresh_tribute_ui()


func _spawn_bell_arc_egg(start_pos: Vector3, quality: StringName, egg_variant: StringName = &"standard") -> void:
	if office == null or office._egg_layer == null:
		return
	_ensure_egg_meshes_cached()
	var egg_node := Node3D.new()
	egg_node.name = "BellCascadeEgg_%d" % Time.get_ticks_msec()
	office._egg_layer.add_child(egg_node)
	egg_node.global_position = start_pos
	var shell := MeshInstance3D.new()
	if _cached_egg_shell_mesh != null:
		shell.mesh = _cached_egg_shell_mesh
	else:
		shell.mesh = ProceduralPrimitiveCache.sphere(0.5, 1.0, 20, 14)
		shell.scale = Vector3(0.32, 0.44, 0.32)
	var col := Color("f6efe0")
	var energy := 0.28
	if egg_variant == &"porcelain":
		col = Color("dff8ff")
		energy = 0.75
	elif egg_variant == &"double_yolk":
		col = Color("ffb84d")
		energy = 0.55
	elif quality == &"golden":
		col = Color("ffd65c")
		energy = 0.65
	shell.material_override = office._emissive_material(col, energy)
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	egg_node.add_child(shell)
	var target_pos: Vector3 = EGG_BASKET_WORLD + Vector3(0.0, 0.38, 0.0)
	var mid_pos: Vector3 = start_pos.lerp(target_pos, 0.5) + Vector3(0.0, 1.55, 0.0)
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(egg_node, "global_position", mid_pos, 0.17)
	tw.set_ease(Tween.EASE_IN)
	tw.tween_property(egg_node, "global_position", target_pos, 0.17)
	tw.tween_callback(egg_node.queue_free)


func _on_tribute_claim_reward() -> void:
	if _resolving_bell_sequence or office == null or office._simulation == null:
		return
	var settlement: Dictionary = office._simulation.perform_floor_toy_action(&"tribute_cash_out_early", -1) as Dictionary
	if not settlement.is_empty():
		_handle_tribute_shift_settled(settlement)


func _on_tribute_shoo_fox() -> void:
	if _resolving_bell_sequence or office == null or office._predator_encounter == null:
		return
	if not bool(office._predator_encounter.is_raid_active()):
		return
	var fox_world: Vector3 = office._predator_encounter.raid_world_position()
	var shoo: Dictionary = office._predator_encounter.shoo_hit(false) as Dictionary
	if bool(shoo.get("hit", false)):
		if office._office_atmosphere != null and is_finite(fox_world.x):
			office._office_atmosphere.pulse_egg_laid(fox_world, &"sound")
		if office._audio_feedback != null:
			office._audio_feedback.play_ui_tick()
		_refresh_tribute_ui()


func _on_tribute_hen_coffee(worker_id: int) -> void:
	if _resolving_bell_sequence or office == null or office._simulation == null:
		return
	_execute_floor_action(&"deliver_coffee", worker_id)
	_refresh_tribute_ui()


func _on_tribute_hen_rest(worker_id: int) -> void:
	if _resolving_bell_sequence or office == null or office._simulation == null:
		return
	_execute_floor_action(&"couch_break", worker_id)
	_refresh_tribute_ui()


func _on_tribute_quick_coffee() -> void:
	if _resolving_bell_sequence or office == null or office._simulation == null:
		return
	var run := FloorToyActionsScript.tribute_run_state(office._simulation)
	var target_hen := -1
	if run != null:
		for w_val in office._simulation.workers:
			var w := w_val as ChickenState
			if w != null and w.employed and w.id == 1 and not bool(run.espresso_charged_workers.get(w.id, false)):
				target_hen = w.id
				break
		if target_hen < 0:
			for w_val in office._simulation.workers:
				var w := w_val as ChickenState
				if w != null and w.employed and not bool(run.espresso_charged_workers.get(w.id, false)):
					target_hen = w.id
					break
	if target_hen < 0:
		target_hen = _find_best_coffee_target_hen()
	if target_hen >= 0:
		_execute_floor_action(&"deliver_coffee", target_hen)
		_refresh_tribute_ui()


func _on_tribute_quick_rest() -> void:
	if _resolving_bell_sequence or office == null or office._simulation == null:
		return
	var rest_hen := _find_most_fatigued_hen()
	if rest_hen < 0:
		for w_val in office._simulation.workers:
			var w := w_val as ChickenState
			if w != null and w.employed and (w.stress > 0.5 or w.fatigue > 0.5):
				rest_hen = w.id
				break
	if rest_hen < 0:
		for w_val in office._simulation.workers:
			var w := w_val as ChickenState
			if w != null and w.employed:
				rest_hen = w.id
				break
	if rest_hen >= 0:
		_execute_floor_action(&"couch_break", rest_hen)
		_refresh_tribute_ui()


func _on_tribute_buy_offer(offer_index: int) -> void:
	if office == null or office._simulation == null:
		return
	var res: Dictionary = office._simulation.perform_floor_toy_action(&"tribute_buy_offer", offer_index) as Dictionary
	if not bool(res.get("accepted", false)):
		if office._audio_feedback != null:
			office._audio_feedback.play_denied(&"routing")
		return
	if office._audio_feedback != null:
		office._audio_feedback.play_decision_resolved()
	if _tribute_hud != null:
		_tribute_hud.play_stamp("RELIC DRAFTED!", Color("7ef2b3"), 0.20, bool(office._prefers_reduced_motion()))
	if office._office_atmosphere != null:
		office._office_atmosphere.pulse_strategy_reward()
	_refresh_tribute_ui()


func _on_tribute_reroll_shop() -> void:
	if office == null or office._simulation == null:
		return
	var res: Dictionary = office._simulation.perform_floor_toy_action(&"tribute_reroll_shop", -1) as Dictionary
	if not bool(res.get("accepted", false)):
		if office._audio_feedback != null:
			office._audio_feedback.play_denied(&"routing")
		return
	if office._audio_feedback != null:
		office._audio_feedback.play_ui_tick()
	_refresh_tribute_ui()


func _on_tribute_cycle_deck(step: int) -> void:
	if office == null or office._simulation == null:
		return
	office._simulation.perform_floor_toy_action(&"tribute_cycle_deck", 1 if step >= 0 else -1)
	if office._audio_feedback != null:
		office._audio_feedback.play_ui_tick()
	_refresh_tribute_ui()


func _on_tribute_buy_memo() -> void:
	if office == null or office._simulation == null:
		return
	var res: Dictionary = office._simulation.perform_floor_toy_action(&"tribute_buy_memo", -1) as Dictionary
	if not bool(res.get("accepted", false)):
		if office._audio_feedback != null:
			office._audio_feedback.play_denied(&"routing")
		return
	if _tribute_hud != null:
		_tribute_hud.play_stamp("MEMO POCKETED!", Color("8ef2be"), 0.22, bool(office._prefers_reduced_motion()))
	if office._audio_feedback != null:
		office._audio_feedback.play_decision_resolved()
	_refresh_tribute_ui()


func _on_tribute_use_memo(slot_index: int) -> void:
	if _resolving_bell_sequence or office == null or office._simulation == null:
		return
	var fox_lurking: bool = office._predator_encounter != null and bool(office._predator_encounter.is_raid_active())
	var payload := slot_index + (10 if fox_lurking else 0)
	var res: Dictionary = office._simulation.perform_floor_toy_action(&"tribute_use_memo", payload) as Dictionary
	if not bool(res.get("accepted", false)):
		if office._audio_feedback != null:
			office._audio_feedback.play_denied(&"routing")
		return
	if bool(res.get("bounced_fox", false)) and office._predator_encounter != null:
		office._predator_encounter.cancel_raid()
	for w_val in office._simulation.workers:
		var w := w_val as ChickenState
		if w != null and w.employed:
			var vw := office._worker_views.get(w.id) as ChickenView
			if vw != null and is_instance_valid(vw):
				vw.trigger_joy_hop(1.12)
	if _tribute_hud != null:
		_tribute_hud.play_stamp("MEMO EXECUTED!", Color("ffe066"), 0.22, bool(office._prefers_reduced_motion()))
	if office._office_atmosphere != null:
		office._office_atmosphere.pulse_strategy_reward()
	if office._audio_feedback != null:
		office._audio_feedback.play_policy_stamp()
	_update_worker_mood_tells(office._simulation.snapshot())
	_refresh_tribute_ui()


func _frame_tribute_toybox_camera(_duration: float = 0.25) -> void:
	if is_inside_tree() and get_viewport() != null:
		get_viewport().msaa_3d = Viewport.MSAA_4X
	if office == null or office._camera_controller == null:
		return
	if office._camera_controller.has_method("set_telephoto_perspective"):
		office._camera_controller.call("set_telephoto_perspective", true, 22.5)
	if office._camera_controller.has_method("set_diorama_lock"):
		office._camera_controller.call("set_diorama_lock", true, Vector3(-1.35, 0.74, -0.22), 14.2)


func _on_tribute_toggle_card(card_index: int) -> void:
	if _resolving_bell_sequence or office == null or office._simulation == null:
		return
	office._simulation.perform_floor_toy_action(&"tribute_toggle_card", card_index)
	if office._audio_feedback != null:
		office._audio_feedback.play_ui_tick()
	_refresh_tribute_ui()


func _on_tribute_shred_claims() -> void:
	if _resolving_bell_sequence or office == null or office._simulation == null:
		return
	var res: Dictionary = office._simulation.perform_floor_toy_action(&"tribute_shred_claims", -1) as Dictionary
	if not bool(res.get("accepted", false)):
		if office._audio_feedback != null:
			office._audio_feedback.play_denied(&"routing")
		return
	if _tribute_hud != null:
		_tribute_hud.play_stamp("SHREDDED! -> %s" % String(res.get("hand_title", "NEW HAND")), Color("ff9e80"), 0.24, bool(office._prefers_reduced_motion()))
	if office._office_atmosphere != null:
		office._office_atmosphere.pulse_egg_laid(Vector3(8.15, 0.9, 5.35), &"cracked")
	if office._audio_feedback != null:
		office._audio_feedback.play_policy_stamp()
	_refresh_tribute_ui()


func _on_tribute_move_relic(relic_id: StringName, step: int) -> void:
	if _resolving_bell_sequence or office == null or office._simulation == null:
		return
	var r_idx := TributeRunDefsScript.RELIC_ORDER.find(relic_id)
	if r_idx < 0:
		return
	var payload := (r_idx + 1) * 10 * (1 if step >= 0 else -1)
	office._simulation.perform_floor_toy_action(&"tribute_move_relic", payload)
	if office._audio_feedback != null:
		office._audio_feedback.play_ui_tick()
	_refresh_tribute_ui()


func _on_tribute_skip_shift() -> void:
	if _resolving_bell_sequence or office == null or office._simulation == null:
		return
	var res: Dictionary = office._simulation.perform_floor_toy_action(&"tribute_skip_shift", -1) as Dictionary
	if not bool(res.get("accepted", false)):
		if office._audio_feedback != null:
			office._audio_feedback.play_denied(&"routing")
		return
	if office._predator_encounter != null:
		office._predator_encounter.cancel_raid()
	_set_copier_jam(false)
	var run := FloorToyActionsScript.tribute_run_state(office._simulation)
	if run != null and bool(res.get("spawn_boss_fox", false)) and office._predator_encounter != null:
		office._predator_encounter.start_basket_raid(FOX_ENTRY_WORLD, FOX_LURK_ROUTE, run.fox_hits_required(), true)
	if _tribute_hud != null:
		_tribute_hud.play_stamp("SHIFT SKIPPED! BONUS CLAIMED!", Color("ffd866"), 0.22, bool(office._prefers_reduced_motion()))
	if office._audio_feedback != null:
		office._audio_feedback.play_decision_resolved()
	_frame_tribute_toybox_camera(0.25)
	_refresh_tribute_ui()


func _on_tribute_buy_stamp() -> void:
	if office == null or office._simulation == null:
		return
	var res: Dictionary = office._simulation.perform_floor_toy_action(&"tribute_buy_stamp", -1) as Dictionary
	if not bool(res.get("accepted", false)):
		if office._audio_feedback != null:
			office._audio_feedback.play_denied(&"routing")
		return
	if _tribute_hud != null:
		_tribute_hud.play_stamp("DECK STAMPED!", Color("ff82e2"), 0.20, bool(office._prefers_reduced_motion()))
	if office._audio_feedback != null:
		office._audio_feedback.play_decision_resolved()
	_refresh_tribute_ui()


func _on_tribute_buy_policy() -> void:
	if office == null or office._simulation == null:
		return
	var res: Dictionary = office._simulation.perform_floor_toy_action(&"tribute_buy_policy", -1) as Dictionary
	if not bool(res.get("accepted", false)):
		if office._audio_feedback != null:
			office._audio_feedback.play_denied(&"routing")
		return
	var new_lvl := int(res.get("new_level", 2))
	if _tribute_hud != null:
		_tribute_hud.play_stamp("HAND LEVEL UP! LV.%d" % new_lvl, Color("7ee8fa"), 0.20, bool(office._prefers_reduced_motion()))
	if office._audio_feedback != null:
		office._audio_feedback.play_decision_resolved()
	_refresh_tribute_ui()


func _on_tribute_buy_voucher() -> void:
	if office == null or office._simulation == null:
		return
	var res: Dictionary = office._simulation.perform_floor_toy_action(&"tribute_buy_voucher", -1) as Dictionary
	if not bool(res.get("accepted", false)):
		if office._audio_feedback != null:
			office._audio_feedback.play_denied(&"routing")
		return
	if _tribute_hud != null:
		_tribute_hud.play_stamp("VOUCHER REDEEMED!", Color("ffd866"), 0.20, bool(office._prefers_reduced_motion()))
	if office._audio_feedback != null:
		office._audio_feedback.play_decision_resolved()
	_refresh_tribute_ui()


func _on_tribute_open_pack() -> void:
	if office == null or office._simulation == null:
		return
	var res: Dictionary = office._simulation.perform_floor_toy_action(&"tribute_open_pack", -1) as Dictionary
	if not bool(res.get("accepted", false)):
		if office._audio_feedback != null:
			office._audio_feedback.play_denied(&"routing")
		return
	if office._audio_feedback != null:
		office._audio_feedback.play_policy_stamp()
	_refresh_tribute_ui()


func _on_tribute_pick_pack(choice_index: int) -> void:
	if office == null or office._simulation == null:
		return
	var res: Dictionary = office._simulation.perform_floor_toy_action(&"tribute_pick_pack", choice_index) as Dictionary
	if not bool(res.get("accepted", false)):
		if office._audio_feedback != null:
			office._audio_feedback.play_denied(&"routing")
		return
	if _tribute_hud != null:
		_tribute_hud.play_stamp("FOIL CARD APPLIED!", Color("df88ff"), 0.20, bool(office._prefers_reduced_motion()))
	if office._audio_feedback != null:
		office._audio_feedback.play_decision_resolved()
	_refresh_tribute_ui()


func _on_tribute_skip_pack() -> void:
	if office == null or office._simulation == null:
		return
	office._simulation.perform_floor_toy_action(&"tribute_skip_pack", -1)
	if office._audio_feedback != null:
		office._audio_feedback.play_ui_tick()
	_refresh_tribute_ui()


func _on_tribute_hover_card_changed(card_index: int) -> void:
	if _tribute_hud != null:
		_tribute_hud.set_hovered_card_index(card_index)
	if _resolving_bell_sequence or office == null or office._simulation == null:
		return
	var run := FloorToyActionsScript.tribute_run_state(office._simulation)
	if _tribute_hud != null and run != null and is_inside_tree() and get_viewport() != null:
		_tribute_hud.sync_world_card_tethers(get_viewport().get_camera_3d(), office, run, office._simulation)
	if card_index < 0:
		if _stage_props != null:
			_stage_props.clear_active_perch_spotlight()
		return
	if run == null or card_index >= run.current_hand.size():
		return
	var c: Dictionary = run.current_hand[card_index] as Dictionary
	var suit_id := StringName(c.get("suit", &"gold_yolk"))
	var s_def: Dictionary = TributeRunDefsScript.CLAIM_SUITS.get(suit_id, TributeRunDefsScript.CLAIM_SUITS[&"gold_yolk"]) as Dictionary
	var s_col := Color(String(s_def.get("card_accent", "f0a824")))
	var ordered: Array[ChickenState] = []
	for w_val in office._simulation.workers:
		var w := w_val as ChickenState
		if w != null and w.employed:
			ordered.append(w)
	ordered.sort_custom(func(a: ChickenState, b: ChickenState) -> bool: return a.desk_index < b.desk_index)
	if ordered.is_empty():
		return
	var slot := run.selected_card_uids.size() if not bool(c.get("selected", false)) else maxi(0, run.selected_card_uids.find(int(c.get("uid", -1))))
	var target_w := ordered[slot % ordered.size()]
	if _stage_props != null:
		_stage_props.set_active_perch_spotlight(office.desk_world_position(target_w.desk_index), s_col, 0.72)
	var vw := office._worker_views.get(target_w.id) as ChickenView
	if vw != null and is_instance_valid(vw) and not bool(office._prefers_reduced_motion()):
		if suit_id == &"fox_hazard":
			vw.play_emotion(&"strain")
		else:
			vw.trigger_joy_hop(0.75)


func _on_tribute_open_hr_draft() -> void:
	if _resolving_bell_sequence or office == null or office._simulation == null:
		return
	var res: Dictionary = office._simulation.perform_floor_toy_action(&"tribute_open_hr_draft", -1) as Dictionary
	if not bool(res.get("accepted", false)):
		if office._audio_feedback != null:
			office._audio_feedback.play_denied(&"routing")
		return
	if office._audio_feedback != null:
		office._audio_feedback.play_policy_stamp()
	_refresh_tribute_ui()


func _on_tribute_close_hr_draft() -> void:
	if office == null or office._simulation == null:
		return
	office._simulation.perform_floor_toy_action(&"tribute_close_hr_draft", -1)
	if office._audio_feedback != null:
		office._audio_feedback.play_ui_tick()
	_refresh_tribute_ui()


func _on_tribute_pick_hr_candidate(choice_index: int) -> void:
	if office == null or office._simulation == null:
		return
	var res: Dictionary = office._simulation.perform_floor_toy_action(&"tribute_pick_hr_candidate", choice_index) as Dictionary
	if not bool(res.get("accepted", false)):
		if office._audio_feedback != null:
			office._audio_feedback.play_denied(&"routing")
		return
	office._apply_office_capacity_visibility(int(office._simulation.office_capacity), false)
	_snap_employed_hens_to_desks()
	var hired_id := int(res.get("hired_worker_id", -1))
	if hired_id >= 0:
		if _tribute_hud != null:
			_tribute_hud.set_inspected_worker_id(hired_id)
		var hired_view := office._worker_views.get(hired_id) as ChickenView
		if hired_view != null and is_instance_valid(hired_view):
			hired_view.play_emotion(&"promotion")
			hired_view.trigger_joy_hop(1.22)
			if office._office_atmosphere != null:
				office._office_atmosphere.pulse_egg_laid(hired_view.global_position + Vector3.UP * 0.9, &"golden")
	if office._audio_feedback != null:
		office._audio_feedback.play_decision_resolved()
	if _tribute_hud != null:
		_tribute_hud.play_stamp("SPECIALIST HIRED!", Color("ffd86b"), 0.22, bool(office._prefers_reduced_motion()))
	var snap: Dictionary = office._simulation.snapshot()
	_update_hen_plot_squares(snap)
	_update_worker_mood_tells(snap)
	_refresh_tribute_ui()


func _on_tribute_buy_hen_plot() -> void:
	if office == null or office._simulation == null:
		return
	var res: Dictionary = office._simulation.perform_floor_toy_action(&"tribute_buy_hen_plot", -1) as Dictionary
	if not bool(res.get("accepted", false)):
		if office._audio_feedback != null:
			office._audio_feedback.play_denied(&"routing")
		return
	office._apply_office_capacity_visibility(int(office._simulation.office_capacity), false)
	_snap_employed_hens_to_desks()
	var hired_id := int(res.get("hired_worker_id", -1))
	if hired_id >= 0:
		if _tribute_hud != null:
			_tribute_hud.set_inspected_worker_id(hired_id)
		var hired_view := office._worker_views.get(hired_id) as ChickenView
		if hired_view != null and is_instance_valid(hired_view):
			hired_view.play_emotion(&"promotion")
			if office._office_atmosphere != null:
				office._office_atmosphere.pulse_egg_laid(hired_view.global_position + Vector3.UP * 0.9, &"golden")
	if office._audio_feedback != null:
		office._audio_feedback.play_decision_resolved()
	if _tribute_hud != null:
		_tribute_hud.play_stamp("HEN RECRUITED!", Color("ffd86b"), 0.22, bool(office._prefers_reduced_motion()))
	_update_hen_plot_squares(office._simulation.snapshot())
	_refresh_tribute_ui()


func _on_tribute_start_next_shift() -> void:
	if office == null or office._simulation == null:
		return
	var res: Dictionary = office._simulation.perform_floor_toy_action(&"tribute_next_shift", -1) as Dictionary
	_copier_jammed_this_shift = false
	_copier_shift_elapsed = 0.0
	_set_copier_jam(false)
	_swap_source_worker_id = -1
	_drinking_bird_deployed_desk = -1
	if _tribute_hud != null:
		_tribute_hud.set_swap_source_worker_id(-1)
	if _drinking_bird_root != null:
		_drinking_bird_root.position = DRINKING_BIRD_COUNTER_WORLD
		_drinking_bird_root.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	if office._predator_encounter != null:
		office._predator_encounter.cancel_raid()
	if office._clock != null:
		office._clock.set_speed(0)
	_frame_tribute_toybox_camera(0.25)
	_set_legacy_top_clock_visible(false)
	_sync_pinned_rooster_from_run()
	var run := FloorToyActionsScript.tribute_run_state(office._simulation)
	if run != null and bool(res.get("spawn_boss_fox", false)) and office._predator_encounter != null:
		office._predator_encounter.start_basket_raid(FOX_ENTRY_WORLD, FOX_LURK_ROUTE, run.fox_hits_required(), true)
	if office._audio_feedback != null:
		office._audio_feedback.play_policy_stamp()
	_refresh_tribute_ui()


func _on_tribute_enter_overtime() -> void:
	if office == null or office._simulation == null:
		return
	office._simulation.perform_floor_toy_action(&"tribute_enter_overtime", -1)
	if office._audio_feedback != null:
		office._audio_feedback.play_policy_stamp()
	_refresh_tribute_ui()


func _on_tribute_rooster_target(worker_id: int) -> void:
	if _resolving_bell_sequence or office == null or office._simulation == null:
		return
	if _tribute_hud != null and worker_id >= 0:
		_tribute_hud.set_inspected_worker_id(worker_id)
	var pin_res: Dictionary = office._simulation.perform_floor_toy_action(&"tribute_pin_rooster", worker_id) as Dictionary
	_sync_pinned_rooster_from_run()
	if _tribute_hud != null and worker_id >= 0:
		var view := office._worker_views.get(worker_id) as ChickenView
		if view != null and is_instance_valid(view):
			var new_pin := int(pin_res.get("pinned_worker_id", -1))
			_tribute_hud.spawn_world_combo_popup(
				get_viewport().get_camera_3d(),
				view.home_world_position() + Vector3(0.0, 1.75, 0.0),
				"ROOSTER -> %s (×2.0 PTS)!" % _worker_name(worker_id) if new_pin >= 0 else "ROOSTER UNPINNED",
				Color("ffbe66") if new_pin >= 0 else Color("b8d0d6"),
				new_pin >= 0,
			)
	if office._audio_feedback != null:
		office._audio_feedback.play_ui_tick()
	_update_worker_mood_tells(office._simulation.snapshot())
	_refresh_tribute_ui()


func _on_tribute_swap_hen(worker_id: int) -> void:
	if _resolving_bell_sequence or office == null or office._simulation == null:
		return
	if _swap_source_worker_id < 0:
		_swap_source_worker_id = worker_id
		if _tribute_hud != null:
			_tribute_hud.set_swap_source_worker_id(worker_id)
		if office._audio_feedback != null:
			office._audio_feedback.play_ui_tick()
		_refresh_tribute_ui()
		return
	if _swap_source_worker_id == worker_id:
		_swap_source_worker_id = -1
		if _tribute_hud != null:
			_tribute_hud.set_swap_source_worker_id(-1)
		if office._audio_feedback != null:
			office._audio_feedback.play_ui_tick()
		_refresh_tribute_ui()
		return
	var src_id := _swap_source_worker_id
	_swap_source_worker_id = -1
	if _tribute_hud != null:
		_tribute_hud.set_swap_source_worker_id(-1)
	var swap_res: Dictionary = office._simulation.perform_floor_toy_action(&"tribute_swap_desks", src_id * 100 + worker_id) as Dictionary
	if not bool(swap_res.get("accepted", false)):
		if office._audio_feedback != null:
			office._audio_feedback.play_denied(&"routing")
		_refresh_tribute_ui()
		return
	for moved_id in [src_id, worker_id]:
		var w_state: ChickenState = null
		for w_val in office._simulation.workers:
			var cand := w_val as ChickenState
			if cand != null and cand.id == moved_id:
				w_state = cand
				break
		var vw := office._worker_views.get(moved_id) as ChickenView
		if w_state != null and vw != null and is_instance_valid(vw):
			var d_idx := w_state.desk_index
			vw.desk_index = d_idx
			vw.assign_office_route(
				office.call("entry_position", d_idx) as Vector3,
				office.call("chair_position", d_idx, true) as Vector3,
				office.call("break_position", d_idx) as Vector3,
				office.call("arrival_route", d_idx, true) as Array[Vector3],
				office.call("wellness_route", d_idx, true) as Array[Vector3],
				0,
			)
			vw.stage_at_workstation_for_introduction()
			vw.trigger_joy_hop(1.20)
	var snap: Dictionary = office._simulation.snapshot()
	office.call("_refresh_workstation_nameplates", snap)
	_sync_pinned_rooster_from_run()
	_update_hen_plot_squares(snap)
	_update_worker_mood_tells(snap)
	if _tribute_hud != null:
		_tribute_hud.play_stamp("PERCHES SWAPPED!", Color("6ff2da"), 0.22, bool(office._prefers_reduced_motion()))
	if office._audio_feedback != null:
		office._audio_feedback.play_policy_stamp()
	_refresh_tribute_ui()


func _activate_drinking_bird_decoy(target_worker_id: int = -1) -> void:
	if _resolving_bell_sequence or office == null or office._simulation == null:
		return
	var res: Dictionary = office._simulation.perform_floor_toy_action(&"drinking_bird_decoy", target_worker_id) as Dictionary
	if not bool(res.get("accepted", false)):
		if office._audio_feedback != null:
			office._audio_feedback.play_denied(&"routing")
		if _tribute_hud != null and _drinking_bird_root != null:
			_tribute_hud.spawn_world_combo_popup(
				get_viewport().get_camera_3d(),
				_drinking_bird_root.global_position + Vector3(0.0, 0.55, 0.0),
				String(res.get("reason", "NEED $4")),
				Color("ff9e80"),
			)
		return
	var d_idx := int(res.get("desk_index", 0))
	var wid := int(res.get("worker_id", -1))
	_drinking_bird_deployed_desk = d_idx
	if _drinking_bird_root != null:
		_drinking_bird_root.position = office.desk_world_position(d_idx) + Vector3(-0.26, 0.94, -0.16)
		_drinking_bird_root.rotation_degrees = Vector3(0.0, 0.0, 0.0)
	var vw := office._worker_views.get(wid) as ChickenView
	if vw != null and is_instance_valid(vw):
		vw.play_emotion(&"relief")
		vw.trigger_joy_hop(1.15)
	if _tribute_hud != null:
		_tribute_hud.spawn_world_combo_popup(
			get_viewport().get_camera_3d(),
			office.desk_world_position(d_idx) + Vector3(0.0, 1.78, 0.0),
			String(res.get("label", "DECOY DEPLOYED!")),
			Color("6ff2da"),
			true,
		)
		_tribute_hud.play_stamp("ROOSTER FOOLED! +0.20×", Color("6ff2da"), 0.22, bool(office._prefers_reduced_motion()))
	if office._audio_feedback != null:
		office._audio_feedback.play_decision_resolved()
	_update_worker_mood_tells(office._simulation.snapshot())
	_refresh_tribute_ui()


func _handle_tribute_shift_settled(settlement: Dictionary) -> void:
	if office == null:
		return
	if office._clock != null:
		office._clock.set_speed(0)
	if office._predator_encounter != null:
		office._predator_encounter.cancel_raid()
	_set_copier_jam(false)
	var passed := bool(settlement.get("passed", false))
	if passed:
		if _tribute_hud != null:
			_tribute_hud.play_stamp("QUOTA CLEARED!", Color("7ef2b3"), 0.16, bool(office._prefers_reduced_motion()))
		if office._management_presence != null:
			office._management_presence.play_review()
		if office._office_atmosphere != null:
			office._office_atmosphere.pulse_strategy_reward()
		if office._audio_feedback != null:
			office._audio_feedback.play_decision_resolved()
	else:
		if office._audio_feedback != null:
			office._audio_feedback.play_denied(&"routing")
	_refresh_tribute_ui()


func _refresh_tribute_ui() -> void:
	if _tribute_hud == null or office == null or office._simulation == null:
		return
	if _continuous_active:
		_sync_uniform_plot_zones()
		_snap_employed_hens_to_desks()
	var run := FloorToyActionsScript.tribute_run_state(office._simulation)
	if _stage_props != null:
		_stage_props.sync_from_run(run, office, _continuous_active)
	if run != null:
		var fox_lurking: bool = office._predator_encounter != null and bool(office._predator_encounter.is_raid_active())
		_tribute_hud.refresh(run, office._simulation, _resolving_bell_sequence, fox_lurking)
		if is_inside_tree() and get_viewport() != null:
			_tribute_hud.sync_world_card_tethers(get_viewport().get_camera_3d(), office, run, office._simulation)


func _purge_worker_views_from(min_worker_id: int) -> void:
	if office == null:
		return
	for wid in office._worker_views.keys().duplicate():
		if int(wid) >= min_worker_id:
			var extra_view := office._worker_views.get(wid) as ChickenView
			office._worker_views.erase(wid)
			if office._camera_controller != null:
				office._camera_controller.unregister_worker(int(wid))
			if extra_view != null and is_instance_valid(extra_view):
				extra_view.queue_free()
			_worker_tell_labels.erase(wid)


func _sync_uniform_plot_zones() -> void:
	if office == null:
		return
	if office._office_storytelling != null:
		var zm_root := office._office_storytelling.find_child("FarmBureauZoneMarkers", true, false) as Node3D
		if zm_root != null:
			for z_name in [
				"Zone_OpeningPerch00",
				"Zone_OpeningPerch01",
				"Zone_OpeningPerch02",
				"Zone_OpeningPerch03",
				"Zone_WestPerch04",
				"Zone_WestPerch05",
			]:
				var z_node := zm_root.find_child(z_name, false, false) as Node3D
				if z_node != null:
					z_node.visible = true
	for ws_val in office._workstations_by_index.values():
		var ws := ws_val as Node3D
		if ws == null or not is_instance_valid(ws):
			continue
		for rug_part_name in ["PerchRug", "RugSeam", "RugFrontSeam", "RugWovenInlay"]:
			for rug_node in ws.find_children(rug_part_name, "GeometryInstance3D", true, false):
				(rug_node as Node3D).visible = not _continuous_active
		# Un-hide the 3D Chickens! Hide camera-blocking cubicle partition backs & lower monitors into sleek ledgers!
		for wall_part_name in ["CubicleBack", "CubicleWing_L", "CubicleWing_R", "PanelTopTrim", "WorkProgressRail"]:
			for part_node in ws.find_children(wall_part_name, "Node3D", true, false):
				(part_node as Node3D).visible = not _continuous_active
		for mon_node in ws.find_children("Monitor*", "Node3D", true, false):
			(mon_node as Node3D).scale.y = 0.28 if _continuous_active else 1.0


func _install_unified_top_bar() -> void:
	if office == null or office._hud_top_bar == null or _top_rate_panel != null:
		return
	var top_bar := office._hud_top_bar as HBoxContainer
	_top_rate_panel = PanelContainer.new()
	_top_rate_panel.name = "CoopTopEconomyPill"
	_top_rate_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_rate_panel.add_theme_stylebox_override(
		"panel",
		_build_panel_style(Color("162832"), Color("4b737c"), 0.92, 8.0, 4.0),
	)
	_rate_readout = Label.new()
	_rate_readout.text = "+$0.00/s  ·  0 EGGS  ·  ×1.00"
	_rate_readout.add_theme_font_size_override("font_size", 13)
	_rate_readout.add_theme_color_override("font_color", Color("92e4c2"))
	_top_rate_panel.add_child(_rate_readout)
	top_bar.add_child(_top_rate_panel)
	if office._fund_status_host != null and office._fund_status_host.get_parent() == top_bar:
		top_bar.move_child(_top_rate_panel, office._fund_status_host.get_index() + 1)

	_top_speed_button = Button.new()
	_top_speed_button.name = "ToggleTributeSpeedTopButton"
	_top_speed_button.text = "SPEED 1×"
	_top_speed_button.theme_type_variation = &"SpeedButton"
	_top_speed_button.custom_minimum_size = Vector2(88.0, 32.0)
	_top_speed_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_top_speed_button.tooltip_text = "Cycle scoring animation speed between 1×, 2×, and 4×!"
	_top_speed_button.pressed.connect(func() -> void:
		if is_equal_approx(_tribute_speed_mult, 1.0):
			_tribute_speed_mult = 2.0
		elif is_equal_approx(_tribute_speed_mult, 2.0):
			_tribute_speed_mult = 4.0
		else:
			_tribute_speed_mult = 1.0
		_top_speed_button.text = "SPEED %d×" % roundi(_tribute_speed_mult)
		if office._audio_feedback != null:
			office._audio_feedback.play_ui_tick()
	)
	top_bar.add_child(_top_speed_button)

	_top_menu_button = Button.new()
	_top_menu_button.name = "ToggleTributeMainMenuTopButton"
	_top_menu_button.text = "MENU"
	_top_menu_button.theme_type_variation = &"SpeedButton"
	_top_menu_button.custom_minimum_size = Vector2(78.0, 32.0)
	_top_menu_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_top_menu_button.tooltip_text = "Open the Pecking Order Main Menu (Resume, Replay Tutorial, New Run, or Mode Switch)."
	_top_menu_button.pressed.connect(toggle_main_menu)
	top_bar.add_child(_top_menu_button)

	_top_hub_button = Button.new()
	_top_hub_button.name = "ToggleCoopHubTopButton"
	_top_hub_button.text = "HIDE HUB  [V]"
	_top_hub_button.theme_type_variation = &"SpeedButton"
	_top_hub_button.custom_minimum_size = Vector2(128.0, 32.0)
	_top_hub_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_top_hub_button.tooltip_text = "Open or hide the unified Coop Hub (Upgrades, Flock Care, and Economy Stats)."
	_top_hub_button.pressed.connect(toggle_hub)
	top_bar.add_child(_top_hub_button)
	if office._settings_button != null and office._settings_button.get_parent() == top_bar:
		top_bar.move_child(_top_speed_button, office._settings_button.get_index())
		top_bar.move_child(_top_menu_button, office._settings_button.get_index())
		top_bar.move_child(_top_hub_button, office._settings_button.get_index())
	_sync_top_hub_button()


func _sync_top_hub_button() -> void:
	if _top_hub_button == null:
		return
	_top_hub_button.visible = _continuous_active
	if _top_speed_button != null:
		_top_speed_button.visible = _continuous_active
	if _top_menu_button != null:
		_top_menu_button.visible = _continuous_active
	if _top_rate_panel != null:
		_top_rate_panel.visible = _continuous_active and (_tribute_hud == null or not _tribute_hud.visible)
	if _tribute_hud != null and _tribute_hud.visible:
		_top_hub_button.text = "HIDE ROSTER  [V]" if _tribute_hud.is_dock_open() else "ROSTER  [V]"
		return
	if _hub_open:
		_top_hub_button.text = "COOP HUB  [V]"
	elif _affordable_upgrades_cached > 0:
		_top_hub_button.text = "COOP HUB · %d  [V]" % _affordable_upgrades_cached
	else:
		_top_hub_button.text = "COOP HUB  [V]"


func _snap_employed_hens_to_desks() -> void:
	if office == null or office._simulation == null:
		return
	if office._west_second_perch_flex_furnishings != null:
		office._west_second_perch_flex_furnishings.visible = false
	for w_val in office._simulation.workers:
		var w := w_val as ChickenState
		if w == null or not w.employed:
			continue
		var view := office._worker_views.get(w.id) as ChickenView
		if view != null and is_instance_valid(view):
			if not _seated_worker_ids.has(w.id):
				_seated_worker_ids[w.id] = true
				view.stage_at_workstation_for_introduction()
			if _continuous_active:
				view.scale = Vector3.ONE * 1.46
				view.rotation_degrees.y = 20.0
				view.global_position = view.home_world_position() + Vector3(0.0, 0.18, 0.0)
				if view._hen_intent_marker != null:
					view._hen_intent_marker.visible = false
		office._simulation.set_worker_at_workstation(w.id, true)


func _build_panel_style(
	bg: Color,
	border: Color,
	alpha: float = 0.96,
	pad_x: float = 10.0,
	pad_y: float = 6.0
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(bg.r, bg.g, bg.b, alpha)
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = pad_x
	style.content_margin_right = pad_x
	style.content_margin_top = pad_y
	style.content_margin_bottom = pad_y
	return style


func _build_coop_hub() -> void:
	_upgrade_dock = PanelContainer.new()
	_upgrade_dock.name = "CoopIncrementalDock"
	_upgrade_dock.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_upgrade_dock.offset_left = -362.0
	_upgrade_dock.offset_right = -16.0
	_upgrade_dock.offset_top = 58.0
	_upgrade_dock.offset_bottom = 548.0
	_upgrade_dock.z_index = 24
	_upgrade_dock.visible = false
	_upgrade_dock.add_theme_stylebox_override(
		"panel",
		_build_panel_style(Color("13222b"), Color("d2ae61"), 0.96, 12.0, 10.0),
	)
	add_child(_upgrade_dock)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	_upgrade_dock.add_child(outer)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 8)
	outer.add_child(header_row)

	var title := Label.new()
	title.text = "COOP HUB"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color("f4d37d"))
	header_row.add_child(title)

	var close_btn := Button.new()
	close_btn.name = "ToggleUpgradeDockButton"
	close_btn.text = "×  [V]"
	close_btn.custom_minimum_size = Vector2(58.0, 26.0)
	close_btn.add_theme_font_size_override("font_size", 11)
	close_btn.theme_type_variation = &"DecisionChoiceButton"
	close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_btn.pressed.connect(toggle_hub)
	header_row.add_child(close_btn)

	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 6)
	outer.add_child(tab_bar)
	var tab_labels := {
		&"upgrades": "UPGRADES",
		&"flock": "FLOCK",
		&"stats": "STATS",
	}
	for tab_id in HUB_TABS:
		var t_btn := Button.new()
		t_btn.name = "CoopHubTab_%s" % String(tab_id)
		t_btn.text = String(tab_labels[tab_id])
		t_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t_btn.custom_minimum_size = Vector2(0.0, 30.0)
		t_btn.add_theme_font_size_override("font_size", 12)
		t_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		t_btn.pressed.connect(_select_hub_tab.bind(tab_id))
		tab_bar.add_child(t_btn)
		_tab_buttons[tab_id] = t_btn

	_build_upgrades_tab(outer)
	_build_flock_tab(outer)
	_build_stats_tab(outer)


func _build_upgrades_tab(outer: VBoxContainer) -> void:
	_upgrades_page = VBoxContainer.new()
	_upgrades_page.name = "CoopHubUpgradesPage"
	_upgrades_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_upgrades_page.add_theme_constant_override("separation", 6)
	outer.add_child(_upgrades_page)

	for up_id in FloorToyActionsScript.INCREMENTAL_UPGRADE_ORDER:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _build_panel_style(Color("1a2a33"), Color("364d57"), 0.94, 9.0, 6.0))
		_upgrades_page.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 1)
		row.add_child(info)
		var name_lbl := Label.new()
		name_lbl.add_theme_font_size_override("font_size", 13)
		name_lbl.add_theme_color_override("font_color", Color("f2ebd9"))
		info.add_child(name_lbl)
		var desc_lbl := Label.new()
		desc_lbl.add_theme_font_size_override("font_size", 11)
		desc_lbl.add_theme_color_override("font_color", Color("a8c0c7"))
		desc_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		info.add_child(desc_lbl)
		var buy_btn := Button.new()
		buy_btn.name = "BuyIncremental_%s" % String(up_id)
		buy_btn.custom_minimum_size = Vector2(82.0, 38.0)
		buy_btn.add_theme_font_size_override("font_size", 13)
		buy_btn.theme_type_variation = &"DecisionChoiceButton"
		buy_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		buy_btn.pressed.connect(_on_buy_incremental_pressed.bind(up_id))
		row.add_child(buy_btn)
		_upgrade_rows[up_id] = {
			"card": card,
			"name_label": name_lbl,
			"desc_label": desc_lbl,
			"button": buy_btn,
		}


func _build_flock_tab(outer: VBoxContainer) -> void:
	_flock_page = VBoxContainer.new()
	_flock_page.name = "CoopHubFlockPage"
	_flock_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_flock_page.add_theme_constant_override("separation", 6)
	_flock_page.visible = false
	outer.add_child(_flock_page)

	var top_strip := HBoxContainer.new()
	top_strip.add_theme_constant_override("separation", 8)
	_flock_page.add_child(top_strip)

	_flock_header_label = Label.new()
	_flock_header_label.text = "ACTIVE FLOCK  ·  4 / 6"
	_flock_header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_flock_header_label.add_theme_font_size_override("font_size", 12)
	_flock_header_label.add_theme_color_override("font_color", Color("a8c8cf"))
	top_strip.add_child(_flock_header_label)

	_feed_party_btn = Button.new()
	_feed_party_btn.name = "CoopHubFeedPartyButton"
	_feed_party_btn.text = "FEED PARTY"
	_feed_party_btn.custom_minimum_size = Vector2(138.0, 28.0)
	_feed_party_btn.add_theme_font_size_override("font_size", 11)
	_feed_party_btn.theme_type_variation = &"DecisionChoiceButton"
	_feed_party_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_feed_party_btn.pressed.connect(_on_hub_feed_party_pressed)
	top_strip.add_child(_feed_party_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_flock_page.add_child(scroll)

	_flock_list_vbox = VBoxContainer.new()
	_flock_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_flock_list_vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(_flock_list_vbox)


func _build_stats_tab(outer: VBoxContainer) -> void:
	_stats_page = VBoxContainer.new()
	_stats_page.name = "CoopHubStatsPage"
	_stats_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stats_page.add_theme_constant_override("separation", 8)
	_stats_page.visible = false
	outer.add_child(_stats_page)

	var ledger_card := PanelContainer.new()
	ledger_card.add_theme_stylebox_override("panel", _build_panel_style(Color("1a2a33"), Color("496873"), 0.94, 10.0, 8.0))
	_stats_page.add_child(ledger_card)
	_stats_ledger_label = Label.new()
	_stats_ledger_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_ledger_label.add_theme_font_size_override("font_size", 12)
	_stats_ledger_label.add_theme_color_override("font_color", Color("eef2e6"))
	ledger_card.add_child(_stats_ledger_label)

	var mult_card := PanelContainer.new()
	mult_card.add_theme_stylebox_override("panel", _build_panel_style(Color("1a2a33"), Color("496873"), 0.94, 10.0, 8.0))
	_stats_page.add_child(mult_card)
	_stats_mult_label = Label.new()
	_stats_mult_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_mult_label.add_theme_font_size_override("font_size", 12)
	_stats_mult_label.add_theme_color_override("font_color", Color("cde2dc"))
	mult_card.add_child(_stats_mult_label)

	var help_card := PanelContainer.new()
	help_card.add_theme_stylebox_override("panel", _build_panel_style(Color("17262f"), Color("3a535d"), 0.94, 10.0, 8.0))
	_stats_page.add_child(help_card)
	var help_lbl := Label.new()
	help_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help_lbl.add_theme_font_size_override("font_size", 11)
	help_lbl.add_theme_color_override("font_color", Color("a9c0c7"))
	help_lbl.text = (
		"FLOOR CONTROLS\n"
		+ "• Click any working hen for an instant Peck Boost\n"
		+ "• Click Coffee Urn ($3) or Break Couch to refresh tired hens\n"
		+ "• Click or drag files onto matching colored desks (+25% speed)\n"
		+ "• Glide cursor over eggs or click copier / fox for bonus cash\n"
		+ "• Right-drag / Scroll to pan & zoom  ·  Space pauses  ·  V toggles Hub"
	)
	help_card.add_child(help_lbl)

	_stats_restart_btn = Button.new()
	_stats_restart_btn.name = "CoopHubClearRestartButton"
	_stats_restart_btn.text = "CLEAR & RESTART COOP"
	_stats_restart_btn.custom_minimum_size = Vector2(0.0, 34.0)
	_stats_restart_btn.add_theme_font_size_override("font_size", 12)
	_stats_restart_btn.theme_type_variation = &"DecisionChoiceButton"
	_stats_restart_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_stats_restart_btn.pressed.connect(_on_hub_clear_restart_pressed)
	_stats_page.add_child(_stats_restart_btn)


func _on_hub_clear_restart_pressed() -> void:
	var now_msec := Time.get_ticks_msec()
	if _stats_restart_armed_until_msec > now_msec:
		clear_and_restart_coop()
		return
	_stats_restart_armed_until_msec = now_msec + 4500
	if _stats_restart_btn != null:
		_stats_restart_btn.text = "CONFIRM RESTART? (CLICK AGAIN)"
	if office != null:
		office._publish_status_copy("CLICK CONFIRM RESTART AGAIN TO WIPE PROGRESS & START DAY 1 ($25.00, SQUARE 1)", false)


func _select_hub_tab(tab_id: StringName) -> void:
	if tab_id not in HUB_TABS:
		return
	_active_tab = tab_id
	if _upgrades_page != null:
		_upgrades_page.visible = tab_id == &"upgrades"
	if _flock_page != null:
		_flock_page.visible = tab_id == &"flock"
	if _stats_page != null:
		_stats_page.visible = tab_id == &"stats"
	for id_key in _tab_buttons.keys():
		var btn := _tab_buttons[id_key] as Button
		if btn == null:
			continue
		var is_sel: bool = id_key == tab_id
		var style := _build_panel_style(
			Color("254348") if is_sel else Color("17262f"),
			Color("f4d37d") if is_sel else Color("38505a"),
			0.96,
			8.0,
			4.0,
		)
		btn.add_theme_stylebox_override("normal", style)
		btn.add_theme_stylebox_override("hover", style)
		btn.add_theme_stylebox_override("pressed", style)
		btn.add_theme_color_override("font_color", Color("fff1bd") if is_sel else Color("adc2c9"))
	if office != null and office._simulation != null:
		_refresh_incremental_ui(office._simulation.snapshot())


func _on_hub_feed_party_pressed() -> void:
	if office == null:
		return
	office.call("_on_feed_pressed")


func _on_buy_incremental_pressed(upgrade_id: StringName) -> void:
	if office == null or office._simulation == null:
		return
	var receipt: Dictionary = office._simulation.purchase_incremental_upgrade(upgrade_id) as Dictionary
	if not bool(receipt.get("accepted", false)):
		office._publish_status_copy(String(receipt.get("reason", "NOT ENOUGH CASH")), false)
		if office._audio_feedback != null:
			office._audio_feedback.play_denied(&"routing")
		return
	_snap_employed_hens_to_desks()
	var hired_id := int(receipt.get("hired_worker_id", -1))
	if hired_id >= 0:
		var hired_view := office._worker_views.get(hired_id) as ChickenView
		if hired_view != null and is_instance_valid(hired_view):
			hired_view.play_emotion(&"promotion")
			if office._office_atmosphere != null:
				office._office_atmosphere.pulse_egg_laid(hired_view.global_position + Vector3.UP * 0.9, &"golden")
			if office._management_presence != null:
				office._management_presence.dispatch_rooster_visit(
					hired_view.home_world_position() + Vector3(0.0, 0.0, -1.15),
					1.6,
				)
	elif office._management_presence != null:
		for w_val in office._simulation.workers:
			var w_state := w_val as ChickenState
			if w_state != null and w_state.employed:
				var target_view := office._worker_views.get(w_state.id) as ChickenView
				if target_view != null and is_instance_valid(target_view):
					target_view.play_emotion(&"proud")
					office._management_presence.dispatch_rooster_visit(
						target_view.home_world_position() + Vector3(0.0, 0.0, -1.15),
						1.25,
					)
					break
	if office._audio_feedback != null:
		office._audio_feedback.play_decision_resolved()
	if office._office_atmosphere != null:
		office._office_atmosphere.pulse_strategy_reward()
	office._publish_status_copy(String(receipt.get("label", "UPGRADE PURCHASED!")), false)


func _refresh_incremental_ui(snapshot: Dictionary) -> void:
	if not _continuous_active or office == null or office._simulation == null:
		return
	if office._routing_ui != null:
		office._routing_ui.visible = false
	var cash_cents: int = int(office._simulation.revenue_cents)
	if _last_cash_cents >= 0 and cash_cents > _last_cash_cents:
		_income_samples.append({"t": _elapsed, "cents": cash_cents - _last_cash_cents})
	_last_cash_cents = cash_cents
	_eggs_total_cached = int(snapshot.get("eggs_total", snapshot.get("eggs_today", 0)))

	var catalog: Array[Dictionary] = office._simulation.incremental_upgrade_catalog()
	var affordable_count := 0
	for entry in catalog:
		var up_id := StringName(entry.get("id", &""))
		var affordable := bool(entry.get("affordable", false))
		if affordable:
			affordable_count += 1
		var ui_row: Dictionary = _upgrade_rows.get(up_id, {}) as Dictionary
		if ui_row.is_empty():
			continue
		var name_lbl := ui_row["name_label"] as Label
		var desc_lbl := ui_row["desc_label"] as Label
		var btn := ui_row["button"] as Button
		var card := ui_row["card"] as PanelContainer
		var lvl := int(entry.get("level", 0))
		var maxed := bool(entry.get("maxed", false))
		name_lbl.text = "%s  ·  Lv.%d" % [String(entry.get("title", "")), lvl]
		desc_lbl.text = String(entry.get("description", ""))
		btn.disabled = not affordable
		btn.text = "MAX" if maxed else "$%d" % (int(entry.get("cost_cents", 0)) / 100)
		card.add_theme_stylebox_override(
			"panel",
			_build_panel_style(
				Color("1f3838") if affordable else Color("1a2a33"),
				Color("84d9ad") if affordable else Color("364d57"),
				0.94,
				9.0,
				6.0,
			),
		)
	_affordable_upgrades_cached = affordable_count
	var up_tab_btn := _tab_buttons.get(&"upgrades") as Button
	if up_tab_btn != null:
		up_tab_btn.text = "UPGRADES (%d)" % affordable_count if affordable_count > 0 else "UPGRADES"
	_sync_top_hub_button()
	_refresh_tribute_ui()
	_refresh_flock_tab(snapshot, cash_cents)
	_refresh_stats_tab(snapshot, cash_cents)


func _refresh_flock_tab(snapshot: Dictionary, cash_cents: int) -> void:
	if _flock_list_vbox == null:
		return
	var workers: Array = snapshot.get("workers", []) as Array
	var employed_list: Array[Dictionary] = []
	for w_val in workers:
		var w := w_val as Dictionary
		if bool(w.get("employed", true)):
			employed_list.append(w)
	var fl_tab_btn := _tab_buttons.get(&"flock") as Button
	if fl_tab_btn != null:
		fl_tab_btn.text = "FLOCK (%d)" % employed_list.size()
	var cap: int = int(snapshot.get("office_capacity", office._simulation.office_capacity))
	_flock_header_label.text = "ACTIVE FLOCK  ·  %d / %d DESKS" % [employed_list.size(), cap]
	var party_tuning: Dictionary = DepartmentSimulation.FEED_PARTY_TUNING
	var party_cost_cents: int = int(party_tuning.get("cost_cents", 1800))
	var party_used: bool = bool(snapshot.get("feed_party_used_today", false))
	_feed_party_btn.text = "PARTY USED" if party_used else "FEED PARTY  $%d" % (party_cost_cents / 100)
	_feed_party_btn.disabled = party_used or cash_cents < party_cost_cents

	var color_mode := StringName(String(office._player_preferences.get("color_vision_mode", "default")))
	for w in employed_list:
		var wid := int(w.get("id", -1))
		if wid < 0:
			continue
		var row_ui: Dictionary = _ensure_flock_worker_row(wid)
		var title_lbl := row_ui["title"] as Label
		var state_lbl := row_ui["state"] as Label
		var coffee_btn := row_ui["coffee_btn"] as Button
		var spec := StringName(String(w.get("specialty", "nest_damage")))
		var spec_col := Palette.lane_color(spec, color_mode).lightened(0.22)
		var spec_name := String(spec).replace("_", " ").to_upper()
		var w_name := String(w.get("name", "Hen")).to_upper()
		var progress_pct := roundi(float(w.get("work_progress", 0.0)))
		var fatigue := roundi(float(w.get("fatigue", 0.0)))
		var stress := roundi(float(w.get("stress", 0.0)))
		var working: bool = String(w.get("work_state", "idle")) == "working" or progress_pct > 0
		title_lbl.text = "● %s  ·  %s" % [w_name, spec_name]
		title_lbl.add_theme_color_override("font_color", spec_col)
		state_lbl.text = "%s  ·  FATIGUE %d%%  ·  STRESS %d%%" % [
			"PECKING %d%%" % progress_pct if working else "READY",
			fatigue,
			stress,
		]
		coffee_btn.disabled = cash_cents < 300


func _ensure_flock_worker_row(worker_id: int) -> Dictionary:
	if _flock_rows.has(worker_id):
		return _flock_rows[worker_id] as Dictionary
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _build_panel_style(Color("1a2a33"), Color("38505a"), 0.94, 8.0, 6.0))
	_flock_list_vbox.add_child(card)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	card.add_child(vbox)
	var title_lbl := Label.new()
	title_lbl.add_theme_font_size_override("font_size", 12)
	vbox.add_child(title_lbl)
	var state_lbl := Label.new()
	state_lbl.add_theme_font_size_override("font_size", 11)
	state_lbl.add_theme_color_override("font_color", Color("b4cad0"))
	vbox.add_child(state_lbl)
	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 5)
	vbox.add_child(act_row)

	var boost_btn := Button.new()
	boost_btn.text = "BOOST"
	boost_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boost_btn.custom_minimum_size = Vector2(0.0, 26.0)
	boost_btn.add_theme_font_size_override("font_size", 11)
	boost_btn.theme_type_variation = &"DecisionChoiceButton"
	boost_btn.pressed.connect(_execute_floor_action.bind(&"click_peck_boost", worker_id))
	act_row.add_child(boost_btn)

	var coffee_btn := Button.new()
	coffee_btn.text = "COFFEE $3"
	coffee_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coffee_btn.custom_minimum_size = Vector2(0.0, 26.0)
	coffee_btn.add_theme_font_size_override("font_size", 11)
	coffee_btn.theme_type_variation = &"DecisionChoiceButton"
	coffee_btn.pressed.connect(_execute_floor_action.bind(&"deliver_coffee", worker_id))
	act_row.add_child(coffee_btn)

	var break_btn := Button.new()
	break_btn.text = "REST"
	break_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	break_btn.custom_minimum_size = Vector2(0.0, 26.0)
	break_btn.add_theme_font_size_override("font_size", 11)
	break_btn.theme_type_variation = &"DecisionChoiceButton"
	break_btn.pressed.connect(_execute_floor_action.bind(&"couch_break", worker_id))
	act_row.add_child(break_btn)

	var entry := {
		"card": card,
		"title": title_lbl,
		"state": state_lbl,
		"coffee_btn": coffee_btn,
	}
	_flock_rows[worker_id] = entry
	return entry


func _refresh_stats_tab(snapshot: Dictionary, cash_cents: int) -> void:
	if _stats_ledger_label == null or _stats_mult_label == null:
		return
	var day_num := int(snapshot.get("day", 1))
	var eggs_today := int(snapshot.get("eggs_today", 0))
	var quota := maxi(1, int(snapshot.get("quota_target", 16)))
	var golden_total := int(snapshot.get("golden_eggs", 0))
	var cracked_total := int(snapshot.get("cracked_eggs", 0))
	var val_mult: float = FloorToyActionsScript.egg_value_multiplier(office._simulation)
	var rollover_dollars := roundi(25.0 * float(day_num) * val_mult) if eggs_today >= quota else 8 * day_num
	_stats_ledger_label.text = (
		"ECONOMY LEDGER  ·  DAY %d\n" % day_num
		+ "Cash Balance:  $%.2f  (+%.2f / sec)\n" % [float(cash_cents) / 100.0, _smoothed_cents_per_sec / 100.0]
		+ "Lifetime Eggs:  %d  (%d Golden · %d Cracked)\n" % [_eggs_total_cached, golden_total, cracked_total]
		+ "5:00 PM Rollover Bonus:  %d / %d Eggs  (+$%d)" % [eggs_today, quota, rollover_dollars]
	)
	var spd_mult: float = FloorToyActionsScript.peck_speed_multiplier(office._simulation)
	var gold_pct: int = roundi(FloorToyActionsScript.golden_egg_chance(office._simulation, null) * 100.0)
	var sweep_bonus: int = FloorToyActionsScript.sweep_bonus_dollars(office._simulation)
	var auto_on: bool = FloorToyActionsScript.incremental_level(office._simulation, &"auto_sweeper") > 0
	var crack_mult: float = FloorToyActionsScript.crack_risk_multiplier(office._simulation)
	_stats_mult_label.text = (
		"ACTIVE MULTIPLIERS\n"
		+ "Peck Speed:  ×%.2f      Egg Value:  ×%.2f\n" % [spd_mult, val_mult]
		+ "Golden Chance:  %d%%     Crack Risk:  ×%.2f\n" % [gold_pct, crack_mult]
		+ "Egg Sweep Bonus:  +$%d/egg  (%s)" % [sweep_bonus, "AUTO-SWEEP ON" if auto_on else "CURSOR SWEEP"]
	)


func _build_hover_pill() -> void:
	_hover_pill = PanelContainer.new()
	_hover_pill.name = "WorldPropHoverPill"
	_hover_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_pill.z_index = 85
	_hover_pill.visible = false
	_hover_pill.add_theme_stylebox_override("panel", _build_panel_style(Color("16252f"), Color("8dc5b8")))
	add_child(_hover_pill)
	_hover_pill_label = Label.new()
	_hover_pill_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_pill_label.add_theme_font_size_override("font_size", 12)
	_hover_pill_label.add_theme_color_override("font_color", Color("eef6f2"))
	_hover_pill.add_child(_hover_pill_label)


func _build_drag_ghost() -> void:
	_drag_ghost = PanelContainer.new()
	_drag_ghost.name = "FloorToyDragGhost"
	_drag_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drag_ghost.z_index = 92
	_drag_ghost.visible = false
	_drag_ghost.add_theme_stylebox_override("panel", _build_panel_style(Color("192832"), Color("f2ca68")))
	add_child(_drag_ghost)
	_drag_ghost_label = Label.new()
	_drag_ghost_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drag_ghost_label.add_theme_font_size_override("font_size", 13)
	_drag_ghost_label.add_theme_color_override("font_color", Color("fff0bd"))
	_drag_ghost.add_child(_drag_ghost_label)


func _build_dynamic_intake_stack() -> void:
	if office == null:
		return
	var claim_intake := office.find_child("ClaimIntake", true, false) as Node3D
	if claim_intake == null:
		return
	_intake_stack_root = Node3D.new()
	_intake_stack_root.name = "IntakeLiveBacklogStack"
	_intake_stack_root.position = Vector3(9.50, 1.37, 5.35)
	claim_intake.add_child(_intake_stack_root)
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(0.92, 0.048, 1.04)
	for idx in 14:
		var slab := MeshInstance3D.new()
		slab.name = "BacklogFolder_%02d" % idx
		slab.mesh = box_mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("d8d1be")
		mat.roughness = 0.78
		slab.material_override = mat
		slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		slab.position = Vector3(sin(float(idx) * 1.7) * 0.035, float(idx) * 0.052, cos(float(idx) * 2.1) * 0.03)
		slab.rotation_degrees.y = sin(float(idx) * 2.3) * 5.5
		slab.visible = false
		_intake_stack_root.add_child(slab)
		_intake_stack_layers.append(slab)
		_intake_stack_materials.append(mat)
	var ring_mesh := CylinderMesh.new()
	ring_mesh.top_radius = 0.78
	ring_mesh.bottom_radius = 0.78
	ring_mesh.height = 0.025
	_intake_overdue_ring = MeshInstance3D.new()
	_intake_overdue_ring.name = "IntakeOverduePulse"
	_intake_overdue_ring.mesh = ring_mesh
	_intake_overdue_ring.position = Vector3(0.0, -0.18, 0.0)
	_intake_overdue_ring.material_override = office._emissive_material(Color("e26a5a"), 0.75)
	_intake_overdue_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_intake_overdue_ring.visible = false
	_intake_stack_root.add_child(_intake_overdue_ring)


func _instantiate_plot_kit() -> Node3D:
	if _coop_plot_kit_scene == null and ResourceLoader.exists("res://assets/models/coop_plot_kit.glb"):
		_coop_plot_kit_scene = load("res://assets/models/coop_plot_kit.glb") as PackedScene
	if _coop_plot_kit_scene != null:
		return _coop_plot_kit_scene.instantiate() as Node3D
	return null


func _ensure_kit_meshes_cached() -> void:
	if _kit_meshes_initialized:
		return
	_kit_meshes_initialized = true
	var kit := _instantiate_plot_kit()
	if kit == null:
		return
	var frame_inst := kit.find_child("PlotTimberFrame", true, false) as MeshInstance3D
	if frame_inst != null:
		_cached_plot_frame_mesh = frame_inst.mesh
	var bp_inst := kit.find_child("BlueprintPlotProps", true, false) as MeshInstance3D
	if bp_inst != null:
		_cached_blueprint_props_mesh = bp_inst.mesh
	var lamp_inst := kit.find_child("BankerDeskLamp", true, false) as MeshInstance3D
	if lamp_inst != null:
		_cached_banker_lamp_mesh = lamp_inst.mesh
	var nest_inst := kit.find_child("WovenEggNestMesh", true, false) as MeshInstance3D
	if nest_inst != null:
		_cached_egg_nest_mesh = nest_inst.mesh
	var shell_inst := kit.find_child("SculptedEggShellMesh", true, false) as MeshInstance3D
	if shell_inst != null:
		_cached_egg_shell_mesh = shell_inst.mesh
	var urn_inst := kit.find_child("SculptedCoffeeUrnMesh", true, false) as MeshInstance3D
	if urn_inst != null:
		_cached_coffee_urn_mesh = urn_inst.mesh
	var cooler_inst := kit.find_child("SculptedWaterCoolerTrimMesh", true, false) as MeshInstance3D
	if cooler_inst != null:
		_cached_water_cooler_trim_mesh = cooler_inst.mesh
	var scale_inst := kit.find_child("SculptedEggScaleTrimMesh", true, false) as MeshInstance3D
	if scale_inst != null:
		_cached_egg_scale_trim_mesh = scale_inst.mesh
	var basket_inst := kit.find_child("SculptedExecutiveBasketTrimMesh", true, false) as MeshInstance3D
	if basket_inst != null:
		_cached_basket_trim_mesh = basket_inst.mesh
	var copier_inst := kit.find_child("SculptedCopierDetailMesh", true, false) as MeshInstance3D
	if copier_inst != null:
		_cached_copier_detail_mesh = copier_inst.mesh
	var copier_lid_inst := kit.find_child("SculptedCopierLidHandleMesh", true, false) as MeshInstance3D
	if copier_lid_inst != null:
		_cached_copier_lid_handle_mesh = copier_lid_inst.mesh
	var sofa_inst := kit.find_child("SculptedBreakSofaTrimMesh", true, false) as MeshInstance3D
	if sofa_inst != null:
		_cached_break_sofa_trim_mesh = sofa_inst.mesh
	var windmill_inst := kit.find_child("SculptedWindmillRotorMesh", true, false) as MeshInstance3D
	if windmill_inst != null:
		_cached_windmill_rotor_mesh = windmill_inst.mesh
	var fan_hub_inst := kit.find_child("SculptedCeilingFanHubMesh", true, false) as MeshInstance3D
	if fan_hub_inst != null:
		_cached_ceiling_fan_hub_mesh = fan_hub_inst.mesh
	var fan_rotor_inst := kit.find_child("SculptedCeilingFanRotorMesh", true, false) as MeshInstance3D
	if fan_rotor_inst != null:
		_cached_ceiling_fan_rotor_mesh = fan_rotor_inst.mesh
	var intake_trim_inst := kit.find_child("SculptedIntakeCounterTrimMesh", true, false) as MeshInstance3D
	if intake_trim_inst != null:
		_cached_intake_counter_trim_mesh = intake_trim_inst.mesh
	var cab_trim_inst := kit.find_child("SculptedFileCabinetTrimMesh", true, false) as MeshInstance3D
	if cab_trim_inst != null:
		_cached_file_cabinet_trim_mesh = cab_trim_inst.mesh
	var cab_drw_inst := kit.find_child("SculptedOpenFileDrawerMesh", true, false) as MeshInstance3D
	if cab_drw_inst != null:
		_cached_open_file_drawer_mesh = cab_drw_inst.mesh
	kit.free()


func _build_room_hero_props_and_actuators() -> void:
	if office == null:
		return
	_ensure_kit_meshes_cached()
	var breakroom := office.find_child("BaselineBreakroom", true, false) as Node3D
	if breakroom != null:
		if _cached_coffee_urn_mesh != null:
			var urn_mesh := MeshInstance3D.new()
			urn_mesh.name = "SculptedCoffeeUrnMesh"
			urn_mesh.mesh = _cached_coffee_urn_mesh
			urn_mesh.position = Vector3(-10.99, 1.00, -2.35)
			urn_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			breakroom.add_child(urn_mesh)
		if _cached_water_cooler_trim_mesh != null:
			var cooler_trim := MeshInstance3D.new()
			cooler_trim.name = "SculptedWaterCoolerTrimMesh"
			cooler_trim.mesh = _cached_water_cooler_trim_mesh
			cooler_trim.position = Vector3(-11.05, 0.95, -3.15)
			cooler_trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			breakroom.add_child(cooler_trim)
		if _cached_break_sofa_trim_mesh != null:
			var sofa_trim := MeshInstance3D.new()
			sofa_trim.name = "SculptedBreakSofaTrimMesh"
			sofa_trim.mesh = _cached_break_sofa_trim_mesh
			sofa_trim.position = Vector3(-11.31, 0.0, 1.18)
			sofa_trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			breakroom.add_child(sofa_trim)
	var egg_basket := office.find_child("ExecutiveEggBasket", true, false) as Node3D
	if egg_basket != null and _cached_basket_trim_mesh != null:
		var basket_trim := MeshInstance3D.new()
		basket_trim.name = "SculptedExecutiveBasketTrimMesh"
		basket_trim.mesh = _cached_basket_trim_mesh
		basket_trim.position = Vector3(9.40, 0.0, -6.85)
		basket_trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		egg_basket.add_child(basket_trim)
	var claim_intake := office.find_child("ClaimIntake", true, false) as Node3D
	if claim_intake != null:
		if _cached_intake_counter_trim_mesh != null:
			var counter_trim := MeshInstance3D.new()
			counter_trim.name = "SculptedIntakeCounterTrimMesh"
			counter_trim.mesh = _cached_intake_counter_trim_mesh
			counter_trim.position = Vector3(9.55, 0.0, 5.35)
			counter_trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			claim_intake.add_child(counter_trim)
		if _cached_egg_scale_trim_mesh != null:
			var scale_trim := MeshInstance3D.new()
			scale_trim.name = "SculptedEggScaleTrimMesh"
			scale_trim.mesh = _cached_egg_scale_trim_mesh
			scale_trim.position = Vector3(10.10, 1.11, 5.73)
			scale_trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			claim_intake.add_child(scale_trim)
		_egg_scale_needle = claim_intake.find_child("EggScaleNeedle", true, false) as Node3D
		_egg_scale_pan = claim_intake.find_child("EggScalePan", true, false) as Node3D
		if _egg_scale_pan != null:
			_egg_scale_pan_rest_pos = _egg_scale_pan.position
		_intake_bell = claim_intake.find_child("IntakeServiceBell", true, false) as Node3D
		if _intake_bell != null:
			_intake_bell_rest_pos = _intake_bell.position
		_intake_stamp = claim_intake.find_child("IntakeStampHandle", true, false) as Node3D
		if _intake_stamp != null:
			_intake_stamp_rest_pos = _intake_stamp.position
	_clock_hour_hand = office.find_child("OfficeClockHourHand", true, false) as Node3D
	_clock_minute_hand = office.find_child("OfficeClockMinuteHand", true, false) as Node3D
	_copier_lid = office.find_child("CopierLid", true, false) as Node3D
	if _copier_lid != null:
		_copier_lid_rest_pos = _copier_lid.position
		_copier_lid_rest_rot = _copier_lid.rotation_degrees
		if _cached_copier_lid_handle_mesh != null:
			var lid_handle := MeshInstance3D.new()
			lid_handle.name = "SculptedCopierLidHandleMesh"
			lid_handle.mesh = _cached_copier_lid_handle_mesh
			lid_handle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_copier_lid.add_child(lid_handle)
	var office_shell := office.find_child("OfficeShell", true, false) as Node3D
	if office_shell != null:
		if _cached_copier_detail_mesh != null:
			var copier_detail := MeshInstance3D.new()
			copier_detail.name = "SculptedCopierDetailMesh"
			copier_detail.mesh = _cached_copier_detail_mesh
			copier_detail.position = Vector3(10.25, 0.0, 0.0)
			copier_detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			office_shell.add_child(copier_detail)
		if _cached_windmill_rotor_mesh != null:
			var tower_mat := StandardMaterial3D.new()
			tower_mat.albedo_color = Color("7b8688")
			tower_mat.roughness = 0.55
			tower_mat.metallic = 0.35
			var leg_mesh := BoxMesh.new()
			leg_mesh.size = Vector3(0.024, 0.44, 0.018)
			for side_s in [-1.0, 1.0]:
				var tower_leg := MeshInstance3D.new()
				tower_leg.name = "PastureWindmillLeg_%d" % int(side_s)
				tower_leg.mesh = leg_mesh
				tower_leg.position = Vector3(6.08 + side_s * 0.055, 1.48, -8.652)
				tower_leg.rotation_degrees.z = side_s * 9.5
				tower_leg.material_override = tower_mat
				tower_leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				office_shell.add_child(tower_leg)
			var rotor := MeshInstance3D.new()
			rotor.name = "SculptedWindmillRotorMesh"
			rotor.mesh = _cached_windmill_rotor_mesh
			rotor.position = Vector3(6.08, 1.69, -8.644)
			rotor.scale = Vector3.ONE * 0.62
			rotor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			office_shell.add_child(rotor)
			_windmill_rotor = rotor
		_window_clouds.clear()
		_window_cloud_rest_positions.clear()
		var cloud_mat := StandardMaterial3D.new()
		cloud_mat.albedo_color = Color("ebe6d5")
		cloud_mat.roughness = 0.92
		var cloud_sphere := SphereMesh.new()
		cloud_sphere.radius = 0.22
		cloud_sphere.height = 0.16
		cloud_sphere.radial_segments = 14
		cloud_sphere.rings = 8
		for c_idx in 3:
			var win_x: float = [-1.80, 1.85, 5.50][c_idx]
			var cloud_root := Node3D.new()
			cloud_root.name = "WindowPastureCloud_%d" % c_idx
			cloud_root.position = Vector3(win_x - 0.18 + float(c_idx % 2) * 0.24, 1.79 + float(c_idx % 2) * 0.03, -8.695)
			office_shell.add_child(cloud_root)
			for puff_i in 2:
				var puff := MeshInstance3D.new()
				puff.mesh = cloud_sphere
				puff.position = Vector3(float(puff_i) * 0.18 - 0.09, float(puff_i) * 0.02, 0.0)
				puff.scale = Vector3(1.15 if puff_i == 0 else 0.85, 0.62, 0.12)
				puff.material_override = cloud_mat
				puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				cloud_root.add_child(puff)
			_window_clouds.append(cloud_root)
			_window_cloud_rest_positions.append(cloud_root.position)
		# Twin overhead vintage brass & cane-walnut ceiling fans positioned over
		# the Breakroom Lounge and East Copier Alcove so they never occlude cubicles!
		_ceiling_fan_rotors.clear()
		if _cached_ceiling_fan_hub_mesh != null and _cached_ceiling_fan_rotor_mesh != null:
			for f_idx in 2:
				var fan_pos: Vector3 = Vector3(-9.75, 3.28, -1.85) if f_idx == 0 else Vector3(9.65, 3.28, -1.85)
				var fan_root := Node3D.new()
				fan_root.name = "BureauCeilingFan_%d" % f_idx
				fan_root.position = fan_pos
				office_shell.add_child(fan_root)
				var hub := MeshInstance3D.new()
				hub.name = "SculptedCeilingFanHubMesh"
				hub.mesh = _cached_ceiling_fan_hub_mesh
				hub.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				fan_root.add_child(hub)
				var f_rotor := MeshInstance3D.new()
				f_rotor.name = "SculptedCeilingFanRotorMesh"
				f_rotor.mesh = _cached_ceiling_fan_rotor_mesh
				f_rotor.rotation.y = float(f_idx) * 0.78
				f_rotor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				fan_root.add_child(f_rotor)
				_ceiling_fan_rotors.append(f_rotor)
		# Sculpted FileCabinet cornice/lock trim + actuated sliding top dossier drawers
		_open_file_drawers.clear()
		_open_file_drawer_rests.clear()
		var cab_specs: Array = [[office_shell, 8.20], [office._archive_presentation as Node3D, -9.90]]
		for spec_v in cab_specs:
			var spec := spec_v as Array
			var cab_parent := spec[0] as Node3D
			var cab_x := float(spec[1])
			if cab_parent == null:
				continue
			if _cached_file_cabinet_trim_mesh != null:
				var c_trim := MeshInstance3D.new()
				c_trim.name = "SculptedFileCabinetTrimMesh"
				c_trim.mesh = _cached_file_cabinet_trim_mesh
				c_trim.position = Vector3(cab_x, 0.0, -8.25)
				c_trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				cab_parent.add_child(c_trim)
			if _cached_open_file_drawer_mesh != null:
				var o_drw := MeshInstance3D.new()
				o_drw.name = "SculptedOpenFileDrawerMesh"
				o_drw.mesh = _cached_open_file_drawer_mesh
				o_drw.position = Vector3(cab_x, 1.54, -7.86)
				o_drw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				cab_parent.add_child(o_drw)
				_open_file_drawers.append(o_drw)
				_open_file_drawer_rests.append(o_drw.position)
	# Pooled steaming desk CoffeeMug wisps for all 6 workstations (parented under _egg_layer)
	_desk_mug_steams.clear()
	if office._egg_layer != null:
		var wisp_sphere := SphereMesh.new()
		wisp_sphere.radius = 0.032
		wisp_sphere.height = 0.085
		wisp_sphere.radial_segments = 10
		wisp_sphere.rings = 6
		var wisp_mat := StandardMaterial3D.new()
		wisp_mat.albedo_color = Color(0.94, 0.91, 0.84, 0.55)
		wisp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wisp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		for d_idx in 6:
			var ws := office._workstations_by_index.get(d_idx) as Node3D
			if ws == null:
				continue
			var mug_node := ws.find_child("CoffeeMug", true, false) as Node3D
			var mug_world := (ws.position + mug_node.position) if mug_node != null else (ws.position + Vector3(0.40, 1.00, 0.40))
			var puffs: Array[MeshInstance3D] = []
			for p_i in 2:
				var wisp := MeshInstance3D.new()
				wisp.name = "DeskMugSteam_%d_%d" % [d_idx, p_i]
				wisp.mesh = wisp_sphere
				wisp.material_override = wisp_mat
				wisp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				wisp.visible = false
				office._egg_layer.add_child(wisp)
				puffs.append(wisp)
			_desk_mug_steams.append({"desk": d_idx, "ws": ws, "origin": mug_world, "puffs": puffs})
	# Feed Party station scoop & waterer actuation handles
	if office._feed_party_station != null:
		_feed_scoop_node = (office._feed_party_station as Node).find_child("FeedScoop_Bowl", true, false) as Node3D
		if _feed_scoop_node != null:
			_feed_scoop_rest_rot = _feed_scoop_node.rotation
		_feed_waterer_node = (office._feed_party_station as Node).find_child("Waterer_Reservoir", true, false) as Node3D
		if _feed_waterer_node != null:
			_feed_waterer_rest_rot = _feed_waterer_node.rotation
	_office_plant_leaves.clear()
	_office_plant_leaf_rests.clear()
	for leaf_pattern in ["PlantLeaf", "DeskPlantLeaf", "BreakroomPlantLeaf_*"]:
		for leaf_val in office.find_children(leaf_pattern, "MeshInstance3D", true, false):
			var leaf := leaf_val as Node3D
			if leaf != null:
				_office_plant_leaves.append(leaf)
				_office_plant_leaf_rests.append(leaf.rotation)


func _build_hen_plot_squares() -> void:
	if office == null:
		return
	_ensure_kit_meshes_cached()
	_hen_plots_root = Node3D.new()
	_hen_plots_root.name = "UniformHenPlotGrid"
	_hen_plots_root.visible = false
	office.add_child(_hen_plots_root)
	var plot_w := 4.26
	var plot_d := 4.16
	var border_t := 0.13
	var pad_mesh := BoxMesh.new()
	pad_mesh.size = Vector3(plot_w - border_t * 1.8, 0.012, plot_d - border_t * 1.8)
	var inlay_x_mesh := BoxMesh.new()
	inlay_x_mesh.size = Vector3(plot_w - 0.52, 0.008, 0.032)
	var inlay_z_mesh := BoxMesh.new()
	inlay_z_mesh.size = Vector3(0.032, 0.008, plot_d - 0.52)

	for slot_idx in 6:
		var center: Vector3 = Office.desk_position(slot_idx, true) + Vector3(0.0, 0.0, 0.12)
		var plot := Node3D.new()
		plot.name = "HenPlotSquare_%d" % slot_idx
		plot.position = center
		_hen_plots_root.add_child(plot)

		var pad_mat := StandardMaterial3D.new()
		pad_mat.albedo_color = Color("364f5b")
		pad_mat.roughness = 1.0
		pad_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		var pad := MeshInstance3D.new()
		pad.name = "PlotPad"
		pad.mesh = pad_mesh
		pad.position = Vector3(0.0, 0.011, 0.0)
		pad.material_override = pad_mat
		pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plot.add_child(pad)

		var border_mat := StandardMaterial3D.new()
		border_mat.albedo_color = Color("8b724b")
		border_mat.roughness = 0.82
		border_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		border_mat.emission_enabled = true
		border_mat.emission = Color("8b724b")
		border_mat.emission_energy_multiplier = 0.16
		for side_z in [-1.0, 1.0]:
			var ix := MeshInstance3D.new()
			ix.mesh = inlay_x_mesh
			ix.position = Vector3(0.0, 0.027, side_z * (plot_d * 0.5 - 0.28))
			ix.material_override = border_mat
			ix.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			plot.add_child(ix)
		for side_x in [-1.0, 1.0]:
			var iz := MeshInstance3D.new()
			iz.mesh = inlay_z_mesh
			iz.position = Vector3(side_x * (plot_w * 0.5 - 0.28), 0.027, 0.0)
			iz.material_override = border_mat
			iz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			plot.add_child(iz)

		var blueprint_props: MeshInstance3D = null
		if _cached_plot_frame_mesh != null:
			var frame_mesh := MeshInstance3D.new()
			frame_mesh.name = "PlotTimberFrame"
			frame_mesh.mesh = _cached_plot_frame_mesh
			frame_mesh.position = Vector3(0.0, 0.012, 0.0)
			frame_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			plot.add_child(frame_mesh)
		if _cached_blueprint_props_mesh != null:
			var bp_mesh := MeshInstance3D.new()
			bp_mesh.name = "BlueprintPlotProps"
			bp_mesh.mesh = _cached_blueprint_props_mesh
			bp_mesh.position = Vector3(0.0, 0.022, 0.0)
			bp_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bp_mesh.visible = false
			plot.add_child(bp_mesh)
			blueprint_props = bp_mesh

		var easel := Node3D.new()
		easel.name = "PlotRecruitEasel"
		easel.position = Vector3(0.0, 0.02, 0.18)
		easel.visible = false
		plot.add_child(easel)
		var easel_wood := StandardMaterial3D.new()
		easel_wood.albedo_color = Color("6b4c35")
		easel_wood.roughness = 0.68
		var easel_board_mat := StandardMaterial3D.new()
		easel_board_mat.albedo_color = Color("243840")
		easel_board_mat.roughness = 0.78
		var easel_brass := StandardMaterial3D.new()
		easel_brass.albedo_color = Color("d9b25f")
		easel_brass.roughness = 0.36
		easel_brass.metallic = 0.52
		var board_mesh := MeshInstance3D.new()
		board_mesh.mesh = ProceduralPrimitiveCache.box(Vector3(1.62, 0.62, 0.08))
		board_mesh.position = Vector3(0.0, 0.44, 0.0)
		board_mesh.rotation_degrees.x = -14.0
		board_mesh.material_override = easel_board_mat
		board_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		easel.add_child(board_mesh)
		var trim_top := MeshInstance3D.new()
		trim_top.mesh = ProceduralPrimitiveCache.box(Vector3(1.70, 0.06, 0.10))
		trim_top.position = Vector3(0.0, 0.74, -0.07)
		trim_top.rotation_degrees.x = -14.0
		trim_top.material_override = easel_brass
		trim_top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		easel.add_child(trim_top)
		for leg_s in [-0.55, 0.55]:
			var e_leg := MeshInstance3D.new()
			e_leg.mesh = ProceduralPrimitiveCache.box(Vector3(0.08, 0.72, 0.08))
			e_leg.position = Vector3(leg_s, 0.34, -0.14)
			e_leg.rotation_degrees.x = 12.0
			e_leg.material_override = easel_wood
			e_leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			easel.add_child(e_leg)

		var plot_lbl := Label3D.new()
		plot_lbl.name = "PlotSquareLabel"
		plot_lbl.set_meta(&"world_feedback", true)
		plot_lbl.visible = false
		plot_lbl.position = Vector3(0.0, 0.92, 0.18)
		plot_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		plot_lbl.font_size = 42
		plot_lbl.pixel_size = 0.0068
		plot_lbl.outline_size = 13
		plot_lbl.outline_modulate = Color("122027")
		plot.add_child(plot_lbl)

		_hen_plot_squares.append({
			"root": plot,
			"center": center,
			"pad_mat": pad_mat,
			"border_mat": border_mat,
			"blueprint_props": blueprint_props,
			"easel": easel,
			"label": plot_lbl,
		})


func _build_desk_inbox_props() -> void:
	if office == null:
		return
	_ensure_kit_meshes_cached()
	var folder_mesh := BoxMesh.new()
	folder_mesh.size = Vector3(0.46, 0.042, 0.56)
	for desk_idx in office._workstations_by_index.keys():
		var ws := office._workstations_by_index[desk_idx] as Node3D
		if ws == null or not is_instance_valid(ws):
			continue
		if _cached_banker_lamp_mesh != null:
			var lamp := MeshInstance3D.new()
			lamp.name = "BankerDeskLamp"
			lamp.mesh = _cached_banker_lamp_mesh
			lamp.position = Vector3(-0.96, 0.94, -0.22)
			lamp.rotation_degrees.y = 24.0
			lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ws.add_child(lamp)
		var tray_root := Node3D.new()
		tray_root.name = "PhysicalDeskInbox"
		tray_root.position = Vector3(-0.88, 1.05, 0.14)
		ws.add_child(tray_root)
		var slots: Array = []
		for slot_i in 2:
			var f_mesh := MeshInstance3D.new()
			f_mesh.name = "DeskInboxFolder_%d" % slot_i
			f_mesh.mesh = folder_mesh
			var f_mat := StandardMaterial3D.new()
			f_mat.albedo_color = Color("dcd4be")
			f_mat.roughness = 0.72
			f_mesh.material_override = f_mat
			f_mesh.position = Vector3(float(slot_i) * 0.04, float(slot_i) * 0.055, float(slot_i) * -0.03)
			f_mesh.rotation_degrees.y = -8.0 + float(slot_i) * 11.0
			f_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			f_mesh.visible = false
			tray_root.add_child(f_mesh)
			slots.append({"mesh": f_mesh, "material": f_mat})
		_desk_inbox_meshes[int(desk_idx)] = slots


func _build_copier_jam_prop() -> void:
	if office == null:
		return
	_copier_jam_root = Node3D.new()
	_copier_jam_root.name = "CopierJamCrisisProp"
	_copier_jam_root.position = COPIER_WORLD
	_copier_jam_root.visible = false
	office.add_child(_copier_jam_root)
	var badge := Label3D.new()
	badge.name = "CopierJamBadge"
	badge.set_meta(&"world_feedback", true)
	badge.position = Vector3(0.0, 0.78, 0.0)
	badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	badge.font_size = 36
	badge.pixel_size = 0.0052
	badge.outline_size = 10
	badge.modulate = Color("ff9e7d")
	badge.outline_modulate = Color("241614")
	badge.text = "COPIER JAM! CLICK 2×"
	_copier_jam_root.add_child(badge)
	for i in 4:
		var puff := MeshInstance3D.new()
		puff.mesh = ProceduralPrimitiveCache.sphere(0.5, 1.0, 10, 8)
		puff.scale = Vector3.ONE * (0.16 + float(i) * 0.05)
		puff.position = Vector3((i % 2 - 0.5) * 0.22, 0.24 + float(i) * 0.16, 0.0)
		puff.material_override = office._emissive_material(Color("5d666b"), 0.35)
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_copier_jam_root.add_child(puff)
		_copier_smoke_puffs.append(puff)


func _on_snapshot_changed(snapshot: Dictionary) -> void:
	if office == null:
		return
	var snap_day := int(snapshot.get("day", 1))
	if snap_day != _current_day_cached:
		_current_day_cached = snap_day
		_copier_jammed_this_shift = false
		_copier_shift_elapsed = 0.0
		_set_copier_jam(false)
	if _continuous_active:
		_sync_uniform_plot_zones()
		_snap_employed_hens_to_desks()
		_update_hen_plot_squares(snapshot)
	_update_specialty_desk_colors_and_inboxes(snapshot)
	_update_worker_mood_tells(snapshot)
	_update_intake_stack(snapshot)
	_refresh_incremental_ui(snapshot)


func _update_specialty_desk_colors_and_inboxes(snapshot: Dictionary) -> void:
	var color_mode := StringName(String(office._player_preferences.get("color_vision_mode", "default")))
	var workers: Array = snapshot.get("workers", [])
	for worker_val in workers:
		var w := worker_val as Dictionary
		if not bool(w.get("employed", true)):
			continue
		var desk_idx := int(w.get("desk_index", -1))
		var spec := StringName(String(w.get("specialty", "nest_damage")))
		var inbox_lanes: Array = w.get("desk_inbox_lanes", []) as Array
		var slots: Array = _desk_inbox_meshes.get(desk_idx, []) as Array
		for s_idx in slots.size():
			var slot := slots[s_idx] as Dictionary
			var mesh := slot.get("mesh") as MeshInstance3D
			var mat := slot.get("material") as StandardMaterial3D
			if mesh != null and mat != null:
				mesh.visible = s_idx < inbox_lanes.size()
				if s_idx < inbox_lanes.size():
					var q_lane := StringName(String(inbox_lanes[s_idx]))
					mat.albedo_color = Palette.lane_color(q_lane, color_mode).lightened(0.18)
		var cache_key := "%s|%s|%s" % [String(spec), String(color_mode), str(_continuous_active)]
		if _desk_specialty_cache.get(desk_idx, "") == cache_key:
			continue
		var workstation := office._workstations_by_index.get(desk_idx) as Node3D
		if workstation == null or not is_instance_valid(workstation):
			continue
		_desk_specialty_cache[desk_idx] = cache_key
		var lane_col := Palette.lane_color(spec, color_mode)
		for part_name in ["CubicleBack", "CubicleWing_L"]:
			var part := workstation.find_child(part_name, true, false) as MeshInstance3D
			if part != null:
				part.material_override = SurfaceFinish.material(&"linen", Color("334c54").lerp(lane_col.darkened(0.22), 0.55), 2.0)
		var trim := workstation.find_child("PanelTopTrim", true, false) as MeshInstance3D
		if trim != null:
			trim.material_override = office._material(Color("7a5b3e").lerp(lane_col, 0.25), 0.52)
		for rug_part_name in ["PerchRug", "RugSeam", "RugFrontSeam", "RugWovenInlay"]:
			for rug_node in workstation.find_children(rug_part_name, "GeometryInstance3D", true, false):
				(rug_node as Node3D).visible = not _continuous_active


func _update_hen_plot_squares(snapshot: Dictionary) -> void:
	if _hen_plots_root == null or not is_instance_valid(_hen_plots_root):
		return
	var cap: int = int(snapshot.get("office_capacity", office._simulation.office_capacity))
	var color_mode := StringName(String(office._player_preferences.get("color_vision_mode", "default")))
	var worker_by_desk: Dictionary = {}
	for w_val in snapshot.get("workers", []):
		var w := w_val as Dictionary
		if bool(w.get("employed", false)):
			worker_by_desk[int(w.get("desk_index", -1))] = w
	var run := FloorToyActionsScript.tribute_run_state(office._simulation)
	var next_cost_cents := (
		TributeRunDefsScript.hen_plot_unlock_cost_cents(cap)
		if run != null else
		FloorToyActionsScript.incremental_cost_cents(office._simulation, &"expand_flock")
	)
	var next_cost_dollars := next_cost_cents / 100
	var can_afford_next: bool = int(office._simulation.revenue_cents) >= next_cost_cents
	for slot_idx in _hen_plot_squares.size():
		var item := _hen_plot_squares[slot_idx] as Dictionary
		var pad_mat := item["pad_mat"] as StandardMaterial3D
		var border_mat := item["border_mat"] as StandardMaterial3D
		var bp_props := item.get("blueprint_props") as MeshInstance3D
		var easel := item.get("easel") as Node3D
		var lbl := item["label"] as Label3D
		if bp_props != null:
			bp_props.visible = slot_idx == cap
		if easel != null:
			easel.visible = slot_idx == cap
		if slot_idx < cap:
			var w_dict := worker_by_desk.get(slot_idx, {}) as Dictionary
			var wid := int(w_dict.get("id", slot_idx))
			var spec := StringName(String(w_dict.get("specialty", "nest_damage")))
			var arch: Dictionary = TributeRunDefsScript.HEN_ARCHETYPES.get(wid, {}) as Dictionary
			var lane_col := (
				Color(String(arch.get("color", "d6b265")))
				if run != null and not arch.is_empty() else
				Palette.lane_color(spec, color_mode)
			)
			pad_mat.albedo_color = lane_col.darkened(0.32)
			var frame_col := lane_col.lightened(0.24)
			border_mat.albedo_color = frame_col
			border_mat.emission = frame_col
			border_mat.emission_energy_multiplier = 0.52
			lbl.visible = false
		elif slot_idx == cap:
			pad_mat.albedo_color = Color("1c423a") if can_afford_next else Color("15332d")
			var next_col := Color("f5d26b") if can_afford_next else Color("8b784d")
			border_mat.albedo_color = next_col
			border_mat.emission = next_col
			border_mat.emission_energy_multiplier = 0.42 if can_afford_next else 0.14
			lbl.visible = false
		else:
			pad_mat.albedo_color = Color("132d28")
			border_mat.albedo_color = Color("355e54")
			border_mat.emission = Color("355e54")
			border_mat.emission_energy_multiplier = 0.04
			lbl.visible = false
	_sync_collection_tubes_to_capacity(cap)


func _sync_collection_tubes_to_capacity(cap: int) -> void:
	if office == null or office._office_storytelling == null:
		return
	var chain := office._office_storytelling.find_child("VisibleEggCollectionChain", true, false) as Node3D
	if chain == null:
		return
	if _continuous_active:
		chain.visible = false
		return
	chain.visible = true
	for idx in 6:
		var unlocked := idx < cap
		for prefix in ["EggLiftTube_%02d", "DeskEggTray_%02d", "CollectionStatusLamp_%02d"]:
			var part := chain.find_child(prefix % idx, true, false) as Node3D
			if part != null:
				part.visible = unlocked
	# Hide the front-row overhead pneumatic rail until Square 4 (front row) is unlocked.
	for row_rail_name in ["OverheadRowRail_01", "OverheadRowRail_01Glow"]:
		var row_rail := chain.find_child(row_rail_name, true, false) as Node3D
		if row_rail != null:
			row_rail.visible = cap >= 4
	var rail_batch := chain.find_child("DeskTrayRailBatch", false, false) as MultiMeshInstance3D
	if rail_batch != null and rail_batch.multimesh != null:
		var mm := rail_batch.multimesh
		for idx in mini(6, mm.instance_count / 2):
			var pickup: Vector3 = office.desk_world_position(idx) + Vector3(1.33, 1.12, 0.70)
			for s_i in 2:
				var rail_x := -0.33 if s_i == 0 else 0.33
				var xform := (
					Transform3D(Basis.IDENTITY, pickup + Vector3(rail_x, 0.10, 0.0))
					if idx < cap else
					Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
				)
				mm.set_instance_transform(idx * 2 + s_i, xform)


func _update_worker_mood_tells(snapshot: Dictionary) -> void:
	var run := FloorToyActionsScript.tribute_run_state(office._simulation) if _continuous_active else null
	var workers: Array = snapshot.get("workers", [])
	for worker_val in workers:
		var w := worker_val as Dictionary
		var wid := int(w.get("id", -1))
		var view := office._worker_views.get(wid) as ChickenView
		if view == null or not is_instance_valid(view):
			continue
		if _continuous_active and view._hen_intent_marker != null:
			view._hen_intent_marker.visible = false
		var lbl := _worker_tell_labels.get(wid) as Label3D
		if lbl == null or not is_instance_valid(lbl):
			lbl = Label3D.new()
			lbl.name = "DiegeticMoodTell"
			lbl.position = Vector3(0.0, 1.48, 0.0)
			lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lbl.font_size = 30
			lbl.pixel_size = 0.0046
			lbl.outline_size = 9
			lbl.outline_modulate = Color("18242b")
			lbl.set_meta(&"world_feedback", true)
			lbl.visible = false
			view.add_child(lbl)
			_worker_tell_labels[wid] = lbl
		if not bool(w.get("employed", true)):
			lbl.visible = false
			continue
		var fatigue := float(w.get("fatigue", 0.0))
		var stress := float(w.get("stress", 0.0))
		if run != null:
			var is_pinned := wid == run.pinned_rooster_worker_id
			var is_cof := run.espresso_charged_workers.has(wid)
			var w_state: ChickenState = null
			for w_obj in office._simulation.workers:
				var c := w_obj as ChickenState
				if c != null and c.id == wid:
					w_state = c
					break
			var crack_pct := roundi(run.crack_risk_for_worker(w_state) * 100.0) if w_state != null else 0
			if crack_pct > 0:
				lbl.visible = true
				lbl.text = "BURNOUT! CRACK RISK!"
				lbl.modulate = Color("ff6b6b")
			elif is_cof:
				lbl.visible = true
				lbl.text = "2× COFFEE EGGS!"
				lbl.modulate = Color("7ce8f5")
			else:
				lbl.visible = false
			continue
		if stress >= 58.0:
			lbl.visible = true
			lbl.text = "!! STEAM"
			lbl.modulate = Color("ff9478")
		elif fatigue >= 48.0:
			lbl.visible = true
			lbl.text = "zZz TIRED"
			lbl.modulate = Color("b9dcff")
		else:
			lbl.visible = false


func _update_intake_stack(snapshot: Dictionary) -> void:
	if _intake_stack_root == null or not is_instance_valid(_intake_stack_root):
		return
	var color_mode := StringName(String(office._player_preferences.get("color_vision_mode", "default")))
	var routing: Dictionary = snapshot.get("routing", {}) as Dictionary
	var q_counts: Dictionary = routing.get("queue_counts", snapshot.get("claim_queue_counts", {})) as Dictionary
	var overdue_by_lane: Dictionary = routing.get("overdue_by_lane", snapshot.get("claim_queue_overdue_counts", {})) as Dictionary
	var n_nest := int(q_counts.get(&"nest_damage", q_counts.get("nest_damage", 0)))
	var n_pred := int(q_counts.get(&"predator_loss", q_counts.get("predator_loss", 0)))
	var n_app := int(q_counts.get(&"appeals", q_counts.get("appeals", 0)))
	_queue_total_cached = n_nest + n_pred + n_app
	var total := clampi(_queue_total_cached, 0, _intake_stack_layers.size())
	_intake_overdue_count = int(routing.get("overdue_total", snapshot.get("overdue_claims", 0)))
	_intake_pred_overdue_count = int(overdue_by_lane.get(&"predator_loss", overdue_by_lane.get("predator_loss", 0)))
	var lane_palette: Array[Color] = []
	for _i in n_nest:
		lane_palette.append(Palette.lane_color(&"nest_damage", color_mode))
	for _i in n_pred:
		lane_palette.append(Palette.lane_color(&"predator_loss", color_mode))
	for _i in n_app:
		lane_palette.append(Palette.lane_color(&"appeals", color_mode))
	for idx in _intake_stack_layers.size():
		var slab := _intake_stack_layers[idx]
		slab.visible = idx < total
		if idx < total and idx < lane_palette.size():
			_intake_stack_materials[idx].albedo_color = lane_palette[idx].lightened(0.14)
	if _intake_overdue_ring != null:
		_intake_overdue_ring.visible = _intake_overdue_count > 0


func _execute_floor_action(action_id: StringName, worker_id: int) -> void:
	var run := FloorToyActionsScript.tribute_run_state(office._simulation) if _continuous_active else null
	var receipt: Dictionary = office._simulation.perform_floor_toy_action(action_id, worker_id) as Dictionary
	if not bool(receipt.get("accepted", false)):
		var reason := String(receipt.get("reason", ""))
		if run != null and not reason.is_empty():
			run.last_combo_headline = reason
			_refresh_tribute_ui()
		if office._audio_feedback != null:
			office._audio_feedback.play_denied(&"routing")
		office._publish_status_copy(reason, false)
		return
	var view := office._worker_views.get(worker_id) as ChickenView
	var cam := get_viewport().get_camera_3d()
	if view != null and is_instance_valid(view):
		match action_id:
			&"click_peck_boost":
				office._hen_bark(view, "+%d%%" % int(receipt.get("boost", 22)), &"success")
				view.play_peck_assist_feedback(&"steady")
				_rooster_boost_visit_counter += 1
				if run == null and _rooster_boost_visit_counter % 4 == 0 and office._management_presence != null:
					office._management_presence.dispatch_rooster_visit(
						view.home_world_position() + Vector3(0.0, 0.0, -1.15),
						1.1,
					)
			&"deliver_coffee":
				office._hen_bark(view, "FRESH BREW!", &"team")
				view.play_emotion(&"relief")
				if office._office_atmosphere != null:
					office._office_atmosphere.pulse_egg_laid(view.global_position + Vector3.UP * 0.9, &"golden")
				if _tribute_hud != null and run != null:
					_tribute_hud.spawn_world_combo_popup(
						cam,
						view.home_world_position() + Vector3(0.0, 1.75, 0.0),
						"2× COFFEE ARMED! (-25% STRESS)",
						Color("7ce8f5"),
						true,
					)
				if run == null and office._management_presence != null:
					office._management_presence.dispatch_rooster_visit(
						view.home_world_position() + Vector3(0.0, 0.0, -1.15),
						1.2,
					)
			&"couch_break":
				office._hen_bark(view, "REFRESHED!", &"team")
				view.play_emotion(&"relief")
				if office._office_atmosphere != null:
					office._office_atmosphere.pulse_egg_laid(view.global_position + Vector3.UP * 0.9, &"sound")
				if _tribute_hud != null and run != null:
					_tribute_hud.spawn_world_combo_popup(
						cam,
						view.home_world_position() + Vector3(0.0, 1.75, 0.0),
						"-38% STRESS! (COUCH REST)",
						Color("9ef5be"),
						true,
					)
				if run == null and office._management_presence != null:
					office._management_presence.dispatch_rooster_visit(
						view.home_world_position() + Vector3(0.0, 0.0, -1.15),
						1.2,
					)
	if office._audio_feedback != null:
		office._audio_feedback.play_ui_tick()
	office._publish_status_copy(String(receipt.get("label", "")), false)


func _ensure_egg_meshes_cached() -> void:
	_ensure_kit_meshes_cached()


func _on_egg_produced(worker_id: int, quality: StringName, _value_cents: int) -> void:
	if office == null:
		return
	var run := FloorToyActionsScript.tribute_run_state(office._simulation) if _continuous_active else null
	if run != null:
		return
	if quality == &"cracked":
		return
	if bool(office._blocking_management_surface_open()) or office._clock == null or float(office._clock.effective_multiplier()) <= 0.0:
		return
	var view := office._worker_views.get(worker_id) as ChickenView
	if view == null or not is_instance_valid(view) or office._egg_layer == null:
		return
	_ensure_egg_meshes_cached()
	_egg_weigh_pulse = 1.0
	var bonus_dollars: int = FloorToyActionsScript.sweep_bonus_dollars(office._simulation)
	var auto_sweep: bool = FloorToyActionsScript.incremental_level(office._simulation, &"auto_sweeper") > 0
	_spawn_collectible_desk_egg(
		worker_id,
		quality,
		view.home_world_position() + Vector3(0.56, 1.16, -0.22),
		bonus_dollars,
		auto_sweep,
	)


func _spawn_collectible_desk_egg(
	worker_id: int,
	quality: StringName,
	world_pos: Vector3,
	bonus_dollars: int,
	auto_sweep: bool,
) -> void:
	var egg_node := Node3D.new()
	egg_node.name = "CollectibleDeskEgg_%d_%d" % [worker_id, Time.get_ticks_msec()]
	office._egg_layer.add_child(egg_node)
	egg_node.global_position = world_pos
	var nest_cup := MeshInstance3D.new()
	if _cached_egg_nest_mesh != null:
		nest_cup.mesh = _cached_egg_nest_mesh
	else:
		var nest_torus := TorusMesh.new()
		nest_torus.inner_radius = 0.09
		nest_torus.outer_radius = 0.19
		nest_torus.rings = 14
		nest_torus.ring_segments = 8
		nest_cup.mesh = nest_torus
	nest_cup.position = Vector3(0.0, -0.15, 0.0)
	var straw_mat := StandardMaterial3D.new()
	straw_mat.albedo_color = Color("dfc070") if quality == &"golden" else Color("c49d59")
	straw_mat.roughness = 0.84
	nest_cup.material_override = straw_mat
	nest_cup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	egg_node.add_child(nest_cup)
	var shell := MeshInstance3D.new()
	if _cached_egg_shell_mesh != null:
		shell.mesh = _cached_egg_shell_mesh
	else:
		shell.mesh = ProceduralPrimitiveCache.sphere(0.5, 1.0, 20, 14)
		shell.scale = Vector3(0.31, 0.42, 0.31)
	var col := Color("ffd65c") if quality == &"golden" else Color("f6efe0")
	shell.material_override = office._emissive_material(col, 0.58 if quality == &"golden" else 0.24)
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	egg_node.add_child(shell)
	if quality == &"golden":
		var crown_ring := MeshInstance3D.new()
		var halo_torus := TorusMesh.new()
		halo_torus.inner_radius = 0.20
		halo_torus.outer_radius = 0.24
		halo_torus.rings = 16
		halo_torus.ring_segments = 8
		crown_ring.mesh = halo_torus
		crown_ring.position = Vector3(0.0, 0.02, 0.0)
		crown_ring.rotation_degrees.x = 18.0
		crown_ring.material_override = office._emissive_material(Color("ffe484"), 0.85)
		crown_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		egg_node.add_child(crown_ring)
	var tag := Label3D.new()
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position = Vector3(0.0, 0.40, 0.0)
	tag.font_size = 28
	tag.pixel_size = 0.0044
	tag.outline_size = 8
	tag.modulate = Color("ffe682") if quality == &"golden" else Color("c9f5d5")
	tag.outline_modulate = Color("162228")
	tag.text = "AUTO +$%d" % bonus_dollars if auto_sweep else "SWEEP +$%d" % bonus_dollars
	egg_node.add_child(tag)
	_collectible_eggs.append({
		"node": egg_node,
		"base_pos": egg_node.global_position,
		"worker_id": worker_id,
		"quality": quality,
		"auto_sweep": auto_sweep,
		"ttl": 0.45 if auto_sweep else 7.5,
		"collected": false,
	})


func _process_room_actuation(delta: float) -> void:
	var reduced := bool(office._prefers_reduced_motion()) if office != null and office.has_method("_prefers_reduced_motion") else false
	_egg_weigh_pulse = move_toward(_egg_weigh_pulse, 0.0, delta * 1.45)

	# 1. Live Wall Clock Hands driven by authoritative shift time (minute_of_day)
	if office._simulation != null and (_clock_hour_hand != null or _clock_minute_hand != null):
		var mins := float(office._simulation.minute_of_day) + (0.0 if reduced else fmod(_elapsed * 0.25, 1.0))
		var hour_ang := -((fmod(mins, 720.0) / 720.0) * TAU - PI * 0.5)
		var min_ang := -((fmod(mins, 60.0) / 60.0) * TAU - PI * 0.5)
		var cx := 9.95
		var cy := 3.03
		if _clock_hour_hand != null and is_instance_valid(_clock_hour_hand):
			_clock_hour_hand.position = Vector3(cx + cos(hour_ang) * 0.075, cy + sin(hour_ang) * 0.075, -8.45)
			_clock_hour_hand.rotation = Vector3(0.0, 0.0, hour_ang)
		if _clock_minute_hand != null and is_instance_valid(_clock_minute_hand):
			_clock_minute_hand.position = Vector3(cx + cos(min_ang) * 0.095, cy + sin(min_ang) * 0.095, -8.44)
			_clock_minute_hand.rotation = Vector3(0.0, 0.0, min_ang - PI * 0.5)

	# 2. Actuated Intake Egg Grading Scale, Service Bell & Rubber Stamp
	if _egg_scale_needle != null and is_instance_valid(_egg_scale_needle):
		if reduced or _egg_weigh_pulse <= 0.001:
			_egg_scale_needle.rotation_degrees.z = -24.0
		else:
			var flutter := sin(_elapsed * 22.0) * 8.0 * _egg_weigh_pulse
			_egg_scale_needle.rotation_degrees.z = lerpf(-24.0, 36.0, sin(_egg_weigh_pulse * PI * 0.5)) + flutter
	if _egg_scale_pan != null and is_instance_valid(_egg_scale_pan):
		var pan_dip := 0.0 if reduced else -sin(_egg_weigh_pulse * PI) * 0.032
		_egg_scale_pan.position = _egg_scale_pan_rest_pos + Vector3(0.0, pan_dip, 0.0)
	if _intake_bell != null and is_instance_valid(_intake_bell):
		var bell_hop := 0.0 if reduced else absf(sin(_elapsed * 30.0)) * 0.018 * _egg_weigh_pulse
		_intake_bell.position = _intake_bell_rest_pos + Vector3(0.0, bell_hop, 0.0)
	if _intake_stamp != null and is_instance_valid(_intake_stamp):
		var stamp_press := 0.0 if reduced else -pow(sin(_egg_weigh_pulse * PI), 2.0) * 0.075
		_intake_stamp.position = _intake_stamp_rest_pos + Vector3(0.0, stamp_press, 0.0)

	# 3. Actuated Office Copier Lid (chatters ajar on Copier Jam; subtle scan pulse during active shift)
	if _copier_lid != null and is_instance_valid(_copier_lid):
		if reduced:
			_copier_lid.position = _copier_lid_rest_pos
			_copier_lid.rotation_degrees = _copier_lid_rest_rot
		elif _copier_jam_active:
			var rattle := absf(sin(_elapsed * 26.0))
			_copier_lid.position = _copier_lid_rest_pos + Vector3(0.0, 0.035 + rattle * 0.018, 0.0)
			_copier_lid.rotation_degrees = _copier_lid_rest_rot + Vector3(-11.0 - rattle * 8.5, 0.0, sin(_elapsed * 31.0) * 1.6)
		else:
			var scan_lift := pow(maxf(0.0, sin(_elapsed * 0.95)), 4.0) * 2.2
			_copier_lid.position = _copier_lid_rest_pos + Vector3(0.0, scan_lift * 0.004, 0.0)
			_copier_lid.rotation_degrees = _copier_lid_rest_rot + Vector3(-scan_lift, 0.0, 0.0)

	# 4. Gentle Indoor Foliage Sway & Continuous Percolating Coffee Urn Steam
	for l_idx in _office_plant_leaves.size():
		var leaf := _office_plant_leaves[l_idx]
		if leaf == null or not is_instance_valid(leaf):
			continue
		leaf.rotation = _office_plant_leaf_rests[l_idx]
		if not reduced:
			leaf.rotation.x += sin(_elapsed * 0.88 + float(l_idx) * 1.15) * 0.028
			leaf.rotation.z += cos(_elapsed * 0.64 + float(l_idx) * 0.92) * 0.022

	# 5. Outdoor Farm Pasture Windmill & Drifting Sky Clouds
	if _windmill_rotor != null and is_instance_valid(_windmill_rotor):
		if reduced:
			_windmill_rotor.rotation.z = 0.0
		else:
			_windmill_rotor.rotation.z = fmod(_windmill_rotor.rotation.z - delta * 0.92, TAU)
	for c_idx in _window_clouds.size():
		var cloud := _window_clouds[c_idx]
		if cloud == null or not is_instance_valid(cloud):
			continue
		var c_rest := _window_cloud_rest_positions[c_idx]
		cloud.position = c_rest if reduced else c_rest + Vector3(sin(_elapsed * 0.14 + float(c_idx) * 2.1) * 0.34, 0.0, 0.0)

	# 6. Overhead Brass Ceiling Fans, Sliding File Cabinet Drawers, Corkboard Note Breeze & Feed Party Slosh
	var fan_rate := 2.35 + (0.95 if _intake_overdue_count > 0 else 0.0)
	for f_idx in _ceiling_fan_rotors.size():
		var f_rot := _ceiling_fan_rotors[f_idx]
		if f_rot != null and is_instance_valid(f_rot) and not reduced:
			f_rot.rotation.y = fmod(f_rot.rotation.y + delta * fan_rate * (1.0 if f_idx == 0 else -0.94), TAU)
	for d_idx in _open_file_drawers.size():
		var drw := _open_file_drawers[d_idx]
		if drw == null or not is_instance_valid(drw):
			continue
		var d_rest := _open_file_drawer_rests[d_idx]
		if reduced:
			drw.position = d_rest
		else:
			var d_cyc := fposmod(_elapsed * 0.55 + float(d_idx) * 6.4, 13.5)
			var slide_out := smoothstep(1.8, 3.1, d_cyc) * (1.0 - smoothstep(6.8, 8.2, d_cyc)) * 0.28
			drw.position = d_rest + Vector3(0.0, 0.0, slide_out)
	for n_idx in office._breakroom_pinned_notes.size():
		var p_note := office._breakroom_pinned_notes[n_idx] as Node3D
		if p_note != null and is_instance_valid(p_note):
			p_note.rotation.x = 0.0 if reduced else sin(_elapsed * 2.1 + float(n_idx) * 1.4) * 0.038
	var feed_vis := office._feed_party_station != null and bool((office._feed_party_station as Node3D).visible)
	if _feed_scoop_node != null and is_instance_valid(_feed_scoop_node):
		_feed_scoop_node.rotation = _feed_scoop_rest_rot if (reduced or not feed_vis) else _feed_scoop_rest_rot + Vector3(sin(_elapsed * 6.5) * 0.075, 0.0, cos(_elapsed * 5.2) * 0.055)
	if _feed_waterer_node != null and is_instance_valid(_feed_waterer_node):
		_feed_waterer_node.rotation = _feed_waterer_rest_rot if (reduced or not feed_vis) else _feed_waterer_rest_rot + Vector3(sin(_elapsed * 4.4) * 0.028, 0.0, cos(_elapsed * 3.8) * 0.028)

	# 7. Steaming Desk CoffeeMugs on Active Occupied Workstations
	for entry_v in _desk_mug_steams:
		var entry := entry_v as Dictionary
		var ws := entry.get("ws") as Node3D
		var puffs := entry.get("puffs") as Array
		var d_i := int(entry.get("desk", -1))
		var mug_active := (
			not reduced
			and ws != null
			and is_instance_valid(ws)
			and ws.is_visible_in_tree()
		)
		var origin := entry.get("origin", Vector3.ZERO) as Vector3
		for p_i in puffs.size():
			var wisp := puffs[p_i] as MeshInstance3D
			if wisp == null or not is_instance_valid(wisp):
				continue
			wisp.visible = mug_active
			if mug_active:
				var prog := fposmod(_elapsed * 0.42 + float(p_i) * 0.50 + float(d_i) * 0.29, 1.0)
				wisp.position = origin + Vector3(
					sin(_elapsed * 1.3 + float(d_i + p_i)) * 0.026,
					0.13 + prog * 0.24,
					cos(_elapsed * 1.1 + float(d_i)) * 0.022,
				)
				var sc := (1.0 - absf(prog - 0.45) * 1.35)
				sc = clampf(sc, 0.25, 1.0)
				wisp.scale = Vector3(sc, 0.65 + prog * 0.65, sc)

	if _continuous_active and not reduced:
		for s_idx in office._breakroom_coffee_steam.size():
			var steam := office._breakroom_coffee_steam[s_idx] as Node3D
			if steam == null or not is_instance_valid(steam):
				continue
			steam.visible = true
			var s_prog := fposmod(_elapsed * 0.34 + float(s_idx) * 0.33, 1.0)
			steam.position = Vector3(
				-10.99 + sin(_elapsed * 0.85 + float(s_idx)) * 0.045,
				1.76 + s_prog * 0.46,
				-2.35 + cos(_elapsed * 0.62 + float(s_idx)) * 0.032,
			)
			var s_scale := 0.52 + s_prog * 0.58
			steam.scale = Vector3(0.052 * s_scale, 0.13 * (0.68 + s_prog), 0.052 * s_scale)


func _process(delta: float) -> void:
	if office == null:
		return
	_elapsed += delta
	if _continuous_active:
		_process_tribute_run_tick(delta)
		_update_income_rate_readout(delta)
	_process_room_actuation(delta)
	if _intake_stack_root != null and is_instance_valid(_intake_stack_root):
		if _intake_overdue_count > 0:
			_intake_stack_root.rotation_degrees.z = sin(_elapsed * 7.5) * 2.1
			if _intake_overdue_ring != null:
				var s := 1.0 + sin(_elapsed * 6.0) * 0.08
				_intake_overdue_ring.scale = Vector3(s, 1.0, s)
		else:
			_intake_stack_root.rotation_degrees.z = 0.0
	_process_collectible_eggs(delta)
	_process_copier_crisis(delta)
	_process_fox_raid_director(delta)


func _process_tribute_run_tick(delta: float) -> void:
	if office == null or office._simulation == null:
		return
	_set_legacy_top_clock_visible(false)
	var run := FloorToyActionsScript.tribute_run_state(office._simulation)
	if run == null:
		return
	if office._clock != null and float(office._clock.effective_multiplier()) > 0.0:
		office._clock.set_speed(0)
	if office._management_presence != null:
		var boss_id := run.active_boss_id()
		office._management_presence.set_inspection_interval_scale(
			0.44 if boss_id in [&"rooster_micro_blitz", &"overtime_audit"] else 0.72
		)
		if boss_id in [&"farmers_harvest", &"overtime_audit"] and run.phase == TributeRunStateScript.Phase.PLANNING:
			_boss_farmer_watch_timer -= delta
			if _boss_farmer_watch_timer <= 0.0:
				_boss_farmer_watch_timer = 13.0
				office._management_presence.play_review()
	var reduced := bool(office._prefers_reduced_motion()) if office.has_method("_prefers_reduced_motion") else false
	if _rooster_spotlight_ring != null and _rooster_spotlight_ring.visible and not reduced:
		var r_pulse := 1.0 + sin(_elapsed * 3.8) * 0.045
		_rooster_spotlight_ring.scale = Vector3(r_pulse, 1.0, r_pulse)
	if _drinking_bird_pivot != null and _drinking_bird_root != null and _drinking_bird_root.visible:
		if reduced:
			_drinking_bird_pivot.rotation_degrees.x = 18.0 if _drinking_bird_deployed_desk >= 0 else 0.0
		else:
			var speed := 7.8 if _drinking_bird_deployed_desk >= 0 else 2.6
			var swing := sin(_elapsed * speed)
			_drinking_bird_pivot.rotation_degrees.x = (24.0 + swing * 32.0) if _drinking_bird_deployed_desk >= 0 else (swing * 24.0)
	_update_synergy_adjacency_arcs(reduced)
	if not _resolving_bell_sequence and not reduced:
		_ambient_hen_life_timer -= delta
		if _ambient_hen_life_timer <= 0.0:
			_ambient_hen_life_timer = 2.65
			var employed_views: Array[ChickenView] = []
			for w_val in office._simulation.workers:
				var w := w_val as ChickenState
				if w != null and w.employed:
					var vw := office._worker_views.get(w.id) as ChickenView
					if vw != null and is_instance_valid(vw):
						employed_views.append(vw)
			if not employed_views.is_empty():
				var pick_idx: int = int(floor(_elapsed * 1.7)) % employed_views.size()
				var active_vw: ChickenView = employed_views[pick_idx]
				if int(floor(_elapsed)) % 2 == 0:
					active_vw.play_peck_assist_feedback(&"steady")
				else:
					active_vw.play_emotion(&"curious")
	if _tribute_hud != null:
		var fox_lurking: bool = office._predator_encounter != null and bool(office._predator_encounter.is_raid_active())
		_tribute_hud.refresh(run, office._simulation, _resolving_bell_sequence, fox_lurking)
		if is_inside_tree() and get_viewport() != null:
			_tribute_hud.sync_world_card_tethers(get_viewport().get_camera_3d(), office, run, office._simulation)


func _update_synergy_adjacency_arcs(reduced: bool) -> void:
	if _synergy_arcs_root == null or not _synergy_arcs_root.visible or office == null or office._simulation == null:
		return
	var occupied_desks: Dictionary = {}
	var focus_desk := -1
	for w_val in office._simulation.workers:
		var w := w_val as ChickenState
		if w != null and w.employed:
			occupied_desks[w.desk_index] = w.id
			if w.id == _swap_source_worker_id or w.id == _hovered_hen_worker_id:
				focus_desk = w.desk_index
	var pulse := 1.0 if reduced else (0.82 + 0.18 * sin(_elapsed * 4.2))
	for edge_val in _synergy_arc_edges:
		var edge := edge_val as Dictionary
		var da := int(edge.get("da", 0))
		var db := int(edge.get("db", 1))
		var node := edge.get("node") as Node3D
		var mat := edge.get("mat") as StandardMaterial3D
		var both_occupied := occupied_desks.has(da) and occupied_desks.has(db)
		var swap_highlight := _swap_source_worker_id >= 0 and (da == focus_desk or db == focus_desk) and (da < int(office._simulation.office_capacity) and db < int(office._simulation.office_capacity))
		node.visible = both_occupied or swap_highlight
		if not node.visible or mat == null:
			continue
		var is_focused := (focus_desk >= 0 and (da == focus_desk or db == focus_desk)) or _resolving_bell_sequence
		var base_col := Color("6ff2da") if _swap_source_worker_id >= 0 else (Color("ffe070") if is_focused else Color("d8b25c"))
		var alpha := (0.88 if is_focused else 0.42) * pulse
		mat.albedo_color = Color(base_col.r, base_col.g, base_col.b, alpha)


func _update_income_rate_readout(delta: float) -> void:
	var window_sec := 6.0
	var cutoff := _elapsed - window_sec
	while not _income_samples.is_empty() and float((_income_samples[0] as Dictionary).get("t", 0.0)) < cutoff:
		_income_samples.pop_front()
	var sum_cents := 0
	for s_val in _income_samples:
		sum_cents += int((s_val as Dictionary).get("cents", 0))
	var target_rate := float(sum_cents) / window_sec
	_smoothed_cents_per_sec = lerpf(_smoothed_cents_per_sec, target_rate, minf(1.0, delta * 3.0))
	if _rate_readout == null or office._simulation == null:
		return
	var run := FloorToyActionsScript.tribute_run_state(office._simulation)
	if run != null:
		if run.phase == TributeRunStateScript.Phase.SHOP:
			_rate_readout.text = "TURN-BASED  ·  DRAFT SHOP"
			_rate_readout.add_theme_color_override("font_color", Color("ffe082"))
		else:
			_rate_readout.text = "TURN-BASED  ·  %d / %d BELLS" % [run.bells_left, run.bells_max]
			_rate_readout.add_theme_color_override("font_color", Color("92e4c2"))
		return
	var paused: bool = office._clock == null or float(office._clock.effective_multiplier()) <= 0.0
	var spd_mult: float = FloorToyActionsScript.peck_speed_multiplier(office._simulation)
	if paused:
		_rate_readout.text = "PAUSED [SPACE]  ·  %d EGGS" % _eggs_total_cached
		_rate_readout.add_theme_color_override("font_color", Color("f2c96b"))
	else:
		_rate_readout.text = "+$%.2f/s  ·  %d EGGS  ·  ×%.2f" % [
			_smoothed_cents_per_sec / 100.0,
			_eggs_total_cached,
			spd_mult,
		]
		_rate_readout.add_theme_color_override("font_color", Color("92e4c2"))


func _process_copier_crisis(delta: float) -> void:
	if _copier_jam_root == null or office._clock == null:
		return
	if _copier_jam_active:
		_copier_jam_root.position = COPIER_WORLD + Vector3(sin(_elapsed * 32.0) * 0.04, 0.0, 0.0)
		for idx in _copier_smoke_puffs.size():
			var puff := _copier_smoke_puffs[idx]
			var cycle := fposmod(_elapsed * 0.9 + float(idx) * 0.25, 1.0)
			puff.position.y = 0.18 + cycle * 0.85
			puff.scale = Vector3.ONE * lerpf(0.14, 0.34, cycle)
		return
	if _continuous_active and FloorToyActionsScript.tribute_run_state(office._simulation) != null:
		return
	if _copier_jammed_this_shift or bool(office._blocking_management_surface_open()):
		return
	if float(office._clock.effective_multiplier()) <= 0.0:
		return
	_copier_shift_elapsed += delta
	if _copier_shift_elapsed >= 60.0:
		_copier_jammed_this_shift = true
		_set_copier_jam(true)
		office._publish_status_copy("COPIER SMOKING!  ·  CLICK IT 2× FOR BONUS CASH!", false)


func _set_copier_jam(jammed: bool) -> void:
	_copier_jam_active = jammed
	_copier_jam_hits_left = 2 if jammed else 0
	if _copier_jam_root != null and is_instance_valid(_copier_jam_root):
		_copier_jam_root.visible = jammed
		_copier_jam_root.position = COPIER_WORLD


func _process_collectible_eggs(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var pointer := get_viewport().get_mouse_position()
	var can_sweep: bool = (
		camera != null
		and is_instance_valid(camera)
		and not bool(office._blocking_management_surface_open())
		and get_viewport().gui_get_hovered_control() == null
	)
	for i in range(_collectible_eggs.size() - 1, -1, -1):
		var item := _collectible_eggs[i] as Dictionary
		var node := item.get("node") as Node3D
		if node == null or not is_instance_valid(node):
			_collectible_eggs.remove_at(i)
			continue
		if bool(item.get("collected", false)):
			continue
		var ttl := float(item.get("ttl", 0.0)) - delta
		item["ttl"] = ttl
		var base_pos := item.get("base_pos", node.global_position) as Vector3
		node.global_position = base_pos + Vector3(0.0, sin(_elapsed * 5.2 + float(i)) * 0.06, 0.0)
		node.rotation_degrees.y += delta * 95.0
		if can_sweep and not camera.is_position_behind(node.global_position):
			var screen_pos := camera.unproject_position(node.global_position)
			if pointer.distance_to(screen_pos) <= 58.0:
				_collect_desk_egg(i)
				continue
		if ttl <= 0.0:
			if bool(item.get("auto_sweep", false)):
				_collect_desk_egg(i)
			else:
				_collectible_eggs.remove_at(i)
				node.queue_free()


func _collect_desk_egg(index: int) -> void:
	if index < 0 or index >= _collectible_eggs.size():
		return
	var item := _collectible_eggs[index] as Dictionary
	item["collected"] = true
	var node := item.get("node") as Node3D
	var wid := int(item.get("worker_id", -1))
	_collectible_eggs.remove_at(index)
	var receipt: Dictionary = office._simulation.perform_floor_toy_action(&"collect_fresh_egg", wid) as Dictionary
	if bool(receipt.get("accepted", false)):
		if office._audio_feedback != null:
			office._audio_feedback.play_ui_tick()
	if node != null and is_instance_valid(node):
		var tw := create_tween()
		tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(node, "global_position", EGG_BASKET_WORLD + Vector3(0.0, 0.35, 0.0), 0.30)
		tw.parallel().tween_property(node, "scale", Vector3.ONE * 0.45, 0.30)
		tw.tween_callback(node.queue_free)


func _process_fox_raid_director(delta: float) -> void:
	if office._predator_encounter == null or office._simulation == null or office._clock == null:
		return
	if _continuous_active and FloorToyActionsScript.tribute_run_state(office._simulation) != null:
		return
	if bool(office._blocking_management_surface_open()):
		return
	if _tribute_hud != null and _tribute_hud.is_modal_open():
		return
	if float(office._clock.effective_multiplier()) <= 0.0:
		return
	if _fox_raid_cooldown > 0.0:
		_fox_raid_cooldown = maxf(0.0, _fox_raid_cooldown - delta)
		return
	if bool(office._predator_encounter.is_raid_active()):
		return
	if _intake_pred_overdue_count >= 1 or _intake_overdue_count >= 2:
		_overdue_pressure_seconds += delta
		if _overdue_pressure_seconds >= 8.0:
			_overdue_pressure_seconds = 0.0
			_fox_raid_cooldown = 55.0
			if bool(office._predator_encounter.start_basket_raid(FOX_ENTRY_WORLD, FOX_RAID_ROUTE, 3)):
				office._publish_status_copy("FOX SNEAKING IN!  ·  CLICK IT 3× FOR BOUNTY!", false)
	else:
		_overdue_pressure_seconds = maxf(0.0, _overdue_pressure_seconds - delta * 0.5)


func _on_fox_raid_shooed(world_pos: Vector3) -> void:
	if office == null or office._simulation == null:
		return
	var receipt: Dictionary = office._simulation.perform_floor_toy_action(&"shoo_fox_bonus", -1) as Dictionary
	if office._office_atmosphere != null and is_finite(world_pos.x):
		office._office_atmosphere.pulse_egg_laid(world_pos, &"golden")
	if _tribute_hud != null and is_finite(world_pos.x):
		_tribute_hud.spawn_world_combo_popup(
			get_viewport().get_camera_3d(),
			world_pos + Vector3(0.0, 0.85, 0.0),
			String(receipt.get("label", "FOX BOUNCED!")),
			Color("ffe066"),
			true,
		)
	if office._audio_feedback != null:
		office._audio_feedback.play_ui_tick()
	_refresh_tribute_ui()


func _on_fox_raid_succeeded(world_pos: Vector3) -> void:
	if office == null or office._simulation == null:
		return
	var receipt: Dictionary = office._simulation.perform_floor_toy_action(&"fox_raid_loss", -1) as Dictionary
	if office._office_atmosphere != null and is_finite(world_pos.x):
		office._office_atmosphere.pulse_egg_laid(world_pos, &"cracked")
	_refresh_tribute_ui()


func _input(event: InputEvent) -> void:
	if not _continuous_active or office == null or office._simulation == null:
		return
	var run := FloorToyActionsScript.tribute_run_state(office._simulation)
	if run == null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if _tribute_hud != null and _tribute_hud.is_main_menu_open() and not bool(office._blocking_management_surface_open()):
			if event.keycode in [KEY_N, KEY_ENTER, KEY_KP_ENTER]:
				_on_tribute_start_quick_run()
				get_viewport().set_input_as_handled()
				return
		if event.keycode == KEY_V:
			if not bool(office._blocking_management_surface_open()) and (_tribute_hud == null or not _tribute_hud.is_modal_open()):
				toggle_hub()
			get_viewport().set_input_as_handled()
			return
		if (
			event.keycode >= KEY_1
			and event.keycode <= KEY_8
			and not bool(office._blocking_management_surface_open())
			and (_tribute_hud == null or not _tribute_hud.is_modal_open())
			and not _resolving_bell_sequence
			and run.phase == TributeRunStateScript.Phase.PLANNING
		):
			_on_tribute_toggle_card(int(event.keycode - KEY_1))
			get_viewport().set_input_as_handled()
			return
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] or event.is_action_pressed(&"pause_simulation"):
			if (
				not bool(office._blocking_management_surface_open())
				and (_tribute_hud == null or not _tribute_hud.is_modal_open())
				and not _resolving_bell_sequence
				and run.phase == TributeRunStateScript.Phase.PLANNING
			):
				if run.quota_pts >= run.quota_target_pts:
					_on_tribute_claim_reward()
				elif not run.selected_card_uids.is_empty():
					_on_tribute_ring_bell()
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if office == null or office._simulation == null or bool(office._blocking_management_surface_open()):
		_cancel_floor_drags()
		return
	if _tribute_hud != null and _tribute_hud.is_modal_open():
		_cancel_floor_drags()
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_instance_valid(camera):
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F7:
		if office._predator_encounter != null and not bool(office._predator_encounter.is_raid_active()):
			var run_dbg := FloorToyActionsScript.tribute_run_state(office._simulation) if _continuous_active else null
			office._predator_encounter.start_basket_raid(
				FOX_ENTRY_WORLD,
				FOX_LURK_ROUTE if run_dbg != null else FOX_RAID_ROUTE,
				3,
				run_dbg != null,
			)
		get_viewport().set_input_as_handled()
		return
	var pointer := get_viewport().get_mouse_position()
	if event is InputEventMouseButton or event is InputEventMouseMotion:
		pointer = event.position
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		pointer = event.position

	if (
		(event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)
		or event is InputEventScreenTouch
	):
		if event.pressed:
			if get_viewport().gui_get_hovered_control() != null:
				return
			if office._predator_encounter != null and bool(office._predator_encounter.is_raid_active()):
				var fox_world: Vector3 = office._predator_encounter.raid_world_position()
				if is_finite(fox_world.x) and not camera.is_position_behind(fox_world):
					if pointer.distance_to(camera.unproject_position(fox_world)) <= 78.0:
						var shoo: Dictionary = office._predator_encounter.shoo_hit(false) as Dictionary
						if bool(shoo.get("hit", false)):
							if office._office_atmosphere != null:
								office._office_atmosphere.pulse_egg_laid(fox_world, &"sound")
							if office._audio_feedback != null:
								office._audio_feedback.play_ui_tick()
							get_viewport().set_input_as_handled()
							return
			if _copier_jam_active and not camera.is_position_behind(COPIER_WORLD):
				if pointer.distance_to(camera.unproject_position(COPIER_WORLD)) <= 68.0:
					_copier_jam_hits_left -= 1
					if _copier_jam_hits_left <= 0:
						_set_copier_jam(false)
						var fix_rec: Dictionary = office._simulation.perform_floor_toy_action(&"fix_copier_jam", -1) as Dictionary
						if _tribute_hud != null:
							_tribute_hud.spawn_world_combo_popup(
								camera,
								COPIER_WORLD + Vector3(0.0, 0.95, 0.0),
								String(fix_rec.get("label", "COPIER UNJAMMED!")),
								Color("ffe066"),
								true,
							)
						_refresh_tribute_ui()
					if office._audio_feedback != null:
						office._audio_feedback.play_ui_tick()
					get_viewport().set_input_as_handled()
					return
			if not _copier_jam_active and _continuous_active and FloorToyActionsScript.tribute_run_state(office._simulation) != null and not camera.is_position_behind(COPIER_WORLD):
				if pointer.distance_to(camera.unproject_position(COPIER_WORLD)) <= 68.0:
					var x_res: Dictionary = office._simulation.perform_floor_toy_action(&"xerox_floor_copy", -1) as Dictionary
					if bool(x_res.get("accepted", false)):
						if _tribute_hud != null:
							_tribute_hud.play_stamp("XEROX CLONED!", Color("75d4ff"), 0.22, bool(office._prefers_reduced_motion()))
						if office._audio_feedback != null:
							office._audio_feedback.play_decision_resolved()
						_refresh_tribute_ui()
					else:
						if office._audio_feedback != null:
							office._audio_feedback.play_denied(&"routing")
					get_viewport().set_input_as_handled()
					return
			if office._dispatch_lane != &"":
				return
			if _continuous_active and _drinking_bird_root != null and _drinking_bird_root.visible:
				var bird_pt := _drinking_bird_root.global_position + Vector3(0.0, 0.25, 0.0)
				if not camera.is_position_behind(bird_pt) and pointer.distance_to(camera.unproject_position(bird_pt)) <= 52.0:
					_activate_drinking_bird_decoy(-1)
					get_viewport().set_input_as_handled()
					return
			if not camera.is_position_behind(COFFEE_URN_WORLD) and pointer.distance_to(camera.unproject_position(COFFEE_URN_WORLD)) <= 56.0:
				_coffee_press_active = true
				_coffee_dragging = false
				_coffee_press_origin = pointer
				get_viewport().set_input_as_handled()
				return
			if not camera.is_position_behind(BREAK_COUCH_WORLD) and pointer.distance_to(camera.unproject_position(BREAK_COUCH_WORLD)) <= 86.0:
				if FloorToyActionsScript.tribute_run_state(office._simulation) != null:
					_on_tribute_quick_rest()
				else:
					var couch_target := _find_most_fatigued_hen()
					if couch_target >= 0:
						_execute_floor_action(&"couch_break", couch_target)
				get_viewport().set_input_as_handled()
				return
			if _continuous_active:
				if event is InputEventMouseButton:
					var clicked_hen := _find_nearest_hen_or_desk(camera, pointer, 72.0)
					if clicked_hen >= 0:
						if FloorToyActionsScript.tribute_run_state(office._simulation) != null:
							if _swap_source_worker_id >= 0:
								_on_tribute_swap_hen(clicked_hen)
							else:
								_on_tribute_rooster_target(clicked_hen)
						else:
							_execute_floor_action(&"click_peck_boost", clicked_hen)
						get_viewport().set_input_as_handled()
						return
					if _is_pointer_on_next_unlock_square(camera, pointer):
						if FloorToyActionsScript.tribute_run_state(office._simulation) != null:
							_on_tribute_open_hr_draft()
						else:
							_on_buy_incremental_pressed(&"expand_flock")
						get_viewport().set_input_as_handled()
						return
					if not camera.is_position_behind(EGG_BASKET_WORLD) and pointer.distance_to(camera.unproject_position(EGG_BASKET_WORLD)) <= 85.0:
						get_viewport().set_input_as_handled()
						return
				else:
					_click_press_active = true
					_click_press_origin = pointer
			return

		if _coffee_press_active:
			var was_drag := _coffee_dragging
			_coffee_press_active = false
			_coffee_dragging = false
			_drag_ghost.visible = false
			if was_drag:
				var target_hen := _find_nearest_hen_or_desk(camera, pointer, 96.0)
				if target_hen >= 0:
					_execute_floor_action(&"deliver_coffee", target_hen)
					_refresh_tribute_ui()
			else:
				if FloorToyActionsScript.tribute_run_state(office._simulation) != null:
					_on_tribute_quick_coffee()
				else:
					var best_coffee_hen := _find_best_coffee_target_hen()
					if best_coffee_hen >= 0:
						_execute_floor_action(&"deliver_coffee", best_coffee_hen)
			get_viewport().set_input_as_handled()
			return

		if _click_press_active:
			_click_press_active = false
			if pointer.distance_to(_click_press_origin) <= 14.0 and _continuous_active and office._dispatch_lane == &"":
				var clicked_hen := _find_nearest_hen_or_desk(camera, pointer, 72.0)
				if clicked_hen >= 0:
					if FloorToyActionsScript.tribute_run_state(office._simulation) != null:
						_on_tribute_rooster_target(clicked_hen)
					else:
						_execute_floor_action(&"click_peck_boost", clicked_hen)
					get_viewport().set_input_as_handled()
					return
				if _is_pointer_on_next_unlock_square(camera, pointer):
					if FloorToyActionsScript.tribute_run_state(office._simulation) != null:
						_on_tribute_open_hr_draft()
					else:
						_on_buy_incremental_pressed(&"expand_flock")
					get_viewport().set_input_as_handled()
					return

	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		if _coffee_press_active:
			_hover_pill.visible = false
			if not _coffee_dragging and pointer.distance_to(_coffee_press_origin) >= 14.0:
				_coffee_dragging = true
			if _coffee_dragging:
				_drag_ghost.visible = true
				_drag_ghost.global_position = pointer + Vector2(16.0, 14.0)
				var hover_hen := _find_nearest_hen_or_desk(camera, pointer, 96.0)
				var run_c := FloorToyActionsScript.tribute_run_state(office._simulation)
				var c_tag := "FREE" if (run_c != null and run_c.coffee_cost_cents() == 0) else "$3"
				_drag_ghost_label.text = (
					"GIVE COFFEE (%s)  ->  %s" % [c_tag, _worker_name(hover_hen)]
					if hover_hen >= 0 else
					"HOT COFFEE (%s)  ->  DROP ON ANY HEN" % c_tag
				)
			get_viewport().set_input_as_handled()
			return
		_update_world_prop_hover_pill(camera, pointer)


func _update_world_prop_hover_pill(camera: Camera3D, pointer: Vector2) -> void:
	if get_viewport().gui_get_hovered_control() != null or office._dispatch_lane != &"":
		_hovered_hen_worker_id = -1
		_hover_pill.visible = false
		return
	var run := FloorToyActionsScript.tribute_run_state(office._simulation) if _continuous_active else null
	_hovered_hen_worker_id = _find_nearest_hen_or_desk(camera, pointer, 60.0) if _continuous_active else -1
	var over_bird := (
		_continuous_active
		and _drinking_bird_root != null
		and _drinking_bird_root.visible
		and not camera.is_position_behind(_drinking_bird_root.global_position + Vector3(0.0, 0.25, 0.0))
		and pointer.distance_to(camera.unproject_position(_drinking_bird_root.global_position + Vector3(0.0, 0.25, 0.0))) <= 52.0
	)
	var over_urn := not camera.is_position_behind(COFFEE_URN_WORLD) and pointer.distance_to(camera.unproject_position(COFFEE_URN_WORLD)) <= 56.0
	var keep_steam := over_urn or (_continuous_active and not bool(office._prefers_reduced_motion()))
	for steam_val in office._breakroom_coffee_steam:
		var steam := steam_val as Node3D
		if steam != null and is_instance_valid(steam):
			steam.visible = keep_steam
	var copy := ""
	if office._predator_encounter != null and bool(office._predator_encounter.is_raid_active()):
		var fox_world: Vector3 = office._predator_encounter.raid_world_position()
		if is_finite(fox_world.x) and not camera.is_position_behind(fox_world) and pointer.distance_to(camera.unproject_position(fox_world)) <= 78.0:
			copy = "FOX RAIDER!  ·  CLICK BEFORE NEXT BELL (+$ CASH & +MULT!)"
	if copy.is_empty() and _copier_jam_active and not camera.is_position_behind(COPIER_WORLD) and pointer.distance_to(camera.unproject_position(COPIER_WORLD)) <= 68.0:
		copy = "COPIER JAMMED!  ·  CLICK TO FIX (+$ CASH & +MULT)"
	elif copy.is_empty() and over_bird:
		copy = (
			"DRINKING BIRD DECOY ACTIVE! (-38% STRESS & +0.20× MULT)"
			if _drinking_bird_deployed_desk >= 0 else
			"DRINKING BIRD DECOY ($4)  ·  CLICK TO FOOL ROOSTER (-38% STRESS & +0.20× MULT!)"
		)
	elif copy.is_empty() and over_urn:
		var c_lbl := "FREE" if (run != null and run.coffee_cost_cents() == 0) else "$3"
		copy = "COFFEE URN (%s)  ·  DRAG TO HEN OR CLICK FOR 2× EGGS NEXT BELL!" % c_lbl
	elif copy.is_empty() and run == null and not camera.is_position_behind(INTAKE_STACK_WORLD) and pointer.distance_to(camera.unproject_position(INTAKE_STACK_WORLD)) <= 44.0:
		copy = "INTAKE (%d FILES)  ·  CLICK TO PICK TRAY (OR DRAG)" % _queue_total_cached
	elif copy.is_empty() and not camera.is_position_behind(BREAK_COUCH_WORLD) and pointer.distance_to(camera.unproject_position(BREAK_COUCH_WORLD)) <= 86.0:
		var rest_hen := _find_most_fatigued_hen()
		copy = (
			"BREAK COUCH  ·  CLICK TO CALM %s (-STRESS)" % _worker_name(rest_hen)
			if rest_hen >= 0 else
			"BREAK COUCH  ·  CLICK TO CALM MOST STRESSED HEN"
		)
	elif copy.is_empty() and _continuous_active:
		var hover_hen := _hovered_hen_worker_id
		if hover_hen >= 0:
			var arch: Dictionary = TributeRunDefsScript.HEN_ARCHETYPES.get(hover_hen, {}) as Dictionary
			if _swap_source_worker_id >= 0 and hover_hen != _swap_source_worker_id:
				copy = "CLICK TO SWAP PERCHES WITH %s!" % _worker_name(hover_hen)
			else:
				copy = (
					"%s (%s)  ·  CLICK TO MOVE ROOSTER HERE (×2.0 PTS)" % [
						_worker_name(hover_hen),
						String(arch.get("role", "HEN")),
					]
					if run != null else
					"CLICK TO BOOST PECK  ·  RIGHT-DRAG TO PAN"
				)
		elif _is_pointer_on_next_unlock_square(camera, pointer):
			var cap_now := int(office._simulation.office_capacity)
			var next_cost := (
				TributeRunDefsScript.hen_plot_unlock_cost_cents(cap_now) / 100
				if run != null else
				FloorToyActionsScript.incremental_cost_cents(office._simulation, &"expand_flock") / 100
			)
			copy = "CLICK TO RECRUIT SPECIALIST SQUARE #%d ($%d)" % [cap_now + 1, next_cost]
	if copy.is_empty():
		_hover_pill.visible = false
		return
	_hover_pill_label.text = copy
	_hover_pill.visible = true
	var vp_size := get_viewport_rect().size
	var pill_w := maxf(_hover_pill.size.x, float(copy.length()) * 7.2 + 24.0)
	_hover_pill.global_position = Vector2(
		clampf(pointer.x + 16.0, 12.0, maxf(16.0, vp_size.x - pill_w - 14.0)),
		clampf(pointer.y - 34.0, 48.0, maxf(60.0, vp_size.y - 44.0)),
	)


func _cancel_floor_drags() -> void:
	_coffee_press_active = false
	_coffee_dragging = false
	_click_press_active = false
	if _drag_ghost != null:
		_drag_ghost.visible = false
	if _hover_pill != null:
		_hover_pill.visible = false


func _find_most_fatigued_hen() -> int:
	if office == null or office._simulation == null:
		return -1
	var best_id := -1
	var best_score := 0.0
	for w_val in office._simulation.workers:
		var w := w_val as ChickenState
		if w == null or not w.employed:
			continue
		if w.fatigue <= 4.0 and w.stress <= 6.0:
			continue
		var score := w.fatigue + w.stress * 0.85
		if score > best_score:
			best_score = score
			best_id = w.id
	return best_id


func _find_best_coffee_target_hen() -> int:
	if office == null or office._simulation == null:
		return -1
	var best_id := -1
	var best_score := -1.0
	for w_val in office._simulation.workers:
		var w := w_val as ChickenState
		if w == null or not w.employed:
			continue
		var score := w.fatigue + w.stress * 0.75 + maxf(0.0, 100.0 - w.morale) * 0.4
		if score > best_score:
			best_score = score
			best_id = w.id
	return best_id


func _find_nearest_hen_or_desk(camera: Camera3D, pointer: Vector2, radius: float) -> int:
	if office == null or office._simulation == null:
		return -1
	var best_id := -1
	var best_dist := radius
	for w_val in office._simulation.workers:
		var w := w_val as ChickenState
		if w == null or not w.employed:
			continue
		var view := office._worker_views.get(w.id) as ChickenView
		if view == null or not is_instance_valid(view):
			continue
		for pt in [view.global_position + Vector3.UP * 0.95, view.home_world_position() + Vector3(0.0, 0.9, -0.3)]:
			if camera.is_position_behind(pt):
				continue
			var d := pointer.distance_to(camera.unproject_position(pt))
			if d <= best_dist:
				best_dist = d
				best_id = w.id
	return best_id


func _is_pointer_on_next_unlock_square(camera: Camera3D, pointer: Vector2) -> bool:
	if office == null or office._simulation == null:
		return false
	var cap: int = int(office._simulation.office_capacity)
	if cap < 0 or cap >= _hen_plot_squares.size():
		return false
	var next_center := (_hen_plot_squares[cap] as Dictionary).get("center", Vector3.ZERO) as Vector3
	var label_pt := next_center + Vector3(0.0, 0.45, 0.0)
	if camera.is_position_behind(label_pt):
		return false
	return pointer.distance_to(camera.unproject_position(label_pt)) <= 78.0


func _worker_name(worker_id: int) -> String:
	if office != null and office._simulation != null:
		for w_val in office._simulation.workers:
			var w := w_val as ChickenState
			if w != null and w.id == worker_id:
				return w.display_name.to_upper()
	return "HEN"
