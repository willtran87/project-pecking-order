class_name OfficeStorytelling
extends Node3D

const FacilityFootprints := preload("res://features/office/office_facility_footprints.gd")

const EnvironmentalSignageScript := preload("res://features/office/environmental_signage.gd")
const SemanticColorPaletteScript := preload("res://core/settings/semantic_color_palette.gd")
const ShellQualityLabVisualScript := "res://features/office/shell_quality_lab_visual.gd"
const PackingAnnexVisualScript := "res://features/office/packing_annex_visual.gd"
const RecordsAnnexVisualScript := "res://features/office/records_annex_visual.gd"
const FarmMutualServiceCoopVisualScript := "res://features/office/farm_mutual_service_coop_visual.gd"
const FarmMutualNegotiationRoomVisualScript := "res://features/office/farm_mutual_negotiation_room_visual.gd"
const FarmMutualContractBoardVisualScript := "res://features/office/farm_mutual_contract_board_visual.gd"
const WellnessNestVisualScript := "res://features/office/wellness_nest_visual.gd"
const TrainingRoostVisualScript := "res://features/office/training_roost_visual.gd"
const FarmerRelationsGalleryVisualScript := "res://features/office/farmer_relations_gallery_visual.gd"
const RoosterOperationsOfficeVisualScript := "res://features/office/rooster_operations_office_visual.gd"
const ITCoopVisualScript := "res://features/office/it_coop_visual.gd"
const FlockRelationsOfficeVisualScript := "res://features/office/flock_relations_office_visual.gd"
const FeedProcurementCoopVisualScript := "res://features/office/feed_procurement_coop_visual.gd"
const FarmgateDispatchDepotVisualScript := "res://features/office/farmgate_dispatch_depot_visual.gd"
const CampusExpansionVisualScript := preload("res://features/office/campus_expansion_visual.gd")
const CampusPortfolioVisualScript := preload("res://features/office/campus_portfolio_visual.gd")

## Dense, visual-only office staging for the Egg Yield Bureau. All geometry is
## intentionally non-colliding: substantial props live in perimeter alcoves,
## while anything crossing a worker route is either a floor decal (< 2 cm) or
## an overhead rail (> 2.5 m).

# Kept for the current Office integration. New consumers that need the economy
# payload should connect to egg_reached_presentation_detailed instead.
signal egg_reached_presentation(worker_id: int, quality: StringName)
signal egg_reached_presentation_detailed(
	worker_id: int,
	quality: StringName,
	value_cents: int,
	streak_bonus_cents: int
)
signal egg_graded(
	worker_id: int,
	quality: StringName,
	value_cents: int,
	streak_bonus_cents: int,
	grading_world_position: Vector3
)
signal optional_visuals_finished

const DEFAULT_DESK_POSITIONS: Array[Vector3] = [
	Vector3(-6.0, 0.0, -2.8),
	Vector3(0.0, 0.0, -2.8),
	Vector3(6.0, 0.0, -2.8),
	Vector3(-6.0, 0.0, 3.0),
	Vector3(0.0, 0.0, 3.0),
	Vector3(6.0, 0.0, 3.0),
]
const DEFAULT_INTAKE_POSITION := Vector3(9.55, 0.0, 5.35)
const DEFAULT_PRESENTATION_POSITION := Vector3(9.4, 0.0, -6.85)
const WEST_PERCH_04_POSITION := Vector3(-6.0, 0.0, -2.8)
const WEST_PERCH_05_POSITION := Vector3(-6.0, 0.0, 3.0)
const PERCH_CENTER := Vector3(5.15, 0.0, -8.08)
const COLLECTION_CART_CENTER := Vector3(10.74, 0.0, -3.55)
const COLLECTION_RAIL_HEIGHT := 3.18
const SIDE_MANIFOLD_X := 10.82
const SORTER_ROUTE_INDEX := 4
const SORTER_OFFSET_FROM_PRESENTATION_Z := 1.80
const SORTER_LAMP_IDLE_ENERGY := 0.02
const RAIL_IDLE_ENERGY := 0.0
const RAIL_TRANSIT_ENERGY := 0.46
const RAIL_TRANSIT_AMPLITUDE := 0.12
const GRADING_RECEIPT_SLOT_COUNT := 1
const GRADING_RECEIPT_QUEUE_LIMIT := 6
const GRADING_RECEIPT_SLOT_SPACING := -0.62
const MAX_VISIBLE_CLUTCH_EGGS := 36
const HANDOFF_ECHOES_PER_EGG := 3
const MAX_HANDOFF_ECHOES := 18
const HANDOFF_ECHO_SAMPLE_SECONDS := 0.025
const HANDOFF_ECHO_HISTORY_SAMPLES := 10
const HANDOFF_ECHO_HISTORY_STRIDE := 2
# Facility rooms communicate strategic state, not sub-second worker motion.
# Refreshing their binders, signs, and constructed props four times per second
# keeps them visually current without rebuilding the entire campus every 10x tick.
const FACILITY_VISUAL_REFRESH_MSEC := 250
# World-space KPI boards are environmental context, while the HUD owns exact
# sub-second counters. Refresh signs at four hertz, but repaint immediately when
# an egg, closure, queue, day, or phase changes.
const LIVE_SIGNAGE_REFRESH_MSEC := 250
const PRESENTATION_CLUTCH_SLOTS := 24
const CART_CLUTCH_SLOTS := MAX_VISIBLE_CLUTCH_EGGS - PRESENTATION_CLUTCH_SLOTS
const REVIEW_SHIFT_PHASE := 3
const GRADING_RECEIPT_COLORS := {
	&"sound": Color("7eb28f"),
	&"golden": Color("d6a34e"),
	&"cracked": Color("b85c51"),
}
const CARE_CAMPUS_SPINE_FOOTPRINT := Rect2(Vector2(10.75, 8.70), Vector2(1.00, 18.50))
const OPERATIONS_CAMPUS_SPINE_FOOTPRINT := Rect2(Vector2(10.75, 27.20), Vector2(1.00, 12.00))
const CARE_CAMPUS_FIRST_BAY_FOOTPRINT := Rect2(Vector2(10.75, 8.70), Vector2(1.00, 12.40))
const CARE_CAMPUS_SECOND_BAY_FOOTPRINT := Rect2(Vector2(10.75, 21.10), Vector2(1.00, 6.10))
const OPERATIONS_CAMPUS_FIRST_BAY_FOOTPRINT := Rect2(Vector2(10.75, 27.20), Vector2(1.00, 5.90))
const OPERATIONS_CAMPUS_SECOND_BAY_FOOTPRINT := Rect2(Vector2(10.75, 33.10), Vector2(1.00, 6.10))
const OPTIONAL_VISUAL_BUILD_COUNT := 18

# Presentation states are deliberately derived from the authoritative snapshot.
# They are not save data and never alter construction, economy, or unlock state.
const CAMPUS_PRESENTATION_HIDDEN: StringName = &"hidden"
const CAMPUS_PRESENTATION_TEASED: StringName = &"teased"
const CAMPUS_PRESENTATION_OFFERED: StringName = &"offered"
const CAMPUS_PRESENTATION_PINNED: StringName = &"pinned"
const CAMPUS_PRESENTATION_OWNED: StringName = &"owned"

const CANDLING_REWORK_BAY_ID: StringName = &"candling_rework_bay"
const PACKING_ANNEX_ID: StringName = &"farmer_brand_packing_annex"
const RECORDS_ANNEX_ID: StringName = &"records_annex"
const FARM_MUTUAL_SERVICE_COOP_ID: StringName = &"farm_mutual_service_coop"
const FARM_MUTUAL_NEGOTIATION_ROOM_ID: StringName = &"farm_mutual_negotiation_room"
const WELLNESS_NEST_ID: StringName = &"wellness_nest_room"
const TRAINING_ROOST_ID: StringName = &"training_roost"
const ROOSTER_OPERATIONS_OFFICE_ID: StringName = &"rooster_operations_office"
const IT_COOP_ID: StringName = &"it_coop"
const FLOCK_RELATIONS_OFFICE_ID: StringName = &"flock_relations_office"
const FEED_PROCUREMENT_COOP_ID: StringName = &"feed_procurement_coop"
const FARMER_RELATIONS_GALLERY_ID: StringName = &"farmer_relations_gallery"
const FARMGATE_DISPATCH_DEPOT_ID: StringName = &"farmgate_dispatch_depot"
const FARM_MUTUAL_CONTRACT_BOARD_PRESENTATION_ID: StringName = &"farm_mutual_contract_board"
const NORTH_MEADOW_PRESENTATION_ID: StringName = &"north_meadow"
const ORCHARD_ROW_PRESENTATION_ID: StringName = &"orchard_row"
const CREEKSIDE_YARD_PRESENTATION_ID: StringName = &"creekside_yard"
const CARE_CAMPUS_SPINE_PRESENTATION_ID: StringName = &"care_campus_spine"
const OPERATIONS_CAMPUS_SPINE_PRESENTATION_ID: StringName = &"operations_campus_spine"
const PORTFOLIO_SERVICE_TRUNK_PRESENTATION_ID: StringName = &"portfolio_service_trunk"

const CAMPUS_PRESENTATION_FACILITY_ORDER: Array[StringName] = [
	CANDLING_REWORK_BAY_ID,
	PACKING_ANNEX_ID,
	RECORDS_ANNEX_ID,
	FARM_MUTUAL_SERVICE_COOP_ID,
	FARM_MUTUAL_NEGOTIATION_ROOM_ID,
	WELLNESS_NEST_ID,
	TRAINING_ROOST_ID,
	ROOSTER_OPERATIONS_OFFICE_ID,
	IT_COOP_ID,
	FLOCK_RELATIONS_OFFICE_ID,
	FEED_PROCUREMENT_COOP_ID,
	FARMER_RELATIONS_GALLERY_ID,
	FARMGATE_DISPATCH_DEPOT_ID,
]
const CARE_CAMPUS_FACILITY_IDS: Array[StringName] = [
	WELLNESS_NEST_ID,
	TRAINING_ROOST_ID,
	FARMER_RELATIONS_GALLERY_ID,
]
const OPERATIONS_CAMPUS_FACILITY_IDS: Array[StringName] = [
	ROOSTER_OPERATIONS_OFFICE_ID,
	IT_COOP_ID,
	FLOCK_RELATIONS_OFFICE_ID,
	FEED_PROCUREMENT_COOP_ID,
]
const CAMPUS_PRESENTATION_TEASER_ORDER: Array[StringName] = [
	PACKING_ANNEX_ID,
	RECORDS_ANNEX_ID,
	FARM_MUTUAL_SERVICE_COOP_ID,
	WELLNESS_NEST_ID,
	TRAINING_ROOST_ID,
	FARMER_RELATIONS_GALLERY_ID,
	ROOSTER_OPERATIONS_OFFICE_ID,
	FEED_PROCUREMENT_COOP_ID,
	IT_COOP_ID,
	FARM_MUTUAL_NEGOTIATION_ROOM_ID,
	FARMGATE_DISPATCH_DEPOT_ID,
	FLOCK_RELATIONS_OFFICE_ID,
	NORTH_MEADOW_PRESENTATION_ID,
	ORCHARD_ROW_PRESENTATION_ID,
	CREEKSIDE_YARD_PRESENTATION_ID,
]


class EggHandoffTrail extends RefCounted:
	var egg: Node3D
	var quality: StringName = &"sound"
	var base_scale := Vector3.ONE
	var echoes: Array[MeshInstance3D] = []
	var history: Array[Vector3] = []
	var sample_elapsed: float = 0.0
	var phase_offset: float = 0.0


enum RoutedEggPhase {
	TRAVEL,
	SQUASH,
	HOLD,
	UNSQUASH,
	MANIFOLD,
	DROP,
	BASKET,
}


class RoutedEggAnimation extends RefCounted:
	var egg: Node3D
	var egg_instance_id := 0
	var worker_id := -1
	var quality: StringName = &"sound"
	var free_on_finish := true
	var value_cents := 0
	var streak_bonus_cents := 0
	var route := PackedVector3Array()
	var rest_scale := Vector3.ONE
	var phase := RoutedEggPhase.TRAVEL
	var route_index := 1
	var travel_end := 0
	var elapsed := 0.0
	var duration := 0.0
	var start_position := Vector3.ZERO
	var target_position := Vector3.ZERO
	var start_scale := Vector3.ONE
	var target_scale := Vector3.ONE


class SorterStampAnimation extends RefCounted:
	var ring: MeshInstance3D
	var material: StandardMaterial3D
	var elapsed := 0.0


enum SettledEggPhase {
	IMPACT,
	BOUNCE,
	REST,
}


class SettledEggAnimation extends RefCounted:
	var egg: Node3D
	var phase := SettledEggPhase.IMPACT
	var elapsed := 0.0
	var duration := 0.11
	var start_position := Vector3.ZERO
	var target_position := Vector3.ZERO
	var start_scale := Vector3.ONE
	var target_scale := Vector3.ONE
	var rest_position := Vector3.ZERO
	var rest_scale := Vector3.ONE


enum ClutchRecoilPhase {
	OUT,
	RETURN,
}


class ClutchRecoilAnimation extends RefCounted:
	var target_root: Node3D
	var active := false
	var phase := ClutchRecoilPhase.OUT
	var elapsed := 0.0
	var duration := 0.055
	var start_rotation := 0.0
	var target_rotation := 0.0
	var start_scale := Vector3.ONE
	var target_scale := Vector3.ONE


var management_perch_root: Node3D
var egg_collection_root: Node3D
var zone_markers_root: Node3D
var bureau_satire_root: Node3D
var records_archive_root: Node3D
var shell_quality_lab_visual: Node3D
var packing_annex_visual: Node3D
var records_annex_visual: Node3D
var farm_mutual_service_coop_visual: Node3D
var farm_mutual_negotiation_room_visual: Node3D
var farm_mutual_contract_board_visual: Node3D
var care_campus_spine_root: Node3D
var care_campus_first_bay_root: Node3D
var care_campus_second_bay_root: Node3D
var wellness_nest_visual: Node3D
var training_roost_visual: Node3D
var farmer_relations_gallery_visual: Node3D
var operations_campus_spine_root: Node3D
var operations_campus_first_bay_root: Node3D
var operations_campus_second_bay_root: Node3D
var rooster_operations_office_visual: Node3D
var it_coop_visual: Node3D
var flock_relations_office_visual: Node3D
var feed_procurement_coop_visual: Node3D
var farmgate_dispatch_depot_visual: Node3D
var campus_expansion_visual: Node3D
var campus_portfolio_visual: Node3D

var _desk_positions: Array[Vector3] = DEFAULT_DESK_POSITIONS.duplicate()
var _intake_position := DEFAULT_INTAKE_POSITION
var _presentation_position := DEFAULT_PRESENTATION_POSITION
var _worker_to_desk: Dictionary[int, int] = {}
var _worker_names: Dictionary[int, String] = {}
var _pickup_points: Array[Vector3] = []
var _material_cache: Dictionary[String, StandardMaterial3D] = {}
var _color_vision_mode: StringName = &"standard"
var _zone_glows: Array[MeshInstance3D] = []
var _animated_eggs: Array[Node3D] = []
var _routed_egg_animations: Array[RoutedEggAnimation] = []
var _sorter_stamp_animations: Array[SorterStampAnimation] = []
var _settled_egg_animations: Array[SettledEggAnimation] = []
var _metrics_label: Label3D
var _intake_status_label: Label3D
var _claim_closure_label: Label3D
var _perch_screen_material: StandardMaterial3D
var _rail_glow_material: StandardMaterial3D
var _quality_lamps: Dictionary = {}
var _quality_lamp_materials: Dictionary = {}
var _quality_lamp_tweens: Dictionary = {}
var _grading_receipt_slots: Array = []
var _grading_receipt_queue: Array[Dictionary] = []
var _grading_receipt_pool: Node3D
var _grading_receipt_label: Label3D
var _grading_receipt_quality_stripe: MeshInstance3D
var _grading_receipt_active := false
var _grading_receipt_elapsed := 0.0
var _grading_receipt_slot_index := -1
var _clutch_slots: Array[Node3D] = []
var _clutch_slot_markers: Array[Dictionary] = []
var _clutch_cup_batches: Array[MultiMeshInstance3D] = []
var _settled_clutch_eggs: Array[Node3D] = []
var _clutch_recoil_animations: Array[ClutchRecoilAnimation] = []
var _presentation_clutch_root: Node3D
var _cart_clutch_root: Node3D
var _collection_cart_basket: MeshInstance3D
var _surplus_marker_root: Node3D
var _surplus_label: Label3D
var _clutch_egg_mesh: Mesh
var _clutch_cup_mesh: Mesh
var _egg_handoff_trails: Dictionary[int, EggHandoffTrail] = {}
var _egg_handoff_echo_pool: Array[MeshInstance3D] = []
var _displayed_clutch_day := -1
var _desired_clutch_counts: Dictionary = {
	&"sound": 0,
	&"golden": 0,
	&"cracked": 0,
}
var _configured := false
var _built := false
var _overtime_active := false
var _phase := 0.0
var _campus_presentation: Dictionary = {}
var _visible_campus_footprints: Array[Rect2] = []
var _visible_campus_bounds := Rect2()
var _last_campus_presentation_source: Dictionary = {}
var _last_campus_presentation_options: Dictionary = {}
var _office_physical_capacity := 6
var _dormant_west_context := false
var _defer_optional_visuals := DisplayServer.get_name() != "headless"
var _lazy_hidden_optional_visuals := false
var _optional_visuals_ready := false
var _optional_visual_build_index := 0
var _optional_visual_instantiated_count := 0
var _optional_visual_built_indices: Dictionary = {}
var _optional_visual_build_generation := 0
var _optional_visual_build_started_msec := 0
var _optional_visual_build_completed_msec := 0
var _optional_visual_build_timings: Dictionary = {}
var _last_snapshot: Dictionary = {}
var _next_facility_visual_refresh_msec := 0
var _next_live_signage_refresh_msec := 0
var _facility_visual_refresh_count := 0
var _facility_visual_state_fingerprint := 0
var _archive_story_content: Node3D
var _intake_story_content: Node3D
var _records_zone: Node3D
var _west_perch_04_zone: Node3D
var _west_perch_05_zone: Node3D
var _career_trophy_slots: Array[MeshInstance3D] = []
var _career_trophy_label: Label3D
var _commendations_visual_snapshot: Dictionary = {}
var _scenario_identity_root: Node3D
var _scenario_identity_label: Label3D
var _scenario_charter_root: Node3D
var _scenario_charter_label: Label3D
var _coop_identity_label: Label3D
var _scenario_mastery_label: Label3D
var _scenario_prop_roots: Dictionary = {}
var _coop_identity_prop_roots: Dictionary = {}
var _scenario_identity_id: StringName = &"baseline_book"
var _career_profile: Dictionary = {}
var _named_hen_recognition := ""
var _scenario_mastery_snapshot: Dictionary = {}


func _ready() -> void:
	name = "OfficeStorytelling"
	if not _built:
		_build_all()


func set_inspection_collection_cutaway(desk_index: int) -> void:
	# The overhead egg conveyor sits above the flock in world space, but its
	# isometric projection crosses a selected hen's face. A per-instance
	# transparency change does not survive GL Compatibility consistently, so
	# omit only that row and lift during inspection; restore both in overview.
	var row_zs: Array[float] = []
	for desk: Vector3 in _desk_positions:
		var pickup_z := desk.z + 0.70
		if not row_zs.has(pickup_z):
			row_zs.append(pickup_z)
	row_zs.sort()
	var focused_row := -1
	if desk_index >= 0 and desk_index < _desk_positions.size():
		focused_row = row_zs.find(_desk_positions[desk_index].z + 0.70)
	for row_index in row_zs.size():
		# The rail one row nearer the camera (+z) is overhead too, so in this
		# projection it also crosses the selected desk; omit both rows.
		var occludes := focused_row >= 0 and (row_index == focused_row or row_index == focused_row + 1)
		_set_inspection_collection_mesh(
			"OverheadRowRail_%02d" % row_index,
			occludes,
		)
		_set_inspection_collection_mesh(
			"OverheadRowRail_%02dGlow" % row_index,
			occludes,
		)
	for pickup_index in _desk_positions.size():
		_set_inspection_collection_mesh(
			"EggLiftTube_%02d" % pickup_index,
			pickup_index == desk_index,
		)
		_set_inspection_collection_mesh(
			"CollectionStatusLamp_%02d" % pickup_index,
			pickup_index == desk_index,
		)


func _set_inspection_collection_mesh(mesh_name: String, cutaway: bool) -> void:
	var mesh := find_child(mesh_name, true, false) as MeshInstance3D
	if mesh == null:
		return
	if not mesh.has_meta(&"inspection_original_shadow"):
		mesh.set_meta(&"inspection_original_shadow", mesh.cast_shadow)
	mesh.visible = not cutaway
	mesh.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if cutaway else
		int(mesh.get_meta(&"inspection_original_shadow"))
	)


func set_color_vision_mode(mode: StringName) -> void:
	var normalized := SemanticColorPaletteScript.normalize_mode(mode)
	if normalized == _color_vision_mode:
		return
	_color_vision_mode = normalized
	for quality_variant in _quality_lamp_materials:
		var quality := StringName(quality_variant)
		var material := _quality_lamp_materials.get(quality) as StandardMaterial3D
		if material == null:
			continue
		var color := SemanticColorPaletteScript.quality_color(quality, _color_vision_mode)
		material.albedo_color = color.darkened(0.68)
		material.emission = color
	for egg in _animated_eggs + _settled_clutch_eggs:
		if egg == null or not is_instance_valid(egg):
			continue
		_apply_egg_quality_visual(
			egg,
			_normalized_quality(StringName(egg.get_meta("clutch_quality", &"sound"))),
			egg in _animated_eggs,
		)


func color_vision_mode() -> StringName:
	return _color_vision_mode


## Graphical builds stage expensive, initially hidden campus dressing after the
## core office becomes interactive. Tests and callers that need immediate
## construction can opt out before this node enters the tree.
func set_defer_optional_visuals(defer_build: bool) -> void:
	if _built:
		return
	_defer_optional_visuals = defer_build


## Web builds keep undiscovered campus modules out of the live scene tree until
## their authoritative presentation state becomes visible. The underlying
## facilities, prices, saves, and UI projections remain available immediately;
## only thousands of hidden visual nodes are made resident on demand.
func set_lazy_hidden_optional_visuals(lazy_build: bool) -> void:
	if _built:
		return
	_lazy_hidden_optional_visuals = lazy_build


func optional_visual_build_snapshot() -> Dictionary:
	var now_msec := Time.get_ticks_msec()
	var elapsed_msec := 0
	if _optional_visual_build_started_msec > 0:
		elapsed_msec = maxi(
			0,
			(_optional_visual_build_completed_msec if _optional_visuals_ready else now_msec)
			- _optional_visual_build_started_msec,
		)
	return {
		"deferred": _defer_optional_visuals,
		"lazy_hidden": _lazy_hidden_optional_visuals,
		"ready": _optional_visuals_ready,
		"built_count": _optional_visual_instantiated_count,
		"total_count": OPTIONAL_VISUAL_BUILD_COUNT,
		"deferred_count": OPTIONAL_VISUAL_BUILD_COUNT - _optional_visual_instantiated_count,
		"elapsed_msec": elapsed_msec,
		"build_timings_msec": _optional_visual_build_timings.duplicate(true),
	}


var _last_collection_frame_usec: int = 0
var _collection_time_scale: float = 1.0


## The egg is already laid in the authoritative simulation; this only keeps
## its visible trip to grading and the basket in step with accelerated work.
## A paused clock still lets an egg already in flight finish its handoff.
func set_collection_time_scale(multiplier: float) -> void:
	_collection_time_scale = clampf(multiplier, 1.0, 10.0)


func collection_time_scale() -> float:
	return _collection_time_scale


func _process(delta: float) -> void:
	var collection_delta := delta
	var now_usec := Time.get_ticks_usec()
	if OS.has_feature("web") and _last_collection_frame_usec > 0:
		collection_delta = SimulationClock.active_frame_seconds(delta, float(now_usec - _last_collection_frame_usec) / 1000000.0)
	_last_collection_frame_usec = now_usec
	_phase += delta
	_process_grading_receipt(delta)
	_process_sorter_stamp_animations(delta)
	_process_settled_egg_animations(delta)
	_process_clutch_recoil_animations(delta)
	_process_routed_egg_animations(collection_delta * _collection_time_scale)
	if _perch_screen_material != null:
		var energy := (1.18 if _overtime_active else 0.78) + sin(_phase * 2.1) * 0.08
		_perch_screen_material.emission_energy_multiplier = energy
	for egg_index in range(_animated_eggs.size() - 1, -1, -1):
		var egg := _animated_eggs[egg_index]
		if is_instance_valid(egg):
			var quality := _normalized_quality(StringName(egg.get_meta("clutch_quality", &"sound")))
			egg.rotation.y += delta * (4.2 if quality == &"golden" else 2.6)
			if quality == &"cracked":
				var wobble_origin := float(egg.get_meta("handoff_wobble_origin", 0.0))
				egg.rotation.z = wobble_origin + sin(_phase * 11.5 + egg.get_instance_id() * 0.013) * 0.13
		else:
			_animated_eggs.remove_at(egg_index)
	if _rail_glow_material != null:
		_rail_glow_material.emission_energy_multiplier = (
			RAIL_IDLE_ENERGY
			if _animated_eggs.is_empty() else
			RAIL_TRANSIT_ENERGY + sin(_phase * 5.4) * RAIL_TRANSIT_AMPLITUDE
		)
	_update_egg_handoff_trails(delta)


## Safe to call either before or after add_child(). A second call rebuilds the
## visual module with the new layout. Positions are in this node's local space.
func configure(
	desk_positions: Array[Vector3],
	intake_position: Vector3 = DEFAULT_INTAKE_POSITION,
	presentation_position: Vector3 = DEFAULT_PRESENTATION_POSITION
) -> void:
	_desk_positions = desk_positions.duplicate() if not desk_positions.is_empty() else DEFAULT_DESK_POSITIONS.duplicate()
	_intake_position = intake_position
	_presentation_position = presentation_position
	_configured = true
	if is_inside_tree():
		_clear_built_roots()
		_build_all()


## Presentation-only commissioning state for the internal office. The complete
## archive and satire remain authored and testable; this only determines when
## their mature dressing participates in the live scene.
func set_office_physical_presentation(capacity: int, dormant_west_context: bool = false) -> void:
	_office_physical_capacity = clampi(capacity, 0, 6)
	_dormant_west_context = dormant_west_context and _office_physical_capacity < 6
	_apply_office_physical_presentation_state()


func set_commendations_snapshot(snapshot: Dictionary) -> void:
	_commendations_visual_snapshot = snapshot.duplicate(true)
	var earned_count := clampi(int(snapshot.get("earned_count", 0)), 0, _career_trophy_slots.size())
	for slot_index in _career_trophy_slots.size():
		var slot := _career_trophy_slots[slot_index]
		if slot == null or not is_instance_valid(slot):
			continue
		var earned := slot_index < earned_count
		slot.material_override = _material(
			Color("e0b34f") if earned else Color("465055"),
			0.26 if earned else 0.82,
			0.38 if earned else 0.04,
		)
		slot.set_meta("commendation_earned", earned)
	if _career_trophy_label != null and is_instance_valid(_career_trophy_label):
		var identity := snapshot.get("management_identity", {}) as Dictionary
		var identity_title := String(identity.get("title", "CAREER FILE"))
		var identity_id := StringName(identity.get("id", &"unfiled"))
		var identity_color := Color("e5dcc3")
		match identity_id:
			&"shared_scoop":
				identity_color = Color("8ed3b1")
			&"individual_merit":
				identity_color = Color("e0b34f")
			&"management_innovation":
				identity_color = Color("ef9a76")
			&"split_ledger":
				identity_color = Color("91c5df")
		_career_trophy_label.text = "%s  /  %d OF %d" % [
			identity_title,
			earned_count,
			maxi(_career_trophy_slots.size(), int(snapshot.get("total_count", 12))),
		]
		_career_trophy_label.modulate = identity_color
		if not _named_hen_recognition.is_empty():
			_career_trophy_label.text += "\n" + _named_hen_recognition
		_career_trophy_label.set_meta("management_identity", String(identity_id))


func _apply_office_physical_presentation_state() -> void:
	var full_bureau := _office_physical_capacity >= 6
	if bureau_satire_root != null and is_instance_valid(bureau_satire_root):
		bureau_satire_root.visible = full_bureau
	if _archive_story_content != null and is_instance_valid(_archive_story_content):
		_archive_story_content.visible = full_bureau
	if _intake_story_content != null and is_instance_valid(_intake_story_content):
		_intake_story_content.visible = true
	if _records_zone != null and is_instance_valid(_records_zone):
		_records_zone.visible = full_bureau
	if _west_perch_04_zone != null and is_instance_valid(_west_perch_04_zone):
		_west_perch_04_zone.visible = _office_physical_capacity >= 5
	if _west_perch_05_zone != null and is_instance_valid(_west_perch_05_zone):
		_west_perch_05_zone.visible = full_bureau


## Associates simulation worker IDs with desk indices for collection animation.
## apply_snapshot() also establishes this mapping automatically.
func bind_worker_to_desk(worker_id: int, desk_index: int) -> void:
	if desk_index >= 0 and desk_index < _desk_positions.size():
		_worker_to_desk[worker_id] = desk_index


## Updates the live clutch/KPI staging on every simulation snapshot. Strategic
## facility rooms are coalesced to four refreshes per second because they rebuild
## signs and physical evidence from projections that change far less frequently.
func apply_snapshot(snapshot: Dictionary, refresh_campus_presentation: bool = true, cost_probe = null) -> void:
	if snapshot.is_empty():
		return
	var profiling: bool = cost_probe != null and cost_probe.enabled
	var started := Time.get_ticks_usec() if profiling else 0
	var previous_snapshot := _last_snapshot
	_last_snapshot = snapshot
	var workers: Array = snapshot.get("workers", []) as Array
	var recognition := ""
	var best_milestone := 0
	for worker_variant in workers:
		var worker := worker_variant as Dictionary
		var worker_id := int(worker.get("id", -1))
		bind_worker_to_desk(worker_id, int(worker.get("desk_index", -1)))
		if worker_id >= 0:
			_worker_names[worker_id] = String(worker.get("name", "HEN %d" % (worker_id + 1)))
			var milestone := 0
			for threshold in [10, 25, 50, 100]:
				if int(worker.get("eggs_laid", 0)) >= threshold:
					milestone = threshold
			if milestone > best_milestone:
				best_milestone = milestone
				recognition = "%s · %d EGGS" % [_worker_names[worker_id].to_upper(), milestone]
	if recognition != _named_hen_recognition:
		_named_hen_recognition = recognition
		set_commendations_snapshot(_commendations_visual_snapshot)
	if profiling:
		cost_probe.finish(&"story_workers", started)
		started = Time.get_ticks_usec()
	_reconcile_clutch_from_snapshot(snapshot)
	if profiling:
		cost_probe.finish(&"story_clutch", started)
		started = Time.get_ticks_usec()
	var now_msec := Time.get_ticks_msec()
	var facility_visual_fingerprint := _facility_visual_state_fingerprint_for(snapshot)
	var facility_visuals_due: bool = (
		previous_snapshot.is_empty()
		or now_msec >= _next_facility_visual_refresh_msec
		or facility_visual_fingerprint != _facility_visual_state_fingerprint
		or int(previous_snapshot.get("day", -1)) != int(snapshot.get("day", -1))
		or int(previous_snapshot.get("shift_phase", -1)) != int(snapshot.get("shift_phase", -1))
		or previous_snapshot.get("owned_facilities", {}) != snapshot.get("owned_facilities", {})
	)
	if facility_visuals_due:
		_next_facility_visual_refresh_msec = now_msec + FACILITY_VISUAL_REFRESH_MSEC
		_facility_visual_refresh_count += 1
		_facility_visual_state_fingerprint = facility_visual_fingerprint
		if shell_quality_lab_visual != null:
			shell_quality_lab_visual.call("apply_snapshot", snapshot)
		if packing_annex_visual != null:
			packing_annex_visual.call("apply_snapshot", snapshot)
		if records_annex_visual != null:
			records_annex_visual.call("apply_snapshot", snapshot)
		if farm_mutual_service_coop_visual != null:
			farm_mutual_service_coop_visual.call("apply_snapshot", snapshot)
		if farm_mutual_negotiation_room_visual != null:
			farm_mutual_negotiation_room_visual.call("apply_snapshot", snapshot)
		if farm_mutual_contract_board_visual != null:
			farm_mutual_contract_board_visual.call("apply_snapshot", snapshot)
		if wellness_nest_visual != null:
			wellness_nest_visual.call("apply_snapshot", snapshot)
		if training_roost_visual != null:
			training_roost_visual.call("apply_snapshot", snapshot)
		if farmer_relations_gallery_visual != null:
			farmer_relations_gallery_visual.call("apply_snapshot", snapshot)
		if rooster_operations_office_visual != null:
			rooster_operations_office_visual.call("apply_snapshot", snapshot)
		if it_coop_visual != null:
			it_coop_visual.call("apply_snapshot", snapshot)
		if flock_relations_office_visual != null:
			flock_relations_office_visual.call("apply_snapshot", snapshot)
		if feed_procurement_coop_visual != null:
			feed_procurement_coop_visual.call("apply_snapshot", snapshot)
		if farmgate_dispatch_depot_visual != null:
			farmgate_dispatch_depot_visual.call("apply_snapshot", snapshot)
		if campus_expansion_visual != null:
			campus_expansion_visual.call("apply_snapshot", snapshot)
		if campus_portfolio_visual != null:
			campus_portfolio_visual.call("apply_snapshot", snapshot)
	if profiling:
		cost_probe.finish(&"story_facilities", started)
		started = Time.get_ticks_usec()
	# Child visuals retain their complete locked/survey/owned projections. The
	# presentation layer gates only their parent roots after those projections
	# update, so revealing a site later never requires rebuilding or save data.
	if refresh_campus_presentation:
		_refresh_campus_presentation_source(snapshot)
	var queue_changed: bool = (
		previous_snapshot.is_empty()
		or previous_snapshot.get("claim_queue_counts", {})
			!= snapshot.get("claim_queue_counts", {})
	)
	var live_signage_due: bool = (
		previous_snapshot.is_empty()
		or now_msec >= _next_live_signage_refresh_msec
		or queue_changed
		or previous_snapshot.get("case_docket", {}) != snapshot.get("case_docket", {})
		or int(previous_snapshot.get("day", -1)) != int(snapshot.get("day", -1))
		or int(previous_snapshot.get("shift_phase", -1))
			!= int(snapshot.get("shift_phase", -1))
		or int(previous_snapshot.get("eggs_today", -1))
			!= int(snapshot.get("eggs_today", -1))
		or int(previous_snapshot.get("eggs_total", -1))
			!= int(snapshot.get("eggs_total", -1))
		or int(previous_snapshot.get("claims_processed", -1))
			!= int(snapshot.get("claims_processed", -1))
	)
	if live_signage_due:
		_next_live_signage_refresh_msec = now_msec + LIVE_SIGNAGE_REFRESH_MSEC
		_apply_scenario_identity(snapshot)
	if live_signage_due and _metrics_label != null:
		var lane_counts := snapshot.get("claim_queue_counts", {}) as Dictionary
		_metrics_label.text = "YIELD  %03d / %03d\nN %02d   P %02d   A %02d\n%s  ·  LIVE" % [
			int(snapshot.get("eggs_today", 0)),
			int(snapshot.get("quota_target", 0)),
			int(lane_counts.get(&"nest_damage", 0)),
			int(lane_counts.get(&"predator_loss", 0)),
			int(lane_counts.get(&"appeals", 0)),
			String(snapshot.get("time_label", "9:00 AM")),
		]
		EnvironmentalSignageScript.refit_label(_metrics_label)
	if live_signage_due and _intake_status_label != null:
		_intake_status_label.text = "RECEIVED  %04d\nCREDITED  %04d" % [
			int(snapshot.get("eggs_total", 0)),
			int(snapshot.get("claims_processed", 0)),
		]
		EnvironmentalSignageScript.refit_label(_intake_status_label)
	if live_signage_due and _claim_closure_label != null:
		var queue_counts := snapshot.get("claim_queue_counts", {}) as Dictionary
		var open_claims := (
			int(queue_counts.get(&"nest_damage", queue_counts.get("nest_damage", 0)))
			+ int(queue_counts.get(&"predator_loss", queue_counts.get("predator_loss", 0)))
			+ int(queue_counts.get(&"appeals", queue_counts.get("appeals", 0)))
		)
		_claim_closure_label.text = "FILE CLOSURE\nCLOSED %03d  /  OPEN %02d" % [
			int(snapshot.get("eggs_today", 0)),
			open_claims,
		]
		EnvironmentalSignageScript.refit_label(_claim_closure_label)
	set_overtime(bool(snapshot.get("overtime_enabled", false)))
	if profiling:
		cost_probe.finish(&"story_signage", started)


## Static rooms may skip repeated clock-only snapshots, but authoritative
## transactions and exception counts must repaint immediately even when they
## occur inside the 250 ms presentation window. Keep this projection limited to
## fields consumed by facility visuals so worker progress does not defeat the
## coalescing budget.
func _facility_visual_state_fingerprint_for(snapshot: Dictionary) -> int:
	var facility_states: Array = []
	for facility_value: Variant in snapshot.get("facility_catalog", []):
		if facility_value is not Dictionary:
			continue
		var facility := facility_value as Dictionary
		facility_states.append([
			String(facility.get("id", "")),
			int(facility.get("current_level", facility.get("level", 0))),
			bool(facility.get("unlocked", facility.get("available", false))),
			bool(facility.get("can_purchase", false)),
			bool(facility.get("maxed", false)),
		])
	return hash([
		snapshot.get("owned_facilities", {}),
		facility_states,
		snapshot.get("facility_effects", {}),
		snapshot.get("campaign_unlocks", {}),
		int(snapshot.get("packing_carton_progress", 0)),
		int(snapshot.get("packing_cartons_total", 0)),
		snapshot.get("packing_annex", {}),
		snapshot.get("packing_contract", {}),
		int(snapshot.get("claims_outstanding", snapshot.get("claims_waiting", 0))),
		snapshot.get("claim_queue_counts", {}),
		int(snapshot.get("queued_overdue_claims", 0)),
		int(snapshot.get("intake_rejections_today", 0)),
		snapshot.get("contract_board", snapshot.get("farm_mutual_contract_board", {})),
		snapshot.get("feed_procurement", {}),
		snapshot.get("flock_relations", {}),
		snapshot.get("farmer_relations_gallery", {}),
		snapshot.get("farmgate_dispatch", {}),
		snapshot.get("campus_expansion", {}),
		snapshot.get("campus_portfolio", {}),
	])


## Applies a presentation-only campus reveal derived from the authoritative
## simulation snapshot. `presentation_state` may contain:
## - `offered_ids`: opportunities the current UI has explicitly surfaced;
## - `teaser_id`: one explicit hidden opportunity to preview; or
## - `show_next_teaser` plus `teaser_window_days` (defaults to one day).
##
## The result is intentionally ephemeral. It is safe for old saves because
## owned/offered/pinned state is reconstructed from their current snapshot.
func apply_campus_presentation(
		snapshot: Dictionary,
		presentation_state: Dictionary = {},
) -> Dictionary:
	update_campus_presentation(snapshot, presentation_state)
	return campus_presentation_snapshot()


## The live scene needs the update, not a copied graph for a discarded return.
## Public readers above retain their isolated snapshot ownership.
func update_campus_presentation(snapshot: Dictionary, presentation_state: Dictionary = {}) -> void:
	var options_changed := presentation_state != _last_campus_presentation_options
	if options_changed:
		_last_campus_presentation_options = presentation_state.duplicate(true)
	_refresh_campus_presentation_source(snapshot, options_changed)
	if _lazy_hidden_optional_visuals and _ensure_required_optional_visuals(snapshot):
		# Re-run the presentation pass after the required roots exist so the same
		# transaction that reveals an opportunity also mounts its finished art.
		_rebuild_campus_presentation()


func _refresh_campus_presentation_source(snapshot: Dictionary, options_changed: bool = false) -> void:
	# The Office's periodic refresh is a freshness check, not a reason to rebuild
	# unchanged reveal states and room roots. Compare every consumed input rather
	# than a hash or a timer so purchases, pins, and new offers remain immediate.
	var source := _campus_presentation_source(snapshot)
	if not options_changed and not _campus_presentation.is_empty() and source == _last_campus_presentation_source:
		return
	_last_campus_presentation_source = source.duplicate(true)
	_rebuild_campus_presentation()


## Stable read model for UI, camera, and tests. `entries_by_id` includes hidden
## entries so callers can distinguish an undiscovered site from missing data.
func campus_presentation_snapshot() -> Dictionary:
	return _campus_presentation.duplicate(true)


func campus_presentation_state(presentation_id: StringName) -> StringName:
	var entries := _campus_presentation.get("entries_by_id", {}) as Dictionary
	var entry := entries.get(presentation_id, entries.get(String(presentation_id), {})) as Dictionary
	return StringName(String(entry.get("state", CAMPUS_PRESENTATION_HIDDEN)))


## World-local X/Z footprints for only the roots that are currently presented.
## Office can merge these into its compact base bounds without knowing facility
## implementation classes or accidentally framing undiscovered parcels.
func visible_campus_footprints() -> Array[Rect2]:
	var result: Array[Rect2] = []
	for footprint: Rect2 in _visible_campus_footprints:
		result.append(footprint)
	return result


func visible_campus_bounds() -> Rect2:
	return _visible_campus_bounds


func visible_campus_camera_aabb(
		minimum_y: float = -0.20,
		maximum_y: float = 4.50,
) -> AABB:
	if _visible_campus_bounds.size.x <= 0.0 or _visible_campus_bounds.size.y <= 0.0:
		return AABB()
	return AABB(
		Vector3(_visible_campus_bounds.position.x, minimum_y, _visible_campus_bounds.position.y),
		Vector3(
			_visible_campus_bounds.size.x,
			maxf(0.0, maximum_y - minimum_y),
			_visible_campus_bounds.size.y,
		),
	)


func set_overtime(active: bool) -> void:
	_overtime_active = active
	var glow_color := Color("d05548") if active else Color("d1a94f")
	var glow_energy := 0.90 if active else 0.42
	for glow in _zone_glows:
		if is_instance_valid(glow):
			glow.material_override = _emissive_material(glow_color, glow_energy)


## Returns a route beginning at the supplied real egg socket. This makes it
## straightforward for Office to animate the egg it already spawned, rather
## than generating an egg at an unattended desk.
func collection_route_global(worker_id: int, egg_origin_global: Vector3) -> PackedVector3Array:
	var desk_index := _desk_index_for_worker(worker_id)
	if desk_index < 0 or desk_index >= _pickup_points.size():
		return PackedVector3Array([egg_origin_global, to_global(_presentation_position + Vector3.UP * 1.25)])
	var pickup := _pickup_points[desk_index]
	var lift := Vector3(pickup.x, COLLECTION_RAIL_HEIGHT, pickup.z)
	var manifold := Vector3(SIDE_MANIFOLD_X, COLLECTION_RAIL_HEIGHT, pickup.z)
	var sorter := _sorting_gate_center()
	sorter.y = COLLECTION_RAIL_HEIGHT
	var basket := _presentation_position + Vector3.UP * 1.25
	return PackedVector3Array([
		egg_origin_global,
		to_global(pickup),
		to_global(lift),
		to_global(manifold),
		to_global(sorter),
		to_global(basket),
	])


## Animates an existing, already-authorized egg along the visible collection
## system. The origin remains the hen's egg socket, preserving the seated-only
## production rule. Returns false when the node is invalid.
func animate_egg_collection(
	egg: Node3D,
	worker_id: int,
	quality: StringName,
	free_on_finish: bool = true,
	value_cents: int = 0,
	streak_bonus_cents: int = 0
) -> bool:
	if egg == null or not is_instance_valid(egg) or not is_inside_tree():
		return false
	var route := collection_route_global(worker_id, egg.global_position)
	egg.set_meta("clutch_quality", _normalized_quality(quality))
	# The physical route may outlive a review modal. Retain the launch day's
	# identity so a late arrival cannot populate the next shift's cleared basket.
	egg.set_meta("clutch_day", _displayed_clutch_day)
	_begin_egg_handoff_feedback(egg, quality)
	_animated_eggs.append(egg)
	var has_sorter_waypoint := route.size() > SORTER_ROUTE_INDEX
	var travel_end := SORTER_ROUTE_INDEX + 1 if has_sorter_waypoint else route.size()
	var routed := RoutedEggAnimation.new()
	routed.egg = egg
	routed.egg_instance_id = egg.get_instance_id()
	routed.worker_id = worker_id
	routed.quality = quality
	routed.free_on_finish = free_on_finish
	routed.value_cents = value_cents
	routed.streak_bonus_cents = streak_bonus_cents
	routed.route = route
	routed.rest_scale = egg.scale
	routed.travel_end = travel_end
	routed.start_position = egg.global_position
	routed.target_position = route[1]
	routed.duration = 0.22
	_routed_egg_animations.append(routed)
	return true


func _process_routed_egg_animations(delta: float) -> void:
	for animation_index in range(_routed_egg_animations.size() - 1, -1, -1):
		var animation := _routed_egg_animations[animation_index]
		if animation == null or animation.egg == null or not is_instance_valid(animation.egg):
			if animation != null:
				_release_handoff_trail(animation.egg_instance_id)
			_routed_egg_animations.remove_at(animation_index)
			continue
		if _advance_routed_egg_animation(animation, delta):
			_routed_egg_animations.remove_at(animation_index)


func _advance_routed_egg_animation(animation: RoutedEggAnimation, delta: float) -> bool:
	var remaining := maxf(0.0, delta)
	# A large frame may cross several short phases. Consume its remainder so the
	# economy callback does not slow down when the renderer briefly stutters.
	for _transition_index in 12:
		var step := minf(remaining, maxf(0.0, animation.duration - animation.elapsed))
		animation.elapsed += step
		remaining -= step
		var progress := clampf(animation.elapsed / maxf(animation.duration, 0.0001), 0.0, 1.0)
		_apply_routed_egg_phase(animation, progress)
		if animation.elapsed + 0.00001 < animation.duration:
			return false
		if _complete_routed_egg_phase(animation):
			return true
		if remaining <= 0.00001:
			return false
	return false


func _apply_routed_egg_phase(animation: RoutedEggAnimation, progress: float) -> void:
	var egg := animation.egg
	match animation.phase:
		RoutedEggPhase.TRAVEL, RoutedEggPhase.MANIFOLD, RoutedEggPhase.DROP, RoutedEggPhase.BASKET:
			egg.global_position = animation.start_position.lerp(
				animation.target_position, _ease_quad_in_out(progress)
			)
		RoutedEggPhase.SQUASH, RoutedEggPhase.UNSQUASH:
			egg.scale = animation.start_scale.lerp(
				animation.target_scale, _ease_back_out(progress)
			)


func _complete_routed_egg_phase(animation: RoutedEggAnimation) -> bool:
	var egg := animation.egg
	match animation.phase:
		RoutedEggPhase.TRAVEL:
			if animation.route_index == SORTER_ROUTE_INDEX:
				_on_egg_graded(
					egg,
					animation.worker_id,
					animation.quality,
					animation.value_cents,
					animation.streak_bonus_cents
				)
				_begin_routed_scale_phase(
					animation,
					RoutedEggPhase.SQUASH,
					animation.rest_scale * Vector3(1.12, 0.78, 1.12),
					0.08
				)
			elif animation.route_index + 1 < animation.travel_end:
				animation.route_index += 1
				_begin_routed_position_phase(
					animation,
					RoutedEggPhase.TRAVEL,
					animation.route[animation.route_index],
					0.22 if animation.route_index <= 2 else 0.34
				)
			else:
				_finish_routed_egg_animation(animation)
				return true
		RoutedEggPhase.SQUASH:
			animation.phase = RoutedEggPhase.HOLD
			animation.elapsed = 0.0
			animation.duration = 0.15
		RoutedEggPhase.HOLD:
			_begin_routed_scale_phase(
				animation, RoutedEggPhase.UNSQUASH, animation.rest_scale, 0.10
			)
		RoutedEggPhase.UNSQUASH:
			# The public route remains six stable semantic points for compatibility.
			# These internal points follow the manifold and drop tube into the basket.
			_begin_routed_position_phase(
				animation,
				RoutedEggPhase.MANIFOLD,
				to_global(Vector3(
					SIDE_MANIFOLD_X, COLLECTION_RAIL_HEIGHT, _presentation_position.z
				)),
				0.28
			)
		RoutedEggPhase.MANIFOLD:
			_begin_routed_position_phase(
				animation,
				RoutedEggPhase.DROP,
				to_global(Vector3(SIDE_MANIFOLD_X, 1.26, _presentation_position.z)),
				0.24
			)
		RoutedEggPhase.DROP:
			_begin_routed_position_phase(
				animation,
				RoutedEggPhase.BASKET,
				animation.route[animation.route.size() - 1],
				0.28
			)
		RoutedEggPhase.BASKET:
			_finish_routed_egg_animation(animation)
			return true
	return false


func _begin_routed_position_phase(
	animation: RoutedEggAnimation,
	phase: RoutedEggPhase,
	target: Vector3,
	duration: float
) -> void:
	animation.phase = phase
	animation.elapsed = 0.0
	animation.duration = duration
	animation.start_position = animation.egg.global_position
	animation.target_position = target


func _begin_routed_scale_phase(
	animation: RoutedEggAnimation,
	phase: RoutedEggPhase,
	target: Vector3,
	duration: float
) -> void:
	animation.phase = phase
	animation.elapsed = 0.0
	animation.duration = duration
	animation.start_scale = animation.egg.scale
	animation.target_scale = target


func _finish_routed_egg_animation(animation: RoutedEggAnimation) -> void:
	_on_egg_arrived(
		animation.egg,
		animation.worker_id,
		animation.quality,
		animation.free_on_finish,
		animation.value_cents,
		animation.streak_bonus_cents
	)


func _ease_quad_in_out(value: float) -> float:
	if value < 0.5:
		return 2.0 * value * value
	return 1.0 - pow(-2.0 * value + 2.0, 2.0) * 0.5


func _ease_quad_out(value: float) -> float:
	return 1.0 - (1.0 - value) * (1.0 - value)


func _ease_back_out(value: float) -> float:
	const OVERSHOOT := 1.70158
	var shifted := value - 1.0
	return 1.0 + (OVERSHOOT + 1.0) * pow(shifted, 3.0) + OVERSHOOT * pow(shifted, 2.0)


func presentation_focus_point_global() -> Vector3:
	return to_global(_presentation_position + Vector3(0.0, 1.25, 0.0))


## Public camera waypoint for authored egg journeys. Keeping this derived from
## the sorter geometry prevents tutorial shots from drifting when the office
## layout is tuned.
func sorting_focus_point_global() -> Vector3:
	return to_global(_sorting_gate_center())


func _on_egg_graded(
	egg: Node3D,
	worker_id: int,
	quality: StringName,
	value_cents: int,
	streak_bonus_cents: int
) -> void:
	if egg == null or not is_instance_valid(egg):
		return
	var normalized_quality := _normalized_quality(quality)
	var safe_value := maxi(0, value_cents)
	var safe_bonus := maxi(0, streak_bonus_cents)
	_play_sorter_stamp_feedback(egg, normalized_quality)
	_pulse_quality_lamp(normalized_quality)
	_enqueue_grading_receipt(normalized_quality, safe_value, safe_bonus, worker_id)
	egg_graded.emit(
		worker_id,
		normalized_quality,
		safe_value,
		safe_bonus,
		egg.global_position
	)


func _on_egg_arrived(
	egg: Node3D,
	worker_id: int,
	quality: StringName,
	free_on_finish: bool,
	value_cents: int,
	streak_bonus_cents: int
) -> void:
	_animated_eggs.erase(egg)
	_end_egg_handoff_feedback(egg)
	var normalized_quality := _normalized_quality(quality)
	var safe_value := maxi(0, value_cents)
	var safe_bonus := maxi(0, streak_bonus_cents)
	# The authoritative collection callback remains synchronous with arrival.
	# The retained egg begins its bounded landing animation before the signal, so
	# Office can continue to release Feed Fund credit at this exact gate.
	var retained := false
	var launch_day := int(egg.get_meta("clutch_day", -1)) if is_instance_valid(egg) else -1
	if free_on_finish and is_instance_valid(egg) and launch_day == _displayed_clutch_day:
		retained = _settle_real_egg(egg, normalized_quality)
	egg_reached_presentation_detailed.emit(
		worker_id, normalized_quality, safe_value, safe_bonus
	)
	egg_reached_presentation.emit(worker_id, normalized_quality)
	if free_on_finish and not retained and is_instance_valid(egg):
		egg.queue_free()


func _normalized_quality(quality: StringName) -> StringName:
	return quality if GRADING_RECEIPT_COLORS.has(quality) else &"sound"


func _begin_egg_handoff_feedback(egg: Node3D, quality: StringName) -> void:
	if egg == null or not is_instance_valid(egg):
		return
	_end_egg_handoff_feedback(egg)
	var normalized := _normalized_quality(quality)
	_apply_egg_quality_visual(egg, normalized, true)
	egg.set_meta("handoff_wobble_origin", egg.rotation.z)

	var trail := EggHandoffTrail.new()
	trail.egg = egg
	trail.quality = normalized
	trail.base_scale = egg.scale
	trail.history.append(egg.global_position)
	trail.phase_offset = fmod(float(egg.get_instance_id()) * 0.173, TAU)
	for echo_index in HANDOFF_ECHOES_PER_EGG:
		var echo := _acquire_handoff_echo(normalized, echo_index)
		if echo == null:
			break
		trail.echoes.append(echo)
	if not trail.echoes.is_empty():
		_egg_handoff_trails[egg.get_instance_id()] = trail


func _end_egg_handoff_feedback(egg: Node3D) -> void:
	if egg == null or not is_instance_valid(egg):
		return
	_release_handoff_trail(egg.get_instance_id())
	egg.remove_meta("handoff_wobble_origin")
	var stamp_ring := egg.find_child("EggSorterStampRing", true, false) as MeshInstance3D
	if stamp_ring != null:
		stamp_ring.visible = false


func _update_egg_handoff_trails(delta: float) -> void:
	for trail_id in _egg_handoff_trails.keys():
		var trail: EggHandoffTrail = _egg_handoff_trails.get(trail_id)
		if trail == null or trail.egg == null or not is_instance_valid(trail.egg):
			_release_handoff_trail(trail_id)
			continue
		trail.sample_elapsed += delta
		while trail.sample_elapsed >= HANDOFF_ECHO_SAMPLE_SECONDS:
			trail.sample_elapsed -= HANDOFF_ECHO_SAMPLE_SECONDS
			var current_position := trail.egg.global_position
			if trail.history.is_empty() or current_position.distance_to(trail.history[0]) >= 0.025:
				trail.history.push_front(current_position)
				if trail.history.size() > HANDOFF_ECHO_HISTORY_SAMPLES:
					trail.history.pop_back()

		for echo_index in trail.echoes.size():
			var echo := trail.echoes[echo_index]
			if echo == null or not is_instance_valid(echo):
				continue
			var history_index := (echo_index + 1) * HANDOFF_ECHO_HISTORY_STRIDE
			if history_index >= trail.history.size():
				echo.visible = false
				continue
			echo.visible = true
			echo.global_position = trail.history[history_index]
			echo.global_rotation = trail.egg.global_rotation
			var falloff := 0.38 - echo_index * 0.075
			var pulse := 1.0 + sin(_phase * 8.0 + trail.phase_offset + echo_index) * 0.06
			echo.scale = trail.base_scale * falloff * pulse


func _acquire_handoff_echo(quality: StringName, echo_index: int) -> MeshInstance3D:
	var echo: MeshInstance3D = null
	for candidate in _egg_handoff_echo_pool:
		if is_instance_valid(candidate) and not bool(candidate.get_meta("handoff_in_use", false)):
			echo = candidate
			break
	if echo == null:
		if _egg_handoff_echo_pool.size() >= MAX_HANDOFF_ECHOES:
			return null
		if egg_collection_root == null or not is_instance_valid(egg_collection_root):
			return null
		echo = MeshInstance3D.new()
		echo.name = "PooledEggHandoffEcho_%02d" % _egg_handoff_echo_pool.size()
		echo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		egg_collection_root.add_child(echo)
		_egg_handoff_echo_pool.append(echo)
	echo.set_meta("handoff_in_use", true)
	echo.mesh = _clutch_egg_mesh
	echo.material_override = _handoff_echo_material(quality, echo_index)
	echo.visible = false
	return echo


func _release_handoff_trail(trail_id: int) -> void:
	var trail: EggHandoffTrail = _egg_handoff_trails.get(trail_id)
	if trail == null:
		return
	for echo in trail.echoes:
		if echo == null or not is_instance_valid(echo):
			continue
		echo.visible = false
		echo.set_meta("handoff_in_use", false)
		echo.position = Vector3.ZERO
		echo.rotation = Vector3.ZERO
		echo.scale = Vector3.ONE
	_egg_handoff_trails.erase(trail_id)


func _clear_egg_handoff_feedback() -> void:
	for trail_id in _egg_handoff_trails.keys():
		_release_handoff_trail(trail_id)
	_egg_handoff_trails.clear()
	for echo in _egg_handoff_echo_pool:
		if is_instance_valid(echo):
			echo.visible = false
			echo.set_meta("handoff_in_use", false)


func _apply_egg_quality_visual(
	egg: Node3D,
	quality: StringName,
	include_transit_cue: bool
) -> void:
	if egg == null or not is_instance_valid(egg):
		return
	if _clutch_egg_mesh == null:
		_clutch_egg_mesh = _build_tapered_egg_mesh()
	var mesh_instance := egg as MeshInstance3D
	if mesh_instance != null:
		mesh_instance.mesh = _clutch_egg_mesh
		mesh_instance.material_override = _egg_quality_material(quality)
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	var normalized := _normalized_quality(quality)
	var existing := egg.get_node_or_null("EggQualityTreatment") as Node3D
	if existing != null and StringName(existing.get_meta("quality", &"")) == normalized:
		var existing_ring := existing.get_node_or_null("EggSorterStampRing") as MeshInstance3D
		if include_transit_cue and existing_ring == null:
			_add_sorter_stamp_ring(existing, normalized)
		elif not include_transit_cue and existing_ring != null:
			existing_ring.visible = false
		return
	if existing != null:
		existing.free()
	var treatment := Node3D.new()
	treatment.name = "EggQualityTreatment"
	treatment.set_meta("quality", normalized)
	egg.add_child(treatment)

	match normalized:
		&"golden":
			_add_golden_egg_treatment(treatment)
		&"cracked":
			_add_cracked_egg_treatment(treatment)
	if include_transit_cue:
		_add_sorter_stamp_ring(treatment, normalized)


func _add_golden_egg_treatment(parent: Node3D) -> void:
	var ridge_mesh := TorusMesh.new()
	ridge_mesh.inner_radius = 0.37
	ridge_mesh.outer_radius = 0.405
	ridge_mesh.rings = 20
	ridge_mesh.ring_segments = 8
	var ridge := MeshInstance3D.new()
	ridge.name = "EggGoldenCrownRidge"
	ridge.mesh = ridge_mesh
	ridge.position.y = 0.15
	ridge.material_override = _emissive_material(Color("ffe08a"), 0.55)
	ridge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ridge)

	for arm_index in 2:
		var glint := _add_box(
			parent,
			"EggGoldenGlint_%d" % arm_index,
			Vector3(0.25, 0.025, 0.018),
			Vector3(0.0, 0.24, 0.43),
			Color("fff1af"),
			0.24,
			0.45
		)
		glint.rotation_degrees.z = arm_index * 90.0
		glint.material_override = _emissive_material(Color("fff1af"), 0.78)
		glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_cracked_egg_treatment(parent: Node3D) -> void:
	var points: Array[Vector2] = [
		Vector2(-0.19, 0.18),
		Vector2(-0.05, 0.08),
		Vector2(-0.13, -0.02),
		Vector2(0.04, -0.10),
		Vector2(0.17, -0.04),
	]
	for face_sign in [-1.0, 1.0]:
		for segment_index in points.size() - 1:
			var start := points[segment_index]
			var finish := points[segment_index + 1]
			var delta := finish - start
			var segment := _add_box(
				parent,
				"EggCrack_%s_%d" % ["Front" if face_sign > 0.0 else "Back", segment_index],
				Vector3(delta.length(), 0.026, 0.020),
				Vector3((start.x + finish.x) * 0.5, (start.y + finish.y) * 0.5, face_sign * 0.455),
				Color("4f3430"),
				0.98
			)
			segment.rotation.z = atan2(delta.y, delta.x)
			segment.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_sorter_stamp_ring(parent: Node3D, quality: StringName) -> void:
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.45
	ring_mesh.outer_radius = 0.50
	ring_mesh.rings = 24
	ring_mesh.ring_segments = 8
	var ring := MeshInstance3D.new()
	ring.name = "EggSorterStampRing"
	ring.mesh = ring_mesh
	ring.visible = false
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.material_override = _make_handoff_ring_material(quality)
	parent.add_child(ring)


func _play_sorter_stamp_feedback(egg: Node3D, quality: StringName) -> void:
	if egg == null or not is_instance_valid(egg):
		return
	var ring := egg.find_child("EggSorterStampRing", true, false) as MeshInstance3D
	if ring == null:
		return
	var material := ring.material_override as StandardMaterial3D
	if material == null:
		return
	ring.visible = true
	ring.scale = Vector3.ONE * 0.50
	var ring_color := _egg_quality_color(quality)
	ring_color.a = 0.70
	material.albedo_color = ring_color
	for animation in _sorter_stamp_animations:
		if animation.ring == ring:
			animation.material = material
			animation.elapsed = 0.0
			return
	var animation := SorterStampAnimation.new()
	animation.ring = ring
	animation.material = material
	_sorter_stamp_animations.append(animation)


func _process_sorter_stamp_animations(delta: float) -> void:
	for animation_index in range(_sorter_stamp_animations.size() - 1, -1, -1):
		var animation := _sorter_stamp_animations[animation_index]
		if (
			animation == null
			or animation.ring == null
			or not is_instance_valid(animation.ring)
			or animation.material == null
		):
			_sorter_stamp_animations.remove_at(animation_index)
			continue
		animation.elapsed += maxf(0.0, delta)
		var progress := clampf(animation.elapsed / 0.28, 0.0, 1.0)
		animation.ring.scale = Vector3.ONE * lerpf(0.50, 1.30, _ease_back_out(progress))
		var color := animation.material.albedo_color
		color.a = lerpf(0.70, 0.0, progress * progress)
		animation.material.albedo_color = color
		if progress >= 1.0:
			animation.ring.visible = false
			_sorter_stamp_animations.remove_at(animation_index)


func _handoff_echo_material(quality: StringName, echo_index: int) -> StandardMaterial3D:
	var normalized := _normalized_quality(quality)
	var key := "egg_handoff_echo_%s_%d" % [String(normalized), echo_index]
	if _material_cache.has(key):
		return _material_cache[key]
	var color := _egg_quality_color(normalized)
	color.a = [0.30, 0.20, 0.12][clampi(echo_index, 0, 2)]
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = Color(color.r, color.g, color.b)
	material.emission_energy_multiplier = 0.52
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material_cache[key] = material
	return material


func _make_handoff_ring_material(quality: StringName) -> StandardMaterial3D:
	var color := _egg_quality_color(quality)
	color.a = 0.86
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = Color(color.r, color.g, color.b)
	material.emission_energy_multiplier = 0.78
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.resource_local_to_scene = true
	return material


func _egg_quality_color(quality: StringName) -> Color:
	return SemanticColorPaletteScript.egg_color(_normalized_quality(quality), _color_vision_mode)


func _egg_quality_material(quality: StringName) -> StandardMaterial3D:
	var normalized := _normalized_quality(quality)
	var key := "egg_quality_%s_%s" % [String(normalized), String(_color_vision_mode)]
	if _material_cache.has(key):
		return _material_cache[key]
	var material := StandardMaterial3D.new()
	var body_color := SemanticColorPaletteScript.egg_color(normalized, _color_vision_mode)
	match normalized:
		&"golden":
			material.albedo_color = body_color
			material.roughness = 0.20
			material.metallic = 0.72
			material.emission_enabled = true
			material.emission = body_color
			material.emission_energy_multiplier = 0.20
		&"cracked":
			material.albedo_color = body_color
			material.roughness = 0.96
		_:
			material.albedo_color = body_color
			material.roughness = 0.78
	_material_cache[key] = material
	return material


func _build_tapered_egg_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring_count := 12
	var segment_count := 18
	var bottom := Vector3(0.0, -0.5, 0.0)
	var top := Vector3(0.0, 0.5, 0.0)
	var first_ring_ratio := 1.0 / float(ring_count)
	var last_ring_ratio := float(ring_count - 1) / float(ring_count)
	for segment_index in segment_count:
		var angle0 := TAU * float(segment_index) / float(segment_count)
		var angle1 := TAU * float(segment_index + 1) / float(segment_count)
		var first0 := _egg_surface_point(first_ring_ratio, angle0)
		var first1 := _egg_surface_point(first_ring_ratio, angle1)
		for point in [bottom, first0, first1]:
			surface.add_vertex(point)

	for ring_index in range(1, ring_count - 1):
		var v0 := float(ring_index) / float(ring_count)
		var v1 := float(ring_index + 1) / float(ring_count)
		for segment_index in segment_count:
			var angle0 := TAU * float(segment_index) / float(segment_count)
			var angle1 := TAU * float(segment_index + 1) / float(segment_count)
			var p00 := _egg_surface_point(v0, angle0)
			var p01 := _egg_surface_point(v0, angle1)
			var p10 := _egg_surface_point(v1, angle0)
			var p11 := _egg_surface_point(v1, angle1)
			for point in [p00, p10, p11, p00, p11, p01]:
				surface.add_vertex(point)

	for segment_index in segment_count:
		var angle0 := TAU * float(segment_index) / float(segment_count)
		var angle1 := TAU * float(segment_index + 1) / float(segment_count)
		var last0 := _egg_surface_point(last_ring_ratio, angle0)
		var last1 := _egg_surface_point(last_ring_ratio, angle1)
		for point in [last0, top, last1]:
			surface.add_vertex(point)
	surface.generate_normals()
	surface.index()
	return surface.commit()


func _egg_surface_point(vertical_ratio: float, angle: float) -> Vector3:
	var y := lerpf(-0.5, 0.5, vertical_ratio)
	var roundness := pow(maxf(0.0, sin(PI * vertical_ratio)), 0.78)
	var lower_bulge := 1.08 - vertical_ratio * 0.23
	var radius := 0.5 * roundness * lower_bulge
	return Vector3(cos(angle) * radius, y, sin(angle) * radius)


## Number of real, retained eggs currently occupying the physical clutch.
## Exposed for focused presentation tests and accessibility telemetry.
func visible_clutch_count() -> int:
	_cleanup_invalid_settled_eggs()
	return _settled_clutch_eggs.size()


func visible_clutch_quality_count(quality: StringName) -> int:
	_cleanup_invalid_settled_eggs()
	var normalized := _normalized_quality(quality)
	var count := 0
	for egg in _settled_clutch_eggs:
		if StringName(egg.get_meta("clutch_quality", &"sound")) == normalized:
			count += 1
	return count


func clutch_surplus_count() -> int:
	return maxi(0, _desired_clutch_total() - MAX_VISIBLE_CLUTCH_EGGS)


func _reconcile_clutch_from_snapshot(snapshot: Dictionary) -> void:
	if _clutch_slots.is_empty():
		return
	var source := _authoritative_clutch_source(snapshot)
	var display_day := int(source.get("day", int(snapshot.get("day", 1))))
	if display_day != _displayed_clutch_day:
		_clear_settled_clutch()
		_displayed_clutch_day = display_day

	_desired_clutch_counts = {
		&"sound": maxi(0, int(source.get("sound", 0))),
		&"golden": maxi(0, int(source.get("golden", 0))),
		&"cracked": maxi(0, int(source.get("cracked", 0))),
	}
	var pending_counts := _animated_quality_counts()
	var target_counts := _target_settled_counts(_desired_clutch_counts, pending_counts)
	_reconcile_settled_counts(target_counts)
	_update_surplus_marker(clutch_surplus_count())


func _authoritative_clutch_source(snapshot: Dictionary) -> Dictionary:
	var current_day := maxi(1, int(snapshot.get("day", 1)))
	var eggs := maxi(0, int(snapshot.get("eggs_today", 0)))
	var cracked := clampi(int(snapshot.get("cracked_today", 0)), 0, eggs)
	var golden := clampi(int(snapshot.get("golden_today", 0)), 0, eggs - cracked)
	var phase := int(snapshot.get("shift_phase", -1))

	# DepartmentSimulation advances its calendar before opening REVIEW. The last
	# pecking order is therefore the authoritative completed clutch during review
	# and lets a reloaded save reconstruct the basket instead of displaying zero.
	if phase == REVIEW_SHIFT_PHASE and eggs == 0:
		var review_day := maxi(0, int(snapshot.get("last_pecking_order_day", 0)))
		var review_order: Array = snapshot.get("last_pecking_order", []) as Array
		if review_day > 0 and not review_order.is_empty():
			eggs = 0
			cracked = 0
			golden = 0
			for row_value in review_order:
				if row_value is not Dictionary:
					continue
				var row := row_value as Dictionary
				eggs += maxi(0, int(row.get("eggs", 0)))
				cracked += maxi(0, int(row.get("cracked", 0)))
				golden += maxi(0, int(row.get("golden", 0)))
			cracked = mini(cracked, eggs)
			golden = mini(golden, maxi(0, eggs - cracked))
			current_day = review_day

	return {
		"day": current_day,
		"sound": maxi(0, eggs - cracked - golden),
		"golden": golden,
		"cracked": cracked,
	}


func _animated_quality_counts() -> Dictionary:
	var counts := {&"sound": 0, &"golden": 0, &"cracked": 0}
	for egg_index in range(_animated_eggs.size() - 1, -1, -1):
		var egg := _animated_eggs[egg_index]
		if not is_instance_valid(egg):
			_animated_eggs.remove_at(egg_index)
			continue
		var quality := _normalized_quality(StringName(egg.get_meta("clutch_quality", &"sound")))
		counts[quality] = int(counts.get(quality, 0)) + 1
	return counts


func _target_settled_counts(desired: Dictionary, pending: Dictionary) -> Dictionary:
	var pending_total := 0
	for quality in [&"sound", &"golden", &"cracked"]:
		pending_total += maxi(0, int(pending.get(quality, 0)))
	var budget := maxi(0, MAX_VISIBLE_CLUTCH_EGGS - mini(pending_total, MAX_VISIBLE_CLUTCH_EGGS))
	var target := {&"sound": 0, &"golden": 0, &"cracked": 0}
	# Preserve rare outcomes when the physical containers are full. Pending eggs
	# reserve a slot so snapshot reconciliation cannot pre-spawn their duplicate.
	for quality in [&"golden", &"cracked", &"sound"]:
		var available := maxi(0, int(desired.get(quality, 0)) - int(pending.get(quality, 0)))
		var accepted := mini(available, budget)
		target[quality] = accepted
		budget -= accepted
	return target


func _reconcile_settled_counts(target: Dictionary) -> void:
	_cleanup_invalid_settled_eggs()
	var current := _settled_quality_counts()
	for quality in [&"sound", &"cracked", &"golden"]:
		var excess := maxi(0, int(current.get(quality, 0)) - int(target.get(quality, 0)))
		_remove_settled_quality(quality, excess)
	current = _settled_quality_counts()
	for quality in [&"sound", &"cracked", &"golden"]:
		var missing := maxi(0, int(target.get(quality, 0)) - int(current.get(quality, 0)))
		for _egg_index in missing:
			_spawn_reconstructed_egg(quality)


func _settled_quality_counts() -> Dictionary:
	var counts := {&"sound": 0, &"golden": 0, &"cracked": 0}
	for egg in _settled_clutch_eggs:
		var quality := _normalized_quality(StringName(egg.get_meta("clutch_quality", &"sound")))
		counts[quality] = int(counts.get(quality, 0)) + 1
	return counts


func _remove_settled_quality(quality: StringName, count: int) -> void:
	var remaining := count
	for egg_index in range(_settled_clutch_eggs.size() - 1, -1, -1):
		if remaining <= 0:
			break
		var egg := _settled_clutch_eggs[egg_index]
		if StringName(egg.get_meta("clutch_quality", &"sound")) != quality:
			continue
		var slot_index := int(egg.get_meta("clutch_slot", -1))
		_set_slot_occupied(slot_index, false)
		_settled_clutch_eggs.remove_at(egg_index)
		if is_instance_valid(egg):
			egg.queue_free()
		remaining -= 1


func _spawn_reconstructed_egg(quality: StringName) -> void:
	var slot_index := _next_open_clutch_slot()
	if slot_index < 0:
		return
	var slot := _clutch_slots[slot_index]
	var target_root := slot.get_parent() as Node3D
	if target_root == null:
		return
	var egg := MeshInstance3D.new()
	target_root.add_child(egg)
	_configure_settled_egg(egg, quality, slot_index)
	egg.position = slot.position
	egg.rotation = Vector3(0.0, float(slot_index) * 0.43, 0.0)
	_settled_clutch_eggs.append(egg)
	_set_slot_occupied(slot_index, true)


func _settle_real_egg(egg: Node3D, quality: StringName) -> bool:
	_cleanup_invalid_settled_eggs()
	var slot_index := _next_open_clutch_slot()
	if slot_index < 0 or egg == null or not is_instance_valid(egg):
		return false
	var slot := _clutch_slots[slot_index]
	var target_root := slot.get_parent() as Node3D
	if target_root == null:
		return false
	if egg.get_parent() != target_root:
		egg.reparent(target_root, true)
	_configure_settled_egg(egg, quality, slot_index)
	_settled_clutch_eggs.append(egg)
	_set_slot_occupied(slot_index, true)

	var target := slot.position
	var rest_scale := Vector3(0.26, 0.36, 0.26)
	egg.rotation = Vector3(0.0, float(slot_index) * 0.43, 0.0)
	var landing := SettledEggAnimation.new()
	landing.egg = egg
	landing.start_position = egg.position
	landing.target_position = target + Vector3.UP * 0.015
	landing.start_scale = egg.scale
	landing.target_scale = rest_scale * Vector3(1.18, 0.64, 1.18)
	landing.rest_position = target
	landing.rest_scale = rest_scale
	_settled_egg_animations.append(landing)
	_pulse_clutch_recoil(target_root, slot_index)
	return true


func _process_settled_egg_animations(delta: float) -> void:
	for animation_index in range(_settled_egg_animations.size() - 1, -1, -1):
		var animation := _settled_egg_animations[animation_index]
		if animation == null or animation.egg == null or not is_instance_valid(animation.egg):
			_settled_egg_animations.remove_at(animation_index)
			continue
		if _advance_settled_egg_animation(animation, delta):
			_settled_egg_animations.remove_at(animation_index)


func _advance_settled_egg_animation(animation: SettledEggAnimation, delta: float) -> bool:
	var remaining := maxf(0.0, delta)
	for _transition_index in 3:
		var step := minf(remaining, maxf(0.0, animation.duration - animation.elapsed))
		animation.elapsed += step
		remaining -= step
		var progress := clampf(animation.elapsed / maxf(animation.duration, 0.0001), 0.0, 1.0)
		var eased := progress
		match animation.phase:
			SettledEggPhase.IMPACT:
				eased = progress * progress
			SettledEggPhase.BOUNCE:
				eased = _ease_back_out(progress)
			SettledEggPhase.REST:
				eased = _ease_quad_in_out(progress)
		animation.egg.position = animation.start_position.lerp(animation.target_position, eased)
		animation.egg.scale = animation.start_scale.lerp(animation.target_scale, eased)
		if animation.elapsed + 0.00001 < animation.duration:
			return false
		match animation.phase:
			SettledEggPhase.IMPACT:
				_begin_settled_egg_phase(
					animation,
					SettledEggPhase.BOUNCE,
					animation.rest_position + Vector3.UP * 0.095,
					animation.rest_scale * 1.08,
					0.09
				)
			SettledEggPhase.BOUNCE:
				_begin_settled_egg_phase(
					animation,
					SettledEggPhase.REST,
					animation.rest_position,
					animation.rest_scale,
					0.10
				)
			SettledEggPhase.REST:
				animation.egg.position = animation.rest_position
				animation.egg.scale = animation.rest_scale
				return true
		if remaining <= 0.00001:
			return false
	return false


func _begin_settled_egg_phase(
	animation: SettledEggAnimation,
	phase: SettledEggPhase,
	target_position: Vector3,
	target_scale: Vector3,
	duration: float
) -> void:
	animation.phase = phase
	animation.elapsed = 0.0
	animation.duration = duration
	animation.start_position = animation.egg.position
	animation.target_position = target_position
	animation.start_scale = animation.egg.scale
	animation.target_scale = target_scale


func _configure_settled_egg(egg: Node3D, quality: StringName, slot_index: int) -> void:
	var normalized := _normalized_quality(quality)
	egg.name = "SettledClutchEgg_%02d_%s" % [slot_index, String(normalized)]
	egg.set_meta("clutch_quality", normalized)
	egg.set_meta("clutch_slot", slot_index)
	egg.scale = Vector3(0.26, 0.36, 0.26)
	_apply_egg_quality_visual(egg, normalized, false)


func _next_open_clutch_slot() -> int:
	for slot_index in _clutch_slots.size():
		if not bool(_clutch_slot_markers[slot_index].get("occupied", false)):
			return slot_index
	return -1


func _set_slot_occupied(slot_index: int, occupied: bool) -> void:
	if slot_index < 0 or slot_index >= _clutch_slot_markers.size():
		return
	var marker: Dictionary = _clutch_slot_markers[slot_index]
	var batch := marker.get("batch") as MultiMeshInstance3D
	if batch == null or not is_instance_valid(batch) or batch.multimesh == null:
		return
	marker["occupied"] = occupied
	var visible_index := 0
	for candidate_marker: Dictionary in _clutch_slot_markers:
		if candidate_marker.get("batch") != batch or bool(candidate_marker.get("occupied", false)):
			continue
		var rest_transform: Transform3D = candidate_marker.get("rest_transform", Transform3D.IDENTITY)
		batch.multimesh.set_instance_transform(visible_index, rest_transform)
		visible_index += 1
	batch.multimesh.visible_instance_count = visible_index


func _pulse_clutch_recoil(target_root: Node3D, slot_index: int) -> void:
	if target_root == null:
		return
	target_root.rotation.z = 0.0
	target_root.scale = Vector3.ONE
	var direction := -1.0 if slot_index % 2 == 0 else 1.0
	var recoil: ClutchRecoilAnimation = null
	for candidate in _clutch_recoil_animations:
		if candidate.target_root == target_root:
			recoil = candidate
			break
	if recoil == null:
		recoil = ClutchRecoilAnimation.new()
		recoil.target_root = target_root
		_clutch_recoil_animations.append(recoil)
	recoil.active = true
	recoil.phase = ClutchRecoilPhase.OUT
	recoil.elapsed = 0.0
	recoil.duration = 0.055
	recoil.start_rotation = 0.0
	recoil.target_rotation = deg_to_rad(1.85) * direction
	recoil.start_scale = Vector3.ONE
	recoil.target_scale = Vector3(1.028, 0.982, 1.028)


func _process_clutch_recoil_animations(delta: float) -> void:
	for recoil in _clutch_recoil_animations:
		if not recoil.active:
			continue
		if recoil.target_root == null or not is_instance_valid(recoil.target_root):
			recoil.active = false
			continue
		var remaining := maxf(0.0, delta)
		for _transition_index in 2:
			var step := minf(remaining, maxf(0.0, recoil.duration - recoil.elapsed))
			recoil.elapsed += step
			remaining -= step
			var progress := clampf(recoil.elapsed / maxf(recoil.duration, 0.0001), 0.0, 1.0)
			var eased := (
				_ease_quad_out(progress)
				if recoil.phase == ClutchRecoilPhase.OUT else
				_ease_back_out(progress)
			)
			recoil.target_root.rotation.z = lerpf(
				recoil.start_rotation, recoil.target_rotation, eased
			)
			recoil.target_root.scale = recoil.start_scale.lerp(recoil.target_scale, eased)
			if recoil.elapsed + 0.00001 < recoil.duration:
				break
			if recoil.phase == ClutchRecoilPhase.OUT:
				recoil.phase = ClutchRecoilPhase.RETURN
				recoil.elapsed = 0.0
				recoil.duration = 0.16
				recoil.start_rotation = recoil.target_root.rotation.z
				recoil.target_rotation = 0.0
				recoil.start_scale = recoil.target_root.scale
				recoil.target_scale = Vector3.ONE
			else:
				recoil.target_root.rotation.z = 0.0
				recoil.target_root.scale = Vector3.ONE
				recoil.active = false
				break
			if remaining <= 0.00001:
				break


func _cleanup_invalid_settled_eggs() -> void:
	for egg_index in range(_settled_clutch_eggs.size() - 1, -1, -1):
		var egg := _settled_clutch_eggs[egg_index]
		if not is_instance_valid(egg):
			_settled_clutch_eggs.remove_at(egg_index)


func _clear_settled_clutch() -> void:
	_settled_egg_animations.clear()
	_clutch_recoil_animations.clear()
	for egg in _settled_clutch_eggs:
		if is_instance_valid(egg):
			egg.queue_free()
	_settled_clutch_eggs.clear()
	for slot_index in _clutch_slot_markers.size():
		_set_slot_occupied(slot_index, false)
	if _presentation_clutch_root != null:
		_presentation_clutch_root.rotation = Vector3.ZERO
		_presentation_clutch_root.scale = Vector3.ONE
	if _cart_clutch_root != null:
		_cart_clutch_root.rotation = Vector3.ZERO
		_cart_clutch_root.scale = Vector3.ONE


func _desired_clutch_total() -> int:
	return (
		maxi(0, int(_desired_clutch_counts.get(&"sound", 0)))
		+ maxi(0, int(_desired_clutch_counts.get(&"golden", 0)))
		+ maxi(0, int(_desired_clutch_counts.get(&"cracked", 0)))
	)


func _update_surplus_marker(surplus: int) -> void:
	if _surplus_marker_root == null or not is_instance_valid(_surplus_marker_root):
		return
	_surplus_marker_root.visible = surplus > 0
	if _surplus_label != null:
		_surplus_label.text = "SURPLUS  +%02d" % maxi(0, surplus)
		EnvironmentalSignageScript.refit_label(_surplus_label)


func _sorting_gate_center() -> Vector3:
	return Vector3(
		SIDE_MANIFOLD_X,
		2.48,
		_presentation_position.z + SORTER_OFFSET_FROM_PRESENTATION_Z
	)


func _pulse_quality_lamp(quality: StringName) -> void:
	var lamp := _quality_lamps.get(quality) as MeshInstance3D
	var material := _quality_lamp_materials.get(quality) as StandardMaterial3D
	if lamp == null or material == null or not is_instance_valid(lamp):
		return
	var previous_tween := _quality_lamp_tweens.get(quality) as Tween
	if previous_tween != null and previous_tween.is_valid():
		previous_tween.kill()
	material.emission_energy_multiplier = SORTER_LAMP_IDLE_ENERGY
	var tween := create_tween().bind_node(lamp)
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(material, "emission_energy_multiplier", 2.25, 0.08)
	tween.tween_interval(0.16)
	tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(material, "emission_energy_multiplier", SORTER_LAMP_IDLE_ENERGY, 0.36)
	_quality_lamp_tweens[quality] = tween


func _build_grading_receipt_pool() -> void:
	_grading_receipt_pool = Node3D.new()
	_grading_receipt_pool.name = "GradingReceiptPool"
	_grading_receipt_pool.visible = false
	_grading_receipt_pool.scale = Vector3(1.0, 0.10, 1.0)
	egg_collection_root.add_child(_grading_receipt_pool)
	_add_box(
		_grading_receipt_pool,
		"ReceiptShadow",
		Vector3(0.48, 0.35, 0.016),
		Vector3(0.012, -0.172, -0.010),
		Color("20282b"),
		0.94,
	)
	_add_box(
		_grading_receipt_pool,
		"ReceiptBackplate",
		Vector3(0.48, 0.050, 0.024),
		Vector3(0.0, -0.020, 0.002),
		Color("304047"),
		0.58,
	)
	# A thicker pooled paper carrier sits behind the fitted printed face. The
	# EnvironmentalSignage fixture below supplies the millimetre-thin visible
	# sheet while this stable part preserves the receipt's physical feed stock
	# and the grading diagnostics' authored ReceiptPaper identity.
	_add_box(
		_grading_receipt_pool,
		"ReceiptPaper",
		Vector3(0.46, 0.33, 0.010),
		Vector3(0.0, -0.165, 0.014),
		Color("d4ccb2"),
		0.98,
	)
	_grading_receipt_quality_stripe = _add_box(
		_grading_receipt_pool,
		"ReceiptQualityStripe",
		Vector3(0.025, 0.27, 0.008),
		Vector3(-0.205, -0.165, 0.026),
		SemanticColorPaletteScript.quality_color(&"sound", _color_vision_mode),
		0.76,
	)
	_add_box(
		_grading_receipt_pool,
		"ReceiptTearBar",
		Vector3(0.40, 0.018, 0.014),
		Vector3(0.0, -0.323, 0.027),
		Color("8c8b7c"),
		0.44,
		0.30,
	)
	_add_box(
		_grading_receipt_pool,
		"ReceiptMountArm",
		Vector3(0.10, 0.035, 0.030),
		Vector3(0.17, -0.020, -0.004),
		Color("56666a"),
		0.40,
		0.35,
	)
	_add_box(
		_grading_receipt_pool,
		"ReceiptMountHinge",
		Vector3(0.055, 0.055, 0.040),
		Vector3(0.215, -0.020, -0.004),
		Color("b08a4d"),
		0.32,
		0.52,
	)
	# The transient docket is still a physical office document. Building its
	# paper and type through the same fixture contract as permanent signage keeps
	# the copy mounted, depth-tested, fitted, and readable instead of introducing
	# a raw Label3D merely because the document is pooled.
	_grading_receipt_label = EnvironmentalSignageScript.add_panel(
		_grading_receipt_pool,
		"ReceiptText",
		"FILED RECEIPT",
		Vector3(0.0, -0.165, 0.016),
		Vector2(0.46, 0.33),
		Color("ddd5ba"),
		Color("304047"),
		Vector3.ZERO,
		14,
		0.0021,
		&"utility",
		&"paper",
	)
	_grading_receipt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


func _enqueue_grading_receipt(
	quality: StringName,
	value_cents: int,
	streak_bonus_cents: int,
	worker_id: int = -1
) -> void:
	var request := {
		"quality": quality,
		"value_cents": value_cents,
		"streak_bonus_cents": streak_bonus_cents,
		"worker_id": worker_id,
	}
	var open_slot := _first_open_receipt_slot()
	if open_slot >= 0:
		_spawn_grading_receipt(open_slot, request)
		return
	if _grading_receipt_queue.size() >= GRADING_RECEIPT_QUEUE_LIMIT:
		_grading_receipt_queue.pop_front()
	_grading_receipt_queue.append(request)


func _first_open_receipt_slot() -> int:
	for slot_index in _grading_receipt_slots.size():
		var receipt := _grading_receipt_slots[slot_index] as Node3D
		if receipt == null or not is_instance_valid(receipt):
			return slot_index
	return -1


func _spawn_grading_receipt(slot_index: int, request: Dictionary) -> void:
	if egg_collection_root == null or not is_instance_valid(egg_collection_root):
		return
	if slot_index < 0 or slot_index >= _grading_receipt_slots.size():
		return
	if _grading_receipt_pool == null or not is_instance_valid(_grading_receipt_pool):
		return
	var quality := _normalized_quality(StringName(request.get("quality", &"sound")))
	var value_cents := maxi(0, int(request.get("value_cents", 0)))
	var streak_bonus_cents := maxi(0, int(request.get("streak_bonus_cents", 0)))
	var worker_id := int(request.get("worker_id", -1))
	var base_value_cents := maxi(0, value_cents - streak_bonus_cents)
	var quality_color := SemanticColorPaletteScript.quality_color(quality, _color_vision_mode)
	var receipt := _grading_receipt_pool
	receipt.name = "GradingReceipt_%d" % slot_index
	var receipt_rest_position := _sorting_gate_center() + Vector3(
		-0.62,
		-0.12 + slot_index * GRADING_RECEIPT_SLOT_SPACING,
		0.385
	)
	# The receipt pivots at its top edge so it visibly feeds from the fixed slot.
	receipt.position = receipt_rest_position
	receipt.scale = Vector3(1.0, 0.10, 1.0)
	receipt.visible = true
	_grading_receipt_slots[slot_index] = receipt
	if _grading_receipt_quality_stripe != null:
		_grading_receipt_quality_stripe.material_override = _material(
			quality_color,
			0.76,
		)

	var receipt_text := SemanticColorPaletteScript.marked_quality_name(
		String(quality).to_upper(),
		quality,
		_color_vision_mode,
	)
	if value_cents > 0:
		receipt_text += "  $%.2f" % (base_value_cents / 100.0)
	if streak_bonus_cents > 0:
		receipt_text += "\n+$%.2f clean-clutch" % (streak_bonus_cents / 100.0)
	if worker_id >= 0:
		var worker_name := String(_worker_names.get(worker_id, "HEN %d" % (worker_id + 1))).to_upper()
		receipt_text += "\nLAID BY %s  /  CREDIT TO FARMER" % worker_name
	_grading_receipt_label.text = receipt_text
	EnvironmentalSignageScript.refit_label(_grading_receipt_label)
	_grading_receipt_label.modulate = quality_color.darkened(0.42)
	_grading_receipt_pool.set_meta("receipt_quality", quality)
	_grading_receipt_active = true
	_grading_receipt_elapsed = 0.0
	_grading_receipt_slot_index = slot_index


func _process_grading_receipt(delta: float) -> void:
	if not _grading_receipt_active:
		return
	if _grading_receipt_pool == null or not is_instance_valid(_grading_receipt_pool):
		_grading_receipt_active = false
		return
	_grading_receipt_elapsed += delta
	if _grading_receipt_elapsed < 0.18:
		var reveal_progress := clampf(_grading_receipt_elapsed / 0.18, 0.0, 1.0)
		var eased_reveal := 1.0 - pow(1.0 - reveal_progress, 3.0)
		_grading_receipt_pool.scale.y = lerpf(0.10, 1.0, eased_reveal)
	elif _grading_receipt_elapsed < 1.40:
		_grading_receipt_pool.scale.y = 1.0
	elif _grading_receipt_elapsed < 1.68:
		var retire_progress := clampf(
			(_grading_receipt_elapsed - 1.40) / 0.28,
			0.0,
			1.0,
		)
		_grading_receipt_pool.scale.y = lerpf(
			1.0,
			0.10,
			retire_progress * retire_progress * retire_progress,
		)
	else:
		_finish_grading_receipt(
			_grading_receipt_pool,
			_grading_receipt_slot_index,
		)


func _finish_grading_receipt(receipt: Node3D, slot_index: int) -> void:
	if slot_index >= 0 and slot_index < _grading_receipt_slots.size():
		if _grading_receipt_slots[slot_index] == receipt:
			_grading_receipt_slots[slot_index] = null
	if receipt != null and is_instance_valid(receipt):
		receipt.name = "GradingReceiptPool"
		receipt.visible = false
		receipt.scale = Vector3(1.0, 0.10, 1.0)
	_grading_receipt_active = false
	_grading_receipt_elapsed = 0.0
	_grading_receipt_slot_index = -1
	if not _grading_receipt_queue.is_empty():
		var next_request: Dictionary = _grading_receipt_queue.pop_front()
		_spawn_grading_receipt(slot_index, next_request)


func _desk_index_for_worker(worker_id: int) -> int:
	if _worker_to_desk.has(worker_id):
		return _worker_to_desk[worker_id]
	# Current simulation IDs are one-based; this fallback keeps the module useful
	# before the first snapshot arrives without silently accepting a bad index.
	var fallback := worker_id - 1
	return fallback if fallback >= 0 and fallback < _desk_positions.size() else -1


func _campus_presentation_source(snapshot: Dictionary) -> Dictionary:
	# Operational counters in quotes must not invalidate an unchanged reveal.
	# Normalize exactly the fields consumed by _rebuild_campus_presentation.
	var facilities := _presentation_records_by_id(snapshot.get("facility_catalog", []), "id", false)
	var owned_value: Variant = snapshot.get("owned_facilities", {})
	var owned := owned_value as Dictionary if owned_value is Dictionary else {}
	var facility_states: Dictionary = {}
	var owned_levels: Dictionary = {}
	for facility_id: StringName in CAMPUS_PRESENTATION_FACILITY_ORDER:
		var facility := facilities.get(facility_id, {}) as Dictionary
		owned_levels[facility_id] = _presentation_level(owned.get(facility_id, owned.get(String(facility_id), 0)))
		facility_states[facility_id] = {
			"level": _presentation_level(facility.get("level", facility.get("owned_level", 1 if bool(facility.get("installed", false)) else 0))),
			"owned": bool(facility.get("owned", facility.get("installed", false))),
			"unlocked": bool(facility.get("unlocked", facility.get("available", facility.get("can_purchase", false)))),
			"unlock_day": int(facility.get("unlock_day", facility.get("next_unlock_day", 0))),
		}
	var board_value: Variant = snapshot.get("contract_board", {})
	var board := board_value as Dictionary if board_value is Dictionary else {}
	var active_value: Variant = board.get("active_contract", board.get("active", {}))
	var contract_active := active_value is Dictionary and not (active_value as Dictionary).is_empty()
	var expansion_value: Variant = snapshot.get("campus_expansion", {})
	var expansion := expansion_value as Dictionary if expansion_value is Dictionary else {}
	var north_value: Variant = expansion.get("parcel", {})
	var north := north_value as Dictionary if north_value is Dictionary else {}
	var portfolio_value: Variant = snapshot.get("campus_portfolio", {})
	var portfolio := portfolio_value as Dictionary if portfolio_value is Dictionary else {}
	var parcels := _presentation_records_by_id(portfolio.get("parcels", []), "id", false)
	var parcel_states: Dictionary = {}
	for parcel_id: StringName in [ORCHARD_ROW_PRESENTATION_ID, CREEKSIDE_YARD_PRESENTATION_ID]:
		var parcel := parcels.get(parcel_id, {}) as Dictionary
		if not parcel.is_empty():
			parcel_states[parcel_id] = {
				"owned": _presentation_parcel_owned(parcel),
				"can_purchase": bool(parcel.get("can_purchase", false)),
				"unlock_day": int(parcel.get("unlock_day", 0)),
			}
	return {
		"day": int(snapshot.get("day", portfolio.get("current_day", 1))),
		"owned_facilities": owned_levels,
		"facility_catalog": facility_states,
		"pinned_capital_plan_id": _presentation_pinned_facility_id(snapshot),
		"contract_board": {
			"unlocked": bool(board.get("unlocked", false)) or contract_active or int(board.get("contracts_signed_total", 0)) > 0,
			"unlock_day": int(board.get("unlock_day", 0)),
		},
		"campus_expansion": {
			"parcel_owned": bool(expansion.get("parcel_owned", north.get("owned", false))),
			"access_gate_met": bool(expansion.get("access_gate_met", false)) or bool(north.get("can_purchase", false)),
			"unlock_day": int(expansion.get("unlock_day", 0)),
		},
		"campus_portfolio": {
			"parcels": parcel_states,
			"projects": [true] if _portfolio_has_development(portfolio) else [],
		},
	}


func _rebuild_campus_presentation() -> void:
	var source := _last_campus_presentation_source
	var options := _last_campus_presentation_options
	var entries: Dictionary = {}
	var offered_ids := _presentation_id_set(options.get("offered_ids", []))
	var facility_records := _presentation_records_by_id(source.get("facility_catalog", []), "id")
	var owned_value: Variant = source.get("owned_facilities", {})
	var owned_facilities := owned_value as Dictionary if owned_value is Dictionary else {}
	var pinned_id := _presentation_pinned_facility_id(source)

	for facility_id: StringName in CAMPUS_PRESENTATION_FACILITY_ORDER:
		var facility := facility_records.get(facility_id, {}) as Dictionary
		var owned_level := _presentation_level(owned_facilities.get(
			facility_id,
			owned_facilities.get(String(facility_id), 0),
		))
		var catalog_level := _presentation_level(facility.get(
			"level",
			facility.get("owned_level", 1 if bool(facility.get("installed", false)) else 0),
		))
		var owned := (
			maxi(owned_level, catalog_level) > 0
			or bool(facility.get("owned", facility.get("installed", false)))
		)
		var offered := (
			bool(facility.get(
				"unlocked",
				facility.get("available", facility.get("can_purchase", false)),
			))
			or offered_ids.has(facility_id)
		)
		var state := CAMPUS_PRESENTATION_HIDDEN
		if owned:
			state = CAMPUS_PRESENTATION_OWNED
		elif pinned_id == facility_id:
			state = CAMPUS_PRESENTATION_PINNED
		elif offered:
			state = CAMPUS_PRESENTATION_OFFERED
		entries[facility_id] = _campus_presentation_entry(
			facility_id,
			state,
			_facility_root_name(facility_id),
			_facility_footprint(facility_id),
			&"facility",
			int(facility.get("unlock_day", facility.get("next_unlock_day", 0))),
		)

	var contract_board_value: Variant = source.get("contract_board", {})
	var contract_board := contract_board_value as Dictionary if contract_board_value is Dictionary else {}
	var active_contract_value: Variant = contract_board.get(
		"active_contract",
		contract_board.get("active", {}),
	)
	var contract_active := active_contract_value is Dictionary and not (active_contract_value as Dictionary).is_empty()
	var contract_offered := (
		bool(contract_board.get("unlocked", false))
		or contract_active
		or int(contract_board.get("contracts_signed_total", 0)) > 0
		or offered_ids.has(FARM_MUTUAL_CONTRACT_BOARD_PRESENTATION_ID)
	)
	entries[FARM_MUTUAL_CONTRACT_BOARD_PRESENTATION_ID] = _campus_presentation_entry(
		FARM_MUTUAL_CONTRACT_BOARD_PRESENTATION_ID,
		CAMPUS_PRESENTATION_OFFERED if contract_offered else CAMPUS_PRESENTATION_HIDDEN,
		"FarmMutualContractBoardVisual",
		FacilityFootprints.FARM_MUTUAL_CONTRACT_BOARD,
		&"governance",
		int(contract_board.get("unlock_day", 0)),
	)

	var expansion_value: Variant = source.get("campus_expansion", {})
	var expansion := expansion_value as Dictionary if expansion_value is Dictionary else {}
	var north_parcel_value: Variant = expansion.get("parcel", {})
	var north_parcel := north_parcel_value as Dictionary if north_parcel_value is Dictionary else {}
	var north_owned := bool(expansion.get(
		"parcel_owned",
		north_parcel.get("owned", false),
	))
	var north_offered := (
		bool(expansion.get("access_gate_met", false))
		or bool(north_parcel.get("can_purchase", false))
		or offered_ids.has(NORTH_MEADOW_PRESENTATION_ID)
	)
	var north_state := CAMPUS_PRESENTATION_HIDDEN
	if north_owned:
		north_state = CAMPUS_PRESENTATION_OWNED
	elif north_offered:
		north_state = CAMPUS_PRESENTATION_OFFERED
	entries[NORTH_MEADOW_PRESENTATION_ID] = _campus_presentation_entry(
		NORTH_MEADOW_PRESENTATION_ID,
		north_state,
		"CampusExpansionVisual",
		CampusExpansionVisualScript.declared_footprint(),
		&"parcel",
		int(expansion.get("unlock_day", 0)),
	)

	var portfolio_value: Variant = source.get("campus_portfolio", {})
	var portfolio := portfolio_value as Dictionary if portfolio_value is Dictionary else {}
	var parcel_records := _presentation_records_by_id(portfolio.get("parcels", []), "id")
	var current_day := int(source.get("day", portfolio.get("current_day", 1)))
	var any_portfolio_owned := false
	for parcel_id: StringName in [ORCHARD_ROW_PRESENTATION_ID, CREEKSIDE_YARD_PRESENTATION_ID]:
		var parcel := parcel_records.get(parcel_id, {}) as Dictionary
		var parcel_owned := _presentation_parcel_owned(parcel)
		any_portfolio_owned = any_portfolio_owned or parcel_owned
		var unlock_day := int(parcel.get("unlock_day", 0))
		var parcel_offered := (
			not parcel.is_empty()
			and (
				bool(parcel.get("can_purchase", false))
				or (unlock_day > 0 and current_day >= unlock_day)
			)
		) or offered_ids.has(parcel_id)
		var parcel_state := CAMPUS_PRESENTATION_HIDDEN
		if parcel_owned:
			parcel_state = CAMPUS_PRESENTATION_OWNED
		elif parcel_offered:
			parcel_state = CAMPUS_PRESENTATION_OFFERED
		entries[parcel_id] = _campus_presentation_entry(
			parcel_id,
			parcel_state,
			"%sParcel" % String(parcel_id).to_pascal_case(),
			CampusPortfolioVisualScript.declared_footprint(parcel_id),
			&"parcel",
			unlock_day,
		)

	var teaser_id := _select_campus_teaser(entries, current_day, options)
	if teaser_id != &"":
		var teaser := (entries.get(teaser_id, {}) as Dictionary).duplicate(true)
		teaser["state"] = CAMPUS_PRESENTATION_TEASED
		teaser["visible"] = true
		entries[teaser_id] = teaser

	entries[CARE_CAMPUS_SPINE_PRESENTATION_ID] = _campus_presentation_entry(
		CARE_CAMPUS_SPINE_PRESENTATION_ID,
		_presentation_support_state(entries, CARE_CAMPUS_FACILITY_IDS),
		"CareCampusSpine",
		_care_spine_presentation_footprint(entries),
		&"infrastructure",
	)
	entries[OPERATIONS_CAMPUS_SPINE_PRESENTATION_ID] = _campus_presentation_entry(
		OPERATIONS_CAMPUS_SPINE_PRESENTATION_ID,
		_presentation_support_state(entries, OPERATIONS_CAMPUS_FACILITY_IDS),
		"OperationsCampusSpine",
		_operations_spine_presentation_footprint(entries),
		&"infrastructure",
	)
	var trunk_developed := any_portfolio_owned or _portfolio_has_development(portfolio)
	entries[PORTFOLIO_SERVICE_TRUNK_PRESENTATION_ID] = _campus_presentation_entry(
		PORTFOLIO_SERVICE_TRUNK_PRESENTATION_ID,
		CAMPUS_PRESENTATION_OWNED if trunk_developed else CAMPUS_PRESENTATION_HIDDEN,
		"PortfolioSharedInfrastructure",
		CampusPortfolioVisualScript.protected_trunk_footprint(),
		&"infrastructure",
	)

	_apply_campus_presentation_entries(entries)
	var visible_ids: Array[StringName] = []
	var visible_footprints: Array[Rect2] = []
	var has_bounds := false
	var bounds := Rect2()
	for presentation_id: StringName in _campus_presentation_entry_order():
		var entry := entries.get(presentation_id, {}) as Dictionary
		if not bool(entry.get("visible", false)):
			continue
		# On constrained Web runtimes, teased and generally available projects
		# stay in the planning/read-model layer. Mounting several multi-room
		# facilities as soon as their catalog cards unlock caused Day 3 to sprawl
		# and allocated tens of megabytes before the player chose a project.
		# Pinning or owning a site still makes its finished art physical immediately.
		if (
			_lazy_hidden_optional_visuals
			and StringName(String(entry.get("state", CAMPUS_PRESENTATION_HIDDEN))) in [
				CAMPUS_PRESENTATION_TEASED,
				CAMPUS_PRESENTATION_OFFERED,
			]
		):
			continue
		visible_ids.append(presentation_id)
		var footprint := entry.get("footprint", Rect2()) as Rect2
		if footprint.size.x <= 0.0 or footprint.size.y <= 0.0:
			continue
		if footprint not in visible_footprints:
			visible_footprints.append(footprint)
		bounds = bounds.merge(footprint) if has_bounds else footprint
		has_bounds = true
	_visible_campus_footprints = visible_footprints
	_visible_campus_bounds = bounds if has_bounds else Rect2()
	_campus_presentation = {
		"entries_by_id": entries.duplicate(true),
		"visible_ids": visible_ids.duplicate(),
		"teaser_id": teaser_id,
		"visible_footprints": visible_footprints.duplicate(),
		"visible_bounds": _visible_campus_bounds,
	}


func _campus_presentation_entry(
		presentation_id: StringName,
		state: StringName,
		root_name: String,
		footprint: Rect2,
		category: StringName,
		unlock_day: int = 0,
) -> Dictionary:
	return {
		"id": presentation_id,
		"state": state,
		"visible": state != CAMPUS_PRESENTATION_HIDDEN,
		"root_name": root_name,
		"footprint": footprint,
		"category": category,
		"unlock_day": maxi(0, unlock_day),
	}


func _select_campus_teaser(
		entries: Dictionary,
		current_day: int,
		options: Dictionary,
) -> StringName:
	var explicit_id := StringName(String(options.get("teaser_id", "")))
	if explicit_id != &"" and entries.has(explicit_id):
		var explicit_entry := entries.get(explicit_id, {}) as Dictionary
		if StringName(String(explicit_entry.get("state", CAMPUS_PRESENTATION_HIDDEN))) == CAMPUS_PRESENTATION_HIDDEN:
			return explicit_id
	if not bool(options.get("show_next_teaser", false)):
		return &""
	var window_days := clampi(int(options.get("teaser_window_days", 1)), 0, 30)
	var selected_id: StringName = &""
	var selected_day := 2_147_483_647
	for candidate_id: StringName in CAMPUS_PRESENTATION_TEASER_ORDER:
		var entry := entries.get(candidate_id, {}) as Dictionary
		if StringName(String(entry.get("state", CAMPUS_PRESENTATION_HIDDEN))) != CAMPUS_PRESENTATION_HIDDEN:
			continue
		var unlock_day := int(entry.get("unlock_day", 0))
		if unlock_day <= current_day or unlock_day > current_day + window_days:
			continue
		if unlock_day < selected_day:
			selected_day = unlock_day
			selected_id = candidate_id
	return selected_id


func _presentation_support_state(entries: Dictionary, served_ids: Array[StringName]) -> StringName:
	for candidate_state: StringName in [
		CAMPUS_PRESENTATION_OWNED,
		CAMPUS_PRESENTATION_PINNED,
		CAMPUS_PRESENTATION_OFFERED,
	]:
		for presentation_id: StringName in served_ids:
			var entry := entries.get(presentation_id, {}) as Dictionary
			if StringName(String(entry.get("state", CAMPUS_PRESENTATION_HIDDEN))) == candidate_state:
				return candidate_state
	return CAMPUS_PRESENTATION_HIDDEN


func _care_spine_presentation_footprint(entries: Dictionary) -> Rect2:
	var first_state := _presentation_support_state(entries, CARE_CAMPUS_FACILITY_IDS)
	if first_state == CAMPUS_PRESENTATION_HIDDEN:
		return Rect2()
	var second_state := _presentation_support_state(entries, [
		TRAINING_ROOST_ID,
		FARMER_RELATIONS_GALLERY_ID,
	])
	return (
		CARE_CAMPUS_SPINE_FOOTPRINT
		if second_state != CAMPUS_PRESENTATION_HIDDEN else
		CARE_CAMPUS_FIRST_BAY_FOOTPRINT
	)


func _operations_spine_presentation_footprint(entries: Dictionary) -> Rect2:
	var first_state := _presentation_support_state(entries, OPERATIONS_CAMPUS_FACILITY_IDS)
	if first_state == CAMPUS_PRESENTATION_HIDDEN:
		return Rect2()
	var second_state := _presentation_support_state(entries, [
		IT_COOP_ID,
		FLOCK_RELATIONS_OFFICE_ID,
	])
	return (
		OPERATIONS_CAMPUS_SPINE_FOOTPRINT
		if second_state != CAMPUS_PRESENTATION_HIDDEN else
		OPERATIONS_CAMPUS_FIRST_BAY_FOOTPRINT
	)


func _apply_campus_presentation_entries(entries: Dictionary) -> void:
	for facility_id: StringName in CAMPUS_PRESENTATION_FACILITY_ORDER:
		_apply_presentation_to_root(
			_facility_root(facility_id),
			facility_id,
			_entry_presentation_state(entries, facility_id),
		)
	_apply_presentation_to_root(
		farm_mutual_contract_board_visual,
		FARM_MUTUAL_CONTRACT_BOARD_PRESENTATION_ID,
		_entry_presentation_state(entries, FARM_MUTUAL_CONTRACT_BOARD_PRESENTATION_ID),
	)
	_apply_presentation_to_root(
		care_campus_spine_root,
		CARE_CAMPUS_SPINE_PRESENTATION_ID,
		_entry_presentation_state(entries, CARE_CAMPUS_SPINE_PRESENTATION_ID),
	)
	var care_first_state := _presentation_support_state(entries, CARE_CAMPUS_FACILITY_IDS)
	var care_second_state := _presentation_support_state(entries, [
		TRAINING_ROOST_ID,
		FARMER_RELATIONS_GALLERY_ID,
	])
	_apply_presentation_to_root(care_campus_first_bay_root, &"care_campus_first_bay", care_first_state)
	_apply_presentation_to_root(care_campus_second_bay_root, &"care_campus_second_bay", care_second_state)
	_apply_presentation_to_root(
		operations_campus_spine_root,
		OPERATIONS_CAMPUS_SPINE_PRESENTATION_ID,
		_entry_presentation_state(entries, OPERATIONS_CAMPUS_SPINE_PRESENTATION_ID),
	)
	var operations_first_state := _presentation_support_state(entries, OPERATIONS_CAMPUS_FACILITY_IDS)
	var operations_second_state := _presentation_support_state(entries, [
		IT_COOP_ID,
		FLOCK_RELATIONS_OFFICE_ID,
	])
	_apply_presentation_to_root(
		operations_campus_first_bay_root,
		&"operations_campus_first_bay",
		operations_first_state,
	)
	_apply_presentation_to_root(
		operations_campus_second_bay_root,
		&"operations_campus_second_bay",
		operations_second_state,
	)
	_apply_presentation_to_root(
		campus_expansion_visual,
		NORTH_MEADOW_PRESENTATION_ID,
		_entry_presentation_state(entries, NORTH_MEADOW_PRESENTATION_ID),
	)

	var orchard_state := _entry_presentation_state(entries, ORCHARD_ROW_PRESENTATION_ID)
	var creekside_state := _entry_presentation_state(entries, CREEKSIDE_YARD_PRESENTATION_ID)
	var trunk_state := _entry_presentation_state(entries, PORTFOLIO_SERVICE_TRUNK_PRESENTATION_ID)
	if campus_portfolio_visual != null and is_instance_valid(campus_portfolio_visual):
		var orchard_root := campus_portfolio_visual.find_child("OrchardRowParcel", true, false) as Node3D
		var creekside_root := campus_portfolio_visual.find_child("CreeksideYardParcel", true, false) as Node3D
		var trunk_root := campus_portfolio_visual.find_child("PortfolioSharedInfrastructure", true, false) as Node3D
		_apply_presentation_to_root(orchard_root, ORCHARD_ROW_PRESENTATION_ID, orchard_state)
		_apply_presentation_to_root(creekside_root, CREEKSIDE_YARD_PRESENTATION_ID, creekside_state)
		_apply_presentation_to_root(trunk_root, PORTFOLIO_SERVICE_TRUNK_PRESENTATION_ID, trunk_state)
		var portfolio_state := _strongest_presentation_state([
			orchard_state,
			creekside_state,
			trunk_state,
		])
		_apply_presentation_to_root(campus_portfolio_visual, &"campus_portfolio", portfolio_state)


func _apply_presentation_to_root(
		root_node: Node3D,
		presentation_id: StringName,
		state: StringName,
) -> void:
	if root_node == null or not is_instance_valid(root_node):
		return
	root_node.visible = state != CAMPUS_PRESENTATION_HIDDEN
	root_node.set_meta(&"presentation_id", presentation_id)
	root_node.set_meta(&"presentation_state", state)
	root_node.set_meta(&"presentation_visible", root_node.visible)


func _entry_presentation_state(entries: Dictionary, presentation_id: StringName) -> StringName:
	var entry := entries.get(presentation_id, {}) as Dictionary
	return StringName(String(entry.get("state", CAMPUS_PRESENTATION_HIDDEN)))


func _strongest_presentation_state(states: Array[StringName]) -> StringName:
	for candidate: StringName in [
		CAMPUS_PRESENTATION_OWNED,
		CAMPUS_PRESENTATION_PINNED,
		CAMPUS_PRESENTATION_OFFERED,
		CAMPUS_PRESENTATION_TEASED,
	]:
		if candidate in states:
			return candidate
	return CAMPUS_PRESENTATION_HIDDEN


func _presentation_pinned_facility_id(source: Dictionary) -> StringName:
	var pinned_id := StringName(String(source.get("pinned_capital_plan_id", "")))
	if pinned_id != &"":
		return pinned_id
	var capital_value: Variant = source.get("capital_plan", {})
	if capital_value is not Dictionary:
		return &""
	var capital_plan := capital_value as Dictionary
	return StringName(String(capital_plan.get(
		"pinned_capital_plan_id",
		capital_plan.get("facility_id", capital_plan.get("pinned_facility_id", "")),
	)))


func _presentation_level(value: Variant) -> int:
	if value is Dictionary:
		var record := value as Dictionary
		return maxi(0, int(record.get(
			"level",
			record.get("owned_level", 1 if bool(record.get("installed", false)) else 0),
		)))
	if value is bool:
		return 1 if bool(value) else 0
	if value is int or value is float:
		return maxi(0, int(value))
	return 0


func _presentation_parcel_owned(parcel: Dictionary) -> bool:
	if bool(parcel.get("owned", parcel.get("parcel_owned", false))):
		return true
	return StringName(String(parcel.get("status", parcel.get("stage", ""))).to_lower()) in [
		&"owned",
		&"surveyed",
		&"building",
		&"operational",
		&"complete",
	]


func _portfolio_has_development(portfolio: Dictionary) -> bool:
	var projects_value: Variant = portfolio.get("projects", [])
	if projects_value is Array and not (projects_value as Array).is_empty():
		return true
	if projects_value is Dictionary and not (projects_value as Dictionary).is_empty():
		return true
	var modules_value: Variant = portfolio.get("modules", portfolio.get("module_catalog", []))
	var modules := _presentation_records_by_id(modules_value, "id")
	for module_value: Variant in modules.values():
		if module_value is Dictionary:
			var module := module_value as Dictionary
			if bool(module.get("installed", module.get("built", false))):
				return true
	return false


func _presentation_records_by_id(value: Variant, id_key: String, copy_records: bool = true) -> Dictionary:
	var records: Dictionary = {}
	if value is Array:
		for record_value: Variant in value as Array:
			if record_value is not Dictionary:
				continue
			var record := record_value as Dictionary
			var record_id := StringName(String(record.get(id_key, "")))
			if record_id != &"":
				records[record_id] = record.duplicate(true) if copy_records else record
	elif value is Dictionary:
		for key: Variant in (value as Dictionary).keys():
			var record_value: Variant = (value as Dictionary).get(key)
			if record_value is not Dictionary:
				continue
			var record := record_value as Dictionary
			if copy_records:
				record = record.duplicate(true)
			elif not record.has(id_key):
				record = record.duplicate()
			if not record.has(id_key):
				record[id_key] = String(key)
			var record_id := StringName(String(record.get(id_key, "")))
			if record_id != &"":
				records[record_id] = record
	return records


func _presentation_id_set(value: Variant) -> Dictionary:
	var result: Dictionary = {}
	if value is Array:
		for id_value: Variant in value as Array:
			var presentation_id := StringName(String(id_value))
			if presentation_id != &"":
				result[presentation_id] = true
	elif value is PackedStringArray:
		for id_value: String in value as PackedStringArray:
			var presentation_id := StringName(id_value)
			if presentation_id != &"":
				result[presentation_id] = true
	elif value is Dictionary:
		for key: Variant in (value as Dictionary).keys():
			if bool((value as Dictionary).get(key, false)):
				result[StringName(String(key))] = true
	return result


func _campus_presentation_entry_order() -> Array[StringName]:
	var order: Array[StringName] = CAMPUS_PRESENTATION_FACILITY_ORDER.duplicate()
	order.append_array([
		FARM_MUTUAL_CONTRACT_BOARD_PRESENTATION_ID,
		NORTH_MEADOW_PRESENTATION_ID,
		ORCHARD_ROW_PRESENTATION_ID,
		CREEKSIDE_YARD_PRESENTATION_ID,
		CARE_CAMPUS_SPINE_PRESENTATION_ID,
		OPERATIONS_CAMPUS_SPINE_PRESENTATION_ID,
		PORTFOLIO_SERVICE_TRUNK_PRESENTATION_ID,
	])
	return order


func _facility_root(facility_id: StringName) -> Node3D:
	match facility_id:
		CANDLING_REWORK_BAY_ID:
			return shell_quality_lab_visual
		PACKING_ANNEX_ID:
			return packing_annex_visual
		RECORDS_ANNEX_ID:
			return records_annex_visual
		FARM_MUTUAL_SERVICE_COOP_ID:
			return farm_mutual_service_coop_visual
		FARM_MUTUAL_NEGOTIATION_ROOM_ID:
			return farm_mutual_negotiation_room_visual
		WELLNESS_NEST_ID:
			return wellness_nest_visual
		TRAINING_ROOST_ID:
			return training_roost_visual
		ROOSTER_OPERATIONS_OFFICE_ID:
			return rooster_operations_office_visual
		IT_COOP_ID:
			return it_coop_visual
		FLOCK_RELATIONS_OFFICE_ID:
			return flock_relations_office_visual
		FEED_PROCUREMENT_COOP_ID:
			return feed_procurement_coop_visual
		FARMER_RELATIONS_GALLERY_ID:
			return farmer_relations_gallery_visual
		FARMGATE_DISPATCH_DEPOT_ID:
			return farmgate_dispatch_depot_visual
	return null


func _facility_root_name(facility_id: StringName) -> String:
	var root_node := _facility_root(facility_id)
	return String(root_node.name) if root_node != null else String(facility_id)


func _facility_footprint(facility_id: StringName) -> Rect2:
	match facility_id:
		CANDLING_REWORK_BAY_ID:
			return FacilityFootprints.SHELL_QUALITY_LAB
		PACKING_ANNEX_ID:
			return FacilityFootprints.PACKING_ANNEX
		RECORDS_ANNEX_ID:
			return FacilityFootprints.RECORDS_ANNEX
		FARM_MUTUAL_SERVICE_COOP_ID:
			return FacilityFootprints.FARM_MUTUAL_SERVICE_COOP
		FARM_MUTUAL_NEGOTIATION_ROOM_ID:
			return FacilityFootprints.FARM_MUTUAL_NEGOTIATION_ROOM
		WELLNESS_NEST_ID:
			return FacilityFootprints.WELLNESS_NEST
		TRAINING_ROOST_ID:
			return FacilityFootprints.TRAINING_ROOST
		ROOSTER_OPERATIONS_OFFICE_ID:
			return FacilityFootprints.ROOSTER_OPERATIONS_OFFICE
		IT_COOP_ID:
			return FacilityFootprints.IT_COOP
		FLOCK_RELATIONS_OFFICE_ID:
			return FacilityFootprints.FLOCK_RELATIONS_OFFICE
		FEED_PROCUREMENT_COOP_ID:
			return FacilityFootprints.FEED_PROCUREMENT_COOP
		FARMER_RELATIONS_GALLERY_ID:
			return FacilityFootprints.FARMER_RELATIONS_GALLERY
		FARMGATE_DISPATCH_DEPOT_ID:
			return FacilityFootprints.FARMGATE_DISPATCH_DEPOT
	return Rect2()


func _build_all() -> void:
	_built = true
	_optional_visual_build_generation += 1
	_optional_visual_build_index = 0
	_optional_visual_instantiated_count = 0
	_optional_visual_built_indices.clear()
	_optional_visuals_ready = false
	_optional_visual_build_started_msec = Time.get_ticks_msec()
	_optional_visual_build_completed_msec = 0
	_optional_visual_build_timings.clear()
	_build_management_perch()
	_build_egg_collection_chain()
	_build_zone_markers()
	_build_bureau_satire()
	_build_records_and_intake_story()
	_build_scenario_identity_dressing()
	_rebuild_campus_presentation()
	_apply_office_physical_presentation_state()
	if _defer_optional_visuals and is_inside_tree():
		call_deferred(&"_build_optional_visuals_staged", _optional_visual_build_generation)
	else:
		_build_optional_visuals_immediately()
		_rebuild_campus_presentation()


## Scenario rules now alter the room at a glance, not only numbers in a docket.
## This perimeter vignette is non-colliding and stable across shifts; only its
## authored prop set and concise destination sign change.
func _build_scenario_identity_dressing() -> void:
	_scenario_identity_root = Node3D.new()
	_scenario_identity_root.name = "ScenarioIdentityDressing"
	add_child(_scenario_identity_root)
	var center := Vector3(-9.25, 0.0, -7.55)
	_add_box(_scenario_identity_root, "ScenarioWallBacker", Vector3(4.25, 2.45, 0.12), center + Vector3(0.0, 1.65, 0.0), Color("344247"), 0.78)
	_add_box(_scenario_identity_root, "ScenarioCounter", Vector3(4.05, 0.15, 0.76), center + Vector3(0.0, 0.77, 0.47), Color("73573e"), 0.64, 0.10)
	_scenario_identity_label = _add_mounted_label(
		_scenario_identity_root, "ScenarioIdentityBoard",
		"BASELINE BOOK\nBALANCED INTAKE",
		center + Vector3(0.0, 2.05, 0.09), Vector2(3.62, 0.82),
		Color("274447"), Color("d8e7dc"), Vector3.ZERO,
		22, 0.0048, &"primary", &"destination", true,
	)
	_scenario_charter_root = Node3D.new()
	_scenario_charter_root.name = "PermanentCharterPlaque"
	_scenario_identity_root.add_child(_scenario_charter_root)
	_add_box(_scenario_charter_root, "PermanentCharterFrame", Vector3(3.25, 0.72, 0.09), center + Vector3(0.0, 0.28, 0.10), Color("b38a4f"), 0.68, 0.42)
	_scenario_charter_label = _add_mounted_label(
		_scenario_charter_root, "PermanentCharterLabel", "PERMANENT RULE\nUNFILED",
		center + Vector3(0.0, 0.29, 0.16), Vector2(2.85, 0.50),
		Color("2d3436"), Color("f2dfac"), Vector3.ZERO,
		16, 0.0046, &"secondary", &"destination", true,
	)
	_scenario_charter_root.visible = false
	_coop_identity_label = _add_mounted_label(
		_scenario_identity_root, "CoopIdentityPlaque", "OPEN NEST CO-OP  •  OPEN WING",
		center + Vector3(0.0, 0.70, 0.57), Vector2(3.45, 0.28),
		Color("4b3a2c"), Color("f2dfac"), Vector3.ZERO,
		12, 0.0042, &"secondary", &"identity", true,
	)
	_scenario_mastery_label = _add_mounted_label(
		_scenario_identity_root, "ScenarioMasteryPlaque", "SCENARIO STAMPS  ○○○",
		center + Vector3(0.0, 1.52, 0.09), Vector2(2.75, 0.24),
		Color("293a3d"), Color("b9c8c4"), Vector3.ZERO,
		12, 0.0042, &"secondary", &"plaque", true,
	)

	# The selected co-op now leaves one stable, cosmetic signature in the room.
	# It never changes walkability or economy authority and survives shift rebuilds.
	var open_nest := Node3D.new()
	open_nest.name = "OpenNestIdentityProp"
	_scenario_identity_root.add_child(open_nest)
	_add_cylinder(open_nest, "OpenNestPlanter", center + Vector3(1.62, 1.05, 0.55), 0.22, 0.31, Color("8b6547"), 0.70)
	for leaf_index in 3:
		_add_sphere(open_nest, "OpenNestLeaf_%02d" % leaf_index, center + Vector3(1.46 + leaf_index * 0.15, 1.39 + (leaf_index % 2) * 0.10, 0.55), Vector3(0.17, 0.28, 0.12), Color("73b57d"), 8, 6)
	var brass_beak := Node3D.new()
	brass_beak.name = "BrassBeakIdentityProp"
	_scenario_identity_root.add_child(brass_beak)
	_add_cylinder(brass_beak, "BrassClutchSeal", center + Vector3(1.62, 1.20, 0.55), 0.31, 0.10, Color("d1a650"), 0.24)
	_add_box(brass_beak, "BrassSealStand", Vector3(0.64, 0.12, 0.42), center + Vector3(1.62, 0.96, 0.53), Color("5d4933"), 0.68)
	var field_union := Node3D.new()
	field_union.name = "FieldUnionIdentityProp"
	_scenario_identity_root.add_child(field_union)
	for flag_index in 2:
		var flag_x := 1.42 + flag_index * 0.38
		_add_box(field_union, "UnionFlag_%02d" % flag_index, Vector3(0.30, 0.34, 0.07), center + Vector3(flag_x, 1.32, 0.57), Color("c96f59") if flag_index == 0 else Color("e0c47a"), 0.60)
		_add_box(field_union, "UnionFlagPost_%02d" % flag_index, Vector3(0.04, 0.66, 0.04), center + Vector3(flag_x - 0.13, 1.06, 0.54), Color("76583e"), 0.80)
	_coop_identity_prop_roots = {
		&"open_nest": open_nest,
		&"brass_beak": brass_beak,
		&"field_union": field_union,
	}

	var baseline := Node3D.new()
	baseline.name = "BaselineBookProps"
	_scenario_identity_root.add_child(baseline)
	for index in 5:
		_add_box(baseline, "BaselineBinder_%02d" % index, Vector3(0.48, 0.62, 0.24), center + Vector3(-1.35 + index * 0.67, 1.15, 0.50), Color("66777a") if index % 2 == 0 else Color("9a875d"), 0.82)

	var harvest := Node3D.new()
	harvest.name = "HarvestSurgeProps"
	_scenario_identity_root.add_child(harvest)
	for index in 4:
		var sack := _add_sphere(harvest, "HarvestSack_%02d" % index, center + Vector3(-1.20 + index * 0.80, 1.08, 0.52), Vector3(0.35, 0.48, 0.28), Color("c29a56"), 10, 6)
		sack.rotation_degrees.z = -7.0 + index * 4.0
	_add_box(harvest, "HarvestDispatchArrow", Vector3(2.75, 0.12, 0.18), center + Vector3(0.0, 0.43, 0.54), Color("e0b34f"), 0.36, 0.20)

	var audit := Node3D.new()
	audit.name = "ShellAuditProps"
	_scenario_identity_root.add_child(audit)
	for index in 4:
		var lamp := _add_cylinder(audit, "AuditLamp_%02d" % index, center + Vector3(-1.20 + index * 0.80, 1.15, 0.52), 0.22, 0.45, Color("74b8c8"), 0.34)
		lamp.material_override = _emissive_material(Color("74b8c8"), 0.72)
	_add_box(audit, "AuditEvidenceTray", Vector3(2.95, 0.10, 0.46), center + Vector3(0.0, 0.91, 0.50), Color("8ba3aa"), 0.46, 0.18)

	var walkout := Node3D.new()
	walkout.name = "FlockWalkoutProps"
	_scenario_identity_root.add_child(walkout)
	for index in 5:
		var placard_x := -1.45 + index * 0.72
		_add_box(walkout, "WalkoutPlacard_%02d" % index, Vector3(0.54, 0.44, 0.08), center + Vector3(placard_x, 1.28 + (index % 2) * 0.16, 0.56), Color("b96b55") if index % 2 == 0 else Color("79a98f"), 0.76)
		_add_box(walkout, "WalkoutHandle_%02d" % index, Vector3(0.06, 0.66, 0.06), center + Vector3(placard_x, 0.88, 0.54), Color("806044"), 0.82)

	var margin := Node3D.new()
	margin.name = "ThinMarginProps"
	_scenario_identity_root.add_child(margin)
	for index in 6:
		_add_box(margin, "MarginLedger_%02d" % index, Vector3(0.42, 0.12, 0.56), center + Vector3(-1.25 + index * 0.50, 0.98 + index * 0.035, 0.52), Color("b98f52") if index % 2 == 0 else Color("6f7a70"), 0.78)
	_add_box(margin, "MarginRedLine", Vector3(3.0, 0.06, 0.08), center + Vector3(0.0, 1.42, 0.59), Color("c45f52"), 0.70)

	var fox := Node3D.new()
	fox.name = "FoxSeasonProps"
	_scenario_identity_root.add_child(fox)
	for index in 3:
		var beacon := _add_cylinder(fox, "FoxBeacon_%02d" % index, center + Vector3(-1.0 + index, 1.14, 0.53), 0.24, 0.42, Color("d36b4d"), 0.32)
		beacon.material_override = _emissive_material(Color("d36b4d"), 0.62)
	_add_box(fox, "FoxWindowWatch", Vector3(3.1, 0.12, 0.22), center + Vector3(0.0, 0.92, 0.50), Color("434f4d"), 0.62)

	var credit := Node3D.new()
	credit.name = "CreditScrambleProps"
	_scenario_identity_root.add_child(credit)
	for index in 4:
		_add_box(credit, "CreditPressCard_%02d" % index, Vector3(0.58, 0.42, 0.08), center + Vector3(-1.15 + index * 0.76, 1.17 + (index % 2) * 0.12, 0.56), Color("e0d6bb"), 0.76)
	_add_cylinder(credit, "CreditCameraLens", center + Vector3(0.0, 0.88, 0.56), 0.30, 0.26, Color("3b454a"), 0.66)

	_scenario_prop_roots = {
		&"baseline_book": baseline,
		&"harvest_surge": harvest,
		&"shell_audit": audit,
		&"flock_walkout": walkout,
		&"thin_margin": margin,
		&"fox_season": fox,
		&"credit_scramble": credit,
	}
	_scenario_identity_id = &"baseline_book"
	_apply_scenario_identity({})
	apply_career_profile(_career_profile)
	apply_scenario_mastery(_scenario_mastery_snapshot)


func apply_career_profile(profile: Dictionary) -> void:
	_career_profile = profile.duplicate(true)
	if _coop_identity_label == null:
		return
	_coop_identity_label.text = "%s  •  %s" % [
		String(profile.get("label", "OPEN NEST CO-OP")).to_upper(),
		String(profile.get("emblem", "OPEN WING")).to_upper(),
	]
	_coop_identity_label.modulate = Color(String(profile.get("color", "73b5a7")))
	_coop_identity_label.set_meta("career_identity_id", String(profile.get("id", "open_nest")))
	_coop_identity_label.set_meta("promise", String(profile.get("promise", "")))
	_coop_identity_label.set_meta("ritual", String(profile.get("ritual", "")))
	_coop_identity_label.set_meta("signature_prop", String(profile.get("prop", "")))
	var profile_id := StringName(String(profile.get("id", "open_nest")))
	for identity_id in _coop_identity_prop_roots:
		var prop_root := _coop_identity_prop_roots[identity_id] as Node3D
		if prop_root != null:
			prop_root.visible = StringName(identity_id) == profile_id
	EnvironmentalSignageScript.refit_label(_coop_identity_label)


func apply_scenario_mastery(snapshot: Dictionary) -> void:
	_scenario_mastery_snapshot = snapshot.duplicate(true)
	if _scenario_mastery_label == null:
		return
	var current_value: Variant = snapshot.get("current_scenario_mastery", snapshot)
	var current := current_value as Dictionary if current_value is Dictionary else {}
	var earned := clampi(int(current.get("earned_count", 0)), 0, 3)
	var marks := ""
	for stamp_index in 3:
		marks += "●" if stamp_index < earned else "○"
	_scenario_mastery_label.text = "SCENARIO STAMPS  %s" % marks
	_scenario_mastery_label.modulate = Color("f0c76a") if earned == 3 else Color("b9c8c4")
	_scenario_mastery_label.set_meta("earned_count", earned)
	_scenario_mastery_label.set_meta("total_count", 3)
	_scenario_mastery_label.set_meta("detail", String(current.get(
		"next_stamp_detail",
		"Clear this scenario to begin its mastery card.",
	)))
	EnvironmentalSignageScript.refit_label(_scenario_mastery_label)


func _apply_scenario_identity(snapshot: Dictionary) -> void:
	if _scenario_identity_root == null or not is_instance_valid(_scenario_identity_root):
		return
	var docket_value: Variant = snapshot.get("case_docket", {})
	var docket := docket_value as Dictionary if docket_value is Dictionary else {}
	var scenario_value: Variant = docket.get("scenario", {})
	var scenario := scenario_value as Dictionary if scenario_value is Dictionary else {}
	var next_id := StringName(String(scenario.get("id", _scenario_identity_id)))
	if next_id not in _scenario_prop_roots:
		next_id = &"baseline_book"
	_scenario_identity_id = next_id
	var hearing_value: Variant = docket.get("final_hearing", {})
	var hearing := hearing_value as Dictionary if hearing_value is Dictionary else {}
	var hearing_resolved := bool(hearing.get("resolved", false))
	if _scenario_charter_root != null:
		_scenario_charter_root.visible = hearing_resolved
	if hearing_resolved and _scenario_charter_label != null:
		_scenario_charter_label.text = "PERMANENT RULE\n%s" % String(
			hearing.get("option_label", "FILED CHARTER")
		).to_upper()
		_scenario_charter_label.set_meta("final_hearing_option_id", String(hearing.get("option_id", "")))
		EnvironmentalSignageScript.refit_label(_scenario_charter_label)
	for id_value: Variant in _scenario_prop_roots:
		var prop_root := _scenario_prop_roots[id_value] as Node3D
		if prop_root != null:
			prop_root.visible = StringName(id_value) == _scenario_identity_id
	if _scenario_identity_label == null:
		return
	match _scenario_identity_id:
		&"harvest_surge":
			_scenario_identity_label.text = "HARVEST SURGE\nOUTPUT WINDOW"
			_scenario_identity_label.modulate = Color("f0c76a")
		&"shell_audit":
			_scenario_identity_label.text = "SHELL AUDIT\nPROVE EVERY EGG"
			_scenario_identity_label.modulate = Color("8bd9e8")
		&"flock_walkout":
			_scenario_identity_label.text = "FLOCK WALKOUT\nLABOR WATCH"
			_scenario_identity_label.modulate = Color("9cd5ad")
		&"thin_margin":
			_scenario_identity_label.text = "THIN MARGIN\nEVERY CENT VISIBLE"
			_scenario_identity_label.modulate = Color("e0b96b")
		&"fox_season":
			_scenario_identity_label.text = "FOX SEASON\nPROTECT, DON'T POLICE"
			_scenario_identity_label.modulate = Color("e58a67")
		&"credit_scramble":
			_scenario_identity_label.text = "CREDIT SCRAMBLE\nNAME THE WORK"
			_scenario_identity_label.modulate = Color("d8ca8c")
		_:
			_scenario_identity_label.text = "BASELINE BOOK\nBALANCED INTAKE"
			_scenario_identity_label.modulate = Color("d8e7dc")
	EnvironmentalSignageScript.refit_label(_scenario_identity_label)
	_scenario_identity_label.set_meta("scenario_id", String(_scenario_identity_id))


func _build_optional_visuals_immediately() -> void:
	if _lazy_hidden_optional_visuals:
		_optional_visual_build_index = OPTIONAL_VISUAL_BUILD_COUNT
		_optional_visuals_ready = true
		_optional_visual_build_completed_msec = Time.get_ticks_msec()
		return
	while _optional_visual_build_index < OPTIONAL_VISUAL_BUILD_COUNT:
		_build_optional_visual(_optional_visual_build_index)
		_optional_visual_build_index += 1
	_optional_visuals_ready = true
	_optional_visual_build_completed_msec = Time.get_ticks_msec()


func _build_optional_visuals_staged(generation: int) -> void:
	# Let Office finish its UI, title card, and first diagnostic snapshot before
	# consuming another frame. Each later facility is an independent frame so a
	# mature campus never creates one multi-second main-thread stall.
	await get_tree().process_frame
	if _lazy_hidden_optional_visuals:
		if generation != _optional_visual_build_generation or not is_inside_tree():
			return
		_optional_visual_build_index = OPTIONAL_VISUAL_BUILD_COUNT
		_optional_visuals_ready = true
		_optional_visual_build_completed_msec = Time.get_ticks_msec()
		optional_visuals_finished.emit()
		return
	while (
		generation == _optional_visual_build_generation
		and is_inside_tree()
		and _optional_visual_build_index < OPTIONAL_VISUAL_BUILD_COUNT
	):
		var build_index := _optional_visual_build_index
		_build_optional_visual(build_index)
		_optional_visual_build_index += 1
		_apply_latest_snapshot_to_optional_visual(build_index)
		_rebuild_campus_presentation()
		await get_tree().process_frame
	if generation != _optional_visual_build_generation or not is_inside_tree():
		return
	_optional_visuals_ready = true
	_optional_visual_build_completed_msec = Time.get_ticks_msec()
	_apply_office_physical_presentation_state()
	optional_visuals_finished.emit()


func _build_optional_visual(build_index: int) -> void:
	if _optional_visual_built_indices.has(build_index):
		return
	var started_msec := Time.get_ticks_msec()
	var timing_name := "unknown_%d" % build_index
	match build_index:
		0:
			timing_name = "shell_quality_lab"
			_build_shell_quality_lab_visual()
		1:
			timing_name = "packing_annex"
			_build_packing_annex_visual()
		2:
			timing_name = "records_annex"
			_build_records_annex_visual()
		3:
			timing_name = "farm_mutual_service_coop"
			_build_farm_mutual_service_coop_visual()
		4:
			timing_name = "farm_mutual_negotiation_room"
			_build_farm_mutual_negotiation_room_visual()
		5:
			timing_name = "farm_mutual_contract_board"
			_build_farm_mutual_contract_board_visual()
		6:
			timing_name = "care_campus_spine"
			_build_care_campus_spine()
		7:
			timing_name = "wellness_nest"
			_build_wellness_nest_visual()
		8:
			timing_name = "training_roost"
			_build_training_roost_visual()
		9:
			timing_name = "farmer_relations_gallery"
			_build_farmer_relations_gallery_visual()
		10:
			timing_name = "operations_campus_spine"
			_build_operations_campus_spine()
		11:
			timing_name = "rooster_operations_office"
			_build_rooster_operations_office_visual()
		12:
			timing_name = "it_coop"
			_build_it_coop_visual()
		13:
			timing_name = "flock_relations_office"
			_build_flock_relations_office_visual()
		14:
			timing_name = "feed_procurement_coop"
			_build_feed_procurement_coop_visual()
		15:
			timing_name = "farmgate_dispatch_depot"
			_build_farmgate_dispatch_depot_visual()
		16:
			timing_name = "campus_expansion"
			_build_campus_expansion_visual()
		17:
			timing_name = "campus_portfolio"
			_build_campus_portfolio_visual()
	_optional_visual_build_timings[timing_name] = maxi(
		0,
		Time.get_ticks_msec() - started_msec,
	)
	_optional_visual_built_indices[build_index] = true
	_optional_visual_instantiated_count += 1


func _ensure_required_optional_visuals(snapshot: Dictionary) -> bool:
	var built_any := false
	for build_index in OPTIONAL_VISUAL_BUILD_COUNT:
		if (
			_optional_visual_built_indices.has(build_index)
			or not _optional_visual_required(build_index)
		):
			continue
		_build_optional_visual(build_index)
		_apply_latest_snapshot_to_optional_visual(build_index)
		built_any = true
	if built_any:
		_optional_visual_build_completed_msec = Time.get_ticks_msec()
		# Lazy residency can grow after the initial boot gate; republish the
		# observability signal without changing the gate's ready state.
		optional_visuals_finished.emit()
	return built_any


func _optional_visual_required(build_index: int) -> bool:
	var entries := _campus_presentation.get("entries_by_id", {}) as Dictionary
	var presentation_ids: Array[StringName] = []
	match build_index:
		0: presentation_ids = [CANDLING_REWORK_BAY_ID]
		1: presentation_ids = [PACKING_ANNEX_ID]
		2: presentation_ids = [RECORDS_ANNEX_ID]
		3: presentation_ids = [FARM_MUTUAL_SERVICE_COOP_ID]
		4: presentation_ids = [FARM_MUTUAL_NEGOTIATION_ROOM_ID]
		5: presentation_ids = [FARM_MUTUAL_CONTRACT_BOARD_PRESENTATION_ID]
		6: presentation_ids = [CARE_CAMPUS_SPINE_PRESENTATION_ID]
		7: presentation_ids = [WELLNESS_NEST_ID]
		8: presentation_ids = [TRAINING_ROOST_ID]
		9: presentation_ids = [FARMER_RELATIONS_GALLERY_ID]
		10: presentation_ids = [OPERATIONS_CAMPUS_SPINE_PRESENTATION_ID]
		11: presentation_ids = [ROOSTER_OPERATIONS_OFFICE_ID]
		12: presentation_ids = [IT_COOP_ID]
		13: presentation_ids = [FLOCK_RELATIONS_OFFICE_ID]
		14: presentation_ids = [FEED_PROCUREMENT_COOP_ID]
		15: presentation_ids = [FARMGATE_DISPATCH_DEPOT_ID]
		16: presentation_ids = [NORTH_MEADOW_PRESENTATION_ID]
		17:
			presentation_ids = [
				ORCHARD_ROW_PRESENTATION_ID,
				CREEKSIDE_YARD_PRESENTATION_ID,
				PORTFOLIO_SERVICE_TRUNK_PRESENTATION_ID,
			]
	for presentation_id: StringName in presentation_ids:
		var entry := entries.get(presentation_id, entries.get(String(presentation_id), {})) as Dictionary
		var state := StringName(String(entry.get("state", CAMPUS_PRESENTATION_HIDDEN)))
		if state in [
			CAMPUS_PRESENTATION_PINNED,
			CAMPUS_PRESENTATION_OWNED,
		]:
			return true
	return false


func _apply_latest_snapshot_to_optional_visual(build_index: int) -> void:
	if _last_snapshot.is_empty():
		return
	var root_node: Node = null
	match build_index:
		0: root_node = shell_quality_lab_visual
		1: root_node = packing_annex_visual
		2: root_node = records_annex_visual
		3: root_node = farm_mutual_service_coop_visual
		4: root_node = farm_mutual_negotiation_room_visual
		5: root_node = farm_mutual_contract_board_visual
		7: root_node = wellness_nest_visual
		8: root_node = training_roost_visual
		9: root_node = farmer_relations_gallery_visual
		11: root_node = rooster_operations_office_visual
		12: root_node = it_coop_visual
		13: root_node = flock_relations_office_visual
		14: root_node = feed_procurement_coop_visual
		15: root_node = farmgate_dispatch_depot_visual
		16: root_node = campus_expansion_visual
		17: root_node = campus_portfolio_visual
	if root_node != null and root_node.has_method(&"apply_snapshot"):
		root_node.call(&"apply_snapshot", _last_snapshot)


func _clear_built_roots() -> void:
	_optional_visual_build_generation += 1
	_clear_egg_handoff_feedback()
	_routed_egg_animations.clear()
	_animated_eggs.clear()
	for tween_value in _quality_lamp_tweens.values():
		var lamp_tween := tween_value as Tween
		if lamp_tween != null and lamp_tween.is_valid():
			lamp_tween.kill()
	_sorter_stamp_animations.clear()
	_settled_egg_animations.clear()
	_clutch_recoil_animations.clear()
	if shell_quality_lab_visual != null and is_instance_valid(shell_quality_lab_visual):
		shell_quality_lab_visual.call("clear")
	if packing_annex_visual != null and is_instance_valid(packing_annex_visual):
		packing_annex_visual.call("clear")
	if records_annex_visual != null and is_instance_valid(records_annex_visual):
		records_annex_visual.call("clear")
	if farm_mutual_service_coop_visual != null and is_instance_valid(farm_mutual_service_coop_visual):
		farm_mutual_service_coop_visual.call("clear")
	if farm_mutual_negotiation_room_visual != null and is_instance_valid(farm_mutual_negotiation_room_visual):
		farm_mutual_negotiation_room_visual.call("clear")
	if farm_mutual_contract_board_visual != null and is_instance_valid(farm_mutual_contract_board_visual):
		farm_mutual_contract_board_visual.call("clear")
	if wellness_nest_visual != null and is_instance_valid(wellness_nest_visual):
		wellness_nest_visual.call("clear")
	if training_roost_visual != null and is_instance_valid(training_roost_visual):
		training_roost_visual.call("clear")
	if farmer_relations_gallery_visual != null and is_instance_valid(farmer_relations_gallery_visual):
		farmer_relations_gallery_visual.call("clear")
	if rooster_operations_office_visual != null and is_instance_valid(rooster_operations_office_visual):
		rooster_operations_office_visual.call("clear")
	if it_coop_visual != null and is_instance_valid(it_coop_visual):
		it_coop_visual.call("clear")
	if flock_relations_office_visual != null and is_instance_valid(flock_relations_office_visual):
		flock_relations_office_visual.call("clear")
	if feed_procurement_coop_visual != null and is_instance_valid(feed_procurement_coop_visual):
		feed_procurement_coop_visual.call("clear")
	if farmgate_dispatch_depot_visual != null and is_instance_valid(farmgate_dispatch_depot_visual):
		farmgate_dispatch_depot_visual.call("clear")
	if campus_expansion_visual != null and is_instance_valid(campus_expansion_visual):
		campus_expansion_visual.call("clear")
	if campus_portfolio_visual != null and is_instance_valid(campus_portfolio_visual):
		campus_portfolio_visual.call("clear")
	for built_root in [management_perch_root, egg_collection_root, zone_markers_root, bureau_satire_root, records_archive_root, _scenario_identity_root, shell_quality_lab_visual, packing_annex_visual, records_annex_visual, farm_mutual_service_coop_visual, farm_mutual_negotiation_room_visual, farm_mutual_contract_board_visual, care_campus_spine_root, wellness_nest_visual, training_roost_visual, farmer_relations_gallery_visual, operations_campus_spine_root, rooster_operations_office_visual, it_coop_visual, flock_relations_office_visual, feed_procurement_coop_visual, farmgate_dispatch_depot_visual, campus_expansion_visual, campus_portfolio_visual]:
		if built_root != null and is_instance_valid(built_root):
			built_root.free()
	management_perch_root = null
	egg_collection_root = null
	zone_markers_root = null
	bureau_satire_root = null
	records_archive_root = null
	_scenario_identity_root = null
	_scenario_identity_label = null
	_scenario_charter_root = null
	_scenario_charter_label = null
	_coop_identity_label = null
	_scenario_mastery_label = null
	_scenario_prop_roots.clear()
	_coop_identity_prop_roots.clear()
	shell_quality_lab_visual = null
	packing_annex_visual = null
	records_annex_visual = null
	farm_mutual_service_coop_visual = null
	farm_mutual_negotiation_room_visual = null
	farm_mutual_contract_board_visual = null
	care_campus_spine_root = null
	care_campus_first_bay_root = null
	care_campus_second_bay_root = null
	wellness_nest_visual = null
	training_roost_visual = null
	farmer_relations_gallery_visual = null
	operations_campus_spine_root = null
	operations_campus_first_bay_root = null
	operations_campus_second_bay_root = null
	rooster_operations_office_visual = null
	it_coop_visual = null
	flock_relations_office_visual = null
	feed_procurement_coop_visual = null
	farmgate_dispatch_depot_visual = null
	campus_expansion_visual = null
	campus_portfolio_visual = null
	_metrics_label = null
	_intake_status_label = null
	_claim_closure_label = null
	_perch_screen_material = null
	_rail_glow_material = null
	_quality_lamps.clear()
	_quality_lamp_materials.clear()
	_quality_lamp_tweens.clear()
	_grading_receipt_slots.clear()
	_grading_receipt_queue.clear()
	_grading_receipt_pool = null
	_grading_receipt_label = null
	_career_trophy_slots.clear()
	_career_trophy_label = null
	_grading_receipt_quality_stripe = null
	_grading_receipt_active = false
	_grading_receipt_elapsed = 0.0
	_grading_receipt_slot_index = -1
	_clutch_slots.clear()
	_clutch_slot_markers.clear()
	_clutch_cup_batches.clear()
	_settled_clutch_eggs.clear()
	_clutch_recoil_animations.clear()
	_presentation_clutch_root = null
	_cart_clutch_root = null
	_collection_cart_basket = null
	_surplus_marker_root = null
	_surplus_label = null
	_archive_story_content = null
	_intake_story_content = null
	_records_zone = null
	_west_perch_04_zone = null
	_west_perch_05_zone = null
	_clutch_egg_mesh = null
	_clutch_cup_mesh = null
	_displayed_clutch_day = -1
	_desired_clutch_counts = {&"sound": 0, &"golden": 0, &"cracked": 0}
	_pickup_points.clear()
	_zone_glows.clear()
	_built = false


func _build_shell_quality_lab_visual() -> void:
	shell_quality_lab_visual = (load(ShellQualityLabVisualScript) as Script).new() as Node3D
	shell_quality_lab_visual.name = "ShellQualityLabVisual"
	add_child(shell_quality_lab_visual)
	shell_quality_lab_visual.call("build")


func _build_packing_annex_visual() -> void:
	packing_annex_visual = (load(PackingAnnexVisualScript) as Script).new() as Node3D
	packing_annex_visual.name = "PackingAnnexVisual"
	add_child(packing_annex_visual)
	packing_annex_visual.call("build")


func _build_records_annex_visual() -> void:
	records_annex_visual = (load(RecordsAnnexVisualScript) as Script).new() as Node3D
	records_annex_visual.name = "RecordsAnnexVisual"
	add_child(records_annex_visual)
	records_annex_visual.call("build")


func _build_farm_mutual_service_coop_visual() -> void:
	farm_mutual_service_coop_visual = (load(FarmMutualServiceCoopVisualScript) as Script).new() as Node3D
	farm_mutual_service_coop_visual.name = "FarmMutualServiceCoopVisual"
	add_child(farm_mutual_service_coop_visual)
	farm_mutual_service_coop_visual.call("build")


func _build_farm_mutual_negotiation_room_visual() -> void:
	farm_mutual_negotiation_room_visual = (load(FarmMutualNegotiationRoomVisualScript) as Script).new() as Node3D
	farm_mutual_negotiation_room_visual.name = "FarmMutualNegotiationRoomVisual"
	add_child(farm_mutual_negotiation_room_visual)
	farm_mutual_negotiation_room_visual.call("build")


func _build_farm_mutual_contract_board_visual() -> void:
	farm_mutual_contract_board_visual = (load(FarmMutualContractBoardVisualScript) as Script).new() as Node3D
	farm_mutual_contract_board_visual.name = "FarmMutualContractBoardVisual"
	add_child(farm_mutual_contract_board_visual)
	farm_mutual_contract_board_visual.call("build")


func _build_campus_spine_bay(
		parent: Node3D,
		bay_name: String,
		footprint: Rect2,
		walk_name: String,
		edge_name: String,
		walk_color: Color,
		edge_color: Color,
		walk_roughness: float,
) -> Node3D:
	var bay_root := Node3D.new()
	bay_root.name = bay_name
	bay_root.set_meta(&"visual_only", true)
	bay_root.set_meta(&"collision_free", true)
	bay_root.set_meta(&"navigation_free", true)
	bay_root.set_meta(&"declared_footprint", footprint)
	parent.add_child(bay_root)
	var center := Vector3(footprint.get_center().x, -0.055, footprint.get_center().y)
	_add_box(
		bay_root,
		walk_name,
		Vector3(footprint.size.x, 0.12, footprint.size.y),
		center,
		walk_color,
		walk_roughness,
	)
	for edge_x: float in [footprint.position.x + 0.08, footprint.end.x - 0.08]:
		_add_box(
			bay_root,
			edge_name,
			Vector3(0.035, 0.018, maxf(0.0, footprint.size.y - 0.10)),
			Vector3(edge_x, 0.014, center.z),
			edge_color,
			0.48,
			0.42,
		)
	return bay_root


func _build_care_campus_spine() -> void:
	care_campus_spine_root = Node3D.new()
	care_campus_spine_root.name = "CareCampusSpine"
	care_campus_spine_root.set_meta(&"visual_only", true)
	care_campus_spine_root.set_meta(&"collision_free", true)
	care_campus_spine_root.set_meta(&"navigation_free", true)
	care_campus_spine_root.set_meta(&"declared_footprint", CARE_CAMPUS_SPINE_FOOTPRINT)
	care_campus_spine_root.set_meta(
		&"serves_facilities",
		[&"wellness_nest_room", &"training_roost", &"farmer_relations_gallery"],
	)
	add_child(care_campus_spine_root)
	care_campus_first_bay_root = _build_campus_spine_bay(
		care_campus_spine_root,
		"CareCampusFirstBay",
		CARE_CAMPUS_FIRST_BAY_FOOTPRINT,
		"CareCampusConnectedWalk",
		"CareCampusBrassEdge",
		Color("58625e"),
		Color("b6944c"),
		0.94,
	)
	care_campus_second_bay_root = _build_campus_spine_bay(
		care_campus_spine_root,
		"CareCampusSecondBay",
		CARE_CAMPUS_SECOND_BAY_FOOTPRINT,
		"CareCampusConnectedWalk",
		"CareCampusBrassEdge",
		Color("58625e"),
		Color("b6944c"),
		0.94,
	)
	for bay_index in 6:
		var bay_z := 10.95 + bay_index * 3.0
		var bay_root := (
			care_campus_first_bay_root
			if CARE_CAMPUS_FIRST_BAY_FOOTPRINT.has_point(Vector2(10.80, bay_z)) else
			care_campus_second_bay_root
		)
		_add_box(
			bay_root,
			"CareCampusWayfindingInlay_%02d" % (bay_index + 1),
			Vector3(0.54, 0.018, 0.055),
			Vector3(CARE_CAMPUS_SPINE_FOOTPRINT.get_center().x, 0.015, bay_z),
			Color("d7ccb0"),
			0.92,
		)


func _build_wellness_nest_visual() -> void:
	wellness_nest_visual = (load(WellnessNestVisualScript) as Script).new() as Node3D
	wellness_nest_visual.name = "WellnessNestVisual"
	add_child(wellness_nest_visual)
	wellness_nest_visual.call("build")


func _build_training_roost_visual() -> void:
	training_roost_visual = (load(TrainingRoostVisualScript) as Script).new() as Node3D
	training_roost_visual.name = "TrainingRoostVisual"
	add_child(training_roost_visual)
	training_roost_visual.call("build")


func _build_farmer_relations_gallery_visual() -> void:
	farmer_relations_gallery_visual = (load(FarmerRelationsGalleryVisualScript) as Script).new() as Node3D
	farmer_relations_gallery_visual.name = "FarmerRelationsGalleryVisual"
	add_child(farmer_relations_gallery_visual)
	farmer_relations_gallery_visual.call("build")


func _build_operations_campus_spine() -> void:
	operations_campus_spine_root = Node3D.new()
	operations_campus_spine_root.name = "OperationsCampusSpine"
	operations_campus_spine_root.set_meta(&"visual_only", true)
	operations_campus_spine_root.set_meta(&"collision_free", true)
	operations_campus_spine_root.set_meta(&"navigation_free", true)
	operations_campus_spine_root.set_meta(&"declared_footprint", OPERATIONS_CAMPUS_SPINE_FOOTPRINT)
	operations_campus_spine_root.set_meta(&"connects_from", &"care_campus_spine")
	operations_campus_spine_root.set_meta(
		&"serves_facilities",
		[&"rooster_operations_office", &"it_coop", &"flock_relations_office", &"feed_procurement_coop"],
	)
	add_child(operations_campus_spine_root)
	operations_campus_first_bay_root = _build_campus_spine_bay(
		operations_campus_spine_root,
		"OperationsCampusFirstBay",
		OPERATIONS_CAMPUS_FIRST_BAY_FOOTPRINT,
		"OperationsCampusConnectedWalk",
		"OperationsCampusBrassEdge",
		Color("46565a"),
		Color("ad904d"),
		0.91,
	)
	operations_campus_second_bay_root = _build_campus_spine_bay(
		operations_campus_spine_root,
		"OperationsCampusSecondBay",
		OPERATIONS_CAMPUS_SECOND_BAY_FOOTPRINT,
		"OperationsCampusConnectedWalk",
		"OperationsCampusBrassEdge",
		Color("46565a"),
		Color("ad904d"),
		0.91,
	)
	# This transverse brass threshold makes the care-to-operations seam legible
	# as one continuous campus walk instead of two disconnected floor slabs.
	_add_box(
		operations_campus_first_bay_root,
		"CareOperationsThreshold",
		Vector3(0.78, 0.022, 0.045),
		Vector3(
			OPERATIONS_CAMPUS_SPINE_FOOTPRINT.get_center().x,
			0.017,
			OPERATIONS_CAMPUS_SPINE_FOOTPRINT.position.y + 0.025,
		),
		Color("c5a45b"),
		0.42,
		0.48,
	)
	for inlay_index in 4:
		var inlay_z := 29.95 + inlay_index * 3.0
		var bay_root := (
			operations_campus_first_bay_root
			if OPERATIONS_CAMPUS_FIRST_BAY_FOOTPRINT.has_point(Vector2(10.80, inlay_z)) else
			operations_campus_second_bay_root
		)
		_add_box(
			bay_root,
			"OperationsCampusWayfindingInlay_%02d" % (inlay_index + 1),
			Vector3(0.54, 0.018, 0.055),
			Vector3(OPERATIONS_CAMPUS_SPINE_FOOTPRINT.get_center().x, 0.015, inlay_z),
			Color("d3c8aa"),
			0.92,
		)


func _build_rooster_operations_office_visual() -> void:
	rooster_operations_office_visual = (load(RoosterOperationsOfficeVisualScript) as Script).new() as Node3D
	rooster_operations_office_visual.name = "RoosterOperationsOfficeVisual"
	add_child(rooster_operations_office_visual)
	rooster_operations_office_visual.call("build")


func _build_it_coop_visual() -> void:
	it_coop_visual = (load(ITCoopVisualScript) as Script).new() as Node3D
	it_coop_visual.name = "ITCoopVisual"
	add_child(it_coop_visual)
	it_coop_visual.call("build")


func _build_flock_relations_office_visual() -> void:
	flock_relations_office_visual = (load(FlockRelationsOfficeVisualScript) as Script).new() as Node3D
	flock_relations_office_visual.name = "FlockRelationsOfficeVisual"
	add_child(flock_relations_office_visual)
	flock_relations_office_visual.call("build")


func _build_feed_procurement_coop_visual() -> void:
	feed_procurement_coop_visual = (load(FeedProcurementCoopVisualScript) as Script).new() as Node3D
	feed_procurement_coop_visual.name = "FeedProcurementCoopVisual"
	add_child(feed_procurement_coop_visual)
	feed_procurement_coop_visual.call("build")


func _build_farmgate_dispatch_depot_visual() -> void:
	farmgate_dispatch_depot_visual = (load(FarmgateDispatchDepotVisualScript) as Script).new() as Node3D
	farmgate_dispatch_depot_visual.name = "FarmgateDispatchDepotVisual"
	add_child(farmgate_dispatch_depot_visual)
	farmgate_dispatch_depot_visual.call("build")


func _build_campus_expansion_visual() -> void:
	campus_expansion_visual = CampusExpansionVisualScript.new() as Node3D
	campus_expansion_visual.name = "CampusExpansionVisual"
	add_child(campus_expansion_visual)
	campus_expansion_visual.call("build")


func _build_campus_portfolio_visual() -> void:
	campus_portfolio_visual = CampusPortfolioVisualScript.new() as Node3D
	campus_portfolio_visual.name = "CampusPortfolioVisual"
	add_child(campus_portfolio_visual)
	campus_portfolio_visual.call("build")


func _build_career_trophy_shelf() -> void:
	_career_trophy_slots.clear()
	var shelf_center := PERCH_CENTER + Vector3(0.0, 3.80, 0.70)
	_add_box(
		management_perch_root,
		"CareerTrophyShelf",
		Vector3(3.62, 0.96, 0.10),
		shelf_center,
		Color("26383a"),
		0.72,
		0.12,
	)
	for ledge_index in 2:
		_add_box(
			management_perch_root,
			"CareerTrophyLedge_%02d" % ledge_index,
			Vector3(3.50, 0.08, 0.34),
			shelf_center + Vector3(0.0, -0.20 + ledge_index * 0.41, 0.10),
			Color("74583d"),
			0.46,
			0.20,
		)
	for slot_index in 12:
		var column := slot_index % 6
		var row := slot_index / 6
		var slot_position := shelf_center + Vector3(
			-1.42 + column * 0.57,
			-0.07 + row * 0.41,
			0.22,
		)
		_add_cylinder(
			management_perch_root,
			"CareerTrophyPlinth_%02d" % (slot_index + 1),
			slot_position + Vector3(0.0, -0.10, 0.0),
			0.105,
			0.055,
			Color("b28b45"),
			0.36,
		)
		var trophy := _add_egg(
			management_perch_root,
			"CareerTrophy_%02d" % (slot_index + 1),
			slot_position,
			Color("465055"),
		)
		trophy.scale = Vector3(0.12, 0.17, 0.12)
		trophy.set_meta("commendation_slot", slot_index)
		_career_trophy_slots.append(trophy)
	_career_trophy_label = _add_mounted_label(
		management_perch_root,
		"CareerTrophyLabel",
		"CAREER FILE  /  0 OF 12",
		shelf_center + Vector3(0.0, -0.39, 0.18),
		Vector2(2.82, 0.22),
		Color("303b3e"),
		Color("e5dcc3"),
		Vector3.ZERO,
		13,
		0.0048,
		&"secondary",
		&"shelf",
	)
	set_commendations_snapshot(_commendations_visual_snapshot)


func _build_management_perch() -> void:
	management_perch_root = Node3D.new()
	management_perch_root.name = "RoosterManagementPerch"
	add_child(management_perch_root)

	_add_box(management_perch_root, "PerchRaisedFoundation", Vector3(4.35, 0.22, 1.42), PERCH_CENTER + Vector3(0.0, 0.11, 0.0), Color("3f494c"), 0.72)
	_add_box(management_perch_root, "PerchBrassEdge", Vector3(4.46, 0.10, 0.10), PERCH_CENTER + Vector3(0.0, 0.27, 0.73), Color("b28b45"), 0.32, 0.52)
	_build_career_trophy_shelf()
	var glass_post_positions: Array[Vector3] = []
	for post_x in [-2.08, 0.0, 2.08]:
		glass_post_positions.append(PERCH_CENTER + Vector3(post_x, 1.48, 0.70))
	_add_box_multimesh(management_perch_root, "PerchGlassPostBatch", Vector3(0.09, 2.46, 0.09), glass_post_positions, Color("48575b"), 0.40, 0.52)
	_add_glass_box(management_perch_root, "PerchGlassFrontLeft", Vector3(2.00, 2.20, 0.035), PERCH_CENTER + Vector3(-1.04, 1.46, 0.69))
	_add_glass_box(management_perch_root, "PerchGlassFrontRight", Vector3(2.00, 2.20, 0.035), PERCH_CENTER + Vector3(1.04, 1.46, 0.69))
	for side_x in [-2.10, 2.10]:
		_add_glass_box(management_perch_root, "PerchGlassSide", Vector3(0.035, 2.20, 1.32), PERCH_CENTER + Vector3(side_x, 1.46, 0.0))

	# A luxurious desk with conspicuously little actual paperwork.
	_add_box(management_perch_root, "ExecutivePerchDesk", Vector3(2.55, 0.15, 0.72), PERCH_CENTER + Vector3(0.0, 1.02, 0.05), Color("6f4f39"), 0.58)
	var desk_leg_positions: Array[Vector3] = []
	for leg_x in [-1.12, 1.12]:
		desk_leg_positions.append(PERCH_CENTER + Vector3(leg_x, 0.57, 0.05))
	_add_box_multimesh(management_perch_root, "ExecutiveDeskLegBatch", Vector3(0.13, 0.84, 0.54), desk_leg_positions, Color("4f3d32"), 0.72)
	var monitor_frame_positions: Array[Vector3] = []
	var monitor_screen_positions: Array[Vector3] = []
	for monitor_x in [-0.65, 0.0, 0.65]:
		monitor_frame_positions.append(PERCH_CENTER + Vector3(monitor_x, 1.40, 0.02))
		monitor_screen_positions.append(PERCH_CENTER + Vector3(monitor_x, 1.40, 0.057))
	_add_box_multimesh(
		management_perch_root, "FlockwatchMonitorFrameBatch",
		Vector3(0.56, 0.43, 0.06),
		monitor_frame_positions,
		Color("20292e"), 0.46
	)
	if _perch_screen_material == null:
		_perch_screen_material = _make_emissive_material(Color("77b5a8"), 0.78)
	var monitor_screen_batch := _add_box_multimesh(
		management_perch_root, "FlockwatchMonitorScreenBatch",
		Vector3(0.48, 0.35, 0.018),
		monitor_screen_positions,
		Color("4e8884"), 0.42
	)
	monitor_screen_batch.material_override = _perch_screen_material
	_add_box(management_perch_root, "ExecutiveRoostSeat", Vector3(0.82, 0.16, 0.62), PERCH_CENTER + Vector3(0.0, 0.68, -0.43), Color("283c4d"), 0.66)
	var executive_back := _add_box(management_perch_root, "ExecutiveRoostBack", Vector3(0.94, 1.18, 0.18), PERCH_CENTER + Vector3(0.0, 1.24, -0.67), Color("2d4558"), 0.62)
	executive_back.rotation_degrees.x = -5.0
	_add_cylinder(management_perch_root, "ExecutiveRoostColumn", PERCH_CENTER + Vector3(0.0, 0.36, -0.43), 0.08, 0.54, Color("4f5b5e"), 0.38)
	_add_box(management_perch_root, "ExecutiveRoostFoot", Vector3(0.78, 0.08, 0.12), PERCH_CENTER + Vector3(0.0, 0.10, -0.43), Color("4f5b5e"), 0.38, 0.38)

	var golden_egg := _add_egg(management_perch_root, "ExecutiveGoldenEgg", PERCH_CENTER + Vector3(1.56, 0.75, 0.08), Color("e0b34f"))
	golden_egg.material_override = _material(Color("e0b34f"), 0.24, 0.42)
	_add_cylinder(management_perch_root, "GoldenEggPlinth", PERCH_CENTER + Vector3(1.56, 0.38, 0.08), 0.31, 0.30, Color("67503b"), 0.62)

	# Clamp the dashboard to the perch structure. The former screen had a real
	# frame but no visible support, so its otherwise physical copy still hovered.
	var display_rail_positions: Array[Vector3] = []
	var display_clamp_positions: Array[Vector3] = []
	for support_side in [-1.0, 1.0]:
		display_rail_positions.append(PERCH_CENTER + Vector3(support_side * 1.23, 2.61, 0.705))
		display_clamp_positions.append(PERCH_CENTER + Vector3(support_side * 1.43, 3.02, 0.705))
	_add_box_multimesh(management_perch_root, "FlockwatchDisplayRailBatch", Vector3(0.075, 1.18, 0.075), display_rail_positions, Color("4c5b5b"), 0.46, 0.34)
	_add_box_multimesh(management_perch_root, "FlockwatchDisplayClampBatch", Vector3(0.48, 0.075, 0.085), display_clamp_positions, Color("4c5b5b"), 0.46, 0.34)
	_metrics_label = _add_mounted_label(
		management_perch_root,
		"ManagementYieldBoard",
		"YIELD  000 / 000\nN 02   P 02   A 02\n9:00 AM  ·  LIVE",
		PERCH_CENTER + Vector3(-0.08, 2.63, 0.76),
		Vector2(2.34, 0.82), Color("274447"), Color("c8ddc8"), Vector3.ZERO,
		20, 0.0044, &"secondary", &"screen", true
	)
	var perch_header_beam := _add_box(
		management_perch_root,
		"PerchDepartmentHeaderBeam",
		Vector3(2.56, 0.22, 0.105),
		PERCH_CENTER + Vector3(0.0, 3.25, 0.70),
		Color("3f5152"),
		0.74
	)
	_add_mounted_label(
		perch_header_beam, "PerchTitle", "FLOCKWATCH",
		Vector3(0.0, 0.0, 0.062), Vector2(2.24, 0.16),
		Color("3f5152"), Color("e5dcc3"), Vector3.ZERO,
		16, 0.0062, &"primary", &"destination"
	)

	# Camera and ledger reinforce the surveillance/credit-taking silhouette.
	_add_box(management_perch_root, "FlockSurveillanceArm", Vector3(0.62, 0.07, 0.07), PERCH_CENTER + Vector3(-1.76, 2.70, 0.94), Color("515c60"), 0.40, 0.48)
	var camera := _add_box(management_perch_root, "FlockSurveillanceCamera", Vector3(0.34, 0.25, 0.32), PERCH_CENTER + Vector3(-2.02, 2.61, 1.02), Color("2d373b"), 0.45)
	camera.rotation_degrees.x = -14.0
	_add_cylinder(management_perch_root, "FlockSurveillanceLens", PERCH_CENTER + Vector3(-2.02, 2.55, 1.20), 0.09, 0.12, Color("bd3d37"), 0.26).rotation_degrees.x = 90.0


func _build_egg_collection_chain() -> void:
	egg_collection_root = Node3D.new()
	egg_collection_root.name = "VisibleEggCollectionChain"
	add_child(egg_collection_root)
	_quality_lamps.clear()
	_quality_lamp_materials.clear()
	_quality_lamp_tweens.clear()
	_grading_receipt_slots.clear()
	_grading_receipt_slots.resize(GRADING_RECEIPT_SLOT_COUNT)
	_grading_receipt_slots.fill(null)
	_grading_receipt_queue.clear()
	_build_grading_receipt_pool()
	_rail_glow_material = _make_emissive_material(Color("d8b761"), RAIL_IDLE_ENERGY)
	_rail_glow_material.albedo_color = Color("3f4746")
	_rail_glow_material.roughness = 0.72
	_rail_glow_material.metallic = 0.12

	var row_zs: Array[float] = []
	var tray_rail_positions: Array[Vector3] = []
	for desk_index in _desk_positions.size():
		var desk := _desk_positions[desk_index]
		var pickup := desk + Vector3(1.33, 1.12, 0.70)
		_pickup_points.append(pickup)
		if not row_zs.has(pickup.z):
			row_zs.append(pickup.z)

		# Desktop-side collection nests stay opposite the chair approach.
		_add_box(egg_collection_root, "DeskEggTray_%02d" % desk_index, Vector3(0.76, 0.10, 0.48), pickup, Color("8e6946"), 0.72)
		for rail_x in [-0.33, 0.33]:
			tray_rail_positions.append(pickup + Vector3(rail_x, 0.10, 0.0))
		_add_cylinder(egg_collection_root, "EggLiftTube_%02d" % desk_index, Vector3(pickup.x, (pickup.y + COLLECTION_RAIL_HEIGHT) * 0.5, pickup.z), 0.055, COLLECTION_RAIL_HEIGHT - pickup.y, Color("9aa7a4"), 0.38)
		var status_lamp := _add_sphere(egg_collection_root, "CollectionStatusLamp_%02d" % desk_index, Vector3(pickup.x, COLLECTION_RAIL_HEIGHT, pickup.z), Vector3(0.15, 0.15, 0.15), Color("d7b45e"), 8, 4)
		status_lamp.material_override = _rail_glow_material
	_add_box_multimesh(
		egg_collection_root, "DeskTrayRailBatch", Vector3(0.06, 0.24, 0.50),
		tray_rail_positions, Color("82745a"), 0.64, 0.12
	)

	row_zs.sort()
	for row_index in row_zs.size():
		var row_z := row_zs[row_index]
		# Each row begins at its own westernmost authorized pickup. A fifth-perch
		# purchase therefore extends one rail branch; the sixth completes the pair.
		var start_x := INF
		for pickup: Vector3 in _pickup_points:
			if is_equal_approx(pickup.z, row_z):
				start_x = minf(start_x, pickup.x)
		if is_inf(start_x):
			continue
		_add_rail_segment(egg_collection_root, "OverheadRowRail_%02d" % row_index, Vector3(start_x, COLLECTION_RAIL_HEIGHT, row_z), Vector3(SIDE_MANIFOLD_X, COLLECTION_RAIL_HEIGHT, row_z))

	var forward_z := row_zs.max() as float if not row_zs.is_empty() else 3.70
	_add_rail_segment(egg_collection_root, "EggQualityManifold", Vector3(SIDE_MANIFOLD_X, COLLECTION_RAIL_HEIGHT, forward_z), Vector3(SIDE_MANIFOLD_X, COLLECTION_RAIL_HEIGHT, _presentation_position.z))
	_add_cylinder(egg_collection_root, "PresentationDropTube", Vector3(SIDE_MANIFOLD_X, 1.95, _presentation_position.z), 0.075, 1.38, Color("9aa7a4"), 0.38)
	_add_rail_segment(egg_collection_root, "FarmerCreditRail", Vector3(SIDE_MANIFOLD_X, 1.26, _presentation_position.z), _presentation_position + Vector3.UP * 1.26)

	# Empty carrier collars describe the pneumatic route without pre-populating
	# the office with eggs the flock has not actually laid.
	for carrier_index in 4:
		var carrier_position := Vector3(SIDE_MANIFOLD_X, COLLECTION_RAIL_HEIGHT, 1.10 - carrier_index * 1.70)
		var carrier := _add_cylinder(
			egg_collection_root,
			"EmptyTransitCarrier_%02d" % carrier_index,
			carrier_position,
			0.13,
			0.28,
			Color("667477"),
			0.38
		)
		carrier.rotation_degrees.x = 90.0
		var carrier_lamp := _add_sphere(
			egg_collection_root,
			"TransitCarrierLamp_%02d" % carrier_index,
			carrier_position + Vector3(0.0, 0.14, 0.0),
			Vector3.ONE * 0.055,
			Color("d0aa53"),
			8,
			4
		)
		carrier_lamp.material_override = _rail_glow_material

	_build_sorting_gate()
	_build_collection_cart()
	_build_living_clutch()
	# Tubes, empty carriers, gate lamps, and destination cups explain the chain.
	# Only eggs emitted by the authoritative simulation ever occupy it.


func _build_sorting_gate() -> void:
	var center := _sorting_gate_center()
	var gate := _add_box(egg_collection_root, "ShellIntegrityGate", Vector3(0.62, 0.62, 0.16), center, Color("42575c"), 0.48)
	# A fixed printer body makes the transient grading docket part of the gate.
	_add_box(
		egg_collection_root, "GradingReceiptPrinterMount",
		Vector3(0.20, 0.30, 0.20), center + Vector3(-0.34, 0.02, 0.11),
		Color("56666a"), 0.42, 0.30
	)
	_add_box(
		egg_collection_root, "GradingReceiptPrinterBody",
		Vector3(0.56, 0.45, 0.28), center + Vector3(-0.62, 0.02, 0.20),
		Color("34464a"), 0.48, 0.22
	)
	_add_box(
		egg_collection_root, "GradingReceiptPrinterFace",
		Vector3(0.52, 0.36, 0.026), center + Vector3(-0.62, 0.01, 0.352),
		Color("677579"), 0.58, 0.18
	)
	_add_box(
		egg_collection_root, "GradingReceiptPrinterSlot",
		Vector3(0.48, 0.042, 0.028), center + Vector3(-0.62, -0.12, 0.370),
		Color("14191b"), 0.96
	)
	_add_box(
		egg_collection_root, "GradingReceiptPrinterLip",
		Vector3(0.50, 0.030, 0.055), center + Vector3(-0.62, -0.155, 0.378),
		Color("8a8f8b"), 0.46, 0.28
	)
	var quality_order: Array[StringName] = [&"sound", &"golden", &"cracked"]
	for lamp_index in quality_order.size():
		var quality := quality_order[lamp_index]
		var lamp_color := SemanticColorPaletteScript.quality_color(quality, _color_vision_mode)
		var lamp := _add_sphere(
			egg_collection_root,
			"QualityGateLamp_%d" % lamp_index,
			center + Vector3(-0.19 + lamp_index * 0.19, -0.12, 0.11),
			Vector3.ONE * 0.11,
			lamp_color,
			8,
			4
		)
		var lamp_material := _make_emissive_material(lamp_color, SORTER_LAMP_IDLE_ENERGY)
		lamp.material_override = lamp_material
		_quality_lamps[quality] = lamp
		_quality_lamp_materials[quality] = lamp_material
		var bezel := MeshInstance3D.new()
		bezel.name = "QualityLampBezel_%d" % lamp_index
		bezel.mesh = OfficePropGeometry.pot_rim()
		bezel.scale = Vector3.ONE * 0.071
		bezel.rotation_degrees.x = 90.0
		bezel.position = lamp.position + Vector3(0.0, 0.0, -0.025)
		bezel.material_override = _material(Color("b4b9a8"), 0.36, 1.0)
		bezel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		egg_collection_root.add_child(bezel)
	_add_mounted_label(
		gate, "ShellIntegrityLabel", "GRADE  /  CREDIT",
		Vector3(0.0, 0.17, 0.087), Vector2(0.52, 0.18),
		Color("34494e"), Color("e7ddc2"), Vector3.ZERO,
		11, 0.0026, &"utility", &"machine"
	)


func _build_collection_cart() -> void:
	var cart_center := COLLECTION_CART_CENTER
	_collection_cart_basket = _add_box(egg_collection_root, "EggCollectionCartBasket", Vector3(0.85, 0.55, 1.05), cart_center + Vector3(0.0, 0.66, 0.0), Color("a07449"), 0.72)
	# One opaque mesh: open slatted crate with a real interior, rather than a
	# solid cube. Keep the basket's origin/bounds for its surplus sign and eggs.
	var crate := SurfaceTool.new()
	crate.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pieces: Array[Dictionary] = [{"size": Vector3(0.85, 0.06, 1.05), "at": Vector3(0, -0.245, 0)}]
	for side in [-1.0, 1.0]:
		for row in 3:
			pieces.append({"size": Vector3(0.85, 0.12, 0.04), "at": Vector3(0, -0.19 + row * 0.18, side * 0.505)})
			pieces.append({"size": Vector3(0.04, 0.12, 0.97), "at": Vector3(side * 0.405, -0.19 + row * 0.18, 0)})
		for end in [-1.0, 1.0]:
			pieces.append({"size": Vector3(0.075, 0.55, 0.075), "at": Vector3(side * 0.3875, 0, end * 0.4875)})
		pieces.append({"size": Vector3(0.85, 0.045, 0.065), "at": Vector3(0, 0.2525, side * 0.4925)})
		pieces.append({"size": Vector3(0.065, 0.045, 0.92), "at": Vector3(side * 0.3925, 0.2525, 0)})
	for piece in pieces:
		crate.append_from(ProceduralPrimitiveCache.box(piece.size), 0, Transform3D(Basis.IDENTITY, piece.at))
	_collection_cart_basket.mesh = crate.commit()
	_collection_cart_basket.material_override = OfficeSurfaceFinish.material(&"wood", Color("947149"), 1.5)
	_add_box(egg_collection_root, "EggCartChassis", Vector3(0.88, 0.075, 1.08), cart_center + Vector3(0, 0.355, 0), Color("34494d"), 0.62)
	for side in [-1.0, 1.0]:
		_add_box(egg_collection_root, "EggCartHandlePost", Vector3(0.055, 0.52, 0.055), cart_center + Vector3(side * 0.33, 0.94, -0.56), Color("555f60"), 0.52)
	_add_box(egg_collection_root, "EggCollectionCartHandle", Vector3(0.72, 0.08, 0.08), cart_center + Vector3(0.0, 1.22, -0.56), Color("555f60"), 0.42, 0.38)
	var wheel_transforms: Array[Transform3D] = []
	for wheel_z in [-0.39, 0.39]:
		for wheel_x in [-0.36, 0.36]:
			wheel_transforms.append(Transform3D(
				Basis.from_euler(Vector3(0.0, 0.0, deg_to_rad(90.0))),
				cart_center + Vector3(wheel_x, 0.26, wheel_z)
			))
	_add_cylinder_multimesh(
		egg_collection_root, "EggCartWheelBatch", 0.14, 0.08,
		wheel_transforms, Color("202628"), 0.90
	)


func _build_living_clutch() -> void:
	_clutch_slots.clear()
	_clutch_slot_markers.clear()
	_clutch_cup_batches.clear()
	_settled_clutch_eggs.clear()
	_clutch_recoil_animations.clear()
	_displayed_clutch_day = -1
	_desired_clutch_counts = {&"sound": 0, &"golden": 0, &"cracked": 0}

	_clutch_egg_mesh = _build_tapered_egg_mesh()
	_clutch_cup_mesh = OfficePropGeometry.egg_cup()

	_presentation_clutch_root = Node3D.new()
	_presentation_clutch_root.name = "PresentationLivingClutch"
	_presentation_clutch_root.position = _presentation_position
	egg_collection_root.add_child(_presentation_clutch_root)
	var presentation_cup_batch := _add_clutch_cup_batch(
		_presentation_clutch_root,
		"EmptyClutchCupBatchPresentation",
		PRESENTATION_CLUTCH_SLOTS
	)
	_add_box(
		_presentation_clutch_root,
		"PresentationNestInsert",
		Vector3(1.96, 0.075, 1.28),
		Vector3(0.0, 0.565, 0.0),
		Color("80603f"),
		0.96
	)
	for row in 4:
		for column in 6:
			_add_clutch_slot(
				_presentation_clutch_root,
				Vector3(-0.85 + column * 0.34, 0.76 + row * 0.012, -0.50 + row * 0.33),
				presentation_cup_batch,
				row * 6 + column
			)

	_cart_clutch_root = Node3D.new()
	_cart_clutch_root.name = "CollectionCartLivingClutch"
	_cart_clutch_root.position = COLLECTION_CART_CENTER
	egg_collection_root.add_child(_cart_clutch_root)
	var cart_cup_batch := _add_clutch_cup_batch(
		_cart_clutch_root,
		"EmptyClutchCupBatchCart",
		CART_CLUTCH_SLOTS
	)
	_add_box(
		_cart_clutch_root,
		"CartNestInsert",
		Vector3(0.72, 0.055, 0.88),
		Vector3(0.0, 0.885, 0.0),
		Color("77593b"),
		0.96
	)
	for row in 4:
		for column in 3:
			_add_clutch_slot(
				_cart_clutch_root,
				Vector3(-0.26 + column * 0.26, 1.055 + row * 0.010, -0.36 + row * 0.24),
				cart_cup_batch,
				row * 3 + column
			)

	assert(_clutch_slots.size() == MAX_VISIBLE_CLUTCH_EGGS)
	assert(PRESENTATION_CLUTCH_SLOTS + CART_CLUTCH_SLOTS == MAX_VISIBLE_CLUTCH_EGGS)

	# The overflow counter is painted onto the cart basket. Parent the fixture to
	# that mesh so it inherits any future cart movement instead of hovering in
	# front of a world-space approximation of the basket face.
	assert(_collection_cart_basket != null)
	_surplus_label = _add_mounted_label(
		_collection_cart_basket,
		"ClutchSurplusLabel",
		"SURPLUS  +00",
		Vector3(0.0, 0.02, 0.528),
		Vector2(0.70, 0.25),
		Color("a07449"),
		Color("e7c968"),
		Vector3.ZERO,
		11,
		0.0026,
		&"secondary",
		&"stencil"
	)
	_surplus_marker_root = _surplus_label.get_parent() as Node3D
	_surplus_marker_root.name = "ClutchSurplusMarker"
	# Unlike decorative equipment captions, this is authoritative inventory data.
	# Keep the mechanical counter readable in overview while its surrounding cart
	# copy still follows the normal spatial-detail hierarchy.
	if _surplus_marker_root != null:
		_surplus_marker_root.set_meta(&"overview_anchor", true)
	_surplus_marker_root.visible = false
	_build_handoff_calibration_rack()
	_prewarm_handoff_echo_pool()


func _build_handoff_calibration_rack() -> void:
	# WebGL compiles material variants on their first visible draw. A tiny sorter
	# calibration rack makes the opaque, metallic/emissive, cracked-shell, alpha
	# echo, and stamp-ring variants resident during the title screen instead of
	# freezing the first live egg handoff several seconds into production.
	var rack := Node3D.new()
	rack.name = "SorterMaterialCalibrationRack"
	egg_collection_root.add_child(rack)
	_add_box(
		rack,
		"CalibrationBackplate",
		Vector3(1.18, 0.42, 0.05),
		Vector3(9.20, 1.12, -6.08),
		Color("33464a"),
		0.72,
	)
	var qualities: Array[StringName] = [&"sound", &"golden", &"cracked"]
	for quality_index in qualities.size():
		var quality := qualities[quality_index]
		var x := 8.78 + quality_index * 0.42
		var body_mesh := BoxMesh.new()
		body_mesh.size = Vector3(0.20, 0.16, 0.035)
		var body_swatch := MeshInstance3D.new()
		body_swatch.name = "CalibrationBodySwatch_%s" % String(quality)
		body_swatch.mesh = body_mesh
		body_swatch.position = Vector3(x, 1.20, -6.045)
		body_swatch.material_override = _egg_quality_material(quality)
		body_swatch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rack.add_child(body_swatch)

		var ring_mesh := TorusMesh.new()
		ring_mesh.inner_radius = 0.065
		ring_mesh.outer_radius = 0.085
		ring_mesh.rings = 12
		ring_mesh.ring_segments = 6
		var ring_swatch := MeshInstance3D.new()
		ring_swatch.name = "CalibrationStampSwatch_%s" % String(quality)
		ring_swatch.mesh = ring_mesh
		ring_swatch.position = Vector3(x, 1.02, -6.035)
		ring_swatch.rotation_degrees.x = 90.0
		ring_swatch.material_override = _make_handoff_ring_material(quality)
		ring_swatch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rack.add_child(ring_swatch)

		for echo_index in HANDOFF_ECHOES_PER_EGG:
			var echo_mesh := BoxMesh.new()
			echo_mesh.size = Vector3(0.055, 0.055, 0.025)
			var echo_swatch := MeshInstance3D.new()
			echo_swatch.name = "CalibrationEchoSwatch_%s_%d" % [
				String(quality), echo_index,
			]
			echo_swatch.mesh = echo_mesh
			echo_swatch.position = Vector3(
				x - 0.07 + echo_index * 0.07,
				0.91,
				-6.035,
			)
			echo_swatch.material_override = _handoff_echo_material(quality, echo_index)
			echo_swatch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			rack.add_child(echo_swatch)


func _prewarm_handoff_echo_pool() -> void:
	if egg_collection_root == null or _clutch_egg_mesh == null:
		return
	while _egg_handoff_echo_pool.size() < MAX_HANDOFF_ECHOES:
		var echo_index := _egg_handoff_echo_pool.size()
		var echo := MeshInstance3D.new()
		echo.name = "PooledEggHandoffEcho_%02d" % echo_index
		echo.mesh = _clutch_egg_mesh
		echo.material_override = _handoff_echo_material(
			&"sound",
			echo_index % HANDOFF_ECHOES_PER_EGG,
		)
		echo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		echo.visible = false
		echo.set_meta("handoff_in_use", false)
		egg_collection_root.add_child(echo)
		_egg_handoff_echo_pool.append(echo)


func _add_clutch_cup_batch(parent: Node3D, batch_name: String, instance_count: int) -> MultiMeshInstance3D:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _clutch_cup_mesh
	multimesh.instance_count = instance_count
	var batch := MultiMeshInstance3D.new()
	batch.name = batch_name
	batch.multimesh = multimesh
	batch.material_override = _material(Color("b59a70"), 0.98)
	(batch.material_override as StandardMaterial3D).vertex_color_use_as_albedo = true
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(batch)
	_clutch_cup_batches.append(batch)
	return batch


func _add_clutch_slot(
	parent: Node3D,
	egg_center: Vector3,
	cup_batch: MultiMeshInstance3D,
	cup_batch_index: int
) -> void:
	var slot_index := _clutch_slots.size()
	var slot := Node3D.new()
	slot.name = "AuthoritativeClutchSlot_%02d" % slot_index
	slot.position = egg_center
	parent.add_child(slot)
	_clutch_slots.append(slot)

	assert(cup_batch != null and cup_batch.multimesh != null)
	assert(cup_batch_index >= 0 and cup_batch_index < cup_batch.multimesh.instance_count)
	# Seat the empty cups on their insert, rather than burying early rows beneath
	# it. The closer cart spacing uses the same mesh at a smaller footprint.
	var on_presentation := parent == _presentation_clutch_root
	var cup_position := Vector3(egg_center.x, 0.615 if on_presentation else 0.925, egg_center.z)
	var cup_transform := Transform3D(
		Basis.from_scale(Vector3(1.0, 1.0, 0.88) if on_presentation else Vector3(0.74, 1.0, 0.68)),
		cup_position
	)
	cup_batch.multimesh.set_instance_transform(cup_batch_index, cup_transform)
	_clutch_slot_markers.append({
		"batch": cup_batch,
		"instance_index": cup_batch_index,
		"rest_transform": cup_transform,
		"occupied": false,
	})


func _build_zone_markers() -> void:
	zone_markers_root = Node3D.new()
	zone_markers_root.name = "FarmBureauZoneMarkers"
	add_child(zone_markers_root)
	# Give each of the four opening perches the exact same 5.15 x 5.10 individual
	# zone outline as WestPerch04 and WestPerch05 so all six plots match identically.
	for opening_pair in [
		["OpeningPerch00", Vector3(0.0, 0.0, -2.8)],
		["OpeningPerch01", Vector3(6.0, 0.0, -2.8)],
		["OpeningPerch02", Vector3(0.0, 0.0, 3.0)],
		["OpeningPerch03", Vector3(6.0, 0.0, 3.0)],
	]:
		_build_zone(String(opening_pair[0]), opening_pair[1] as Vector3, Vector2(5.15, 5.10), Color("719a8e"))
	_west_perch_04_zone = _build_zone(
		"WestPerch04",
		WEST_PERCH_04_POSITION,
		Vector2(5.15, 5.10),
		Color("719a8e"),
	)
	_west_perch_05_zone = _build_zone(
		"WestPerch05",
		WEST_PERCH_05_POSITION,
		Vector2(5.15, 5.10),
		Color("719a8e"),
	)
	_build_zone("PeckworkIntake", _intake_position, Vector2(3.0, 3.0), Color("d2a14e"))
	_records_zone = _build_zone("RecordsRetention", Vector3(-7.35, 0.0, -8.08), Vector2(2.65, 1.42), Color("8da1a0"))
	_build_zone("FarmerPresentation", _presentation_position, Vector2(3.20, 2.50), Color("c89a4a"))


func _build_zone(zone_name: String, center: Vector3, size: Vector2, color: Color) -> Node3D:
	var zone := Node3D.new()
	zone.name = "Zone_%s" % zone_name
	zone_markers_root.add_child(zone)
	var half_x := size.x * 0.5
	var half_z := size.y * 0.5
	var corner_length := minf(0.62, minf(half_x, half_z) * 0.55)
	for side_x in [-1.0, 1.0]:
		for side_z in [-1.0, 1.0]:
			var x_line := _add_box(zone, "ZoneMarkerGlow", Vector3(corner_length, 0.010, 0.055), center + Vector3(side_x * (half_x - corner_length * 0.5), 0.021, side_z * half_z), color, 0.52)
			var z_line := _add_box(zone, "ZoneMarkerGlow", Vector3(0.055, 0.010, corner_length), center + Vector3(side_x * half_x, 0.022, side_z * (half_z - corner_length * 0.5)), color, 0.52)
			x_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			z_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_zone_glows.append(x_line)
			_zone_glows.append(z_line)
	return zone


func _build_bureau_satire() -> void:
	bureau_satire_root = Node3D.new()
	bureau_satire_root.name = "FarmBureauSatire"
	add_child(bureau_satire_root)

	# Cluster policy satire on one corkboard. At overview distance it reads as a
	# believable notice center instead of three isolated UI cards spread across
	# the wall; camera focus still reveals each joke.
	var bulletin := Node3D.new()
	bulletin.name = "BureauBulletinBoard"
	bulletin.position = Vector3(-11.695, 2.28, -0.15)
	bulletin.rotation_degrees.y = 90.0
	bureau_satire_root.add_child(bulletin)
	_add_box(bulletin, "BulletinBoardShadow", Vector3(3.58, 2.05, 0.055), Vector3(0.035, -0.035, -0.075), Color("2f2a25"), 0.96)
	_add_box(bulletin, "BulletinBoardFrame", Vector3(3.52, 2.00, 0.090), Vector3.ZERO, Color("5b4937"), 0.72)
	_add_box(bulletin, "BulletinBoardCork", Vector3(3.30, 1.78, 0.045), Vector3(0.0, 0.0, 0.060), Color("917153"), 0.92)
	_add_mounted_label(
		bulletin, "FreeRangePermitLabel", "FREE-RANGE PASS\nFORM 17-B / APPROVAL",
		Vector3(-0.88, 0.37, 0.085), Vector2(1.40, 0.68),
		Color("ddd3b6"), Color("42606b"), Vector3(0.0, 0.0, -2.2),
		15, 0.0053, &"secondary", &"paper"
	)
	_add_mounted_label(
		bulletin, "NestClassificationLabel", "NEST STATUS\nTEMPORARY / PENDING",
		Vector3(0.86, 0.31, 0.085), Vector2(1.36, 0.72),
		Color("ddd5c0"), Color("6b4b3e"), Vector3(0.0, 0.0, 1.6),
		15, 0.0053, &"secondary", &"paper"
	)
	_add_mounted_label(
		bulletin, "EveryEggMattersLabel", "EVERY EGG COUNTS\nCREDIT MAY VARY",
		Vector3(0.02, -0.58, 0.085), Vector2(2.18, 0.50),
		Color("e2d3ae"), Color("965742"), Vector3(0.0, 0.0, -0.6),
		15, 0.0053, &"secondary", &"paper"
	)

	var suggestion_center := Vector3(-11.52, 1.10, 1.42)
	var suggestion_box := _add_box(bureau_satire_root, "OpenBeakSuggestionBox", Vector3(0.23, 0.74, 0.96), suggestion_center, Color("5c7478"), 0.72)
	_add_box(bureau_satire_root, "SuggestionSlot", Vector3(0.05, 0.08, 0.48), suggestion_center + Vector3(0.13, 0.17, 0.0), Color("171e20"), 0.88)
	_add_mounted_label(
		suggestion_box, "SuggestionBoxLabel", "OPEN BEAK\nComments become bedding",
		Vector3(0.121, -0.05, 0.0), Vector2(0.74, 0.44),
		Color("557074"), Color("eee3c9"), Vector3(0.0, 90.0, 0.0),
		10, 0.0025, &"utility", &"stencil"
	)

	# Badge-only feed dispenser: intentionally mounted against the perimeter.
	var dispenser := Vector3(-11.54, 0.88, 7.65)
	_add_box(bureau_satire_root, "BadgeFeedDispenser", Vector3(0.34, 1.50, 0.82), dispenser, Color("586a69"), 0.74)
	_add_box(bureau_satire_root, "FeedDispenserWindow", Vector3(0.08, 0.44, 0.48), dispenser + Vector3(0.19, 0.28, 0.0), Color("c89d47"), 0.54)
	var reader := _add_box(bureau_satire_root, "FeedBadgeReader", Vector3(0.08, 0.32, 0.30), dispenser + Vector3(0.19, -0.28, 0.0), Color("324348"), 0.42)
	reader.material_override = _emissive_material(Color("75a891"), 0.46)
	# A corn kernel emblem and the existing lit badge reader replace tiny floating
	# instructions on the dispenser.
	for kernel_index in 3:
		_add_sphere(
			bureau_satire_root, "FeedBenefitKernel_%d" % kernel_index,
			dispenser + Vector3(0.20, 0.48 + kernel_index * 0.13, -0.12 + kernel_index * 0.12),
			Vector3(0.06, 0.10, 0.05), Color("e0b64f"), 8, 4
		)


func _build_records_and_intake_story() -> void:
	records_archive_root = Node3D.new()
	records_archive_root.name = "ArchiveAndIntakeStory"
	add_child(records_archive_root)
	_archive_story_content = Node3D.new()
	_archive_story_content.name = "ArchiveStoryPresentation"
	records_archive_root.add_child(_archive_story_content)
	_intake_story_content = Node3D.new()
	_intake_story_content.name = "IntakeStoryPresentation"
	records_archive_root.add_child(_intake_story_content)

	var shelf_center := Vector3(-7.35, 0.0, -8.17)
	for post_x in [-1.15, 1.15]:
		_add_box(_archive_story_content, "ArchiveShelfPost", Vector3(0.10, 2.32, 0.48), shelf_center + Vector3(post_x, 1.18, 0.0), Color("596467"), 0.48, 0.36)
	for shelf_y in [0.18, 0.92, 1.66, 2.34]:
		_add_box(_archive_story_content, "ArchiveShelf", Vector3(2.42, 0.09, 0.55), shelf_center + Vector3(0.0, shelf_y, 0.0), Color("687477"), 0.50, 0.30)
	for box_index in 7:
		var tier := int(box_index / 3)
		var column := box_index % 3
		var box_position := shelf_center + Vector3(-0.75 + column * 0.74, 0.55 + tier * 0.74, 0.0)
		_add_box(_archive_story_content, "LifetimeEggRecordBox_%02d" % box_index, Vector3(0.61, 0.46, 0.44), box_position, Color("b39768") if box_index % 2 == 0 else Color("9e8664"), 0.90)
		_add_box(_archive_story_content, "RecordBoxLabel", Vector3(0.31, 0.13, 0.025), box_position + Vector3(0.0, 0.0, 0.23), Color("e3dcc5"), 0.92)
	var archive_header := _add_box(
		_archive_story_content, "ArchiveHeaderBeam", Vector3(2.42, 0.42, 0.12),
		shelf_center + Vector3(0.0, 2.62, 0.0), Color("4e5c5f"), 0.62, 0.24
	)
	_add_mounted_label(
		archive_header, "ArchiveRetentionLabel", "LAYING ARCHIVE\nPermanent record",
		Vector3(0.0, 0.0, 0.067), Vector2(2.24, 0.36),
		Color("4e5c5f"), Color("ead9ae"), Vector3.ZERO,
		14, 0.0030, &"secondary", &"stencil"
	)
	var appeal_archive_host := _add_box(
		_archive_story_content,
		"AppealArchiveHeaderBeam",
		Vector3(2.16, 0.30, 0.10),
		shelf_center + Vector3(0.0, 2.86, 0.0),
		Color("55455f"),
		0.66,
		0.18
	)
	_add_mounted_label(
		appeal_archive_host, "AppealArchiveLabel", "RETURNED APPEALS\nPrior denials enclosed",
		Vector3(0.0, 0.0, 0.057), Vector2(1.98, 0.25),
		Color("55455f"), Color("ead9ae"), Vector3.ZERO,
		11, 0.0025, &"utility", &"stencil"
	)
	for appeal_index in 3:
		var appeal_position := shelf_center + Vector3(
			-0.73 + appeal_index * 0.73,
			2.06,
			0.045,
		)
		var appeal_box := _add_box(
			_archive_story_content,
			"ReturnedAppealArchiveBox_%02d" % appeal_index,
			Vector3(0.58, 0.39, 0.46),
			appeal_position,
			Color("9a7c9f") if appeal_index % 2 == 0 else Color("836d8d"),
			0.88
		)
		appeal_box.set_meta(&"claims_archive", true)
		_add_box(
			_archive_story_content,
			"ReturnedAppealArchiveLabel_%02d" % appeal_index,
			Vector3(0.32, 0.12, 0.024),
			appeal_position + Vector3(0.0, 0.0, 0.242),
			Color("e7ddc8"),
			0.92
		)

	# Intake paperwork sits on the existing counter footprint, so it enriches that
	# prop rather than adding another floor obstruction.
	for form_index in 5:
		_add_box(_intake_story_content, "IntakeForm_%02d" % form_index, Vector3(0.72, 0.025, 0.50), _intake_position + Vector3(-0.40 + form_index * 0.018, 1.18 + form_index * 0.027, 0.18 - form_index * 0.01), Color("e3ddc9") if form_index % 2 == 0 else Color("cad5cf"), 0.96)
	var denial_stamp := _add_box(_intake_story_content, "RejectedShellStamp", Vector3(0.22, 0.31, 0.22), _intake_position + Vector3(0.45, 1.32, 0.22), Color("8f493e"), 0.66)
	denial_stamp.set_meta(&"claim_denial_stamp", true)
	_add_box(
		_intake_story_content,
		"ClaimDenialStampFace",
		Vector3(0.18, 0.025, 0.18),
		_intake_position + Vector3(0.45, 1.165, 0.22),
		Color("6f302b"),
		0.78
	)
	# Concise claimant correspondence lives on the real intake counter. The dark
	# evidence strips turn the paperwork into a repeated claims-floor motif
	# without adding floating exposition or blocking a route.
	for packet_index in 3:
		var packet_position := _intake_position + Vector3(
			-0.72 + packet_index * 0.29,
			1.31 + packet_index * 0.018,
			-0.30 - packet_index * 0.028,
		)
		var packet := _add_box(
			_intake_story_content,
			"ClaimantCorrespondencePacket_%02d" % packet_index,
			Vector3(0.62, 0.020, 0.43),
			packet_position,
			Color("e3ddc9") if packet_index % 2 == 0 else Color("d0d7cc"),
			0.96
		)
		packet.set_meta(&"claimant_correspondence", true)
		for redaction_index in 2:
			_add_box(
				_intake_story_content,
				"RedactedEvidenceStrip_%02d_%02d" % [packet_index, redaction_index],
				Vector3(0.25 - redaction_index * 0.05, 0.008, 0.034),
				packet_position + Vector3(
					-0.10 + redaction_index * 0.18,
					0.014,
					-0.08 + redaction_index * 0.14,
				),
				Color("272b2d"),
				0.80
			)
	_add_box(_intake_story_content, "FarmerCreditLedger", Vector3(0.72, 0.11, 0.52), _intake_position + Vector3(0.42, 1.21, -0.42), Color("4e6b71"), 0.72)
	_intake_status_label = _add_mounted_label(
		_intake_story_content, "IntakeStatusLedger", "RECEIVED  0000\nCREDITED  0000",
		_intake_position + Vector3(0.0, 1.56, 0.60), Vector2(1.42, 0.52),
		Color("2b4542"), Color("c8d9b6"), Vector3.ZERO,
		14, 0.0030, &"utility", &"screen", true
	)
	_claim_closure_label = _add_mounted_label(
		_intake_story_content, "ClaimsClosureBoard", "FILE CLOSURE\nCLOSED 000  /  OPEN 00",
		_intake_position + Vector3(-0.98, 1.58, 0.44), Vector2(1.22, 0.46),
		Color("3b3f4f"), Color("e7dec7"), Vector3.ZERO,
		12, 0.0027, &"utility", &"screen", true
	)
	# A deep terminal hood and counter base make this a piece of intake hardware,
	# not a second management billboard balanced on thin poles.
	_add_box(
		_intake_story_content, "IntakeLedgerTerminalHood",
		Vector3(1.58, 0.66, 0.18),
		_intake_position + Vector3(0.0, 1.56, 0.47),
		Color("3d4b49"), 0.66, 0.12
	)
	_add_box(
		_intake_story_content, "IntakeLedgerTerminalBase",
		Vector3(1.26, 0.10, 0.46),
		_intake_position + Vector3(0.0, 1.22, 0.43),
		Color("59635d"), 0.62, 0.18
	)
	for support_x in [-0.52, 0.52]:
		_add_box(
			_intake_story_content, "IntakeLedgerSupport",
			Vector3(0.055, 0.32, 0.060),
			_intake_position + Vector3(support_x, 1.38, 0.52),
			Color("59676a"), 0.38, 0.42
		)
	_add_box(
		_intake_story_content, "IntakeLedgerCrossbar",
		Vector3(1.16, 0.065, 0.065),
		_intake_position + Vector3(0.0, 1.23, 0.52),
		Color("59676a"), 0.38, 0.42
	)


func _add_rail_segment(parent: Node3D, part_name: String, start: Vector3, finish: Vector3) -> MeshInstance3D:
	var offset := finish - start
	var length := offset.length()
	var rail := _add_box(parent, part_name, Vector3(0.095, 0.095, length), start.lerp(finish, 0.5), Color("687674"), 0.58, 0.28)
	rail.mesh = OfficePropGeometry.rounded_box(Vector3(0.095, 0.095, length), 0.022)
	rail.set_meta(&"segment_start", start)
	rail.set_meta(&"segment_finish", finish)
	if length > 0.001:
		rail.look_at(finish, Vector3.UP)
	var glow := _add_box(parent, "%sGlow" % part_name, Vector3(0.025, 0.026, length * 0.98), start.lerp(finish, 0.5) + Vector3.UP * 0.058, Color("d9bd70"), 0.42)
	if length > 0.001:
		glow.look_at(finish, Vector3.UP)
	glow.material_override = _rail_glow_material
	return rail


func _add_box(
	parent: Node3D,
	part_name: String,
	size: Vector3,
	part_position: Vector3,
	color: Color,
	roughness: float = 0.82,
	metallic: float = 0.0
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = part_name
	instance.mesh = ProceduralPrimitiveCache.box(size)
	if part_name in ["ShellIntegrityGate", "GradingReceiptPrinterBody", "GradingReceiptPrinterFace", "GradingReceiptPrinterLip", "PresentationNestInsert", "CartNestInsert"]:
		instance.mesh = OfficePropGeometry.rounded_box(size, 0.018)
	instance.position = part_position
	instance.material_override = _material(color, roughness, metallic)
	parent.add_child(instance)
	return instance


func _add_box_multimesh(
	parent: Node3D,
	part_name: String,
	size: Vector3,
	positions: Array[Vector3],
	color: Color,
	roughness: float = 0.82,
	metallic: float = 0.0
) -> MultiMeshInstance3D:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = ProceduralPrimitiveCache.box(size)
	multimesh.instance_count = positions.size()
	for instance_index in positions.size():
		multimesh.set_instance_transform(instance_index, Transform3D(Basis.IDENTITY, positions[instance_index]))
	var instance := MultiMeshInstance3D.new()
	instance.name = part_name
	instance.multimesh = multimesh
	instance.material_override = _material(color, roughness, metallic)
	instance.set_meta("authored_positions", positions.duplicate())
	parent.add_child(instance)
	return instance


func _add_glass_box(parent: Node3D, part_name: String, size: Vector3, part_position: Vector3) -> MeshInstance3D:
	var glass := _add_box(parent, part_name, size, part_position, Color(0.52, 0.72, 0.74, 0.23), 0.18, 0.08)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return glass


func _add_cylinder(
	parent: Node3D,
	part_name: String,
	part_position: Vector3,
	radius: float,
	height: float,
	color: Color,
	roughness: float = 0.82
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = part_name
	instance.mesh = ProceduralPrimitiveCache.cylinder(radius * 0.92, radius, height, 12)
	instance.position = part_position
	instance.material_override = _material(color, roughness)
	parent.add_child(instance)
	return instance


func _add_cylinder_multimesh(
	parent: Node3D,
	part_name: String,
	radius: float,
	height: float,
	transforms: Array[Transform3D],
	color: Color,
	roughness: float = 0.82
) -> MultiMeshInstance3D:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = ProceduralPrimitiveCache.cylinder(radius * 0.92, radius, height, 12)
	multimesh.instance_count = transforms.size()
	for instance_index in transforms.size():
		multimesh.set_instance_transform(instance_index, transforms[instance_index])
	var instance := MultiMeshInstance3D.new()
	instance.name = part_name
	instance.multimesh = multimesh
	instance.material_override = _material(color, roughness)
	instance.set_meta("authored_transforms", transforms.duplicate())
	parent.add_child(instance)
	return instance


func _add_sphere(
	parent: Node3D,
	part_name: String,
	part_position: Vector3,
	part_scale: Vector3,
	color: Color,
	radial_segments: int = 12,
	rings: int = 6
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = part_name
	instance.mesh = ProceduralPrimitiveCache.sphere(0.5, 1.0, radial_segments, rings)
	instance.position = part_position
	instance.scale = part_scale
	instance.material_override = _material(color)
	parent.add_child(instance)
	return instance


func _add_egg(parent: Node3D, part_name: String, part_position: Vector3, color: Color) -> MeshInstance3D:
	return _add_sphere(parent, part_name, part_position, Vector3(0.24, 0.34, 0.24), color, 12, 7)


func _add_mounted_label(
	parent: Node3D,
	label_name: String,
	text: String,
	position: Vector3,
	panel_size: Vector2,
	panel_color: Color,
	ink_color: Color,
	rotation_degrees: Vector3,
	font_size: int,
	pixel_size: float,
	tier: StringName,
	mount_kind: StringName,
	is_screen: bool = false
) -> Label3D:
	return EnvironmentalSignageScript.add_panel(
		parent, label_name, text, position, panel_size,
		panel_color, ink_color, rotation_degrees,
		font_size, pixel_size, tier, mount_kind, is_screen
	)


func _material(color: Color, roughness: float = 0.82, metallic: float = 0.0) -> StandardMaterial3D:
	var key := "%s_%.2f_%.2f" % [color.to_html(true), roughness, metallic]
	if _material_cache.has(key):
		return _material_cache[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	if color.a < 0.999:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_DISABLED
	_material_cache[key] = material
	return material


func _emissive_material(color: Color, energy: float) -> StandardMaterial3D:
	var key := "emissive_%s_%.2f" % [color.to_html(true), energy]
	if _material_cache.has(key):
		return _material_cache[key]
	var material := _make_emissive_material(color, energy)
	_material_cache[key] = material
	return material


func _make_emissive_material(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color.darkened(0.42)
	material.roughness = 0.42
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	material.resource_local_to_scene = true
	return material
