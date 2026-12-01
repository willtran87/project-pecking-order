class_name ChickenView
extends Node3D

const LoopReadability := preload("res://core/experience/loop_readability.gd")
const HenExpressionScript := preload("res://features/chickens/hen_expression.gd")

signal feed_party_attendance_ready(worker_id: int)
signal feed_party_attendance_completed(worker_id: int)
signal workstation_presence_changed(worker_id: int, is_present: bool)
signal office_departure_completed(worker_id: int)
## A click or tap on the physical hen asks the office presentation owner to
## inspect her. When a routing tray is armed, the office reuses the same focus
## event to commit the handoff, keeping simulation authority outside this view.
signal management_selection_requested(worker_id: int)
## Ambient work pecks emit one visual contact per authored peck cycle, but only
## while the hen is physically seated at an active file. This keeps screen
## feedback causal without making the workstation controller poll every bird.
signal work_peck_contact(worker_id: int, contact_serial: int)
## Deterministic contact markers for the three-hit Priority Peck flourish. Office
## feedback should key desk pulses and contact audio from this signal instead of
## starting independent timers when the player presses the action.
signal priority_peck_contact(
	worker_id: int,
	contact_index: int,
	rating: StringName
)
## Emitted once when the imported lay action reaches its authored release pose.
## The marker is normalized against the actual imported clip length so model
## re-export frame-rate changes do not make gameplay feedback drift.
signal lay_release_reached(worker_id: int)

const ChickenModel := preload("res://assets/models/chicken_employee.glb")
const PlushFeatherSheenShader := preload("res://assets/shaders/plush_feather_sheen.gdshader")
const ContactShadowShader := preload("res://assets/shaders/contact_shadow.gdshader")
const WALK_SPEED := 2.15
const CAMPUS_COMMUTE_SPEED_MULTIPLIER := 1.75
const PANIC_RUN_SPEED := 4.35
const PANIC_DURATION := 5.6
const ARRIVAL_DISTANCE := 0.055
const ENTRY_STAGGER_SECONDS := 0.90
const MODEL_SCALE := 0.84
const ANIMATION_IDLE := &"Chicken_Idle"
const ANIMATION_WALK := &"Chicken_Walk"
const ANIMATION_PECK := &"Chicken_Peck"
const ANIMATION_SIT := &"Chicken_Sit"
const ANIMATION_LAY := &"Chicken_Lay"
const ANIMATION_PANIC := &"Chicken_Panic"
const PRIORITY_PECK_CONTACT_TIMES: Array[float] = [0.12, 0.28, 0.44]
const PRIORITY_PECK_FEEDBACK_DURATION := 0.58
const PRIORITY_PECK_ANTICIPATION_SECONDS := 0.060
const PRIORITY_PECK_RECOVERY_SECONDS := 0.090
# Blender source frames are 1-based: the release is keyed on frame 22 of a
# frame 1..36 action. Using its normalized position survives import resampling.
const LAY_RELEASE_NORMALIZED_TIME := (22.0 - 1.0) / (36.0 - 1.0)
const LAY_RELEASE_FALLBACK_SECONDS := 0.73
const CHICKEN_PALETTES: Array[Dictionary] = [
	{"feather": "ad7747", "bib": "efcf90", "wing": "67432d", "cloth": "173e59"},
	{"feather": "ddd3b8", "bib": "f5eedb", "wing": "69645f", "cloth": "6e2935"},
	{"feather": "81523b", "bib": "cfaa77", "wing": "493b33", "cloth": "667154"},
	{"feather": "c49b5d", "bib": "f1dcb3", "wing": "796852", "cloth": "493c68"},
	{"feather": "77736f", "bib": "d7d8cc", "wing": "414d56", "cloth": "173e59"},
	{"feather": "a96549", "bib": "e1b88d", "wing": "603c35", "cloth": "667154"},
]
static var _identity_materials: Dictionary = {}
const ACCESSORY_NAMES: Array[StringName] = [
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
# Curated compatibility slots provide stable, random-feeling silhouettes while
# preventing headwear, neckwear, and outerwear from occupying the same space.
const ACCESSORY_PROFILES: Array[Dictionary] = [
	{"head": &"AccessoryHead_RoundGlasses", "neck": &"AccessoryNeck_LongTie", "body": &"AccessoryBody_PocketProtector"},
	{"head": &"AccessoryHead_SquareGlasses", "neck": &"BowTie", "body": &"AccessoryBody_SweaterVest"},
	{"head": &"AccessoryHead_AccountantVisor", "neck": &"AccessoryNeck_Lanyard", "leg": &"AccessoryLeg_Watch"},
	{"head": &"AccessoryHead_Headset", "badge": &"AccessoryBadge_Nameplate"},
	{"head": &"AccessoryHead_NewsboyCap", "neck": &"AccessoryNeck_KnitScarf", "body": &"AccessoryBody_PocketProtector", "leg": &"AccessoryLeg_Watch"},
	{"head": &"AccessoryHead_ReadingGlassesChain", "neck": &"AccessoryNeck_CardiganCollar", "badge": &"AccessoryBadge_GoldenEgg"},
	{"head": &"AccessoryHead_Earmuffs", "neck": &"AccessoryNeck_KnitScarf", "body": &"AccessoryBody_SweaterVest"},
	{"neck": &"AccessoryNeck_Neckerchief", "body": &"AccessoryBody_Satchel", "badge": &"AccessoryBadge_Nameplate"},
	{"head": &"AccessoryHead_SleepMask", "body": &"AccessoryBody_QuiltedCapelet", "leg": &"AccessoryLeg_Watch"},
	{"head": &"AccessoryHead_AccountantVisor", "neck": &"AccessoryNeck_Lanyard", "charm": &"AccessoryBody_TeaMugCharm"},
	{"head": &"AccessoryHead_NewsboyCap", "neck": &"AccessoryNeck_CardiganCollar", "body": &"AccessoryBody_Satchel"},
	{"head": &"AccessoryHead_RoundGlasses", "neck": &"AccessoryNeck_Neckerchief", "body": &"AccessoryBody_SweaterVest", "badge": &"AccessoryBadge_GoldenEgg"},
	{"head": &"AccessoryHead_SquareGlasses", "neck": &"AccessoryNeck_Lanyard", "body": &"AccessoryBody_PocketProtector", "comb": &"AccessoryComb_Pencil"},
	{"head": &"AccessoryHead_Headset", "neck": &"AccessoryNeck_KnitScarf", "charm": &"AccessoryBody_TeaMugCharm"},
	{"neck": &"AccessoryNeck_CardiganCollar", "body": &"AccessoryBody_QuiltedCapelet", "comb": &"AccessoryComb_Pencil", "leg": &"AccessoryLeg_Watch"},
	{"head": &"AccessoryHead_ReadingGlassesChain", "neck": &"AccessoryNeck_Lanyard", "charm": &"AccessoryBody_TeaMugCharm"},
	{"head": &"AccessoryHead_AccountantVisor", "neck": &"AccessoryNeck_Neckerchief", "body": &"AccessoryBody_PocketProtector", "leg": &"AccessoryLeg_Watch"},
	{"head": &"AccessoryHead_SleepMask", "neck": &"AccessoryNeck_KnitScarf", "body": &"AccessoryBody_Satchel"},
]
const ACCESSORY_PROFILE_DECK: Array[int] = [4, 0, 9, 6, 2, 12, 5, 15, 1, 10, 7, 14, 3, 17, 11, 8, 16, 13]
const CHARACTER_SHADOW_HOSTS: Array[StringName] = [
	&"Feather_Torso",
	&"ArticulatedWing_L",
	&"ArticulatedWing_R",
	&"TailFeatherFan",
	&"LegLeftMesh",
	&"LegRightMesh",
]
const HEN_INTENT_COLORS := {
	&"sync": "d5aa4f",
	&"urgent": "df6f55",
	&"care": "58a99b",
	&"choice": "668fbd",
	&"match": "d6ad4d",
	&"ready": "c8a24d",
	&"delivery": "d7b85b",
	&"steady": "729b70",
}
const HEN_INTENT_BASE_HEIGHT := 2.02
const HEN_INTENT_HEIGHT_OFFSETS := [0.0, 0.11, 0.22, 0.11]
const HEN_INTENT_COMPACT_PIXEL_SIZE := 0.0056
const HEN_INTENT_READY_PIXEL_SIZE := 0.0061
const HEN_INTENT_DELIVERY_PIXEL_SIZE := 0.0063
const HEN_INTENT_STANDARD_PIXEL_SIZE := 0.0067
const HEN_INTENT_URGENT_PIXEL_SIZE := 0.0076
const HEN_INTENT_BACKGROUND_SCALE := 0.62
const HEN_INTENT_BACKGROUND_URGENT_SCALE := 0.80
const HEN_INTENT_BACKGROUND_ALPHA := 0.54
const HEN_INTENT_BACKGROUND_URGENT_ALPHA := 0.78
const HEN_INTENT_SELECTED_HEIGHT_LIFT := 0.34
const HEN_INTENT_SELECTED_HALO_SCALE := 1.16
const HEN_INTENT_HANDOFF_SCALE := Vector3(0.90, 0.90, 0.90)
const HEN_INTENT_HANDOFF_SCALE_SECONDS := 0.20
const HEN_INTENT_HANDOFF_COLOR_SECONDS := 0.30
const DISPATCH_HANDOFF_START_SCALE := Vector3(0.78, 0.78, 0.78)
const DISPATCH_HANDOFF_PEAK_SCALE := Vector3(1.18, 1.18, 1.18)
const DISPATCH_HANDOFF_RISE_SECONDS := 0.14
const DISPATCH_HANDOFF_SETTLE_SECONDS := 0.20
const DISPATCH_HANDOFF_STATIC_SECONDS := 0.34
const PRIORITY_PECK_READY_HALO_SCALE := Vector3(1.44, 1.44, 1.44)
const PRIORITY_PECK_READY_HALO_SECONDS := 0.42
const PRIORITY_PECK_MISSED_HALO_SCALE := Vector3(0.72, 0.72, 0.72)
const PRIORITY_PECK_MISSED_HALO_SECONDS := 0.46
const HEN_INTENT_SYMBOLS := {
	&"sync": "M31 11 L20 31 H29 L25 53 L45 26 H35 L40 11 Z",
	&"urgent": "M32 10 L56 52 H8 Z M29 24 H35 V38 H29 Z M29 42 H35 V48 H29 Z",
	&"care": "M32 52 C8 38 10 18 22 17 C28 17 31 21 32 24 C33 21 36 17 42 17 C54 18 56 38 32 52 Z",
	&"choice": "M29 15 H35 V27 H43 V20 L54 31 L43 42 V35 H35 V49 H29 V35 H21 V42 L10 31 L21 20 V27 H29 Z",
	&"match": "M32 8 L39 23 L56 25 L44 37 L47 54 L32 46 L17 54 L20 37 L8 25 L25 23 Z",
	# A signpost communicates routing without reusing the egg silhouette.
	&"ready": "M29 8 H35 V56 H29 Z M29 14 H12 V25 H29 Z M12 19 L20 11 V27 Z M35 34 H52 V45 H35 Z M52 39 L44 31 V47 Z",
	# An egg with a cut-out handoff arrow closes the route -> peck -> egg loop.
	&"delivery": "M32 7 C21 7 14 26 14 40 C14 52 22 58 32 58 C42 58 50 52 50 40 C50 26 43 7 32 7 Z M29 21 H35 V38 H43 L32 50 L21 38 H29 Z",
	&"steady": "M15 31 L27 43 L50 19 L55 25 L27 53 L9 36 Z",
}
const FLOCK_BOND_COLORS := {
	&"clutchmates": "e0a75a",
	&"good_perch": "71b99c",
	&"withdrawn": "d96e62",
}
const FLOCK_BOND_SYMBOLS := {
	&"clutchmates": "M32 51 C9 38 12 17 23 17 C29 17 32 22 32 25 C32 22 35 17 41 17 C52 17 55 38 32 51 Z",
	&"good_perch": "M25 20 C16 20 11 27 11 35 C11 43 17 49 25 49 H32 V42 H25 C21 42 18 39 18 35 C18 31 21 27 25 27 H34 V20 Z M39 15 H32 V22 H39 C43 22 46 25 46 29 C46 33 43 36 39 36 H30 V43 H39 C48 43 53 37 53 29 C53 21 47 15 39 15 Z",
	&"withdrawn": "M30 12 H37 L33 25 H44 L25 53 L30 35 H19 Z",
}

static var _hen_intent_texture_cache: Dictionary[String, Texture2D] = {}
static var _management_focus_halo_texture: Texture2D
static var _priority_peck_ready_halo_texture: Texture2D
static var _priority_peck_missed_halo_texture: Texture2D
static var _team_lift_marker_texture: Texture2D
static var _signature_marker_textures: Dictionary[StringName, Texture2D] = {}
static var _flock_bond_texture_cache: Dictionary[StringName, Texture2D] = {}
static var _dispatch_candidate_texture_cache: Dictionary[StringName, Texture2D] = {}

var worker_id: int = -1
var desk_index: int = -1

var _work_state: int = ChickenState.WorkState.IDLE
var _phase: float = 0.0
var _stress: float = 0.0
var _fatigue: float = 0.0
var _temperament_id: StringName = &"bright_eyed"
var _social_attention := 0.0
var _social_target := Vector3.ZERO
var _social_speaking := false
var _temperament_idle_style: int = 0
var _temperament_motion_scale: float = 1.0
var _temperament_focus_scale: float = 1.0
var _body_pivot: Node3D
var _head_pivot: Node3D
var _wing_left: Node3D
var _wing_right: Node3D
var _skeleton: Skeleton3D
var _wing_left_bone := -1
var _wing_right_bone := -1
var _wing_left_tip_bone := -1
var _wing_right_tip_bone := -1
var _head_bone := -1
var _root_bone := -1
var _head_base := Quaternion.IDENTITY
var _head_offset_applied := false
var _foot_left_contact: Node3D
var _foot_right_contact: Node3D
var _beak_contact: Node3D
var _leg_left_rest := Vector3.ZERO
var _leg_right_rest := Vector3.ZERO
var _desk_peck_strength := 0.0
var _display_stress := -1.0
var _display_fatigue := -1.0
var _reaction_work_blend := 1.0
var _use_authored_wing_pose := true
var _leg_left: Node3D
var _leg_right: Node3D
var _egg_socket: Node3D
var _neck_grip_socket: Node3D
var _head_rest_position := Vector3.ZERO
var _visual_root: Node3D
var _animation_player: AnimationPlayer
var _animation_names: Dictionary[StringName, StringName] = {}
var _active_model_animation: StringName = &""
var _presentation_update_interval := 0.0
var _presentation_update_accumulator := 0.0
var _presentation_update_count := 0
var _route: Array[Vector3] = []
var _route_index: int = 0
var _route_progress_held: bool = false
var _route_time_scale: float = 1.0
var _home_position := Vector3.ZERO
var _break_position := Vector3.ZERO
var _arrival_route: Array[Vector3] = []
var _break_route: Array[Vector3] = []
var _break_interaction_kind: StringName = &"rest"
var _break_interaction_face_point := Vector3.ZERO
var _break_cup: Node3D
var _break_cup_body: MeshInstance3D
var _break_cup_handle: MeshInstance3D
var _break_cup_liquid: MeshInstance3D
var _break_cup_steam: Array[MeshInstance3D] = []
var _break_magazine: Node3D
var _break_magazine_left_page: MeshInstance3D
var _break_magazine_right_page: MeshInstance3D
var _break_interaction_elapsed := 0.0
var _break_interaction_was_active := false
var _break_activity_phase: StringName = &"approach"
var _destination_kind: StringName = &"entrance"
var _is_walking: bool = false
var _entry_delay: float = 0.0
var _feed_party_active: bool = false
var _feed_party_queued: bool = false
var _feed_party_return_requested: bool = false
var _feed_party_outbound_route: Array[Vector3] = []
var _feed_party_return_route: Array[Vector3] = []
var _feed_party_attendance_position := Vector3.ZERO
var _feed_party_trough_position := Vector3.ZERO
var _campus_duty_active: bool = false
var _campus_duty_return_requested: bool = false
var _campus_duty_position := Vector3.ZERO
var _campus_duty_face_point := Vector3.ZERO
var _campus_duty_return_route: Array[Vector3] = []
var _campus_reassignment_queued: bool = false
var _campus_reassignment_outbound_route: Array[Vector3] = []
var _campus_reassignment_position := Vector3.ZERO
var _campus_reassignment_face_point := Vector3.ZERO
var _is_at_workstation: bool = false
var _visible_accessories: Array[StringName] = []
var _accessory_nodes: Dictionary[StringName, Node3D] = {}
var _visible_accessory_nodes: Array[Node3D] = []
var _accessory_signature: String = ""
var _career_credential_badge: Node3D
var _career_credential_profile_visible: bool = false
var _career_credential_rest_position := Vector3.ZERO
var _eyes: Array[Node3D] = []
var _eye_rest_scales: Array[Vector3] = []
var _comb: Node3D
var _comb_rest_rotation := Vector3.ZERO
var _wattles: MeshInstance3D
var _wattles_rest_rotation := Vector3.ZERO
var _wattles_anchor_local := Vector3.ZERO
var _wattles_anchor_parent := Vector3.ZERO
var _lower_beak: Node3D
var _lower_beak_rest_basis := Basis.IDENTITY
var _tail_feather_pivot: Node3D
var _tail_feather_rest_rotation := Vector3.ZERO
var _secondary_motion_accessories: Array[Node3D] = []
var _secondary_motion_accessory_rest_rotations: Array[Vector3] = []
var _secondary_motion_accessory_sways: Array[bool] = []
var _seat_blend: float = 0.0
var _walk_blend: float = 0.0
var _work_blend: float = 0.0
var _lay_blend: float = 0.0
var _state_elapsed: float = 0.0
var _peck_assist_rating: StringName = &"steady"
var _priority_peck_timeline_active: bool = false
var _priority_peck_elapsed: float = 0.0
var _priority_peck_next_contact: int = 0
var _work_peck_contact_armed: bool = true
var _work_peck_contact_serial: int = 0
var _lay_feedback_active: bool = false
var _lay_feedback_elapsed: float = 0.0
var _lay_release_emitted: bool = false
var _lay_release_delay: float = LAY_RELEASE_FALLBACK_SECONDS
var _predator_captured := false
var _panic_active := false
var _panic_remaining := 0.0
var _panic_threat_origin := Vector3.ZERO
var _hen_intent_marker: Sprite3D
var _management_focus_halo: Sprite3D
var _priority_peck_ready_halo: Sprite3D
var _team_lift_marker: Sprite3D
var _signature_marker: Sprite3D
var _hen_intent: Dictionary = {}
var _hen_intent_urgency := 1
var _management_focus_selected := false
var _management_focus_active := false
var _hen_intent_transition_tween: Tween
var _priority_peck_ready_tween: Tween
var _team_lift_tween: Tween
var _signature_tween: Tween
var _last_hen_intent_key := ""
var _hen_intent_transition_serial := 0
var _priority_peck_ready_serial := 0
var _priority_peck_missed_serial := 0
var _team_lift_serial := 0
var _team_lift_receipt: Dictionary = {}
var _team_lift_marker_origin := Vector3.ZERO
var _signature_marker_origin := Vector3.ZERO
var _signature_serial := 0
var _signature_action_id: StringName = &""
var _priority_peck_halo_origin := Vector3.ZERO
var _reduced_motion := false
var _flock_bond_marker: Sprite3D
var _flock_bond: Dictionary = {}
var _dispatch_candidate_marker: Sprite3D
var _dispatch_forecast_label: Label3D
var _dispatch_candidate: Dictionary = {}
var _dispatch_recommendation_tween: Tween
var _dispatch_recommendation_serial := 0
var _dispatch_recommendation_active := false
var _dispatch_recommendation_animated := false
var _dispatch_recommendation_lane: StringName = &""
var _short_bark_label: Label3D
var _short_bark_tween: Tween
var _short_bark_serial := 0
var _short_bark_copy := ""
var _management_pick_area: Area3D
var _consequence_preview_active := false
var _consequence_preview_kind: StringName = &""
var _expression := HenExpressionScript.new()
var _expression_marks: Array[Sprite3D] = []
var _was_strained := false
var _known_career_level := -1
static var _expression_textures: Dictionary = {}
static var _shared_break_meshes: Dictionary = {}
static var _shared_break_materials: Dictionary = {}
static var _plush_sheen_material: ShaderMaterial
static var _foot_shadow_material: ShaderMaterial
static var _foot_shadow_mesh: QuadMesh
var _foot_contact_shadow: MeshInstance3D
var _juice_squash_offset := 0.0
var _juice_squash_velocity := 0.0
var _expression_wings_applied := false
var _peck_comb_velocity := 0.0
var _peck_comb_offset := 0.0
var _previous_peck_strength := 0.0
var _previous_route_yaw := 0.0
var _turn_bank_angle := 0.0
const MICROMANAGED_EMPLOYEE_BARKS: Array[String] = [
	"WORKING ON IT!",
	"EYES ON SCREEN!",
	"ALMOST FILED!",
	"YES BOSS!",
	"TYPING FAST!",
]
var _expression_left_base := Quaternion.IDENTITY
var _expression_right_base := Quaternion.IDENTITY
var _expression_left_tip_base := Quaternion.IDENTITY
var _expression_right_tip_base := Quaternion.IDENTITY
var _micromanaged_active := false
var _micromanaged_blend := 0.0
var _micromanaged_elapsed := 0.0
var _micromanaged_barked := false
var _micromanaged_serial := 0
var _micromanaged_observer_world := Vector3.ZERO


func set_micromanaged_by_rooster(active: bool, observer_world: Vector3 = Vector3.ZERO) -> void:
	if active:
		if not _micromanaged_active:
			_micromanaged_active = true
			_micromanaged_elapsed = 0.0
			_micromanaged_barked = false
			_micromanaged_serial += 1
		_micromanaged_observer_world = observer_world
	elif _micromanaged_active:
		var was_watched_long_enough := _micromanaged_elapsed >= 0.75
		_micromanaged_active = false
		if was_watched_long_enough and is_seated_at_workstation():
			play_emotion(&"relief")


func is_micromanaged() -> bool:
	return _micromanaged_active or _micromanaged_blend > 0.15


func configure(worker_snapshot: Dictionary) -> void:
	worker_id = int(worker_snapshot["id"])
	desk_index = int(worker_snapshot["desk_index"])
	name = "Chicken_%s" % worker_snapshot["name"]
	_build_character(String(worker_snapshot["name"]), worker_id)
	apply_snapshot(worker_snapshot)


func assign_office_route(
	entry_position: Vector3,
	chair_position: Vector3,
	break_position: Vector3,
	arrival_route: Array[Vector3],
	break_route: Array[Vector3],
	arrival_order: int = -1
) -> void:
	global_position = entry_position
	_home_position = chair_position
	_break_position = break_position
	_arrival_route = arrival_route
	_break_route = break_route
	_campus_duty_active = false
	_campus_duty_return_requested = false
	_campus_duty_return_route.clear()
	_clear_campus_reassignment()
	var stagger_order := worker_id if arrival_order < 0 else arrival_order
	_entry_delay = maxi(0, stagger_order) * ENTRY_STAGGER_SECONDS
	_destination_kind = &"home"


func home_world_position() -> Vector3:
	return _home_position if _home_position != Vector3.ZERO else global_position
	_set_route(_arrival_route)


func configure_break_interaction(
	interaction_kind: StringName,
	face_point: Vector3,
) -> void:
	_break_interaction_kind = interaction_kind
	_break_interaction_face_point = face_point
	_break_interaction_elapsed = 0.0
	_break_interaction_was_active = false
	_break_activity_phase = &"approach"
	if _break_cup_body == null or _break_cup_handle == null:
		return
	_ensure_shared_break_resources()
	var mat_key := &"cup_water" if interaction_kind == &"water" else &"cup_coffee"
	var liq_key := &"liq_water" if interaction_kind == &"water" else &"liq_coffee"
	_break_cup_body.material_override = _shared_break_materials[mat_key]
	_break_cup_handle.material_override = _shared_break_materials[mat_key]
	if _break_cup_liquid != null:
		_break_cup_liquid.material_override = _shared_break_materials[liq_key]


func break_interaction_state() -> Dictionary:
	return {
		"kind": String(_break_interaction_kind),
		"active": _is_break_interaction_active(),
		"phase": String(_break_activity_phase),
		"destination": str(_break_position),
		"face_point": str(_break_interaction_face_point),
		"held_cup_visible": _break_cup != null and _break_cup.visible,
		"held_reading_visible": _break_magazine != null and _break_magazine.visible,
	}


func break_interaction_active() -> bool:
	return _is_break_interaction_active()


func break_interaction_kind_name() -> StringName:
	return _break_interaction_kind


## Walks a released employee out through the authored office route. The current
## safe route is allowed to resolve first when the hen is already in motion, so a
## staffing action never produces a pop, diagonal desk cut, or seated glide.
func depart_office(exit_route: Array[Vector3]) -> void:
	if _destination_kind in [&"departure", &"departed"]:
		return
	_entry_delay = 0.0
	_feed_party_queued = false
	_feed_party_return_requested = false
	_feed_party_active = false
	_campus_duty_active = false
	_campus_duty_return_requested = false
	_campus_duty_return_route.clear()
	_clear_campus_reassignment()
	_set_workstation_presence(false)

	var safe_route: Array[Vector3] = []
	if _is_walking:
		for route_index in range(_route_index, _route.size()):
			safe_route.append(_route[route_index])
	if _destination_kind == &"break":
		var return_from_break := _break_route.duplicate()
		return_from_break.reverse()
		safe_route.append_array(return_from_break)
		safe_route.append(_home_position)
	elif _destination_kind == &"home" and (_is_walking or global_position.distance_to(_home_position) > ARRIVAL_DISTANCE * 2.0):
		if safe_route.is_empty() or safe_route[safe_route.size() - 1].distance_to(_home_position) > ARRIVAL_DISTANCE:
			safe_route.append(_home_position)
	safe_route.append_array(exit_route)
	_destination_kind = &"departure"
	_set_route(safe_route)


func apply_snapshot(worker_snapshot: Dictionary) -> void:
	_apply_career_credential(worker_snapshot)
	var current_claim := worker_snapshot.get("current_claim", {}) as Dictionary
	_apply_hen_intent(
		worker_snapshot.get("hen_intent", {}) as Dictionary,
		float(worker_snapshot.get("progress", 0.0)) if not current_claim.is_empty() else -1.0,
	)
	_apply_flock_bond(worker_snapshot.get("flock_bond", {}) as Dictionary)
	_temperament_id = StringName(String(worker_snapshot.get(
		"temperament_id",
		ChickenState.default_temperament(worker_id),
	)))
	_temperament_idle_style = clampi(int(worker_snapshot.get(
		"temperament_idle_style",
		posmod(worker_id, ChickenState.TEMPERAMENT_ORDER.size()),
	)), 0, ChickenState.TEMPERAMENT_ORDER.size() - 1)
	_temperament_motion_scale = clampf(float(worker_snapshot.get(
		"temperament_motion_scale",
		1.0,
	)), 0.75, 1.25)
	_temperament_focus_scale = clampf(float(worker_snapshot.get(
		"temperament_focus_scale",
		1.0,
	)), 0.75, 1.25)
	var previous_state := _work_state
	_work_state = int(worker_snapshot["state"])
	if previous_state != _work_state:
		_state_elapsed = 0.0
		if _work_state == ChickenState.WorkState.LAYING:
			_start_lay_feedback_timeline()
		elif previous_state == ChickenState.WorkState.LAYING and _lay_release_emitted:
			_lay_feedback_active = false
	_stress = float(worker_snapshot["stress"])
	_fatigue = clampf(float(worker_snapshot.get("fatigue", 0.0)), 0.0, 100.0)
	if _stress >= 65.0:
		_was_strained = true
	elif _was_strained and _stress <= 45.0:
		_was_strained = false
		play_emotion(&"relief")
	var career_level := int(worker_snapshot.get("career_level", _known_career_level))
	if _known_career_level >= 0 and career_level > _known_career_level:
		play_emotion(&"promotion", "career:%d" % career_level)
	_known_career_level = career_level
	if (
		previous_state == _work_state
		or _home_position == Vector3.ZERO
		or _feed_party_active
		or _feed_party_queued
		or _campus_duty_active
	):
		return
	if _work_state == ChickenState.WorkState.BREAK:
		_destination_kind = &"break"
		_set_route(_break_route)
	elif _destination_kind == &"break":
		_destination_kind = &"home"
		var return_route := _break_route.duplicate()
		return_route.reverse()
		_set_route(return_route)
func attend_feed_party(
	outbound_route: Array[Vector3],
	return_route: Array[Vector3],
	attendance_position: Vector3,
	trough_position: Vector3
) -> void:
	if _campus_duty_active:
		return
	_feed_party_outbound_route = outbound_route.duplicate()
	_feed_party_return_route = return_route.duplicate()
	_feed_party_attendance_position = attendance_position
	_feed_party_trough_position = trough_position
	_feed_party_return_requested = false
	if _feed_party_active:
		return
	if _is_walking or _entry_delay > 0.0:
		_feed_party_queued = true
		return
	_begin_feed_party_route()


func return_from_feed_party() -> void:
	if _campus_duty_active:
		return
	if not _feed_party_active:
		_feed_party_queued = false
		return
	if _destination_kind != &"feed_party":
		_feed_party_return_requested = true
		return
	_feed_party_return_requested = false
	_destination_kind = &"feed_return"
	_set_route(_feed_party_return_route)


func is_attending_feed_party() -> bool:
	return _feed_party_active and _destination_kind == &"feed_party"


## Sends this employee from her current safe office route to an authored campus
## duty station. Campus duty is deliberately presentation-only: staffing and
## persistence remain owned by the simulation, while this view owns the commute.
func assign_campus_duty(
	outbound_route: Array[Vector3],
	duty_position: Vector3,
	face_point: Vector3
) -> void:
	if _campus_duty_active:
		if _destination_kind == &"campus_return" or _campus_duty_return_requested:
			_campus_reassignment_queued = true
			_campus_reassignment_outbound_route = outbound_route.duplicate()
			_campus_reassignment_position = duty_position
			_campus_reassignment_face_point = face_point
		return
	if (
		_predator_captured
		or _panic_active
		or _destination_kind in [&"departure", &"departed"]
	):
		return

	var safe_route := _safe_route_home_for_campus_duty()
	safe_route.append_array(outbound_route)
	if safe_route.is_empty() or safe_route[safe_route.size() - 1].distance_to(duty_position) > ARRIVAL_DISTANCE:
		safe_route.append(duty_position)

	_entry_delay = 0.0
	_feed_party_active = false
	_feed_party_queued = false
	_feed_party_return_requested = false
	_campus_duty_active = true
	_campus_duty_return_requested = false
	_campus_duty_position = duty_position
	_campus_duty_face_point = face_point
	_campus_duty_return_route.clear()
	_clear_campus_reassignment()
	_destination_kind = &"campus_outbound"
	_set_workstation_presence(false)
	_set_route(safe_route)


## Requests the authored trip back to the workstation. If the employee is still
## outbound, she reaches the duty socket first instead of cutting diagonally
## through the campus, then follows this return route on the next route beat.
func return_from_campus_duty(return_route: Array[Vector3]) -> void:
	if not _campus_duty_active:
		return
	_campus_duty_return_route = return_route.duplicate()
	if (
		_campus_duty_return_route.is_empty()
		or _campus_duty_return_route[_campus_duty_return_route.size() - 1].distance_to(_home_position) > ARRIVAL_DISTANCE
	):
		_campus_duty_return_route.append(_home_position)
	_set_workstation_presence(false)
	if _destination_kind == &"campus_outbound":
		_campus_duty_return_requested = true
		return
	if _destination_kind == &"campus_duty":
		_begin_campus_return_route()


func has_campus_duty_assignment() -> bool:
	return _campus_duty_active


func is_at_campus_duty_station() -> bool:
	return _campus_duty_active and _destination_kind == &"campus_duty"


func campus_duty_phase() -> StringName:
	if not _campus_duty_active:
		return &""
	return _destination_kind


func is_seated_at_workstation() -> bool:
	return (
		_is_at_workstation
		and _seat_blend >= 0.92
		and _destination_kind == &"home"
		and not _is_walking
		and not _feed_party_active
		and not _feed_party_queued
		and not _campus_duty_active
		and global_position.distance_to(_home_position) <= ARRIVAL_DISTANCE * 2.0
	)


## Places the featured employee at her authored chair while a blocking campaign
## card is transitioning away. The cold open uses this presentation seam so an
## immediate New/Continue action cannot frame the flock bunched at the entrance.
## Office only calls it while the simulation is still paused for its directive.
func stage_at_workstation_for_introduction() -> void:
	if (
		_home_position == Vector3.ZERO
		or _predator_captured
		or _campus_duty_active
		or _destination_kind in [&"departure", &"departed"]
	):
		return
	_entry_delay = 0.0
	_route.clear()
	_route_index = 0
	_is_walking = false
	_feed_party_active = false
	_feed_party_queued = false
	_feed_party_return_requested = false
	_destination_kind = &"home"
	global_position = _home_position
	rotation.y = 0.0
	_seat_blend = 1.0
	_walk_blend = 0.0
	_set_workstation_presence(true)


func egg_lay_origin_global() -> Vector3:
	if _egg_socket != null and is_instance_valid(_egg_socket):
		return _egg_socket.global_position
	return global_position + Vector3(0.0, 0.72, -0.24)


func accessory_signature() -> String:
	return _accessory_signature


func visible_accessory_names() -> Array[StringName]:
	return _visible_accessories.duplicate()


## Sets the cadence for visual-only imported animation and secondary-motion
## evaluation. Route movement and every gameplay-facing contact/release timeline
## continue at the physics rate. A non-positive rate restores per-frame visual
## sampling for the High preset.
func set_presentation_update_rate_hz(rate_hz: float) -> void:
	_presentation_update_interval = 1.0 / rate_hz if rate_hz > 0.0 else 0.0
	if _presentation_update_interval <= 0.0:
		_presentation_update_accumulator = 0.0
		return
	# Split workers across the available physics-frame slots. Without this
	# stable per-worker phase, all six skeletons wake on the same alternate
	# frame at 30 Hz, replacing redundant work with a visible CPU pulse.
	var presentation_slots := maxi(
		1,
		ceili(float(Engine.physics_ticks_per_second) / rate_hz),
	)
	var presentation_slot := posmod(worker_id, presentation_slots)
	_presentation_update_accumulator = (
		_presentation_update_interval
		* float(presentation_slot)
		/ float(presentation_slots)
	)


## Keeps semantic world-pin handoffs accessible without removing the state
## change itself. The preference may arrive before the marker is constructed.
func set_reduced_motion(enabled: bool) -> void:
	_reduced_motion = enabled
	if enabled:
		_reset_hen_intent_transition()
		_reset_priority_peck_ready_feedback()
		_reset_team_lift_feedback()
		_reset_dispatch_recommendation_handoff()


## Keeps a live employee in the exact same world-space route position while a
## management pause owns the simulation. Ambient pose and causal action feedback
## still animate, so a paused office remains alive without silently completing
## entrances, break returns, or departures behind a blocking surface.
func set_route_progress_held(held: bool) -> void:
	_route_progress_held = held


## Ordinary desk and breakroom travel consumes the same accelerated shift time
## as the worker's authoritative claim progress. Event routes (Feed Party,
## campus, departure and panic) deliberately retain their real-time staging.
func set_route_time_scale(multiplier: float) -> void:
	_route_time_scale = clampf(multiplier, 1.0, 10.0)


func route_time_scale() -> float:
	return _route_time_scale


func is_route_progress_held() -> bool:
	return _route_progress_held


func _route_uses_realtime_staging() -> bool:
	return _destination_kind in [
		&"feed_outbound",
		&"feed_party",
		&"feed_return",
		&"campus_outbound",
		&"campus_duty",
		&"campus_return",
		&"departure",
		&"panic",
	]


func _ordinary_route_progress_blocked() -> bool:
	# Authored event/lifecycle routes must finish even while production is held.
	return _route_progress_held and not _route_uses_realtime_staging()


func presentation_update_rate_hz() -> float:
	if _presentation_update_interval <= 0.0:
		return 0.0
	return 1.0 / _presentation_update_interval


## On-demand instrumentation for scene-binding regressions. This allocates only
## when explicitly queried by a test or diagnostic; normal presentation frames
## read the cached Node3D and bone references directly.
func model_binding_diagnostics() -> Dictionary:
	var cached_wing_bones := 0
	for bone_index in [
		_wing_left_bone,
		_wing_right_bone,
		_wing_left_tip_bone,
		_wing_right_tip_bone,
	]:
		if bone_index >= 0:
			cached_wing_bones += 1
	return {
		"accessory_nodes_cached": _accessory_nodes.size(),
		"accessory_nodes_expected": ACCESSORY_NAMES.size(),
		"visible_accessory_nodes_cached": _visible_accessory_nodes.size(),
		"secondary_motion_accessories_cached": _secondary_motion_accessories.size(),
		"skeleton_cached": _skeleton != null,
		"wing_bones_cached": cached_wing_bones,
		"authored_wing_pose": _use_authored_wing_pose,
		"temperament_id": _temperament_id,
		"temperament_idle_style": _temperament_idle_style,
		"temperament_motion_scale": _temperament_motion_scale,
		"temperament_focus_scale": _temperament_focus_scale,
		"visible_shadow_casters": _visible_shadow_caster_count(),
		"presentation_update_rate_hz": presentation_update_rate_hz(),
		"presentation_update_count": _presentation_update_count,
	}


func play_peck_assist_feedback(rating: StringName) -> void:
	_reset_priority_peck_ready_feedback()
	_peck_assist_rating = rating
	_priority_peck_timeline_active = true
	_priority_peck_elapsed = 0.0
	_priority_peck_next_contact = 0
	trigger_joy_hop(1.15 if rating == &"perfect" else 0.82)
	# Restart the authored clip so the procedural three-peck emphasis and the
	# connected Blender rig share a stable, locally-reset flourish.
	_active_model_animation = &""
	_play_model_animation(ANIMATION_PECK)


func trigger_joy_hop(strength: float = 1.0) -> void:
	if _reduced_motion or _predator_captured:
		return
	var clamped := clampf(strength, 0.2, 1.8)
	_juice_squash_offset = clampf(_juice_squash_offset - 0.095 * clamped, -0.18, 0.22)
	_juice_squash_velocity = maxf(_juice_squash_velocity, 2.35 * clamped)


## Delay from the beginning of Chicken_Lay to its authored release key. This is
## public so Office integration and focused tests can share the same source of
## truth without duplicating Blender frame assumptions.
func lay_release_delay_seconds() -> float:
	if _lay_feedback_active:
		return _lay_release_delay
	return _calculate_lay_release_delay_seconds()


func _calculate_lay_release_delay_seconds() -> float:
	var clip_length := 0.0
	if (
		_animation_player != null
		and _animation_names.has(ANIMATION_LAY)
		and _animation_player.has_animation(_animation_names[ANIMATION_LAY])
	):
		var lay_animation := _animation_player.get_animation(_animation_names[ANIMATION_LAY])
		if lay_animation != null:
			clip_length = lay_animation.length
	var authored_delay := (
		clip_length * LAY_RELEASE_NORMALIZED_TIME
		if clip_length > 0.0
		else LAY_RELEASE_FALLBACK_SECONDS
	)
	return authored_delay / _model_animation_speed(ANIMATION_LAY)


func _physics_process(delta: float) -> void:
	if _predator_captured:
		return
	var route_delta := delta * (1.0 if _route_uses_realtime_staging() else _route_time_scale)
	var micromanaged_target := 1.0 if _micromanaged_active and is_seated_at_workstation() else 0.0
	_micromanaged_blend = move_toward(_micromanaged_blend, micromanaged_target, delta * 5.2)
	if _micromanaged_active and is_seated_at_workstation():
		_micromanaged_elapsed += delta
		if not _micromanaged_barked and _micromanaged_elapsed >= 0.52:
			_micromanaged_barked = true
			if _short_bark_label != null and not _short_bark_label.visible:
				var bark_idx := posmod(worker_id + _micromanaged_serial, MICROMANAGED_EMPLOYEE_BARKS.size())
				play_short_bark(MICROMANAGED_EMPLOYEE_BARKS[bark_idx], &"risk")
	var peck_haste := (1.0 + 0.36 * _micromanaged_blend) if (_work_state == ChickenState.WorkState.WORKING and not _is_walking) else 1.0
	_phase += route_delta if _is_walking and not _ordinary_route_progress_blocked() else (delta * peck_haste)
	_state_elapsed += delta
	var mood_blend := 1.0 - exp(-16.0 * delta)
	_display_stress = _stress if _display_stress < 0.0 else lerpf(_display_stress, _stress, mood_blend)
	_display_fatigue = _fatigue if _display_fatigue < 0.0 else lerpf(_display_fatigue, _fatigue, mood_blend)
	if not _ordinary_route_progress_blocked():
		if _panic_active:
			_panic_remaining = maxf(0.0, _panic_remaining - delta)
			if _panic_remaining <= 0.0:
				_panic_active = false
				_destination_kind = &"home"
				_set_route([_home_position])
		_advance_route(route_delta)
		_update_break_interaction_timeline(route_delta)
	_advance_feedback_timelines(delta)
	_expression.advance(delta, _expression_available())
	_reaction_work_blend = move_toward(_reaction_work_blend, 0.0 if not _expression.reaction.is_empty() and _expression_available() else 1.0, delta * 8.0)
	_update_pose_blends(route_delta if _is_walking and not _ordinary_route_progress_blocked() else delta)
	# Hidden workers must continue routes and gameplay-facing contact timelines,
	# but their model transforms do not need to be rewritten until visible again.
	# The next visible physics frame derives the complete pose from current state.
	if not is_visible_in_tree():
		_presentation_update_accumulator = _presentation_update_interval
		return
	_presentation_update_accumulator += delta
	if (
		_presentation_update_interval > 0.0
		and _presentation_update_accumulator + 0.000001 < _presentation_update_interval
	):
		return
	var presentation_delta := (
		_presentation_update_accumulator
		if _presentation_update_interval > 0.0
		else delta
	)
	_presentation_update_accumulator = 0.0
	_presentation_update_count += 1
	_restore_expression_wings()
	_restore_head_offset()
	_animate_pose()
	# Sample the imported body/head/leg clip before applying behavioral wing
	# deformation. In automatic mode AnimationPlayer evaluated later in the
	# frame and silently replaced the final behavioral wing pose.
	if _animation_player != null:
		_animation_player.advance(
			presentation_delta * (
				_route_time_scale
				if _is_walking and not _route_uses_realtime_staging()
				and not _ordinary_route_progress_blocked() else 1.0
			)
			* _expressive_work_playback_scale()
		)
		# The authored beak and the desk's contact signal share one ballistic phase.
		# Drive the full coil -> whip-strike -> tactile rebound -> inspect curve.
		if _active_model_animation == ANIMATION_PECK and _destination_kind == &"home" and not _is_walking:
			var anim_len := _animation_player.current_animation_length
			if _priority_peck_timeline_active:
				var contact := _priority_peck_contact_strength()
				_animation_player.seek(anim_len * lerpf(4.5 / 27.0, 10.5 / 27.0, contact * contact) * _work_blend, true)
			else:
				var clip_norm := _ambient_peck_clip_normalized()
				_animation_player.seek(anim_len * clip_norm * _work_blend, true)
	_animate_secondary_motion(presentation_delta)
	_apply_wing_actuation()
	_apply_expression_pose()
	_apply_support_contact()
	_apply_head_offset()


## Freezes normal office behavior so a predator encounter can reparent this
## exact live employee model to a jaw socket without route/seat code fighting it.
func begin_predator_capture() -> void:
	_predator_captured = true
	_entry_delay = 0.0
	_route.clear()
	_route_index = 0
	_is_walking = false
	_feed_party_active = false
	_feed_party_queued = false
	_feed_party_return_requested = false
	_campus_duty_active = false
	_campus_duty_return_requested = false
	_campus_duty_return_route.clear()
	_clear_campus_reassignment()
	_set_workstation_presence(false)
	if _animation_player != null:
		_animation_player.stop()


## Sends a surviving employee through a short scatter route after a predator
## takes a flockmate. The torso is not weighted to the wing bones.
func begin_predator_panic(threat_origin: Vector3) -> void:
	if _predator_captured or _destination_kind in [&"departure", &"departed"]:
		return
	_panic_active = true
	_panic_remaining = PANIC_DURATION + float(posmod(worker_id, 3)) * 0.28
	_panic_threat_origin = threat_origin
	_entry_delay = 0.0
	_feed_party_active = false
	_feed_party_queued = false
	_feed_party_return_requested = false
	_campus_duty_active = false
	_campus_duty_return_requested = false
	_campus_duty_return_route.clear()
	_clear_campus_reassignment()
	_set_workstation_presence(false)
	_destination_kind = &"panic"
	_set_route(_build_panic_route())


func _build_panic_route() -> Array[Vector3]:
	var away := global_position - _panic_threat_origin
	away.y = 0.0
	if away.length_squared() < 0.001:
		away = Vector3(0.0, 0.0, 1.0)
	away = away.normalized()
	var lateral := Vector3(-away.z, 0.0, away.x)
	var side_sign := -1.0 if posmod(worker_id, 2) == 0 else 1.0
	var first := global_position + away * 1.25 + lateral * side_sign * 0.72
	var second := first + away * 1.42 - lateral * side_sign * 0.48
	var third := second + away * 0.92 + lateral * side_sign * 0.36
	return [first, second, third]


## Applies the ragdoll response to the existing chicken rig. The outer model is
## attached at its NeckGripSocket; the body then swings beneath that fixed
## clamp point.  Do not move HeadPivot here: it carries the grip socket and
## must stay seated in the fox's jaws throughout the shake.
func apply_predator_limp_pose(body_swing: Vector2, neck_actuation: float) -> void:
	if not _predator_captured:
		return
	_body_pivot.rotation = Vector3(0.34 + neck_actuation * 0.72, 0.0, body_swing.y * 0.82)
	_head_pivot.position = _head_rest_position
	_head_pivot.rotation = Vector3.ZERO
	_wing_left.rotation = Vector3(0.12, 0.0, -0.68 - body_swing.y * 1.05)
	_wing_right.rotation = Vector3(0.12, 0.0, 0.68 - body_swing.y * 1.05)
	_use_authored_wing_pose = false
	_apply_wing_actuation()
	_leg_left.rotation = Vector3(-1.04 + body_swing.x * 0.72, 0.20, 0.0)
	_leg_right.rotation = Vector3(-1.04 - body_swing.x * 0.72, -0.20, 0.0)


## Local-space neck clamp point used by the predator jaw socket. It is taken
## from the real imported rig, not a guessed model-height constant.
func predator_neck_local_offset() -> Vector3:
	if _neck_grip_socket != null and is_instance_valid(_neck_grip_socket):
		return to_local(_neck_grip_socket.global_position)
	# Compatibility fallback for an old imported employee asset.
	var neck_base := _head_pivot.position + Vector3(0.0, -0.18, 0.0)
	return _visual_root.transform * neck_base


func _advance_feedback_timelines(delta: float) -> void:
	if _priority_peck_timeline_active:
		_priority_peck_elapsed += delta
		# A while-loop preserves contact order even when a slow frame crosses more
		# than one marker. Restarting the action always resets the local index.
		while (
			_priority_peck_next_contact < PRIORITY_PECK_CONTACT_TIMES.size()
			and _priority_peck_elapsed
				>= PRIORITY_PECK_CONTACT_TIMES[_priority_peck_next_contact]
		):
			priority_peck_contact.emit(
				worker_id,
				_priority_peck_next_contact,
				_peck_assist_rating,
			)
			_priority_peck_next_contact += 1
		if _priority_peck_elapsed >= PRIORITY_PECK_FEEDBACK_DURATION:
			_priority_peck_timeline_active = false
			if _peck_assist_rating in [&"strong", &"perfect"]:
				play_emotion(&"proud")

	_advance_ambient_work_contact()

	if not _lay_feedback_active:
		return
	_lay_feedback_elapsed += delta
	var just_released := false
	if (
		not _lay_release_emitted
		and _lay_feedback_elapsed >= _lay_release_delay
	):
		_lay_release_emitted = true
		just_released = true
		trigger_joy_hop(1.10)
		lay_release_reached.emit(worker_id)
	# If a high simulation speed ends LAYING early, hold the authored action only
	# until its release frame. The release remains visible and signals exactly
	# once without slowing or mutating the simulation itself.
	if (
		_lay_release_emitted
		and _work_state != ChickenState.WorkState.LAYING
		and not just_released
	):
		_lay_feedback_active = false


func _advance_ambient_work_contact() -> void:
	var can_contact := (
		_work_state == ChickenState.WorkState.WORKING
		and _is_at_workstation
		and not _is_walking
		and not _priority_peck_timeline_active
		and not _predator_captured
		and _seat_blend >= 0.92
		and _work_blend >= 0.72
	)
	if not can_contact:
		_work_peck_contact_armed = true
		return
	var peck_wave := _ambient_peck_wave()
	if peck_wave <= 0.24:
		_work_peck_contact_armed = true
	elif _work_peck_contact_armed and peck_wave >= 0.93:
		_work_peck_contact_armed = false
		_work_peck_contact_serial += 1
		work_peck_contact.emit(worker_id, _work_peck_contact_serial)


func _start_lay_feedback_timeline() -> void:
	_lay_feedback_active = true
	_lay_feedback_elapsed = 0.0
	_lay_release_emitted = false
	_lay_release_delay = _calculate_lay_release_delay_seconds()
	_active_model_animation = &""


func _advance_route(delta: float) -> void:
	if _entry_delay > 0.0:
		_entry_delay = maxf(0.0, _entry_delay - delta)
		return
	if _route_index >= _route.size():
		_is_walking = false
		if _destination_kind == &"home":
			global_position = _home_position
			rotation.y = lerp_angle(rotation.y, 0.0, minf(1.0, delta * 8.0))
			if _feed_party_queued:
				_begin_feed_party_route()
		elif _destination_kind == &"break":
			global_position = _break_position
			_face_point(_break_interaction_face_point, delta)
			if _feed_party_queued:
				_begin_feed_party_route()
		elif _destination_kind == &"feed_outbound":
			global_position = _feed_party_attendance_position
			_face_point(_feed_party_trough_position, delta)
			_destination_kind = &"feed_party"
			feed_party_attendance_ready.emit(worker_id)
			if _feed_party_return_requested:
				return_from_feed_party()
		elif _destination_kind == &"feed_party":
			_face_point(_feed_party_trough_position, delta)
		elif _destination_kind == &"feed_return":
			global_position = _home_position
			rotation.y = lerp_angle(rotation.y, 0.0, minf(1.0, delta * 8.0))
			_destination_kind = &"home"
			_feed_party_active = false
			feed_party_attendance_completed.emit(worker_id)
		elif _destination_kind == &"campus_outbound":
			global_position = _campus_duty_position
			_face_point(_campus_duty_face_point, delta)
			_destination_kind = &"campus_duty"
			if _campus_duty_return_requested:
				_begin_campus_return_route()
		elif _destination_kind == &"campus_duty":
			_face_point(_campus_duty_face_point, delta)
		elif _destination_kind == &"campus_return":
			global_position = _home_position
			rotation.y = lerp_angle(rotation.y, 0.0, minf(1.0, delta * 8.0))
			_destination_kind = &"home"
			_campus_duty_active = false
			_campus_duty_return_requested = false
			_campus_duty_return_route.clear()
			if _campus_reassignment_queued:
				var next_outbound_route := _campus_reassignment_outbound_route.duplicate()
				var next_duty_position := _campus_reassignment_position
				var next_face_point := _campus_reassignment_face_point
				_clear_campus_reassignment()
				assign_campus_duty(next_outbound_route, next_duty_position, next_face_point)
		elif _destination_kind == &"departure":
			_destination_kind = &"departed"
			office_departure_completed.emit(worker_id)
		elif _destination_kind == &"panic" and _panic_active:
			_set_route(_build_panic_route())
		return

	var target := _route[_route_index]
	var offset := target - global_position
	offset.y = 0.0
	if offset.length() <= ARRIVAL_DISTANCE:
		global_position.x = target.x
		global_position.z = target.z
		_route_index += 1
		return

	_is_walking = true
	var direction := offset.normalized()
	# Finish standing up before translating away from a chair.  This small gate
	# removes the characteristic seated glide while keeping route timing stable.
	if _seat_blend > 0.08:
		var stand_yaw := atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, stand_yaw, minf(1.0, delta * 7.0))
		return
	var movement_speed := PANIC_RUN_SPEED if _panic_active else WALK_SPEED
	if not _panic_active and _destination_kind in [&"campus_outbound", &"campus_return"]:
		# Campus posts are deliberately far from the desk floor. A brisk authored
		# commute keeps staffing responsive while retaining every collision-safe
		# waypoint and the ordinary walk silhouette.
		movement_speed *= CAMPUS_COMMUTE_SPEED_MULTIPLIER
	global_position += direction * minf(movement_speed * delta, offset.length())
	# Blender's -Y character forward imports as Godot +Z.
	var target_yaw := atan2(direction.x, direction.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 9.0))


func _animate_pose() -> void:
	_reset_pose()
	_update_break_interaction_prop()
	if _panic_active:
		_play_model_animation(ANIMATION_PANIC)
		_apply_walk_pose()
		_apply_panic_pose()
	elif _is_walking:
		_play_model_animation(ANIMATION_IDLE if _seat_blend > 0.08 else ANIMATION_WALK)
		_apply_walk_pose()
	elif _destination_kind == &"feed_party":
		_play_model_animation(ANIMATION_PECK)
		_apply_feeding_pose()
	elif _destination_kind == &"home":
		if _work_state == ChickenState.WorkState.LAYING or _lay_feedback_active:
			_play_model_animation(ANIMATION_LAY)
		elif _work_state == ChickenState.WorkState.WORKING:
			_play_model_animation(ANIMATION_PECK)
		else:
			_play_model_animation(ANIMATION_SIT)
		_apply_seated_pose()
	else:
		_play_model_animation(
			ANIMATION_SIT
			if _break_interaction_kind == &"lounge" and _is_break_interaction_active() else
			ANIMATION_IDLE
		)
		_apply_break_pose()


func _update_pose_blends(delta: float) -> void:
	var seat_target := 1.0 if (
		_destination_kind == &"home"
		and not _is_walking
		and _route_index >= _route.size()
		and absf(wrapf(rotation.y, -PI, PI)) < 0.12
	) else 0.0
	_seat_blend = move_toward(_seat_blend, seat_target, delta * (2.8 if seat_target > _seat_blend else 3.8))
	_walk_blend = move_toward(_walk_blend, 1.0 if _is_walking and _seat_blend <= 0.08 and not _ordinary_route_progress_blocked() else 0.0, delta * 5.5)
	if _reduced_motion or delta <= 0.0001:
		_turn_bank_angle = 0.0
		_previous_route_yaw = rotation.y
	else:
		var yaw_rate := wrapf(rotation.y - _previous_route_yaw, -PI, PI) / maxf(delta, 0.004)
		_previous_route_yaw = rotation.y
		var bank_target := clampf(-yaw_rate * 0.038, -0.14, 0.14) * _walk_blend
		_turn_bank_angle = lerpf(_turn_bank_angle, bank_target, minf(1.0, delta * 10.0))
	_work_blend = move_toward(
		_work_blend,
		1.0 if _work_state == ChickenState.WorkState.WORKING and seat_target > 0.0 else 0.0,
		delta * 4.0
	)
	_lay_blend = move_toward(
		_lay_blend,
		1.0 if _work_state == ChickenState.WorkState.LAYING and seat_target > 0.0 else 0.0,
		delta * 3.2
	)
	# Gameplay presence follows the visible seated pose, not merely arrival at
	# the chair coordinate. Production therefore cannot resume mid-transition.
	if seat_target > 0.0 and _seat_blend >= 0.92:
		_set_workstation_presence(true)


func _reset_pose() -> void:
	_desk_peck_strength = 0.0
	_body_pivot.position = Vector3.ZERO
	_body_pivot.rotation = Vector3.ZERO
	_body_pivot.scale = Vector3(1.0, lerpf(1.0, 0.92, clampf(_display_stress / 100.0, 0.0, 1.0)), 1.0)
	_head_pivot.rotation = Vector3.ZERO
	_head_pivot.position = _head_rest_position
	_wing_left.rotation = Vector3.ZERO
	_wing_right.rotation = Vector3.ZERO
	_use_authored_wing_pose = true
	_leg_left.rotation = Vector3.ZERO
	_leg_right.rotation = Vector3.ZERO
	_leg_left.position = _leg_left_rest
	_leg_right.position = _leg_right_rest


func _apply_walk_pose() -> void:
	var gait_angle := _phase * 9.5 + float(worker_id) * 0.55
	var stride := sin(gait_angle) * _walk_blend
	var footfall := absf(stride)
	var stand_ease := _seat_blend * _seat_blend * (3.0 - 2.0 * _seat_blend)
	var free_walk := 1.0 - stand_ease
	var hop_arc := sin(_seat_blend * PI) * (0.0 if _reduced_motion else 0.088)
	_body_pivot.position.y = lerpf(0.045 + footfall * 0.068, 0.55, stand_ease) + hop_arc
	_body_pivot.position.z = lerpf(sin(gait_angle * 2.0) * 0.018 * _walk_blend, 0.025, stand_ease)
	_body_pivot.rotation.x = lerpf(0.032 + footfall * 0.028, -0.07, stand_ease) + sin(_seat_blend * PI) * 0.08
	_body_pivot.rotation.y = -stride * 0.045 * free_walk
	_body_pivot.rotation.z = (stride * 0.064 + _turn_bank_angle) * free_walk
	# Authentic avian thrust-and-hold head bob + horizon-leveling counter-roll on turns
	var head_thrust := sin(gait_angle * 2.0 - 0.55) * _walk_blend * free_walk
	_head_pivot.position = _head_rest_position + Vector3(0.0, footfall * 0.014 * free_walk, head_thrust * 0.038)
	_head_pivot.rotation.x = -0.065 + head_thrust * 0.095 - sin(_seat_blend * PI) * 0.10
	_head_pivot.rotation.z = (-stride * 0.045 - _turn_bank_angle * 0.68) * free_walk
	# Crisp alternating foot-lift clearance arc
	var left_lift := maxf(0.0, cos(gait_angle)) * _walk_blend * free_walk
	var right_lift := maxf(0.0, -cos(gait_angle)) * _walk_blend * free_walk
	_leg_left.rotation.x = lerpf(stride * 0.72, -0.82, stand_ease)
	_leg_right.rotation.x = lerpf(-stride * 0.72, -0.82, stand_ease)
	_leg_left.position = _leg_left_rest + Vector3(0.0, left_lift * 0.068, left_lift * 0.032)
	_leg_right.position = _leg_right_rest + Vector3(0.0, right_lift * 0.068, right_lift * 0.032)


func _apply_panic_pose() -> void:
	# ChickenView owns the live skeleton's wing pose, so mirror the authored
	# panic action here as well. This keeps the separate feather meshes flapping
	# in-game instead of allowing a procedural walk pose to override the clip.
	var flap := (sin(_phase * 18.0 + worker_id * 0.67) + 1.0) * 0.5
	_wing_left.rotation = Vector3(0.10, 0.0, lerpf(-0.12, 1.05, flap))
	_wing_right.rotation = Vector3(0.10, 0.0, lerpf(0.12, -1.05, flap))
	_use_authored_wing_pose = false
	_head_pivot.rotation.y += sin(_phase * 11.0 + worker_id) * 0.18


func _apply_seated_pose() -> void:
	# Ease onto the 0.54 m chair seat with a small anticipatory crouch. Folded
	# feet stay visibly below the belly instead of vanishing into the cushion.
	# The imported Blender clip owns the wing bones here, exactly as it does for
	# the manager chicken. Procedural work feedback stays on the connected torso
	# and head so it cannot disturb that known-good body-side silhouette.
	var seat := _seat_blend * _seat_blend * (3.0 - 2.0 * _seat_blend)
	# Crisp hop-onto-perch arc as the hen springs onto the 0.54 m chair cushion!
	var perch_hop := sin(_seat_blend * PI) * (0.0 if _reduced_motion else 0.078)
	_body_pivot.position.y = 0.55 * seat + perch_hop
	_body_pivot.position.z = 0.035 * seat
	_body_pivot.rotation.x = lerpf(0.0, -0.075, seat) + sin(_seat_blend * PI) * (0.0 if _reduced_motion else 0.065)
	_leg_left.rotation.x = lerpf(0.0, -0.82, seat)
	_leg_right.rotation.x = lerpf(0.0, -0.82, seat)

	if _lay_feedback_active:
		_apply_laying_pose()
		return

	match ChickenState.WorkState.WORKING if _work_blend > 0.001 else _work_state:
		ChickenState.WorkState.WORKING:
			# Organic avian ballistic peck: saccadic target fixation & neck coil,
			# rapid whip-snap downward beak strike, tactile key rebound, and varied
			# scan/double-tap clusters across the keyboard width.
			var priority_contact := _priority_peck_contact_strength()
			var peck_cycle := (
				priority_contact
				if _priority_peck_timeline_active
				else _ambient_peck_wave()
			)
			var coil := (
				_priority_peck_coil_strength()
				if _priority_peck_timeline_active
				else _ambient_peck_coil()
			) * _work_blend
			var peck := peck_cycle * peck_cycle * _work_blend
			_desk_peck_strength = peck
			var assist_emphasis := (
				(0.082 if _peck_assist_rating == &"perfect" else 0.050)
				* priority_contact
			)
			var key_aim := _sample_peck_key_aim() * _work_blend
			# Chest stays attentively leaned over the desk while neck coils & strikes
			_body_pivot.rotation.x += (0.145 - coil * 0.020 + peck * 0.165) * _work_blend
			_body_pivot.rotation.y += key_aim.x * 0.22
			_body_pivot.position.z += (-coil * 0.015 + peck * 0.032) * _work_blend
			_body_pivot.position.y += coil * 0.014 - peck * (0.022 + assist_emphasis * 0.10)
			# Saccadic avian head-fixation: locks onto target key before snapping down
			_head_pivot.rotation.x += -coil * 0.13 + peck * 0.35
			_head_pivot.rotation.y += key_aim.x
			_head_pivot.rotation.z += key_aim.y
			var tired := smoothstep(40.0, 85.0, _display_fatigue)
			var strained := smoothstep(45.0, 85.0, _display_stress)
			_body_pivot.position.y -= tired * 0.055 * seat
			_body_pivot.rotation.x -= tired * 0.055 * seat
			_head_pivot.rotation.z += strained * (0.09 if _reduced_motion else 0.09 + sin(_phase * 1.15 + worker_id) * 0.035)
		ChickenState.WorkState.LAYING:
			_apply_laying_pose()
		_:
			_head_pivot.rotation.x = sin(_phase * 1.4 * _temperament_motion_scale + worker_id) * 0.045


func _organic_peck_beat_phase() -> Vector3:
	# Returns Vector3(beat_index, u_in_beat, is_scan_pause) for organic clustered pecking.
	var rate := 1.72 * _temperament_focus_scale
	var raw := _phase * rate + float(worker_id) * 0.77
	var beat_idx := floorf(raw)
	var u := raw - beat_idx
	# Every 5th/6th beat is a brief inquisitive avian reading/cock-head beat so hens
	# type in lively organic bursts — unless the manager is breathing down her neck!
	var cluster_len := 5 + posmod(worker_id, 2)
	var is_scan := 1.0 if (not _reduced_motion and _micromanaged_blend < 0.45 and posmod(int(beat_idx) + worker_id * 2, cluster_len) == cluster_len - 1) else 0.0
	return Vector3(beat_idx, u, is_scan)


func _ambient_peck_wave() -> float:
	var beat := _organic_peck_beat_phase()
	if beat.z > 0.5:
		return 0.0
	var u := beat.y
	var strike := 0.0
	if u >= 0.32 and u <= 0.48:
		# Fast whip-snap ballistic downward strike (peaks cleanly at 1.0 >= 0.93)
		strike = smoothstep(0.32, 0.47, u)
	elif u > 0.48 and u <= 0.66:
		# Crisp elastic rebound off the keycap back below 0.20 (re-arms <= 0.24)
		strike = 1.0 - smoothstep(0.48, 0.64, u) * 0.84
	elif u > 0.66 and u < 0.88:
		# Subtle tactile settle
		strike = 0.16 * (1.0 - smoothstep(0.66, 0.88, u))
	var check_pause := HenExpressionScript.work_check(_phase, worker_id) * (1.0 - _micromanaged_blend)
	var gate := (1.0 - check_pause) * (1.0 - _social_attention * 0.85) * _reaction_work_blend
	return strike * gate


func _ambient_peck_coil() -> float:
	if _reduced_motion:
		return 0.0
	var beat := _organic_peck_beat_phase()
	var check_pause := HenExpressionScript.work_check(_phase, worker_id) * (1.0 - _micromanaged_blend)
	var gate := (1.0 - check_pause) * (1.0 - _social_attention * 0.85) * _reaction_work_blend
	if beat.z > 0.5:
		# Gentle inquisitive upward head poise while scanning the claim sheet
		return sin(beat.y * PI) * 0.65 * gate
	if beat.y < 0.34:
		return sin((beat.y / 0.34) * PI) * gate
	return 0.0


func _ambient_peck_clip_normalized() -> float:
	var beat := _organic_peck_beat_phase()
	var check_pause := HenExpressionScript.work_check(_phase, worker_id) * (1.0 - _micromanaged_blend)
	var gate := (1.0 - check_pause) * (1.0 - _social_attention * 0.85) * _reaction_work_blend
	if beat.z > 0.5 or gate <= 0.02:
		return (19.0 / 27.0) * sin(beat.y * PI) * 0.25 * gate
	var u := beat.y
	var frame_norm := 0.0
	if u < 0.32:
		frame_norm = lerpf(0.0, 5.0 / 27.0, smoothstep(0.0, 0.32, u))
	elif u <= 0.48:
		frame_norm = lerpf(5.0 / 27.0, 10.5 / 27.0, smoothstep(0.32, 0.48, u))
	else:
		frame_norm = lerpf(10.5 / 27.0, 1.0, smoothstep(0.48, 0.96, u))
	return frame_norm * gate


func _sample_peck_key_aim() -> Vector2:
	if _reduced_motion:
		return Vector2.ZERO
	if _priority_peck_timeline_active:
		# Sweeping 3-key flourish: left key -> right key -> centered power strike!
		var hit_idx := clampi(_priority_peck_next_contact, 0, 2)
		var sweep_yaw: float = [-0.14, 0.13, 0.0][hit_idx]
		var sweep_cock: float = [0.07, -0.07, 0.0][hit_idx]
		return Vector2(sweep_yaw, sweep_cock)
	var beat := _organic_peck_beat_phase()
	var b_cur := beat.x
	var b_prev := b_cur - 1.0
	var cur_yaw := sin(b_cur * 2.399 + float(worker_id) * 1.73) * 0.145
	var prev_yaw := sin(b_prev * 2.399 + float(worker_id) * 1.73) * 0.145
	var cur_cock := cos(b_cur * 1.618 + float(worker_id) * 0.91) * 0.068
	var prev_cock := cos(b_prev * 1.618 + float(worker_id) * 0.91) * 0.068
	# Avian saccade-and-lock: snap to new target early in coil, hold rock-steady during strike!
	var lock_t := smoothstep(0.02, 0.22, beat.y)
	var gate := (1.0 - HenExpressionScript.work_check(_phase, worker_id)) * (1.0 - _social_attention * 0.85) * _reaction_work_blend
	if beat.z > 0.5:
		# Quick curious scan across the line during reading beat
		cur_yaw = sin((beat.y * 1.6 + b_cur) * 2.1) * 0.18
		cur_cock *= 1.35
	return Vector2(lerpf(prev_yaw, cur_yaw, lock_t), lerpf(prev_cock, cur_cock, lock_t)) * gate


func _priority_peck_coil_strength() -> float:
	if not _priority_peck_timeline_active or _reduced_motion:
		return 0.0
	var coil := 0.0
	for contact_time in PRIORITY_PECK_CONTACT_TIMES:
		var offset := _priority_peck_elapsed - contact_time
		if offset >= -0.115 and offset < -PRIORITY_PECK_ANTICIPATION_SECONDS * 0.45:
			var t := inverse_lerp(-0.115, -PRIORITY_PECK_ANTICIPATION_SECONDS * 0.45, offset)
			coil = maxf(coil, sin(clampf(t, 0.0, 1.0) * PI))
	return coil


func _expressive_work_playback_scale() -> float:
	if not _expression_available() or _work_state != ChickenState.WorkState.WORKING:
		return 1.0
	return 0.15 if not _expression.reaction.is_empty() else (1.0 - 0.78 * HenExpressionScript.work_check(_phase, worker_id)) * (1.0 - _social_attention * 0.7)

func _priority_peck_contact_strength() -> float:
	if not _priority_peck_timeline_active:
		return 0.0
	var strongest := 0.0
	for contact_time in PRIORITY_PECK_CONTACT_TIMES:
		var offset := _priority_peck_elapsed - contact_time
		var contact_strength := 0.0
		if offset >= -PRIORITY_PECK_ANTICIPATION_SECONDS and offset <= 0.0:
			contact_strength = smoothstep(
				-PRIORITY_PECK_ANTICIPATION_SECONDS,
				0.0,
				offset,
			)
		elif offset > 0.0 and offset <= PRIORITY_PECK_RECOVERY_SECONDS:
			contact_strength = 1.0 - smoothstep(
				0.0,
				PRIORITY_PECK_RECOVERY_SECONDS,
				offset,
			)
		strongest = maxf(strongest, contact_strength)
	return strongest


func _apply_laying_pose() -> void:
	var lay_duration := maxf(0.001, _lay_release_delay / LAY_RELEASE_NORMALIZED_TIME)
	var effort_phase := fmod(_lay_feedback_elapsed, lay_duration) / lay_duration
	var brace := sin(effort_phase * PI)
	var release := pow(maxf(0.0, sin((effort_phase - 0.48) * PI * 2.0)), 3.0)
	_body_pivot.position.y += brace * 0.050 * _lay_blend + release * 0.045
	_body_pivot.position.z -= brace * 0.035 * _lay_blend
	_body_pivot.scale.x *= 1.0 + brace * 0.035 * _lay_blend
	_body_pivot.scale.z *= 1.0 - brace * 0.040 * _lay_blend
	_body_pivot.rotation.z += sin(effort_phase * TAU) * 0.040 * _lay_blend
	_head_pivot.rotation.x = -0.22 * _lay_blend


func _apply_break_pose() -> void:
	var motion_phase := _phase * _temperament_motion_scale
	_body_pivot.position.y = absf(sin(motion_phase * 1.7 + worker_id)) * 0.018
	_body_pivot.rotation.z = sin(motion_phase * 0.72 + worker_id) * 0.018
	_head_pivot.rotation.y = sin(motion_phase * 0.85 + worker_id) * 0.24
	if _is_break_interaction_active():
		match _break_interaction_kind:
			&"water", &"coffee":
				var drink_time := maxf(0.0, _break_interaction_elapsed - 0.72)
				var drink_cycle := fmod(drink_time, 6.20)
				var raise_cup := smoothstep(0.35, 1.18, drink_cycle)
				raise_cup *= 1.0 - smoothstep(3.25, 4.08, drink_cycle)
				var sip := smoothstep(1.28, 1.72, drink_cycle)
				sip *= 1.0 - smoothstep(2.62, 3.08, drink_cycle)
				var collect_reach := 1.0 - smoothstep(0.36, 0.82, _break_interaction_elapsed)
				_body_pivot.rotation.x = -0.025 - sip * 0.055 - collect_reach * 0.035
				_head_pivot.rotation.x = -0.035 - sip * 0.20
				_head_pivot.position.z += sip * 0.042
				_wing_left.rotation = Vector3(
					0.16 + raise_cup * 0.12,
					0.0,
					-0.36 - raise_cup * 0.31 - collect_reach * 0.16,
				)
				_wing_right.rotation = Vector3(0.10, 0.0, 0.20)
				_use_authored_wing_pose = false
				if _break_cup != null:
					_break_cup.position = Vector3(
						-0.29,
						lerpf(0.58, 0.91, raise_cup),
						lerpf(0.39, 0.25, raise_cup),
					)
					_break_cup.rotation_degrees = Vector3(0.0, 0.0, -7.0 + sip * 13.0)
				for steam_index in _break_cup_steam.size():
					var steam := _break_cup_steam[steam_index]
					var steam_lift := fmod(
						_break_interaction_elapsed * 0.42 + steam_index * 0.37,
						0.72,
					)
					steam.position = Vector3(
						-0.025 + steam_index * 0.045,
						0.12 + steam_lift * 0.21,
						sin(motion_phase * 0.52 + steam_index) * 0.018,
					)
					var steam_scale := 0.55 + steam_lift * 0.42
					steam.scale = Vector3(steam_scale, 0.65 + steam_lift, steam_scale)
				return
			&"lounge":
				var settle_in := smoothstep(0.0, 0.85, _break_interaction_elapsed)
				var lounge_cycle := fmod(maxf(0.0, _break_interaction_elapsed - 0.85), 8.4)
				var stretch := smoothstep(5.75, 6.25, lounge_cycle)
				stretch *= 1.0 - smoothstep(7.10, 7.72, lounge_cycle)
				var breathe := (sin(motion_phase * 0.55 + worker_id) + 1.0) * 0.5
				_body_pivot.position.y = lerpf(0.08, 0.28, settle_in) + breathe * 0.012 + stretch * 0.035
				_body_pivot.position.z = 0.035
				_body_pivot.rotation.x = -0.08 + stretch * 0.06
				_leg_left.rotation.x = -1.16
				_leg_right.rotation.x = -1.16
				_head_pivot.rotation.x = -stretch * 0.09
				_head_pivot.rotation.y = sin(motion_phase * 0.42) * 0.16 + stretch * 0.11
				_head_pivot.rotation.z = sin(motion_phase * 0.31) * 0.045
				_wing_left.rotation.z = -stretch * 0.22
				_wing_right.rotation.z = stretch * 0.22
				_use_authored_wing_pose = stretch < 0.02
				return
			&"browse":
				var browse_cycle := fmod(maxf(0.0, _break_interaction_elapsed - 0.65), 7.2)
				var page_turn := smoothstep(4.45, 4.88, browse_cycle)
				page_turn *= 1.0 - smoothstep(5.38, 5.92, browse_cycle)
				var page_scan := (sin(motion_phase * 0.44 + worker_id) + 1.0) * 0.5
				_body_pivot.rotation.x = -0.10
				_head_pivot.rotation.x = -0.24 - page_scan * 0.08
				_head_pivot.rotation.y = lerpf(-0.18, 0.18, page_scan)
				_wing_left.rotation = Vector3(0.12, 0.0, -0.38)
				_wing_right.rotation = Vector3(0.12, 0.0, 0.36 + page_turn * 0.26)
				_use_authored_wing_pose = false
				if _break_magazine != null:
					_break_magazine.position = Vector3(-0.02, 0.76 + page_turn * 0.035, 0.50)
					_break_magazine.rotation_degrees = Vector3(-24.0, 0.0, 0.0)
					_break_magazine.scale = Vector3.ONE * 1.08
				if _break_magazine_right_page != null:
					_break_magazine_right_page.rotation_degrees.z = -page_turn * 28.0
					_break_magazine_right_page.position.y = page_turn * 0.045
				return
			&"bulletin":
				var note_scan := sin(motion_phase * 0.46 + worker_id)
				var bulletin_cycle := fmod(_break_interaction_elapsed, 6.8)
				var point_note := smoothstep(2.65, 3.10, bulletin_cycle)
				point_note *= 1.0 - smoothstep(4.02, 4.58, bulletin_cycle)
				_head_pivot.rotation.x = -0.08 + absf(note_scan) * 0.06
				_head_pivot.rotation.y = note_scan * 0.30
				_head_pivot.rotation.z = sin(motion_phase * 0.24) * 0.045
				_wing_left.rotation = Vector3(0.10, 0.0, -0.16 - point_note * 0.66)
				_use_authored_wing_pose = false
				return
			&"chat":
				var chat_cycle := fmod(_break_interaction_elapsed + worker_id * 0.31, 7.4)
				var gesture := smoothstep(2.45, 2.92, chat_cycle)
				gesture *= 1.0 - smoothstep(3.82, 4.42, chat_cycle)
				var listen := 1.0 - smoothstep(1.82, 2.45, chat_cycle)
				_head_pivot.rotation.y = sin(motion_phase * 0.58) * 0.12 + listen * 0.08
				_head_pivot.rotation.z = sin(motion_phase * 0.41) * 0.055
				_wing_left.rotation = Vector3(0.10, 0.0, -0.18 - gesture * 0.56)
				_wing_right.rotation = Vector3(0.08, 0.0, 0.16 + gesture * 0.18)
				_use_authored_wing_pose = false
				return
	match _temperament_idle_style:
		0: # Curious head tilts and a poised wing.
			_head_pivot.rotation.z = sin(motion_phase * 0.62) * 0.10
		1: # A reserved, compact accountant stance.
			_body_pivot.scale.x *= 0.992
			_head_pivot.rotation.x = -0.035 + sin(motion_phase * 0.48) * 0.025
		2: # Occasional preen gesture, unsynchronised across the flock.
			var preen := pow(maxf(0.0, sin(motion_phase * 0.42 + worker_id)), 5.0)
			_body_pivot.rotation.x -= preen * 0.07
		3: # Social scan: quick glances toward the neighboring perch.
			_head_pivot.rotation.y += sin(motion_phase * 1.35 + worker_id) * 0.16
			_head_pivot.rotation.z = sin(motion_phase * 0.92) * 0.055
		4: # Methodical file review: slow, repeated downward checks.
			var review := pow(maxf(0.0, sin(motion_phase * 0.68 + worker_id)), 3.0)
			_head_pivot.rotation.x = -0.04 - review * 0.10
		5: # Gentle rebel: still body, alert eyes, occasional skeptical tilt.
			_body_pivot.rotation.z *= 0.45
			var skepticism := pow(maxf(0.0, sin(motion_phase * 0.44 + worker_id)), 5.0)
			_head_pivot.rotation.z = skepticism * (-0.11 if posmod(worker_id, 2) == 0 else 0.11)


func _apply_feeding_pose() -> void:
	# Organic trough feeding: rapid avian coil-and-dab with slight lateral seed picking.
	var feed_rate := 2.15
	var raw := _phase * feed_rate + float(worker_id) * 0.73
	var b_idx := floorf(raw)
	var u := raw - b_idx
	var peck := smoothstep(0.26, 0.44, u) * (1.0 - smoothstep(0.46, 0.72, u))
	var coil := sin(minf(1.0, u / 0.26) * PI) if u < 0.26 else 0.0
	var seed_yaw := sin(b_idx * 2.2 + float(worker_id)) * 0.14
	_body_pivot.position.y = 0.045 + coil * 0.014 - peck * 0.032
	_body_pivot.position.z = peck * 0.048 - coil * 0.012
	_body_pivot.rotation.x = 0.185 - coil * 0.020 + peck * 0.25
	_head_pivot.rotation.x = -coil * 0.12 + peck * 0.24
	_head_pivot.rotation.y = seed_yaw


func _begin_feed_party_route() -> void:
	if _campus_duty_active:
		return
	var route := _feed_party_outbound_route.duplicate()
	if _destination_kind == &"break":
		var route_home := _break_route.duplicate()
		route_home.reverse()
		route_home.append(_home_position)
		route_home.append_array(route)
		route = route_home
	_feed_party_queued = false
	_feed_party_active = true
	_destination_kind = &"feed_outbound"
	_set_route(route)


func _safe_route_home_for_campus_duty() -> Array[Vector3]:
	var route: Array[Vector3] = []
	if _is_walking:
		for route_index in range(_route_index, _route.size()):
			route.append(_route[route_index])

	match _destination_kind:
		&"break":
			var return_from_break := _break_route.duplicate()
			return_from_break.reverse()
			route.append_array(return_from_break)
		&"feed_outbound", &"feed_party":
			route.append_array(_feed_party_return_route)
		&"home", &"entrance", &"feed_return":
			pass
		_:
			if global_position.distance_to(_home_position) > ARRIVAL_DISTANCE:
				route.append(_home_position)

	if route.is_empty() or route[route.size() - 1].distance_to(_home_position) > ARRIVAL_DISTANCE:
		route.append(_home_position)
	return route


func _begin_campus_return_route() -> void:
	_campus_duty_return_requested = false
	_destination_kind = &"campus_return"
	_set_workstation_presence(false)
	_set_route(_campus_duty_return_route)


func _clear_campus_reassignment() -> void:
	_campus_reassignment_queued = false
	_campus_reassignment_outbound_route.clear()
	_campus_reassignment_position = Vector3.ZERO
	_campus_reassignment_face_point = Vector3.ZERO


func _face_point(point: Vector3, delta: float) -> void:
	var direction := point - global_position
	direction.y = 0.0
	if direction.length_squared() <= 0.0001:
		return
	var target_yaw := atan2(direction.x, direction.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 12.0))


func _set_route(points: Array[Vector3]) -> void:
	_route = points
	_route_index = 0
	_is_walking = not _route.is_empty()
	if _is_walking:
		_set_workstation_presence(false)


func _set_workstation_presence(is_present: bool) -> void:
	if _is_at_workstation == is_present:
		return
	_is_at_workstation = is_present
	workstation_presence_changed.emit(worker_id, is_present)


func _build_character(worker_name: String, color_index: int) -> void:
	_visual_root = ChickenModel.instantiate() as Node3D
	_visual_root.name = "EmployeeModel"
	_visual_root.scale = Vector3.ONE * MODEL_SCALE
	add_child(_visual_root)
	_cache_model_animations()
	_cache_accessory_nodes()
	_body_pivot = _find_joint(&"BodyPivot")
	_head_pivot = _find_joint(&"HeadPivot")
	_wing_left = _find_joint(&"WingLeftPivot")
	_wing_right = _find_joint(&"WingRightPivot")
	_skeleton = _visual_root.find_child("Skeleton3D", true, false) as Skeleton3D
	if _skeleton != null:
		_wing_left_bone = _skeleton.find_bone("wing_L")
		_wing_right_bone = _skeleton.find_bone("wing_R")
		_wing_left_tip_bone = _skeleton.find_bone("wing_L_tip")
		_wing_right_tip_bone = _skeleton.find_bone("wing_R_tip")
		_head_bone = _skeleton.find_bone("head")
		_root_bone = _skeleton.find_bone("root")
	_leg_left = _find_joint(&"LegLeftPivot")
	_leg_right = _find_joint(&"LegRightPivot")
	_leg_left_rest = _leg_left.position
	_leg_right_rest = _leg_right.position
	_egg_socket = _find_joint(&"EggSocket")
	_neck_grip_socket = _find_joint(&"NeckGripSocket")
	_head_rest_position = _head_pivot.position
	_foot_left_contact = _visual_root.find_child("FootGround_L", true, false) as Node3D
	_foot_right_contact = _visual_root.find_child("FootGround_R", true, false) as Node3D
	_beak_contact = _visual_root.find_child("BeakTarget", true, false) as Node3D
	_apply_feather_variant(color_index)
	_apply_accessory_variant(worker_name, color_index)
	_apply_character_shadow_budget()
	_career_credential_badge = _accessory_nodes.get(&"AccessoryBadge_GoldenEgg") as Node3D
	if _career_credential_badge != null:
		_career_credential_profile_visible = _career_credential_badge.visible
		_career_credential_rest_position = _career_credential_badge.position
	_cache_secondary_motion_parts()
	_build_foot_contact_shadow()
	_build_management_pick_area()
	_build_hen_intent_marker()
	_build_break_interaction_prop()
	_build_expression_marks()


func _build_foot_contact_shadow() -> void:
	if _foot_shadow_mesh == null:
		_foot_shadow_mesh = QuadMesh.new()
		_foot_shadow_mesh.size = Vector2(0.88, 0.88)
	if _foot_shadow_material == null:
		_foot_shadow_material = ShaderMaterial.new()
		_foot_shadow_material.shader = ContactShadowShader
		_foot_shadow_material.set_shader_parameter("shadow_color", Color(0.06, 0.045, 0.035, 0.34))
		_foot_shadow_material.set_shader_parameter("softness", 0.78)
		_foot_shadow_material.render_priority = -4
	_foot_contact_shadow = MeshInstance3D.new()
	_foot_contact_shadow.name = "FootContactShadow"
	_foot_contact_shadow.mesh = _foot_shadow_mesh
	_foot_contact_shadow.material_override = _foot_shadow_material
	_foot_contact_shadow.rotation_degrees.x = -90.0
	_foot_contact_shadow.position = Vector3(0.0, 0.011, 0.0)
	_foot_contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_foot_contact_shadow)


func play_emotion(kind: StringName, event_key: String = "") -> bool:
	if _predator_captured or _destination_kind in [&"departure", &"departed"]:
		return false
	var played := _expression.play(kind, event_key)
	if played and kind in [&"proud", &"relief", &"promotion"]:
		trigger_joy_hop(0.95 if kind == &"promotion" else 0.72)
	return played


func expression_snapshot() -> Dictionary:
	var result := _expression.snapshot()
	result["available"] = _expression_available()
	result["reduced_motion"] = _reduced_motion
	result["personality"] = HenPersonality.title(worker_id)
	result["social_attention"] = _social_attention > 0.01
	result["social_speaking"] = _social_speaking and _social_attention > 0.01
	var contact := contact_snapshot()
	result["pose"] = {"seat": contact.seat, "walking": contact.walking, "clip": contact.animation, "beak_height": snappedf((contact.beak as Vector3).y - global_position.y, 0.001), "left_foot_height": snappedf((contact.left_foot as Vector3).y - global_position.y, 0.001), "right_foot_height": snappedf((contact.right_foot as Vector3).y - global_position.y, 0.001), "peck_contact": snappedf(_desk_peck_strength, 0.001)}
	return result


func contact_snapshot() -> Dictionary:
	var beak := Vector3.ZERO
	if _skeleton != null and _head_bone >= 0 and _beak_contact != null:
		beak = _skeleton.global_transform * _skeleton.get_bone_global_pose(_head_bone) * _beak_contact.position
	return {"seat": snappedf(_seat_blend, 0.001), "walking": _is_walking, "animation": String(_active_model_animation), "head_offset": _head_offset_applied, "beak": beak, "left_foot": _foot_left_contact.global_position if _foot_left_contact != null else Vector3.ZERO, "right_foot": _foot_right_contact.global_position if _foot_right_contact != null else Vector3.ZERO}


func _restore_head_offset() -> void:
	if _head_offset_applied and _skeleton != null and _head_bone >= 0:
		_skeleton.set_bone_pose_rotation(_head_bone, _head_base)
	_head_offset_applied = false


func _apply_head_offset() -> void:
	if _skeleton == null or _head_bone < 0:
		return
	# Rigid eyes/beak/accessories and skinned feathers all follow this bone.
	# The legacy HeadPivot remains a pose input, not a second visual rig.
	_head_base = _skeleton.get_bone_pose_rotation(_head_bone)
	_skeleton.set_bone_pose_rotation(_head_bone, _head_base * Quaternion.from_euler(_head_pivot.rotation))
	if _desk_peck_strength > 0.5 and _beak_contact != null:
		# Closed-form pitch correction at contact, evaluated only near a peck.
		# This keeps the tip above the keys even as fatigue changes the posture.
		var head_world := _skeleton.global_transform * _skeleton.get_bone_global_pose(_head_bone)
		var tip := _beak_contact.position
		var a := head_world.basis.y.y * tip.y + head_world.basis.z.y * tip.z
		var b := -head_world.basis.y.y * tip.z + head_world.basis.z.y * tip.y
		var radius := sqrt(a * a + b * b)
		if radius > 0.01:
			var height := (global_position.y + 0.98 - head_world.origin.y - head_world.basis.x.y * tip.x) / radius
			var angle := acos(clampf(height, -1.0, 1.0))
			var phase := atan2(b, a)
			var first := wrapf(phase + angle, -PI, PI)
			var second := wrapf(phase - angle, -PI, PI)
			var correction := clampf(first if absf(first) < absf(second) else second, -0.60, 0.60)
			correction *= smoothstep(0.5, 1.0, _desk_peck_strength)
			_skeleton.set_bone_pose_rotation(_head_bone, _skeleton.get_bone_pose_rotation(_head_bone) * Quaternion(Vector3.RIGHT, correction))
	_head_offset_applied = true


func _apply_support_contact() -> void:
	if _predator_captured or _body_pivot == null:
		return
	var seat := smoothstep(0.0, 1.0, _seat_blend)
	if seat > 0.0 and _skeleton != null and _root_bone >= 0:
		# Sit's root lowers by 0.11; the working clip does not. Compensate
		# that difference so changing files cannot lift the hen off the cushion.
		var root_delta := _skeleton.get_bone_pose_position(_root_bone).y - _skeleton.get_bone_rest(_root_bone).origin.y
		_body_pivot.position.y -= (root_delta + 0.11) * seat
	if _destination_kind != &"feed_party" and _foot_left_contact != null and _foot_right_contact != null:
		# Two cached toe markers keep the planted foot on the local floor.
		# No raycasts, iterative IK or scene searches in the presentation loop.
		var lowest := minf(_foot_left_contact.global_position.y, _foot_right_contact.global_position.y)
		_body_pivot.position.y += (global_position.y + 0.008 - lowest) / MODEL_SCALE * (1.0 - smoothstep(0.0, 0.20, seat))
		var perch_weight := smoothstep(0.55, 0.95, seat)
		if perch_weight > 0.0:
			var vertical_scale := maxf(0.1, _body_pivot.global_basis.y.y)
			_leg_left.position.y += (global_position.y + 0.60 - _foot_left_contact.global_position.y) / vertical_scale * perch_weight
			_leg_right.position.y += (global_position.y + 0.60 - _foot_right_contact.global_position.y) / vertical_scale * perch_weight


func social_available() -> bool:
	return visible and _expression_available() and _expression.reaction.is_empty()


func social_present() -> bool:
	return visible and not (_predator_captured or _panic_active or _is_walking) and _destination_kind == &"home" and _seat_blend >= 0.92


func set_social_attention(target: Vector3, amount: float, speaking: bool) -> void:
	_social_target = target
	_social_attention = clampf(amount, 0.0, 1.0)
	_social_speaking = speaking


func _expression_available() -> bool:
	return not (_predator_captured or _panic_active or _is_walking or _priority_peck_timeline_active or _lay_feedback_active) and _destination_kind == &"home" and _seat_blend >= 0.92


func _build_expression_marks() -> void:
	for kind in [&"sweat", &"sparkle"]:
		if not _expression_textures.has(kind):
			var shape := '<path d="M32 6C25 20 13 31 13 42a19 19 0 0 0 38 0C51 31 39 20 32 6Z" fill="#86d9e5" stroke="#284d62" stroke-width="3"/><path d="M23 37q-5 12 5 15" fill="none" stroke="#e5ffff" stroke-width="4" stroke-linecap="round"/>' if kind == &"sweat" else '<path d="m32 4 7 20 21 8-21 7-7 21-8-21-20-7 20-8Z" fill="#ffe09a" stroke="#9b7037" stroke-width="2"/>'
			var image := Image.new()
			image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">%s</svg>' % shape)
			image.generate_mipmaps()
			_expression_textures[kind] = ImageTexture.create_from_image(image)
	for index in 5:
		var mark := Sprite3D.new()
		mark.name = "ExpressionSweat_%d" % index if index < 2 else "ExpressionSparkle_%d" % index
		mark.texture = _expression_textures[&"sweat" if index < 2 else &"sparkle"]
		mark.pixel_size = 0.0034
		mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		mark.shaded = false
		mark.no_depth_test = false
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.visible = false
		add_child(mark)
		_expression_marks.append(mark)


func _apply_expression_pose() -> void:
	var available := _expression_available()
	for mark in _expression_marks:
		mark.visible = false
	if not available:
		return
	_expression.sample(_phase, worker_id, _display_stress, _display_fatigue, _work_state == ChickenState.WorkState.WORKING, _reduced_motion)
	if _social_attention > 0.0 and _expression.reaction.is_empty():
		# Turn only the head toward the coworker; never rotate the seated root.
		var direction := _visual_root.global_basis.inverse() * (_social_target - global_position)
		var turn := clampf(atan2(direction.x, absf(direction.z) + 0.1), -0.55, 0.55)
		_expression.head.y = lerpf(_expression.head.y, turn, _social_attention)
		_expression.head.z += _social_attention * (0.08 if _social_speaking else -0.06)
		if not _reduced_motion:
			_expression.head.x += sin(_phase * (5.0 if _social_speaking else 2.5)) * _social_attention * 0.055
			if _social_speaking:
				_expression.wings += _social_attention * (0.26 if worker_id % 6 in [0, 3] else 0.16) * (0.65 + sin(_phase * 4.8) * 0.35)
	if _priority_peck_timeline_active and not _reduced_motion:
		var boost_contact := _priority_peck_contact_strength()
		_expression.wings = maxf(_expression.wings, 0.38 * boost_contact + 0.14 * absf(sin(_priority_peck_elapsed * 22.0)))
	if _micromanaged_blend > 0.01:
		# Nervous sweat drops & tense hunched shoulders whenever the manager hovers behind her chair
		_expression.strain = maxf(_expression.strain, 0.84 * _micromanaged_blend)
		_expression.body.x += 0.068 * _micromanaged_blend
		_expression.lift -= 0.018 * _micromanaged_blend
		if not _reduced_motion:
			if _micromanaged_elapsed < 0.64:
				# Startled over-the-shoulder double-take at the looming manager!
				var glance_env := sin(clampf(_micromanaged_elapsed / 0.64, 0.0, 1.0) * PI) * _micromanaged_blend
				var mgr_dir := _visual_root.global_basis.inverse() * (_micromanaged_observer_world - global_position)
				var shoulder_sign := 1.0 if mgr_dir.x >= 0.0 else -1.0
				_expression.head.y = lerpf(_expression.head.y, shoulder_sign * 0.78, glance_env)
				_expression.head.x -= 0.15 * glance_env
				_expression.eyes = maxf(_expression.eyes, 1.0 + 0.16 * glance_env)
				_expression.wings = maxf(_expression.wings, 0.26 * glance_env)
			else:
				# Eyes glued forward on screen with nervous micro-fidgets
				_expression.head.z += sin(_phase * 15.0 + float(worker_id)) * 0.028 * _micromanaged_blend
				_expression.wings = maxf(_expression.wings, 0.10 * _micromanaged_blend * absf(sin(_phase * 11.0)))
	_body_pivot.rotation += _expression.body
	_body_pivot.position.y += _expression.lift
	_body_pivot.scale.x *= _expression.breath
	_body_pivot.scale.z *= _expression.breath
	_head_pivot.rotation += _expression.head
	for eye in _eyes:
		eye.scale.y *= _expression.eyes
	# Add a flourish to the current imported basis (including outer feather tips),
	# never replacing it with identity rotations.
	if _skeleton != null and _expression.wings > 0.001:
		_expression_left_base = _skeleton.get_bone_pose_rotation(_wing_left_bone) if _wing_left_bone >= 0 else Quaternion.IDENTITY
		_expression_right_base = _skeleton.get_bone_pose_rotation(_wing_right_bone) if _wing_right_bone >= 0 else Quaternion.IDENTITY
		_expression_left_tip_base = _skeleton.get_bone_pose_rotation(_wing_left_tip_bone) if _wing_left_tip_bone >= 0 else Quaternion.IDENTITY
		_expression_right_tip_base = _skeleton.get_bone_pose_rotation(_wing_right_tip_bone) if _wing_right_tip_bone >= 0 else Quaternion.IDENTITY
		_expression_wings_applied = true
		for bone in [_wing_left_bone, _wing_right_bone]:
			if bone >= 0:
				var side := 1.0 if bone == _wing_left_bone else -1.0
				_skeleton.set_bone_pose_rotation(
					bone,
					_skeleton.get_bone_pose_rotation(bone) * Quaternion(Vector3.BACK, side * _expression.wings),
				)
		for tip_bone in [_wing_left_tip_bone, _wing_right_tip_bone]:
			if tip_bone >= 0:
				var tip_side := 1.0 if tip_bone == _wing_left_tip_bone else -1.0
				_skeleton.set_bone_pose_rotation(
					tip_bone,
					_skeleton.get_bone_pose_rotation(tip_bone) * Quaternion(Vector3.BACK, tip_side * _expression.wings * 0.58),
				)
	var face := to_local(_head_pivot.global_position) + Vector3(0.0, 0.24, 0.0)
	for index in _expression_marks.size():
		var mark := _expression_marks[index]
		if index < 2:
			var drop := fposmod(_phase * 0.72 + index * 0.5 + worker_id * 0.21, 1.0) if not _reduced_motion else 0.4
			mark.visible = _expression.strain > 0.45 and _expression.sparkle < 0.05
			mark.position = face + Vector3(0.30 + index * 0.10, 0.17 - drop * 0.30, 0.0)
			mark.modulate.a = (1.0 - smoothstep(0.70, 1.0, drop)) * _expression.strain
			mark.scale = Vector3.ONE * (0.70 + index * 0.14)
		else:
			var star := index - 2
			var rise := 0.0 if _reduced_motion else sin(_expression.elapsed * 4.5 + star) * 0.05
			mark.visible = _expression.sparkle > 0.05
			mark.position = face + Vector3([-0.38, 0.37, -0.24][star], [0.12, 0.22, 0.42][star] + rise, 0.0)
			mark.modulate.a = _expression.sparkle
			mark.scale = Vector3.ONE * ([0.85, 0.65, 0.55][star])


func _restore_expression_wings() -> void:
	if not _expression_wings_applied or _skeleton == null:
		return
	if _wing_left_bone >= 0:
		_skeleton.set_bone_pose_rotation(_wing_left_bone, _expression_left_base)
	if _wing_right_bone >= 0:
		_skeleton.set_bone_pose_rotation(_wing_right_bone, _expression_right_base)
	if _wing_left_tip_bone >= 0:
		_skeleton.set_bone_pose_rotation(_wing_left_tip_bone, _expression_left_tip_base)
	if _wing_right_tip_bone >= 0:
		_skeleton.set_bone_pose_rotation(_wing_right_tip_bone, _expression_right_tip_base)
	_expression_wings_applied = false


func _build_management_pick_area() -> void:
	_management_pick_area = Area3D.new()
	_management_pick_area.name = "ManagementPickArea"
	_management_pick_area.collision_layer = 1 << 19
	_management_pick_area.collision_mask = 0
	_management_pick_area.input_ray_pickable = true
	_management_pick_area.monitoring = false
	_management_pick_area.monitorable = false
	_management_pick_area.position = Vector3(0.0, 0.82, 0.0)
	var collision := CollisionShape3D.new()
	collision.name = "ManagementPickShape"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.48
	capsule.height = 1.65
	collision.shape = capsule
	_management_pick_area.add_child(collision)
	_management_pick_area.input_event.connect(_on_management_pick_input_event)
	_management_pick_area.mouse_entered.connect(_on_management_pick_mouse_entered)
	_management_pick_area.mouse_exited.connect(_on_management_pick_mouse_exited)
	add_child(_management_pick_area)


func management_pick_state() -> Dictionary:
	return {
		"worker_id": worker_id,
		"built": _management_pick_area != null,
		"input_ray_pickable": (
			_management_pick_area != null and _management_pick_area.input_ray_pickable
		),
		"collision_layer": (
			_management_pick_area.collision_layer if _management_pick_area != null else 0
		),
		"semantic_action": "inspect_or_dispatch",
	}


func _on_management_pick_input_event(
	_camera: Node,
	event: InputEvent,
	_event_position: Vector3,
	_normal: Vector3,
	_shape_idx: int,
) -> void:
	var activated := false
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		activated = (
			mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed
		)
	elif event is InputEventScreenTouch:
		activated = (event as InputEventScreenTouch).pressed
	if not activated:
		return
	management_selection_requested.emit(worker_id)
	get_viewport().set_input_as_handled()


func _on_management_pick_mouse_entered() -> void:
	set_dispatch_forecast_hovered(true)


func _on_management_pick_mouse_exited() -> void:
	set_dispatch_forecast_hovered(false)


static func _ensure_shared_break_resources() -> void:
	if not _shared_break_meshes.is_empty():
		return
	var cup_mesh := CylinderMesh.new()
	cup_mesh.top_radius = 0.09
	cup_mesh.bottom_radius = 0.075
	cup_mesh.height = 0.17
	cup_mesh.radial_segments = 12
	_shared_break_meshes[&"cup_body"] = cup_mesh

	var handle_mesh := TorusMesh.new()
	handle_mesh.inner_radius = 0.025
	handle_mesh.outer_radius = 0.060
	handle_mesh.rings = 8
	handle_mesh.ring_segments = 5
	_shared_break_meshes[&"cup_handle"] = handle_mesh

	var liquid_mesh := CylinderMesh.new()
	liquid_mesh.top_radius = 0.068
	liquid_mesh.bottom_radius = 0.068
	liquid_mesh.height = 0.008
	liquid_mesh.radial_segments = 12
	_shared_break_meshes[&"cup_liquid"] = liquid_mesh

	var steam_mesh := SphereMesh.new()
	steam_mesh.radius = 0.022
	steam_mesh.height = 0.065
	steam_mesh.radial_segments = 8
	steam_mesh.rings = 4
	_shared_break_meshes[&"steam"] = steam_mesh

	var cover_half_mesh := BoxMesh.new()
	cover_half_mesh.size = Vector3(0.27, 0.012, 0.33)
	_shared_break_meshes[&"mag_cover"] = cover_half_mesh

	var page_mesh := BoxMesh.new()
	page_mesh.size = Vector3(0.25, 0.018, 0.31)
	_shared_break_meshes[&"mag_page"] = page_mesh

	var print_mesh := BoxMesh.new()
	print_mesh.size = Vector3(0.13, 0.007, 0.014)
	_shared_break_meshes[&"mag_print"] = print_mesh

	var spine_mesh := BoxMesh.new()
	spine_mesh.size = Vector3(0.025, 0.026, 0.33)
	_shared_break_meshes[&"mag_spine"] = spine_mesh

	var masthead_mesh := BoxMesh.new()
	masthead_mesh.size = Vector3(0.17, 0.008, 0.062)
	_shared_break_meshes[&"mag_masthead"] = masthead_mesh

	for pair in [[&"cup_water", Color("d7eef0"), 0.58, 0.0], [&"cup_coffee", Color("c9895e"), 0.58, 0.0], [&"liq_water", Color("6fa9b1"), 0.30, 0.08], [&"liq_coffee", Color("633b28"), 0.30, 0.08], [&"mag_page", Color("eee6cf"), 0.88, 0.0], [&"mag_cover", Color("c7634d"), 0.72, 0.0], [&"mag_masthead", Color("3f746f"), 0.68, 0.0]]:
		var m := StandardMaterial3D.new()
		m.albedo_color = pair[1] as Color
		m.roughness = float(pair[2])
		m.metallic = float(pair[3])
		_shared_break_materials[pair[0] as StringName] = m
	var steam_mat := StandardMaterial3D.new()
	steam_mat.albedo_color = Color("eee8d7")
	steam_mat.emission_enabled = true
	steam_mat.emission = Color("b8aa94")
	steam_mat.emission_energy_multiplier = 0.28
	_shared_break_materials[&"steam"] = steam_mat


func _build_break_interaction_prop() -> void:
	_ensure_shared_break_resources()
	_break_cup = Node3D.new()
	_break_cup.name = "BreakInteractionCup"
	_break_cup.visible = false
	add_child(_break_cup)

	_break_cup_body = MeshInstance3D.new()
	_break_cup_body.name = "BreakInteractionCupBody"
	_break_cup_body.mesh = _shared_break_meshes[&"cup_body"]
	_break_cup_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_break_cup.add_child(_break_cup_body)

	_break_cup_handle = MeshInstance3D.new()
	_break_cup_handle.name = "BreakInteractionCupHandle"
	_break_cup_handle.mesh = _shared_break_meshes[&"cup_handle"]
	_break_cup_handle.position = Vector3(-0.078, 0.0, 0.0)
	_break_cup_handle.rotation_degrees.z = 90.0
	_break_cup_handle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_break_cup.add_child(_break_cup_handle)

	_break_cup_liquid = MeshInstance3D.new()
	_break_cup_liquid.name = "BreakInteractionCupLiquid"
	_break_cup_liquid.mesh = _shared_break_meshes[&"cup_liquid"]
	_break_cup_liquid.position.y = 0.086
	_break_cup_liquid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_break_cup.add_child(_break_cup_liquid)
	for steam_index in 2:
		var steam := MeshInstance3D.new()
		steam.name = "BreakInteractionCupSteam_%02d" % steam_index
		steam.mesh = _shared_break_meshes[&"steam"]
		steam.material_override = _shared_break_materials[&"steam"]
		steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_break_cup.add_child(steam)
		_break_cup_steam.append(steam)

	_break_magazine = Node3D.new()
	_break_magazine.name = "BreakInteractionMagazine"
	_break_magazine.visible = false
	add_child(_break_magazine)
	var page_material := _shared_break_materials[&"mag_page"] as StandardMaterial3D
	var cover_material := _shared_break_materials[&"mag_cover"] as StandardMaterial3D
	for page_index in 2:
		var cover_half := MeshInstance3D.new()
		cover_half.name = "BreakInteractionMagazineCover_%02d" % page_index
		cover_half.mesh = _shared_break_meshes[&"mag_cover"]
		cover_half.position = Vector3(-0.145 if page_index == 0 else 0.145, -0.017, 0.0)
		cover_half.material_override = cover_material
		cover_half.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_break_magazine.add_child(cover_half)
		var page := MeshInstance3D.new()
		page.name = "BreakInteractionMagazinePage_%02d" % page_index
		page.mesh = _shared_break_meshes[&"mag_page"]
		page.position.x = -0.135 if page_index == 0 else 0.135
		page.material_override = page_material
		page.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_break_magazine.add_child(page)
		if page_index == 0:
			_break_magazine_left_page = page
		else:
			_break_magazine_right_page = page
		for line_index in 3:
			var print_line := MeshInstance3D.new()
			print_line.name = "BreakInteractionMagazinePrint_%02d_%02d" % [page_index, line_index]
			print_line.mesh = _shared_break_meshes[&"mag_print"]
			print_line.position = Vector3(
				-0.135 if page_index == 0 else 0.135,
				0.014,
				-0.085 + line_index * 0.072,
			)
			print_line.material_override = cover_material
			print_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_break_magazine.add_child(print_line)
	var magazine_spine := MeshInstance3D.new()
	magazine_spine.name = "BreakInteractionMagazineSpine"
	magazine_spine.mesh = _shared_break_meshes[&"mag_spine"]
	magazine_spine.material_override = cover_material
	magazine_spine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_break_magazine.add_child(magazine_spine)
	var magazine_masthead := MeshInstance3D.new()
	magazine_masthead.name = "BreakInteractionMagazineMasthead"
	magazine_masthead.mesh = _shared_break_meshes[&"mag_masthead"]
	magazine_masthead.position = Vector3(-0.135, 0.018, -0.092)
	magazine_masthead.material_override = _shared_break_materials[&"mag_masthead"] as StandardMaterial3D
	magazine_masthead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_break_magazine.add_child(magazine_masthead)
	configure_break_interaction(_break_interaction_kind, _break_interaction_face_point)


func _is_break_interaction_active() -> bool:
	return (
		_destination_kind == &"break"
		and not _is_walking
		and _route_index >= _route.size()
		and global_position.distance_to(_break_position) <= ARRIVAL_DISTANCE * 2.0
		and _is_facing_break_fixture()
	)


func _is_facing_break_fixture() -> bool:
	var facing := _break_interaction_face_point - global_position
	facing.y = 0.0
	if facing.length_squared() < 0.001:
		return true
	return absf(angle_difference(rotation.y, atan2(facing.x, facing.z))) < 0.20


func _update_break_interaction_timeline(delta: float) -> void:
	var active := _is_break_interaction_active()
	if active:
		_break_interaction_elapsed = (
			_break_interaction_elapsed + delta
			if _break_interaction_was_active else
			0.0
		)
	else:
		_break_interaction_elapsed = 0.0
	_break_interaction_was_active = active
	_break_activity_phase = _resolve_break_activity_phase() if active else &"approach"


func _resolve_break_activity_phase() -> StringName:
	match _break_interaction_kind:
		&"water", &"coffee":
			if _break_interaction_elapsed < 0.72:
				return &"collect"
			var drink_cycle := fmod(_break_interaction_elapsed - 0.72, 6.20)
			if drink_cycle < 1.28:
				return &"raise"
			if drink_cycle < 3.08:
				return &"sip"
			if drink_cycle < 4.25:
				return &"lower"
			return &"savor"
		&"lounge":
			if _break_interaction_elapsed < 0.85:
				return &"settle"
			var lounge_cycle := fmod(_break_interaction_elapsed - 0.85, 8.4)
			return &"stretch" if lounge_cycle >= 5.75 and lounge_cycle < 7.72 else &"rest"
		&"browse":
			if _break_interaction_elapsed < 0.65:
				return &"pick_up"
			var browse_cycle := fmod(_break_interaction_elapsed - 0.65, 7.2)
			return &"turn_page" if browse_cycle >= 4.45 and browse_cycle < 5.92 else &"read"
		&"bulletin":
			var bulletin_cycle := fmod(_break_interaction_elapsed, 6.8)
			if bulletin_cycle >= 2.65 and bulletin_cycle < 4.58:
				return &"point"
			return &"consider" if bulletin_cycle >= 4.58 else &"scan"
		&"chat":
			var chat_cycle := fmod(_break_interaction_elapsed + worker_id * 0.31, 7.4)
			if chat_cycle >= 2.45 and chat_cycle < 4.42:
				return &"respond"
			return &"listen" if chat_cycle < 2.45 else &"pause"
	return &"rest"


func _update_break_interaction_prop() -> void:
	if _break_cup == null:
		return
	var drink_visible := (
		_is_break_interaction_active()
		and (
			_break_interaction_kind == &"water"
			or _break_interaction_kind == &"coffee"
		)
	)
	_break_cup.visible = drink_visible
	if _break_cup_liquid != null:
		_break_cup_liquid.visible = drink_visible
	for steam in _break_cup_steam:
		steam.visible = drink_visible and _break_interaction_kind == &"coffee"
	if _break_magazine != null:
		_break_magazine.visible = (
			_is_break_interaction_active()
			and _break_interaction_kind == &"browse"
		)


func _build_hen_intent_marker() -> void:
	_priority_peck_ready_halo = Sprite3D.new()
	_priority_peck_ready_halo.name = "PriorityPeckReadyHalo"
	var height_offset := float(
		HEN_INTENT_HEIGHT_OFFSETS[posmod(worker_id, HEN_INTENT_HEIGHT_OFFSETS.size())]
	)
	_priority_peck_ready_halo.position = Vector3(
		0.0,
		HEN_INTENT_BASE_HEIGHT + height_offset,
		0.0,
	)
	_priority_peck_halo_origin = _priority_peck_ready_halo.position
	_priority_peck_ready_halo.pixel_size = HEN_INTENT_URGENT_PIXEL_SIZE
	_priority_peck_ready_halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_priority_peck_ready_halo.no_depth_test = true
	_priority_peck_ready_halo.render_priority = 19
	_priority_peck_ready_halo.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_priority_peck_ready_halo.texture = _priority_peck_halo_texture()
	_priority_peck_ready_halo.visible = false
	add_child(_priority_peck_ready_halo)
	_management_focus_halo = Sprite3D.new()
	_management_focus_halo.name = "ManagementFocusHalo"
	_management_focus_halo.position = Vector3(
		0.0,
		HEN_INTENT_BASE_HEIGHT + height_offset,
		0.0,
	)
	_management_focus_halo.pixel_size = (
		HEN_INTENT_READY_PIXEL_SIZE * HEN_INTENT_SELECTED_HALO_SCALE
	)
	_management_focus_halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_management_focus_halo.no_depth_test = true
	_management_focus_halo.render_priority = 18
	_management_focus_halo.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_management_focus_halo.texture = _management_focus_texture()
	_management_focus_halo.visible = false
	_management_focus_halo.set_meta("semantic_role", &"selected_hen")
	add_child(_management_focus_halo)
	_team_lift_marker = Sprite3D.new()
	_team_lift_marker.name = "TeamLiftMarker"
	_team_lift_marker.position = Vector3(
		0.0,
		HEN_INTENT_BASE_HEIGHT + height_offset + 0.38,
		0.0,
	)
	_team_lift_marker_origin = _team_lift_marker.position
	_team_lift_marker.pixel_size = 0.0094
	_team_lift_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_team_lift_marker.no_depth_test = true
	_team_lift_marker.render_priority = 23
	_team_lift_marker.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_team_lift_marker.texture = _team_lift_texture()
	_team_lift_marker.visible = false
	add_child(_team_lift_marker)
	_signature_marker = Sprite3D.new()
	_signature_marker.name = "SignatureMoveMarker"
	_signature_marker.position = Vector3(
		0.0,
		HEN_INTENT_BASE_HEIGHT + height_offset + 0.38,
		0.0,
	)
	_signature_marker_origin = _signature_marker.position
	_signature_marker.pixel_size = 0.0094
	_signature_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_signature_marker.no_depth_test = true
	_signature_marker.render_priority = 24
	_signature_marker.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_signature_marker.visible = false
	add_child(_signature_marker)
	_hen_intent_marker = Sprite3D.new()
	_hen_intent_marker.name = "HenIntentMarker"
	_hen_intent_marker.position = Vector3(
		0.0,
		HEN_INTENT_BASE_HEIGHT + height_offset,
		0.0,
	)
	_hen_intent_marker.pixel_size = HEN_INTENT_STANDARD_PIXEL_SIZE
	_hen_intent_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_hen_intent_marker.no_depth_test = true
	_hen_intent_marker.render_priority = 20
	_hen_intent_marker.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_hen_intent_marker.visible = false
	_hen_intent_marker.set_meta("height_offset", height_offset)
	add_child(_hen_intent_marker)
	_flock_bond_marker = Sprite3D.new()
	_flock_bond_marker.name = "FlockBondMarker"
	_flock_bond_marker.position = Vector3(-0.42, 1.56, 0.0)
	_flock_bond_marker.pixel_size = 0.0072
	_flock_bond_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_flock_bond_marker.no_depth_test = true
	_flock_bond_marker.render_priority = 19
	_flock_bond_marker.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_flock_bond_marker.visible = false
	add_child(_flock_bond_marker)
	_dispatch_candidate_marker = Sprite3D.new()
	_dispatch_candidate_marker.name = "DispatchCandidateMarker"
	_dispatch_candidate_marker.position = Vector3(0.0, 2.22, 0.0)
	_dispatch_candidate_marker.pixel_size = 0.0105
	_dispatch_candidate_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_dispatch_candidate_marker.no_depth_test = true
	_dispatch_candidate_marker.render_priority = 22
	_dispatch_candidate_marker.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_dispatch_candidate_marker.visible = false
	add_child(_dispatch_candidate_marker)
	_dispatch_forecast_label = Label3D.new()
	_dispatch_forecast_label.name = "DispatchForecast"
	_dispatch_forecast_label.position = Vector3(0.0, 2.50 + height_offset, 0.0)
	_dispatch_forecast_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_dispatch_forecast_label.no_depth_test = true
	_dispatch_forecast_label.render_priority = 24
	_dispatch_forecast_label.font_size = 25
	_dispatch_forecast_label.outline_size = 9
	_dispatch_forecast_label.modulate = Color("fff4cf")
	_dispatch_forecast_label.outline_modulate = Color("172129")
	_dispatch_forecast_label.visible = false
	# Transient, hen-anchored feedback rather than signage; hidden at rest.
	_dispatch_forecast_label.set_meta(&"world_feedback", true)
	add_child(_dispatch_forecast_label)
	_short_bark_label = Label3D.new()
	_short_bark_label.name = "ShortBark"
	_short_bark_label.position = Vector3(0.0, 2.68 + height_offset, 0.0)
	_short_bark_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_short_bark_label.no_depth_test = true
	_short_bark_label.render_priority = 25
	_short_bark_label.font_size = 34
	_short_bark_label.outline_size = 10
	_short_bark_label.modulate = Color("fff4cf")
	_short_bark_label.outline_modulate = Color("172129")
	_short_bark_label.visible = false
	# A hen's speech bark is character feedback, not signage; hidden at rest.
	_short_bark_label.set_meta(&"world_feedback", true)
	add_child(_short_bark_label)


## Highlights this hen while a physical intake tray is waiting for dispatch.
## A star, check, or warning triangle communicates BEST / SAFE / RISKY without
## relying on color or opening another explanatory panel.
func set_dispatch_candidate(
	active: bool,
	recommended: bool = false,
	lane: StringName = &"",
	specialty_match: bool = true,
	ready: bool = true,
	fit_preview: Dictionary = {},
) -> void:
	_reset_dispatch_recommendation_handoff()
	var fit_tier := StringName(String(fit_preview.get(
		"fit_tier",
		"best" if recommended else "safe" if specialty_match and ready else "risky",
	)))
	_dispatch_candidate = {
		"active": active,
		"recommended": recommended,
		"lane": lane,
		"specialty_match": specialty_match,
		"ready": ready,
		"fit_tier": String(fit_tier),
		"fit_label": String(fit_preview.get("fit_label", String(fit_tier).to_upper())),
		"fit_shape": String(fit_preview.get("fit_shape", "star" if fit_tier == &"best" else "check" if fit_tier == &"safe" else "triangle")),
		"pace_preview": String(fit_preview.get("pace_preview", "fast" if fit_tier == &"best" else "steady" if fit_tier == &"safe" else "slow")),
		"shell_risk_preview": String(fit_preview.get("shell_risk_preview", "low" if fit_tier == &"best" else "guarded" if fit_tier == &"safe" else "high")),
		"reward_preview": String(fit_preview.get("reward_preview", "momentum" if fit_tier == &"best" else "stable" if fit_tier == &"safe" else "recovery")),
		"strategy_label": String(fit_preview.get("strategy_label", "FLOW" if fit_tier == &"best" else "HOLD" if fit_tier == &"safe" else "GAMBIT")),
		"consequence_preview": String(fit_preview.get("consequence_preview", "FLOW +1" if fit_tier == &"best" else "FLOW HOLDS" if fit_tier == &"safe" else "FLOW RESETS")),
		"file_personality": (fit_preview.get("file_personality", {}) as Dictionary).duplicate(true),
	}
	if _dispatch_candidate_marker == null:
		return
	_dispatch_candidate_marker.visible = active
	_dispatch_candidate_marker.set_meta("recommended", recommended)
	_dispatch_candidate_marker.set_meta("lane", lane)
	_dispatch_candidate_marker.set_meta("fit_tier", String(fit_tier))
	_dispatch_candidate_marker.set_meta("fit_shape", _dispatch_candidate.get("fit_shape", ""))
	_dispatch_candidate_marker.set_meta("pace_preview", _dispatch_candidate.get("pace_preview", ""))
	_dispatch_candidate_marker.set_meta("shell_risk_preview", _dispatch_candidate.get("shell_risk_preview", ""))
	_dispatch_candidate_marker.set_meta("reward_preview", _dispatch_candidate.get("reward_preview", ""))
	_dispatch_candidate_marker.set_meta("handoff_active", false)
	_dispatch_candidate_marker.set_meta("handoff_animated", false)
	if not active:
		_dispatch_candidate_marker.texture = null
		set_dispatch_forecast_hovered(false)
		return
	_dispatch_candidate_marker.texture = _dispatch_candidate_texture(fit_tier)
	_dispatch_candidate_marker.modulate = Color.WHITE


## Hover reveals one compact, non-authoritative outcome forecast at the target.
## Touch and keyboard retain the same information in the routing strip's
## accessible tooltip, so hover is an enhancement rather than a requirement.
func set_dispatch_forecast_hovered(hovered: bool) -> void:
	if _dispatch_forecast_label == null:
		return
	var active := bool(_dispatch_candidate.get("active", false))
	_dispatch_forecast_label.visible = hovered and active
	_dispatch_candidate["forecast_hovered"] = hovered and active
	if not hovered or not active:
		_dispatch_forecast_label.text = ""
		return
	var fit_tier := String(_dispatch_candidate.get("fit_tier", "risky"))
	var glyph := "★" if fit_tier == "best" else "✓" if fit_tier == "safe" else "△"
	var file_personality := _dispatch_candidate.get("file_personality", {}) as Dictionary
	var file_label := String(file_personality.get("label", "FILE"))
	_dispatch_forecast_label.text = "%s · %s %s · %s · %s" % [
		file_label,
		glyph,
		String(_dispatch_candidate.get("pace_preview", "slow")).to_upper(),
		String(_dispatch_candidate.get("shell_risk_preview", "high")).to_upper(),
		String(_dispatch_candidate.get("consequence_preview", "FLOW RESETS")),
	]
	_dispatch_forecast_label.set_meta("file_personality", String(file_personality.get("personality_id", "steady")))
	_dispatch_forecast_label.set_meta("fit_tier", fit_tier)
	_dispatch_forecast_label.set_meta("presentation_only", true)


func dispatch_candidate_snapshot() -> Dictionary:
	var result := _dispatch_candidate.duplicate(true)
	result["worker_id"] = worker_id
	result["marker_visible"] = (
		_dispatch_candidate_marker != null and _dispatch_candidate_marker.visible
	)
	result["forecast_visible"] = (
		_dispatch_forecast_label != null and _dispatch_forecast_label.visible
	)
	result["forecast_text"] = (
		_dispatch_forecast_label.text if _dispatch_forecast_label != null else ""
	)
	result["handoff_serial"] = _dispatch_recommendation_serial
	result["handoff_active"] = _dispatch_recommendation_active
	result["handoff_animated"] = _dispatch_recommendation_animated
	result["handoff_lane"] = String(_dispatch_recommendation_lane)
	return result


## Gives a newly selected intake tray one restrained cause-and-effect handoff
## to its ranked hen. The gold marker remains after the pulse; this does not
## select the hen, move the camera, or invalidate any teal alternative.
func play_dispatch_recommendation_handoff(lane: StringName) -> bool:
	_reset_dispatch_recommendation_handoff()
	if (
		_dispatch_candidate_marker == null
		or not bool(_dispatch_candidate.get("active", false))
		or not bool(_dispatch_candidate.get("recommended", false))
		or StringName(_dispatch_candidate.get("lane", &"")) != lane
	):
		return false
	_dispatch_recommendation_serial += 1
	_dispatch_recommendation_active = true
	_dispatch_recommendation_animated = not _reduced_motion and is_inside_tree()
	_dispatch_recommendation_lane = lane
	_dispatch_candidate_marker.visible = true
	_dispatch_candidate_marker.set_meta("handoff_serial", _dispatch_recommendation_serial)
	_dispatch_candidate_marker.set_meta("handoff_active", true)
	_dispatch_candidate_marker.set_meta("handoff_animated", _dispatch_recommendation_animated)
	_dispatch_candidate_marker.set_meta("handoff_lane", lane)
	if not _dispatch_recommendation_animated:
		# Preserve the same semantic receipt without scale motion.
		_dispatch_candidate_marker.scale = Vector3.ONE
		_dispatch_candidate_marker.modulate = Color(1.0, 0.92, 0.68, 1.0)
		if is_inside_tree():
			_dispatch_recommendation_tween = create_tween().bind_node(_dispatch_candidate_marker)
			_dispatch_recommendation_tween.tween_interval(DISPATCH_HANDOFF_STATIC_SECONDS)
			_dispatch_recommendation_tween.tween_callback(_finish_dispatch_recommendation_handoff)
		else:
			_finish_dispatch_recommendation_handoff()
		return false
	_dispatch_candidate_marker.scale = DISPATCH_HANDOFF_START_SCALE
	_dispatch_candidate_marker.modulate = Color(1.0, 0.86, 0.46, 1.0)
	_dispatch_recommendation_tween = create_tween().bind_node(_dispatch_candidate_marker)
	_dispatch_recommendation_tween.tween_property(
		_dispatch_candidate_marker,
		"scale",
		DISPATCH_HANDOFF_PEAK_SCALE,
		DISPATCH_HANDOFF_RISE_SECONDS,
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_dispatch_recommendation_tween.parallel().tween_property(
		_dispatch_candidate_marker,
		"modulate",
		Color.WHITE,
		DISPATCH_HANDOFF_RISE_SECONDS,
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_dispatch_recommendation_tween.tween_property(
		_dispatch_candidate_marker,
		"scale",
		Vector3.ONE,
		DISPATCH_HANDOFF_SETTLE_SECONDS,
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_dispatch_recommendation_tween.tween_callback(_finish_dispatch_recommendation_handoff)
	return true


func _finish_dispatch_recommendation_handoff() -> void:
	_dispatch_recommendation_tween = null
	_dispatch_recommendation_active = false
	if _dispatch_candidate_marker != null:
		_dispatch_candidate_marker.scale = Vector3.ONE
		_dispatch_candidate_marker.modulate = Color.WHITE
		_dispatch_candidate_marker.set_meta("handoff_active", false)


func _reset_dispatch_recommendation_handoff() -> void:
	if _dispatch_recommendation_tween != null and _dispatch_recommendation_tween.is_valid():
		_dispatch_recommendation_tween.kill()
	_dispatch_recommendation_tween = null
	_dispatch_recommendation_active = false
	_dispatch_recommendation_animated = false
	if _dispatch_candidate_marker != null:
		_dispatch_candidate_marker.scale = Vector3.ONE
		_dispatch_candidate_marker.modulate = Color.WHITE
		_dispatch_candidate_marker.set_meta("handoff_active", false)
		_dispatch_candidate_marker.set_meta("handoff_animated", false)


func _dispatch_candidate_texture(kind: StringName) -> Texture2D:
	if _dispatch_candidate_texture_cache.has(kind):
		return _dispatch_candidate_texture_cache[kind]
	var fill := (
		"d6ad4d" if kind == &"best" else
		"58a99b" if kind == &"safe" else
		"9b645f"
	)
	var symbol_svg := (
		"<path d='%s' fill='#fff8dc' fill-rule='evenodd'/>" % HEN_INTENT_SYMBOLS[&"match"]
		if kind == &"best" else
		"<path d='M16 32 L27 43 L49 19' fill='none' stroke='#fff8dc' stroke-width='8' stroke-linecap='round' stroke-linejoin='round'/>"
		if kind == &"safe" else
		"<path d='M32 11 L54 50 H10 Z' fill='#fff8dc'/><path d='M32 23 V37 M32 44 V45' fill='none' stroke='#9b645f' stroke-width='6' stroke-linecap='round'/>"
	)
	var svg := (
		"<svg xmlns='http://www.w3.org/2000/svg' width='64' height='64' viewBox='0 0 64 64'>"
		+ "<circle cx='32' cy='32' r='29' fill='#101a21' fill-opacity='.94' stroke='#fff0b8' stroke-width='3'/>"
		+ "<circle cx='32' cy='32' r='23' fill='#%s'/>" % fill
		+ symbol_svg
		+ "</svg>"
	)
	var image := Image.new()
	if image.load_svg_from_string(svg, 1.0) != OK:
		return null
	var texture := ImageTexture.create_from_image(image)
	_dispatch_candidate_texture_cache[kind] = texture
	return texture


## A terse, spatial reaction that makes the flock readable without opening a
## dialogue panel. Long narrative copy remains in the optional employee file.
func play_short_bark(copy: String, tone: StringName = &"neutral") -> void:
	if _short_bark_label == null:
		return
	var clean_copy := copy.strip_edges().to_upper()
	if clean_copy.length() > 22:
		clean_copy = clean_copy.left(21).strip_edges() + "…"
	if clean_copy.is_empty():
		return
	if _short_bark_tween != null and _short_bark_tween.is_valid():
		_short_bark_tween.kill()
	_short_bark_serial += 1
	_short_bark_copy = clean_copy
	_short_bark_label.text = clean_copy
	_short_bark_label.modulate = {
		&"success": Color("ffe18a"),
		&"risk": Color("f1a29a"),
		&"team": Color("9fe0ca"),
	}.get(tone, Color("fff4cf"))
	_short_bark_label.visible = true
	_short_bark_label.scale = Vector3.ONE if _reduced_motion else Vector3(0.82, 0.82, 0.82)
	_short_bark_tween = create_tween().bind_node(_short_bark_label)
	if not _reduced_motion:
		_short_bark_tween.tween_property(_short_bark_label, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_short_bark_tween.tween_interval(1.05)
	_short_bark_tween.tween_property(_short_bark_label, "modulate:a", 0.0, 0.28)
	_short_bark_tween.tween_callback(func() -> void:
		_short_bark_label.visible = false
		_short_bark_label.modulate.a = 1.0
	)


func short_bark_snapshot() -> Dictionary:
	return {
		"serial": _short_bark_serial,
		"copy": _short_bark_copy,
		"visible": _short_bark_label != null and _short_bark_label.visible,
	}


func _apply_hen_intent(intent: Dictionary, progress: float = -1.0) -> void:
	_hen_intent = intent.duplicate(true)
	if _hen_intent_marker == null:
		return
	var icon := StringName(String(intent.get("icon", "")))
	_hen_intent_marker.visible = icon in HEN_INTENT_SYMBOLS
	if not _hen_intent_marker.visible:
		_reset_hen_intent_transition()
		_reset_priority_peck_ready_feedback()
		_last_hen_intent_key = ""
		_hen_intent_marker.texture = null
		return
	var intent_id := StringName(String(intent.get("id", "")))
	var action_id := StringName(String(intent.get("action_id", "route")))
	var action_label := String(intent.get("action_label", "OPEN")).to_upper()
	var semantic_shape := _hen_intent_semantic_shape(intent_id)
	var intent_key := "%s|%s|%s|%s" % [
		String(icon),
		String(action_id),
		action_label,
		String(semantic_shape),
	]
	var previous_intent_key := _last_hen_intent_key
	var progress_bucket := (
		clampi(ceili(clampf(progress, 0.0, 100.0) / 20.0), 0, 5)
		if progress >= 0.0 else
		-1
	)
	_hen_intent_urgency = clampi(int(intent.get("urgency", 1)), 1, 3)
	_hen_intent_marker.texture = hen_intent_icon_texture(
		StringName(LoopReadability.attention(intent).get("icon", icon)),
		progress_bucket,
		_hen_intent_urgency,
		semantic_shape,
	)
	_hen_intent_marker.set_meta("progress_bucket", progress_bucket)
	_hen_intent_marker.set_meta("urgency", _hen_intent_urgency)
	_hen_intent_marker.set_meta("compact", _hen_intent_urgency == 1)
	_hen_intent_marker.set_meta("intent_id", intent_id)
	_hen_intent_marker.set_meta("attention_icon", LoopReadability.attention(intent).get("icon", icon))
	_hen_intent_marker.set_meta("action_label", action_label)
	_hen_intent_marker.set_meta("semantic_shape", semantic_shape)
	_refresh_hen_intent_focus_presentation()
	_last_hen_intent_key = intent_key
	if previous_intent_key.is_empty():
		_reset_hen_intent_transition()
	elif previous_intent_key != intent_key:
		_play_hen_intent_transition(previous_intent_key, intent_key, _hen_intent_urgency)


## Keeps every flock signal available in overview, then establishes one clear
## foreground pin while the manager inspects a hen. Urgent background signals
## retain more weight so hierarchy never hides a deadline or care need.
func set_management_focus(selected: bool, focus_active: bool) -> void:
	_management_focus_selected = selected and focus_active
	_management_focus_active = focus_active
	if _hen_intent_transition_tween != null and _hen_intent_transition_tween.is_valid():
		_hen_intent_transition_tween.kill()
		_hen_intent_transition_tween = null
	if _hen_intent_marker != null:
		_hen_intent_marker.scale = Vector3.ONE
	_refresh_hen_intent_focus_presentation()


## Preview-only anticipation for the global next-action control. It reuses the
## hen's existing world symbol, changes no simulation data, and restores the
## ordinary focus hierarchy as soon as hover/focus leaves the action.
func set_consequence_preview(active: bool, kind: StringName = &"") -> void:
	_consequence_preview_active = active
	_consequence_preview_kind = kind if active else &""
	if _hen_intent_marker == null:
		return
	_hen_intent_marker.set_meta("consequence_preview_active", active)
	_hen_intent_marker.set_meta("consequence_preview_kind", String(_consequence_preview_kind))
	if active and _hen_intent_marker.visible:
		_hen_intent_marker.scale = Vector3(1.16, 1.16, 1.16)
		_hen_intent_marker.modulate = Color("f8dc83")
	else:
		_hen_intent_marker.scale = Vector3.ONE
		_refresh_hen_intent_focus_presentation()


func consequence_preview_state() -> Dictionary:
	return {
		"active": _consequence_preview_active,
		"kind": String(_consequence_preview_kind),
		"world_symbol_visible": _hen_intent_marker != null and _hen_intent_marker.visible,
		"authoritative": false,
	}


func _hen_intent_base_pixel_size() -> float:
	if _hen_intent_urgency >= 3:
		return HEN_INTENT_URGENT_PIXEL_SIZE
	if _hen_intent_urgency == 2:
		return HEN_INTENT_STANDARD_PIXEL_SIZE
	if StringName(_hen_intent.get("id", &"")) == &"delivery":
		return HEN_INTENT_DELIVERY_PIXEL_SIZE
	if StringName(_hen_intent.get("id", &"")) == &"ready":
		return HEN_INTENT_READY_PIXEL_SIZE
	return HEN_INTENT_COMPACT_PIXEL_SIZE


static func _hen_intent_semantic_shape(intent_id: StringName) -> StringName:
	match intent_id:
		&"ready":
			return &"route_pin"
		&"delivery":
			return &"egg_receipt"
		_:
			return &"work_dial"


func _hen_intent_focus_modulate() -> Color:
	if not _management_focus_active or _management_focus_selected:
		return Color.WHITE
	return Color(1.0, 1.0, 1.0, (
		HEN_INTENT_BACKGROUND_URGENT_ALPHA
		if _hen_intent_urgency >= 3 else
		HEN_INTENT_BACKGROUND_ALPHA
	))


func _refresh_hen_intent_focus_presentation() -> void:
	if _hen_intent_marker == null:
		return
	var focus_role := &"peer"
	var size_scale := 1.0
	var height_lift := 0.0
	if _management_focus_active:
		if _management_focus_selected:
			focus_role = &"selected"
			height_lift = HEN_INTENT_SELECTED_HEIGHT_LIFT
		else:
			focus_role = &"background"
			size_scale = (
				HEN_INTENT_BACKGROUND_URGENT_SCALE
				if _hen_intent_urgency >= 3 else
				HEN_INTENT_BACKGROUND_SCALE
			)
	_hen_intent_marker.pixel_size = _hen_intent_base_pixel_size() * size_scale
	_hen_intent_marker.position.y = (
		HEN_INTENT_BASE_HEIGHT
		+ float(_hen_intent_marker.get_meta("height_offset", 0.0))
		+ height_lift
	)
	_hen_intent_marker.modulate = _hen_intent_focus_modulate()
	_hen_intent_marker.set_meta("focus_role", focus_role)
	_hen_intent_marker.set_meta("focus_size_scale", size_scale)
	_hen_intent_marker.set_meta("focus_height_lift", height_lift)
	var selection_halo_visible := (
		_management_focus_selected and _hen_intent_marker.visible
	)
	_hen_intent_marker.set_meta("selection_halo_visible", selection_halo_visible)
	if _management_focus_halo != null:
		_management_focus_halo.visible = selection_halo_visible
		_management_focus_halo.position.y = _hen_intent_marker.position.y
		_management_focus_halo.pixel_size = (
			_hen_intent_base_pixel_size() * HEN_INTENT_SELECTED_HALO_SCALE
		)
		_management_focus_halo.set_meta("selected_worker_id", worker_id)


func _play_hen_intent_transition(from_key: String, to_key: String, urgency: int) -> void:
	_reset_hen_intent_transition()
	_hen_intent_transition_serial += 1
	var should_animate := not _reduced_motion and is_inside_tree()
	_hen_intent_marker.set_meta("intent_transition_serial", _hen_intent_transition_serial)
	_hen_intent_marker.set_meta("intent_transition_from", from_key)
	_hen_intent_marker.set_meta("intent_transition_to", to_key)
	_hen_intent_marker.set_meta("intent_transition_animated", should_animate)
	if not should_animate:
		return
	var transition_color := Color("8dcfbd")
	if urgency >= 3:
		transition_color = Color("f1d681")
	elif urgency == 2:
		transition_color = Color("e6a07e")
	_hen_intent_marker.scale = HEN_INTENT_HANDOFF_SCALE
	_hen_intent_marker.modulate = transition_color.lightened(0.24)
	_hen_intent_transition_tween = create_tween().bind_node(_hen_intent_marker).set_parallel(true)
	_hen_intent_transition_tween.tween_property(
		_hen_intent_marker,
		"scale",
		Vector3.ONE,
		HEN_INTENT_HANDOFF_SCALE_SECONDS,
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_hen_intent_transition_tween.tween_property(
		_hen_intent_marker,
		"modulate",
		_hen_intent_focus_modulate(),
		HEN_INTENT_HANDOFF_COLOR_SECONDS,
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _reset_hen_intent_transition() -> void:
	if _hen_intent_transition_tween != null and _hen_intent_transition_tween.is_valid():
		_hen_intent_transition_tween.kill()
	_hen_intent_transition_tween = null
	if _hen_intent_marker != null:
		_hen_intent_marker.scale = Vector3.ONE
		_refresh_hen_intent_focus_presentation()
		_hen_intent_marker.set_meta("intent_transition_animated", false)


## Mirrors the restrained opportunity motif with one no-text ring behind the
## selected hen's existing intent pin. Office owns the single-fire transition;
## this view owns only the bounded world-space presentation.
func play_priority_peck_ready_feedback() -> bool:
	_reset_priority_peck_ready_feedback()
	_priority_peck_ready_serial += 1
	var should_animate := (
		not _reduced_motion
		and is_inside_tree()
		and _hen_intent_marker != null
		and _hen_intent_marker.visible
		and _priority_peck_ready_halo != null
	)
	if _hen_intent_marker != null:
		_hen_intent_marker.set_meta("priority_peck_ready_serial", _priority_peck_ready_serial)
		_hen_intent_marker.set_meta("priority_peck_ready_animated", should_animate)
		_hen_intent_marker.set_meta("priority_peck_ready_active", should_animate)
	if not should_animate:
		return false
	_priority_peck_ready_halo.visible = true
	_priority_peck_ready_halo.scale = Vector3(0.88, 0.88, 0.88)
	_priority_peck_ready_halo.modulate = Color(1.0, 0.84, 0.38, 0.86)
	_priority_peck_ready_halo.set_meta("pulse_serial", _priority_peck_ready_serial)
	_priority_peck_ready_tween = create_tween().bind_node(_priority_peck_ready_halo)
	_priority_peck_ready_tween.set_parallel(true)
	_priority_peck_ready_tween.tween_property(
		_priority_peck_ready_halo,
		"scale",
		PRIORITY_PECK_READY_HALO_SCALE,
		PRIORITY_PECK_READY_HALO_SECONDS,
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_priority_peck_ready_tween.tween_property(
		_priority_peck_ready_halo,
		"modulate:a",
		0.0,
		PRIORITY_PECK_READY_HALO_SECONDS,
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_priority_peck_ready_tween.chain().tween_callback(_finish_priority_peck_ready_feedback)
	return true


## Closes an inspected opportunity with a broken ring that contracts and drops
## away from the same world pin. The opposing shape and direction communicate a
## miss without relying on color or adding another label over the floor.
func play_priority_peck_missed_feedback() -> bool:
	_reset_priority_peck_ready_feedback()
	_priority_peck_missed_serial += 1
	var should_animate := (
		not _reduced_motion
		and is_inside_tree()
		and _hen_intent_marker != null
		and _hen_intent_marker.visible
		and _priority_peck_ready_halo != null
	)
	if _hen_intent_marker != null:
		_hen_intent_marker.set_meta("priority_peck_missed_serial", _priority_peck_missed_serial)
		_hen_intent_marker.set_meta("priority_peck_missed_animated", should_animate)
		_hen_intent_marker.set_meta("priority_peck_missed_active", should_animate)
	if not should_animate:
		return false
	_priority_peck_ready_halo.texture = _priority_peck_missed_texture()
	_priority_peck_ready_halo.visible = true
	_priority_peck_ready_halo.position = _priority_peck_halo_origin
	_priority_peck_ready_halo.scale = Vector3(1.34, 1.34, 1.34)
	_priority_peck_ready_halo.modulate = Color(1.0, 1.0, 1.0, 0.9)
	_priority_peck_ready_halo.set_meta("missed_serial", _priority_peck_missed_serial)
	_priority_peck_ready_tween = create_tween().bind_node(_priority_peck_ready_halo)
	_priority_peck_ready_tween.set_parallel(true)
	_priority_peck_ready_tween.tween_property(
		_priority_peck_ready_halo,
		"scale",
		PRIORITY_PECK_MISSED_HALO_SCALE,
		PRIORITY_PECK_MISSED_HALO_SECONDS,
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_priority_peck_ready_tween.tween_property(
		_priority_peck_ready_halo,
		"position",
		_priority_peck_halo_origin + Vector3(0.0, -0.16, 0.0),
		PRIORITY_PECK_MISSED_HALO_SECONDS,
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_priority_peck_ready_tween.tween_property(
		_priority_peck_ready_halo,
		"modulate:a",
		0.0,
		PRIORITY_PECK_MISSED_HALO_SECONDS,
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_priority_peck_ready_tween.chain().tween_callback(_finish_priority_peck_ready_feedback)
	return true


## Holds the authored midpoint only for deterministic screenshot fixtures. Live
## play always uses the bounded tween above and never leaves this halo resident.
func stage_priority_peck_ready_capture() -> bool:
	_reset_priority_peck_ready_feedback()
	if (
		_hen_intent_marker == null
		or not _hen_intent_marker.visible
		or _priority_peck_ready_halo == null
	):
		return false
	_priority_peck_ready_halo.visible = true
	_priority_peck_ready_halo.scale = Vector3(1.26, 1.26, 1.26)
	_priority_peck_ready_halo.modulate = Color(1.0, 0.84, 0.38, 0.72)
	_hen_intent_marker.set_meta("priority_peck_ready_active", true)
	_hen_intent_marker.set_meta("priority_peck_ready_capture_staged", true)
	return true


## Capture-only midpoint for the real broken-ring retreat. Runtime misses always
## use `play_priority_peck_missed_feedback` and settle within the bounded beat.
func stage_priority_peck_missed_capture() -> bool:
	_reset_priority_peck_ready_feedback()
	if (
		_hen_intent_marker == null
		or not _hen_intent_marker.visible
		or _priority_peck_ready_halo == null
	):
		return false
	_priority_peck_ready_halo.texture = _priority_peck_missed_texture()
	_priority_peck_ready_halo.visible = true
	_priority_peck_ready_halo.position = _priority_peck_halo_origin + Vector3(0.0, -0.08, 0.0)
	_priority_peck_ready_halo.scale = Vector3(1.16, 1.16, 1.16)
	_priority_peck_ready_halo.modulate = Color(1.0, 1.0, 1.0, 0.84)
	_hen_intent_marker.set_meta("priority_peck_missed_active", true)
	_hen_intent_marker.set_meta("priority_peck_missed_capture_staged", true)
	return true


func _finish_priority_peck_ready_feedback() -> void:
	_priority_peck_ready_tween = null
	if _priority_peck_ready_halo != null:
		_priority_peck_ready_halo.visible = false
	if _hen_intent_marker != null:
		_hen_intent_marker.set_meta("priority_peck_ready_active", false)
		_hen_intent_marker.set_meta("priority_peck_ready_capture_staged", false)
		_hen_intent_marker.set_meta("priority_peck_missed_active", false)
		_hen_intent_marker.set_meta("priority_peck_missed_capture_staged", false)


func _reset_priority_peck_ready_feedback() -> void:
	if _priority_peck_ready_tween != null and _priority_peck_ready_tween.is_valid():
		_priority_peck_ready_tween.kill()
	_priority_peck_ready_tween = null
	if _priority_peck_ready_halo != null:
		_priority_peck_ready_halo.visible = false
		_priority_peck_ready_halo.position = _priority_peck_halo_origin
		_priority_peck_ready_halo.scale = Vector3.ONE
		_priority_peck_ready_halo.modulate = Color.WHITE
		_priority_peck_ready_halo.texture = _priority_peck_halo_texture()
	if _hen_intent_marker != null:
		_hen_intent_marker.set_meta("priority_peck_ready_active", false)
		_hen_intent_marker.set_meta("priority_peck_ready_capture_staged", false)
		_hen_intent_marker.set_meta("priority_peck_missed_active", false)
		_hen_intent_marker.set_meta("priority_peck_missed_capture_staged", false)


## Gives each preferred personnel action a distinct, bounded world signature.
## The marker identifies the acting hen while the existing personnel receipt
## remains the sole source of economic authority.
func play_signature_feedback(action_id: StringName) -> bool:
	_reset_signature_feedback()
	if _signature_marker == null:
		return false
	_signature_serial += 1
	_signature_action_id = action_id
	_signature_marker.texture = _signature_texture(action_id)
	_signature_marker.visible = true
	_signature_marker.position = _signature_marker_origin
	_signature_marker.scale = Vector3.ONE * (1.0 if _reduced_motion else 0.68)
	_signature_marker.modulate = Color.WHITE
	_signature_marker.set_meta("active", true)
	_signature_marker.set_meta("serial", _signature_serial)
	_signature_marker.set_meta("action_id", String(action_id))
	_signature_marker.set_meta("worker_id", worker_id)
	_signature_marker.set_meta("animated", not _reduced_motion)
	_signature_tween = create_tween().bind_node(_signature_marker)
	if _reduced_motion:
		_signature_tween.tween_interval(1.05)
	else:
		_signature_tween.set_parallel(true)
		_signature_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_signature_tween.tween_property(_signature_marker, "scale", Vector3.ONE * 1.12, 0.24)
		_signature_tween.tween_property(
			_signature_marker,
			"position",
			_signature_marker_origin + Vector3(0.0, 0.32, 0.0),
			0.88,
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_signature_tween.tween_property(
			_signature_marker,
			"modulate:a",
			0.0,
			0.32,
		).set_delay(0.62).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_signature_tween.chain().tween_callback(_finish_signature_feedback)
	return true


func signature_feedback_state() -> Dictionary:
	return {
		"active": _signature_marker != null and _signature_marker.visible,
		"serial": _signature_serial,
		"worker_id": worker_id,
		"action_id": String(_signature_action_id),
		"animated": bool(_signature_marker.get_meta("animated", false)) if _signature_marker != null else false,
	}


func _finish_signature_feedback() -> void:
	_signature_tween = null
	if _signature_marker != null:
		_signature_marker.visible = false
		_signature_marker.set_meta("active", false)


func _reset_signature_feedback() -> void:
	if _signature_tween != null and _signature_tween.is_valid():
		_signature_tween.kill()
	_signature_tween = null
	if _signature_marker != null:
		_signature_marker.visible = false
		_signature_marker.position = _signature_marker_origin
		_signature_marker.scale = Vector3.ONE
		_signature_marker.modulate = Color.WHITE
		_signature_marker.set_meta("active", false)


## Marks the exact hens changed by the authoritative x10 Team Lift receipt.
## The shared icon is deliberately compact: the routing strip carries the
## numbers while matching world markers answer "who received it?" at a glance.
func play_team_lift_feedback(receipt: Dictionary) -> bool:
	play_emotion(&"relief", String(receipt.get("authority_key", "")))
	_reset_team_lift_feedback()
	if _team_lift_marker == null:
		return false
	_team_lift_serial += 1
	_team_lift_receipt = receipt.duplicate(true)
	var authority_key := String(receipt.get("authority_key", ""))
	_team_lift_marker.visible = true
	_team_lift_marker.position = _team_lift_marker_origin
	_team_lift_marker.scale = Vector3.ONE * (1.0 if _reduced_motion else 0.72)
	_team_lift_marker.modulate = Color(1.0, 1.0, 1.0, 0.94)
	_team_lift_marker.set_meta("active", true)
	_team_lift_marker.set_meta("serial", _team_lift_serial)
	_team_lift_marker.set_meta("authority_key", authority_key)
	_team_lift_marker.set_meta("worker_id", worker_id)
	_team_lift_marker.set_meta("morale_delta", float(receipt.get("morale_delta", 0.0)))
	_team_lift_marker.set_meta("stress_delta", float(receipt.get("stress_delta", 0.0)))
	_team_lift_marker.set_meta("fatigue_delta", float(receipt.get("fatigue_delta", 0.0)))
	_team_lift_marker.set_meta("animated", not _reduced_motion)
	_team_lift_marker.set_meta("capture_staged", false)
	_team_lift_tween = create_tween().bind_node(_team_lift_marker)
	if _reduced_motion:
		# Hold a static receipt with no travel, scale, flash, or other motion.
		_team_lift_tween.tween_interval(1.10)
	else:
		_team_lift_tween.set_parallel(true)
		_team_lift_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_team_lift_tween.tween_property(
			_team_lift_marker,
			"scale",
			Vector3.ONE * 1.10,
			0.22,
		)
		_team_lift_tween.tween_property(
			_team_lift_marker,
			"position",
			_team_lift_marker_origin + Vector3(0.0, 0.28, 0.0),
			0.86,
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_team_lift_tween.tween_property(
			_team_lift_marker,
			"modulate:a",
			0.0,
			0.34,
		).set_delay(0.60).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_team_lift_tween.chain().tween_callback(_finish_team_lift_feedback)
	return true


func stage_team_lift_capture() -> bool:
	if _team_lift_marker == null or not _team_lift_marker.visible:
		return false
	if _team_lift_tween != null and _team_lift_tween.is_valid():
		_team_lift_tween.pause()
	_team_lift_marker.position = _team_lift_marker_origin + Vector3(0.0, 0.16, 0.0)
	_team_lift_marker.scale = Vector3.ONE
	_team_lift_marker.modulate = Color.WHITE
	_team_lift_marker.set_meta("capture_staged", true)
	return true


func team_lift_feedback_state() -> Dictionary:
	return {
		"active": _team_lift_marker != null and _team_lift_marker.visible,
		"serial": _team_lift_serial,
		"animated": bool(_team_lift_marker.get_meta("animated", false)) if _team_lift_marker != null else false,
		"capture_staged": bool(_team_lift_marker.get_meta("capture_staged", false)) if _team_lift_marker != null else false,
		"receipt": _team_lift_receipt.duplicate(true),
	}


func _finish_team_lift_feedback() -> void:
	_team_lift_tween = null
	if _team_lift_marker != null:
		_team_lift_marker.visible = false
		_team_lift_marker.set_meta("active", false)
		_team_lift_marker.set_meta("capture_staged", false)


func _reset_team_lift_feedback() -> void:
	if _team_lift_tween != null and _team_lift_tween.is_valid():
		_team_lift_tween.kill()
	_team_lift_tween = null
	if _team_lift_marker != null:
		_team_lift_marker.visible = false
		_team_lift_marker.position = _team_lift_marker_origin
		_team_lift_marker.scale = Vector3.ONE
		_team_lift_marker.modulate = Color.WHITE
		_team_lift_marker.set_meta("active", false)
		_team_lift_marker.set_meta("capture_staged", false)


static func _team_lift_texture() -> Texture2D:
	if _team_lift_marker_texture != null:
		return _team_lift_marker_texture
	# Heart + three upward chevrons reads as one flock-wide recovery token.
	var svg := (
		"<svg xmlns='http://www.w3.org/2000/svg' width='72' height='72' viewBox='0 0 72 72'>"
		+ "<circle cx='36' cy='36' r='32' fill='#101a21' fill-opacity='.95' stroke='#fff0b8' stroke-width='3'/>"
		+ "<path d='M36 57 L16 38 C6 25 15 12 27 16 C32 18 35 23 36 27 C37 23 40 18 45 16 C57 12 66 25 56 38 Z' fill='#d9778b'/>"
		+ "<path d='M22 38 L27 32 L32 38 M30 45 L36 38 L42 45 M40 38 L45 32 L50 38' fill='none' stroke='#fff9df' stroke-width='4' stroke-linecap='round' stroke-linejoin='round'/>"
		+ "</svg>"
	)
	var image := Image.new()
	if image.load_svg_from_string(svg, 1.0) != OK:
		return null
	_team_lift_marker_texture = ImageTexture.create_from_image(image)
	return _team_lift_marker_texture


static func _signature_texture(action_id: StringName) -> Texture2D:
	if _signature_marker_textures.has(action_id):
		return _signature_marker_textures[action_id]
	var fill := "d6ad4d"
	var symbol := "M32 9 L39 24 L56 26 L44 38 L47 55 L32 47 L17 55 L20 38 L8 26 L25 24 Z"
	match action_id:
		&"share_credit":
			fill = "d99676"
			symbol = "M32 53 C10 40 12 18 24 18 C30 18 32 23 32 27 C32 23 35 18 41 18 C53 18 55 40 32 53 Z"
		&"career_coaching":
			fill = "6fa7c7"
			symbol = "M15 16 H49 V49 H15 Z M21 22 H43 V27 H21 Z M21 32 H38 V37 H21 Z M21 42 H34 V46 H21 Z"
		&"quota_pressure":
			fill = "d9775f"
			symbol = "M34 8 L17 34 H29 L25 56 L49 27 H36 L43 8 Z"
	var svg := (
		"<svg xmlns='http://www.w3.org/2000/svg' width='72' height='72' viewBox='0 0 64 64'>"
		+ "<circle cx='32' cy='32' r='29' fill='#101a21' fill-opacity='.95' stroke='#fff0b8' stroke-width='3'/>"
		+ "<circle cx='32' cy='32' r='23' fill='#%s'/>" % fill
		+ "<path d='%s' fill='#fff8dc' fill-rule='evenodd'/>" % symbol
		+ "</svg>"
	)
	var image := Image.new()
	if image.load_svg_from_string(svg, 1.0) != OK:
		return null
	var texture := ImageTexture.create_from_image(image)
	_signature_marker_textures[action_id] = texture
	return texture


static func _priority_peck_halo_texture() -> Texture2D:
	if _priority_peck_ready_halo_texture != null:
		return _priority_peck_ready_halo_texture
	var svg := (
		"<svg xmlns='http://www.w3.org/2000/svg' width='64' height='64' viewBox='0 0 64 64'>"
		+ "<circle cx='32' cy='32' r='27' fill='none' stroke='#f1d681' stroke-opacity='.92' stroke-width='4'/>"
		+ "<circle cx='32' cy='32' r='22' fill='none' stroke='#fff0b8' stroke-opacity='.52' stroke-width='2'/>"
		+ "</svg>"
	)
	var image := Image.new()
	if image.load_svg_from_string(svg, 1.0) != OK:
		return null
	_priority_peck_ready_halo_texture = ImageTexture.create_from_image(image)
	return _priority_peck_ready_halo_texture


static func _management_focus_texture() -> Texture2D:
	if _management_focus_halo_texture != null:
		return _management_focus_halo_texture
	var svg := (
		"<svg xmlns='http://www.w3.org/2000/svg' width='64' height='64' viewBox='0 0 64 64'>"
		+ "<path d='M24 5 H14 Q5 5 5 14 V24 M40 5 H50 Q59 5 59 14 V24 M59 40 V50 Q59 59 50 59 H40 M24 59 H14 Q5 59 5 50 V40' fill='none' stroke='#f1d681' stroke-width='4' stroke-linecap='round'/>"
		+ "<circle cx='32' cy='32' r='27' fill='none' stroke='#fff0b8' stroke-opacity='.34' stroke-width='2'/>"
		+ "</svg>"
	)
	var image := Image.new()
	if image.load_svg_from_string(svg, 1.0) != OK:
		return null
	_management_focus_halo_texture = ImageTexture.create_from_image(image)
	return _management_focus_halo_texture


static func _priority_peck_missed_texture() -> Texture2D:
	if _priority_peck_missed_halo_texture != null:
		return _priority_peck_missed_halo_texture
	var svg := (
		"<svg xmlns='http://www.w3.org/2000/svg' width='64' height='64' viewBox='0 0 64 64'>"
		+ "<path d='M6 27 A27 27 0 0 1 24 7' fill='none' stroke='#d96e62' stroke-width='4.5' stroke-linecap='round'/>"
		+ "<path d='M40 7 A27 27 0 0 1 58 27' fill='none' stroke='#d96e62' stroke-width='4.5' stroke-linecap='round'/>"
		+ "<path d='M58 38 A27 27 0 0 1 42 56' fill='none' stroke='#f29a82' stroke-width='4.5' stroke-linecap='round'/>"
		+ "<path d='M22 56 A27 27 0 0 1 6 38' fill='none' stroke='#f29a82' stroke-width='4.5' stroke-linecap='round'/>"
		+ "<path d='M24 49 L32 58 L40 49' fill='none' stroke='#fff0d0' stroke-width='3.5' stroke-linecap='round' stroke-linejoin='round'/>"
		+ "</svg>"
	)
	var image := Image.new()
	if image.load_svg_from_string(svg, 1.0) != OK:
		return null
	_priority_peck_missed_halo_texture = ImageTexture.create_from_image(image)
	return _priority_peck_missed_halo_texture


func hen_intent_snapshot() -> Dictionary:
	return _hen_intent.duplicate(true)


func hen_intent_world_position() -> Vector3:
	if _hen_intent_marker != null and _hen_intent_marker.visible:
		return _hen_intent_marker.global_position
	return global_position


static func hen_intent_icon_texture(
	icon: StringName,
	progress_bucket: int = -1,
	urgency: int = 1,
	semantic_shape: StringName = &"work_dial",
) -> Texture2D:
	var cache_key := "%s:%d:%d:%s" % [
		String(icon),
		progress_bucket,
		urgency,
		String(semantic_shape),
	]
	if _hen_intent_texture_cache.has(cache_key):
		return _hen_intent_texture_cache[cache_key]
	var fill := String(HEN_INTENT_COLORS.get(icon, "729b70"))
	var symbol := String(HEN_INTENT_SYMBOLS.get(icon, HEN_INTENT_SYMBOLS[&"steady"]))
	var ring := ""
	if progress_bucket >= 0 and semantic_shape == &"work_dial":
		var ring_length := snappedf(175.93 * float(progress_bucket) / 5.0, 0.01)
		ring = (
			"<circle cx='32' cy='32' r='28' fill='none' stroke='#35444b' stroke-width='4'/>"
			+ "<circle cx='32' cy='32' r='28' fill='none' stroke='#fff0b8' stroke-width='%d' stroke-linecap='round' stroke-dasharray='%.2f 175.93' transform='rotate(-90 32 32)'/>" % [5 if urgency >= 3 else 4, ring_length]
		)
	var frame := "<circle cx='32' cy='32' r='29' fill='#101a21' fill-opacity='.92' stroke='#f6e5b5' stroke-width='2'/>"
	var inner_frame := "<circle cx='32' cy='32' r='22' fill='#%s'/>" % fill
	if semantic_shape == &"route_pin":
		frame = (
			"<path d='M25 53 L39 53 L32 63 Z' fill='#101a21' fill-opacity='.92' stroke='#f6e5b5' stroke-width='2' stroke-linejoin='round'/>"
			+ frame
		)
	elif semantic_shape == &"egg_receipt":
		frame = "<path d='M32 2 C17 2 8 23 8 39 C8 54 18 63 32 63 C46 63 56 54 56 39 C56 23 47 2 32 2 Z' fill='#101a21' fill-opacity='.92' stroke='#f6e5b5' stroke-width='2'/>"
		inner_frame = "<path d='M32 8 C21 8 14 25 14 39 C14 50 21 57 32 57 C43 57 50 50 50 39 C50 25 43 8 32 8 Z' fill='#%s'/>" % fill
	var svg := (
		"<svg xmlns='http://www.w3.org/2000/svg' width='64' height='64' viewBox='0 0 64 64'>"
		+ frame
		+ ring
		+ inner_frame
		+ "<path d='%s' fill='#fff8dc' fill-rule='evenodd'/>" % symbol
		+ "</svg>"
	)
	var image := Image.new()
	var load_error := image.load_svg_from_string(svg, 1.0)
	if load_error != OK:
		return null
	var texture := ImageTexture.create_from_image(image)
	_hen_intent_texture_cache[cache_key] = texture
	return texture


func _apply_flock_bond(bond: Dictionary) -> void:
	_flock_bond = bond.duplicate(true)
	if _flock_bond_marker == null:
		return
	var score := int(bond.get("score", 50))
	var signal_kind: StringName = &""
	if score >= 75:
		signal_kind = &"clutchmates"
	elif score >= 60:
		signal_kind = &"good_perch"
	elif score < 30:
		signal_kind = &"withdrawn"
	_flock_bond_marker.visible = signal_kind != &""
	if not _flock_bond_marker.visible:
		_flock_bond_marker.texture = null
		_flock_bond_marker.set_meta("signal_kind", &"")
		return
	_flock_bond_marker.texture = _flock_bond_texture(signal_kind)
	_flock_bond_marker.modulate = Color.WHITE
	_flock_bond_marker.set_meta("signal_kind", signal_kind)
	_flock_bond_marker.set_meta("score", score)
	_flock_bond_marker.set_meta("partner_id", int(bond.get("partner_id", -1)))


func flock_bond_snapshot() -> Dictionary:
	return _flock_bond.duplicate(true)


func flock_bond_world_position() -> Vector3:
	if _flock_bond_marker != null and _flock_bond_marker.visible:
		return _flock_bond_marker.global_position
	return global_position


func _flock_bond_texture(signal_kind: StringName) -> Texture2D:
	if _flock_bond_texture_cache.has(signal_kind):
		return _flock_bond_texture_cache[signal_kind]
	var fill := String(FLOCK_BOND_COLORS.get(signal_kind, "71b99c"))
	var symbol := String(FLOCK_BOND_SYMBOLS.get(
		signal_kind,
		FLOCK_BOND_SYMBOLS[&"good_perch"],
	))
	var svg := (
		"<svg xmlns='http://www.w3.org/2000/svg' width='64' height='64' viewBox='0 0 64 64'>"
		+ "<circle cx='32' cy='32' r='28' fill='#101a21' fill-opacity='.90' stroke='#f6e5b5' stroke-width='3'/>"
		+ "<circle cx='32' cy='32' r='23' fill='#%s'/>" % fill
		+ "<path d='%s' fill='#fff8dc' fill-rule='evenodd'/>" % symbol
		+ "</svg>"
	)
	var image := Image.new()
	var load_error := image.load_svg_from_string(svg, 1.0)
	if load_error != OK:
		return null
	var texture := ImageTexture.create_from_image(image)
	_flock_bond_texture_cache[signal_kind] = texture
	return texture


func _apply_character_shadow_budget() -> void:
	# The connected torso, articulated wings, tail, and feet establish the full
	# readable silhouette. Facial accents and professional accessories receive
	# that shadow instead of each submitting another animated depth pass.
	for candidate in _visual_root.find_children("*", "GeometryInstance3D", true, false):
		var geometry := candidate as GeometryInstance3D
		if geometry == null:
			continue
		geometry.cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if StringName(geometry.name) in CHARACTER_SHADOW_HOSTS
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		)


func _visible_shadow_caster_count() -> int:
	var count := 0
	if _visual_root == null:
		return count
	for candidate in _visual_root.find_children("*", "GeometryInstance3D", true, false):
		var geometry := candidate as GeometryInstance3D
		if (
			geometry != null
			and geometry.is_visible_in_tree()
			and geometry.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		):
			count += 1
	return count


func _apply_career_credential(worker_snapshot: Dictionary) -> void:
	if _career_credential_badge == null:
		return
	var secondary_lane := String(worker_snapshot.get(
		"secondary_specialty",
		worker_snapshot.get("secondary_lane", ""),
	))
	var training_lane := String(worker_snapshot.get(
		"training_specialty",
		worker_snapshot.get(
			"cross_training_target",
			worker_snapshot.get("pending_training_lane", worker_snapshot.get("training_lane", "")),
		),
	))
	var sponsored := not secondary_lane.is_empty() or not training_lane.is_empty()
	# Reuse the model's authored torso-mounted golden credential so sponsorship
	# remains connected through peck, walk, sit, and lay animations. When it is an
	# earned credential rather than the profile badge, mirror it to the opposite
	# breast so it cannot overlap a nameplate or pocket protector.
	_career_credential_badge.position = _career_credential_rest_position
	if sponsored and not _career_credential_profile_visible:
		_career_credential_badge.position.x = -_career_credential_rest_position.x
	_career_credential_badge.visible = _career_credential_profile_visible or sponsored
	_career_credential_badge.set_meta("career_sponsorship_badge", sponsored)


func _apply_wing_actuation() -> void:
	# Normal workers keep the exact imported wing pose used by the manager model.
	# Only explicit panic and predator-limp reactions opt into procedural bones.
	if _skeleton == null or _use_authored_wing_pose:
		return
	if _wing_left_bone >= 0:
		_skeleton.set_bone_pose_rotation(
			_wing_left_bone,
			Quaternion.from_euler(_wing_left.rotation),
		)
	if _wing_right_bone >= 0:
		_skeleton.set_bone_pose_rotation(
			_wing_right_bone,
			Quaternion.from_euler(_wing_right.rotation),
		)
	# Panic and limp reactions add outer-feather follow-through.
	var left_tip_rotation := Vector3(
		_wing_left.rotation.x * 0.42,
		_wing_left.rotation.y * 0.30,
		_wing_left.rotation.z * 0.58,
	)
	var right_tip_rotation := Vector3(
		_wing_right.rotation.x * 0.42,
		_wing_right.rotation.y * 0.30,
		_wing_right.rotation.z * 0.58,
	)
	if _wing_left_tip_bone >= 0:
		_skeleton.set_bone_pose_rotation(
			_wing_left_tip_bone,
			Quaternion.from_euler(left_tip_rotation),
		)
	if _wing_right_tip_bone >= 0:
		_skeleton.set_bone_pose_rotation(
			_wing_right_tip_bone,
			Quaternion.from_euler(right_tip_rotation),
		)


func _cache_model_animations() -> void:
	_animation_player = _visual_root.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _animation_player == null:
		return
	_animation_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_animation_player.playback_default_blend_time = 0.14
	for available_name in _animation_player.get_animation_list():
		for requested_name in [ANIMATION_IDLE, ANIMATION_WALK, ANIMATION_PECK, ANIMATION_SIT, ANIMATION_LAY, ANIMATION_PANIC]:
			if String(available_name).ends_with(String(requested_name)):
				_animation_names[requested_name] = available_name
	_play_model_animation(ANIMATION_IDLE)
	if _animation_player.current_animation_length > 0.0:
		_animation_player.seek(fmod(worker_id * 0.41, _animation_player.current_animation_length), true)


func _play_model_animation(requested_name: StringName) -> void:
	if _animation_player == null or not _animation_names.has(requested_name):
		return
	var is_loop_restart := _active_model_animation == requested_name
	if is_loop_restart:
		# The sit action is a one-shot transition whose final frame should hold.
		# The other short actions restart seamlessly when their imported clip finishes.
		if requested_name == ANIMATION_SIT or _animation_player.is_playing():
			return
	_active_model_animation = requested_name
	_animation_player.play(
		_animation_names[requested_name],
		0.0 if is_loop_restart else -1.0,
		_model_animation_speed(requested_name),
	)


func _model_animation_speed(requested_name: StringName) -> float:
	var personality_speed := 0.94 + posmod(worker_id, 4) * 0.025
	if requested_name == ANIMATION_IDLE:
		personality_speed *= 0.88
	elif requested_name == ANIMATION_LAY:
		personality_speed *= 0.92
	elif requested_name == ANIMATION_PANIC:
		personality_speed *= 1.32
	return personality_speed


func _find_joint(joint_name: StringName) -> Node3D:
	var joint := _visual_root.find_child(String(joint_name), true, false) as Node3D
	assert(joint != null, "Chicken model is missing joint %s" % joint_name)
	return joint


func _cache_accessory_nodes() -> void:
	_accessory_nodes.clear()
	for accessory_name in ACCESSORY_NAMES:
		var accessory := _visual_root.find_child(String(accessory_name), true, false) as Node3D
		assert(accessory != null, "Chicken model is missing accessory %s" % accessory_name)
		if accessory != null:
			_accessory_nodes[accessory_name] = accessory


func _apply_feather_variant(color_index: int) -> void:
	var palette: Dictionary = CHICKEN_PALETTES[posmod(color_index, CHICKEN_PALETTES.size())]
	var base_color := Color(String(palette["feather"]))
	var base_material := _feather_material(base_color)
	var light_material := _feather_material(Color(String(palette["bib"])))
	var covert_material := _feather_material(base_color.lerp(Color(String(palette["wing"])), 0.38))
	var dark_material := _feather_material(Color(String(palette["wing"])))
	for child in _all_children(_visual_root):
		if child is not MeshInstance3D:
			continue
		var mesh_instance := child as MeshInstance3D
		# Feather material names are the palette contract. This includes the torso,
		# separately skinned wings, shoulder hinges, and pivoted tail feathers while
		# excluding accessories, eyes, beak, comb, and feet. Surface overrides stay
		# per-instance so one employee's palette never changes another employee.
		for surface_index in mesh_instance.mesh.get_surface_count():
			var source_material := mesh_instance.mesh.surface_get_material(surface_index)
			var zone_name := source_material.resource_name if source_material != null else ""
			if not zone_name.begins_with("Feathers_"):
				continue
			var variant_material := base_material
			if "Cream" in zone_name or "Belly" in zone_name or "Face" in zone_name:
				variant_material = light_material
			elif "Wing_Covert" in zone_name:
				variant_material = covert_material
			elif "Wing" in zone_name or "Tail" in zone_name:
				variant_material = dark_material
			mesh_instance.set_surface_override_material(surface_index, variant_material)


func _apply_accessory_variant(_worker_name: String, color_index: int) -> void:
	_visible_accessories.clear()
	_visible_accessory_nodes.clear()
	for accessory_name in ACCESSORY_NAMES:
		var accessory := _accessory_nodes.get(accessory_name) as Node3D
		if accessory != null:
			accessory.visible = false

	# Worker IDs traverse a shuffled art-directed deck, guaranteeing distinct
	# opening-roster silhouettes while remaining stable across save/reload.
	var deck_index := posmod(color_index, ACCESSORY_PROFILE_DECK.size())
	var profile_index: int = ACCESSORY_PROFILE_DECK[deck_index]
	var profile: Dictionary = ACCESSORY_PROFILES[profile_index]
	for slot_name in ["head", "neck", "body", "badge", "comb", "charm", "leg"]:
		var accessory_name := StringName(profile.get(slot_name, &""))
		if accessory_name.is_empty():
			continue
		var accessory := _accessory_nodes.get(accessory_name) as Node3D
		assert(accessory != null, "Chicken model is missing profile accessory %s" % accessory_name)
		if accessory == null:
			continue
		accessory.visible = true
		_visible_accessories.append(accessory_name)
		_visible_accessory_nodes.append(accessory)

	# Clothing and feathers share one coordinated employee palette. Surface
	# overrides remain per instance, so save/reload never changes another hen.
	var palette: Dictionary = CHICKEN_PALETTES[posmod(color_index, CHICKEN_PALETTES.size())]
	_apply_accessory_accent(Color(String(palette["cloth"])))
	var signature_parts := PackedStringArray()
	for accessory_name in _visible_accessories:
		signature_parts.append(String(accessory_name))
	_accessory_signature = "+".join(signature_parts)


func _apply_accessory_accent(color: Color) -> void:
	var accent_material := OfficeSurfaceFinish.material(&"cloth", color, 8.0)
	for accessory in _visible_accessory_nodes:
		var candidates: Array[Node] = [accessory]
		candidates.append_array(_all_children(accessory))
		for child in candidates:
			if child is not MeshInstance3D:
				continue
			var mesh_instance := child as MeshInstance3D
			for surface_index in mesh_instance.mesh.get_surface_count():
				var source_material := mesh_instance.mesh.surface_get_material(surface_index)
				var material_name := source_material.resource_name if source_material != null else ""
				if "Leather" in material_name:
					# A satchel is smooth hide, not the woven cloth used by a scarf.
					mesh_instance.set_surface_override_material(surface_index, _identity_finish(&"leather", Color("76523b"), 0.60, 0.28))
				elif "Corporate_Navy" in material_name or "Accessory_Cloth" in material_name:
					mesh_instance.set_surface_override_material(surface_index, accent_material)
				elif material_name == "Accessory_Frame_Graphite":
					mesh_instance.set_surface_override_material(surface_index, _identity_finish(&"frame", Color("273b40"), 0.30, 0.48))
				elif material_name == "Accessory_Ceramic_Cream":
					mesh_instance.set_surface_override_material(surface_index, _identity_finish(&"ceramic", Color("eee0bb"), 0.26, 0.50))


func _cache_secondary_motion_parts() -> void:
	_eyes.clear()
	_eye_rest_scales.clear()
	for eye_name in ["Eye_-1", "Eye_1"]:
		var eye := _visual_root.find_child(eye_name, true, false) as Node3D
		if eye != null:
			_eyes.append(eye)
			_eye_rest_scales.append(eye.scale)
	_comb = _visual_root.find_child("Comb", true, false) as Node3D
	if _comb != null:
		_comb_rest_rotation = _comb.rotation
	_wattles = _visual_root.find_child("Wattles", true, false) as MeshInstance3D
	if _wattles != null:
		_wattles_rest_rotation = _wattles.rotation
		var w_aabb := _wattles.get_aabb()
		_wattles_anchor_local = Vector3(w_aabb.get_center().x, w_aabb.position.y + w_aabb.size.y * 0.85, w_aabb.get_center().z)
		_wattles_anchor_parent = _wattles.transform * _wattles_anchor_local
	_lower_beak = _visual_root.find_child("LowerBeak", true, false) as Node3D
	if _lower_beak != null:
		_lower_beak_rest_basis = _lower_beak.basis
	_tail_feather_pivot = _visual_root.find_child("TailFeatherPivot", true, false) as Node3D
	if _tail_feather_pivot != null:
		_tail_feather_rest_rotation = _tail_feather_pivot.rotation
	_secondary_motion_accessories.clear()
	_secondary_motion_accessory_rest_rotations.clear()
	_secondary_motion_accessory_sways.clear()
	for accessory_index in _visible_accessories.size():
		var accessory_name := _visible_accessories[accessory_index]
		var accessory := _visible_accessory_nodes[accessory_index]
		_secondary_motion_accessories.append(accessory)
		_secondary_motion_accessory_rest_rotations.append(accessory.rotation)
		_secondary_motion_accessory_sways.append(
			String(accessory_name).contains("Neck") or accessory_name == &"BowTie"
		)


func _animate_secondary_motion(step_delta: float = 0.016) -> void:
	# A fast close-and-open blink gives the glossy eyes life without creating a
	# separate eyelid mesh. Each worker's offset keeps the flock unsynchronized.
	var blink_period := (4.2 + worker_id * 0.17) / _temperament_motion_scale
	var blink_time := fmod(_phase + worker_id * 0.83, blink_period)
	var eye_openness := 1.0
	if blink_time < 0.16:
		eye_openness = lerpf(0.12, 1.0, absf(blink_time - 0.08) / 0.08)
	for eye_index in _eyes.size():
		var rest_scale := _eye_rest_scales[eye_index]
		_eyes[eye_index].scale = Vector3(rest_scale.x, rest_scale.y * eye_openness, rest_scale.z)

	# Damped secondary follow-through spring driven by ballistic peck deceleration
	var clamped_dt := clampf(step_delta, 0.001, 0.05)
	var peck_impulse := (_desk_peck_strength - _previous_peck_strength) / clamped_dt
	_previous_peck_strength = _desk_peck_strength
	if not _reduced_motion:
		_peck_comb_velocity += (-peck_impulse * 0.022 - _peck_comb_offset * 155.0 - _peck_comb_velocity * 14.5) * clamped_dt
		_peck_comb_offset = clampf(_peck_comb_offset + _peck_comb_velocity * clamped_dt, -0.14, 0.14)
	else:
		_peck_comb_velocity = 0.0
		_peck_comb_offset = 0.0

	var breath := 1.0 + sin(_phase * 2.15 * _temperament_motion_scale + worker_id * 0.7) * 0.006
	if not _reduced_motion:
		_juice_squash_velocity += (-_juice_squash_offset * 142.0 - _juice_squash_velocity * 11.8) * clamped_dt
		_juice_squash_offset = clampf(_juice_squash_offset + _juice_squash_velocity * clamped_dt, -0.22, 0.24)
	else:
		_juice_squash_offset = 0.0
		_juice_squash_velocity = 0.0
	_body_pivot.scale.x *= breath * (1.0 - _juice_squash_offset * 0.44)
	_body_pivot.scale.z *= breath * (1.0 - _juice_squash_offset * 0.44)
	_body_pivot.scale.y *= (1.0 + _juice_squash_offset * 0.88)
	_body_pivot.position.y += maxf(0.0, _juice_squash_offset) * 0.14
	if _foot_contact_shadow != null:
		_foot_contact_shadow.visible = not _predator_captured
		var shadow_s := lerpf(1.0, 0.72, _seat_blend) * (1.0 - maxf(0.0, _juice_squash_offset) * 0.35)
		_foot_contact_shadow.scale = Vector3(shadow_s, shadow_s, 1.0)
	if _comb != null:
		_comb.rotation = _comb_rest_rotation
		var comb_motion := 2.8 if _panic_active else (1.65 if _is_walking else 1.0)
		var comb_energy := 0.022 + clampf(_stress / 100.0, 0.0, 1.0) * 0.030
		_comb.rotation.z += sin(_phase * 3.1 * comb_motion + worker_id) * comb_energy + _peck_comb_offset * 0.35
		_comb.rotation.x += sin(_phase * 2.3 * comb_motion + worker_id * 0.4) * comb_energy * 0.42 + _peck_comb_offset
	if _wattles != null:
		var w_rot := _wattles_rest_rotation
		if not _reduced_motion:
			var w_motion := 2.6 if _panic_active else (1.75 if _is_walking else 1.0)
			var w_energy := 0.026 + clampf(_stress / 100.0, 0.0, 1.0) * 0.032
			w_rot.x += -_peck_comb_offset * 1.15 + sin(_phase * 3.4 * w_motion + worker_id * 0.6) * w_energy
			w_rot.z += (-_head_pivot.rotation.y * 0.09 + cos(_phase * 2.9 * w_motion + worker_id) * w_energy * 0.35)
		_wattles.rotation = w_rot
		_wattles.position = _wattles_anchor_parent - _wattles.transform.basis * _wattles_anchor_local
	if _lower_beak != null:
		var jaw_open := 0.0
		if not _reduced_motion:
			if _short_bark_label != null and _short_bark_label.visible:
				jaw_open = maxf(jaw_open, 0.08 + absf(sin(_phase * 25.0 + float(worker_id))) * 0.30)
			if _social_speaking and _social_attention > 0.04:
				jaw_open = maxf(jaw_open, _social_attention * (0.06 + absf(sin(_phase * 17.5 + float(worker_id) * 1.3)) * 0.24))
			if _is_break_interaction_active() and _break_interaction_kind in [&"coffee", &"water"] and _break_activity_phase == &"sip":
				jaw_open = maxf(jaw_open, 0.12 + absf(sin(_phase * 12.0)) * 0.15)
			if _destination_kind == &"feed_party" and not _is_walking:
				jaw_open = maxf(jaw_open, absf(sin(_phase * 22.0 + float(worker_id))) * 0.26)
			if _panic_active:
				jaw_open = maxf(jaw_open, 0.20 + absf(sin(_phase * 28.0 + float(worker_id))) * 0.24)
			if _lay_feedback_active:
				jaw_open = maxf(jaw_open, 0.14 + absf(sin(_lay_feedback_elapsed * 14.0)) * 0.20)
			if _expression.vocal > 0.001:
				jaw_open = maxf(jaw_open, _expression.vocal * 0.34)
			if _priority_peck_timeline_active:
				jaw_open = maxf(jaw_open, _priority_peck_contact_strength() * 0.16)
		_lower_beak.basis = _lower_beak_rest_basis * Basis(Vector3.RIGHT, jaw_open) if jaw_open > 0.001 else _lower_beak_rest_basis
	if _tail_feather_pivot != null:
		_tail_feather_pivot.rotation = _tail_feather_rest_rotation
		var tail_motion := 2.9 if _panic_active else (1.55 if _is_walking else 1.0)
		var tail_energy := 0.045 + clampf(_stress / 100.0, 0.0, 1.0) * 0.040
		# Avian angular-momentum counterbalance + brisk tail-fan flutter on feather-ruffle
		var peck_counter := -_desk_peck_strength * 0.15 if not _reduced_motion else 0.0
		var walk_wag := sin(_phase * 9.5 + float(worker_id) * 0.55) * 0.13 * _walk_blend if not _reduced_motion else 0.0
		var ruffle_fan := _expression.ruffle if not _reduced_motion else 0.0
		_tail_feather_pivot.rotation.x += sin(_phase * 2.8 * tail_motion + worker_id * 0.52) * tail_energy + peck_counter + ruffle_fan * 0.14
		_tail_feather_pivot.rotation.y += walk_wag + sin(_phase * 42.0) * 0.22 * ruffle_fan
		_tail_feather_pivot.rotation.z += sin(_phase * 3.5 * tail_motion + worker_id) * tail_energy * 0.55 - walk_wag * 0.45

	for accessory_index in _secondary_motion_accessories.size():
		var accessory := _secondary_motion_accessories[accessory_index]
		accessory.rotation = _secondary_motion_accessory_rest_rotations[accessory_index]
		if _secondary_motion_accessory_sways[accessory_index]:
			var sway_speed := 7.5 if _is_walking else 2.0
			accessory.rotation.z += sin(_phase * sway_speed + worker_id) * (0.035 if _is_walking else 0.012)


func _all_children(parent: Node) -> Array[Node]:
	var results: Array[Node] = []
	for child in parent.get_children():
		results.append(child)
		results.append_array(_all_children(child))
	return results


func _feather_material(color: Color) -> StandardMaterial3D:
	return _identity_finish(&"feather", color, 0.88, 0.24)


static func _ensure_plush_sheen_material() -> ShaderMaterial:
	if _plush_sheen_material == null:
		_plush_sheen_material = ShaderMaterial.new()
		_plush_sheen_material.shader = PlushFeatherSheenShader
		_plush_sheen_material.set_shader_parameter("sheen_color", Color(1.0, 0.91, 0.73, 1.0))
		_plush_sheen_material.set_shader_parameter("rim_power", 2.65)
		_plush_sheen_material.set_shader_parameter("rim_strength", 0.165)
		_plush_sheen_material.set_shader_parameter("crown_strength", 0.045)
	return _plush_sheen_material


static func _identity_finish(kind: StringName, color: Color, roughness: float, specular: float) -> StandardMaterial3D:
	var key := "%s:%s" % [kind, color.to_html()]
	if _identity_materials.has(key):
		return _identity_materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.0
	material.vertex_color_use_as_albedo = true
	material.roughness = roughness
	material.metallic_specular = specular
	if kind == &"feather":
		material.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		material.roughness = 0.94
		material.rim_enabled = true
		material.rim = 0.42
		material.rim_tint = 0.46
		material.backlight_enabled = true
		material.backlight = color.lightened(0.26) * Color(0.24, 0.20, 0.16, 1.0)
		material.next_pass = _ensure_plush_sheen_material()
	else:
		material.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
		material.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	_identity_materials[key] = material
	return material
