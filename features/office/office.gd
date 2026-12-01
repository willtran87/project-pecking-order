class_name Office
extends Node3D

const ChickenViewScript := preload("res://features/chickens/chicken_view.gd")
const PredatorEncounterScript := preload("res://features/predator/predator_encounter.gd")
const WorkstationScene := preload("res://assets/models/office_workstation.glb")
const SurfaceFinish := preload("res://features/office/office_surface_finish.gd")
const ManagementCameraControllerScript := preload("res://features/office/management_camera_controller.gd")
const ManagementPresenceScript := preload("res://features/management/management_presence.gd")
const WorkstationFeedbackScript := preload("res://features/office/workstation_feedback.gd")
const OfficeAtmosphereScript := preload("res://features/office/office_atmosphere.gd")
const OfficeStorytellingScript := preload("res://features/office/office_storytelling.gd")
const EnvironmentalSignageScript := preload("res://features/office/environmental_signage.gd")
const ManagementUIThemeScript := preload("res://features/office/management_ui_theme.gd")
const OfficeAudioFeedbackScript := preload("res://features/office/office_audio_feedback.gd")
const OfficeAudioDirectorScript := preload("res://features/office/office_audio_director.gd")
const OfficeActionCatalogScript := preload("res://core/settings/office_action_catalog.gd")
const PlayerPreferencesStoreScript := preload("res://core/settings/player_preferences_store.gd")
const WebPreferencesMirrorScript := preload("res://core/settings/web_preferences_mirror.gd")
const SettingsUIScript := "res://features/office/settings_ui.gd"
const PeckworkRoutingUIScript := preload("res://features/office/peckwork_routing_ui.gd")
const OpeningEggSlotsScript := preload("res://features/office/opening_egg_slots.gd")
const LoopReadability := preload("res://core/experience/loop_readability.gd")
const RoostStaffingUIScript := "res://features/office/roost_staffing_ui.gd"
const PeckingOrderUIScript := preload("res://features/office/pecking_order_ui.gd")
const FlockwatchNavigationScript := preload("res://features/office/flockwatch_navigation.gd")
const FlockwatchDisclosureToggleScript := preload("res://features/office/flockwatch_disclosure_toggle.gd")
const FlockwatchIconBadgeScript := preload("res://features/office/flockwatch_icon_badge.gd")
const EconomicBriefingUIScript := preload("res://features/office/economic_briefing_ui.gd")
const CapitalBlueprintModelScript := preload("res://features/office/capital_blueprint_model.gd")
const CapitalBlueprintUIScript := "res://features/office/capital_blueprint_ui.gd"
const CampusExpansionUIScript := "res://features/office/campus_expansion_ui.gd"
const CampusPortfolioUIScript := "res://features/office/campus_portfolio_ui.gd"
const CampusExpansionVisualScript := preload("res://features/office/campus_expansion_visual.gd")
const CampusPortfolioVisualScript := preload("res://features/office/campus_portfolio_visual.gd")
const CommissioningRevealUIScript := "res://features/office/commissioning_reveal_ui.gd"
const CampusPortfolioRevealUIScript := "res://features/office/campus_portfolio_reveal_ui.gd"
const CharacterDialogueUIScript := preload("res://features/office/character_dialogue_ui.gd")
const HenSocialDirectorScript := preload("res://features/office/hen_social_director.gd")
const HenSocialUIScript := preload("res://features/office/hen_social_ui.gd")
const CharacterDialogueCatalogScript := preload("res://features/office/character_dialogue_catalog.gd")
const FEED_PARTY_STATION_PATH := "res://assets/models/feed_party_station.glb"
const OFFICE_WIDTH := 24.0
const OFFICE_DEPTH := 18.0
const MAIN_AISLE_Z := 7.15
const ACCESS_LANE_OFFSET := -1.95
const CHAIR_OFFSET_Z := -1.03
const DESK_COLUMNS := [-6.0, 0.0, 6.0]
const DESK_ROWS := [-2.8, 3.0]
# Simulation desk indices remain stable, but their physical sockets are ordered
# as a complete center/east pod before the two west-wing expansion perches. This
# lets the opening flock read as one team without migrating worker IDs or saves.
const DESK_SOCKET_ORDER := [Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(0, 0), Vector2i(0, 1)]
# Continuous Coop / Rotisserie Tribute displays all six plots up front, so slots
# unlock in natural row-by-row left-to-right order (Back 1->2->3, Front 4->5->6).
const CONTINUOUS_DESK_SOCKET_ORDER := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]
const FEED_PARTY_STATION_POSITION := Vector3(-9.80, 0.0, 0.0)
const FEED_PARTY_STATION_SCALE := 0.78
const FEED_PARTY_DURATION := 5.0
const FEED_PARTY_ROLL_OFFSET := Vector3(0.0, 0.0, -2.35)
const FEED_PARTY_ROLL_DURATION := 0.82
const FEED_PARTY_WHEEL_TURNS := 3.0
const INITIAL_CAMPAIGN_STAFF := 4
const MAXIMUM_OFFICE_CAPACITY := 6
const WORKSTATION_STRUCTURAL_SHADOW_HOSTS := ["CubicleBack", "CubicleWing_L", "DeskSurface", "DrawerPedestal", "Monitor", "ChairSeat"]
const CORE_OFFICE_STRUCTURAL_SHADOW_HOSTS := [
	"WaterCoolerBase", "WaterJug", "BreakroomKitchenCounter", "BreakroomSofaSeat",
	"Copier", "CopierLid", "ShredBin", "FileCabinet", "ArchiveBox", "PlantPot", "PlantStem", "SafetyExtinguisher",
]
const WEST_LEASE_STRUCTURAL_SHADOW_PREFIXES := [
	"WestLeasePartitionPanel_", "WestLeasePartitionPost_", "WestFlexMailTableTop", "WestFlexSupplyCabinetCarcass",
	"WestFlexFileCartBody", "WestFlexProjectTableTop", "WestFlexPlanningBoardPanel", "WestVisitorBenchSeat", "WestVisitorFileCredenzaBody",
]
const INTAKE_STRUCTURAL_SHADOW_HOSTS := [
	"IntakeCounter", "IntakeTop", "IntakeFrontInset", "EggScaleBase", "CandlingLampStem", "BasketInterior", "PresentationPlinth",
	"BasketFrontSlat", "BasketFrontSlatCreditHost", "BasketBackSlat", "BasketSideSlat", "BasketHandle", "BasketHandlePost",
]
const COLLECTION_STRUCTURAL_SHADOW_PREFIXES := [
	"DeskEggTray_", "EggLiftTube_", "OverheadRowRail_", "FarmerCreditRail", "PresentationDropTube", "EggQualityManifold",
	"EmptyTransitCarrier_", "ShellIntegrityGate", "GradingReceiptPrinterBody", "GradingReceiptPrinterMount", "EggCollectionCartBasket", "EggCollectionCartHandle",
]
const CAREER_DOCKET_SEEDS := [1701, 4703, 7919, 12011, 15013, 18041, 24029]
const PECK_ASSIST_ACTION: StringName = &"peck_assist"
const NEXT_MOMENT_ACTION: StringName = &"next_moment"
const CLUTCH_REWARD_THRESHOLDS := [2, 4, 8]
const CLUTCH_REWARD_LABELS := ["STEADY", "ROLLING", "GOLDEN RUN"]
const PECK_FOCUS_LEAD_PROGRESS := 16.0
const PECK_FOCUS_RESULT_HOLD_MSEC := 2500
const PECK_FOCUS_MISSED_HOLD_MSEC := 2500
const ADAPTIVE_ROUTE_MISS_THRESHOLD := 2
const ADAPTIVE_ROUTE_RECOVERY_HOLD_MSEC := 9000
const PREDATOR_DEBUG_ARGUMENT := "--enable-predator-debug"
const FIRST_CLUTCH_VERSION := 2
const FIRST_CLUTCH_COMPLETION_HOLD_SECONDS := 5.5
const STATUS_TOAST_HOLD_MSEC := 5500
const STATUS_HISTORY_LIMIT := 18
const DISPATCH_INTAKE_SOURCE := Vector3(9.45, 1.46, 5.05)
const CHECKPOINT_ERROR_LIMIT := 240
const WEB_DIAGNOSTIC_PAYLOAD_LIMIT_BYTES := 64 * 1024
const CAMPUS_PRESENTATION_REFRESH_MSEC := 500
const LIVE_HUD_HEIGHT := 92.0
const FIRST_CLUTCH_HUD_HEIGHT := 64.0
const LIVE_ROUTING_TOP := 100.0
const FIRST_CLUTCH_ROUTING_TOP := 72.0
const FIRST_HEN_WORKER_ID := 0
const CAPACITY_COMMISSIONING_HOLD_SECONDS := 0.72
const CAPACITY_COMMISSIONING_REVEAL_SECONDS := 0.34
const CAPACITY_COMMISSIONING_SETTLE_SECONDS := 0.28
const LOW_DIRECTIONAL_SHADOW_ATLAS_SIZE := 1024
const BALANCED_DIRECTIONAL_SHADOW_ATLAS_SIZE := 2048
const HIGH_DIRECTIONAL_SHADOW_ATLAS_SIZE := 4096
const LOW_WORKER_PRESENTATION_RATE_HZ := 20.0
const BALANCED_WORKER_PRESENTATION_RATE_HZ := 30.0
const HIGH_WORKER_PRESENTATION_RATE_HZ := 0.0
const EGG_FLECK_POOL_SIZE := 30
const EGG_FLECK_DURATION_SECONDS := 0.52
const FUND_CREDIT_CHIP_POOL_SIZE := 8
const FUND_CREDIT_CHIP_RISE_SECONDS := 0.16
const FUND_CREDIT_CHIP_TRAVEL_SECONDS := 0.54
const FUND_CREDIT_CHIP_MERGE_SECONDS := 0.12
const FUND_CREDIT_CHIP_SIZE := Vector2(224.0, 36.0)
const AUXILIARY_SETTLEMENT_CHIP_POOL_SIZE := 6
const AUXILIARY_SETTLEMENT_CHIP_RISE_SECONDS := 0.18
const AUXILIARY_SETTLEMENT_CHIP_TRAVEL_SECONDS := 0.62
const AUXILIARY_SETTLEMENT_CHIP_MERGE_SECONDS := 0.12
const AUXILIARY_SETTLEMENT_CHIP_SIZE := Vector2(224.0, 38.0)
const SETTLEMENT_FEEDBACK_EDGE_MARGIN := 18.0
const SETTLEMENT_FEEDBACK_SURFACE_GAP := 12.0
const SETTLEMENT_FEEDBACK_STACK_TOP_OFFSET := 141.0
const SETTLEMENT_FEEDBACK_STACK_BOTTOM_OFFSET := 18.0
const SETTLEMENT_FEEDBACK_MAX_DEFER_SECONDS := 9.0
const SETTLEMENT_ROUTE_HANDOFF_TIMEOUT_SECONDS := 2.4
const SETTLEMENT_DESTINATION_ACK_POOL_SIZE := 3
const SETTLEMENT_DESTINATION_ACK_IN_SECONDS := 0.16
const SETTLEMENT_DESTINATION_ACK_HOLD_SECONDS := 0.22
const SETTLEMENT_DESTINATION_ACK_OUT_SECONDS := 0.24
const SETTLEMENT_DESTINATION_ACK_MARGIN := 5.0
const FUND_DEBIT_CHIP_POOL_SIZE := 3
const FUND_DEBIT_CHIP_SIZE := Vector2(112.0, 32.0)
const FUND_DEBIT_LIFT_SECONDS := 0.14
const FUND_DEBIT_TRAVEL_SECONDS := 0.28
const FUND_DEBIT_HOLD_SECONDS := 0.12
const FUND_DEBIT_FADE_SECONDS := 0.18
const FIRST_CLUTCH_REINVESTMENT_KIND: StringName = &"first_clutch_reinvestment"
const SHIFT_END_FALLBACK_MINUTE := 24 * 60
const CORE_OVERVIEW_TARGET := Vector3(2.00, 0.65, -0.65)
# A slightly steeper management view exposes desk surfaces and seated bodies
# behind the fixed partitions. Home and inspection share this one orientation.
const CORE_OVERVIEW_POSITION := Vector3(19.30, 23.50, 20.85)
const CORE_OVERVIEW_SIZE := 19.0
# Frames Mabel with her neighbouring desks so the opening reads as a team.
const FIRST_HEN_FOCUS_SIZE := 7.8
const INSPECTED_CUBICLE_TRANSPARENCY := 0.58
const OFFICE_FILL_LIGHT_ENERGY := 0.24
# Camera bounds are presentation-only. The shell and every mature desk socket
# still exist, while capacity progressively reveals the west wing and its room.
const OPENING_OFFICE_CAMERA_BOUNDS := Rect2(Vector2(-7.5, -8.0), Vector2(19.0, 14.7))
const FIFTH_PERCH_CAMERA_BOUNDS := Rect2(Vector2(-8.4, -8.0), Vector2(19.9, 14.7))
const FIFTH_PERCH_OVERVIEW_SIZE := 20.75
const FULL_OFFICE_OVERVIEW_SIZE := 23.5
# The base frame is deliberately only the occupied bureau. Expansion visuals
# merge their own discovered/commissioned footprints into this rectangle later;
# an unopened parcel must never make a fresh file look like a mature campus.
const BASE_CAMPUS_BOUNDS := Rect2(Vector2(-12.0, -9.0), Vector2(24.0, 18.0))
const CAMPUS_PRESENTATION_MARGIN_RATIO := 1.10
const FLOCKWATCH_DRAWER_SAFE_RIGHT := 438.0
const EXPANDED_OVERVIEW_TARGET := Vector3(7.72, 0.65, 15.10)
const PACKING_ANNEX_FOCUS := Vector3(15.20, 0.90, -6.00)
const RECORDS_ANNEX_FOCUS := Vector3(15.20, 0.90, 0.00)
const FARM_MUTUAL_SERVICE_COOP_FOCUS := Vector3(15.20, 1.05, 6.00)
const FARM_MUTUAL_NEGOTIATION_ROOM_FOCUS := Vector3(15.20, 1.10, 12.00)
const FARM_MUTUAL_BOARD_FOCUS := Vector3(-11.46, 2.08, 0.00)
const WELLNESS_NEST_FOCUS := Vector3(15.20, 1.05, 18.00)
const TRAINING_ROOST_FOCUS := Vector3(15.20, 1.05, 24.00)
const CARE_CAMPUS_FOCUS := Vector3(15.20, 1.05, 21.00)
const FARMER_RELATIONS_GALLERY_FOCUS := Vector3(7.30, 1.50, 24.00)
const ROOSTER_OPERATIONS_OFFICE_FOCUS := Vector3(15.20, 1.05, 30.00)
const IT_COOP_FOCUS := Vector3(15.20, 1.05, 36.00)
const OPERATIONS_CAMPUS_FOCUS := Vector3(15.20, 1.05, 33.00)
const FLOCK_RELATIONS_OFFICE_FOCUS := Vector3(7.30, 1.05, 36.00)
const FLOCK_PROVISIONS_COOP_FOCUS := Vector3(7.30, 1.50, 30.00)
const GOVERNANCE_CAMPUS_FOCUS := Vector3(11.25, 1.05, 30.00)
const FARMGATE_DISPATCH_DEPOT_FOCUS := Vector3(23.05, 1.25, -3.00)
const NORTH_MEADOW_FOCUS := Vector3(25.05, 1.15, 9.00)
const CAMPUS_PORTFOLIO_FOCUS := Vector3(25.05, 1.30, 27.00)
const ORCHARD_ROW_FOCUS := Vector3(25.05, 1.20, 21.00)
const CREEKSIDE_YARD_FOCUS := Vector3(25.05, 1.20, 33.00)
const CAMPUS_ROUTING_POD_ID: StringName = &"egg_routing_pod"
const CAMPUS_COMMUTE_SPINE_X := 11.25
const CAMPUS_COMMUTE_SPINE_ENTRY_Z := 8.70
const CAMPUS_COMMUTE_NORTH_BYPASS_Z := 39.65
const CAMPUS_COMMUTE_EAST_BYPASS_X := 32.15
const CAMPUS_COMMUTE_ORCHARD_ROUTE_Z := 16.40
const CAMPUS_COMMUTE_CREEKSIDE_ROUTE_Z := 28.40
const DIRECTIVE_ORDER_FIT_RULES := {
	&"record_harvest": {
		"supports": [&"eggs", &"quota_met", &"overdue_files"],
		"risks": [&"crack_rate_basis_points", &"welfare"],
		"long_term": "MORE EGGS + FEWER WAITING FILES",
	},
	&"shell_assurance": {
		"supports": [&"crack_rate_basis_points", &"rework", &"compliance"],
		"risks": [&"eggs", &"quota_met", &"overdue_files"],
		"long_term": "FEWER CRACKS + BETTER COMPLIANCE",
	},
	&"sustainable_flock": {
		"supports": [&"welfare"],
		"risks": [&"eggs", &"quota_met", &"overdue_files"],
		"long_term": "CALMER HENS + FASTER RECOVERY",
	},
}


class EggFleckVisual extends RefCounted:
	var node: MeshInstance3D
	var active := false
	var origin := Vector3.ZERO
	var destination := Vector3.ZERO
	var start_scale := Vector3.ONE
	var elapsed := 0.0


class FundCreditChipVisual extends RefCounted:
	var panel: PanelContainer
	var label: Label
	var pool_index := -1
	var active := false
	var start_position := Vector2.ZERO
	var rise_position := Vector2.ZERO
	var target_position := Vector2.ZERO
	var value_cents := 0
	var quality: StringName = &"sound"
	var quality_counts: Dictionary = {}
	var egg_count := 0
	var elapsed := 0.0
	var capture_staged := false
	var desired_source_center := Vector2.ZERO
	var safe_source_center := Vector2.ZERO
	var placement_clamped := false
	var deferred := false
	var deferred_elapsed := 0.0
	var deferred_reason: StringName = &""
	var released_after_defer := false
	var release_serial := 0


class AuxiliarySettlementChipVisual extends RefCounted:
	var panel: PanelContainer
	var label: Label
	var pool_index := -1
	var active := false
	var kind: StringName = &"stock"
	var start_position := Vector2.ZERO
	var rise_position := Vector2.ZERO
	var target_position := Vector2.ZERO
	var value_cents := 0
	var item_count := 0
	var charges_after := 0
	var quality: StringName = &"sound"
	var quality_counts: Dictionary = {}
	var elapsed := 0.0
	var capture_staged := false
	var desired_source_center := Vector2.ZERO
	var safe_source_center := Vector2.ZERO
	var placement_clamped := false
	var deferred := false
	var deferred_elapsed := 0.0
	var deferred_reason: StringName = &""
	var released_after_defer := false
	var release_serial := 0


class SettlementDestinationAckVisual extends RefCounted:
	var panel: Panel
	var glyph: Label
	var pool_index := -1
	var kind: StringName = &""
	var active := false
	var serial := 0
	var merge_count := 0
	var item_count := 0
	var value_cents := 0
	var charges_after := 0
	var release_serial := 0
	var target_id: StringName = &""
	var target_name := ""
	var target_rect := Rect2()
	var accessible_text := ""
	var capture_staged := false
	var tween: Tween


class FundDebitChipVisual extends RefCounted:
	var panel: PanelContainer
	var label: Label
	var pool_index := -1
	var active := false
	var serial := 0
	var merge_count := 0
	var cost_cents := 0
	var transaction_kind: StringName = &""
	var target_id: StringName = &""
	var target_name := ""
	var source_center := Vector2.ZERO
	var target_center := Vector2.ZERO
	var capture_staged := false
	var accessible_text := ""
	var tween: Tween


var _simulation := DepartmentSimulation.new(1701, INITIAL_CAMPAIGN_STAFF)
var _clock := SimulationClock.new()
var _worker_views: Dictionary[int, ChickenView] = {}
var _departing_worker_views: Dictionary[int, ChickenView] = {}
var _intent_focus_worker_id := -1
var _predator_removed_worker_ids: Dictionary[int, bool] = {}
var _predator_encounter: PredatorEncounter
var _desk_positions: Array[Vector3] = []
var _workers_node: Node3D
var _workstations_by_index: Dictionary[int, Node3D] = {}
var _capacity_markers_by_index: Dictionary[int, Node3D] = {}
var _workstation_nameplates: Dictionary[int, Label3D] = {}
var _displayed_office_capacity := -1
var _capacity_commissioning_root: Node3D
var _capacity_commissioning_tween: Tween
var _capacity_stage_tween: Tween
var _capacity_commissioning_state: Dictionary = {
	"active": false,
	"phase": &"idle",
	"capacity": 0,
	"perch_index": -1,
	"cost_cents": 0,
	"added_daily_operating_cents": 0,
	"reduced_motion": false,
}
var _workstation_nameplate_fingerprint := -1
var _campus_bounds_fingerprint := -1
var _capacity_marker_context_revealed := false
var _office_physical_presentation: Node3D
var _core_office_presentation: Node3D
var _west_lease_partition: Node3D
var _west_second_perch_flex_furnishings: Node3D
var _dormant_west_presentation: Node3D
var _west_perch_04_presentation: Node3D
var _west_perch_05_presentation: Node3D
var _archive_presentation: Node3D
var _intake_presentation: Node3D
var _egg_layer: Node3D
var _egg_fleck_pool: Array[EggFleckVisual] = []
var _active_egg_flecks: Array[EggFleckVisual] = []
var _fund_credit_chip_pool: Array[FundCreditChipVisual] = []
var _active_fund_credit_chips: Array[FundCreditChipVisual] = []
var _fund_credit_batch_serial := 0
var _auxiliary_settlement_chip_pool: Array[AuxiliarySettlementChipVisual] = []
var _active_auxiliary_settlement_chips: Array[AuxiliarySettlementChipVisual] = []
var _auxiliary_settlement_batch_serial := 0
var _stock_chip_style: StyleBoxFlat
var _refund_chip_style: StyleBoxFlat
var _last_settlement_feedback_placement: Dictionary = {}
var _settlement_feedback_deferred_total := 0
var _settlement_feedback_released_total := 0
var _settlement_feedback_suppressed_total := 0
var _settlement_feedback_last_suppressed: Array[Dictionary] = []
var _settlement_feedback_release_serial := 0
var _settlement_feedback_release_cue_count := 0
var _settlement_feedback_last_release: Dictionary = {}
var _settlement_feedback_route_handoff_serial := 0
var _settlement_feedback_route_handoff: Dictionary = {}
var _settlement_feedback_last_route_handoff: Dictionary = {}
var _settlement_destination_ack_pool: Array[SettlementDestinationAckVisual] = []
var _settlement_destination_ack_by_kind: Dictionary[StringName, SettlementDestinationAckVisual] = {}
var _settlement_destination_ack_styles: Dictionary[StringName, StyleBoxFlat] = {}
var _settlement_destination_ack_serial := 0
var _settlement_destination_ack_total := 0
var _settlement_destination_ack_merged_total := 0
var _settlement_destination_ack_last_by_kind: Dictionary = {}
var _fund_debit_chip_pool: Array[FundDebitChipVisual] = []
var _fund_debit_serial := 0
var _fund_debit_started_total := 0
var _fund_debit_merged_total := 0
var _fund_debit_recycled_total := 0
var _fund_debit_last_receipt: Dictionary = {}
var _feed_party_station: Node3D
var _feed_party_tween: Tween
var _feed_party_wheels: Array[Node3D] = []
var _feed_party_active: bool = false
var _feed_party_previous_speed: int = 1
var _feed_party_release_scheduled: bool = false
var _feed_party_arrivals: Dictionary[int, bool] = {}
var _feed_party_returns: Dictionary[int, bool] = {}
var _feed_party_expected_attendees: Dictionary[int, bool] = {}
var _breakroom_life_elapsed := 0.0
var _breakroom_cooler_bubbles: Array[Node3D] = []
var _breakroom_coffee_steam: Array[Node3D] = []
var _breakroom_plant_leaves: Array[Node3D] = []
var _breakroom_plant_leaf_rest_rotations: Array[Vector3] = []
var _breakroom_pinned_notes: Array[Node3D] = []
var _breakroom_lounge_pouf: Node3D
var _breakroom_lounge_pouf_rest_y := 0.14
var _breakroom_magazine: Node3D
var _breakroom_magazine_pages: Node3D
var _campus_worker_assignments: Dictionary[int, StringName] = {}
var _campus_worker_pads: Dictionary[int, StringName] = {}
var _material_cache: Dictionary[String, StandardMaterial3D] = {}
var _environment: Environment
var _office_sun: DirectionalLight3D
var _bounce_light: DirectionalLight3D
var _office_fill_lights: Array[OmniLight3D] = []
var _directional_shadow_atlas_size := BALANCED_DIRECTIONAL_SHADOW_ATLAS_SIZE
var _worker_presentation_rate_hz := BALANCED_WORKER_PRESENTATION_RATE_HZ
var _management_camera: Camera3D
var _camera_controller: ManagementCameraController
var _management_presence: ManagementPresence
var _workstation_feedback: WorkstationFeedback
var _office_atmosphere: OfficeAtmosphere
var _office_storytelling: OfficeStorytelling
var _audio_feedback: OfficeAudioFeedback
var _audio_director: OfficeAudioDirector
var _routing_ui: PeckworkRoutingUI
var _routing_assignment_undo: Dictionary = {}
var _adaptive_route_miss_streak := 0
var _adaptive_route_last_miss_at_msec := 0
var _adaptive_route_recovery: Dictionary = {}
var _dispatch_lane: StringName = &""
var _dispatch_candidates: Array[Dictionary] = []
var _dispatch_file_preview: Dictionary = {}
var _dispatch_recommended_worker_id := -1
var _dispatch_momentum_chain := 0
var _dispatch_last_day := -1
var _dispatch_last_receipt: Dictionary = {}
var _last_cause_replay: Dictionary = {}
var _cause_replay_serial := 0
var _dispatch_reward_label := ""
var _last_team_lift_authority_key := ""
var _last_team_lift_presentation: Dictionary = {}
var _last_routing_mastery_authority_key := ""
var _last_routing_mastery_presentation: Dictionary = {}
var _routing_mastery_presentation_serial := 0
var _routing_return_cue: Dictionary = {}
var _routing_return_cue_serial := 0
var _last_routing_return_cue_dismissal: Dictionary = {}
var _staffing_ui: Variant
var _defer_management_ui := OS.has_feature("web")
var _pecking_order_ui
var _flockwatch_navigation: FlockwatchNavigation
var _economic_briefing_ui
var _capital_blueprint_ui: Control
var _campus_portfolio_ui: Control
var _campus_expansion_ui: Control
var _commissioning_reveal_ui: Control
var _campus_portfolio_reveal_ui: Control
var _capital_blueprint_restore_review := false
var _capital_blueprint_restore_flockwatch := false
var _campus_expansion_restore_portfolio := false
var _capital_modal_previous_speed := 0
var _capital_modal_holds_speed := false
var _pending_campus_portfolio_reveals: Array[Dictionary] = []
var _last_reviewed_day: int = 1
var _web_mobile_action_callback
var _web_focus_pause_callback
var _web_diagnostic_request_callback
var _web_accessibility_request_callback
var _defer_capital_planning := OS.has_feature("web")
var _preferences_store = PlayerPreferencesStoreScript.new()
var _web_preferences_mirror: WebPreferencesMirrorScript = WebPreferencesMirrorScript.new()
var _web_preferences_mirror_status := "not_applicable"
var _player_preferences: Dictionary = {}
var _last_workday_report: Dictionary = {}
var _eggs_in_flight_by_worker: Dictionary[int, int] = {}
# Physical eggs can overlap at high simulation speed. Preserve every completion
# in FIFO order so the basket callback settles the exact assisted claim that
# authored that egg instead of guessing from the worker's newer active file.
var _collection_claim_ids_by_worker: Dictionary[int, Array] = {}
var _collection_cash_by_claim_id: Dictionary[int, int] = {}
var _collection_stocked_by_claim_id: Dictionary[int, bool] = {}
var _egg_journey_receipts: Array[Dictionary] = []
var _egg_journey_receipt_serial := 0

var _day_label: Label
var _time_label: Label
var _revenue_label: Label
var _today_workload_label: Label
var _today_clutch_label: Label
var _today_flock_label: Label
var _today_ledger_label: Label
var _today_glance_grid: GridContainer
var _today_workload_glance: Label
var _today_clutch_glance: Label
var _today_flock_glance: Label
var _today_cash_glance: Label
var _break_even_tracker_day := -1
var _break_even_previous_margin_cents := 0
var _break_even_tracker_seeded := false
var _break_even_cleared_day := -1
var _today_precedent_label: Label
var _flock_labor_label: Label
var _flock_labor_glance_grid: GridContainer
var _flock_compact_glance: Label
var _work_to_rule_glance: Label
var _records_archive_label: Label
var _overtime_button: Button
var _ticker_label: Label
var _suppress_announcement_toast := false
var _ticker_panel: PanelContainer
var _ticker_last_text := ""
var _ticker_last_accessible_text := ""
var _ticker_last_publish_msec := -1
var _ticker_visible_copy := ""
var _ticker_visible_accessible_text := ""
var _ticker_hide_at_msec: int = 0
var _ticker_shown_at_msec: int = 0
var _status_history: Array[String] = []
var _status_history_label: Label
var _status_history_toggle: Button
var _status_history_expanded := false
var _flockwatch_panel: PanelContainer
var _flockwatch_toggle: Button
var _settings_button: Button
var _settings_ui: Variant
var _settings_previous_speed: int = 0
var _settings_holds_speed: bool = false
var _settings_prior_focus_owner: Control
var _focus_pause_active: bool = false
var _focus_pause_previous_speed: int = 0
var _character_dialogue_previous_speed: int = -1
var _flockwatch_open: bool = false
var _flockwatch_prior_focus_owner: Control
var _speed_control: HBoxContainer
var _speed_buttons: Array[Button] = []
var _next_moment_button: Button
var _next_moment_active := false
var _next_moment_previous_speed := 1
var _next_moment_stop_reason := ""
var _priority_peck_focus_worker_id := -1
var _priority_peck_result_hold_until_msec := 0
var _priority_peck_result_hold_worker_id := -1
var _priority_peck_result_hold_claim_id := -1
var _priority_peck_result_hold_kind: StringName = &""
var _priority_peck_focus_disarmed_worker_id := -1
var _priority_peck_result_audio_pending: Dictionary[int, Dictionary] = {}
var _priority_peck_opportunity_audio_key := ""
var _priority_peck_opportunity_audio_state: StringName = &""
var _last_work_progress_action: Dictionary = {}
var _work_progress_context_suppressed_worker_id := -1
var _ui_root: Control
var _show_other_playbook_actions := false
var _character_dialogue_ui: CharacterDialogueUIScript
var _hen_social := HenSocialDirectorScript.new()
var _hen_social_ui: HenSocialUI
var _flock_ties_ui: FlockTiesUI
var _hen_social_workers: Array = []
var _character_dialogue_previous_snapshot: Dictionary = {}
var _top_hud_panel: PanelContainer
var _shift_objective_row: HBoxContainer
var _compact_live_hud_applied := false
var _compact_physical_hud := false
var _hud_measure_elapsed := 0.5
var _hud_canvas_ratio := 1.0
var _hud_layout_key := ""
var _hud_top_bar: HBoxContainer
var _hud_controls_row: HBoxContainer
var _compact_speed_menu: MenuButton
var _shift_clock_status_host: HBoxContainer
var _shift_clock_status_icon: FlockwatchIconBadge
var _fund_status_host: HBoxContainer
var _fund_status_icon: FlockwatchIconBadge
var _shift_goal_status_host: HBoxContainer
var _shift_goal_status_icon: FlockwatchIconBadge
var _shift_egg_goal_label: Label
var _quota_progress: ProgressBar
var _quota_progress_label: Label
var _opening_egg_slots: Control
var _opening_header_goal: HBoxContainer
var _opening_header_slots: Control
var _opening_header_label: Label
var _live_title_label: Label
var _upgrade_demonstration: Dictionary = {}
var _payoff_quiet_until_msec: int = 0
var _quality_streak_label: Label
var _clutch_carton_host: HBoxContainer
var _clutch_carton_icons: Array[FlockwatchIconBadge] = []
var _directive_badge_host: HBoxContainer
var _directive_badge_icon: FlockwatchIconBadge
var _directive_badge: Label
var _core_loop_host: HBoxContainer
var _core_loop_icons: Array[FlockwatchIconBadge] = []
var _reward_loop_host: HBoxContainer
var _reward_loop_icons: Dictionary[StringName, FlockwatchIconBadge] = {}
var _active_playbook_button: MenuButton
var _active_playbook_menu_map: Dictionary[int, Dictionary] = {}
var _active_playbook_menu_state: Array = []
var _active_playbook_menu_build_count := 0
var _active_playbook_focused_worker_id := -1
var _rival_pulse_label: Label
var _guidance_action_button: Button
var _guidance_icon: FlockwatchIconBadge
var _guidance_label: Label
var _consequence_icon_host: HBoxContainer
var _consequence_icons: Array[FlockwatchIconBadge] = []
var _guidance_action_chevron: Label
var _guidance_action_id: StringName = &""
var _explain_strip: PanelContainer
var _explain_chip_labels: Array[Label] = []
var _explain_mode_active := false
var _explain_previous_speed := 0
var _last_shift_rhythm_stage: StringName = &""
var _decision_before_snapshot: Dictionary = {}
var _latest_action_outcome_receipt: Dictionary = {}
var _active_action_outcome_panels: Array[Control] = []
var _latest_notification_handoff: Dictionary = {}
var _feed_button: Button
var _upgrade_buttons: Dictionary[StringName, Button] = {}
var _upgrade_disclosure_toggle
var _shift_help_disclosure_toggle
var _had_actionable_upgrade := false
var _day_review_panel: PanelContainer
var _day_review_scrim: ColorRect
var _held_confirmation_scrim: ColorRect
var _context_hover_copy := ""
var _context_hover_previous := ""
var _last_optional_floor_beat_msec := -8000
var _decision_host: Control
var _decision_panel: PanelContainer
var _decision_eyebrow: Label
var _decision_title: Label
var _decision_body: Label
var _decision_petition_glance: GridContainer
var _decision_petition_tiles: Array[PanelContainer] = []
var _decision_petition_values: Array[Label] = []
var _decision_petition_captions: Array[Label] = []
var _decision_petition_semantics: Label
var _decision_order_heading: Label
var _decision_order_glance: GridContainer
var _decision_order_tiles: Array[PanelContainer] = []
var _decision_order_values: Array[Label] = []
var _decision_order_captions: Array[Label] = []
var _decision_options: GridContainer
var _decision_preview: Label
var _decision_confirm_button: Button
var _decision_stay_paused_button: Button
var _decision_option_buttons: Array[Button] = []
var _active_decision: Dictionary = {}
var _selected_decision_option: StringName = &""
var _decision_previous_speed := 1
var _resume_after_decision := true
var _decision_restore_farmer_review := false
var _flockwatch_restore_farmer_review := false
var _authoritative_revenue_cents := 0
var _displayed_revenue_cents := -1
var _pending_collection_cents := 0
var _fund_visual_target_cents := -1
var _fund_counter_active := false
var _fund_counter_start_cents := 0
var _fund_counter_duration := 0.0
var _fund_counter_elapsed := 0.0
var _animation_speed_multiplier := 1.0
var _pending_web_diagnostic_snapshot: Dictionary = {}
var _web_diagnostic_dirty := false
var _pending_simulation_presentation_snapshot: Dictionary = {}
var _presentation_update_count := 0
var _snapshot_presentation_usec := 0
var _snapshot_presentation_timing: Dictionary = {}
var _last_presented_tick_revision := 0
var _campus_presentation_fingerprint := 0
var _staffing_presentation_fingerprint := 0
var _next_campus_presentation_refresh_msec := 0
var _boot_started_msec := 0
var _boot_timing: Dictionary = {}
var _web_bridge: OfficeWebBridge = OfficeWebBridge.new(self)
var _environment_builder: OfficeEnvironmentBuilder = OfficeEnvironmentBuilder.new(self)
var _decision_presenter: OfficeDecisionPresenter = OfficeDecisionPresenter.new(self)
var _guidance_presenter: OfficeGuidancePresenter = OfficeGuidancePresenter.new(self)
var _status_toast_presenter: OfficeStatusToastPresenter = OfficeStatusToastPresenter.new(self)
var _settlement_feedback: OfficeSettlementFeedback = OfficeSettlementFeedback.new(self)
var _capacity_presenter: OfficeCapacityPresenter = OfficeCapacityPresenter.new(self)
var _clock_controls: OfficeClockControlsPresenter = OfficeClockControlsPresenter.new(self)
var _dialogue_coordinator: OfficeDialogueCoordinator = OfficeDialogueCoordinator.new(self)


func _ready() -> void:
	_boot_started_msec = Time.get_ticks_msec()
	_boot_mark(&"entry")
	name = "CorporateClaimsDivision"
	_install_web_checkpoint_bridge()
	_ensure_peck_assist_input_action()
	_ensure_explain_input_action()
	_ensure_manager_power_input_action()
	_load_player_preferences()
	_boot_mark(&"preferences")
	_build_environment()
	_boot_mark(&"environment")
	if DisplayServer.get_name() != "headless":
		_simulation.enable_continuous_economy()
	_build_office()
	_boot_mark(&"office")
	_predator_encounter = PredatorEncounterScript.new() as PredatorEncounter
	_predator_encounter.victim_carried_away.connect(_on_predator_victim_carried_away)
	_predator_encounter.victim_captured.connect(_on_predator_victim_captured)
	add_child(_predator_encounter)
	_office_storytelling = OfficeStorytellingScript.new() as OfficeStorytelling
	_office_storytelling.set_lazy_hidden_optional_visuals(OS.has_feature("web"))
	var shared_snapshot := _simulation.snapshot()
	_office_storytelling.set_office_physical_presentation(
		MAXIMUM_OFFICE_CAPACITY if _simulation.continuous_economy_mode else _office_capacity_from_snapshot(shared_snapshot.duplicate(true)),
		_capacity_marker_context_revealed,
	)
	_office_storytelling.configure(
		_desk_positions if _simulation.continuous_economy_mode else _active_desk_positions(_office_capacity_from_snapshot(shared_snapshot)),
		Vector3(9.55, 0.0, 5.35),
		Vector3(9.4, 0.0, -6.85),
	)
	_office_storytelling.egg_graded.connect(_on_egg_graded)
	_office_storytelling.egg_reached_presentation_detailed.connect(_on_egg_reached_presentation)
	_office_storytelling.optional_visuals_finished.connect(_on_optional_storytelling_finished)
	add_child(_office_storytelling)
	_apply_opening_story_shadow_budget()
	var animated_decor: Array[Node3D] = []
	animated_decor.append_array(_breakroom_cooler_bubbles)
	animated_decor.append_array(_breakroom_coffee_steam)
	animated_decor.append_array(_breakroom_plant_leaves)
	animated_decor.append_array(_breakroom_pinned_notes)
	for prop_name in ["OfficeClockHourHand", "OfficeClockMinuteHand", "CopierLid", "PlantLeaf"]:
		for prop_node in _core_office_presentation.find_children(prop_name, "Node3D", true, false): animated_decor.append(prop_node as Node3D)
	for moving_prop in [_breakroom_lounge_pouf, _breakroom_magazine, _breakroom_magazine_pages, _west_lease_partition]:
		if moving_prop != null:
			animated_decor.append(moving_prop)
	set_meta("static_office_batch", StaticOfficeBatch.build(_core_office_presentation, animated_decor))
	_boot_mark(&"storytelling")
	_office_atmosphere = OfficeAtmosphereScript.new() as OfficeAtmosphere
	add_child(_office_atmosphere)
	EnvironmentalSignageScript.set_camera_detail(
		self, false, Vector3(INF, INF, INF), EnvironmentalSignageScript.FOCUSED_DETAIL_RADIUS, false
	)
	_audio_feedback = OfficeAudioFeedbackScript.new()
	add_child(_audio_feedback)
	_audio_director = OfficeAudioDirectorScript.new()
	add_child(_audio_director)
	_boot_mark(&"audio")
	_build_ui()
	_build_fund_credit_chip_pool()
	_build_auxiliary_settlement_chip_pool()
	_build_settlement_destination_ack_pool()
	_build_fund_debit_chip_pool()
	_boot_mark(&"ui")
	_apply_player_preferences()

	add_child(_clock)
	if OS.has_feature("web"):
		_simulation.cost_probe.enabled = bool(JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('profile_costs') === '1'"))
	_clock.initialize(_simulation)
	_clock.speed_changed.connect(_on_speed_changed)
	_clock.tick_batch_completed.connect(_on_clock_tick_batch_completed)
	_simulation.snapshot_changed.connect(_on_snapshot_changed)
	_simulation.egg_laid_detailed.connect(_on_egg_laid)
	_simulation.announcement_posted.connect(_on_announcement_posted)
	_simulation.pair_reward_earned.connect(_on_pair_reward_earned)
	_simulation.feed_party_funded.connect(_on_feed_party_funded)
	_simulation.workday_completed.connect(_on_workday_completed)
	_simulation.market_contract_settled.connect(_on_market_contract_settled_dialogue)
	_simulation.upgrade_purchased.connect(_on_upgrade_purchased)
	_simulation.decision_requested.connect(_on_decision_requested)
	_simulation.decision_resolved.connect(_on_decision_resolved)
	_simulation.peck_assist_missed.connect(_on_peck_assist_missed)
	_simulation.routing_momentum_broken.connect(_on_routing_momentum_broken)
	_simulation.routing_momentum_recovered.connect(_on_routing_momentum_recovered)

	_clock.set_speed(0)
	_initialize_management_surfaces(_simulation.snapshot())
	_boot_mark(&"management_surfaces")
	_on_snapshot_changed(_simulation.snapshot())
	_boot_mark(&"first_snapshot")
	if DisplayServer.get_name() != "headless":
		var toys := find_child("OfficeFloorToys", true, false)
		if toys != null:
			toys.call("boot_continuous_economy", true)
	elif not _simulation.continuous_economy_mode and not _simulation.pending_decision.is_empty():
		_on_announcement_posted("MORNING BRIEFING: choose the policy that will govern today's clutch.")
		_simulation.announce_pending_decision()
	_boot_mark(&"first_interactive")
	_boot_mark(&"ready")


func _boot_mark(label: StringName) -> void:
	if _boot_started_msec <= 0:
		return
	_boot_timing[String(label)] = maxi(0, Time.get_ticks_msec() - _boot_started_msec)


# --- OfficeWebBridge delegators: implementation lives in office_web_bridge.gd ---
func _load_web_player_preferences() -> Dictionary:
	return _web_bridge._load_web_player_preferences()


func _save_web_player_preferences() -> bool:
	return _web_bridge._save_web_player_preferences()


func _install_web_checkpoint_bridge() -> void:
	_web_bridge._install_web_checkpoint_bridge()


func _on_web_diagnostic_requested(arguments: Array) -> void:
	_web_bridge._on_web_diagnostic_requested(arguments)


func _on_web_mobile_action_requested(arguments: Array) -> void:
	_web_bridge._on_web_mobile_action_requested(arguments)


func office_physical_presentation_snapshot() -> Dictionary:
	return _web_bridge.office_physical_presentation_snapshot()


func capacity_commissioning_snapshot() -> Dictionary:
	return _web_bridge.capacity_commissioning_snapshot()


func _pending_decision_diagnostic_state() -> Dictionary:
	return _decision_presenter._pending_decision_diagnostic_state()


func _build_decision_modal() -> void:
	_decision_presenter._build_decision_modal()


func _set_decision_petition_glance_visible(visible: bool) -> void:
	_decision_presenter._set_decision_petition_glance_visible(visible)


func _decision_petition_glance_column_count(panel_width: float) -> int:
	return _decision_presenter._decision_petition_glance_column_count(panel_width)


func _decision_petition_option_column_count(panel_width: float) -> int:
	return _decision_presenter._decision_petition_option_column_count(panel_width)


func _decision_option_column_count(
	kind: StringName,
	decision_category: StringName,
	option_count: int,
	panel_width: float,
) -> int:
	return _decision_presenter._decision_option_column_count(kind, decision_category, option_count, panel_width)


func _configure_decision_petition_glance(decision: Dictionary) -> void:
	_decision_presenter._configure_decision_petition_glance(decision)


func _set_decision_order_glance_visible(visible: bool) -> void:
	_decision_presenter._set_decision_order_glance_visible(visible)


func _configure_decision_order_glance() -> void:
	_decision_presenter._configure_decision_order_glance()


func _apply_decision_order_fit_visuals(order_fit: Dictionary) -> void:
	_decision_presenter._apply_decision_order_fit_visuals(order_fit)


func _mount_decision_effect_chips(
	button: Button,
	option_id: StringName,
	effect_chips: Array,
) -> void:
	_decision_presenter._mount_decision_effect_chips(button, option_id, effect_chips)


func _select_decision_option_by_index(index: int) -> void:
	_decision_presenter._select_decision_option_by_index(index)


func _commit_selected_decision() -> void:
	_decision_presenter._commit_selected_decision()


func _spawn_decision_consequence_receipts(
	before: Dictionary,
	after: Dictionary,
	result: Dictionary,
) -> void:
	_decision_presenter._spawn_decision_consequence_receipts(before, after, result)


func _decision_consequence_entries(before: Dictionary, after: Dictionary) -> Array[Dictionary]:
	return _decision_presenter._decision_consequence_entries(before, after)


func _decision_primary_action_state() -> Dictionary:
	return _decision_presenter._decision_primary_action_state()


func _focus_decision_primary_action() -> bool:
	return _decision_presenter._focus_decision_primary_action()


func _publish_web_diagnostic_state(snapshot: Dictionary) -> void:
	_web_bridge._publish_web_diagnostic_state(snapshot)


func _web_accessibility_summary(snapshot: Dictionary) -> String:
	return _web_bridge._web_accessibility_summary(snapshot)


func _web_accessibility_announcement(snapshot: Dictionary, summary := "") -> Dictionary:
	return _web_bridge._web_accessibility_announcement(snapshot, summary)


func _pulse_action_target(target: Control) -> void:
	if target == null or not is_instance_valid(target) or _prefers_reduced_motion():
		return
	target.pivot_offset = target.size * 0.5
	var tween := _presentation_tween(target)
	tween.tween_property(target, "scale", Vector2(1.03, 1.03), 0.08)
	tween.tween_property(target, "scale", Vector2.ONE, 0.14)


func _serialize_web_diagnostic_state(snapshot: Dictionary) -> void:
	_web_bridge._serialize_web_diagnostic_state(snapshot)


func settlement_destination_ack_snapshot() -> Dictionary:
	return _web_bridge.settlement_destination_ack_snapshot()


func fund_debit_feedback_snapshot() -> Dictionary:
	return _web_bridge.fund_debit_feedback_snapshot()


func fund_credit_batch_snapshot() -> Dictionary:
	return _web_bridge.fund_credit_batch_snapshot()


func auxiliary_settlement_snapshot() -> Dictionary:
	return _web_bridge.auxiliary_settlement_snapshot()


func settlement_feedback_arbitration_snapshot() -> Dictionary:
	return _web_bridge.settlement_feedback_arbitration_snapshot()


func settlement_feedback_placement_snapshot() -> Dictionary:
	return _web_bridge.settlement_feedback_placement_snapshot()


func _on_optional_storytelling_finished() -> void:
	# Refresh the browser diagnostic once background campus construction is
	# complete. This remains observability-only; gameplay does not depend on it.
	_publish_web_diagnostic_state(_simulation.snapshot())


func _ensure_peck_assist_input_action() -> void:
	OfficeActionCatalogScript.install_defaults()


func _ensure_explain_input_action() -> void:
	if not InputMap.has_action(&"explain_mode"):
		InputMap.add_action(&"explain_mode")
	if not InputMap.action_get_events(&"explain_mode").is_empty():
		return
	var explain_key := InputEventKey.new()
	explain_key.physical_keycode = KEY_H
	InputMap.action_add_event(&"explain_mode", explain_key)


func _ensure_manager_power_input_action() -> void:
	if not InputMap.has_action(&"manager_power"):
		InputMap.add_action(&"manager_power")
	if not InputMap.action_get_events(&"manager_power").is_empty():
		return
	var power_key := InputEventKey.new()
	power_key.physical_keycode = KEY_Q
	InputMap.action_add_event(&"manager_power", power_key)


func _load_player_preferences() -> void:
	var loaded_preferences: Dictionary = _preferences_store.load_preferences()
	var mirrored_preferences := _load_web_player_preferences()
	if not mirrored_preferences.is_empty():
		loaded_preferences = mirrored_preferences
	_player_preferences = PlayerPreferencesStoreScript.sanitize(loaded_preferences)
	# First visit on a low-powered browser (phones, tablets, 4 or fewer cores or
	# 4 GB or less memory) starts at Low quality; the player can raise it.
	if (
		OS.has_feature("web")
		and mirrored_preferences.is_empty()
		and not _preferences_store.has_preferences()
		and bool(JavaScriptBridge.eval("(navigator.deviceMemory && navigator.deviceMemory <= 4) || (navigator.hardwareConcurrency && navigator.hardwareConcurrency <= 4) || /Android|iPhone|iPad/i.test(navigator.userAgent)"))
	):
		_player_preferences["visual_quality"] = "low"
	var binding_result: Dictionary = OfficeActionCatalogScript.apply_bindings(
		_player_preferences.get("input_bindings", {}) as Dictionary
	)
	if not bool(binding_result.get("accepted", false)):
		push_warning(
			"Saved control bindings were held: %s" % String(binding_result.get(
				"reason",
				"conflicting bindings",
			))
		)
		OfficeActionCatalogScript.reset_all()
		_player_preferences["input_bindings"] = {}
	# These two exits are deliberately non-remappable in the in-game UI, and are
	# reasserted even if a hand-edited preference file tries to remove the safe
	# path back into settings or the office overview.
	OfficeActionCatalogScript.reset_action(&"open_settings")
	OfficeActionCatalogScript.reset_action(&"office_overview")
	var safe_bindings := (_player_preferences.get("input_bindings", {}) as Dictionary).duplicate(true)
	safe_bindings.erase("open_settings")
	safe_bindings.erase("office_overview")
	_player_preferences["input_bindings"] = safe_bindings
	_simulation.set_peck_assist_timing_profile(
		StringName(String(_player_preferences.get("timing_assist", "standard")))
	)


func _apply_player_preferences() -> void:
	_player_preferences = PlayerPreferencesStoreScript.sanitize(_player_preferences)
	PlayerPreferencesStoreScript.apply_audio(_player_preferences)
	_apply_ambient_audio_preference()
	_simulation.set_peck_assist_timing_profile(
		StringName(String(_player_preferences.get("timing_assist", "standard")))
	)
	var reduced_motion := _prefers_reduced_motion()
	_animation_speed_multiplier = PlayerPreferencesStoreScript.animation_speed_multiplier(
		String(_player_preferences.get("animation_speed", "standard"))
	)
	ProjectSettings.set_setting(
		"gui/timers/tooltip_delay_sec",
		PlayerPreferencesStoreScript.tooltip_delay_seconds(
			String(_player_preferences.get("tooltip_delay", "standard"))
		),
	)
	if _camera_controller != null:
		_camera_controller.set_reduced_motion(reduced_motion)
		_camera_controller.set_camera_motion_level(
			StringName(String(_player_preferences.get("camera_motion", "full")))
		)
		_camera_controller.set_input_sensitivity(
			StringName(String(_player_preferences.get("camera_sensitivity", "standard")))
		)
		_camera_controller.set_high_contrast(bool(_player_preferences.get("high_contrast", false)))
		_camera_controller.set_animation_speed_multiplier(_animation_speed_multiplier)
	if _office_atmosphere != null:
		_office_atmosphere.set_reduced_motion(reduced_motion)
		_office_atmosphere.set_animation_speed_multiplier(_animation_speed_multiplier)
		_office_atmosphere.set_effect_level(
			StringName(String(_player_preferences.get("effect_level", "full")))
		)
		_office_atmosphere.set_particle_level(
			StringName(String(_player_preferences.get("particle_level", "full")))
		)
	if _audio_feedback != null:
		_audio_feedback.set_haptics_enabled(bool(_player_preferences.get("haptics_enabled", true)),
		)
	if _routing_ui != null:
		_routing_ui.set_reduced_motion(reduced_motion)
	if _character_dialogue_ui != null:
		_character_dialogue_ui.set_reduced_motion(reduced_motion)
	for view_value: Variant in _worker_views.values():
		var worker_view := view_value as ChickenView
		if worker_view != null:
			worker_view.set_reduced_motion(reduced_motion)
	for view_value: Variant in _departing_worker_views.values():
		var departing_view := view_value as ChickenView
		if departing_view != null:
			departing_view.set_reduced_motion(reduced_motion)
	var color_vision_mode := StringName(String(_player_preferences.get("color_vision_mode", "standard")))
	if _routing_ui != null:
		_routing_ui.set_color_vision_mode(color_vision_mode)
	if _workstation_feedback != null:
		_workstation_feedback.set_color_vision_mode(color_vision_mode)
	if _workstation_feedback != null:
		_workstation_feedback.set_reduced_motion(reduced_motion)
		_workstation_feedback.set_animation_speed_multiplier(_animation_speed_multiplier)
	if _management_presence != null:
		_management_presence.set_animation_speed_multiplier(_animation_speed_multiplier)
	for reveal_ui: Control in [_commissioning_reveal_ui, _campus_portfolio_reveal_ui]:
		if reveal_ui != null and reveal_ui.has_method("set_animation_speed_multiplier"):
			reveal_ui.call("set_animation_speed_multiplier", _animation_speed_multiplier)
	if _office_storytelling != null:
		_office_storytelling.set_color_vision_mode(color_vision_mode)
	_apply_visual_quality(StringName(String(_player_preferences.get("visual_quality", "balanced"))))
	if (
		_ticker_panel != null
		and String(_player_preferences.get("notice_level", "all")) == "archive_only"
	):
		_ticker_panel.visible = false
		_ticker_visible_copy = ""
		if _ticker_label != null and not _ticker_last_text.is_empty():
			_ticker_label.text = _ticker_last_text
	_apply_management_ui_preferences()
	_refresh_action_prompts()
	if _settings_ui != null:
		_settings_ui.refresh_preferences(_player_preferences)
		_settings_ui.refresh_binding_labels(_current_binding_labels())


func _apply_ambient_audio_preference() -> void:
	var audio := _player_preferences.get("audio", {}) as Dictionary
	var ambient := audio.get("ambient", {}) as Dictionary
	var ambient_index := AudioServer.get_bus_index(&"Ambient")
	if ambient_index < 0:
		return
	var volume := clampf(float(ambient.get("volume", 0.65)), 0.0, 1.0)
	AudioServer.set_bus_volume_db(ambient_index, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(ambient_index, bool(ambient.get("muted", false)))


func _apply_management_ui_preferences() -> void:
	if _ui_root == null:
		return
	var scale := float(_player_preferences.get("ui_scale", 1.0))
	var high_contrast := bool(_player_preferences.get("high_contrast", false))
	_ui_root.theme = ManagementUIThemeScript.create_theme(high_contrast, scale)
	_apply_explicit_font_scale(_ui_root, scale)
	_apply_live_policy_scale(scale)
	if _character_dialogue_ui != null:
		_character_dialogue_ui.ambient_only = not bool(_player_preferences.get("pause_for_asides", false))
	_apply_flockwatch_toggle_scale(scale)
	_refresh_flockwatch_toggle_layout()
	_apply_settings_button_scale(scale)
	_apply_shift_status_scale(scale)
	if _routing_ui != null:
		_routing_ui.set_interface_scale(scale)
	if _environment != null:
		_environment.adjustment_contrast = 1.16 if high_contrast else 1.08
		_environment.adjustment_saturation = 1.0 if high_contrast else 0.94
	_hud_layout_key = ""
	_measure_live_hud_canvas()


func _apply_explicit_font_scale(root_control: Control, scale: float) -> void:
	var controls: Array[Node] = [root_control]
	controls.append_array(root_control.find_children("*", "Control", true, false))
	for node_value: Node in controls:
		var control := node_value as Control
		if control == null or not control.has_theme_font_size_override("font_size"):
			continue
		if not control.has_meta(&"preference_base_font_size"):
			control.set_meta(
				&"preference_base_font_size",
				control.get_theme_font_size("font_size"),
			)
		var base_size := int(control.get_meta(&"preference_base_font_size", 14))
		control.add_theme_font_size_override("font_size", maxi(ManagementUITheme.MIN_READABLE_FONT_SIZE, roundi(base_size * scale)))
		# Propagate live font-size changes through parent container layout before
		# the next frame is drawn.
		control.update_minimum_size()
		control.queue_redraw()


func _apply_visual_quality(quality: StringName) -> void:
	var viewport := get_viewport()
	match quality:
		&"low":
			viewport.scaling_3d_scale = 0.82
			viewport.msaa_3d = Viewport.MSAA_DISABLED
			_set_worker_presentation_rate_hz(LOW_WORKER_PRESENTATION_RATE_HZ)
			_set_directional_shadow_atlas_size(LOW_DIRECTIONAL_SHADOW_ATLAS_SIZE)
			if _office_sun != null:
				_office_sun.shadow_enabled = false
			if _office_atmosphere != null:
				_office_atmosphere.set_atmosphere_enabled(false)
		&"high":
			viewport.scaling_3d_scale = 1.0
			viewport.msaa_3d = Viewport.MSAA_4X
			_set_worker_presentation_rate_hz(HIGH_WORKER_PRESENTATION_RATE_HZ)
			_set_directional_shadow_atlas_size(HIGH_DIRECTIONAL_SHADOW_ATLAS_SIZE)
			if _office_sun != null:
				_office_sun.shadow_enabled = true
				_office_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
				_office_sun.directional_shadow_blend_splits = true
			if _office_atmosphere != null:
				_office_atmosphere.set_atmosphere_enabled(true)
		_:
			viewport.scaling_3d_scale = 1.0
			viewport.msaa_3d = Viewport.MSAA_DISABLED
			_set_worker_presentation_rate_hz(BALANCED_WORKER_PRESENTATION_RATE_HZ)
			_set_directional_shadow_atlas_size(BALANCED_DIRECTIONAL_SHADOW_ATLAS_SIZE)
			if _office_sun != null:
				_office_sun.shadow_enabled = true
				_office_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
				_office_sun.directional_shadow_blend_splits = false
			if _office_atmosphere != null:
				_office_atmosphere.set_atmosphere_enabled(true)


func _set_worker_presentation_rate_hz(rate_hz: float) -> void:
	_worker_presentation_rate_hz = maxf(0.0, rate_hz)
	for view_value: Variant in _worker_views.values():
		var worker_view := view_value as ChickenView
		if worker_view != null:
			worker_view.set_presentation_update_rate_hz(_worker_presentation_rate_hz)
	for view_value: Variant in _departing_worker_views.values():
		var departing_view := view_value as ChickenView
		if departing_view != null:
			departing_view.set_presentation_update_rate_hz(_worker_presentation_rate_hz)


func _set_directional_shadow_atlas_size(size: int) -> void:
	_directional_shadow_atlas_size = maxi(0, size)
	RenderingServer.directional_shadow_atlas_set_size(
		_directional_shadow_atlas_size,
		true,
	)


func _current_binding_labels() -> Dictionary:
	var result: Dictionary = {}
	for action: StringName in OfficeActionCatalogScript.managed_actions():
		result[action] = OfficeActionCatalogScript.binding_label(action)
	return result


func _action_hint(action: StringName) -> String:
	return OfficeActionCatalogScript.binding_label(action)


func _update_settings_button_prompt() -> void:
	if _settings_button == null:
		return
	var binding_hint := _action_hint(&"open_settings")
	var primary_hint := binding_hint.split(" / ", false)[0]
	var full_text := "SETTINGS  [%s]" % binding_hint
	var compact_text := "SETTINGS  [%s]" % primary_hint
	var detail := "Audio, display comfort, accessibility, and remappable controls.\nBinding: %s." % binding_hint
	_settings_button.set_meta("full_text", full_text)
	_settings_button.set_meta("compact_text", compact_text)
	_settings_button.tooltip_text = detail
	_settings_button.accessibility_name = "%s. %s" % [full_text, detail]
	_settings_button.set_meta("accessible_text", _settings_button.accessibility_name)
	_apply_settings_button_scale(float(_player_preferences.get("ui_scale", 1.0)))


## The persistent cog carries Settings identity at every scale. Keep only the
## primary safety key visible; the complete keyboard/controller binding remains
## in tooltip and assistive copy.
func _apply_settings_button_scale(scale: float) -> void:
	if _settings_button == null:
		return
	var sanitized_scale := clampf(scale, 1.0, 1.5)
	_settings_button.set_meta("interface_scale", sanitized_scale)
	_settings_button.set_meta("compact_action_mark", true)
	_settings_button.set_meta("icon_led_action_mark", true)
	_settings_button.text = String(_settings_button.get_meta(
		"compact_text",
		_settings_button.text,
	))


func _update_shift_status_copy(day: int, time_copy: String, fund_cents: int) -> void:
	_update_shift_clock_copy(day, time_copy)
	_update_fund_status_copy(fund_cents)


func _update_shift_clock_copy(day: int, time_copy: String) -> void:
	if _day_label == null or _time_label == null:
		return
	var day_copy := "DAY %d" % day
	_day_label.set_meta("full_text", day_copy)
	_day_label.set_meta("compact_text", day_copy)
	_time_label.set_meta("full_text", time_copy)
	_time_label.set_meta("compact_text", time_copy)
	_time_label.set_meta("clock_text", time_copy)
	_time_label.set_meta("clock_day", day)
	_refresh_clock_accessibility()
	_apply_shift_status_scale(float(_player_preferences.get("ui_scale", 1.0)))


func _sync_authoritative_clock_display() -> void:
	if _simulation == null:
		return
	var display_clock := _clock_stamp_for_snapshot({
		"day": _simulation.day,
		"time_label": _office_clock_label(_simulation.minute_of_day),
		"shift_phase": _simulation.shift_phase,
	})
	_update_shift_clock_copy(
		int(display_clock.get("day", _simulation.day)),
		String(display_clock.get("time_label", "8:00 AM")),
	)


func _sync_authoritative_shift_objective_display() -> void:
	if _simulation == null or _quota_progress == null or _quota_progress_label == null:
		return
	var eggs := maxi(0, _simulation.eggs_today)
	var quota := maxi(1, _simulation.quota_target)
	var count := eggs
	var target := quota
	var label := "QUOTA  ·  %d / %d" % [eggs, quota]
	var accessible := (
		"Shift quota met: %d of %d eggs laid."
		% [eggs, quota]
		if eggs >= quota else
		"Shift quota: %d of %d eggs laid; %d remaining."
		% [eggs, quota, quota - eggs]
	)
	_quota_progress.max_value = target
	_quota_progress.value = mini(count, target)
	_quota_progress_label.text = label
	_quota_progress.tooltip_text = accessible
	_quota_progress.accessibility_name = accessible
	_quota_progress_label.tooltip_text = accessible
	_quota_progress_label.accessibility_name = accessible
	if _shift_goal_status_icon != null:
		_shift_goal_status_icon.tooltip_text = accessible
		_shift_goal_status_icon.set_meta("accessible_text", accessible)
	if _shift_goal_status_host != null:
		_shift_goal_status_host.set_meta("accessible_text", accessible)
		_shift_goal_status_host.set_meta("laid", count)
		_shift_goal_status_host.set_meta("target", target)
		_shift_goal_status_host.set_meta("remaining", maxi(0, target - count))


func _refresh_clock_accessibility() -> void:
	if _day_label == null or _time_label == null:
		return
	var day := int(_time_label.get_meta("clock_day", 1))
	var time_copy := String(_time_label.get_meta("clock_text", "8:00 AM"))
	var clock_accessible := "Shift clock: Day %d at %s. Closing bell: 5:00 PM." % [day, time_copy]
	var pause_context := _pause_context_state()
	if bool(pause_context.get("active", false)):
		clock_accessible += " " + String(pause_context.get("accessible_text", "Time is paused."))
	else:
		var pace := _clock.effective_multiplier() if _clock != null else 1.0
		clock_accessible += " Work and ordinary hen routes advance together at %d×. One work beat is two game minutes." % int(pace)
	_day_label.tooltip_text = clock_accessible
	_day_label.accessibility_name = clock_accessible
	_time_label.tooltip_text = clock_accessible
	_time_label.accessibility_name = clock_accessible
	if _shift_clock_status_host != null:
		_shift_clock_status_host.set_meta("accessible_text", clock_accessible)
	if _shift_clock_status_icon != null:
		_shift_clock_status_icon.tooltip_text = clock_accessible
		_shift_clock_status_icon.set_meta("accessible_text", clock_accessible)


func _update_fund_status_copy(fund_cents: int) -> void:
	if _revenue_label == null:
		return
	var safe_fund_cents := maxi(0, fund_cents)
	var amount_copy := "$%.2f" % (float(safe_fund_cents) / 100.0)
	var full_copy := "FEED FUND  %s" % amount_copy
	var fund_accessible := "Feed Fund available: %s." % amount_copy
	_revenue_label.set_meta("full_text", full_copy)
	_revenue_label.set_meta("compact_text", amount_copy)
	_revenue_label.tooltip_text = fund_accessible
	_revenue_label.accessibility_name = fund_accessible
	if _fund_status_host != null:
		_fund_status_host.set_meta("accessible_text", fund_accessible)
	if _fund_status_icon != null:
		_fund_status_icon.tooltip_text = fund_accessible
		_fund_status_icon.set_meta("accessible_text", fund_accessible)
	_apply_shift_status_scale(float(_player_preferences.get("ui_scale", 1.0)))


## Stable clock and cash marks carry the two permanent status categories at
## every scale. Exact values and full Feed Fund terminology remain in assistive
## copy while only the redundant visual prefix is removed.
func _apply_shift_status_scale(scale: float) -> void:
	if _day_label == null or _time_label == null or _revenue_label == null:
		return
	var sanitized_scale := clampf(scale, 1.0, 1.5)
	for label: Label in [_day_label, _time_label, _revenue_label]:
		label.text = String(label.get_meta(
			"compact_text",
			label.text,
		))
	if _shift_clock_status_host != null:
		_shift_clock_status_host.add_theme_constant_override("separation", 5)
		_shift_clock_status_host.set_meta("interface_scale", sanitized_scale)
		_shift_clock_status_host.set_meta("compact_status_marks", true)
		_shift_clock_status_host.set_meta("icon_led_status_marks", true)
	if _fund_status_host != null:
		_fund_status_host.add_theme_constant_override("separation", 5)
		_fund_status_host.set_meta("interface_scale", sanitized_scale)
		_fund_status_host.set_meta("compact_status_marks", true)
		_fund_status_host.set_meta("icon_led_status_marks", true)
	if _shift_clock_status_icon != null:
		_shift_clock_status_icon.visible = true
	if _fund_status_icon != null:
		_fund_status_icon.visible = true


func _refresh_action_prompts() -> void:
	if _settings_button != null:
		_update_settings_button_prompt()
	if _flockwatch_toggle != null:
		_update_flockwatch_toggle()
	if _feed_button != null and not _feed_party_active:
		if _feed_button.text.begins_with("FUND FEED PARTY"):
			_feed_button.text = "FUND FEED PARTY  ($20)  [%s]" % _action_hint(&"fund_feed_party")
		_feed_button.tooltip_text = (
			"Once per shift: +10 morale, -8 stress, +2 farmer favor. Production pauses for attendance. Binding: %s."
			% _action_hint(&"fund_feed_party")
		)
	if _overtime_button != null:
		if "AFTER-HOURS PECKING" in _overtime_button.text:
			_overtime_button.text = "%s  [%s]" % [
				"END AFTER-HOURS PECKING" if _overtime_button.button_pressed else "ENABLE AFTER-HOURS PECKING",
				_action_hint(&"toggle_overtime"),
			]
		_overtime_button.tooltip_text = (
			"+22%% output; sharply increases fatigue, stress, morale loss, and crack risk. Resets next shift. Binding: %s."
			% _action_hint(&"toggle_overtime")
		)
	if _routing_ui != null:
		_routing_ui.set_peck_assist_binding_label(_action_hint(PECK_ASSIST_ACTION))


func _on_settings_requested() -> void:
	_build_settings_surface()
	if _settings_ui.is_open():
		_on_settings_close_requested()
		return
	_yield_transient_feedback_to(&"settings")
	_settings_previous_speed = _clock.speed_index if _clock != null else 0
	_settings_holds_speed = true
	_settings_prior_focus_owner = get_viewport().gui_get_focus_owner()
	if _clock != null:
		_clock.set_speed(0)
	_settings_ui.show_settings(
		_player_preferences,
		_current_binding_labels(),
		false,
		false,
	)
	_refresh_floor_input_context()
	if _audio_feedback != null:
		_audio_feedback.play_ui_tick()
	_publish_web_diagnostic_state(_simulation.snapshot())


func _on_settings_close_requested() -> void:
	if _settings_ui == null or not _settings_ui.is_open():
		return
	_settings_ui.hide_settings()
	var another_modal := _settings_other_modal_open()
	_refresh_floor_input_context()
	if _settings_holds_speed and not another_modal and _clock != null:
		_clock.set_speed(_settings_previous_speed)
	_settings_holds_speed = false
	if (
		_settings_prior_focus_owner != null
		and is_instance_valid(_settings_prior_focus_owner)
		and _settings_prior_focus_owner.is_visible_in_tree()
	):
		_settings_prior_focus_owner.call_deferred("grab_focus")
	elif not another_modal and _settings_button != null and _settings_button.is_visible_in_tree():
		_settings_button.call_deferred("grab_focus")
	_settings_prior_focus_owner = null
	_publish_web_diagnostic_state(_simulation.snapshot())


func _settings_other_modal_open() -> bool:
	return (
		(_decision_host != null and _decision_host.visible)
		or (_day_review_scrim != null and _day_review_scrim.visible)
		or _capital_modal_holds_speed
	)


func _on_preferences_changed(preferences: Dictionary) -> void:
	var previous_guidance_mode := String(_player_preferences.get("guidance_mode", "full"))
	_player_preferences = PlayerPreferencesStoreScript.sanitize(preferences)
	_apply_player_preferences()
	_save_player_preferences("Preference filed and applied.")
	var guidance_mode := String(_player_preferences.get("guidance_mode", "full"))
	if guidance_mode == "off":
		_clear_adaptive_route_recovery()
	elif guidance_mode != previous_guidance_mode:
		var snapshot := _simulation.snapshot()
		_update_guidance(snapshot)
	if _settings_ui != null:
		_settings_ui.set_first_clutch_replay_available(false)


func _on_preferences_reset_requested() -> void:
	OfficeActionCatalogScript.reset_all()
	_player_preferences = PlayerPreferencesStoreScript.defaults()
	_apply_player_preferences()
	if _settings_ui != null and _settings_ui.is_open():
		_settings_ui.refresh_preferences(_player_preferences)
		_settings_ui.refresh_binding_labels(_current_binding_labels())
	_save_player_preferences("Settings defaults restored and saved.")


func _on_binding_capture_requested(action: StringName, event: InputEvent) -> void:
	var previous_preferences := _player_preferences.duplicate(true)
	var previous_events: Array[InputEvent] = []
	for existing: InputEvent in InputMap.action_get_events(action):
		previous_events.append(existing.duplicate(true) as InputEvent)
	var next_events: Array[InputEvent] = []
	for existing: InputEvent in previous_events:
		if _same_binding_family(existing, event):
			continue
		next_events.append(existing)
	next_events.append(event)
	var result: Dictionary = OfficeActionCatalogScript.rebind_action(action, next_events)
	if not bool(result.get("accepted", false)):
		var rejection_message := "Binding held: %s Choose a different key or button." % String(result.get(
			"reason",
			"that input is already in use",
		))
		if _settings_ui != null:
			_settings_ui.acknowledge_binding_capture(action, false, rejection_message)
		if _simulation != null:
			_publish_web_diagnostic_state(_simulation.snapshot())
		return
	_player_preferences["input_bindings"] = OfficeActionCatalogScript.export_bindings()
	_player_preferences = PlayerPreferencesStoreScript.sanitize(_player_preferences)
	_refresh_action_prompts()
	if not _preferences_store.save_preferences(_player_preferences):
		InputMap.action_erase_events(action)
		for previous_event: InputEvent in previous_events:
			InputMap.action_add_event(action, previous_event)
		_player_preferences = previous_preferences
		_refresh_action_prompts()
		var failure_message := "Binding not filed: %s Choose another input or try again." % String(
			_preferences_store.last_error
		)
		push_warning(failure_message)
		if _settings_ui != null:
			_settings_ui.acknowledge_binding_capture(action, false, failure_message)
		if _simulation != null:
			_publish_web_diagnostic_state(_simulation.snapshot())
		return
	var browser_mirror_saved := _save_web_player_preferences()
	if _settings_ui != null:
		_settings_ui.acknowledge_binding_capture(
			action,
			true,
			(
				"Control binding filed and saved."
				if browser_mirror_saved else
				"Control binding applied; browser durability could not be verified."
			),
			_current_binding_labels(),
		)
	if _simulation != null:
		_publish_web_diagnostic_state(_simulation.snapshot())


func _same_binding_family(first: InputEvent, second: InputEvent) -> bool:
	return (
		(first is InputEventKey and second is InputEventKey)
		or (first is InputEventJoypadButton and second is InputEventJoypadButton)
	)


func _save_player_preferences(success_message: String) -> void:
	if _preferences_store.save_preferences(_player_preferences):
		var browser_mirror_saved := _save_web_player_preferences()
		if _settings_ui != null:
			_settings_ui.set_status(
				success_message
				if browser_mirror_saved else
				"Preference applied; browser durability could not be verified."
			)
	else:
		var message := "Preference save held: %s" % _preferences_store.last_error
		push_warning(message)
		if _settings_ui != null:
			_settings_ui.set_status(message)
	if _simulation != null:
		_publish_web_diagnostic_state(_simulation.snapshot())


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_set_audio_focus_paused(true)
		_set_application_focus_paused(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_set_audio_focus_paused(false)
		_set_application_focus_paused(false)


func _set_audio_focus_paused(paused: bool) -> void:
	if _audio_feedback != null:
		_audio_feedback.set_focus_paused(paused)
	if _audio_director != null:
		_audio_director.set_focus_paused(paused)


func _set_application_focus_paused(unfocused: bool) -> void:
	if unfocused:
		if (
			_focus_pause_active
			or not is_node_ready()
			or not bool(_player_preferences.get("pause_when_unfocused", true))
			or _clock == null
			or _clock.speed_index <= 0
			or _simulation == null
			or _simulation.shift_phase != DepartmentSimulation.ShiftPhase.RUNNING
		):
			return
		_focus_pause_previous_speed = _clock.speed_index
		_focus_pause_active = true
		_clock.set_speed(0)
		_publish_web_diagnostic_state(_simulation.snapshot())
		return
	if not _focus_pause_active:
		return
	var restore_speed := _focus_pause_previous_speed
	_focus_pause_active = false
	_focus_pause_previous_speed = 0
	var can_restore := (
		restore_speed > 0
		and _clock != null
		and _simulation != null
		and _simulation.shift_phase == DepartmentSimulation.ShiftPhase.RUNNING
		and not _feed_party_active
		and not _blocking_management_surface_open()
	)
	if can_restore:
		_clock.set_speed(restore_speed)
	if _simulation != null:
		_publish_web_diagnostic_state(_simulation.snapshot())


static func predator_debug_shortcut_enabled_for_environment(
	debug_build: bool,
	user_arguments: PackedStringArray,
	engine_arguments: PackedStringArray,
) -> bool:
	if not debug_build:
		return false
	return (
		PREDATOR_DEBUG_ARGUMENT in user_arguments
		or PREDATOR_DEBUG_ARGUMENT in engine_arguments
	)


func _predator_debug_shortcut_enabled() -> bool:
	return predator_debug_shortcut_enabled_for_environment(
		OS.is_debug_build(),
		OS.get_cmdline_user_args(),
		OS.get_cmdline_args(),
	)


func _input(event: InputEvent) -> void:
	# Space is the floor's pause shortcut, even when closing a drawer restored
	# focus to its button. Consume it before GUI accept can reopen that drawer.
	if (
		_simulation != null
		and _simulation.shift_phase == DepartmentSimulation.ShiftPhase.RUNNING
		and not _flockwatch_open
		and not _blocking_management_surface_open()
		and not _peck_assist_input_blocked()
		and _is_action_press(event, &"pause_simulation")
	):
		_on_pause_requested()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"explain_mode") and not (event is InputEventKey and event.echo):
		_begin_explain_mode()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_released(&"explain_mode"):
		_end_explain_mode()
		get_viewport().set_input_as_handled()
		return
	if (
		_settings_ui != null
		and _settings_ui.is_open()
		and (event is InputEventKey or event is InputEventJoypadButton)
	):
		get_viewport().set_input_as_handled()
		return
	# Settings is the non-remappable safety surface. It must outrank campaign,
	# decision, review, Flockwatch, and capital input contexts so F10/Guide can
	# always reach audio, comfort, controls, and recovery tools.
	if _is_action_press(event, &"open_settings"):
		_on_settings_requested()
		get_viewport().set_input_as_handled()
		return
	if _flock_ties_ui != null and _flock_ties_ui.visible:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode in [KEY_ESCAPE, KEY_B]:
				_close_flock_ties()
			elif event.keycode in [KEY_1, KEY_2, KEY_3]:
				var pair := _flock_ties_ui.snapshot()
				if bool(pair.contest_available if event.keycode == KEY_3 else pair.break_available if event.keycode == KEY_1 else pair.repair_available):
					_on_flock_ties_action(int(pair.worker_id), int(pair.partner_id), "friendly_contest" if event.keycode == KEY_3 else "shared_break" if event.keycode == KEY_1 else "clear_air")
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_B and not _blocking_management_surface_open():
		_open_flock_ties()
		get_viewport().set_input_as_handled()
		return
	if _character_dialogue_ui != null and _character_dialogue_ui.is_blocking():
		var dialogue_accept: bool = (
			_is_action_press(event, &"ui_accept")
			or (
				event is InputEventKey
				and event.pressed
				and not event.echo
				and event.keycode in [KEY_ENTER, KEY_KP_ENTER]
			)
		)
		if dialogue_accept:
			_character_dialogue_ui.dismiss_current()
		if (
			event is InputEventKey
			or event is InputEventJoypadButton
			or _is_managed_action_press(event)
		):
			get_viewport().set_input_as_handled()
		return
	if (
		_dispatch_lane != &""
		and (_is_action_press(event, &"office_overview") or event.is_action_pressed(&"ui_cancel"))
	):
		_clear_dispatch_mode(true)
		_publish_status_copy("TRAY RETURNED TO INTAKE.", false)
		get_viewport().set_input_as_handled()
		return
	# Flockwatch is an input context, not just a visible overlay. Its existing
	# semantic bindings become ledger navigation while the drawer owns focus;
	# every other floor shortcut is swallowed before the camera can see it.
	if _flockwatch_open:
		if _is_action_press(event, &"toggle_flockwatch") or _is_action_press(event, &"office_overview"):
			_set_flockwatch_open(false, true)
			get_viewport().set_input_as_handled()
			return
		if _is_action_press(event, &"cycle_hen"):
			var direction := -1 if event is InputEventKey and (event as InputEventKey).shift_pressed else 1
			if _flockwatch_navigation != null:
				_flockwatch_navigation.cycle_page(direction, true)
			get_viewport().set_input_as_handled()
			return
		if _is_managed_action_press(event):
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo:
		if _decision_host != null and _decision_host.visible:
			match event.keycode:
				KEY_1:
					_select_decision_option_by_index(0)
				KEY_2:
					_select_decision_option_by_index(1)
				KEY_3:
					_select_decision_option_by_index(2)
				KEY_ENTER, KEY_KP_ENTER:
					_on_decision_confirm_pressed()
			get_viewport().set_input_as_handled()
			return
		if _day_review_scrim != null and _day_review_scrim.visible:
			get_viewport().set_input_as_handled()
			return
	# Full-screen management surfaces own their input before Office reaches
	# `_unhandled_input`. Swallow any remaining floor shortcut here so opening a
	# Blueprint, Portfolio, expansion file, or reveal can never operate the live
	# office behind it. Modal-owned Escape/F10 handlers still run first.
	if _blocking_management_surface_open() and _is_managed_action_press(event):
		get_viewport().set_input_as_handled()
		return
	if _is_action_press(event, &"manager_power"):
		_open_manager_power_playbook()
		get_viewport().set_input_as_handled()
		return
	if _is_action_press(event, PECK_ASSIST_ACTION):
		if not _peck_assist_input_blocked():
			_request_peck_assist_from_input()
		get_viewport().set_input_as_handled()
		return
	if _is_action_press(event, NEXT_MOMENT_ACTION):
		_on_next_moment_pressed()
	elif _is_action_press(event, &"pause_simulation"):
		_on_pause_requested()
	elif _is_action_press(event, &"speed_normal"):
		_on_speed_button_pressed(1)
	elif _is_action_press(event, &"speed_fast"):
		_on_speed_button_pressed(2)
	elif _is_action_press(event, &"speed_ultra"):
		_on_speed_button_pressed(3)
	elif _is_action_press(event, &"fund_feed_party"):
		_on_feed_pressed()
	elif _is_action_press(event, &"toggle_overtime"):
		_on_overtime_pressed()
	elif _is_action_press(event, &"toggle_flockwatch"):
		_on_flockwatch_pressed()
	elif (
		event is InputEventKey
		and event.pressed
		and not event.echo
		and event.keycode == KEY_F
		and _predator_debug_shortcut_enabled()
	):
		_trigger_predator_debug_encounter()
	else:
		return
	get_viewport().set_input_as_handled()


func _is_action_press(event: InputEvent, action: StringName) -> bool:
	return event.is_action_pressed(action) and not (event is InputEventKey and event.echo)


func _feature_schedule_gated() -> bool:
	return false


func _scheduled_flockwatch_hidden_pages() -> Array[StringName]:
	return []


func _feature_introduced(_feature: StringName) -> bool:
	return true


func _open_manager_power_playbook() -> void:
	if (
		_simulation == null
		or _simulation.shift_phase != DepartmentSimulation.ShiftPhase.RUNNING
		or _active_playbook_button == null
		or not _active_playbook_button.visible
		or _active_playbook_button.disabled
		or _blocking_management_surface_open()
		or _flockwatch_open
		or _settings_ui != null and _settings_ui.is_open()
	):
		return
	_active_playbook_button.grab_focus()
	_active_playbook_button.show_popup()
	_pulse_action_target(_active_playbook_button)
	_publish_web_diagnostic_state(_simulation.snapshot())


func _begin_explain_mode() -> void:
	if (
		_explain_mode_active
		or _explain_strip == null
		or _blocking_management_surface_open()
		or _flockwatch_open
		or _settings_ui != null and _settings_ui.is_open()
	):
		return
	_explain_mode_active = true
	_explain_previous_speed = _clock.speed_index if _clock != null else 0
	if _clock != null and _explain_previous_speed > 0:
		_clock.set_speed(0)
	_explain_strip.visible = true
	_explain_strip.modulate = Color.WHITE
	_explain_strip.set_meta("active", true)
	_explain_strip.set_meta("paused_previous_speed", _explain_previous_speed)
	_on_guidance_preview_entered()
	_play_last_cause_replay()
	if not _prefers_reduced_motion():
		_explain_strip.modulate.a = 0.0
		_explain_strip.scale = Vector2(0.97, 0.97)
		_explain_strip.pivot_offset = _explain_strip.size * 0.5
		var tween := _presentation_tween(_explain_strip).set_parallel(true)
		tween.tween_property(_explain_strip, "modulate:a", 1.0, 0.12)
		tween.tween_property(_explain_strip, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_publish_web_diagnostic_state(_simulation.snapshot())


func _end_explain_mode() -> void:
	if not _explain_mode_active:
		return
	_explain_mode_active = false
	if not _last_cause_replay.is_empty():
		_last_cause_replay["active"] = false
	if _explain_strip != null:
		_explain_strip.visible = false
		_explain_strip.modulate = Color.WHITE
		_explain_strip.scale = Vector2.ONE
		_explain_strip.set_meta("active", false)
	_on_guidance_preview_exited()
	var restore_speed := _explain_previous_speed
	_explain_previous_speed = 0
	if (
		restore_speed > 0
		and _clock != null
		and _simulation != null
		and _simulation.shift_phase == DepartmentSimulation.ShiftPhase.RUNNING
		and not _blocking_management_surface_open()
		and not _feed_party_active
	):
		_clock.set_speed(restore_speed)
	_publish_web_diagnostic_state(_simulation.snapshot())


func _is_managed_action_press(event: InputEvent) -> bool:
	for action: StringName in OfficeActionCatalogScript.managed_actions():
		if _is_action_press(event, action):
			return true
	return false


func _play_last_cause_replay() -> void:
	if _dispatch_last_receipt.is_empty() or _workstation_feedback == null:
		_last_cause_replay = {
			"available": false,
			"active": false,
			"input": "H",
			"files_nothing": true,
			"presentation_only": true,
		}
		return
	var worker_id := int(_dispatch_last_receipt.get("worker_id", -1))
	var lane := StringName(_dispatch_last_receipt.get("lane", &""))
	if worker_id < 0 or lane == &"" or not _worker_views.has(worker_id):
		return
	_cause_replay_serial += 1
	var started := _workstation_feedback.play_dispatch_delivery(
		worker_id,
		lane,
		to_global(DISPATCH_INTAKE_SOURCE),
		bool(_dispatch_last_receipt.get("recommended", false)),
		int(_dispatch_last_receipt.get("momentum_chain", 0)),
		0.62,
		&"",
		{
			"presentation_only": true,
			"cause_replay_serial": _cause_replay_serial,
		},
	)
	if not started:
		return
	var worker_name := String(_dispatch_last_receipt.get("worker_name", "HEN"))
	var result_label := _dispatch_reward_label
	if result_label.is_empty():
		result_label = "BEST FIT" if bool(_dispatch_last_receipt.get("recommended", false)) else "ROUTE FILED"
	_last_cause_replay = {
		"available": true,
		"active": true,
		"replayed": true,
		"serial": _cause_replay_serial,
		"worker_id": worker_id,
		"worker_name": worker_name,
		"lane": String(lane),
		"file_label": String(lane).replace("_", " ").to_upper(),
		"result_label": result_label,
		"path": ["FILE", "HEN", "RESULT"],
		"input": "H",
		"files_nothing": true,
		"presentation_only": true,
	}
	var worker_view := _worker_views.get(worker_id) as ChickenView
	if worker_view != null and is_instance_valid(worker_view):
		_hen_bark(worker_view, "THAT DID IT!", &"success")


# --- OfficeEnvironmentBuilder delegators: implementation lives in office_environment_builder.gd ---
func _build_environment() -> void:
	_environment_builder._build_environment()


func _build_office() -> void:
	_environment_builder._build_office()


func _build_feed_party_station() -> void:
	_environment_builder._build_feed_party_station()


func _build_staffing_surface(parent: Node = null) -> void:
	_environment_builder._build_staffing_surface(parent)


func _build_settings_surface() -> void:
	_environment_builder._build_settings_surface()


func _build_held_confirmation_scrim() -> void:
	_environment_builder._build_held_confirmation_scrim()


func _build_explain_strip() -> void:
	_environment_builder._build_explain_strip()


func _build_capital_planning_surfaces() -> void:
	_environment_builder._build_capital_planning_surfaces()


func _sync_work_progress_interactions() -> void:
	_environment_builder._sync_work_progress_interactions()


func _build_settlement_destination_ack_pool() -> void:
	_environment_builder._build_settlement_destination_ack_pool()


func _build_fund_debit_chip_pool() -> void:
	_environment_builder._build_fund_debit_chip_pool()


func _build_fund_credit_chip_pool() -> void:
	_environment_builder._build_fund_credit_chip_pool()


func _build_auxiliary_settlement_chip_pool() -> void:
	_environment_builder._build_auxiliary_settlement_chip_pool()


func _add_box_multimesh(
	parent: Node,
	part_name: String,
	transforms: Array[Transform3D],
	color: Color,
	shadow_casting: GeometryInstance3D.ShadowCastingSetting = GeometryInstance3D.SHADOW_CASTING_SETTING_ON,
) -> MultiMeshInstance3D:
	return _environment_builder._add_box_multimesh(parent, part_name, transforms, color, shadow_casting)


func _add_cylinder(parent: Node, part_name: String, part_position: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	return _environment_builder._add_cylinder(parent, part_name, part_position, radius, height, color)


func _add_sphere(parent: Node, part_name: String, part_position: Vector3, part_scale: Vector3, color: Color) -> MeshInstance3D:
	return _environment_builder._add_sphere(parent, part_name, part_position, part_scale, color)


static func desk_position(index: int, continuous: bool = false) -> Vector3:
	var sockets := CONTINUOUS_DESK_SOCKET_ORDER if continuous else DESK_SOCKET_ORDER
	var socket: Vector2i = sockets[index]
	return Vector3(
		float(DESK_COLUMNS[socket.x]),
		0.0,
		float(DESK_ROWS[socket.y]),
	)


func desk_world_position(index: int) -> Vector3:
	return desk_position(index, _simulation != null and _simulation.continuous_economy_mode)


func apply_continuous_desk_layout() -> void:
	_desk_positions.clear()
	for index in MAXIMUM_OFFICE_CAPACITY:
		var pos := desk_position(index, true)
		_desk_positions.append(pos)
		var workstation := _workstations_by_index.get(index) as Node3D
		if workstation != null and is_instance_valid(workstation):
			workstation.position = pos
		var marker := _capacity_markers_by_index.get(index) as Node3D
		if marker != null and is_instance_valid(marker):
			marker.position = pos
	if _management_presence != null and is_instance_valid(_management_presence):
		_management_presence.set_desk_positions(_desk_positions)
	if _office_storytelling != null and is_instance_valid(_office_storytelling):
		_office_storytelling.configure(
			_desk_positions,
			Vector3(9.55, 0.0, 5.35),
			Vector3(9.4, 0.0, -6.85),
		)
		_apply_opening_story_shadow_budget()
	for wid in _worker_views.keys():
		var vw := _worker_views.get(wid) as ChickenView
		if vw != null and is_instance_valid(vw) and vw.desk_index >= 0 and vw.desk_index < MAXIMUM_OFFICE_CAPACITY:
			var d_idx := vw.desk_index
			vw.assign_office_route(
				entry_position(d_idx),
				chair_position(d_idx, true),
				break_position(d_idx),
				arrival_route(d_idx, true),
				wellness_route(d_idx, true),
				0,
			)


## Presentation footprint for the currently authorized internal office. The
## authoritative campus footprint remains unchanged; this only determines what
## the ordinary management camera needs to show at each capacity milestone.
static func office_camera_bounds(capacity: int) -> Rect2:
	match clampi(capacity, 0, MAXIMUM_OFFICE_CAPACITY):
		MAXIMUM_OFFICE_CAPACITY:
			return BASE_CAMPUS_BOUNDS
		5:
			return FIFTH_PERCH_CAMERA_BOUNDS
		_:
			return OPENING_OFFICE_CAMERA_BOUNDS


static func office_overview_minimum_size(capacity: int) -> float:
	match clampi(capacity, 0, MAXIMUM_OFFICE_CAPACITY):
		MAXIMUM_OFFICE_CAPACITY:
			return FULL_OFFICE_OVERVIEW_SIZE
		5:
			return FIFTH_PERCH_OVERVIEW_SIZE
		_:
			return CORE_OVERVIEW_SIZE


static func chair_position(index: int, continuous: bool = false) -> Vector3:
	return desk_position(index, continuous) + Vector3(0.0, 0.0, CHAIR_OFFSET_Z)


static func entry_position(index: int) -> Vector3:
	return Vector3(-10.65 + index * 0.95, 0.0, MAIN_AISLE_Z)


static func break_position(index: int) -> Vector3:
	var stations: Array[Vector3] = [
		Vector3(-10.58, 0.0, -3.12), # water cooler
		Vector3(-10.58, 0.0, -1.82), # coffee counter
		Vector3(-10.68, 0.0, 1.18), # sofa-side pouf
		Vector3(-8.18, 0.0, 1.58), # cafe table
		Vector3(-10.58, 0.0, -0.12), # pinboard
		Vector3(-9.42, 0.0, 0.76), # social companion
	]
	return stations[posmod(index, stations.size())]


static func break_interaction_kind(index: int) -> StringName:
	var interactions: Array[StringName] = [
		&"water",
		&"coffee",
		&"lounge",
		&"browse",
		&"bulletin",
		&"chat",
	]
	return interactions[posmod(index, interactions.size())]


static func break_interaction_face_point(index: int) -> Vector3:
	var face_points: Array[Vector3] = [
		Vector3(-11.05, 0.95, -3.12),
		Vector3(-11.02, 1.10, -1.82),
		Vector3(-10.10, 0.85, 1.18),
		Vector3(-8.82, 0.60, 1.55),
		Vector3(-11.64, 2.05, -0.02),
		Vector3(-11.08, 0.90, 1.18),
	]
	return face_points[posmod(index, face_points.size())]


static func access_lane_x(index: int, continuous: bool = false) -> float:
	return desk_position(index, continuous).x + ACCESS_LANE_OFFSET


static func arrival_route(index: int, continuous: bool = false) -> Array[Vector3]:
	var chair := chair_position(index, continuous)
	var lane_x := access_lane_x(index, continuous)
	return [
		Vector3(lane_x, 0.0, MAIN_AISLE_Z),
		Vector3(lane_x, 0.0, chair.z),
		chair,
	]


static func departure_route(index: int, continuous: bool = false) -> Array[Vector3]:
	var chair := chair_position(index, continuous)
	var lane_x := access_lane_x(index, continuous)
	return [
		Vector3(lane_x, 0.0, chair.z),
		Vector3(lane_x, 0.0, MAIN_AISLE_Z),
		entry_position(index),
		Vector3(-11.25, 0.0, MAIN_AISLE_Z),
	]


static func wellness_route(index: int, continuous: bool = false) -> Array[Vector3]:
	var chair := chair_position(index, continuous)
	var lane_x := access_lane_x(index, continuous)
	var destination := break_position(index)
	return [
		Vector3(lane_x, 0.0, chair.z),
		Vector3(lane_x, 0.0, 0.0),
		Vector3(-7.95, 0.0, 0.0),
		destination,
	]


static func feed_party_attendance_position(index: int) -> Vector3:
	var column := index % 3
	# Puffy employee silhouettes need more than agent-radius separation while
	# leaning and pecking. These match the Blender sockets and keep accessories,
	# wings, and faces from crossing neighboring bodies in the feeding pose.
	var side_z := -1.34 if index < 3 else 1.34
	var local_socket := Vector3([-1.55, 0.0, 1.55][column], 0.0, side_z)
	return FEED_PARTY_STATION_POSITION + local_socket * FEED_PARTY_STATION_SCALE


static func feed_party_route(index: int, continuous: bool = false) -> Array[Vector3]:
	var chair := chair_position(index, continuous)
	var lane_x := access_lane_x(index, continuous)
	var attendance := feed_party_attendance_position(index)
	var bypass_z := -1.55 if attendance.z < 0.0 else 1.55
	var route: Array[Vector3] = [
		Vector3(lane_x, 0.0, chair.z),
		Vector3(lane_x, 0.0, 0.0),
		Vector3(lane_x, 0.0, bypass_z),
		Vector3(attendance.x, 0.0, bypass_z),
	]
	route.append(attendance)
	return route


static func feed_party_return_route(index: int, continuous: bool = false) -> Array[Vector3]:
	var route := feed_party_route(index, continuous)
	route.reverse()
	route.append(chair_position(index, continuous))
	return route


## Campus workers use the same authored office lanes as every other hen, then
## take the connected care/operations spine and the campus exterior perimeter.
## Keeping this route deterministic makes staffed modules readable without
## introducing a second navigation authority or shortcutting through art.
static func campus_duty_position(pad_id: StringName) -> Vector3:
	match pad_id:
		&"orchard_west":
			return Vector3(20.90, 0.0, CAMPUS_COMMUTE_ORCHARD_ROUTE_Z)
		&"orchard_east":
			return Vector3(25.05, 0.0, CAMPUS_COMMUTE_ORCHARD_ROUTE_Z)
		&"creekside_west":
			return Vector3(20.90, 0.0, CAMPUS_COMMUTE_CREEKSIDE_ROUTE_Z)
		&"creekside_east":
			return Vector3(25.05, 0.0, CAMPUS_COMMUTE_CREEKSIDE_ROUTE_Z)
	return Vector3(INF, INF, INF)


static func campus_duty_face_point(pad_id: StringName) -> Vector3:
	var duty := campus_duty_position(pad_id)
	if not duty.is_finite():
		return duty
	return duty + Vector3(0.0, 0.65, 2.85)


static func campus_duty_commute_bounds() -> Rect2:
	const VISUAL_CLEARANCE := 0.70
	var start := Vector2(
		CAMPUS_COMMUTE_SPINE_X - VISUAL_CLEARANCE,
		MAIN_AISLE_Z - VISUAL_CLEARANCE,
	)
	var finish := Vector2(
		CAMPUS_COMMUTE_EAST_BYPASS_X + VISUAL_CLEARANCE,
		CAMPUS_COMMUTE_NORTH_BYPASS_Z + VISUAL_CLEARANCE,
	)
	return Rect2(start, finish - start)


static func campus_duty_outbound_route(index: int, pad_id: StringName) -> Array[Vector3]:
	var duty := campus_duty_position(pad_id)
	if not duty.is_finite():
		return []
	var chair := chair_position(index)
	var lane_x := access_lane_x(index)
	var route: Array[Vector3] = [
		Vector3(lane_x, 0.0, chair.z),
		Vector3(lane_x, 0.0, MAIN_AISLE_Z),
		Vector3(CAMPUS_COMMUTE_SPINE_X, 0.0, MAIN_AISLE_Z),
		Vector3(CAMPUS_COMMUTE_SPINE_X, 0.0, CAMPUS_COMMUTE_SPINE_ENTRY_Z),
		Vector3(CAMPUS_COMMUTE_SPINE_X, 0.0, CAMPUS_COMMUTE_NORTH_BYPASS_Z),
		Vector3(CAMPUS_COMMUTE_EAST_BYPASS_X, 0.0, CAMPUS_COMMUTE_NORTH_BYPASS_Z),
		Vector3(CAMPUS_COMMUTE_EAST_BYPASS_X, 0.0, duty.z),
	]
	route.append(duty)
	return route


static func campus_duty_return_route(index: int, pad_id: StringName) -> Array[Vector3]:
	var route := campus_duty_outbound_route(index, pad_id)
	if route.is_empty():
		return route
	route.reverse()
	route.append(chair_position(index))
	return route


func _apply_opening_story_shadow_budget() -> void:
	if _office_storytelling == null:
		return
	var archive_story := _office_storytelling.find_child("ArchiveAndIntakeStory", true, false)
	if archive_story != null:
		_apply_shadow_allowlist(archive_story, [])
	var collection_chain := _office_storytelling.find_child("VisibleEggCollectionChain", true, false)
	if collection_chain != null:
		_apply_shadow_allowlist(collection_chain, [], COLLECTION_STRUCTURAL_SHADOW_PREFIXES)
	var management_perch := _office_storytelling.find_child("RoosterManagementPerch", true, false)
	if management_perch != null:
		_apply_shadow_allowlist(
			management_perch,
			[
				"PerchRaisedFoundation",
				"ExecutivePerchDesk",
				"ExecutiveDeskLegBatch",
				"ExecutiveRoostSeat",
				"ExecutiveRoostBack",
				"ExecutiveRoostColumn",
				"ExecutiveGoldenEgg",
				"GoldenEggPlinth",
				"FlockSurveillanceCamera",
			],
		)


func _apply_shadow_allowlist(
	root_node: Node,
	exact_names: Array,
	name_prefixes: Array = [],
) -> void:
	for candidate in root_node.find_children("*", "GeometryInstance3D", true, false):
		var geometry := candidate as GeometryInstance3D
		if geometry == null:
			continue
		var geometry_name := String(geometry.name)
		var casts_shadow := geometry_name in exact_names
		if not casts_shadow:
			for prefix_value in name_prefixes:
				if geometry_name.begins_with(String(prefix_value)):
					casts_shadow = not geometry_name.ends_with("Glow")
					break
		geometry.cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if casts_shadow
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		)


## Wrappers: the implementation lives in OfficeCapacityPresenter (office_capacity_presenter.gd).

func _office_capacity_from_snapshot(snapshot: Dictionary) -> int:
	return _capacity_presenter._office_capacity_from_snapshot(snapshot)


func _active_desk_positions(capacity: int) -> Array[Vector3]:
	return _capacity_presenter._active_desk_positions(capacity)


func _apply_office_capacity_visibility(capacity: int, animate_reveal: bool = true) -> void:
	_capacity_presenter._apply_office_capacity_visibility(capacity, animate_reveal)


func _apply_office_fill_light_stage(capacity: int) -> void:
	_capacity_presenter._apply_office_fill_light_stage(capacity)


func _office_physical_presentation_state(capacity: int) -> Dictionary:
	return _capacity_presenter._office_physical_presentation_state(capacity)


func _begin_capacity_commissioning_beat(result: Dictionary) -> void:
	_capacity_presenter._begin_capacity_commissioning_beat(result)


func _set_capacity_marker_context_revealed(revealed: bool) -> void:
	_capacity_presenter._set_capacity_marker_context_revealed(revealed)


func _reveal_capacity_marker_context() -> void:
	_capacity_presenter._reveal_capacity_marker_context()


func _refresh_workstation_nameplates(snapshot: Dictionary) -> void:
	var fingerprint_parts: Array = [_office_capacity_from_snapshot(snapshot)]
	for worker_value in snapshot.get("workers", []):
		var fingerprint_worker := worker_value as Dictionary
		if not _is_worker_employed(fingerprint_worker):
			continue
		fingerprint_parts.append([
			int(fingerprint_worker.get("id", -1)),
			int(fingerprint_worker.get("desk_index", -1)),
			String(fingerprint_worker.get("name", fingerprint_worker.get("display_name", ""))),
			String(fingerprint_worker.get("career_title", "")),
		])
	var fingerprint := hash(fingerprint_parts)
	if fingerprint == _workstation_nameplate_fingerprint:
		return
	_workstation_nameplate_fingerprint = fingerprint
	var occupants: Dictionary[int, Dictionary] = {}
	for worker_value in snapshot.get("workers", []):
		var worker := worker_value as Dictionary
		if not _is_worker_employed(worker):
			continue
		var desk_index := int(worker.get("desk_index", -1))
		if desk_index >= 0 and desk_index < MAXIMUM_OFFICE_CAPACITY:
			occupants[desk_index] = {
				"name": String(worker.get("name", worker.get("display_name", "HEN %d" % (desk_index + 1)))).to_upper(),
				"role": String(worker.get("career_title", "PECKWORK HEN")).to_upper(),
			}
	var capacity := _office_capacity_from_snapshot(snapshot)
	for index in MAXIMUM_OFFICE_CAPACITY:
		var label: Label3D = _workstation_nameplates.get(index)
		if label == null:
			continue
		var occupant: Dictionary = occupants.get(index, {})
		label.text = String(occupant.get(
			"name", "VACANT PERCH" if index < capacity else "PERCH PENDING"
		))
		EnvironmentalSignageScript.refit_label(label)
		var body := label.get_parent().find_child("EmployeeNameplateTextBody", false, false) as Label3D
		if body != null:
			body.text = String(occupant.get(
				"role", "AUTHORIZED POSITION" if index < capacity else "CAPACITY HOLD"
			))
			EnvironmentalSignageScript.refit_label(body)


func _is_worker_employed(worker: Dictionary) -> bool:
	if worker.has("employed"):
		return bool(worker.get("employed", false))
	var status := StringName(String(worker.get("employment_status", "employed")))
	return int(worker.get("desk_index", -1)) >= 0 and status not in [&"applicant", &"released", &"inactive"]


func _snapshot_with_active_workers(snapshot: Dictionary) -> Dictionary:
	# The authoritative read model is already a disposable value object. Only the
	# worker rows are filtered or enriched here, so deep-copying every facility,
	# campus quote, history row, and economic filing on every tick is wasted work.
	var filtered := snapshot.duplicate()
	var active_workers: Array[Dictionary] = []
	for worker_value in snapshot.get("workers", []):
		var worker := worker_value as Dictionary
		if _is_worker_employed(worker):
			# Presentation consumers treat authoritative worker rows as immutable.
			# The filtered array is new, so retaining row references avoids cloning
			# every nested claim, temperament, bond, and action receipt each tick.
			active_workers.append(worker)
	filtered["workers"] = active_workers
	return filtered


func _workstation_visual_snapshot(active_snapshot: Dictionary) -> Dictionary:
	# WorkstationFeedback reads only this compact visual state. Returning the complete
	# economy made its presentation call retain dozens of unrelated projections.
	var visual_snapshot := {
		"strategy_id": String((active_snapshot.get("active_playbook", {}) as Dictionary).get("strategy_preset_id", "")),
		"upgrade_levels": (
			active_snapshot.get("upgrade_levels", {}) as Dictionary
		).duplicate(true),
		"routing_momentum": (
			active_snapshot.get("routing_momentum", {}) as Dictionary
		).duplicate(true),
	}
	# Feedback consumes these rows synchronously and reads them without mutation.
	var visual_workers: Array = []
	var occupied: Dictionary[int, bool] = {}
	for worker_value in active_snapshot.get("workers", []):
		var worker := worker_value as Dictionary
		visual_workers.append(worker)
		occupied[int(worker.get("desk_index", -1))] = true
	var capacity := _office_capacity_from_snapshot(active_snapshot)
	for desk_index in capacity:
		if occupied.has(desk_index):
			continue
		visual_workers.append({
			"id": -1000 - desk_index,
			"desk_index": desk_index,
			"state": ChickenState.WorkState.IDLE,
			"progress": 0.0,
			"stress": 0.0,
			"at_workstation": false,
			"assigned_lane": &"auto",
		})
	visual_snapshot["workers"] = visual_workers
	return visual_snapshot


func _routing_visual_snapshot(active_snapshot: Dictionary) -> Dictionary:
	# Build one UI-owned projection limited to dossier, queue, and personnel
	# fields. Campus, capital, contract, and economic briefing projections never
	# belong in the per-tick routing payload.
	var routing_snapshot: Dictionary = {}
	for key: String in [
		"day",
		"shift_phase",
		"routing",
		"routing_catalog",
		"claim_queue_counts",
		"claim_queue_overdue_counts",
		"claim_queue_items",
		"overdue_claims",
		"last_peck_assist",
		"peck_assists_remaining",
		"peck_assist_pending_delivery_count",
		"peck_assist_limit",
		"routing_momentum",
		"personnel_action_status",
		"personnel_action_used",
		"personnel_action_available",
		"spendable_fund_cents",
		"revenue_cents",
		"operations",
		"flock_care",
		"training_terms",
		"personnel_catalog",
		"claim_resolution_catalog",
	]:
		if active_snapshot.has(key):
			routing_snapshot[key] = active_snapshot[key]
	var routing_workers: Array[Dictionary] = []
	for worker_value in active_snapshot.get("workers", []):
		# Only estimated_crack_risk is enriched here. A shallow row copy protects
		# the authoritative row while reusing immutable nested claim/profile data.
		var worker := (worker_value as Dictionary).duplicate()
		var worker_id := int(worker.get("id", -1))
		worker["estimated_crack_risk"] = _simulation.estimated_crack_risk(worker_id)
		routing_workers.append(worker)
	routing_snapshot["workers"] = routing_workers
	routing_snapshot["egg_journey_receipts"] = _egg_journey_receipt_snapshot()
	var assignment_undo := _validated_routing_assignment_undo(active_snapshot)
	if not assignment_undo.is_empty():
		routing_snapshot["assignment_undo"] = assignment_undo
	return routing_snapshot


func _spawn_worker_view(worker_data: Dictionary, arrival_order: int = -1) -> ChickenView:
	var worker_id := int(worker_data.get("id", -1))
	var worker_index := int(worker_data.get("desk_index", -1))
	if worker_id < 0 or worker_index < 0 or worker_index >= MAXIMUM_OFFICE_CAPACITY:
		return null
	if _worker_views.has(worker_id):
		var existing: ChickenView = _worker_views[worker_id]
		existing.apply_snapshot(worker_data)
		return existing
	# A worker ID must own at most one visible ChickenView across both lifecycle
	# registries. This defensive edge covers a restore or rapid roster reversal
	# arriving before the old departure route has emitted its completion signal.
	if _departing_worker_views.has(worker_id):
		var stale_departure := _departing_worker_views.get(worker_id) as ChickenView
		_departing_worker_views.erase(worker_id)
		if stale_departure != null and is_instance_valid(stale_departure):
			stale_departure.visible = false
			stale_departure.set_physics_process(false)
			stale_departure.queue_free()
	var view := ChickenViewScript.new() as ChickenView
	view.set_reduced_motion(_prefers_reduced_motion())
	view.configure(worker_data)
	_workers_node.add_child(view)
	view.set_presentation_update_rate_hz(_worker_presentation_rate_hz)
	view.set_route_progress_held(_worker_routes_should_hold())
	view.feed_party_attendance_ready.connect(_on_feed_party_attendance_ready)
	view.feed_party_attendance_completed.connect(_on_feed_party_attendance_completed)
	view.workstation_presence_changed.connect(_on_worker_workstation_presence_changed)
	view.office_departure_completed.connect(_on_worker_departure_completed.bind(view))
	view.management_selection_requested.connect(_on_world_worker_selected)
	view.work_peck_contact.connect(_on_work_peck_contact)
	view.priority_peck_contact.connect(_on_priority_peck_contact)
	view.lay_release_reached.connect(_on_lay_release_reached)
	var is_cont := _simulation != null and _simulation.continuous_economy_mode
	view.assign_office_route(
		entry_position(worker_index),
		chair_position(worker_index, is_cont),
		break_position(worker_index),
		arrival_route(worker_index, is_cont),
		wellness_route(worker_index, is_cont),
		_worker_views.size() if arrival_order < 0 else arrival_order,
	)
	view.configure_break_interaction(
		break_interaction_kind(worker_index),
		break_interaction_face_point(worker_index),
	)
	_worker_views[worker_id] = view
	view.set_management_focus(
		worker_id == _intent_focus_worker_id,
		_intent_focus_worker_id >= 0,
	)
	if _dispatch_lane != &"":
		view.set_dispatch_candidate(
		_dispatch_candidate_for(worker_id).size() > 0,
		worker_id == _dispatch_recommended_worker_id,
		_dispatch_lane,
		)
	_simulation.set_worker_at_workstation(worker_id, view.is_seated_at_workstation())
	if _camera_controller != null:
		_camera_controller.register_worker(worker_id, view)
	return view


func _reconcile_worker_views(snapshot: Dictionary) -> void:
	var employed_by_id: Dictionary[int, Dictionary] = {}
	var arrival_order := 0
	for worker_value in snapshot.get("workers", []):
		var worker := worker_value as Dictionary
		if not _is_worker_employed(worker):
			continue
		var worker_id := int(worker.get("id", -1))
		if _predator_removed_worker_ids.has(worker_id):
			continue
		employed_by_id[worker_id] = worker
		if not _worker_views.has(worker_id):
			_spawn_worker_view(worker, arrival_order)
		arrival_order += 1
	for worker_id in _worker_views.keys().duplicate():
		if not employed_by_id.has(worker_id):
			_begin_worker_departure(int(worker_id))


func _begin_worker_departure(worker_id: int) -> void:
	var view: ChickenView = _worker_views.get(worker_id)
	_campus_worker_assignments.erase(worker_id)
	_campus_worker_pads.erase(worker_id)
	if view == null or not is_instance_valid(view):
		_worker_views.erase(worker_id)
		return
	_worker_views.erase(worker_id)
	_departing_worker_views[worker_id] = view
	_simulation.set_worker_at_workstation(worker_id, false)
	if _camera_controller != null:
		_camera_controller.unregister_worker(worker_id)
	var is_cont := _simulation != null and _simulation.continuous_economy_mode
	view.depart_office(departure_route(view.desk_index, is_cont))


func _on_worker_departure_completed(worker_id: int, view: ChickenView) -> void:
	_departing_worker_views.erase(worker_id)
	if view != null and is_instance_valid(view):
		view.queue_free()


## Debug showcase: press F once the office has active employees. It exercises
## the live ChickenView asset and leaves normal simulation pacing unchanged
## until explicitly requested.
func _trigger_predator_debug_encounter() -> void:
	if _predator_encounter == null:
		return
	var is_cont := _simulation != null and _simulation.continuous_economy_mode
	for worker_id in _worker_views.keys():
		var worker_view := _worker_views[worker_id] as ChickenView
		if (
			worker_view != null
			and is_instance_valid(worker_view)
			and not worker_view.has_campus_duty_assignment()
		):
			var desk_index := worker_view.desk_index
			if _predator_encounter.play(
				worker_view,
				entry_position(desk_index),
				arrival_route(desk_index, is_cont),
				departure_route(desk_index, is_cont),
			):
				return


func _on_predator_victim_carried_away(worker_id: int) -> void:
	_predator_removed_worker_ids[worker_id] = true
	_worker_views.erase(worker_id)
	_campus_worker_assignments.erase(worker_id)
	_campus_worker_pads.erase(worker_id)
	_simulation.set_worker_at_workstation(worker_id, false)
	if _camera_controller != null:
		_camera_controller.unregister_worker(worker_id)


func _on_predator_victim_captured(worker_id: int, threat_origin: Vector3) -> void:
	# The victim is already clamped to the fox; every remaining live employee
	# gets its own deterministic scatter route away from that point.
	for remaining_worker_id in _worker_views.keys():
		if remaining_worker_id == worker_id:
			continue
		var worker_view := _worker_views[remaining_worker_id] as ChickenView
		if worker_view != null and is_instance_valid(worker_view):
			worker_view.begin_predator_panic(threat_origin)


func _process(delta: float) -> void:
	_hud_measure_elapsed += delta
	if _hud_measure_elapsed >= 0.5:
		_hud_measure_elapsed = 0.0
		_measure_live_hud_canvas()
	# Browsers can occasionally swallow a key-up when focus moves outside the
	# canvas. Never leave the explain hold or its temporary pause latched.
	if _explain_mode_active and not Input.is_action_pressed(&"explain_mode"):
		_end_explain_mode()
	_sync_held_confirmation_presentation()
	_process_breakroom_life(delta)
	_process_hen_social(delta)
	_process_fund_counter(delta)
	_process_route_settlement_handoff(delta)
	_process_fund_credit_chip_pool(delta)
	_process_auxiliary_settlement_chip_pool(delta)
	_process_egg_fleck_pool(delta)
	if (
		_character_dialogue_ui != null
		and _character_dialogue_ui.has_blocking_dialogue()
	):
		_hold_clock_for_character_dialogue()
	else:
		_try_restore_character_dialogue_clock()
	_sync_worker_route_progress_hold()
	var blocking_surface_open := _blocking_management_surface_open()
	_apply_live_hud_presentation(_simulation.continuous_economy_mode)
	if _top_hud_panel != null:
		_top_hud_panel.visible = not blocking_surface_open
	if _speed_control != null:
		_speed_control.visible = true
	if _flockwatch_toggle != null:
		_flockwatch_toggle.visible = not blocking_surface_open and not _simulation.continuous_economy_mode
	if _routing_ui != null:
		_routing_ui.visible = not blocking_surface_open and not _flockwatch_open
	if _character_dialogue_ui != null:
		# A Priority Peck result is a brief, player-caused consequence beat. Queue
		# ambient floor chat behind it so the dossier and world response remain the
		# only competing signals; the unchanged aside resumes as soon as the bounded
		# hold ends.
		var priority_result_visible := (
			_priority_peck_result_hold_worker_id >= 0
			and Time.get_ticks_msec() < _priority_peck_result_hold_until_msec
		)
		_character_dialogue_ui.set_suspended(
			blocking_surface_open or _flockwatch_open or priority_result_visible
		)
	_status_toast_presenter.process(blocking_surface_open)


func _process_hen_social(delta: float, capture_start: bool = false) -> void:
	if _hen_social_ui == null or _management_camera == null:
		return
	for view_value in _worker_views.values():
		(view_value as ChickenView).set_social_attention(Vector3.ZERO, 0.0, false)
	var blocked := _blocking_management_surface_open() or _flockwatch_open
	blocked = blocked or (_character_dialogue_ui != null and _character_dialogue_ui.is_presenting())
	blocked = blocked or _simulation.shift_phase != DepartmentSimulation.ShiftPhase.RUNNING
	if blocked:
		_hen_social_ui.hide()
		return
	var eligible: Array[Dictionary] = []
	var extent := get_viewport().get_visible_rect().size
	for value in _hen_social_workers:
		var worker := value as Dictionary
		var view := _worker_views.get(int(worker.id)) as ChickenView
		if not bool(worker.get("employed", false)) or view == null or not view.social_present():
			continue
		var point := view.global_position + Vector3.UP
		var in_conversation := not _hen_social.current.is_empty() and int(worker.id) in [int(_hen_social.current.first_id), int(_hen_social.current.second_id)]
		if _management_camera.is_position_behind(point) and not in_conversation:
			continue
		var screen := _management_camera.unproject_position(point)
		if not in_conversation and not Rect2(Vector2(0.0, 130.0), extent - Vector2(0.0, 240.0)).has_point(screen):
			continue
		eligible.append({"id": worker.id, "name": worker.name, "stress": worker.get("stress", 0.0), "position": view.global_position, "ready": view.social_available(), "relationships": worker.get("relationships", []), "partner_id": worker.get("partnership_partner_id", -1)})
	var advancing := _clock.speed_index > 0
	_hen_social.advance(delta if advancing else 0.0, eligible, advancing or capture_start)
	if _hen_social.current.is_empty():
		_hen_social_ui.hide()
		return
	var beat := _hen_social.current
	var first := _worker_views.get(int(beat.first_id)) as ChickenView
	var second := _worker_views.get(int(beat.second_id)) as ChickenView
	var replying := _hen_social.elapsed >= HenSocialDirector.REPLY_AT
	var envelope := smoothstep(0.0, 0.4, _hen_social.elapsed) * (1.0 - smoothstep(7.5, 8.0, _hen_social.elapsed))
	first.set_social_attention(second.global_position, envelope if first.social_available() else 0.0, not replying)
	second.set_social_attention(first.global_position, envelope if second.social_available() else 0.0, replying)
	var speaker := second if replying else first
	var speaker_point := speaker.global_position + Vector3.UP * 1.7
	var speaker_screen := _management_camera.unproject_position(speaker_point)
	# Camera/layout transitions may briefly project a perch outside the screen.
	# Hide its caption, but keep the bounded exchange and paused reading position.
	if _management_camera.is_position_behind(speaker_point) or not Rect2(Vector2.ZERO, extent).has_point(speaker_screen):
		_hen_social_ui.hide()
		return
	var avoid := _flockwatch_toggle.get_global_rect() if _flockwatch_toggle != null and _flockwatch_toggle.visible else Rect2()
	_hen_social_ui.present(beat, replying, speaker_screen, extent, avoid)


func _process_breakroom_life(delta: float) -> void:
	if (
		_breakroom_cooler_bubbles.is_empty()
		and _breakroom_coffee_steam.is_empty()
		and _breakroom_lounge_pouf == null
	):
		return
	var reduced_motion := _prefers_reduced_motion()
	if not reduced_motion:
		_breakroom_life_elapsed += delta * _animation_speed_multiplier

	var water_active := _breakroom_activity_active(0, &"water")
	var coffee_active := _breakroom_activity_active(1, &"coffee")
	var lounge_active := _breakroom_activity_active(2, &"lounge")
	var browse_active := _breakroom_activity_active(3, &"browse")
	var bulletin_active := _breakroom_activity_active(4, &"bulletin")

	# The jug is never visually frozen: slow bubbles establish that it contains
	# water, while an active visit adds a small acceleration at the dispenser.
	for bubble_index in _breakroom_cooler_bubbles.size():
		var bubble := _breakroom_cooler_bubbles[bubble_index]
		if bubble == null or not is_instance_valid(bubble):
			continue
		var bubble_progress := fmod(
			_breakroom_life_elapsed * (0.13 if not water_active else 0.24)
			+ bubble_index * 0.24,
			1.0,
		)
		bubble.position.y = 1.04 + bubble_progress * 0.43
		bubble.position.x = -11.05 + sin(_breakroom_life_elapsed * 0.66 + bubble_index) * 0.055
		var bubble_scale := 0.70 + bubble_progress * 0.38
		bubble.scale = Vector3(0.045, 0.055, 0.045) * bubble_scale

	for steam_index in _breakroom_coffee_steam.size():
		var steam := _breakroom_coffee_steam[steam_index]
		if steam == null or not is_instance_valid(steam):
			continue
		steam.visible = coffee_active
		if not coffee_active:
			continue
		var steam_progress := fmod(
			_breakroom_life_elapsed * 0.31 + steam_index * 0.34,
			1.0,
		)
		steam.position = Vector3(
			-10.98 + sin(_breakroom_life_elapsed * 0.72 + steam_index) * 0.055,
			1.70 + steam_progress * 0.48,
			-2.35 + cos(_breakroom_life_elapsed * 0.48 + steam_index) * 0.025,
		)
		var steam_scale := 0.58 + steam_progress * 0.62
		steam.scale = Vector3(
			0.055 * steam_scale,
			0.14 * (0.72 + steam_progress),
			0.055 * steam_scale,
		)

	if _breakroom_lounge_pouf != null and is_instance_valid(_breakroom_lounge_pouf):
		var pouf_target_y := (
			0.78 + sin(_breakroom_life_elapsed * 1.45) * 0.018
			if lounge_active else
			1.0
		)
		_breakroom_lounge_pouf.scale.y = lerpf(
			_breakroom_lounge_pouf.scale.y,
			pouf_target_y,
			minf(1.0, delta * 4.8),
		)
		var pouf_compression := 1.0 - _breakroom_lounge_pouf.scale.y
		_breakroom_lounge_pouf.scale.x = 1.0 + pouf_compression * 0.11
		_breakroom_lounge_pouf.scale.z = 1.0 + pouf_compression * 0.11
		_breakroom_lounge_pouf.position.y = (
			_breakroom_lounge_pouf_rest_y - pouf_compression * 0.055
		)

	# Once Dot picks up the magazine, the table copy disappears. Returning it on
	# departure makes the interaction read as a complete prop lifecycle.
	if _breakroom_magazine != null:
		_breakroom_magazine.visible = not browse_active
	if _breakroom_magazine_pages != null:
		_breakroom_magazine_pages.visible = not browse_active

	for leaf_index in _breakroom_plant_leaves.size():
		var leaf := _breakroom_plant_leaves[leaf_index]
		if leaf == null or not is_instance_valid(leaf):
			continue
		var rest_rotation := _breakroom_plant_leaf_rest_rotations[leaf_index]
		leaf.rotation = rest_rotation
		if not reduced_motion:
			leaf.rotation.z += sin(_breakroom_life_elapsed * 0.72 + leaf_index * 0.84) * 0.025

	for note_index in _breakroom_pinned_notes.size():
		var note := _breakroom_pinned_notes[note_index]
		if note == null or not is_instance_valid(note):
			continue
		note.rotation.x = 0.0
		if bulletin_active and not reduced_motion:
			note.rotation.x = sin(_breakroom_life_elapsed * 1.35 + note_index * 0.72) * 0.018


func _breakroom_activity_active(worker_id: int, activity_kind: StringName) -> bool:
	if not _worker_views.has(worker_id):
		return false
	var worker_view := _worker_views[worker_id] as ChickenView
	return (
		worker_view != null
		and is_instance_valid(worker_view)
		and worker_view.break_interaction_kind_name() == activity_kind
		and worker_view.break_interaction_active()
	)


func _record_status_copy(copy: String, publish_flockwatch_diagnostic := true) -> void:
	_ticker_last_text = copy
	if copy.is_empty():
		return
	if _status_history.is_empty() or _status_history[0] != copy:
		_status_history.push_front(copy)
		if _status_history.size() > STATUS_HISTORY_LIMIT:
			_status_history.resize(STATUS_HISTORY_LIMIT)
	_refresh_status_history_presentation()
	if _flockwatch_navigation != null:
		_flockwatch_navigation.set_last_feedback(copy)
	if publish_flockwatch_diagnostic and _flockwatch_open and _simulation != null:
		_publish_web_diagnostic_state(_simulation.snapshot())


func _publish_status_copy(
	copy: String,
	publish_flockwatch_diagnostic := true,
	accessible_copy := "",
) -> void:
	if _ticker_label == null or _ticker_panel == null:
		return
	var incoming_semantic := accessible_copy if not accessible_copy.is_empty() else copy
	var now_msec := Time.get_ticks_msec()
	_ticker_label.text = copy
	_ticker_label.tooltip_text = incoming_semantic
	_ticker_label.accessibility_name = incoming_semantic
	_ticker_label.set_meta("accessible_text", incoming_semantic)
	_ticker_last_accessible_text = incoming_semantic
	_ticker_last_publish_msec = now_msec
	_record_status_copy(copy, publish_flockwatch_diagnostic)
	if _blocking_management_surface_open() or _flockwatch_open:
		_status_toast_presenter.hide_toast(false)
		return
	var semantic_copy := incoming_semantic
	if _should_preserve_priority_toast(copy, now_msec):
		_ticker_label.text = _ticker_visible_copy
		semantic_copy = (
			_ticker_visible_accessible_text
			if not _ticker_visible_accessible_text.is_empty() else
			_ticker_visible_copy
		)
	elif not copy.is_empty() and _should_present_status_toast(copy):
		_ticker_panel.visible = true
		_ticker_visible_copy = copy
		_ticker_visible_accessible_text = incoming_semantic
		_ticker_shown_at_msec = now_msec
		_ticker_hide_at_msec = now_msec + _status_toast_hold_msec()
	else:
		_status_toast_presenter.hide_toast(false)
	_ticker_label.tooltip_text = semantic_copy
	_ticker_label.accessibility_name = semantic_copy
	_ticker_label.set_meta("accessible_text", semantic_copy)


func _publish_economic_action_hold(
	visible_scope: String,
	next_action: String,
	reason: String,
	accessible_scope := "",
) -> void:
	var normalized_scope := visible_scope.strip_edges().to_upper()
	if normalized_scope.is_empty():
		normalized_scope = "ACTION"
	var normalized_action := next_action.strip_edges().to_upper()
	if normalized_action.is_empty():
		normalized_action = "REVIEW TERMS"
	var semantic_scope := accessible_scope.strip_edges()
	if semantic_scope.is_empty():
		semantic_scope = normalized_scope.to_lower().capitalize()
	var semantic_reason := reason.strip_edges()
	if semantic_reason.is_empty():
		semantic_reason = "Review the current terms and choose an available action."
	var semantic_copy := "%s held. %s" % [semantic_scope, semantic_reason]
	if semantic_reason.to_lower().begins_with(("%s held" % semantic_scope).to_lower()):
		semantic_copy = semantic_reason
	var compact_copy := "%s HELD  ·  %s" % [normalized_scope, normalized_action]
	_present_management_action_hold(compact_copy, semantic_copy)
	_publish_status_copy(
		compact_copy,
		true,
		semantic_copy,
	)


func _present_management_action_hold(copy: String, detail: String) -> void:
	if _held_confirmation_open() or _flockwatch_open:
		return
	if _capital_blueprint_ui != null and bool(_capital_blueprint_ui.call("is_open")):
		_capital_blueprint_ui.call("present_action_hold", copy, detail)
	elif _campus_expansion_ui != null and bool(_campus_expansion_ui.call("is_open")):
		_campus_expansion_ui.call("present_action_hold", copy, detail)
	elif _campus_portfolio_ui != null and bool(_campus_portfolio_ui.call("is_open")):
		_campus_portfolio_ui.call("present_action_hold", copy, detail)


func _yield_transient_feedback_to(surface: StringName) -> void:
	var toast_visible := (
		_ticker_panel != null
		and _ticker_panel.visible
		and not _ticker_visible_copy.is_empty()
	)
	var toast_copy := _ticker_visible_copy if toast_visible else ""
	if _ticker_panel != null:
		_ticker_panel.visible = false
	_ticker_visible_copy = ""
	if _ticker_label != null and not _ticker_last_text.is_empty():
		_ticker_label.text = _ticker_last_text
	var action_feedback_visible := (
		not _active_action_outcome_panels.is_empty()
		or bool(_latest_action_outcome_receipt.get("visible", false))
	)
	var retired_action_panels := (
		_retire_action_outcome_receipts(surface, false)
		if action_feedback_visible else
		0
	)
	_latest_notification_handoff = {
		"surface": String(surface),
		"toast_retired": toast_visible,
		"toast_copy": toast_copy,
		"toast_priority": (
			String(_status_priority(toast_copy))
			if not toast_copy.is_empty() else
			""
		),
		"action_feedback_retired": action_feedback_visible,
		"retired_action_panel_count": retired_action_panels,
	}


func _on_status_history_toggled(expanded: bool) -> void:
	_status_history_expanded = expanded
	_refresh_status_history_presentation()


func _refresh_status_history_presentation() -> void:
	if _status_history_label == null or _status_history_toggle == null:
		return
	var recent_count := mini(5, _status_history.size())
	var can_expand := recent_count > 0
	_status_history_toggle.disabled = not can_expand
	_status_history_toggle.set_pressed_no_signal(_status_history_expanded and can_expand)
	if not can_expand:
		_status_history_toggle.text = "SHIFT RECORD · EMPTY"
	elif _status_history_expanded:
		_status_history_toggle.text = "HIDE SHIFT RECORD · %d" % recent_count
	else:
		_status_history_toggle.text = "SHOW SHIFT RECORD · %d" % recent_count
	_status_history_label.visible = _status_history_expanded and can_expand
	var lines: Array[String] = ["RECENT SHIFT RECORD"]
	for entry: String in _status_history.slice(0, recent_count):
		lines.append("- [%s] %s" % [_status_priority_label(entry), entry])
	_status_history_label.text = "\n".join(lines)


func _status_priority(copy: String) -> StringName:
	var normalized := copy.to_upper()
	for marker: String in [
		"HELD", "LOCKED", "UNAVAILABLE", "REQUIRED", "INCOMPLETE", "FAILED",
		"ERROR", "OVERDUE", "DEFICIT", "ARREARS", "WARNING",
		"CRACKED", "INCIDENT", "RECOVERY",
	]:
		if marker in normalized:
			return &"action"
	# Dismissing the coach is a confirmation, not an achievement: it must not
	# hold the lane against the player's next action receipt.
	if "COACH FILED AWAY" in normalized:
		return &"routine"
	for marker: String in [
		"SHIFT COMPLETE", "MILESTONE", "COMMENDATION", " APPROVED",
		"BREAK EVEN",
		" AUTHORIZED", " COMMISSIONED", " FILED", " INSTALLED", " PURCHASED",
		" FUNDED", " RECRUITED", " DELIVERED", " COLLECTED", " STOCKED",
		"INSPECTION COMPLETE", " RESTORED", "FIRST CLUTCH",
	]:
		if marker in normalized:
			return &"milestone"
	return &"routine"


func _status_priority_label(copy: String) -> String:
	match _status_priority(copy):
		&"action":
			return "ACTION"
		&"milestone":
			return "MILESTONE"
		_:
			return "ROUTINE"


func _status_priority_rank(copy: String) -> int:
	match _status_priority(copy):
		&"action":
			return 3
		&"milestone":
			return 2
		_:
			return 1


func _should_present_status_toast(copy: String) -> bool:
	# Pause and speed state already have authoritative, always-visible controls in
	# the top HUD. Repeating them in the floor toast creates a second reading
	# target without adding information. They are still recorded in Shift Record
	# and exposed through the live HUD/accessibility summary.
	if _status_is_hud_clock_echo(copy):
		return false
	match String(_player_preferences.get("notice_level", "all")):
		"priority":
			return _status_priority(copy) != &"routine"
		"archive_only":
			return false
		_:
			return true


func _status_is_hud_clock_echo(copy: String) -> bool:
	var normalized := copy.strip_edges().to_upper()
	return (
		normalized.begins_with("SHIFT PAUSED.")
		or normalized.begins_with("SHIFT RUNNING AT ")
	)


func _status_toast_hold_msec() -> int:
	match String(_player_preferences.get("notice_duration", "standard")):
		"brief":
			return 2800
		"extended":
			return 9000
		_:
			return STATUS_TOAST_HOLD_MSEC


func _should_preserve_priority_toast(incoming_copy: String, now_msec: int) -> bool:
	var current_rank := _status_priority_rank(_ticker_visible_copy)
	var incoming_rank := _status_priority_rank(incoming_copy)
	return (
		_ticker_panel != null
		and _ticker_panel.visible
		and not _ticker_visible_copy.is_empty()
		and now_msec < _ticker_hide_at_msec
		and (
			current_rank > incoming_rank
			# Give one earned receipt time to read. New warnings still interrupt;
			# overlapping rewards remain in the record and on their actual desks.
			or (current_rank == 2 and incoming_rank == 2
				and now_msec - _ticker_shown_at_msec < 1800
				and not _status_same_receipt_kind(_ticker_visible_copy, incoming_copy))
		)
	)


## A newer receipt of the same kind ("FIT RESTORED  ·  ...") is an update of
## the one on screen, so it replaces it instead of waiting behind it.
func _status_same_receipt_kind(current_copy: String, incoming_copy: String) -> bool:
	var current_head := current_copy.get_slice("·", 0).strip_edges()
	var incoming_head := incoming_copy.get_slice("·", 0).strip_edges()
	return (
		not current_head.is_empty()
		and current_head.length() < current_copy.strip_edges().length()
		and current_head == incoming_head
	)


func _blocking_management_surface_open() -> bool:
	return _nonconfirmation_management_surface_open() or _held_confirmation_open()


func _worker_routes_should_hold() -> bool:
	# Art captures deliberately stage routes against a stopped simulation clock,
	# and Feed Party deliberately owns its own real-time attendance sequence.
	if _feed_party_active:
		return false
	return (
		_clock != null
		and (_clock.speed_index == 0 or _clock.interaction_hold_active())
	)


func _sync_worker_route_progress_hold() -> void:
	var held := _worker_routes_should_hold()
	var shift_pace := (
		maxf(1.0, _clock.effective_multiplier())
		if _clock != null and not _feed_party_active
		else 1.0
	)
	if _office_storytelling != null:
		_office_storytelling.set_collection_time_scale(shift_pace)
	for view_value: Variant in _worker_views.values():
		var worker_view := view_value as ChickenView
		if worker_view != null and is_instance_valid(worker_view):
			worker_view.set_route_progress_held(held)
			worker_view.set_route_time_scale(shift_pace)
	for view_value: Variant in _departing_worker_views.values():
		var departing_view := view_value as ChickenView
		if departing_view != null and is_instance_valid(departing_view):
			departing_view.set_route_progress_held(held)
			departing_view.set_route_time_scale(shift_pace)


func _nonconfirmation_management_surface_open() -> bool:
	return (
		(_flock_ties_ui != null and _flock_ties_ui.visible)
		or (_decision_host != null and _decision_host.visible)
		or (_day_review_scrim != null and _day_review_scrim.visible)
		or (_settings_ui != null and _settings_ui.visible)
		or (_capital_blueprint_ui != null and _capital_blueprint_ui.visible)
		or (_campus_portfolio_ui != null and _campus_portfolio_ui.visible)
		or (_campus_expansion_ui != null and _campus_expansion_ui.visible)
		or (_commissioning_reveal_ui != null and _commissioning_reveal_ui.visible)
		or (_campus_portfolio_reveal_ui != null and _campus_portfolio_reveal_ui.visible)
	)


func _held_confirmation_open() -> bool:
	if get_tree() == null:
		return false
	for node: Node in get_tree().get_nodes_in_group(&"held_confirmation_dialogs"):
		var dialog := node as ConfirmationDialog
		if dialog != null and is_ancestor_of(dialog) and dialog.visible:
			return true
	return false


## A held confirmation deliberately makes its non-destructive return the global
## action. The irreversible filing remains visible beside it, but a remote or
## assistive "activate next" request may never confirm a permanent choice.
func _active_held_confirmation_primary_action_state() -> Dictionary:
	if get_tree() == null:
		return {}
	for node: Node in get_tree().get_nodes_in_group(&"held_confirmation_dialogs"):
		var dialog := node as ConfirmationDialog
		if dialog == null or not is_ancestor_of(dialog) or not dialog.visible:
			continue
		var safe_return := dialog.get_cancel_button()
		if safe_return == null or not safe_return.is_visible_in_tree():
			return {}
		var copy := safe_return.text.strip_edges()
		return {
			"copy": copy,
			"visible_label": copy,
			"action_id": "held_confirmation_safe_return",
			"actionable": not safe_return.disabled,
			"semantic_icon": String(safe_return.get_meta(
				"semantic_icon",
				"safe_return_arrow",
			)),
			"icon_visible": safe_return.icon != null,
			"accessible_text": (
				"Safe return: %s. No change occurs; the permanent filing remains unconfirmed."
				% copy
			),
		}
	return {}


func _focus_active_held_confirmation_safe_return() -> bool:
	if get_tree() == null:
		return false
	for node: Node in get_tree().get_nodes_in_group(&"held_confirmation_dialogs"):
		var dialog := node as ConfirmationDialog
		if dialog == null or not is_ancestor_of(dialog) or not dialog.visible:
			continue
		var safe_return := dialog.get_cancel_button()
		if (
			safe_return == null
			or safe_return.disabled
			or not safe_return.is_visible_in_tree()
		):
			return false
		safe_return.grab_focus()
		_pulse_action_target(safe_return)
		return true
	return false


func _sync_held_confirmation_presentation() -> void:
	if _held_confirmation_scrim == null:
		return
	if _held_confirmation_scrim.visible == _held_confirmation_open():
		return
	_on_interaction_safety_presentation_changed()


func _routing_confirmation_open() -> bool:
	return (
		_routing_ui != null
		and bool(_routing_ui.has_held_confirmation())
	)


func _refresh_floor_input_context(snapshot: Dictionary = {}) -> void:
	var nonconfirmation_surface_blocked := (
		_flockwatch_open or _nonconfirmation_management_surface_open()
	)
	var routing_confirmation_open := _routing_confirmation_open()
	var surface_blocked := (
		nonconfirmation_surface_blocked or _held_confirmation_open()
	)
	if _character_dialogue_ui != null:
		_character_dialogue_ui.set_suspended(surface_blocked)
	var dialogue_blocked: bool = (
		_character_dialogue_ui != null
		and _character_dialogue_ui.is_blocking()
	)
	var blocked: bool = surface_blocked or dialogue_blocked
	if _camera_controller != null:
		_camera_controller.set_process_input(not blocked)
		_camera_controller.set_process_unhandled_input(not blocked)
		if blocked:
			_camera_controller.call("_clear_navigation_inputs")
			_camera_controller.clear_context_hover()
	if _routing_ui != null:
		_routing_ui.set_interaction_enabled(
			not dialogue_blocked
			and not nonconfirmation_surface_blocked
			and (not surface_blocked or routing_confirmation_open)
			and _simulation != null
			and _simulation.shift_phase == DepartmentSimulation.ShiftPhase.RUNNING
		)
	# Surface visibility can change after the clock signal has already fired. Keep
	# the global clock's pause owner and next action synchronized with the surface
	# that currently owns input.
	_refresh_speed_button_copy(snapshot)


func _apply_live_hud_presentation(compact: bool) -> void:
	if _compact_live_hud_applied == compact:
		return
	_compact_live_hud_applied = compact
	if _top_hud_panel != null:
		_top_hud_panel.offset_bottom = (
			FIRST_CLUTCH_HUD_HEIGHT if compact else LIVE_HUD_HEIGHT
		)
	if _shift_objective_row != null:
		_shift_objective_row.visible = not compact
	if _opening_header_goal != null:
		_opening_header_goal.visible = compact and _opening_egg_slots.visible
		_live_title_label.visible = not _opening_header_goal.visible
	var routing_top := FIRST_CLUTCH_ROUTING_TOP if compact else LIVE_ROUTING_TOP
	if _routing_ui != null:
		_routing_ui.set_top_inset(routing_top)
	if _flockwatch_panel != null:
		_flockwatch_panel.offset_top = routing_top + 52.0
	if _camera_controller != null and _intent_focus_worker_id >= 0:
		var zoomed_worker := _camera_controller.camera_mode() == "worker_focus"
		_camera_controller.set_safe_viewport_insets(
			0.0,
			FLOCKWATCH_DRAWER_SAFE_RIGHT if _flockwatch_open else 0.0,
			maxf(104.0, _live_hud_routing_top() + 8.0) if zoomed_worker else 0.0,
			(300.0 if compact else 250.0) if zoomed_worker else 0.0,
		)
	_refresh_flockwatch_toggle_layout()
	_apply_physical_hud_layout()


func _measure_live_hud_canvas() -> void:
	if _top_hud_panel == null:
		return
	# Canvas-items stretch can letterbox the physical window. UI geometry uses
	# the logical visible rect, not the root viewport's render-target pixels.
	var viewport_size := get_viewport().get_visible_rect().size
	var physical_size := Vector2(DisplayServer.window_get_size())
	if DisplayServer.get_name() == "headless":
		physical_size = viewport_size
	if OS.has_feature("web"):
		var css_size: Variant = JavaScriptBridge.eval("(() => { const c = document.querySelector('canvas'); if (!c) return ''; const r = c.getBoundingClientRect(); return JSON.stringify([r.width, r.height]); })()", true)
		if css_size is String and not css_size.is_empty():
			var dimensions: Variant = JSON.parse_string(css_size)
			if dimensions is Array and dimensions.size() == 2:
				physical_size = Vector2(float(dimensions[0]), float(dimensions[1]))
	var ratio := minf(physical_size.x / maxf(1.0, viewport_size.x), physical_size.y / maxf(1.0, viewport_size.y))
	var is_compact := not _simulation.continuous_economy_mode and (physical_size.x < 1100.0 or ratio < 0.82)
	var layout_key := "%d|%d|%d|%d|%.2f|%s" % [roundi(physical_size.x), roundi(physical_size.y), roundi(viewport_size.x), roundi(viewport_size.y), float(_player_preferences.get("ui_scale", 1.0)), str(_compact_live_hud_applied)]
	if layout_key == _hud_layout_key:
		return
	_hud_layout_key = layout_key
	_hud_canvas_ratio = clampf(ratio, 0.4, 2.0)
	_compact_physical_hud = is_compact
	_apply_physical_hud_layout()


func _live_hud_routing_top() -> float:
	return _top_hud_panel.offset_bottom + 8.0 if _compact_physical_hud and _top_hud_panel != null else (FIRST_CLUTCH_ROUTING_TOP if _compact_live_hud_applied else LIVE_ROUTING_TOP)


func _apply_physical_hud_layout() -> void:
	if _top_hud_panel == null or _shift_objective_row == null:
		return
	var compact := _compact_physical_hud
	var first_clutch := _compact_live_hud_applied
	var interface_scale := float(_player_preferences.get("ui_scale", 1.0))
	var readable_scale := interface_scale / _hud_canvas_ratio if compact else interface_scale
	var target_height := ceilf(44.0 / _hud_canvas_ratio) if compact else 32.0
	if _hud_controls_row != null and _hud_top_bar != null:
		_hud_controls_row.visible = compact
		var controls_parent := _hud_controls_row if compact else _hud_top_bar
		if _speed_control.get_parent() != controls_parent:
			_settings_button.reparent(controls_parent, false)
			_speed_control.reparent(controls_parent, false)
			if compact:
				controls_parent.move_child(_speed_control, 0)
		_speed_control.size_flags_horizontal = Control.SIZE_EXPAND_FILL if compact else Control.SIZE_SHRINK_BEGIN
	_top_hud_panel.offset_bottom = (
		((84.0 if first_clutch else 128.0) + 36.0 * (interface_scale - 1.0)) / _hud_canvas_ratio if compact else
		(FIRST_CLUTCH_HUD_HEIGHT if first_clutch else LIVE_HUD_HEIGHT)
	)
	_shift_objective_row.visible = not first_clutch
	if _opening_header_goal != null:
		_opening_header_goal.visible = first_clutch and _opening_egg_slots.visible
	if _live_title_label != null:
		_live_title_label.visible = not compact and not (first_clutch and _opening_egg_slots.visible)
	for control: Control in [
		_day_label, _time_label, _revenue_label, _quota_progress_label,
		_quality_streak_label, _guidance_label, _opening_header_label, _active_playbook_button,
	]:
		if control == null:
			continue
		if not control.has_meta("hud_base_font"):
			control.set_meta("hud_base_font", control.get_meta("preference_base_font_size", control.get_theme_font_size("font_size")))
		var base_font := int(control.get_meta("hud_base_font"))
		control.add_theme_font_size_override(
			"font_size",
			roundi((maxi(16, base_font) if compact else base_font) * readable_scale),
		)
	if _settings_button != null:
		_settings_button.text = "" if compact else String(_settings_button.get_meta("compact_text", "SETTINGS  [F10]"))
		_settings_button.custom_minimum_size = Vector2(target_height if compact else 148.0, target_height)
	for index in range(1, _speed_buttons.size()):
		_speed_buttons[index].visible = not compact
	if not _speed_buttons.is_empty():
		_speed_buttons[0].custom_minimum_size = Vector2(90.0 / _hud_canvas_ratio if compact else 50.0, target_height)
	if _compact_speed_menu != null:
		_compact_speed_menu.visible = compact
		_compact_speed_menu.custom_minimum_size = Vector2(100.0 / _hud_canvas_ratio, target_height)
	if _next_moment_button != null:
		_next_moment_button.custom_minimum_size = Vector2(130.0 / _hud_canvas_ratio if compact else 130.0, target_height)
	for button: Button in [_speed_buttons[0], _compact_speed_menu, _next_moment_button]:
		button.add_theme_font_size_override("font_size", roundi(14.0 * readable_scale))
	for secondary: Control in [
		_clutch_carton_host, _directive_badge_host,
		_core_loop_host, _reward_loop_host, _rival_pulse_label,
		_consequence_icon_host, _guidance_action_chevron,
	]:
		if secondary == null:
			continue
		if compact:
			if not secondary.has_meta("hud_precompact_visible"):
				secondary.set_meta("hud_precompact_visible", secondary.visible)
			secondary.visible = false
		elif secondary.has_meta("hud_precompact_visible"):
			secondary.visible = bool(secondary.get_meta("hud_precompact_visible"))
			secondary.remove_meta("hud_precompact_visible")
	if _quota_progress != null:
		_quota_progress.custom_minimum_size.x = 158.0 if compact else 190.0
		_quota_progress.visible = not compact
	if _active_playbook_button != null:
		_active_playbook_button.custom_minimum_size.y = target_height
	if _guidance_action_button != null:
		_guidance_action_button.custom_minimum_size.y = target_height if compact else 30.0
	var routing_top := _live_hud_routing_top()
	if _routing_ui != null:
		_routing_ui.set_top_inset(routing_top)
	if _flockwatch_panel != null:
		_flockwatch_panel.offset_top = routing_top + 52.0
	_refresh_flockwatch_toggle_layout()


func _build_ui() -> void:
	var ui := CanvasLayer.new()
	ui.name = "ManagementInterface"
	add_child(ui)
	_ui_root = Control.new()
	_ui_root.name = "ManagementUIRoot"
	_ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# This full-viewport host is only a layout parent. Interactive descendants
	# keep their own STOP/PASS filters, while uncovered office pixels must reach
	# the management camera for selection, wheel zoom, and middle-drag panning.
	_ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.theme = ManagementUIThemeScript.create_theme()
	ui.add_child(_ui_root)

	_top_hud_panel = PanelContainer.new()
	_top_hud_panel.name = "LiveShiftHUD"
	_top_hud_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top_hud_panel.offset_bottom = LIVE_HUD_HEIGHT
	_top_hud_panel.add_theme_stylebox_override("panel", _panel_style(Color("1c2633"), 0.94, 0, 0))
	_ui_root.add_child(_top_hud_panel)
	var top_margin := MarginContainer.new()
	top_margin.add_theme_constant_override("margin_left", 18)
	top_margin.add_theme_constant_override("margin_right", 18)
	top_margin.add_theme_constant_override("margin_top", 6)
	top_margin.add_theme_constant_override("margin_bottom", 6)
	_top_hud_panel.add_child(top_margin)
	var top_stack := VBoxContainer.new()
	top_stack.add_theme_constant_override("separation", 4)
	top_margin.add_child(top_stack)
	var top_bar := HBoxContainer.new()
	_hud_top_bar = top_bar
	top_bar.add_theme_constant_override("separation", 12)
	top_stack.add_child(top_bar)
	var title := _make_label("PECKING ORDER", 18, Color("f4d27b"))
	title.tooltip_text = "Egg Yield Bureau management floor"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(title)
	_live_title_label = title
	_opening_header_goal = HBoxContainer.new()
	_opening_header_goal.name = "OpeningHeaderGoal"
	_opening_header_goal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_opening_header_goal.add_theme_constant_override("separation", 8)
	_opening_header_goal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_opening_header_goal.visible = false
	top_bar.add_child(_opening_header_goal)
	_opening_header_label = _make_label("FIRST 3 EGGS", 15, Color("f4d27b"))
	_opening_header_goal.add_child(_opening_header_label)
	_opening_header_slots = OpeningEggSlotsScript.new()
	_opening_header_slots.custom_minimum_size = Vector2(78, 24)
	_opening_header_slots.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_opening_header_goal.add_child(_opening_header_slots)
	_day_label = _make_label("DAY 1", 16)
	_time_label = _make_label("8:00 AM", 16)
	_revenue_label = _make_label("FEED FUND $50.00", 16, Color("9dd9a4"))
	_shift_clock_status_host = HBoxContainer.new()
	_shift_clock_status_host.name = "ShiftClockStatus"
	_shift_clock_status_host.add_theme_constant_override("separation", 12)
	top_bar.add_child(_shift_clock_status_host)
	_shift_clock_status_icon = FlockwatchIconBadgeScript.new()
	_shift_clock_status_icon.name = "ShiftClockStatusIcon"
	_shift_clock_status_icon.set_badge_size(18.0)
	_shift_clock_status_icon.configure(&"clock", Color("b8c3cc"))
	_shift_clock_status_icon.visible = false
	_shift_clock_status_icon.set_meta("semantic_icon", "clock")
	_shift_clock_status_host.add_child(_shift_clock_status_icon)
	_shift_clock_status_host.add_child(_day_label)
	_shift_clock_status_host.add_child(_time_label)
	_fund_status_host = HBoxContainer.new()
	_fund_status_host.name = "FundStatus"
	_fund_status_host.add_theme_constant_override("separation", 5)
	top_bar.add_child(_fund_status_host)
	_fund_status_icon = FlockwatchIconBadgeScript.new()
	_fund_status_icon.name = "FundStatusIcon"
	_fund_status_icon.set_badge_size(18.0)
	_fund_status_icon.configure(&"cash", Color("9dd9a4"))
	_fund_status_icon.visible = false
	_fund_status_icon.set_meta("semantic_icon", "cash")
	_fund_status_host.add_child(_fund_status_icon)
	_fund_status_host.add_child(_revenue_label)
	_update_shift_status_copy(1, "8:00 AM", 5000)
	_settings_button = Button.new()
	_settings_button.name = "OpenSettingsButton"
	_settings_button.text = "SETTINGS  [F10]"
	_settings_button.custom_minimum_size = Vector2(148.0, 32.0)
	_settings_button.icon = ManagementUIThemeScript.action_icon(&"settings")
	_settings_button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_settings_button.add_theme_constant_override("icon_separation", 3)
	_settings_button.set_meta("semantic_icon", "settings_cog")
	_settings_button.tooltip_text = "Audio, display comfort, accessibility, and remappable controls."
	_settings_button.focus_mode = Control.FOCUS_ALL
	_settings_button.pressed.connect(_on_settings_requested)
	top_bar.add_child(_settings_button)
	_update_settings_button_prompt()

	_speed_control = HBoxContainer.new()
	_speed_control.name = "SimulationSpeedControl"
	_speed_control.add_theme_constant_override("separation", 2)
	top_bar.add_child(_speed_control)
	for index in 4:
		var button := Button.new()
		button.text = ["PAUSE", "1×", "3×", "10×"][index]
		button.name = "SpeedButton_%d" % index
		button.theme_type_variation = &"SpeedButton"
		button.custom_minimum_size = Vector2(50.0, 32.0)
		button.tooltip_text = ["Pause simulation", "Normal speed", "Fast speed", "Ultra speed"][index]
		if index == 0:
			button.pressed.connect(_on_pause_requested)
		else:
			button.pressed.connect(_on_speed_button_pressed.bind(index))
		_speed_control.add_child(button)
		_speed_buttons.append(button)
	_compact_speed_menu = MenuButton.new()
	_compact_speed_menu.name = "CompactSpeedMenu"
	_compact_speed_menu.text = "PACE"
	_compact_speed_menu.custom_minimum_size = Vector2(78.0, 44.0)
	_compact_speed_menu.tooltip_text = "Choose normal, fast, or ultra speed."
	_compact_speed_menu.accessibility_name = _compact_speed_menu.tooltip_text
	_compact_speed_menu.visible = false
	for speed_index in range(1, 4):
		_compact_speed_menu.get_popup().add_item(["1× NORMAL", "3× FAST", "10× ULTRA"][speed_index - 1], speed_index)
	_compact_speed_menu.get_popup().id_pressed.connect(_on_compact_speed_selected)
	_speed_control.add_child(_compact_speed_menu)
	_next_moment_button = Button.new()
	_next_moment_button.name = "NextMomentButton"
	_next_moment_button.text = "NEXT  [4]"
	_next_moment_button.theme_type_variation = &"SpeedButton"
	_next_moment_button.custom_minimum_size = Vector2(130.0, 32.0)
	_next_moment_button.tooltip_text = "Advance safely at 10× until the next decision, shift review, or open Priority Peck window."
	_next_moment_button.accessibility_name = "%s Binding: %s." % [
		_next_moment_button.tooltip_text,
		_action_hint(NEXT_MOMENT_ACTION),
	]
	_next_moment_button.pressed.connect(_on_next_moment_pressed)
	_speed_control.add_child(_next_moment_button)
	_hud_controls_row = HBoxContainer.new()
	_hud_controls_row.name = "CompactClockControls"
	_hud_controls_row.add_theme_constant_override("separation", 12)
	_hud_controls_row.visible = false
	top_stack.add_child(_hud_controls_row)

	_shift_objective_row = HBoxContainer.new()
	_shift_objective_row.name = "ShiftObjectiveRow"
	_shift_objective_row.add_theme_constant_override("separation", 10)
	top_stack.add_child(_shift_objective_row)
	_shift_goal_status_host = HBoxContainer.new()
	_shift_goal_status_host.name = "ShiftEggGoalStatus"
	_shift_goal_status_host.add_theme_constant_override("separation", 0)
	_shift_goal_status_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shift_goal_status_host.set_meta("semantic_icon", "egg")
	_shift_goal_status_host.set_meta("shape_language", "egg=shift quota")
	_shift_objective_row.add_child(_shift_goal_status_host)
	_shift_goal_status_icon = FlockwatchIconBadgeScript.new()
	_shift_goal_status_icon.name = "ShiftEggGoalIcon"
	_shift_goal_status_icon.set_badge_size(22.0)
	_shift_goal_status_icon.configure(&"egg", Color("d9c47d"))
	_shift_goal_status_icon.set_meta("semantic_icon", "egg")
	_shift_goal_status_host.add_child(_shift_goal_status_icon)
	# Retain the named label node for compatibility and assistive semantics, but
	# let the stable egg silhouette and exact count carry the visible category.
	_shift_egg_goal_label = _make_label("", 13, Color("d9c47d"))
	_shift_egg_goal_label.name = "ShiftEggGoalLabel"
	_shift_egg_goal_label.visible = false
	_shift_egg_goal_label.tooltip_text = "Eggs laid toward this shift's goal."
	_shift_egg_goal_label.accessibility_name = "Egg goal for this shift"
	_shift_goal_status_host.add_child(_shift_egg_goal_label)
	_quota_progress = ProgressBar.new()
	_quota_progress.name = "ShiftQuotaProgress"
	_quota_progress.custom_minimum_size = Vector2(190.0, 22.0)
	_quota_progress.show_percentage = false
	_shift_objective_row.add_child(_quota_progress)
	_opening_egg_slots = OpeningEggSlotsScript.new()
	_opening_egg_slots.name = "OpeningEggSlots"
	_quota_progress.add_child(_opening_egg_slots)
	_opening_egg_slots.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_opening_egg_slots.visible = false
	_quota_progress_label = _make_label("QUOTA  ·  0 / 24", 14, Color("f3ead1"))
	_quota_progress_label.name = "ShiftQuotaReadout"
	_quota_progress_label.custom_minimum_size.x = 128.0
	_shift_objective_row.add_child(_quota_progress_label)
	_quality_streak_label = _make_label("CLEAN CLUTCH  ×0", 14, Color("9ccfc2"))
	_quality_streak_label.name = "CleanClutchCount"
	_quality_streak_label.custom_minimum_size.x = 30.0
	_shift_objective_row.add_child(_quality_streak_label)
	_clutch_carton_host = HBoxContainer.new()
	_clutch_carton_host.name = "ClutchCartonPulse"
	_clutch_carton_host.custom_minimum_size.x = 55.0
	_clutch_carton_host.add_theme_constant_override("separation", 1)
	_clutch_carton_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clutch_carton_host.tooltip_text = "Clean-clutch reward track: 2 / 4 / 8."
	_shift_objective_row.add_child(_clutch_carton_host)
	for threshold in [2, 4, 8]:
		var clutch_icon := FlockwatchIconBadgeScript.new()
		clutch_icon.name = "ClutchReward_%d" % threshold
		clutch_icon.set_badge_size(16.0)
		clutch_icon.configure(&"egg", Color("53636c"))
		clutch_icon.set_meta("threshold", threshold)
		clutch_icon.set_meta("semantic_icon", "egg")
		_clutch_carton_host.add_child(clutch_icon)
		_clutch_carton_icons.append(clutch_icon)
	_directive_badge_host = HBoxContainer.new()
	_directive_badge_host.name = "LivePolicyBadge"
	_directive_badge_host.custom_minimum_size.x = 138.0
	_directive_badge_host.add_theme_constant_override("separation", 3)
	_directive_badge_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shift_objective_row.add_child(_directive_badge_host)
	_directive_badge_icon = FlockwatchIconBadgeScript.new()
	_directive_badge_icon.name = "LivePolicyIcon"
	_directive_badge_icon.set_badge_size(18.0)
	_directive_badge_icon.configure(&"goal", Color("efb96d"))
	_directive_badge_icon.visible = true
	_directive_badge_icon.set_meta("semantic_icon", "goal")
	_directive_badge_icon.mouse_filter = Control.MOUSE_FILTER_STOP
	_directive_badge_host.add_child(_directive_badge_icon)
	_directive_badge = _make_label("POLICY  ·  UNSET", 13, Color("efb96d"))
	_directive_badge.name = "LivePolicyLabel"
	_directive_badge.custom_minimum_size.x = 0.0
	_directive_badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_directive_badge.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_directive_badge.set_meta("full_text", "POLICY  ·  UNSET")
	_directive_badge.set_meta("compact_text", "BRIEFING")
	_directive_badge_host.add_child(_directive_badge)
	_core_loop_host = HBoxContainer.new()
	_core_loop_host.name = "CoreLoopPulse"
	_core_loop_host.custom_minimum_size.x = 86.0
	_core_loop_host.add_theme_constant_override("separation", 3)
	_core_loop_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_core_loop_host.tooltip_text = "PLAN → WORK → RESPOND → REWARD"
	_core_loop_host.set_meta("shape_language", "goal=plan; route=work; shield=respond; egg=reward")
	_shift_objective_row.add_child(_core_loop_host)
	_reward_loop_host = HBoxContainer.new()
	_reward_loop_host.name = "RewardLoopPulse"
	_reward_loop_host.visible = false
	_shift_objective_row.add_child(_reward_loop_host)
	_active_playbook_button = MenuButton.new()
	_active_playbook_button.name = "ActivePlaybookButton"
	_active_playbook_button.text = "PLAN"
	_active_playbook_button.icon = ManagementUIThemeScript.action_icon(&"ledger")
	_active_playbook_button.theme_type_variation = &"SpeedButton"
	_active_playbook_button.custom_minimum_size = Vector2(86.0, 30.0)
	_active_playbook_button.focus_mode = Control.FOCUS_ALL
	_active_playbook_button.tooltip_text = "Open the active shift playbook. Every choice shows gain, cost, and risk before filing."
	_active_playbook_button.accessibility_name = _active_playbook_button.tooltip_text
	_active_playbook_button.about_to_popup.connect(_on_active_playbook_about_to_popup)
	_active_playbook_button.get_popup().id_pressed.connect(_on_active_playbook_item_pressed)
	_active_playbook_button.get_popup().popup_hide.connect(_on_active_playbook_popup_hide)
	_active_playbook_button.visible = false
	_active_playbook_button.disabled = true
	_shift_objective_row.add_child(_active_playbook_button)
	_rival_pulse_label = _make_label("RIVAL ±0", 12, Color("b8c3cc"))
	_rival_pulse_label.name = "RivalPulseLabel"
	_rival_pulse_label.custom_minimum_size.x = 82.0
	_rival_pulse_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_rival_pulse_label.visible = false
	_shift_objective_row.add_child(_rival_pulse_label)
	_guidance_action_button = Button.new()
	_guidance_action_button.name = "GuidanceActionButton"
	_guidance_action_button.flat = true
	_guidance_action_button.focus_mode = Control.FOCUS_ALL
	_guidance_action_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_guidance_action_button.custom_minimum_size.y = 30.0
	_guidance_action_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_guidance_action_button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	_guidance_action_button.add_theme_stylebox_override(
		"hover",
		_panel_style(Color("263944"), 0.78, 7, 1),
	)
	_guidance_action_button.add_theme_stylebox_override(
		"pressed",
		_panel_style(Color("314650"), 0.92, 7, 1),
	)
	_guidance_action_button.add_theme_stylebox_override(
		"focus",
		_panel_style(Color("24343e"), 0.78, 7, 2),
	)
	_guidance_action_button.pressed.connect(_on_guidance_action_pressed)
	_guidance_action_button.mouse_entered.connect(_on_guidance_preview_entered)
	_guidance_action_button.mouse_exited.connect(_on_guidance_preview_exited)
	_guidance_action_button.focus_entered.connect(_on_guidance_preview_entered)
	_guidance_action_button.focus_exited.connect(_on_guidance_preview_exited)
	_shift_objective_row.add_child(_guidance_action_button)
	var guidance_content := HBoxContainer.new()
	guidance_content.name = "GuidanceActionContent"
	guidance_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	guidance_content.offset_left = 5.0
	guidance_content.offset_right = -5.0
	guidance_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guidance_content.add_theme_constant_override("separation", 8)
	_guidance_action_button.add_child(guidance_content)
	_guidance_icon = FlockwatchIconBadgeScript.new()
	_guidance_icon.name = "GuidanceIcon"
	_guidance_icon.configure(&"clipboard", Color("d9c47d"))
	guidance_content.add_child(_guidance_icon)
	_guidance_label = _make_label("NEXT: START AT 1×", 13, Color("b8c3cc"))
	# Let the existing button own the available width, so changing instructions
	# cannot displace the quota or nearby controls.
	_guidance_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_guidance_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_guidance_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_guidance_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guidance_content.add_child(_guidance_label)
	_consequence_icon_host = HBoxContainer.new()
	_consequence_icon_host.name = "ConsequenceIconStrip"
	_consequence_icon_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_consequence_icon_host.add_theme_constant_override("separation", 1)
	for definition in [
		{"name": "BenefitIcon", "icon": &"egg", "accent": Color("9ccfc2")},
		{"name": "CostIcon", "icon": &"cash", "accent": Color("d9c47d")},
		{"name": "RiskIcon", "icon": &"shield", "accent": Color("efaa84")},
	]:
		var consequence_icon := FlockwatchIconBadgeScript.new()
		consequence_icon.name = String(definition.get("name", "ConsequenceIcon"))
		consequence_icon.set_badge_size(20.0)
		consequence_icon.configure(
			StringName(definition.get("icon", &"goal")),
			definition.get("accent", Color("dce7e8")) as Color,
		)
		_consequence_icon_host.add_child(consequence_icon)
		_consequence_icons.append(consequence_icon)
	guidance_content.add_child(_consequence_icon_host)
	_guidance_action_chevron = _make_label("›", 19, Color("d9c47d"))
	_guidance_action_chevron.name = "GuidanceActionChevron"
	_guidance_action_chevron.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_guidance_action_chevron.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guidance_content.add_child(_guidance_action_chevron)

	_flockwatch_toggle = Button.new()
	_flockwatch_toggle.name = "FlockwatchToggle"
	_flockwatch_toggle.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_flockwatch_toggle.offset_left = -250.0
	_flockwatch_toggle.offset_top = 120.0
	_flockwatch_toggle.offset_right = -18.0
	_flockwatch_toggle.offset_bottom = 164.0
	_flockwatch_toggle.z_index = 5
	_flockwatch_toggle.text = "FLOCKWATCH  [V]"
	_flockwatch_toggle.icon = ManagementUIThemeScript.action_icon(&"ledger")
	_flockwatch_toggle.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_flockwatch_toggle.add_theme_constant_override("icon_separation", 3)
	_flockwatch_toggle.set_meta("semantic_icon", "flockwatch_ledger")
	_flockwatch_toggle.tooltip_text = "Open the rooster's performance ledger."
	_flockwatch_toggle.pressed.connect(_on_flockwatch_pressed)
	_ui_root.add_child(_flockwatch_toggle)

	_flockwatch_panel = PanelContainer.new()
	_flockwatch_panel.name = "FlockwatchLedger"
	_flockwatch_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_flockwatch_panel.offset_left = -438.0
	_flockwatch_panel.offset_top = 172.0
	_flockwatch_panel.offset_right = -18.0
	_flockwatch_panel.offset_bottom = -18.0
	_flockwatch_panel.add_theme_stylebox_override("panel", _panel_style(Color("202936"), 0.96, 12, 1))
	_ui_root.add_child(_flockwatch_panel)
	var side_margin := MarginContainer.new()
	side_margin.add_theme_constant_override("margin_left", 16)
	side_margin.add_theme_constant_override("margin_right", 16)
	side_margin.add_theme_constant_override("margin_top", 14)
	side_margin.add_theme_constant_override("margin_bottom", 14)
	_flockwatch_panel.add_child(side_margin)
	var side_scroll := ScrollContainer.new()
	side_scroll.name = "FlockwatchScroll"
	side_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	side_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_margin.add_child(side_scroll)
	var side := VBoxContainer.new()
	side.name = "FlockwatchLegacyContent"
	side.add_theme_constant_override("separation", 8)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side_scroll.add_child(side)
	var today_section := _make_flockwatch_section("FlockwatchTodaySection")
	var flock_section := _make_flockwatch_section("FlockwatchFlockSection")
	var ties_button := Button.new()
	ties_button.text = "FLOCK TIES [B] · FRIENDSHIPS & RIVALRIES"
	ties_button.custom_minimum_size.y = 48
	ties_button.pressed.connect(_open_flock_ties)
	flock_section.add_child(ties_button)
	var operations_section := _make_flockwatch_section("FlockwatchOperationsSection")
	var economic_briefing_section := _make_flockwatch_section(
		"FlockwatchEconomicBriefingSection"
	)
	var capital_section := _make_flockwatch_section("FlockwatchCapitalSection")
	var records_section := _make_flockwatch_section("FlockwatchRecordsSection")
	for section: VBoxContainer in [
		today_section,
		flock_section,
		operations_section,
		economic_briefing_section,
		capital_section,
		records_section,
	]:
		side.add_child(section)
	_flock_labor_label = _make_label("FLOCK VOICE  ·  No binding compact is currently filed.", 13, Color("b9c8cc"))
	_flock_labor_label.name = "FlockLaborStatus"
	_flock_labor_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_flock_labor_label.tooltip_text = "Named petitions can become next-shift compacts or trigger work-to-rule."
	_flock_labor_label.visible = false
	today_section.add_child(_flock_labor_label)
	_flock_labor_glance_grid = _make_flockwatch_glance_grid(
		"FlockLaborGlanceGrid",
		2,
	)
	today_section.add_child(_flock_labor_glance_grid)
	_flock_compact_glance = _add_flockwatch_glance_tile(
		_flock_labor_glance_grid,
		"FlockCompactGlance",
		"COMPACT\nNONE FILED",
		&"compact",
	)
	_work_to_rule_glance = _add_flockwatch_glance_tile(
		_flock_labor_glance_grid,
		"WorkToRuleGlance",
		"WORK-RULE\nINACTIVE",
		&"pause",
	)
	_flock_labor_glance_grid.visible = false
	today_section.add_child(HSeparator.new())
	_pecking_order_ui = PeckingOrderUIScript.new()
	_pecking_order_ui.worker_selected.connect(_on_pecking_order_worker_selected)
	flock_section.add_child(_pecking_order_ui)
	flock_section.add_child(HSeparator.new())
	if not _defer_management_ui:
		_build_staffing_surface(flock_section)
	_economic_briefing_ui = EconomicBriefingUIScript.new()
	_economic_briefing_ui.economic_watch_requested.connect(
		_on_economic_watch_requested
	)
	_economic_briefing_ui.economic_watch_open_requested.connect(
		_on_economic_watch_open_requested
	)
	economic_briefing_section.add_child(_economic_briefing_ui)
	_upgrade_disclosure_toggle = FlockwatchDisclosureToggleScript.new()
	_upgrade_disclosure_toggle.name = "DeskRequisitionsToggle"
	capital_section.add_child(_upgrade_disclosure_toggle)
	var requisitions_heading := _make_label("COOP REQUISITIONS", 17, Color("f4d27b"))
	requisitions_heading.name = "DeskRequisitionsHeading"
	capital_section.add_child(requisitions_heading)
	var requisition_targets: Array[Control] = [requisitions_heading]
	for upgrade in _simulation.upgrade_catalog():
		var upgrade_id := StringName(upgrade["id"])
		var upgrade_button := Button.new()
		upgrade_button.name = "Upgrade_%s" % String(upgrade_id)
		upgrade_button.theme_type_variation = &"UpgradeButton"
		upgrade_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		upgrade_button.clip_text = true
		upgrade_button.custom_minimum_size.y = 52.0
		upgrade_button.pressed.connect(_on_upgrade_pressed.bind(upgrade_id))
		capital_section.add_child(upgrade_button)
		requisition_targets.append(upgrade_button)
		_upgrade_buttons[upgrade_id] = upgrade_button
	_upgrade_disclosure_toggle.configure(
		"FILES",
		"3 FILES",
		requisition_targets,
		false,
	)
	var today_snapshot_panel := PanelContainer.new()
	today_snapshot_panel.name = "FlockwatchTodaySnapshot"
	var today_snapshot_style := StyleBoxFlat.new()
	today_snapshot_style.bg_color = Color("18232f")
	today_snapshot_style.border_color = Color("485b68")
	today_snapshot_style.set_border_width_all(1)
	today_snapshot_style.set_corner_radius_all(7)
	today_snapshot_style.content_margin_left = 10.0
	today_snapshot_style.content_margin_right = 10.0
	today_snapshot_style.content_margin_top = 8.0
	today_snapshot_style.content_margin_bottom = 8.0
	today_snapshot_panel.add_theme_stylebox_override("panel", today_snapshot_style)
	today_section.add_child(today_snapshot_panel)
	var today_snapshot_rows := VBoxContainer.new()
	today_snapshot_rows.name = "FlockwatchTodaySnapshotRows"
	today_snapshot_rows.add_theme_constant_override("separation", 3)
	today_snapshot_panel.add_child(today_snapshot_rows)
	var today_snapshot_heading := _make_label("NOW", 12, Color("d9c47d"))
	today_snapshot_heading.name = "FlockwatchTodaySnapshotHeading"
	today_snapshot_rows.add_child(today_snapshot_heading)
	_today_glance_grid = _make_flockwatch_glance_grid("FlockwatchTodayGlanceGrid", 2)
	today_snapshot_rows.add_child(_today_glance_grid)
	_today_workload_glance = _add_flockwatch_glance_tile(
		_today_glance_grid,
		"FlockwatchTodayCasesGlance",
		"0 / 18\n0 LATE",
		&"files",
	)
	_today_clutch_glance = _add_flockwatch_glance_tile(
		_today_glance_grid,
		"FlockwatchTodayEggsGlance",
		"0 / 0\n0 TOTAL",
		&"egg",
	)
	_today_flock_glance = _add_flockwatch_glance_tile(
		_today_glance_grid,
		"FlockwatchTodayFlockGlance",
		"0%\nRISK 0",
		&"flock",
	)
	_today_cash_glance = _add_flockwatch_glance_tile(
		_today_glance_grid,
		"FlockwatchTodayCashGlance",
		"$0\nREADY",
		&"cash",
	)
	_today_workload_label = _make_label("WORKLOAD · 0 / 18 LIVE · 0 OVERDUE · 0 TURNED AWAY", 12)
	_today_workload_label.name = "FlockwatchTodayWorkload"
	_today_clutch_label = _make_label("CLUTCH · 0 / 0 TODAY · 0 CAREER EGGS", 12)
	_today_clutch_label.name = "FlockwatchTodayClutch"
	_today_flock_label = _make_label("FLOCK · 0% SPIRITS · 0% UNITY RISK", 12)
	_today_flock_label.name = "FlockwatchTodayFlock"
	_today_ledger_label = _make_label("LEDGERS · 0% FARMER FAVOR · 0% COOP OBEDIENCE", 12)
	_today_ledger_label.name = "FlockwatchTodayLedgers"
	_today_precedent_label = _make_label("", 12, Color("e2cb88"))
	_today_precedent_label.name = "FlockwatchTodayPrecedent"
	_today_precedent_label.visible = false
	for label in [
		_today_workload_label,
		_today_clutch_label,
		_today_flock_label,
		_today_ledger_label,
		_today_precedent_label,
	]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.mouse_filter = Control.MOUSE_FILTER_STOP
		if label != _today_precedent_label:
			label.visible = false
		today_snapshot_rows.add_child(label)
	_status_history_label = _make_label("SHIFT RECORD  /  No notices filed yet.", 12, Color("aeb8c4"))
	_status_history_label.name = "FlockwatchStatusHistory"
	_status_history_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	today_section.add_child(HSeparator.new())
	_status_history_toggle = Button.new()
	_status_history_toggle.name = "FlockwatchStatusHistoryToggle"
	_status_history_toggle.text = "SHIFT RECORD · EMPTY"
	_status_history_toggle.tooltip_text = "Show or hide the five most recent Flockwatch notices."
	_status_history_toggle.toggle_mode = true
	_status_history_toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_status_history_toggle.custom_minimum_size.y = 34.0
	_status_history_toggle.focus_mode = Control.FOCUS_ALL
	_status_history_toggle.toggled.connect(_on_status_history_toggled)
	today_section.add_child(_status_history_toggle)
	today_section.add_child(_status_history_label)
	_refresh_status_history_presentation()
	var initiatives := _make_label("ROOSTER DIRECTIVES", 17, Color("efb96d"))
	operations_section.add_child(initiatives)
	_feed_button = Button.new()
	_feed_button.name = "FeedPartyButton"
	_feed_button.theme_type_variation = &"PrimaryButton"
	_feed_button.text = "FUND FEED PARTY  ($20)  [P]"
	_feed_button.tooltip_text = "Once per shift: +10 morale, -8 stress, +2 farmer favor. Production pauses for attendance."
	_feed_button.clip_text = true
	_feed_button.custom_minimum_size.y = 42.0
	_feed_button.pressed.connect(_on_feed_pressed)
	operations_section.add_child(_feed_button)
	_overtime_button = Button.new()
	_overtime_button.name = "OvertimeToggleButton"
	_overtime_button.text = "ENABLE AFTER-HOURS PECKING  [O]"
	_overtime_button.tooltip_text = "+22% output; sharply increases fatigue, stress, morale loss, and crack risk. Resets next shift."
	_overtime_button.clip_text = true
	_overtime_button.custom_minimum_size.y = 42.0
	_overtime_button.theme_type_variation = &"DangerButton"
	_overtime_button.toggle_mode = true
	_overtime_button.pressed.connect(_on_overtime_pressed)
	operations_section.add_child(_overtime_button)
	_shift_help_disclosure_toggle = FlockwatchDisclosureToggleScript.new()
	_shift_help_disclosure_toggle.name = "OperationsShiftHelpToggle"
	operations_section.add_child(_shift_help_disclosure_toggle)
	var note := _make_label("TIP: Click a hen to inspect. Tab cycles; Esc returns.\nOne flock check-in is available each shift.\nThe farmer counts the clutch at 5:00 PM.", 13, Color("aeb8c4"))
	note.name = "OperationsShiftHelp"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	operations_section.add_child(note)
	var shift_help_targets: Array[Control] = [note]
	_shift_help_disclosure_toggle.configure(
		"SHIFT HELP",
		"CONTROLS / CLOSING",
		shift_help_targets,
		false,
	)
	var records_heading := _make_label("COOP RECORDS ARCHIVE", 17, Color("d8b88a"))
	records_heading.name = "FlockwatchRecordsArchiveHeading"
	records_section.add_child(records_heading)
	_records_archive_label = _make_label(
		"FARM MUTUAL / NO ACTIVE BINDER\nFLOCK LABOR / QUIET\nRECEIPTS / NONE FILED",
		11,
		Color("b9c8cc"),
	)
	_records_archive_label.name = "FlockwatchRecordsArchiveSummary"
	_records_archive_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_records_archive_label.tooltip_text = "Compact archive status; detailed actionable files remain above on this Records page."
	records_section.add_child(_records_archive_label)

	_flockwatch_navigation = FlockwatchNavigationScript.new() as FlockwatchNavigation
	side_margin.add_child(_flockwatch_navigation)
	_flockwatch_navigation.page_changed.connect(_on_flockwatch_page_changed)
	_flockwatch_navigation.show_all_filings_changed.connect(_on_flockwatch_show_all_filings_changed)
	_register_staffing_sections()
	_flockwatch_navigation.adopt_page_scroll(
		FlockwatchNavigation.PAGE_TODAY,
		side_scroll,
		side,
	)
	_flockwatch_navigation.register_section(
		FlockwatchNavigation.PAGE_TODAY, today_section, &"today", 10
	)
	_flockwatch_navigation.register_section(
		FlockwatchNavigation.PAGE_FLOCK, flock_section, &"flock", 10
	)
	_flockwatch_navigation.register_section(
		FlockwatchNavigation.PAGE_OPERATIONS, operations_section, &"operations", 10
	)
	_flockwatch_navigation.register_section(
		FlockwatchNavigation.PAGE_CAPITAL,
		economic_briefing_section,
		&"economic_briefing",
		5,
	)
	_flockwatch_navigation.register_section(
		FlockwatchNavigation.PAGE_CAPITAL, capital_section, &"capital", 20
	)
	_flockwatch_navigation.register_section(
		FlockwatchNavigation.PAGE_GOVERNANCE_RECORDS, records_section, &"records", 20
	)
	_set_flockwatch_open(false)

	_ticker_panel = PanelContainer.new()
	_ticker_panel.name = "StatusToast"
	_ticker_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_ticker_panel.offset_left = -390.0
	_ticker_panel.offset_top = -49.0
	_ticker_panel.offset_right = 390.0
	_ticker_panel.offset_bottom = -8.0
	_ticker_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ticker_panel.add_theme_stylebox_override("panel", _panel_style(Color("523c2e"), 0.96, 9, 1))
	_ticker_panel.visible = false
	_ui_root.add_child(_ticker_panel)
	_ticker_label = _make_label("", 17, Color("fff0ca"))
	_ticker_label.name = "StatusToastLabel"
	_ticker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ticker_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ticker_panel.add_child(_ticker_label)
	_character_dialogue_ui = CharacterDialogueUIScript.new()
	_character_dialogue_ui.name = "CharacterDialogueLayer"
	_character_dialogue_ui.ambient_only = not bool(_player_preferences.get("pause_for_asides", false))
	_character_dialogue_ui.z_index = 40
	_character_dialogue_ui.dialogue_presented.connect(
		_on_character_dialogue_presented
	)
	_character_dialogue_ui.dialogue_dismissed.connect(
		_on_character_dialogue_dismissed
	)
	_ui_root.add_child(_character_dialogue_ui)
	_hen_social_ui = HenSocialUIScript.new()
	_hen_social_ui.name = "PerchsideConversation"
	_ui_root.add_child(_hen_social_ui)
	_routing_ui = PeckworkRoutingUIScript.new() as PeckworkRoutingUI
	_routing_ui.assignment_requested.connect(_on_worker_assignment_requested)
	_routing_ui.dispatch_lane_requested.connect(_on_dispatch_lane_requested)
	_routing_ui.dispatch_drag_started.connect(_on_dispatch_drag_started)
	_routing_ui.dispatch_drag_moved.connect(_on_dispatch_drag_moved)
	_routing_ui.dispatch_drag_released.connect(_on_dispatch_drag_released)
	_routing_ui.dispatch_drag_canceled.connect(_on_dispatch_drag_canceled)
	_routing_ui.assignment_undo_requested.connect(
		_on_worker_assignment_undo_requested
	)
	_routing_ui.claim_resolution_requested.connect(_on_claim_resolution_requested)
	_routing_ui.personnel_action_requested.connect(_on_personnel_action_requested)
	_routing_ui.peck_assist_requested.connect(_on_peck_assist_requested)
	_routing_ui.interaction_safety_changed.connect(
		_on_interaction_safety_presentation_changed
	)
	_ui_root.add_child(_routing_ui)
	_build_explain_strip()
	_build_held_confirmation_scrim()
	_build_decision_modal()
	if not _defer_capital_planning:
		_build_capital_planning_surfaces()
	if not _defer_management_ui:
		_build_settings_surface()


func _register_staffing_sections() -> void:
	if _staffing_ui == null or _flockwatch_navigation == null:
		return
	var staffing_sections: Dictionary = _staffing_ui.navigation_sections()
	_flockwatch_navigation.register_section(
		FlockwatchNavigation.PAGE_FLOCK,
		staffing_sections.get(&"flock") as Control,
		&"staffing_flock",
		20,
	)
	_flockwatch_navigation.register_section(
		FlockwatchNavigation.PAGE_OPERATIONS,
		staffing_sections.get(&"operations") as Control,
		&"staffing_operations",
		20,
	)
	_flockwatch_navigation.register_section(
		FlockwatchNavigation.PAGE_CAPITAL,
		staffing_sections.get(&"capital") as Control,
		&"staffing_capital",
		10,
	)
	_flockwatch_navigation.register_section(
		FlockwatchNavigation.PAGE_GOVERNANCE_RECORDS,
		staffing_sections.get(&"records") as Control,
		&"staffing_records",
		10,
	)


func _on_decision_requested(decision: Dictionary) -> void:
	if decision.is_empty() or _decision_host == null:
		return
	_last_optional_floor_beat_msec = Time.get_ticks_msec()
	_character_dialogue_ui.hold_ambient(4.0)
	# Restore the player's prior pace before the decision captures its resume
	# speed; the temporary 10× seek is never allowed to leak past the moment.
	_finish_next_moment("NEXT MOMENT REACHED  ·  DECISION READY", false)
	_decision_before_snapshot = _simulation.snapshot().duplicate(true)
	_active_decision = decision.duplicate(true)
	var decision_panel_width := minf(
		760.0,
		maxf(300.0, get_viewport().get_visible_rect().size.x - 52.0),
	)
	_decision_panel.custom_minimum_size.x = decision_panel_width
	if _decision_petition_glance != null:
		_decision_petition_glance.columns = _decision_petition_glance_column_count(
			decision_panel_width
		)
	_selected_decision_option = &""
	var kind := StringName(decision.get("kind", &"incident"))
	if kind == &"directive":
		decision_panel_width = minf(
			940.0,
			maxf(300.0, get_viewport().get_visible_rect().size.x - 52.0),
		)
		_decision_panel.custom_minimum_size.x = decision_panel_width
	var decision_category := StringName(decision.get("category", &""))
	var option_count := (decision.get("options", []) as Array).size()
	_decision_options.columns = _decision_option_column_count(
		kind,
		decision_category,
		option_count,
		decision_panel_width,
	)
	_decision_restore_farmer_review = false
	if kind == &"incident":
		_decision_previous_speed = _clock.speed_index if _clock.speed_index > 0 else 1
		if _audio_feedback != null:
			_audio_feedback.play_decision_alert()
		if _office_atmosphere != null:
			_office_atmosphere.pulse_alert(0.75)
	elif kind == &"directive":
		_decision_previous_speed = 1
	else:
		_decision_previous_speed = 0
		if _audio_feedback != null:
			_audio_feedback.play_decision_alert()
		if _office_atmosphere != null:
			_office_atmosphere.pulse_alert(0.55)
	_clock.set_speed(0)
	_set_flockwatch_open(false)
	if _day_review_scrim != null:
		_day_review_scrim.visible = false

	_decision_eyebrow.text = String(decision.get("eyebrow", "MANAGEMENT DECISION"))
	_decision_title.text = String(decision.get("title", "CHOOSE A RESPONSE"))
	_decision_title.visible = true
	_decision_body.text = String(decision.get("body", "A measurable variance requires management attention."))
	_decision_body.visible = true
	_decision_preview.visible = true
	_decision_body.set_meta("accessible_text", String(decision.get(
		"accessible_body", _decision_body.text,
	)))
	_set_decision_petition_glance_visible(false)
	if _decision_petition_semantics != null:
		_decision_petition_semantics.text = ""
	_set_decision_order_glance_visible(false)
	var case_memory := decision.get("case_memory", {}) as Dictionary
	if kind == &"incident" and not case_memory.is_empty():
		_decision_body.text += "\n\n%s // %s\n%s" % [
			String(case_memory.get("strategy_label", "PIVOT OPPORTUNITY")),
			String(case_memory.get("label", "PRIOR CASE FILE")),
			String(case_memory.get("summary", "A prior response changes this case.")),
		]
	if kind in [&"credit_allocation", &"major_event"]:
		var ledger := _simulation.complicity_ledger_snapshot()
		if int(ledger.get("total", 0)) > 0:
			var ledger_line := "WHOSE SIDE SO FAR  //  %s" % String(ledger.get("summary", ""))
			_decision_body.text += "\n\n%s" % ledger_line
			_decision_body.set_meta(
				"accessible_text",
				"%s %s." % [String(_decision_body.get_meta("accessible_text", "")), ledger_line.capitalize()],
			)
	var opening_policy := false
	if decision_category == &"flock_petition":
		var sponsor_worker_id := int(decision.get("sponsor_worker_id", -1))
		if _camera_controller != null and sponsor_worker_id >= 0:
			_camera_controller.select_worker(sponsor_worker_id, false)
		_configure_decision_petition_glance(decision)
	_decision_preview.text = String(decision.get(
		"selection_prompt",
		(
			"PICK A RULE. ITS GOAL FIT WILL LIGHT UP ABOVE."
			if opening_policy else
			"Each card compares its real effects with today's scored orders. Select one to inspect the exact fit and consequences."
			if kind == &"directive" else
			"Choose a response card. The shift remains safely paused until you authorize it."
		),
	))
	if opening_policy:
		_decision_preview.visible = false
	for child in _decision_options.get_children():
		_decision_options.remove_child(child)
		child.queue_free()
	_decision_option_buttons.clear()
	var option_index := 0
	var fund_cents := _simulation.spendable_fund_cents()
	var witness_name := ""
	if kind == &"incident" and decision_category != &"flock_petition":
		witness_name = String((decision.get("character_arc", {}) as Dictionary).get("worker_name", ""))
	for option_value in decision.get("options", []):
		var option := option_value as Dictionary
		var witness_stake := ComplicityLedger.witness_stake(StringName(option.get("tone", &"")), witness_name)
		var option_id := StringName(option.get("id", &""))
		var label := String(option.get("label", "RESPONSE"))
		var card_label := String(option.get("short_label", label))
		var tagline := String(option.get("tagline", ""))
		var preview := String(option.get("preview", "Consequence pending."))
		var visible_incident_preview := preview
		var accessible_preview := String(option.get("accessible_preview", preview))
		if bool(option.get("case_memory_active", false)):
			var active_pivot_label := String(option.get(
				"case_memory_label",
				"PIVOT OPPORTUNITY",
			))
			preview = "%s // ACTIVE\n%s" % [
				active_pivot_label,
				preview,
			]
			accessible_preview = "%s // ACTIVE\n%s" % [
				active_pivot_label,
				accessible_preview,
			]
			visible_incident_preview = "ACTIVE BONUS · %s" % visible_incident_preview
		var precedent := option.get("precedent", {}) as Dictionary
		var precedent_preview := ""
		if not precedent.is_empty():
			precedent_preview = "\n\n%s // %s\n%s" % [
				String(precedent.get("strategy_label", "PIVOT OPPORTUNITY")),
				String(precedent.get("target_label", "NEXT RELATED CASE")),
				String(precedent.get("summary", "This response changes the next related case.")),
			]
			visible_incident_preview += "\nNEXT CLAIM · %s" % String(precedent.get("summary", "This response changes the next related claim."))
		var cost_cents := int(option.get("cost_cents", 0))
		var option_available := bool(option.get("can_select", true))
		var order_fit: Dictionary = {}
		var order_fit_detail := String(order_fit.get("detail", ""))
		var full_preview := "%s%s%s%s" % [
			("%s\n" % tagline if not tagline.is_empty() else ""),
			preview,
			("\n\n%s" % order_fit_detail if not order_fit_detail.is_empty() else ""),
			precedent_preview,
		]
		var button := Button.new()
		button.name = "DecisionOption_%s" % String(option_id)
		button.theme_type_variation = &"DecisionChoiceButton"
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.clip_text = true
		button.focus_mode = Control.FOCUS_ALL
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = (
			72.0 if kind == FIRST_CLUTCH_REINVESTMENT_KIND else
			(82.0 if decision_category == &"flock_petition" else 58.0)
		)
		var option_glance := (
			"HELPS %d  ·  RISKS %d" % [
				int(order_fit.get("support_count", 0)),
				int(order_fit.get("risk_count", 0)),
			]
			if opening_policy and not order_fit.is_empty() else
			String(order_fit.get("compact", ""))
			if kind == &"directive" else
			""
		)
		var authored_glance := String(option.get("glance", ""))
		if kind == &"incident" and not authored_glance.is_empty():
			var cost_glance := (
				"FREE"
				if cost_cents <= 0 else
				"$%d" % (cost_cents / 100)
				if decision_category == &"flock_petition" and cost_cents % 100 == 0 else
				"$%.2f" % (float(cost_cents) / 100.0)
				if decision_category == &"flock_petition" else
				"$%d COST" % (cost_cents / 100)
				if cost_cents % 100 == 0 else
				"$%.2f COST" % (float(cost_cents) / 100.0)
			)
			option_glance = "%s  /  %s" % [cost_glance, authored_glance]
		if not witness_stake.is_empty():
			option_glance = (
				"%s  /  %s" % [option_glance, witness_stake]
				if not option_glance.is_empty() else
				witness_stake
			)
			visible_incident_preview += "\n%s" % witness_stake
			full_preview += "\n\n%s" % witness_stake
			accessible_preview += " %s." % witness_stake.capitalize()
		button.text = ("%d  %s\n%s" if opening_policy else "%d  //  %s\n%s") % [
			option_index + 1,
			card_label,
			option_glance if not option_glance.is_empty() else (tagline if not tagline.is_empty() else "Select to review terms below."),
		]
		var effect_chips := option.get("effect_chips", []) as Array
		if not effect_chips.is_empty():
			button.text += "\n\n"
			_mount_decision_effect_chips(button, option_id, effect_chips)
		button.set_meta("base_text", button.text)
		button.set_meta("option_id", option_id)
		button.set_meta("card_label", card_label)
		button.set_meta("opening_policy", opening_policy)
		button.set_meta("preview", full_preview)
		button.set_meta("visible_incident_preview", visible_incident_preview)
		button.set_meta("accessible_text", "%s. %s" % [label, accessible_preview])
		button.set_meta("confirm_label", String(option.get("confirm_label", "")))
		button.set_meta("order_fit", order_fit.duplicate(true))
		button.set_meta("cost_cents", cost_cents)
		button.disabled = not option_available or cost_cents > fund_cents
		if button.disabled:
			button.tooltip_text = String(option.get(
				"unavailable_reason",
				"Requires $%.2f Feed Fund; only $%.2f is available." % [cost_cents / 100.0, fund_cents / 100.0],
			))
		else:
			button.tooltip_text = "%s\n%s\n%s" % [
				label,
				"Select to preview, then authorize below.",
				accessible_preview,
			]
		button.pressed.connect(_on_decision_option_pressed.bind(option_id))
		_decision_options.add_child(button)
		_decision_option_buttons.append(button)
		option_index += 1
	var is_directive := kind == &"directive"
	var allow_stay_paused := bool(decision.get("allow_stay_paused", kind == &"incident"))
	_decision_stay_paused_button.visible = allow_stay_paused
	_decision_stay_paused_button.custom_minimum_size.y = 46.0
	_decision_stay_paused_button.disabled = true
	_decision_confirm_button.disabled = true
	_decision_confirm_button.custom_minimum_size.y = (
		66.0 if kind == FIRST_CLUTCH_REINVESTMENT_KIND else 46.0
	)
	_decision_confirm_button.text = String(decision.get(
		"confirm_label",
		(
			"AUTHORIZE & START SHIFT"
			if is_directive else
			"RESOLVE & RESUME %d×" % int(SimulationClock.SPEED_MULTIPLIERS[_decision_previous_speed])
		),
	))
	if opening_policy:
		_decision_confirm_button.text = "SELECT A RULE ABOVE"
	_decision_host.visible = true
	_refresh_floor_input_context()
	var shared_snapshot := _simulation.snapshot()
	# The Web/assistive contract must match the card as soon as it is visible;
	# waiting for the first option click leaves nonvisual players one interaction
	# behind the rendered decision.
	_publish_web_diagnostic_state(shared_snapshot)
	_decision_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_decision_panel.scale = Vector2(0.96, 0.96)
	await get_tree().process_frame
	if not is_instance_valid(_decision_panel) or not _decision_host.visible:
		return
	_decision_panel.pivot_offset = _decision_panel.size * 0.5
	var tween := _presentation_tween().set_parallel(true)
	tween.tween_property(_decision_panel, "modulate:a", 1.0, 0.18)
	tween.tween_property(_decision_panel, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for button in _decision_option_buttons:
		if not button.disabled:
			button.grab_focus()
			break
	_update_guidance(_simulation.snapshot())


func _on_decision_option_pressed(option_id: StringName) -> void:
	_selected_decision_option = option_id
	for button in _decision_option_buttons:
		var is_selected := StringName(button.get_meta("option_id", &"")) == option_id
		var opening_policy := bool(button.get_meta("opening_policy", false))
		var incident_choice := StringName(_active_decision.get("kind", &"")) == &"incident"
		button.theme_type_variation = &"SelectedChoiceButton" if is_selected else &"DecisionChoiceButton"
		button.text = String(button.get_meta("base_text", button.text))
		if opening_policy:
			button.modulate = Color.WHITE if is_selected else Color(1.0, 1.0, 1.0, 0.64)
			button.set_meta("selection_visual_role", &"selected" if is_selected else &"alternative")
			if is_selected:
				button.text = "> %s" % button.text
		elif incident_choice:
			# Cost-gated and unavailable incident responses already carry deliberate
			# warning contrast. Recede only another actionable choice so selection
			# hierarchy never makes a disabled warning harder to read.
			button.modulate = (
				Color.WHITE
				if is_selected or button.disabled else
				Color(1.0, 1.0, 1.0, 0.72)
			)
			button.set_meta(
				"selection_visual_role",
				&"selected" if is_selected else (&"unavailable" if button.disabled else &"alternative"),
			)
			if is_selected:
				button.text = "> %s" % button.text
		else:
			button.modulate = Color.WHITE
			button.set_meta("selection_visual_role", &"peer")
		if is_selected:
			var full_preview := String(button.get_meta("preview", "Consequence pending."))
			var order_fit := button.get_meta("order_fit", {}) as Dictionary
			if opening_policy and not order_fit.is_empty():
				_decision_title.visible = false
				_decision_body.visible = false
				_apply_decision_order_fit_visuals(order_fit)
				_decision_preview.visible = true
				_decision_preview.text = "SELECTED  ·  %s  ·  BEST FOR %s" % [
					String(button.get_meta("card_label", "RULE")),
					String(order_fit.get("long_term", "GENERAL OPERATIONS")),
				]
				_decision_confirm_button.text = "START SHIFT  ·  %s" % String(
					button.get_meta("card_label", "RULE")
				)
			elif incident_choice:
				# Once a compact player commits to one of the still-reversible cards,
				# retire the already-read setup paragraph and show a terse receipt.
				# The exact authored prose remains attached as accessible text below.
				if _decision_panel.custom_minimum_size.x < 500.0:
					_decision_body.visible = false
				_decision_preview.text = "NOW · %s" % String(button.get_meta("visible_incident_preview", full_preview))
			else:
				_decision_preview.text = "SELECTED  ·  %s" % full_preview
				if StringName(_active_decision.get("kind", &"")) == FIRST_CLUTCH_REINVESTMENT_KIND:
					var confirm_label := String(button.get_meta("confirm_label", ""))
					if not confirm_label.is_empty():
						_decision_confirm_button.text = confirm_label
			_decision_preview.set_meta("accessible_text", full_preview)
	_decision_confirm_button.disabled = false
	_decision_stay_paused_button.disabled = false
	# Keyboard authorization is deliberately two-step: 1/2/3 selects a card,
	# then focus moves to Confirm so Enter cannot re-trigger the option button.
	_decision_confirm_button.grab_focus()
	if _audio_feedback != null:
		_audio_feedback.play_ui_tick()
	var shared_snapshot := _simulation.snapshot()
	_update_guidance(shared_snapshot.duplicate(true))
	_refresh_speed_button_copy()
	_publish_web_diagnostic_state(shared_snapshot)


func _on_decision_stay_paused_pressed() -> void:
	_resume_after_decision = false
	_commit_selected_decision()


func _on_decision_confirm_pressed() -> void:
	_resume_after_decision = true
	_commit_selected_decision()


func _on_action_outcome_receipt_finished(panel: Control, is_last: bool) -> void:
	_active_action_outcome_panels.erase(panel)
	if panel != null and is_instance_valid(panel):
		panel.queue_free()
	if is_last and not _latest_action_outcome_receipt.is_empty():
		_latest_action_outcome_receipt["visible"] = false
		_latest_action_outcome_receipt["dismissed_by"] = "settled"
		_publish_web_diagnostic_state(_simulation.snapshot())


func _retire_action_outcome_receipts(reason: StringName, publish_state := true) -> int:
	var retired_count := 0
	for panel in _active_action_outcome_panels:
		if panel != null and is_instance_valid(panel):
			panel.queue_free()
			retired_count += 1
	_active_action_outcome_panels.clear()
	if not _latest_action_outcome_receipt.is_empty():
		_latest_action_outcome_receipt["visible"] = false
		_latest_action_outcome_receipt["dismissed_by"] = String(reason)
		_latest_action_outcome_receipt["retired_panel_count"] = retired_count
	if publish_state and _simulation != null:
		_publish_web_diagnostic_state(_simulation.snapshot())
	return retired_count


func _on_decision_resolved(result: Dictionary) -> void:
	_begin_payoff_breath()
	var resolved_snapshot := _simulation.snapshot()
	_spawn_decision_consequence_receipts(
		_decision_before_snapshot,
		resolved_snapshot,
		result,
	)
	_decision_before_snapshot = {}
	var kind := StringName(result.get("kind", &"incident"))
	var restore_farmer_review := _decision_restore_farmer_review
	_decision_host.visible = false
	_active_decision.clear()
	_selected_decision_option = &""
	_decision_restore_farmer_review = false
	_refresh_floor_input_context()
	var outcome := String(
		result.get(
			"resolution_summary",
			result.get("outcome", "Management decision recorded."),
		)
	)
	_ticker_label.text = outcome
	var decision_dialogue := CharacterDialogueCatalogScript.beat_for_decision_result(result, _simulation.day)
	_queue_character_dialogue(decision_dialogue)
	if restore_farmer_review:
		pass
	if kind == &"directive":
		if _audio_feedback != null:
			var scenario := result.get("scenario", {}) as Dictionary
			if bool(result.get("scenario_fit", false)):
				_audio_feedback.play_scenario_fit(StringName(scenario.get("id", &"")))
			else:
				_audio_feedback.play_policy_stamp()
		_clock.set_speed(1)
	elif kind == &"incident":
		var pivot_mastery := result.get("case_pivot_mastery", {}) as Dictionary
		var completed_adaptive_casework := bool(pivot_mastery.get("complete", false))
		var case_pivot := result.get("case_pivot", {}) as Dictionary
		if _audio_feedback != null:
			if completed_adaptive_casework:
				# The snapshot-driven commendation refresh owns the one semantic cue.
				# Avoid layering the ordinary precedent stamp beneath it.
				pass
			elif not case_pivot.is_empty():
				_audio_feedback.play_case_pivot(int(pivot_mastery.get("mastered_count", 1)))
			elif not (result.get("filed_precedent", {}) as Dictionary).is_empty():
				_audio_feedback.play_precedent_filed()
			else:
				_audio_feedback.play_decision_resolved()
		_clock.set_speed(_decision_previous_speed if _resume_after_decision else 0)
	else:
		if _audio_feedback != null:
			_audio_feedback.play_policy_stamp()
		_clock.set_speed(0)
		_advance_after_closing_credit()
	var shared_snapshot := _simulation.snapshot()
	_update_guidance(shared_snapshot)
	# Guidance and onboarding refreshes may publish their own next-step copy in
	# the same synchronous resolution chain. A filed precedent is the rarer,
	# durable consequence, so let its exact receipt own the final toast; the
	# ordinary ticker watcher records it in the existing Shift Record.
	var completed_case_mastery := bool(
		(result.get("case_pivot_mastery", {}) as Dictionary).get("complete", false)
	)
	if (
		not (result.get("filed_precedent", {}) as Dictionary).is_empty()
		and not completed_case_mastery
	):
		# Publish after clock restoration so later dialogue-pause bookkeeping sees
		# and preserves this higher-priority filed consequence.
		_publish_status_copy(outcome)


func _on_workday_completed(report: Dictionary) -> void:
	_finish_next_moment("NEXT MOMENT REACHED  ·  SHIFT REVIEW READY", true)
	_clock.set_speed(0)
	var filed_report := report.duplicate(true)
	if not filed_report.has("routing_momentum"):
		filed_report["routing_momentum"] = _simulation.routing_momentum_snapshot()
	_last_workday_report = filed_report.duplicate(true)
	_queue_character_dialogue(CharacterDialogueCatalogScript.shift_review_beat(filed_report))
	_queue_character_dialogues(
		CharacterDialogueCatalogScript.beats_for_internship_transitions(filed_report)
	)
	_queue_campus_portfolio_progress_reveals(filed_report)
	_play_shift_highlight_replay(filed_report, false)


func _play_shift_highlight_replay(report: Dictionary, zoom_camera: bool = true) -> void:
	var highlight := report.get("hen_highlight", {}) as Dictionary
	var replay := highlight.get("highlight_replay", {}) as Dictionary
	var worker_id := int(highlight.get("worker_id", -1))
	if replay.is_empty() or worker_id < 0:
		return
	var worker_view := _worker_views.get(worker_id) as ChickenView
	if worker_view == null:
		return
	var label := "%s  ·  %d EGGS" % [
		String(highlight.get("worker_name", "HEN")).to_upper(),
		int(highlight.get("eggs", 0)),
	]
	if zoom_camera and _camera_controller != null:
		_camera_controller.show_event_focus(
			worker_view.global_position + Vector3.UP * 0.82,
			label,
			float(replay.get("duration_seconds", 3.0)),
		)
	_hen_bark(worker_view, "MY SHIFT!", &"team")
	if _office_atmosphere != null:
		_office_atmosphere.pulse_strategy_reward()


func _on_capital_blueprint_requested() -> void:
	_open_capital_blueprint(false, _flockwatch_open)


func _open_capital_blueprint(
	restore_review: bool = false,
	restore_flockwatch: bool = false,
) -> void:
	_build_capital_planning_surfaces()
	var restore_focus := get_viewport().gui_get_focus_owner()
	if restore_focus == null:
		restore_focus = _flockwatch_toggle
	_begin_capital_modal_hold()
	_capital_blueprint_restore_review = restore_review
	_capital_blueprint_restore_flockwatch = restore_flockwatch
	if _day_review_scrim != null:
		_day_review_scrim.visible = false
	_set_flockwatch_open(false)
	if _commissioning_reveal_ui != null:
		_commissioning_reveal_ui.call("hide_reveal")
	if _campus_portfolio_reveal_ui != null:
		_campus_portfolio_reveal_ui.call("hide_reveal")
	_clear_campus_portfolio_reveal_target()
	_capital_blueprint_ui.call("set_restore_focus", restore_focus)
	var shared_snapshot := _simulation.snapshot()
	_capital_blueprint_ui.call("show_blueprint", shared_snapshot.duplicate(true))
	_set_capital_modal_interaction(true)
	_ticker_label.text = "CAPITAL BLUEPRINT OPEN. Compare permanent rooms, obligations, and unlock gates."
	_publish_web_diagnostic_state(shared_snapshot)


func _on_capital_blueprint_close_requested() -> void:
	# Restore the originating surface first so CapitalBlueprintUI can verify that
	# its recorded focus target is visible before deferring grab_focus(). Both
	# operations complete in this input turn, so the office is never exposed.
	_restore_capital_origin()
	if (
		_capital_blueprint_ui != null
		and bool(_capital_blueprint_ui.call("is_open"))
	):
		_capital_blueprint_ui.call("hide_blueprint", true)
	_publish_web_diagnostic_state(_simulation.snapshot())


func _on_capital_blueprint_preview_requested(_facility_id: StringName) -> void:
	_publish_web_diagnostic_state(_simulation.snapshot())


func _on_capital_blueprint_pin_requested(facility_id: StringName) -> void:
	var result := _simulation.pin_capital_plan(facility_id)
	if not bool(result.get("accepted", false)):
		_publish_economic_action_hold(
			"CAPITAL PLAN",
			"REVIEW FACILITY",
			String(result.get("reason", "The selected facility could not be pinned.")),
			"Capital plan",
		)
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"capital_plan")
		return
	var snapshot := _simulation.snapshot()
	if _capital_blueprint_ui != null:
		_capital_blueprint_ui.call("apply_snapshot", snapshot)
	if _staffing_ui != null:
		_staffing_ui.apply_snapshot(snapshot)
	_ticker_label.text = "CAPITAL PLAN PINNED. Flockwatch will keep this parcel visible."
	if _audio_feedback != null:
		_audio_feedback.play_policy_stamp()


func _on_economic_watch_requested(watch_id: StringName) -> void:
	var result := _simulation.pin_economic_watch(watch_id)
	if not bool(result.get("accepted", false)):
		_publish_economic_action_hold(
			"WATCH",
			"REVIEW METRIC",
			String(result.get(
				"reason",
				"The selected management metric could not be pinned.",
			)),
			"Management watch",
		)
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"economic_watch")
		return
	var watch := (
		_simulation.economic_briefing_snapshot().get("management_watch", {})
		as Dictionary
	).get("selected", {}) as Dictionary
	_ticker_label.text = "MANAGEMENT WATCH PINNED / %s. %s" % [
		String(watch.get("label", watch_id)).to_upper(),
		String(watch.get("status_label", "FILED")).to_upper(),
	]
	if _audio_feedback != null:
		_audio_feedback.play_ui_tick()


func _on_economic_watch_open_requested(page_id: StringName) -> void:
	_open_flockwatch_page(page_id)
	_publish_web_diagnostic_state(_simulation.snapshot())


func _on_capital_blueprint_purchase_requested(facility_id: StringName) -> void:
	_on_facility_purchase_requested(facility_id)


func _on_campus_expansion_requested() -> void:
	_build_capital_planning_surfaces()
	_begin_capital_modal_hold()
	if _capital_blueprint_ui != null:
		_capital_blueprint_ui.call("hide_blueprint", false)
	if _commissioning_reveal_ui != null:
		_commissioning_reveal_ui.call("hide_reveal")
	if _campus_portfolio_reveal_ui != null:
		_campus_portfolio_reveal_ui.call("hide_reveal")
	_clear_campus_portfolio_reveal_target()
	var restore_button: Control = null
	if _capital_blueprint_ui != null:
		restore_button = _capital_blueprint_ui.find_child(
			"CapitalBlueprintCampusExpansionButton", true, false
		) as Control
	_campus_portfolio_ui.call("set_restore_focus", restore_button)
	var presented_pending_reveal := _present_pending_campus_portfolio_reveal()
	if not presented_pending_reveal:
		_campus_portfolio_ui.call("show_portfolio", _simulation.snapshot())
	_set_capital_modal_interaction(true)
	if not presented_pending_reveal:
		_ticker_label.text = "CAMPUS PORTFOLIO OPEN. Compare three deeds, four modules, contractor capacity, utilities, and named campus duty."
	_publish_web_diagnostic_state(_simulation.snapshot())


func _on_campus_portfolio_close_requested() -> void:
	if _campus_portfolio_ui != null:
		_campus_portfolio_ui.call("hide_portfolio", false)
	if _capital_blueprint_ui != null:
		_capital_blueprint_ui.call("show_blueprint", _simulation.snapshot())
	_set_capital_modal_interaction(true)
	_ticker_label.text = "CAPITAL BLUEPRINT OPEN. The campus portfolio remains filed with every permanent project."
	_publish_web_diagnostic_state(_simulation.snapshot())


func _on_campus_portfolio_north_details_requested() -> void:
	if _campus_portfolio_ui == null or _campus_expansion_ui == null:
		return
	_campus_expansion_restore_portfolio = true
	var restore_button := _campus_portfolio_ui.find_child(
		"CampusPortfolioNorthMeadowDetailsButton",
		true,
		false,
	) as Control
	_campus_portfolio_ui.call("hide_portfolio", false)
	_campus_expansion_ui.call("set_restore_focus", restore_button)
	_campus_expansion_ui.call("show_planner", _simulation.snapshot())
	_set_capital_modal_interaction(true)
	_ticker_label.text = "NORTH MEADOW DETAILS OPEN. File the shared routes, power trunk, cold loop, and routing pod."
	_publish_web_diagnostic_state(_simulation.snapshot())


func _on_campus_expansion_close_requested() -> void:
	if (
		_campus_expansion_ui != null
		and bool(_campus_expansion_ui.call("is_open"))
	):
		_campus_expansion_ui.call("hide_planner", false)
	if _campus_expansion_restore_portfolio:
		_campus_expansion_restore_portfolio = false
		if _campus_portfolio_ui != null:
			_campus_portfolio_ui.call("show_portfolio", _simulation.snapshot())
		_set_capital_modal_interaction(true)
		_ticker_label.text = "CAMPUS PORTFOLIO OPEN. North Meadow utilities now feed every filed parcel."
		_publish_web_diagnostic_state(_simulation.snapshot())
		return
	if _capital_blueprint_ui != null:
		_capital_blueprint_ui.call("show_blueprint", _simulation.snapshot())
	_set_capital_modal_interaction(true)
	_ticker_label.text = "CAPITAL BLUEPRINT OPEN. North Meadow remains filed with the permanent campus plan."
	_publish_web_diagnostic_state(_simulation.snapshot())


func _on_campus_portfolio_deed_requested(parcel_id: StringName) -> void:
	_resolve_campus_portfolio_action(
		_simulation.purchase_campus_portfolio_deed(parcel_id),
		"campus_portfolio_deed_%s" % String(parcel_id),
		parcel_id,
	)


func _on_campus_portfolio_project_requested(
	module_id: StringName,
	pad_id: StringName,
) -> void:
	var parcel_id := (
		&"creekside_yard" if String(pad_id).begins_with("creekside") else &"orchard_row"
	)
	_resolve_campus_portfolio_action(
		_simulation.authorize_campus_portfolio_project(module_id, pad_id),
		"campus_portfolio_project_%s_%s" % [String(module_id), String(pad_id)],
		parcel_id,
	)


func _on_campus_portfolio_staff_assignment_requested(
	module_id: StringName,
	worker_id: Variant,
) -> void:
	_resolve_campus_portfolio_action(
		_simulation.assign_campus_portfolio_worker(module_id, int(worker_id)),
		"campus_portfolio_staff_%s_%d" % [String(module_id), int(worker_id)],
		_campus_portfolio_module_parcel(module_id),
	)


func _on_campus_portfolio_staff_unassignment_requested(module_id: StringName) -> void:
	_resolve_campus_portfolio_action(
		_simulation.unassign_campus_portfolio_worker(module_id),
		"campus_portfolio_unstaff_%s" % String(module_id),
		_campus_portfolio_module_parcel(module_id),
	)


func _campus_portfolio_module_parcel(module_id: StringName) -> StringName:
	for module_value: Variant in _simulation.campus_portfolio_snapshot().get("modules", []) as Array:
		if module_value is Dictionary and StringName(String((module_value as Dictionary).get("id", ""))) == module_id:
			return StringName(String((module_value as Dictionary).get("parcel_id", "")))
	return &""


func _campus_portfolio_worker_posts(snapshot: Dictionary) -> Dictionary[int, Dictionary]:
	var result: Dictionary[int, Dictionary] = {}
	var projection_value: Variant = snapshot.get("campus_portfolio", {})
	if not projection_value is Dictionary:
		return result
	for module_value: Variant in (projection_value as Dictionary).get("modules", []) as Array:
		if not module_value is Dictionary:
			continue
		var module := module_value as Dictionary
		var worker_id := int(module.get("worker_id", -1))
		var module_id := StringName(String(module.get("id", "")))
		var pad_id := StringName(String(module.get("pad_id", "")))
		if (
			worker_id < 0
			or module_id == &""
			or pad_id == &""
			or not bool(module.get("installed", false))
			or not campus_duty_position(pad_id).is_finite()
		):
			continue
		result[worker_id] = {
			"module_id": module_id,
			"pad_id": pad_id,
		}
	return result


func _sync_campus_worker_duties(snapshot: Dictionary) -> void:
	var desired := _campus_portfolio_worker_posts(snapshot)
	for worker_id_value: Variant in _campus_worker_assignments.keys().duplicate():
		var worker_id := int(worker_id_value)
		var desired_post: Dictionary = desired.get(worker_id, {})
		var desired_module := StringName(String(desired_post.get("module_id", "")))
		var desired_pad := StringName(String(desired_post.get("pad_id", "")))
		if (
			desired_module == _campus_worker_assignments.get(worker_id, &"")
			and desired_pad == _campus_worker_pads.get(worker_id, &"")
		):
			continue
		var old_pad: StringName = _campus_worker_pads.get(worker_id, &"")
		var view := _worker_views.get(worker_id) as ChickenView
		if view != null and is_instance_valid(view) and old_pad != &"":
			view.return_from_campus_duty(campus_duty_return_route(view.desk_index, old_pad))
		_campus_worker_assignments.erase(worker_id)
		_campus_worker_pads.erase(worker_id)

	for worker_id: int in desired:
		var post: Dictionary = desired[worker_id]
		var module_id := StringName(String(post.get("module_id", "")))
		var pad_id := StringName(String(post.get("pad_id", "")))
		var view := _worker_views.get(worker_id) as ChickenView
		if view == null or not is_instance_valid(view):
			continue
		if (
			_campus_worker_assignments.get(worker_id, &"") == module_id
			and _campus_worker_pads.get(worker_id, &"") == pad_id
			and view.has_campus_duty_assignment()
		):
			continue
		var outbound := campus_duty_outbound_route(view.desk_index, pad_id)
		if outbound.is_empty():
			continue
		_campus_worker_assignments[worker_id] = module_id
		_campus_worker_pads[worker_id] = pad_id
		view.assign_campus_duty(
			outbound,
			campus_duty_position(pad_id),
			campus_duty_face_point(pad_id),
		)


func _resolve_campus_portfolio_action(
	result: Dictionary,
	checkpoint_reason: String,
	parcel_id: StringName,
) -> void:
	var snapshot := _simulation.snapshot()
	if (
		_campus_portfolio_ui != null
		and bool(_campus_portfolio_ui.call("is_open"))
	):
		_campus_portfolio_ui.call("apply_snapshot", snapshot)
	if not bool(result.get("accepted", false)):
		_publish_economic_action_hold(
			"CAMPUS FILE",
			"REVIEW PROJECT",
			String(result.get(
				"reason",
				"Review the parcel, project dependencies, and available campus duty.",
			)),
			"Campus portfolio file",
		)
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"campus_portfolio")
		_publish_web_diagnostic_state(snapshot)
		return
	_ticker_label.text = String(result.get("outcome", "CAMPUS PORTFOLIO FILE AUTHORIZED."))
	if _audio_feedback != null:
		_audio_feedback.play_policy_stamp()
	var receipt_value: Variant = result.get("receipt", {})
	var receipt := receipt_value as Dictionary if receipt_value is Dictionary else {}
	for started_value: Variant in result.get("started", []) as Array:
		if started_value is Dictionary:
			_enqueue_campus_portfolio_progress_reveal(started_value as Dictionary)
	if not receipt.is_empty():
		if _campus_portfolio_ui != null:
			_campus_portfolio_ui.call("hide_portfolio", false)
		_show_campus_portfolio_reveal(receipt, result, snapshot)
	_publish_web_diagnostic_state(snapshot)


func _queue_campus_portfolio_progress_reveals(report: Dictionary) -> void:
	var progress_value: Variant = report.get("campus_portfolio_progress", {})
	if not progress_value is Dictionary:
		return
	var progress := progress_value as Dictionary
	# Completions are the strongest day-boundary result and should be the first
	# thing the player sees on returning to campus planning. A newly mobilized
	# queued project follows it without interrupting the Farmer Review.
	for completed_value: Variant in progress.get("completed", []) as Array:
		if completed_value is Dictionary:
			_enqueue_campus_portfolio_progress_reveal(completed_value as Dictionary)
	for started_value: Variant in progress.get("started", []) as Array:
		if started_value is Dictionary:
			_enqueue_campus_portfolio_progress_reveal(started_value as Dictionary)


func _enqueue_campus_portfolio_progress_reveal(progress_record: Dictionary) -> void:
	var receipt_value: Variant = progress_record.get("receipt", progress_record)
	if not receipt_value is Dictionary:
		return
	var receipt := (receipt_value as Dictionary).duplicate(true)
	if receipt.is_empty():
		return
	var receipt_id := int(receipt.get("receipt_id", 0))
	var project_id := int(receipt.get("project_id", 0))
	var action_id := StringName(String(receipt.get("action_id", "")))
	for pending: Dictionary in _pending_campus_portfolio_reveals:
		var pending_receipt := pending.get("receipt", {}) as Dictionary
		if receipt_id > 0 and int(pending_receipt.get("receipt_id", 0)) == receipt_id:
			return
	if action_id == &"complete_project" and project_id > 0:
		for pending_index in range(_pending_campus_portfolio_reveals.size() - 1, -1, -1):
			var pending_receipt := (
				_pending_campus_portfolio_reveals[pending_index].get("receipt", {}) as Dictionary
			)
			if (
				int(pending_receipt.get("project_id", 0)) == project_id
				and StringName(String(pending_receipt.get("action_id", ""))) == &"start_project"
			):
				_pending_campus_portfolio_reveals.remove_at(pending_index)
	_pending_campus_portfolio_reveals.append({
		"receipt": receipt,
		"progress": progress_record.duplicate(true),
	})


func _present_pending_campus_portfolio_reveal() -> bool:
	if _pending_campus_portfolio_reveals.is_empty():
		return false
	var envelope := _pending_campus_portfolio_reveals.pop_front() as Dictionary
	var receipt_value: Variant = envelope.get("receipt", {})
	if not receipt_value is Dictionary or (receipt_value as Dictionary).is_empty():
		return _present_pending_campus_portfolio_reveal()
	_show_campus_portfolio_reveal(
		receipt_value as Dictionary,
		envelope.get("progress", {}) as Dictionary,
		_simulation.snapshot(),
	)
	return true


func _show_campus_portfolio_reveal(
		receipt: Dictionary,
		result: Dictionary,
		snapshot: Dictionary,
) -> void:
	if receipt.is_empty():
		return
	_build_capital_planning_surfaces()
	# A campus receipt is the new blocking authority. Retire any decision-result
	# cards before they can float above the exposed world and compete with the
	# parcel marker, while retaining their semantic history in the archived receipt.
	_yield_transient_feedback_to(&"campus_portfolio_reveal")
	_begin_capital_modal_hold()
	if _capital_blueprint_ui != null:
		_capital_blueprint_ui.call("hide_blueprint", false)
	if _campus_portfolio_ui != null:
		_campus_portfolio_ui.call("hide_portfolio", false)
	if _commissioning_reveal_ui != null:
		_commissioning_reveal_ui.call("hide_reveal")
	var context := _campus_portfolio_reveal_context(receipt, result, snapshot)
	_focus_campus_portfolio_reveal(receipt, context)
	_campus_portfolio_reveal_ui.call(
		"show_reveal",
		receipt,
		context,
		_prefers_reduced_motion(),
	)
	_set_capital_modal_interaction(true)
	_ticker_label.text = String(receipt.get(
		"outcome",
		"CAMPUS RECORD FILED. Inspect the marked world result, then continue or return to the portfolio.",
	))


func _campus_portfolio_reveal_context(
		receipt: Dictionary,
		result: Dictionary,
		snapshot: Dictionary,
) -> Dictionary:
	var portfolio_value: Variant = snapshot.get("campus_portfolio", {})
	var portfolio := portfolio_value as Dictionary if portfolio_value is Dictionary else {}
	var parcel_id := StringName(String(receipt.get("parcel_id", "")))
	var module_id := StringName(String(receipt.get("module_id", "")))
	var pad_id := StringName(String(receipt.get("pad_id", "")))
	var worker_id := int(receipt.get("worker_id", -1))
	var parcel: Dictionary = {}
	var pad: Dictionary = {}
	for parcel_value: Variant in portfolio.get("parcels", []) as Array:
		if not parcel_value is Dictionary:
			continue
		var candidate := parcel_value as Dictionary
		if StringName(String(candidate.get("id", ""))) != parcel_id:
			continue
		parcel = candidate
		for pad_value: Variant in candidate.get("pads", []) as Array:
			if (
				pad_value is Dictionary
				and StringName(String((pad_value as Dictionary).get("id", ""))) == pad_id
			):
				pad = pad_value as Dictionary
				break
		break
	var module: Dictionary = {}
	for module_value: Variant in portfolio.get("modules", []) as Array:
		if (
			module_value is Dictionary
			and StringName(String((module_value as Dictionary).get("id", ""))) == module_id
		):
			module = module_value as Dictionary
			break
	var worker_name := String(module.get("worker_name", "")).strip_edges()
	if worker_id >= 0:
		for worker_value: Variant in snapshot.get("workers", []) as Array:
			if worker_value is Dictionary and int((worker_value as Dictionary).get("id", -1)) == worker_id:
				worker_name = String((worker_value as Dictionary).get("name", worker_name))
				break
		if worker_name.is_empty():
			for assignment_value: Variant in portfolio.get("workers", []) as Array:
				if (
					assignment_value is Dictionary
					and int((assignment_value as Dictionary).get("worker_id", -1)) == worker_id
				):
					worker_name = String((assignment_value as Dictionary).get("worker_name", ""))
					break
	var effect_lines: Array = []
	if not module.is_empty():
		effect_lines = (module.get("benefits", []) as Array).duplicate(true)
	elif not parcel.is_empty():
		effect_lines = (parcel.get("benefit_lines", []) as Array).duplicate(true)
	return {
		"parcel_name": String(parcel.get("name", _campus_portfolio_title(parcel_id))),
		"module_name": String(module.get("name", _campus_portfolio_title(module_id))),
		"pad_name": String(pad.get("name", _campus_portfolio_title(pad_id))),
		"worker_name": worker_name,
		"effect_lines": effect_lines,
		"outcome": String(receipt.get("outcome", result.get("outcome", "Campus receipt filed."))),
		"has_fund_before": result.has("fund_before_cents") and result.has("fund_after_cents"),
		"fund_before_cents": int(result.get("fund_before_cents", 0)),
		"fund_after_cents": int(result.get("fund_after_cents", 0)),
		"has_spendable_after": result.has("projected_spendable_fund_cents"),
		"spendable_after_cents": int(result.get("projected_spendable_fund_cents", 0)),
	}


func _campus_portfolio_title(id: StringName) -> String:
	return String(id).replace("_", " ").capitalize() if id != &"" else ""


func _focus_campus_portfolio_reveal(receipt: Dictionary, context: Dictionary) -> void:
	var parcel_id := StringName(String(receipt.get("parcel_id", "")))
	var pad_id := StringName(String(receipt.get("pad_id", "")))
	var action_id := StringName(String(receipt.get("action_id", "")))
	var footprint := (
		CampusPortfolioVisualScript.declared_pad_footprint(pad_id)
		if pad_id != &"" else
		CampusPortfolioVisualScript.declared_footprint(parcel_id)
	)
	var visual: Node3D = null
	if _office_storytelling != null:
		visual = _office_storytelling.campus_portfolio_visual
	if visual == null:
		visual = find_child("CampusPortfolioVisual", true, false) as Node3D
	if visual != null and visual.has_method("show_reveal_target"):
		visual.call("show_reveal_target", parcel_id, pad_id, action_id)
	if _camera_controller == null or footprint.size.x <= 0.0 or footprint.size.y <= 0.0:
		return
	var center := footprint.get_center()
	var label_parts: Array[String] = []
	var module_name := String(context.get("module_name", "")).strip_edges()
	var pad_name := String(context.get("pad_name", "")).strip_edges()
	var parcel_name := String(context.get("parcel_name", "CAMPUS PARCEL")).strip_edges()
	if not module_name.is_empty():
		label_parts.append(module_name.to_upper())
	if not pad_name.is_empty():
		label_parts.append(pad_name.to_upper())
	if label_parts.is_empty():
		label_parts.append(parcel_name.to_upper())
	_camera_controller.focus_point(
		Vector3(center.x, 1.10, center.y),
		" / ".join(label_parts),
		0.32,
		clampf(maxf(footprint.size.x, footprint.size.y) * 1.38, 10.5, 16.5),
	)


func _clear_campus_portfolio_reveal_target() -> void:
	var visual: Node3D = null
	if _office_storytelling != null:
		visual = _office_storytelling.campus_portfolio_visual
	if visual == null:
		visual = find_child("CampusPortfolioVisual", true, false) as Node3D
	if visual != null and visual.has_method("hide_reveal_target"):
		visual.call("hide_reveal_target")


func _on_campus_portfolio_reveal_continue_requested() -> void:
	if _campus_portfolio_reveal_ui != null:
		_campus_portfolio_reveal_ui.call("hide_reveal")
	_clear_campus_portfolio_reveal_target()
	if _present_pending_campus_portfolio_reveal():
		_publish_web_diagnostic_state(_simulation.snapshot())
		return
	_restore_capital_origin()
	_publish_web_diagnostic_state(_simulation.snapshot())


func _on_campus_portfolio_reveal_return_requested() -> void:
	if _campus_portfolio_reveal_ui != null:
		_campus_portfolio_reveal_ui.call("hide_reveal")
	_clear_campus_portfolio_reveal_target()
	var shared_snapshot := _simulation.snapshot()
	if _campus_portfolio_ui != null:
		_campus_portfolio_ui.call("show_portfolio", shared_snapshot.duplicate(true))
	_set_capital_modal_interaction(true)
	_ticker_label.text = "CAMPUS PORTFOLIO OPEN. The filed result remains permanent in the live campus and receipt archive."
	_publish_web_diagnostic_state(shared_snapshot)


func _on_campus_parcel_purchase_requested(parcel_id: StringName) -> void:
	_resolve_campus_authorization(
		_simulation.purchase_campus_parcel(parcel_id),
		"campus_parcel_%s" % String(parcel_id),
	)


func _on_campus_service_connect_requested(service_id: StringName) -> void:
	_resolve_campus_authorization(
		_simulation.commission_campus_service(service_id),
		"campus_service_%s" % String(service_id),
	)


func _on_campus_pod_place_requested(socket_id: StringName) -> void:
	_resolve_campus_authorization(
		_simulation.place_campus_module(CAMPUS_ROUTING_POD_ID, socket_id),
		"campus_pod_place_%s" % String(socket_id),
	)


func _on_campus_pod_relocate_requested(
		from_socket_id: StringName,
		to_socket_id: StringName,
) -> void:
	var campus := _simulation.campus_expansion_snapshot()
	if StringName(String(campus.get("pod_socket_id", ""))) != from_socket_id:
		_publish_economic_action_hold(
			"POD MOVE",
			"REFRESH SOCKET",
			"The placement file changed. Review the current Egg Routing Pod socket before moving it.",
			"Egg Routing Pod move",
		)
		if _campus_expansion_ui != null:
			_campus_expansion_ui.call("set_snapshot", _simulation.snapshot())
		return
	_resolve_campus_authorization(
		_simulation.relocate_campus_module(CAMPUS_ROUTING_POD_ID, to_socket_id),
		"campus_pod_relocate_%s_to_%s" % [String(from_socket_id), String(to_socket_id)],
	)


func _resolve_campus_authorization(result: Dictionary, checkpoint_reason: String) -> void:
	var snapshot := _simulation.snapshot()
	if _campus_expansion_ui != null:
		_campus_expansion_ui.call("set_snapshot", snapshot)
	if not bool(result.get("accepted", false)):
		_publish_economic_action_hold(
			"MEADOW FILE",
			"REVIEW GATE",
			String(result.get(
				"reason",
				"Review North Meadow ownership, services, capacity, and placement terms.",
			)),
			"North Meadow filing",
		)
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"campus_authorization")
		_publish_web_diagnostic_state(snapshot)
		return
	_ticker_label.text = String(result.get("outcome", "NORTH MEADOW FILING COMMISSIONED."))
	if _audio_feedback != null:
		_audio_feedback.play_policy_stamp()
	_publish_web_diagnostic_state(snapshot)


func _begin_capital_modal_hold() -> void:
	if _capital_modal_holds_speed:
		return
	_capital_modal_previous_speed = _clock.speed_index if _clock != null else 0
	_capital_modal_holds_speed = true
	if _clock != null:
		_clock.set_speed(0)


func _set_capital_modal_interaction(is_open: bool) -> void:
	# Modal visibility is authoritative; this parameter remains for API
	# compatibility with the existing capital return paths.
	_refresh_floor_input_context()


func _restore_capital_origin() -> void:
	var restore_review := _capital_blueprint_restore_review
	var restore_flockwatch := _capital_blueprint_restore_flockwatch
	_capital_blueprint_restore_review = false
	_capital_blueprint_restore_flockwatch = false
	if _camera_controller != null:
		_camera_controller.show_overview()
	if restore_review and _day_review_scrim != null:
		_day_review_scrim.visible = true
		_set_capital_modal_interaction(true)
	elif restore_flockwatch:
		_set_capital_modal_interaction(false)
		_set_flockwatch_open(true)
	else:
		_set_capital_modal_interaction(false)
	if _capital_modal_holds_speed:
		var can_restore_speed := (
			not restore_review
			and (_decision_host == null or not _decision_host.visible)
			and (_day_review_scrim == null or not _day_review_scrim.visible)
		)
		if can_restore_speed and _clock != null:
			_clock.set_speed(_capital_modal_previous_speed)
		_capital_modal_holds_speed = false


func _on_commissioning_continue_requested() -> void:
	if _commissioning_reveal_ui != null:
		_commissioning_reveal_ui.call("hide_reveal")
	_restore_capital_origin()
	_publish_web_diagnostic_state(_simulation.snapshot())


func _on_commissioning_return_to_blueprint_requested() -> void:
	if _commissioning_reveal_ui != null:
		_commissioning_reveal_ui.call("hide_reveal")
	var shared_snapshot := _simulation.snapshot()
	if _capital_blueprint_ui != null:
		_capital_blueprint_ui.call("show_blueprint", shared_snapshot.duplicate(true))
	_set_capital_modal_interaction(true)
	_publish_web_diagnostic_state(shared_snapshot)


func _presentation_tween(bound_node: Node = null) -> Tween:
	var tween := create_tween()
	if bound_node != null:
		tween.bind_node(bound_node)
	tween.set_speed_scale(_animation_speed_multiplier)
	return tween


func _prefers_reduced_motion() -> bool:
	var motion_mode := String(_player_preferences.get("motion_mode", "system"))
	if motion_mode == "reduced":
		return true
	if motion_mode == "full":
		return false
	if not OS.has_feature("web"):
		return false
	var window := JavaScriptBridge.get_interface("window")
	if window == null:
		return false
	# JavaScriptObject.has_method() inspects methods on the Godot wrapper, not
	# properties on window, so it reports false for the browser's matchMedia API.
	# All supported browsers expose matchMedia; call the interface directly so
	# commissioning reveals actually honor the player's OS preference.
	var query: Variant = window.matchMedia("(prefers-reduced-motion: reduce)")
	return query != null and bool(query.matches)


func _advance_after_closing_credit() -> void:
	_present_farmer_relations_gallery_review()


func _farmer_relations_gallery_projection(snapshot: Dictionary = {}) -> Dictionary:
	var source := snapshot if not snapshot.is_empty() else _simulation.snapshot()
	var nested_value: Variant = source.get("farmer_relations_gallery", {})
	if nested_value is Dictionary and not (nested_value as Dictionary).is_empty():
		return (nested_value as Dictionary).duplicate(true)
	if _simulation.has_method("farmer_relations_gallery_snapshot"):
		var projection_value: Variant = _simulation.farmer_relations_gallery_snapshot()
		if projection_value is Dictionary:
			return (projection_value as Dictionary).duplicate(true)
	return {}


func _farmer_relations_gallery_offer_open(snapshot: Dictionary = {}) -> bool:
	var gallery := _farmer_relations_gallery_projection(snapshot)
	var status := StringName(String(gallery.get(
		"campaign_status",
		gallery.get("status", ""),
	)))
	return (
		int(gallery.get("level", 0)) > 0
		and bool(gallery.get("review_open", true))
		and status in [&"offer_open", &"open", &"ready"]
	)


func _present_farmer_relations_gallery_review() -> bool:
	var snapshot := _simulation.snapshot()
	if not _farmer_relations_gallery_offer_open(snapshot):
		return false
	_clock.set_speed(0)
	if _day_review_scrim != null:
		_day_review_scrim.visible = false
	_open_flockwatch_page(FlockwatchNavigation.PAGE_GOVERNANCE_RECORDS)
	_refresh_floor_input_context()
	_set_guidance(
		"CREDIT: PUBLISH A CAMPAIGN / OR SKIP",
		&"cash",
		"Closing credit filed: publish one Gallery campaign or continue to skip.",
		&"records",
	)
	_ticker_label.text = "FARMER RELATIONS GALLERY. One public campaign may be hung from this closed shift."
	_publish_web_diagnostic_state(snapshot)
	return true


func _skip_farmer_relations_gallery_campaign() -> bool:
	if not _simulation.has_method("skip_farmer_relations_campaign"):
		_publish_economic_action_hold(
			"GALLERY CLOSE",
			"REVIEW CAMPAIGN",
			"Skip authorization is unavailable. Review the public-campaign filing.",
			"Gallery closing file",
		)
		return false
	var result_value: Variant = _simulation.skip_farmer_relations_campaign()
	var result := result_value as Dictionary if result_value is Dictionary else {}
	if not bool(result.get("accepted", false)):
		_publish_economic_action_hold(
			"GALLERY CLOSE",
			"REVIEW CAMPAIGN",
			String(result.get(
				"reason",
				"The public-campaign skip is unavailable during this closing review.",
			)),
			"Gallery closing file",
		)
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"gallery_skip")
		return false
	var snapshot := _simulation.snapshot()
	_on_snapshot_changed(snapshot)
	_ticker_label.text = String(result.get(
		"outcome",
		"No public campaign was filed for this closed shift.",
	))
	_publish_web_diagnostic_state(snapshot)
	return true


func _on_dispatch_lane_requested(lane: StringName) -> void:
	if lane not in PeckworkRoutingUI.LANE_ORDER:
		return
	if _dispatch_lane == lane:
		_clear_dispatch_mode(true)
		_publish_status_copy("%s TRAY RETURNED TO INTAKE." % _dispatch_lane_label(lane), false)
		return
	_dispatch_file_preview = _simulation.dispatch_file_preview(lane)
	_dispatch_candidates = _simulation.dispatch_candidates(lane)
	if _dispatch_candidates.is_empty():
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"routing")
		_publish_status_copy("NO EMPLOYED HEN CAN TAKE THIS TRAY.", false)
		return
	_dispatch_lane = lane
	_dispatch_recommended_worker_id = int(_dispatch_candidates[0].get("worker_id", -1))
	var recommended_name := String(_dispatch_candidates[0].get("worker_name", ""))
	_apply_dispatch_candidate_markers()
	var recommended_view := _worker_views.get(_dispatch_recommended_worker_id) as ChickenView
	if recommended_view != null:
		recommended_view.play_dispatch_recommendation_handoff(lane)
	if _routing_ui != null:
		_routing_ui.set_dispatch_state(
			_dispatch_lane,
			_dispatch_momentum_chain,
			recommended_name,
			_dispatch_reward_label,
			_dispatch_file_preview,
		)
	_publish_status_copy(
		"%s %s  •  PICK A HEN  •  %s IS THE BEST FIT"
		% [
			String(_dispatch_file_preview.get("symbol", "")),
			String(_dispatch_file_preview.get("label", _dispatch_lane_label(lane))),
			recommended_name.to_upper(),
		],
		false,
	)
	if _audio_feedback != null:
		_audio_feedback.play_ui_tick()
	_publish_web_diagnostic_state(_simulation.snapshot(true))


func _dispatch_candidate_for(worker_id: int) -> Dictionary:
	for candidate in _dispatch_candidates:
		if int(candidate.get("worker_id", -1)) == worker_id:
			return candidate
	return {}


func _apply_dispatch_candidate_markers() -> void:
	for worker_id in _worker_views:
		var view := _worker_views.get(worker_id) as ChickenView
		if view == null:
			continue
		var candidate := _dispatch_candidate_for(int(worker_id))
		view.set_dispatch_candidate(
			not candidate.is_empty(),
			int(worker_id) == _dispatch_recommended_worker_id,
			_dispatch_lane,
			bool(candidate.get("specialty_match", false)),
			bool(candidate.get("ready", false)),
			candidate,
		)


func _on_dispatch_drag_started(lane: StringName) -> void:
	if lane != _dispatch_lane:
		_on_dispatch_lane_requested(lane)
	_publish_status_copy("DRAG %s FILE  •  DROP ON A HEN OR DESK" % _dispatch_lane_label(lane), false)


func _on_dispatch_drag_moved(lane: StringName, viewport_position: Vector2) -> void:
	if lane != _dispatch_lane or _routing_ui == null:
		return
	var hovered_id := PeckworkRoutingUI.resolve_world_drop_worker(
		get_viewport().get_camera_3d(), _worker_views, _dispatch_candidates, viewport_position
	)
	for wid in _worker_views:
		var view := _worker_views.get(wid) as ChickenView
		if view != null:
			view.set_dispatch_forecast_hovered(int(wid) == hovered_id)
	var candidate := _dispatch_candidate_for(hovered_id) if hovered_id >= 0 else {}
	_routing_ui.set_dispatch_drag_hover_target(
		String(candidate.get("worker_name", "")),
		StringName(String(candidate.get("fit_tier", ""))),
		hovered_id >= 0 and hovered_id == _dispatch_recommended_worker_id,
		lane,
	)


func _on_dispatch_drag_released(lane: StringName, viewport_position: Vector2) -> void:
	for view_val in _worker_views.values():
		if view_val is ChickenView:
			(view_val as ChickenView).set_dispatch_forecast_hovered(false)
	if lane != _dispatch_lane:
		_clear_dispatch_mode(true)
		return
	var target_id := PeckworkRoutingUI.resolve_world_drop_worker(
		get_viewport().get_camera_3d(), _worker_views, _dispatch_candidates, viewport_position
	)
	if target_id >= 0 and _commit_dispatch(target_id):
		return
	_clear_dispatch_mode(true)
	_publish_status_copy("TRAY RETURNED  •  DROP ON A HEN OR DESK", false)
	if _audio_feedback != null:
		_audio_feedback.play_denied(&"routing")


func _on_dispatch_drag_canceled(_lane: StringName) -> void:
	# A pointer release below the drag threshold is an ordinary tray click; the
	# Button's pressed signal remains the sole activation edge for that gesture.
	pass


func _clear_dispatch_mode(keep_momentum: bool = true) -> void:
	_dispatch_lane = &""
	_dispatch_candidates.clear()
	_dispatch_file_preview.clear()
	_dispatch_recommended_worker_id = -1
	if not keep_momentum:
		_dispatch_momentum_chain = 0
		_dispatch_reward_label = ""
	for view_value in _worker_views.values():
		var view := view_value as ChickenView
		if view != null:
			view.set_dispatch_candidate(false)
	if _routing_ui != null:
		_routing_ui.set_dispatch_state(&"", _dispatch_momentum_chain, "", _dispatch_reward_label, {})


func _on_routing_momentum_broken(receipt: Dictionary) -> void:
	var broken_chain := int(receipt.get("broken_chain", 0))
	if broken_chain <= 0:
		return
	if _routing_ui != null:
		_routing_ui.play_dispatch_break(receipt)
	if _audio_feedback != null:
		_audio_feedback.play_denied(&"routing_flow")
	# Poor-fit dispatch publishes after its valid route receipt below. Other
	# sources have no direct player action callback, so retain one compact toast
	# while the exact cause lives in the queue tooltip and accessibility name.
	if StringName(String(receipt.get("source", ""))) != &"poor_fit":
		_publish_status_copy("FLOW x%d  >  0  ·  NEXT FIT  x1" % broken_chain, false)
	_publish_web_diagnostic_state(_simulation.snapshot(true))


func _on_routing_momentum_recovered(receipt: Dictionary) -> void:
	if int(receipt.get("recovered_chain", 0)) != 1:
		return
	if _routing_ui != null:
		_routing_ui.play_dispatch_recovery(receipt)
	_publish_web_diagnostic_state(_simulation.snapshot(true))


func _commit_dispatch(worker_id: int) -> bool:
	if _dispatch_lane == &"":
		return false
	var candidate := _dispatch_candidate_for(worker_id)
	if candidate.is_empty():
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"routing")
		return false
	var lane := _dispatch_lane
	var recommended := worker_id == _dispatch_recommended_worker_id
	var fit_tier := StringName(String(candidate.get("fit_tier", "risky")))
	var before_snapshot := _simulation.snapshot()
	var worker_before := _worker_record(before_snapshot, worker_id)
	var previous_lane := StringName(worker_before.get("assigned_lane", &""))
	var prior_undo := _routing_assignment_undo.duplicate(true)
	if not worker_before.is_empty() and previous_lane != lane:
		_routing_assignment_undo = {
			"day": int(before_snapshot.get("day", 0)),
			"worker_id": worker_id,
			"worker_name": String(worker_before.get("name", "HEN %d" % (worker_id + 1))),
			"previous_lane": previous_lane,
			"current_lane": lane,
		}
	var receipt := _simulation.dispatch_worker_to_lane(worker_id, lane)
	if not bool(receipt.get("accepted", false)):
		_routing_assignment_undo = prior_undo
		var inbox_receipt: Dictionary = _simulation.queue_claim_to_desk_inbox(worker_id, lane)
		if bool(inbox_receipt.get("accepted", false)):
			_clear_dispatch_mode(true)
			_publish_status_copy(String(inbox_receipt.get("label", "QUEUED TO DESK INBOX")), false)
			if _audio_feedback != null:
				_audio_feedback.play_ui_tick()
			return true
		_publish_status_copy(String(inbox_receipt.get("reason", receipt.get("reason", "ROUTING HELD."))), false)
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"routing")
		return false
	_dispatch_momentum_chain = int(receipt.get("momentum_chain", 0))
	var reward := receipt.get("reward", {}) as Dictionary
	var break_receipt := receipt.get("break", {}) as Dictionary
	var recovery_receipt := receipt.get("recovery", {}) as Dictionary
	var reward_id := StringName(String(reward.get("id", "")))
	_dispatch_reward_label = String(reward.get("label", ""))
	if _dispatch_reward_label.is_empty():
		var momentum := receipt.get("momentum", {}) as Dictionary
		if int(momentum.get("golden_charges", 0)) > 0:
			_dispatch_reward_label = (
				"* GOLD #%04d" % int(momentum.get("golden_target_claim_id", 0))
				if bool(momentum.get("golden_target_bound", false)) else
				"* GOLD READY"
			)
		elif int(momentum.get("peck_recharge_bank", 0)) > 0:
			_dispatch_reward_label = "PECK +1"
		elif bool(momentum.get("pace_active", false)):
			_dispatch_reward_label = "PACE +15%"
	var worker_name := String(candidate.get("worker_name", "HEN %d" % (worker_id + 1)))
	var worker_view := _worker_views.get(worker_id) as ChickenView
	if worker_view != null:
		_hen_bark(worker_view,
			"FLOW LINKED!" if recommended else "FLOW HELD." if fit_tier == &"safe" else "GAMBIT FILED.",
			&"success" if recommended else &"neutral" if fit_tier == &"safe" else &"risk",
		)
	_dispatch_last_receipt = receipt.duplicate(true)
	_last_cause_replay = {
		"available": true,
		"active": false,
		"replayed": false,
		"worker_id": worker_id,
		"worker_name": worker_name,
		"lane": String(lane),
		"file_label": String(_dispatch_file_preview.get("label", String(lane).replace("_", " ").to_upper())),
		"result_label": _dispatch_reward_label if not _dispatch_reward_label.is_empty() else ("BEST FIT" if recommended else "ROUTE FILED"),
		"path": ["FILE", "HEN", "RESULT"],
		"input": "H",
		"files_nothing": true,
		"presentation_only": true,
	}
	var delivery_started := false
	if _workstation_feedback != null:
		delivery_started = _workstation_feedback.play_dispatch_delivery(
			worker_id,
			lane,
			to_global(DISPATCH_INTAKE_SOURCE),
			recommended,
			_dispatch_momentum_chain,
			0.78,
			reward_id,
			reward,
		)
	if delivery_started and _management_presence != null:
		_management_presence.play_core_loop_sequence(
			&"route",
			reward_id if reward_id != &"" else &"filed",
		)
	_clear_dispatch_mode(true)
	if reward_id != &"":
		if (
			reward_id not in [&"team_lift", &"mastery_record"]
			and _routing_ui != null
		):
			_routing_ui.play_dispatch_reward(reward_id, _dispatch_momentum_chain, reward)
		if _audio_feedback != null:
			match reward_id:
				&"peck_recharge":
					# The physical folder landing owns this cue so the world burst,
					# charge meter, and sound refill at the same readable moment.
					pass
				&"golden_file":
					_audio_feedback.play_commendation()
				&"team_lift":
					# The folder landing owns the flock markers, compact receipt,
					# and audio cue so every channel resolves on one causal beat.
					pass
				&"mastery_record":
					# Like Team Lift, the physical record folder owns the beat.
					pass
				_:
					_audio_feedback.play_upgrade()
	if not break_receipt.is_empty():
		_publish_status_copy(
			"FLOW x%d  >  0  ·  NEXT FIT  x1" % int(break_receipt.get("broken_chain", 0)),
			false,
		)
	elif not recovery_receipt.is_empty():
		_publish_status_copy(
			"FIT LINKED  x1  ·  %s FROM %s" % [worker_name.to_upper(), _dispatch_lane_label(lane)],
			false,
		)
	else:
		var route_result_copy := (
			"FLOW +1 · FIT %d" % _dispatch_momentum_chain
			if recommended else
			"FLOW HELD" if fit_tier == &"safe" else "FLOW RESET"
		)
		var reward_copy := "  •  %s" % _dispatch_reward_label if not _dispatch_reward_label.is_empty() else ""
		var route_status_copy := "%s > %s  •  %s%s  •  NEXT FILE READY" % [
			worker_name.to_upper(),
			_dispatch_lane_label(lane),
			route_result_copy,
			reward_copy,
		]
		var route_accessible_copy := "%s route filed: %s to %s." % [
			"Best-fit flow" if recommended else "Safe hold" if fit_tier == &"safe" else "Risky gambit",
			worker_name,
			_dispatch_lane_label(lane).to_lower(),
		]
		if recommended:
			route_accessible_copy += " Best-fit streak %d." % _dispatch_momentum_chain
		if not _dispatch_reward_label.is_empty():
			route_accessible_copy += " Reward: %s." % _dispatch_reward_label
		route_accessible_copy += " The next file is ready."
		_publish_status_copy(route_status_copy, false)
		if _ticker_label != null and _ticker_label.text == route_status_copy:
			_ticker_label.tooltip_text = route_accessible_copy
			_ticker_label.accessibility_name = route_accessible_copy
	_dismiss_routing_return_cue(receipt, delivery_started)
	_publish_web_diagnostic_state(_simulation.snapshot(true))
	return true


func _on_routing_reward_presented(
	_worker_id: int,
	reward: Dictionary,
	chain: int,
) -> void:
	var reward_id := StringName(String(reward.get("id", "")))
	_begin_payoff_breath()
	match reward_id:
		&"peck_recharge":
			var presented := (
				_routing_ui != null
				and _routing_ui.play_priority_peck_recharge(reward, chain)
			)
			if presented and _audio_feedback != null:
				_audio_feedback.play_attention_restored()
		&"team_lift":
			var authority_key := String(reward.get("authority_key", ""))
			if authority_key.is_empty():
				authority_key = "%d:%d" % [chain, int(reward.get("worker_id", -1))]
			if authority_key == _last_team_lift_authority_key:
				return
			_last_team_lift_authority_key = authority_key
			var presented_worker_ids: Array[int] = []
			for affected_value in reward.get("affected_workers", []):
				var affected := affected_value as Dictionary
				var affected_worker_id := int(affected.get("worker_id", -1))
				var affected_view := _worker_views.get(affected_worker_id) as ChickenView
				if affected_view == null or not is_instance_valid(affected_view):
					continue
				var worker_receipt := affected.duplicate(true)
				worker_receipt["authority_key"] = authority_key
				if affected_view.play_team_lift_feedback(worker_receipt):
					presented_worker_ids.append(affected_worker_id)
			_last_team_lift_presentation = {
				"authority_key": authority_key,
				"chain": chain,
				"presented_worker_ids": presented_worker_ids,
				"presented_count": presented_worker_ids.size(),
				"affected_count": int(reward.get("affected_count", 0)),
				"accessible_text": String(reward.get("accessible_text", "")),
			}
			if _routing_ui != null:
				_routing_ui.play_dispatch_reward(reward_id, chain, reward)
			if _audio_feedback != null and not presented_worker_ids.is_empty():
				_audio_feedback.play_commendation()
		&"mastery_record":
			var authority_key := String(reward.get("authority_key", ""))
			if authority_key.is_empty():
				authority_key = "%d:%d" % [chain, int(reward.get("worker_id", -1))]
			if authority_key == _last_routing_mastery_authority_key:
				return
			_last_routing_mastery_authority_key = authority_key
			_routing_mastery_presentation_serial += 1
			_last_routing_mastery_presentation = {
				"serial": _routing_mastery_presentation_serial,
				"authority_key": authority_key,
				"chain": chain,
				"worker_id": int(reward.get("worker_id", -1)),
				"record_before": int(reward.get("record_before", 0)),
				"record_after": int(reward.get("record_after", chain)),
				"accessible_text": String(reward.get("accessible_text", "")),
			}
			if _routing_ui != null:
				_routing_ui.play_dispatch_reward(reward_id, chain, reward)
			if _audio_feedback != null:
				_audio_feedback.play_commendation()
	_publish_web_diagnostic_state(_simulation.snapshot(true))


func _on_dispatch_landing_presented(
	worker_id: int,
	receipt: Dictionary,
) -> void:
	var linked_settlement := _accept_route_settlement_landing(worker_id, receipt)
	var released_on_landing := false
	if linked_settlement:
		released_on_landing = _release_deferred_settlement_feedback_if_ready()
	if not released_on_landing and _audio_feedback != null:
		_audio_feedback.play_dispatch_landing(bool(receipt.get("recommended", false)))
	if linked_settlement and not released_on_landing:
		# Another genuine attention owner can still delay the financial fan. Keep
		# the physical folder audible now and record that its later receipt release
		# must not claim to have replaced this cue.
		_settlement_feedback_route_handoff["physical_landing_cue_played"] = true
	_publish_web_diagnostic_state(_simulation.snapshot(true))


func _on_dispatch_work_started_presented(
	_worker_id: int,
	receipt: Dictionary,
) -> void:
	if _audio_feedback != null:
		_audio_feedback.play_dispatch_work_started(
			bool(receipt.get("recommended", false)),
		)
	_publish_web_diagnostic_state(_simulation.snapshot(true))


func _dispatch_lane_label(lane: StringName) -> String:
	match lane:
		&"nest_damage":
			return "NEST"
		&"predator_loss":
			return "PREDATOR"
		&"appeals":
			return "APPEALS"
	return String(lane).replace("_", " ").to_upper()


func _on_worker_assignment_requested(worker_id: int, lane: StringName) -> void:
	var before_snapshot := _simulation.snapshot()
	var worker_before := _worker_record(before_snapshot, worker_id)
	var previous_lane := StringName(worker_before.get("assigned_lane", &""))
	var assignment_changed := not worker_before.is_empty() and previous_lane != lane
	var prior_undo := _routing_assignment_undo.duplicate(true)
	if (
		not worker_before.is_empty()
		and previous_lane != lane
		and previous_lane in PeckworkRoutingUI.ASSIGNMENT_ORDER
		and lane in PeckworkRoutingUI.ASSIGNMENT_ORDER
	):
		# Install the one-level command before simulation emits its synchronous
		# snapshot, keeping the visible Undo control in the same settled frame.
		_routing_assignment_undo = {
			"day": int(before_snapshot.get("day", 0)),
			"worker_id": worker_id,
			"worker_name": String(worker_before.get(
				"name",
				"HEN %d" % (worker_id + 1),
			)),
			"previous_lane": previous_lane,
			"current_lane": lane,
		}
	if not _simulation.set_worker_assignment(worker_id, lane):
		_routing_assignment_undo = prior_undo
		_publish_status_copy(
			"ROUTE HELD  ·  PICK ACTIVE HEN",
			true,
			"Route held. That hen or tray is no longer active. Reopen Flockwatch Flock and choose a current employed hen.",
		)
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"routing")
		return
	var worker_name := "HEN %d" % (worker_id + 1)
	for worker_value in _simulation.snapshot().get("workers", []):
		var worker := worker_value as Dictionary
		if int(worker.get("id", -1)) == worker_id:
			worker_name = String(worker.get("name", worker_name))
			break
	var lane_label := "AUTO SORT" if lane == &"auto" else String(lane).replace("_", " ").to_upper()
	_ticker_label.text = "%s ROUTED TO %s. Current files finish before the new tray applies." % [worker_name.to_upper(), lane_label]
	if _audio_feedback != null:
		_audio_feedback.play_ui_tick()
	var fit_restored := _record_adaptive_route_outcome(worker_before, lane, assignment_changed)
	if assignment_changed and lane == StringName(worker_before.get("specialty", &"")):
		var hen := _worker_views.get(worker_id) as ChickenView
		if hen != null:
			_hen_bark(hen, "MY SPECIALTY!", &"success")
		if not fit_restored:
			_publish_status_copy("SPECIALTY MATCH · FASTER WORK ON MATCHING FILES", false)
	_update_guidance(_simulation.snapshot())


func _record_adaptive_route_outcome(
	worker_before: Dictionary,
	lane: StringName,
	assignment_changed: bool,
) -> bool:
	# Manual out-of-specialty routing is a valid strategy, so one choice never
	# triggers coaching. Only two consecutive changed assignments establish a
	# useful pattern, and the resulting HUD cue remains optional and temporary.
	if (
		not assignment_changed
		or worker_before.is_empty()
		or String(_player_preferences.get("guidance_mode", "full")) == "off"
	):
		return false
	var specialty := StringName(String(worker_before.get("specialty", "")))
	var secondary := StringName(String(worker_before.get("secondary_specialty", "")))
	var credentialed := (
		lane == &"auto"
		or lane == specialty
		or (secondary != &"" and lane == secondary)
	)
	if credentialed:
		var now_msec := Time.get_ticks_msec()
		var corrected_coached_hen := (
			bool(_adaptive_route_recovery.get("active", false))
			and now_msec < int(_adaptive_route_recovery.get("expires_at_msec", 0))
			and int(_adaptive_route_recovery.get("worker_id", -1))
			== int(worker_before.get("id", -2))
		)
		_clear_adaptive_route_recovery()
		if corrected_coached_hen:
			_publish_adaptive_route_success(worker_before, lane)
		return corrected_coached_hen
	var now_msec := Time.get_ticks_msec()
	if (
		_adaptive_route_last_miss_at_msec > 0
		and now_msec - _adaptive_route_last_miss_at_msec
		> ADAPTIVE_ROUTE_RECOVERY_HOLD_MSEC
	):
		_clear_adaptive_route_recovery()
	_adaptive_route_miss_streak += 1
	_adaptive_route_last_miss_at_msec = now_msec
	if _adaptive_route_miss_streak < ADAPTIVE_ROUTE_MISS_THRESHOLD:
		_adaptive_route_recovery.clear()
		return false
	var worker_id := int(worker_before.get("id", -1))
	var worker_name := String(worker_before.get(
		"name",
		"HEN %d" % (worker_id + 1),
	)).strip_edges()
	if worker_name.is_empty():
		worker_name = "HEN %d" % (worker_id + 1)
	_adaptive_route_recovery = {
		"active": true,
		"worker_id": worker_id,
		"worker_name": worker_name,
		"specialty": String(specialty),
		"specialty_label": _dispatch_lane_label(specialty),
		"last_lane": String(lane),
		"miss_streak": _adaptive_route_miss_streak,
		"expires_at_msec": now_msec + ADAPTIVE_ROUTE_RECOVERY_HOLD_MSEC,
	}
	return false


func _publish_adaptive_route_success(worker: Dictionary, lane: StringName) -> void:
	# This is the newest consequence of a deliberate player action. Retire any
	# older decision receipt so the browser live region announces the recovery
	# while its bounded toast is still visible.
	_retire_action_outcome_receipts(&"adaptive_route_recovery", false)
	var worker_id := int(worker.get("id", -1))
	var worker_name := String(worker.get(
		"name",
		"HEN %d" % (worker_id + 1),
	)).strip_edges()
	if worker_name.is_empty():
		worker_name = "HEN %d" % (worker_id + 1)
	var lane_label := "AUTO" if lane == &"auto" else _dispatch_lane_label(lane)
	var exact_detail := (
		"Routing fit restored. %s now uses Auto, which favors filed specialties and urgent deadlines. The repeated out-of-fit pattern is cleared."
		% worker_name
		if lane == &"auto" else
		"Routing fit restored. %s now uses %s, one of this hen's filed specialties. The repeated out-of-fit pattern is cleared."
		% [worker_name, lane_label]
	)
	_publish_status_copy(
		"FIT RESTORED  ·  %s  >  %s" % [worker_name.to_upper(), lane_label],
		true,
		exact_detail,
	)
	if _audio_feedback != null:
		_audio_feedback.play_attention_restored()


func _clear_adaptive_route_recovery() -> void:
	_adaptive_route_miss_streak = 0
	_adaptive_route_last_miss_at_msec = 0
	_adaptive_route_recovery.clear()


func _adaptive_route_recovery_diagnostic_state() -> Dictionary:
	var state := _adaptive_route_recovery.duplicate(true)
	var remaining := maxi(
		0,
		int(state.get("expires_at_msec", 0)) - Time.get_ticks_msec(),
	)
	var visible := (
		bool(state.get("active", false))
		and remaining > 0
		and String(_player_preferences.get("guidance_mode", "full")) != "off"
	)
	state["active"] = visible
	state["miss_streak"] = _adaptive_route_miss_streak
	state["remaining_msec"] = remaining
	state.erase("expires_at_msec")
	state["guidance_mode"] = String(_player_preferences.get("guidance_mode", "full"))
	return state


func _focus_adaptive_route_recovery() -> void:
	var recovery := _adaptive_route_recovery_diagnostic_state()
	if not bool(recovery.get("active", false)):
		return
	var worker_id := int(recovery.get("worker_id", -1))
	if worker_id < 0 or _routing_ui == null:
		return
	if _flockwatch_open:
		_set_flockwatch_open(false)
	if _camera_controller != null:
		_camera_controller.select_worker(worker_id, false)
	_routing_ui.visible = not _blocking_management_surface_open()
	var target := _routing_ui.focus_hen_dossier(worker_id)
	if target != null:
		target.grab_focus()
		_pulse_action_target(target)


func _on_worker_assignment_undo_requested(worker_id: int) -> void:
	var snapshot := _simulation.snapshot()
	var undo := _validated_routing_assignment_undo(snapshot)
	if undo.is_empty() or int(undo.get("worker_id", -1)) != worker_id:
		_publish_status_copy(
			"UNDO HELD  ·  CHOOSE NEW ROUTE",
			true,
			"Routing undo held. The prior tray is no longer current. Choose a new route from this hen's dossier.",
		)
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"routing")
		return
	var previous_lane := StringName(undo.get("previous_lane", &""))
	var current_lane := StringName(undo.get("current_lane", &""))
	var worker := _worker_record(snapshot, worker_id)
	if StringName(worker.get("assigned_lane", &"")) != current_lane:
		_publish_status_copy(
			"UNDO HELD  ·  REVIEW CURRENT ROUTE",
			true,
			"Routing undo held. This hen's route changed again, so the old one-level undo is stale. Review the current tray before filing another route.",
		)
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"routing")
		return
	# Clear before the authoritative mutation emits its synchronous snapshot so
	# the one-level Undo action cannot turn itself into an accidental Redo.
	_routing_assignment_undo.clear()
	if not _simulation.set_worker_assignment(worker_id, previous_lane):
		_routing_assignment_undo = undo
		_publish_status_copy(
			"UNDO HELD  ·  REVIEW FLOCK",
			true,
			"Routing undo held. The hen or prior tray is no longer available. Review the current Flock filing before choosing another route.",
		)
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"routing")
		return
	var worker_name := String(undo.get("worker_name", "HEN %d" % (worker_id + 1)))
	var lane_label := (
		"AUTO SORT"
		if previous_lane == &"auto" else
		String(previous_lane).replace("_", " ").to_upper()
	)
	_ticker_label.text = (
		"%s'S NEXT TRAY RESTORED TO %s. Completed file work was not rolled back."
		% [worker_name.to_upper(), lane_label]
	)
	if _audio_feedback != null:
		_audio_feedback.play_ui_tick()


func _worker_record(snapshot: Dictionary, worker_id: int) -> Dictionary:
	for worker_value in snapshot.get("workers", []):
		var worker := worker_value as Dictionary
		if int(worker.get("id", -1)) == worker_id:
			return worker
	return {}


func _validated_routing_assignment_undo(snapshot: Dictionary) -> Dictionary:
	if _routing_assignment_undo.is_empty():
		return {}
	if int(_routing_assignment_undo.get("day", -1)) != int(snapshot.get("day", -2)):
		return {}
	var worker_id := int(_routing_assignment_undo.get("worker_id", -1))
	var worker := _worker_record(snapshot, worker_id)
	var previous_lane := StringName(_routing_assignment_undo.get("previous_lane", &""))
	var current_lane := StringName(_routing_assignment_undo.get("current_lane", &""))
	if (
		worker.is_empty()
		or not bool(worker.get("employed", int(worker.get("desk_index", -1)) >= 0))
		or previous_lane not in PeckworkRoutingUI.ASSIGNMENT_ORDER
		or current_lane not in PeckworkRoutingUI.ASSIGNMENT_ORDER
		or StringName(worker.get("assigned_lane", &"")) != current_lane
	):
		return {}
	return _routing_assignment_undo.duplicate(true)


func _on_claim_resolution_requested(worker_id: int, path_id: StringName) -> void:
	var before_snapshot := _simulation.snapshot()
	var source_worker := _worker_record(before_snapshot, worker_id)
	var source_claim := source_worker.get("current_claim", {}) as Dictionary
	var result := _simulation.set_claim_resolution(worker_id, path_id)
	if not bool(result.get("accepted", false)):
		_publish_economic_action_hold(
			"CLAIMANT FILE",
			"REVIEW PATH",
			String(result.get("reason", "Review the current claimant-path terms.")),
			"Claimant file",
		)
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"claim_resolution")
		return
	_ticker_label.text = String(result.get(
		"outcome",
		"Claimant path filed.",
	))
	if _audio_feedback != null:
		_audio_feedback.play_decision_resolved()
	if source_claim.is_empty():
		pass


func _on_personnel_action_requested(worker_id: int, action_id: StringName) -> void:
	var before_snapshot := _simulation.snapshot()
	var source_worker := _worker_record(before_snapshot, worker_id)
	var result := _simulation.perform_personnel_action(worker_id, action_id)
	_routing_ui.complete_care_lesson(worker_id, result, source_worker, _worker_record(_simulation.snapshot(), worker_id))
	if not bool(result.get("accepted", false)):
		_publish_economic_action_hold(
			"CHECK-IN",
			"REVIEW HEN",
			String(result.get("reason", "Review this hen's current personnel filing.")),
			"Personnel check-in",
		)
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"personnel")
		return
	var preferred_note := "  /  PROFILE MATCH" if bool(result.get("preferred", false)) else ""
	_begin_payoff_breath()
	var cared_hen := _worker_views.get(worker_id) as ChickenView
	if cared_hen != null and is_instance_valid(cared_hen):
		var reaction := "I'LL TRY THAT."
		if action_id == &"quota_pressure":
			reaction = "THAT'S A LOT TO ASK."
		elif float(source_worker.get("stress", 0.0)) >= 25.0:
			reaction = "THANKS FOR NOTICING."
		elif bool(result.get("preferred", false)):
			reaction = "THAT MEANS A LOT."
		elif action_id == &"share_credit":
			reaction = "WE DID THAT TOGETHER."
		_hen_bark(cared_hen, reaction, &"neutral" if action_id == &"quota_pressure" else &"team")
	_ticker_label.text = "%s%s" % [String(result.get("outcome", "Personnel action filed.")), preferred_note]
	if _audio_feedback != null:
		_audio_feedback.play_decision_resolved()


func _priority_peck_precision_candidate(snapshot: Dictionary) -> Dictionary:
	if (
		_clock == null
		or _routing_ui == null
		or int(snapshot.get("shift_phase", -1)) != DepartmentSimulation.ShiftPhase.RUNNING
	):
		return {}
	var focused_worker_id := _routing_ui.focused_worker_id()
	if focused_worker_id < 0:
		return {}
	if focused_worker_id == _priority_peck_focus_disarmed_worker_id:
		return {}
	for worker_value in snapshot.get("workers", []):
		var worker := worker_value as Dictionary
		if int(worker.get("id", -1)) != focused_worker_id:
			continue
		var claim := worker.get("current_claim", {}) as Dictionary
		var assist := worker.get("peck_assist", {}) as Dictionary
		var state := StringName(assist.get("window_state", &"locked"))
		if claim.is_empty() or state not in [&"not_ready", &"open"]:
			return {}
		var progress := float(worker.get("progress", 0.0))
		var window_start := float(assist.get(
			"window_start",
			DepartmentSimulation.PECK_ASSIST_WINDOW_START,
		))
		if state == &"not_ready" and progress < maxf(0.0, window_start - PECK_FOCUS_LEAD_PROGRESS):
			return {}
		return {
			"worker_id": focused_worker_id,
			"worker_name": String(worker.get("name", "HEN %d" % (focused_worker_id + 1))),
			"claim_id": int(claim.get("id", -1)),
			"progress": progress,
			"window_start": window_start,
			"window_state": state,
			"timing_label": String(assist.get("timing_label", "")),
		}
	return {}


func _refresh_priority_peck_precision_focus(snapshot: Dictionary) -> void:
	if _clock == null or (_simulation != null and _simulation.continuous_economy_mode):
		return
	_refresh_priority_peck_opportunity_audio(snapshot)
	var candidate := _priority_peck_precision_candidate(snapshot)
	if _next_moment_active and StringName(candidate.get("window_state", &"")) == &"open":
		var reached_worker_id := int(candidate.get("worker_id", -1))
		_finish_next_moment("NEXT MOMENT REACHED  ·  PRIORITY PECK READY", true)
		if reached_worker_id >= 0 and _camera_controller != null:
			_camera_controller.select_worker(reached_worker_id, false)
	var result_hold_active := (
		Time.get_ticks_msec() < _priority_peck_result_hold_until_msec
		and _priority_peck_result_hold_worker_id >= 0
		and _priority_peck_result_hold_claim_id >= 0
		and int(snapshot.get("shift_phase", -1)) == DepartmentSimulation.ShiftPhase.RUNNING
	)
	_priority_peck_focus_worker_id = (
		_priority_peck_result_hold_worker_id
		if result_hold_active else
		int(candidate.get("worker_id", -1))
	)
	_clock.set_precision_focus_active(result_hold_active or not candidate.is_empty())
	_refresh_speed_button_copy(snapshot)
	if not result_hold_active and Time.get_ticks_msec() >= _priority_peck_result_hold_until_msec:
		_priority_peck_result_hold_until_msec = 0
		_priority_peck_result_hold_worker_id = -1
		_priority_peck_result_hold_claim_id = -1
		_priority_peck_result_hold_kind = &""


## A newly focused claim establishes a silent baseline. Only that same claim
## subsequently crossing into OPEN earns the opportunity cue, so clicking an
## already-open hen and repeated simulation snapshots never create alert spam.
func _refresh_priority_peck_opportunity_audio(snapshot: Dictionary) -> void:
	if (
		_audio_feedback == null
		or _routing_ui == null
		or int(snapshot.get("shift_phase", -1)) != DepartmentSimulation.ShiftPhase.RUNNING
	):
		_priority_peck_opportunity_audio_key = ""
		_priority_peck_opportunity_audio_state = &""
		return
	# A visual-novel aside owns the player's attention and pauses the floor. Keep
	# the prior observation intact so the same transition can announce itself once
	# the player files the aside away; ambient chatter never suppresses the cue.
	if (
		_character_dialogue_ui != null
		and _character_dialogue_ui.has_blocking_dialogue()
	):
		return
	var focused_worker_id := _routing_ui.focused_worker_id()
	if focused_worker_id < 0:
		_priority_peck_opportunity_audio_key = ""
		_priority_peck_opportunity_audio_state = &""
		return
	for worker_value in snapshot.get("workers", []):
		var worker := worker_value as Dictionary
		if int(worker.get("id", -1)) != focused_worker_id:
			continue
		var claim := worker.get("current_claim", {}) as Dictionary
		var assist := worker.get("peck_assist", {}) as Dictionary
		if claim.is_empty() or assist.is_empty():
			break
		var observation_key := "%d|%d" % [focused_worker_id, int(claim.get("id", -1))]
		var window_state := StringName(String(assist.get("window_state", "locked")))
		if observation_key != _priority_peck_opportunity_audio_key:
			_priority_peck_opportunity_audio_key = observation_key
			_priority_peck_opportunity_audio_state = window_state
			return
		if (
			window_state == &"open"
			and _priority_peck_opportunity_audio_state != &"open"
		):
			_audio_feedback.play_priority_peck_ready()
			var worker_view := _worker_views.get(focused_worker_id) as ChickenView
			if worker_view != null and is_instance_valid(worker_view):
				worker_view.play_priority_peck_ready_feedback()
		_priority_peck_opportunity_audio_state = window_state
		return
	_priority_peck_opportunity_audio_key = ""
	_priority_peck_opportunity_audio_state = &""


## The simulation emits this once at the authoritative closing boundary. Only a
## claim whose opening was observed under the current inspection earns the
## retreat, preventing off-screen misses and synthetic refocuses from becoming
## noisy failure alerts.
func _on_peck_assist_missed(worker_id: int, claim_id: int) -> void:
	if _routing_ui == null or _routing_ui.focused_worker_id() != worker_id:
		return
	var observation_key := "%d|%d" % [worker_id, claim_id]
	if (
		observation_key != _priority_peck_opportunity_audio_key
		or _priority_peck_opportunity_audio_state != &"open"
	):
		return
	# Retire the observed opening before presentation so even a duplicate external
	# signal cannot replay this single-fire consequence.
	_priority_peck_opportunity_audio_state = &"missed"
	_priority_peck_result_hold_until_msec = Time.get_ticks_msec() + PECK_FOCUS_MISSED_HOLD_MSEC
	_priority_peck_result_hold_worker_id = worker_id
	_priority_peck_result_hold_claim_id = claim_id
	_priority_peck_result_hold_kind = &"missed"
	_priority_peck_focus_worker_id = worker_id
	if _clock != null:
		_clock.set_precision_focus_active(true)
		_refresh_speed_button_copy()
	var worker_view := _worker_views.get(worker_id) as ChickenView
	if worker_view != null and is_instance_valid(worker_view):
		worker_view.play_priority_peck_missed_feedback()
	_routing_ui.play_peck_assist_missed(worker_id)


## Derives one truthful pause explanation from authoritative clock state and the
## currently visible input owner. This is presentation-only: it never changes
## clock speed, simulation phase, or a surface's continuation rules.
## Wrappers: the implementation lives in OfficeClockControlsPresenter (office_clock_controls_presenter.gd).

func _pause_context_state() -> Dictionary:
	return _clock_controls._pause_context_state()


func _refresh_speed_button_copy(snapshot: Dictionary = {}) -> void:
	_clock_controls._refresh_speed_button_copy(snapshot)


func _on_next_moment_pressed() -> void:
	_clock_controls._on_next_moment_pressed()


func _finish_next_moment(copy: String, pause_at_moment: bool) -> void:
	_clock_controls._finish_next_moment(copy, pause_at_moment)


func _next_moment_target_state(snapshot: Dictionary = {}) -> Dictionary:
	return _clock_controls._next_moment_target_state(snapshot)


func _clutch_reward_ladder_snapshot(streak: int) -> Dictionary:
	var safe_streak := maxi(0, streak)
	var tier_index := -1
	for index in CLUTCH_REWARD_THRESHOLDS.size():
		if safe_streak >= int(CLUTCH_REWARD_THRESHOLDS[index]):
			tier_index = index
	var next_threshold := 0
	var next_label := ""
	for index in CLUTCH_REWARD_THRESHOLDS.size():
		if safe_streak < int(CLUTCH_REWARD_THRESHOLDS[index]):
			next_threshold = int(CLUTCH_REWARD_THRESHOLDS[index])
			next_label = String(CLUTCH_REWARD_LABELS[index])
			break
	var tier_label := String(CLUTCH_REWARD_LABELS[tier_index]) if tier_index >= 0 else "BUILDING"
	var milestone_label := ""
	for index in CLUTCH_REWARD_THRESHOLDS.size():
		if safe_streak == int(CLUTCH_REWARD_THRESHOLDS[index]):
			milestone_label = String(CLUTCH_REWARD_LABELS[index])
			break
	var compact := "CLEAN ×%d" % safe_streak
	if next_threshold > 0 and milestone_label.is_empty():
		compact += "  → %d" % next_threshold
	else:
		compact += "  ·  %s" % tier_label
	return {
		"streak": safe_streak,
		"tier_index": tier_index,
		"tier_label": tier_label,
		"milestone_label": milestone_label,
		"next_threshold": next_threshold,
		"next_label": next_label,
		"complete": next_threshold == 0,
		"current_bonus_cents": mini(safe_streak, 8) * 35,
		"compact": compact,
		"accessible_text": (
			"Clean clutch %d. Maximum streak credit reached at $%.2f per egg."
			% [safe_streak, float(mini(safe_streak, 8) * 35) / 100.0]
			if next_threshold == 0 else
			"Clean clutch %d. Current streak credit is $%.2f per egg. Reach %d clean eggs for the %s milestone."
			% [safe_streak, float(mini(safe_streak, 8) * 35) / 100.0, next_threshold, next_label.capitalize()]
		),
	}


func _peck_assist_input_blocked() -> bool:
	return (
		(_decision_host != null and _decision_host.visible)
		or (_day_review_scrim != null and _day_review_scrim.visible)
		or (_character_dialogue_ui != null and _character_dialogue_ui.is_blocking())
		or _feed_party_active
		or _simulation.shift_phase != DepartmentSimulation.ShiftPhase.RUNNING
	)


func _publish_priority_peck_hold(status: Dictionary, reason_override := "") -> void:
	var state := StringName(String(status.get("window_state", "locked")))
	var visible_copy := "PECK HELD  ·  NOT READY"
	match state:
		&"spent":
			visible_copy = "PECK HELD  ·  0 CHARGES  >  DELIVER"
		&"waiting":
			visible_copy = "PECK HELD  ·  WAIT FOR WORK"
		&"used":
			visible_copy = "PECK HELD  ·  TRY NEXT FILE"
		&"missed", &"passed":
			visible_copy = "PECK HELD  ·  TRY NEXT FILE"
		&"not_ready":
			visible_copy = "PECK HELD  ·  BUILD TO %d%%" % int(status.get(
				"window_start",
				DepartmentSimulation.PECK_ASSIST_WINDOW_START,
			))
	var reason := reason_override.strip_edges()
	if reason.is_empty():
		reason = String(status.get(
			"reason",
			"Wait for the next available gold window, then try Priority Peck again.",
		)).strip_edges()
	if reason.is_empty():
		reason = "Wait for the next available gold window, then try Priority Peck again."
	_publish_status_copy(
		visible_copy,
		true,
		"Priority Peck held. %s" % reason,
	)


func _request_peck_assist_from_input() -> void:
	var worker_id := _routing_ui.focused_worker_id() if _routing_ui != null else -1
	# Selection is an input promise. Never spend a charge on a different hen
	# just because the selected file is early, finished, or already stamped.
	if worker_id >= 0:
		var selected_status := _simulation.peck_assist_status(worker_id)
		if not bool(selected_status.get("available", false)):
			_publish_priority_peck_hold(selected_status)
			if _audio_feedback != null:
				_audio_feedback.play_denied(&"peck_window")
			return
	else:
		worker_id = _simulation.recommended_peck_assist_worker_id()
	if worker_id < 0:
		_publish_status_copy(
			"PECK HELD  ·  WAIT FOR GOLD",
			true,
			"Priority Peck held. Wait for a seated hen's file meter to enter the gold window, then press E or A.",
		)
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"peck_window")
		return
	if _camera_controller != null:
		_camera_controller.select_worker(worker_id, false)
	if _routing_ui != null:
		_routing_ui.arm_peck_result_focus_handoff(worker_id)
	_on_peck_assist_requested(worker_id)


func _on_peck_assist_requested(worker_id: int) -> void:
	if _peck_assist_input_blocked():
		if _routing_ui != null:
			_routing_ui.cancel_peck_result_focus_handoff("management_moment_blocked")
		_publish_status_copy(
			"PECK HELD  ·  FINISH OPEN FILE",
			true,
			"Priority Peck held. Finish or safely close the open management file, then return to the selected hen.",
		)
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"peck_rejected")
		return
	var preflight := _simulation.peck_assist_status(worker_id)
	if not bool(preflight.get("available", false)):
		if _routing_ui != null:
			_routing_ui.cancel_peck_result_focus_handoff("assist_unavailable")
		_publish_priority_peck_hold(preflight)
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"peck_rejected")
		return
	var resumed_from_pause := _clock.speed_index == 0
	if resumed_from_pause:
		# Retain every ordinary speed guard and refresh. Preflight happens first, so
		# a stale or invalid shortcut can never start the simulation.
		_on_speed_button_pressed(1)
		if _clock.speed_index == 0:
			if _routing_ui != null:
				_routing_ui.cancel_peck_result_focus_handoff("clock_resume_failed")
			_publish_status_copy(
				"PECK HELD  ·  CLOCK PAUSED",
				true,
				"Priority Peck held. The live clock could not resume. Close the current reading surface or choose Resume, then try again.",
			)
			return
	_priority_peck_result_hold_until_msec = Time.get_ticks_msec() + PECK_FOCUS_RESULT_HOLD_MSEC
	_priority_peck_result_hold_worker_id = worker_id
	_priority_peck_result_hold_claim_id = int(preflight.get("claim_id", -1))
	_priority_peck_result_hold_kind = &"landed"
	var result := _simulation.perform_peck_assist(worker_id)
	if not bool(result.get("accepted", false)):
		if _routing_ui != null:
			_routing_ui.cancel_peck_result_focus_handoff("assist_rejected")
		if resumed_from_pause:
			_clock.set_speed(0)
		_priority_peck_result_audio_pending.erase(worker_id)
		_priority_peck_result_hold_until_msec = 0
		_priority_peck_result_hold_worker_id = -1
		_priority_peck_result_hold_claim_id = -1
		_priority_peck_result_hold_kind = &""
		_refresh_priority_peck_precision_focus(_simulation.snapshot())
		_publish_priority_peck_hold(
			_simulation.peck_assist_status(worker_id),
			String(result.get("reason", "Priority Peck could not be filed. Try the next gold window.")),
		)
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"peck_rejected")
		return
	var rating := StringName(result.get("rating", &"steady"))
	if (
		int(_last_work_progress_action.get("worker_id", -1)) == worker_id
		and int(_last_work_progress_action.get("claim_id", -1)) == int(result.get("claim_id", -2))
	):
		# Complete the browser/debug cause -> outcome record without changing what
		# the rail click itself means. It remains false until this accepted action.
		_last_work_progress_action["economic_action_committed"] = true
		_last_work_progress_action["committed_action"] = "peck"
		_last_work_progress_action["result_rating"] = String(rating)
		_last_work_progress_action["result_progress_gain"] = float(result.get("progress_gain", 0.0))
		if _routing_ui != null:
			_last_work_progress_action["focus_handoff"] = _routing_ui.peck_result_focus_handoff_state()
	_priority_peck_focus_disarmed_worker_id = worker_id
	var worker_name := String(result.get("worker_name", "HEN")).to_upper()
	var progress_gain := int(roundf(float(result.get("progress_gain", 0.0))))
	var quality_points := absf(float(result.get("quality_modifier", 0.0))) * 100.0
	_ticker_label.text = "%s%s PECK  ·  %s  ·  FILE +%d%%  ·  RISK %s%.1f%%  ·  CHAIN x%d" % [
		("RESUMED  ·  " if resumed_from_pause else ""), String(rating).to_upper(), worker_name, progress_gain,
		("-" if float(result.get("quality_modifier", 0.0)) <= 0.0 else "+"), quality_points,
		int(result.get("streak", 0)),
	]
	if not String(result.get("workshop_effect", "")).is_empty():
		_ticker_label.text = "%s PECK · %s · FILE +%d%% · %s" % [String(rating).to_upper(), worker_name, progress_gain, String(result.workshop_effect)]
	var worker_view := _worker_views.get(worker_id) as ChickenView
	_priority_peck_result_audio_pending[worker_id] = {
		"rating": rating,
		"streak": int(result.get("streak", 0)),
	}
	if worker_view != null and is_instance_valid(worker_view):
		worker_view.play_peck_assist_feedback(rating)
	elif _audio_feedback != null:
		# Headless or departing-worker fallback still receives one semantic result
		# receipt even when no physical contact timeline can complete.
		_audio_feedback.play_peck_assist(rating, int(result.get("streak", 0)))
		_priority_peck_result_audio_pending.erase(worker_id)
	if _routing_ui != null:
		_routing_ui.play_peck_assist_result(worker_id, rating)
	_refresh_priority_peck_precision_focus(_simulation.snapshot())


func _on_priority_peck_contact(
	worker_id: int,
	contact_index: int,
	rating: StringName
) -> void:
	if _audio_feedback != null:
		_audio_feedback.play_peck_contact(contact_index, rating)
		if contact_index == 2 and _priority_peck_result_audio_pending.has(worker_id):
			var pending := _priority_peck_result_audio_pending[worker_id]
			_audio_feedback.play_peck_assist(
				StringName(String(pending.get("rating", rating))),
				int(pending.get("streak", 0)),
			)
			_priority_peck_result_audio_pending.erase(worker_id)
	if _workstation_feedback != null:
		_workstation_feedback.pulse_peck_assist(worker_id, rating, contact_index == 2)
	if contact_index == 2 and _office_atmosphere != null:
		var worker_view := _worker_views.get(worker_id) as ChickenView
		if worker_view != null and is_instance_valid(worker_view):
			_office_atmosphere.pulse_egg_laid(
				worker_view.global_position + Vector3.UP * 0.9,
				&"golden" if rating == &"perfect" else &"sound",
			)


func _on_work_peck_contact(worker_id: int, contact_serial: int) -> bool:
	# Ambient contacts stay visual and allocation-free; the authored three-hit
	# Priority Peck remains the only work action that earns prominent audio/VFX.
	if _workstation_feedback != null:
		return _workstation_feedback.pulse_work_contact(worker_id, contact_serial)
	return false


func _on_lay_release_reached(_worker_id: int) -> void:
	if _audio_feedback != null:
		_audio_feedback.play_lay_release(&"sound")


func _on_staff_capacity_purchase_requested() -> void:
	_set_capacity_marker_context_revealed(true)
	var result := _simulation.purchase_staff_capacity()
	_handle_staffing_action_result(result, &"capacity_expanded")


func _on_facility_purchase_requested(facility_id: StringName) -> void:
	var result := _simulation.purchase_facility(facility_id)
	if not bool(result.get("accepted", false)):
		_publish_economic_action_hold(
			"BUILD",
			"REVIEW GATE",
			String(result.get("reason", "Review the facility's cost, obligation, and unlock gate.")),
			"Facility requisition",
		)
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"facility")
		return
	_build_capital_planning_surfaces()
	# Reconcile the protected reserve and physical room from the same authoritative
	# mutation before holding the exact commissioning receipt over that room.
	_on_snapshot_changed(_simulation.snapshot())
	_ticker_label.text = String(result.get("outcome", "Facility requisition installed."))
	if _audio_feedback != null:
		_audio_feedback.play_upgrade()
	_begin_capital_modal_hold()
	var blueprint_was_open := (
		_capital_blueprint_ui != null and bool(_capital_blueprint_ui.call("is_open"))
	)
	if not blueprint_was_open:
		_capital_blueprint_restore_flockwatch = _flockwatch_open
	_set_flockwatch_open(false)
	if _capital_blueprint_ui != null:
		_capital_blueprint_ui.call("hide_blueprint", false)
	var focus := _facility_focus_file(facility_id)
	if _camera_controller != null and not focus.is_empty():
		var focus_point_value: Vector3 = focus.get("point", EXPANDED_OVERVIEW_TARGET)
		_camera_controller.focus_point(
			focus_point_value,
			String(focus.get("label", "FACILITY COMMISSIONED")),
			0.45,
			float(focus.get("size", 11.5)),
		)
	var receipt := result.get("commissioning_receipt", result) as Dictionary
	_queue_character_dialogue(
		CharacterDialogueCatalogScript.beat_for_facility_purchase(
			result,
			_simulation.day,
		)
	)
	if _commissioning_reveal_ui != null:
		_commissioning_reveal_ui.call(
			"show_reveal",
			receipt,
			_prefers_reduced_motion(),
		)
	_set_capital_modal_interaction(true)
	_publish_web_diagnostic_state(_simulation.snapshot())


func _facility_focus_file(facility_id: StringName) -> Dictionary:
	match facility_id:
		&"candling_rework_bay":
			return {"point": Vector3(10.10, 0.85, 2.30), "label": "CANDLING & REWORK BAY", "size": 9.5}
		&"farmer_brand_packing_annex":
			return {"point": PACKING_ANNEX_FOCUS, "label": "FARMER BRAND PACKING ANNEX", "size": 11.5}
		&"records_annex":
			return {"point": RECORDS_ANNEX_FOCUS, "label": "LAYING RECORDS ANNEX", "size": 11.5}
		&"farmgate_dispatch_depot":
			return {"point": FARMGATE_DISPATCH_DEPOT_FOCUS, "label": "FARMGATE DISPATCH DEPOT", "size": 13.0}
		&"farm_mutual_service_coop":
			return {"point": FARM_MUTUAL_SERVICE_COOP_FOCUS, "label": "FARM MUTUAL SERVICE COOP", "size": 11.5}
		&"farm_mutual_negotiation_room":
			return {"point": FARM_MUTUAL_NEGOTIATION_ROOM_FOCUS, "label": "GOLD NEGOTIATION ROOM", "size": 11.5}
		&"wellness_nest_room":
			return {"point": WELLNESS_NEST_FOCUS, "label": "WELLNESS NEST", "size": 11.5}
		&"training_roost":
			return {"point": TRAINING_ROOST_FOCUS, "label": "TRAINING ROOST", "size": 11.5}
		&"farmer_relations_gallery":
			return {"point": FARMER_RELATIONS_GALLERY_FOCUS, "label": "HARVEST CREDIT GALLERY", "size": 12.5}
		&"rooster_operations_office":
			return {"point": ROOSTER_OPERATIONS_OFFICE_FOCUS, "label": "ROOSTER OPERATIONS OFFICE", "size": 11.5}
		&"it_coop":
			return {"point": IT_COOP_FOCUS, "label": "IT COOP", "size": 11.5}
		&"flock_relations_office":
			return {"point": FLOCK_RELATIONS_OFFICE_FOCUS, "label": "FLOCK RELATIONS OFFICE", "size": 11.5}
		&"feed_procurement_coop":
			return {"point": FLOCK_PROVISIONS_COOP_FOCUS, "label": "FLOCK PROVISIONS CO-OP", "size": 11.5}
	return {}


func _on_feed_order_requested(order_id: StringName) -> void:
	var result := _simulation.authorize_feed_order(order_id)
	if not bool(result.get("accepted", false)):
		_publish_economic_action_hold(
			"PROVISIONS",
			"REVIEW LOT",
			String(result.get("reason", "Review the lot price, capacity, and timing.")),
			"Provisions order",
		)
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"provisions")
		return
	var order_target := find_child(
		"FeedProcurementOrder_%s" % String(order_id),
		true,
		false,
	) as Control
	_play_fund_debit_from_result(
		result,
		&"feed_procurement",
		StringName("feed_order_%s" % String(order_id)),
		order_target,
	)
	# The inventory room, reserve projection, and Flockwatch receipt all reconcile
	# from the same authoritative order before the camera visits the new delivery.
	_on_snapshot_changed(_simulation.snapshot())
	_ticker_label.text = String(result.get("outcome", "Provisions order authorized."))
	_queue_character_dialogue(
		CharacterDialogueCatalogScript.beat_for_feed_order(result, _simulation.day)
	)
	if _audio_feedback != null:
		_audio_feedback.play_policy_stamp()
	if _office_atmosphere != null:
		_office_atmosphere.pulse_strategy_reward()


func _on_farmgate_dispatch_mandate_requested(mandate_id: StringName) -> void:
	var result := _simulation.authorize_farmgate_dispatch(mandate_id)
	if not bool(result.get("accepted", false)):
		_publish_economic_action_hold(
			"FARMGATE",
			"REVIEW MANDATE",
			String(result.get("reason", "Review the current dispatch mandate and inventory.")),
			"Farmgate mandate",
		)
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"farmgate")
		return
	_on_snapshot_changed(_simulation.snapshot())
	_ticker_label.text = String(result.get("outcome", "Farmgate dispatch mandate filed."))
	if _audio_feedback != null:
		_audio_feedback.play_policy_stamp()
	if _office_atmosphere != null:
		_office_atmosphere.pulse_strategy_reward()
	_queue_character_dialogue(
		CharacterDialogueCatalogScript.beat_for_farmgate_dispatch(result, _simulation.day)
	)


func _on_farmer_relations_campaign_requested(campaign_id: StringName) -> void:
	if not _simulation.has_method("file_farmer_relations_campaign"):
		_publish_economic_action_hold(
			"GALLERY",
			"REVIEW CAMPAIGN",
			"Public-credit authorization is unavailable for the current filing.",
			"Gallery campaign",
		)
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"gallery_unavailable")
		return
	var result_value: Variant = _simulation.file_farmer_relations_campaign(campaign_id)
	var result := result_value as Dictionary if result_value is Dictionary else {}
	if not bool(result.get("accepted", false)):
		_publish_economic_action_hold(
			"GALLERY",
			"REVIEW CAMPAIGN",
			String(result.get("reason", "Review the closed-shift public-credit terms.")),
			"Gallery campaign",
		)
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"gallery_campaign")
		return
	# Keep the player in Flockwatch. The three authored cards are persistent
	# controls, so applying the compact projection preserves ledger scroll while
	# replacing the open offer with its permanent receipt.
	var snapshot := _simulation.snapshot()
	_on_snapshot_changed(snapshot)
	_ticker_label.text = String(result.get("outcome", "Public campaign filed in the Gallery."))
	if _audio_feedback != null:
		_audio_feedback.play_policy_stamp()
	if _office_atmosphere != null:
		_office_atmosphere.pulse_strategy_reward()
	_queue_character_dialogue(
		CharacterDialogueCatalogScript.beat_for_farmer_relations_campaign(
			result,
			_simulation.day,
		)
	)
	_publish_web_diagnostic_state(snapshot)


func _on_flock_relations_action_requested(case_id: int, action_id: StringName) -> void:
	var result := _simulation.resolve_flock_relations_case(case_id, action_id)
	if not bool(result.get("accepted", false)):
		_publish_economic_action_hold(
			"FLOCK CASE",
			"REVIEW TERMS",
			String(result.get("reason", "Review the current labor-case terms and available actions.")),
			"Flock Relations case",
		)
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"flock_relations")
		return
	_play_fund_debit_from_result(
		result,
		&"flock_relations",
		StringName("flock_relations_%d_%s" % [case_id, String(action_id)]),
		find_child("FlockRelationsLastResolution", true, false) as Control,
	)
	# Keep the player in the existing Flockwatch review flow. The refreshed
	# snapshot removes exactly the resolved case and files the permanent receipt;
	# no additional modal obscures the remaining labor docket.
	_on_snapshot_changed(_simulation.snapshot())
	_ticker_label.text = String(result.get("outcome", "Flock Relations case filed."))
	if _audio_feedback != null:
		_audio_feedback.play_decision_resolved()
	_queue_character_dialogue(
		CharacterDialogueCatalogScript.beat_for_flock_relations_result(
			result,
			_simulation.day,
		)
	)


func _on_staff_hire_requested(worker_id: int) -> void:
	var result := _simulation.hire_worker(worker_id)
	_handle_staffing_action_result(result, &"worker_hired")


func _on_manager_assignment_requested(manager_id: StringName, assignment_id: StringName) -> void:
	_handle_manager_action_result(_simulation.set_manager_assignment(manager_id, assignment_id))


func _on_manager_posture_requested(manager_id: StringName, posture_id: StringName) -> void:
	_handle_manager_action_result(_simulation.set_manager_posture(manager_id, posture_id))


func _on_manager_recruit_requested(candidate_id: StringName) -> void:
	_handle_manager_action_result(_simulation.recruit_manager(candidate_id))


func _on_intern_onboard_requested(candidate_id: StringName) -> void:
	_handle_internship_action_result(_simulation.onboard_intern(candidate_id))


func _on_intern_assignment_requested(
	candidate_id: StringName,
	assignment_id: StringName,
) -> void:
	_handle_internship_action_result(
		_simulation.assign_intern(candidate_id, assignment_id)
	)


func _on_intern_review_requested(
	candidate_id: StringName,
	resolution_id: StringName,
) -> void:
	_handle_internship_action_result(
		_simulation.resolve_intern_review(candidate_id, resolution_id)
	)


func _handle_internship_action_result(result: Dictionary) -> void:
	if not bool(result.get("accepted", false)):
		_publish_economic_action_hold(
			"ROTATION",
			"REVIEW CANDIDATE",
			String(result.get("reason", "Review the candidate, assignment, and available seat.")),
			"Internship rotation",
		)
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"internship")
		return
	var internship_action := StringName(String(result.get("action_id", "filing")))
	var candidate_id := StringName(String(result.get("candidate_id", "intern")))
	var internship_target_id := StringName(
		"%s_%s" % [String(internship_action), String(candidate_id)]
	)
	if internship_action == &"intern_review":
		internship_target_id = StringName("intern_review_%s_%s" % [
			String(candidate_id),
			String(result.get("resolution_id", "review")),
		])
	_play_fund_debit_from_result(
		result,
		&"internship",
		internship_target_id,
		find_child("InternCard_%s" % String(candidate_id), true, false) as Control,
	)
	var snapshot := _simulation.snapshot()
	_on_snapshot_changed(snapshot)
	_ticker_label.text = String(result.get("outcome", "Internship filing completed."))
	_queue_character_dialogue(
		CharacterDialogueCatalogScript.beat_for_internship_action(result)
	)
	if _audio_feedback != null:
		_audio_feedback.play_policy_stamp()


func _handle_manager_action_result(result: Dictionary) -> void:
	if not bool(result.get("accepted", false)):
		_publish_economic_action_hold(
			"MANAGEMENT",
			"REVIEW DIRECTIVE",
			String(result.get("reason", "Review the manager, posture, and available instruction.")),
			"Management filing",
		)
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"management")
		return
	var manager_action := StringName(String(result.get("action_id", "instruction")))
	var manager_id := StringName(String(result.get("manager_id", "rooster")))
	_play_fund_debit_from_result(
		result,
		&"management",
		StringName("%s_%s" % [String(manager_action), String(manager_id)]),
		find_child("ManagerRosterToggle", true, false) as Control,
	)
	var snapshot := _simulation.snapshot()
	_on_snapshot_changed(snapshot)
	_ticker_label.text = String(result.get("outcome", "Management instruction filed."))
	_queue_character_dialogue(
		CharacterDialogueCatalogScript.beat_for_manager_instruction(
			result,
			_simulation.day,
		)
	)
	if _audio_feedback != null:
		_audio_feedback.play_policy_stamp()


func _on_staff_release_requested(worker_id: int) -> void:
	var result := _simulation.release_worker(worker_id)
	_handle_staffing_action_result(result, &"worker_released")


func _handle_staffing_action_result(result: Dictionary, checkpoint_reason: StringName) -> void:
	if not bool(result.get("accepted", false)):
		_publish_economic_action_hold(
			"STAFFING",
			"REVIEW ROSTER",
			String(result.get("reason", "Review the roster, capacity, and available Feed Fund.")),
			"Staffing filing",
		)
		if _audio_feedback != null:
			_audio_feedback.play_denied(&"staffing")
		return
	var debit_target: Control = null
	var debit_target_id := checkpoint_reason
	match checkpoint_reason:
		&"capacity_expanded":
			debit_target = find_child("PurchaseStaffCapacity", true, false) as Control
		&"worker_hired":
			var worker_id := int(result.get("worker_id", -1))
			debit_target_id = StringName("hire_worker_%d" % worker_id)
			debit_target = find_child("HireWorker_%d" % worker_id, true, false) as Control
		&"worker_released":
			debit_target_id = StringName(
				"release_worker_%d" % int(result.get("worker_id", -1))
			)
			debit_target = find_child("ReleaseWorkerButton", true, false) as Control
	_play_fund_debit_from_result(
		result,
		&"staffing",
		debit_target_id,
		debit_target,
	)
	# Reconcile immediately even when a future simulation implementation elects
	# not to emit a redundant snapshot for an already-paused planning action.
	_on_snapshot_changed(_simulation.snapshot())
	_ticker_label.text = String(result.get("outcome", "Staffing file approved."))
	if _audio_feedback != null:
		match checkpoint_reason:
			&"capacity_expanded":
				_audio_feedback.play_upgrade()
			&"worker_hired":
				_audio_feedback.play_policy_stamp()
			_:
				_audio_feedback.play_decision_resolved()
	if checkpoint_reason == &"capacity_expanded":
		if _office_atmosphere != null:
			_office_atmosphere.pulse_strategy_reward()
		_begin_capacity_commissioning_beat(result)


func _on_interaction_safety_presentation_changed() -> void:
	# A held irreversible filing is a reading pause, not merely a visual layer.
	# Preserve the player's selected pace while stopping authoritative ticks and
	# route progress until the choice is filed or safely canceled.
	var confirmation_open := _held_confirmation_open()
	if _clock != null:
		_clock.set_interaction_hold_active(confirmation_open or (_flock_ties_ui != null and _flock_ties_ui.visible))
	if _held_confirmation_scrim != null:
		_held_confirmation_scrim.visible = confirmation_open
	if confirmation_open:
		_yield_transient_feedback_to(&"confirmation")
	_refresh_floor_input_context()
	if _simulation == null:
		return
	_publish_web_diagnostic_state(_simulation.snapshot(true))


func _on_market_contract_settled_dialogue(result: Dictionary) -> void:
	_queue_character_dialogue(
		CharacterDialogueCatalogScript.beat_for_market_contract_result(
			result,
			int(result.get("day", _simulation.day)),
		)
	)


func _reset_campaign_session_visuals() -> void:
	_clock.set_speed(0)
	_clear_adaptive_route_recovery()
	_routing_return_cue.clear()
	_last_routing_return_cue_dismissal.clear()
	if _routing_ui != null:
		_routing_ui.reset_return_cue_focus_state()
	_feed_party_active = false
	_feed_party_release_scheduled = false
	_feed_party_arrivals.clear()
	_feed_party_returns.clear()
	if _feed_party_station != null:
		_feed_party_station.visible = false
	if _decision_host != null:
		_decision_host.visible = false
	if _day_review_scrim != null:
		_day_review_scrim.visible = false
	_active_decision.clear()
	_selected_decision_option = &""
	_decision_restore_farmer_review = false
	_pending_collection_cents = 0
	_eggs_in_flight_by_worker.clear()
	_collection_claim_ids_by_worker.clear()
	_collection_cash_by_claim_id.clear()
	_collection_stocked_by_claim_id.clear()
	_egg_journey_receipts.clear()
	_egg_journey_receipt_serial = 0
	_authoritative_revenue_cents = _simulation.revenue_cents
	_displayed_revenue_cents = _simulation.revenue_cents
	_fund_visual_target_cents = _simulation.revenue_cents
	_fund_counter_active = false
	_last_reviewed_day = _simulation.day
	_sync_worker_presence()
	_on_snapshot_changed(_simulation.snapshot())


func _sync_worker_presence() -> void:
	for worker_id in _worker_views:
		var worker_view := _worker_views[worker_id] as ChickenView
		_simulation.set_worker_at_workstation(
			worker_id,
			worker_view != null and worker_view.is_seated_at_workstation(),
		)


func _reconcile_orphaned_peck_assist_deliveries() -> int:
	# Collection tweens are presentation-only and are intentionally absent from
	# campaign saves. Treat any clean delivery token restored from an egg-lay
	# checkpoint exactly like the First Clutch's off-screen basket reconciliation.
	var status := _simulation.peck_assist_delivery_status()
	var recovered := 0
	for delivery_value in status.get("pending_deliveries", []):
		var delivery := delivery_value as Dictionary
		var receipt := _simulation.settle_peck_assist_delivery(
			int(delivery.get("claim_id", -1)),
			StringName(String(delivery.get("quality", ""))),
		)
		if bool(receipt.get("accepted", false)):
			recovered += 1
	return recovered


func _apply_live_policy_scale(scale: float) -> void:
	if _directive_badge_host == null or _directive_badge == null:
		return
	var sanitized_scale := clampf(scale, 1.0, 1.5)
	var icon_led := true
	_directive_badge_host.custom_minimum_size.x = 150.0 if sanitized_scale >= 1.25 else 138.0
	_directive_badge_host.set_meta("interface_scale", sanitized_scale)
	_directive_badge_host.set_meta("compact_policy_mark", icon_led)
	_directive_badge_host.set_meta("icon_led_policy_mark", icon_led)
	_directive_badge.custom_minimum_size.x = 0.0
	_directive_badge.text = String(_directive_badge.get_meta(
		"compact_text",
		_directive_badge.text,
	))
	if _directive_badge_icon != null:
		_directive_badge_icon.visible = true


func _live_policy_icon(directive_id: StringName) -> StringName:
	match directive_id:
		&"record_harvest": return &"egg"
		&"shell_assurance": return &"shield"
		&"sustainable_flock": return &"flock"
	return &"goal"


func _live_policy_accent(icon_kind: StringName) -> Color:
	match icon_kind:
		&"egg": return Color("e99479")
		&"shield": return Color("9ccfc2")
		&"flock": return Color("9dd9a4")
		&"compact": return Color("d9c47d")
		&"pause": return Color("efb96d")
	return Color("efb96d")


func _doctrine_terms(value: Variant) -> String:
	if not value is Array:
		return ""
	var terms: Array[String] = []
	for item: Variant in value as Array:
		var term := String(item).strip_edges().to_upper()
		if not term.is_empty():
			terms.append(term)
	return " // ".join(terms)


func _doctrine_primary_term(value: Variant) -> String:
	if not value is Array or (value as Array).is_empty():
		return ""
	return String((value as Array)[0]).strip_edges().to_upper()


func _doctrine_compact_term(term: String) -> String:
	const COMPACT_TERMS := {
		"FARMER FAVOR": "FAVOR",
		"FLOCK WELFARE": "WELFARE",
		"SHELL QUALITY": "QUALITY",
		"FEED FUND": "FUND",
		"RECOVERY DAYS": "RECOVERY",
		"QUOTA PRESSURE": "QUOTA",
		"SHELL SUPPORT": "SHELLS",
	}
	var normalized := term.strip_edges().to_upper()
	return String(COMPACT_TERMS.get(normalized, normalized))


func _update_flock_labor_label(snapshot: Dictionary) -> void:
	if _flock_labor_label == null:
		return
	var compact := snapshot.get("flock_compact", {}) as Dictionary
	var work_to_rule := snapshot.get("work_to_rule", {}) as Dictionary
	var last_petition := snapshot.get("flock_petition", {}) as Dictionary
	var labor_relevant := (
		not compact.is_empty()
		or bool(work_to_rule.get("active", false))
		or bool(work_to_rule.get("scheduled", false))
		or not last_petition.is_empty()
	)
	_flock_labor_label.visible = false
	if _flock_labor_glance_grid != null:
		_flock_labor_glance_grid.visible = labor_relevant
	if _flock_compact_glance != null:
		_flockwatch_glance_tile(_flock_compact_glance).visible = false
	if _work_to_rule_glance != null:
		_flockwatch_glance_tile(_work_to_rule_glance).visible = false
	if not labor_relevant:
		_flock_labor_label.text = ""
		_flock_labor_label.tooltip_text = (
			"Flock labor filings appear here when a petition, compact, or work-to-rule is active."
		)
		return
	var lines: Array[String] = []
	var accent := Color("b9c8cc")
	if not compact.is_empty():
		var compact_status := String(compact.get("status", "scheduled")).to_upper()
		lines.append("BINDING COMPACT  ·  %s" % String(compact.get("compact_name", "FLOCK COMPACT")))
		lines.append("%s  ·  %s FOR DAY %d" % [
			String(compact.get("sponsor_worker_name", "NAMED HEN")).to_upper(),
			compact_status,
			int(compact.get("effective_day", int(snapshot.get("day", 1)))),
		])
		lines.append("TEST  ·  %s" % String(compact.get("condition", "Closing ledger decides fulfillment.")))
		if _flock_compact_glance != null:
			_flockwatch_glance_tile(_flock_compact_glance).visible = true
			_flock_compact_glance.text = "COMPACT\n%s" % compact_status
		accent = Color("efcf83") if compact_status == "SCHEDULED" else Color("8fd1a1")
	var work_record := work_to_rule.get("record", {}) as Dictionary
	if bool(work_to_rule.get("active", false)) or bool(work_to_rule.get("scheduled", false)):
		var work_day := int(work_to_rule.get("day", int(snapshot.get("day", 1))))
		var work_multiplier := float(work_record.get("work_multiplier", 0.82))
		var crack_modifier := float(work_record.get("crack_modifier", -0.06))
		lines.append("WORK-TO-RULE  ·  %s DAY %d" % [
			"ACTIVE" if bool(work_to_rule.get("active", false)) else "SCHEDULED",
			work_day,
		])
		lines.append("Every written step  ·  throughput -%d%%  ·  crack risk %.0f pts" % [
			roundi((1.0 - work_multiplier) * 100.0),
			crack_modifier * 100.0,
		])
		if _work_to_rule_glance != null:
			_flockwatch_glance_tile(_work_to_rule_glance).visible = true
			_work_to_rule_glance.text = "WORK-RULE\nPACE -%d%%  SHELL %.0f" % [
				roundi((1.0 - work_multiplier) * 100.0),
				crack_modifier * 100.0,
			]
		accent = Color("df9278")
	if lines.is_empty():
		if not last_petition.is_empty():
			lines.append("LAST FLOCK PETITION  ·  %s" % String(last_petition.get("sponsor_worker_name", "NAMED HEN")).to_upper())
			lines.append(String(last_petition.get("outcome", "Management's response remains in the ledger.")))
			if _flock_compact_glance != null:
				_flockwatch_glance_tile(_flock_compact_glance).visible = true
				_flock_compact_glance.text = "PETITION\n%s  ·  FILED" % String(
					last_petition.get("sponsor_worker_name", "NAMED HEN")
				).to_upper()
		else:
			lines.append("FLOCK VOICE  ·  No binding compact is currently filed.")
		lines.append("Unity risk %d / %d before a denied petition can trigger work-to-rule." % [
			roundi(float(snapshot.get("solidarity", 0.0))),
			roundi(float(work_to_rule.get("threshold", 45.0))),
		])
	_flock_labor_label.text = "\n".join(lines)
	_flock_labor_label.tooltip_text = _flock_labor_label.text
	_flock_labor_label.set_meta("accessible_text", _flock_labor_label.text)
	_set_hud_font_color(_flock_labor_label, accent)
	for glance: Label in [_flock_compact_glance, _work_to_rule_glance]:
		if glance == null or not _flockwatch_glance_tile(glance).visible:
			continue
		glance.tooltip_text = _flock_labor_label.text
		_flockwatch_glance_tile(glance).tooltip_text = _flock_labor_label.text
		glance.set_meta("accessible_text", _flock_labor_label.text)
		_set_hud_font_color(glance, accent)
		_set_flockwatch_glance_icon(
			glance,
			StringName(glance.get_meta("icon_kind", &"goal")),
			accent,
		)


func _set_hud_font_color(control: Control, color: Color) -> void:
	# Reapplying an identical override still queues Godot theme/layout work.
	# Keep the actual override authoritative so external changes are repaired too.
	if not control.has_theme_color_override("font_color") or control.get_theme_color("font_color") != color:
		control.add_theme_color_override("font_color", color)


func _sync_flockwatch_glance(
	glance: Label,
	exact_label: Label,
	copy: String,
	accent: Color,
) -> void:
	if glance == null or exact_label == null:
		return
	var detail := "%s\n%s" % [exact_label.text, exact_label.tooltip_text]
	exact_label.set_meta("accessible_text", detail)
	glance.text = copy
	glance.tooltip_text = detail
	_flockwatch_glance_tile(glance).tooltip_text = detail
	glance.set_meta("accessible_text", detail)
	_set_hud_font_color(glance, accent)
	_set_flockwatch_glance_icon(
		glance,
		StringName(glance.get_meta("icon_kind", &"goal")),
		accent,
	)


func _compact_flockwatch_currency(cents: int) -> String:
	return str(cents / 100) if cents % 100 == 0 else "%.2f" % (float(cents) / 100.0)


func _signed_flockwatch_currency(cents: int) -> String:
	return "%s$%s" % [
		"+" if cents >= 0 else "-",
		_compact_flockwatch_currency(absi(cents)),
	]


func _update_break_even_milestone(snapshot: Dictionary) -> void:
	var briefing_value: Variant = snapshot.get("economic_briefing", {})
	if not briefing_value is Dictionary:
		return
	var cash_value: Variant = (briefing_value as Dictionary).get("cash", {})
	if not cash_value is Dictionary or (cash_value as Dictionary).is_empty():
		return
	var cash := cash_value as Dictionary
	var day := int(snapshot.get("day", 1))
	var margin_cents := int(cash.get("secured_operating_margin_cents", 0))
	if not _break_even_tracker_seeded or day != _break_even_tracker_day:
		_break_even_tracker_day = day
		_break_even_previous_margin_cents = margin_cents
		_break_even_tracker_seeded = true
		return
	if (
		_break_even_cleared_day != day
		and _break_even_previous_margin_cents < 0
		and margin_cents >= 0
	):
		_break_even_cleared_day = day
		var visible_copy := "BREAK EVEN CLEARED · NET %s" % _signed_flockwatch_currency(margin_cents)
		var accessible_copy := (
			"%s. Secured income now covers today's complete filed operating cost. "
			+ "Later income or obligations can still change the margin. Open Capital for the exact ledger."
		) % visible_copy
		_publish_status_copy(visible_copy, true, accessible_copy)
		if _audio_feedback != null:
			_audio_feedback.play_commendation()
		if _today_cash_glance != null and _today_cash_glance.is_visible_in_tree():
			_pulse_action_target(_flockwatch_glance_tile(_today_cash_glance))
	_break_even_previous_margin_cents = margin_cents


func _update_records_archive_summary(snapshot: Dictionary) -> void:
	if _records_archive_label == null:
		return
	var board_value: Variant = snapshot.get("contract_board", {})
	var board := board_value as Dictionary if board_value is Dictionary else {}
	var active_value: Variant = board.get("active_contract", board.get("active", {}))
	var active_contract := active_value as Dictionary if active_value is Dictionary else {}
	var contract_line := "FARM MUTUAL / NO ACTIVE BINDER"
	if not active_contract.is_empty():
		var contract_name := String(active_contract.get(
			"short_name",
			active_contract.get("name", active_contract.get("label", "ACTIVE BINDER")),
		)).strip_edges().to_upper()
		var contract_status := String(active_contract.get("status", "ACTIVE")).strip_edges().to_upper()
		var target_day := maxi(0, int(active_contract.get("target_day", 0)))
		contract_line = "FARM MUTUAL / %s / %s%s" % [
			contract_name,
			contract_status,
			" DAY %d" % target_day if target_day > 0 else "",
		]

	var compact_value: Variant = snapshot.get("flock_compact", {})
	var compact := compact_value as Dictionary if compact_value is Dictionary else {}
	var petition_value: Variant = snapshot.get("flock_petition", {})
	var petition := petition_value as Dictionary if petition_value is Dictionary else {}
	var work_value: Variant = snapshot.get("work_to_rule", {})
	var work_to_rule := work_value as Dictionary if work_value is Dictionary else {}
	var labor_line := "FLOCK LABOR / QUIET"
	var labor_urgent := false
	if bool(work_to_rule.get("active", false)) or bool(work_to_rule.get("scheduled", false)):
		labor_urgent = true
		labor_line = "FLOCK LABOR / WORK-TO-RULE / %s" % (
			"ACTIVE" if bool(work_to_rule.get("active", false)) else "SCHEDULED"
		)
	elif not compact.is_empty():
		labor_line = "FLOCK LABOR / %s / %s" % [
			String(compact.get("compact_name", "BINDING COMPACT")).strip_edges().to_upper(),
			String(compact.get("status", "FILED")).strip_edges().to_upper(),
		]
	elif not petition.is_empty():
		labor_line = "FLOCK LABOR / PETITION / %s" % String(
			petition.get("sponsor_worker_name", "NAMED HEN")
		).strip_edges().to_upper()

	var receipt_parts: Array[String] = []
	var contract_receipt_value: Variant = board.get("last_result", board.get("decline_receipt", {}))
	var contract_receipt := (
		contract_receipt_value as Dictionary
		if contract_receipt_value is Dictionary else
		{}
	)
	if not contract_receipt.is_empty():
		receipt_parts.append("MUTUAL %s" % String(
			contract_receipt.get("status", "FILED")
		).strip_edges().to_upper())
	var compact_receipt_value: Variant = snapshot.get("flock_compact_receipt", {})
	var compact_receipt := (
		compact_receipt_value as Dictionary
		if compact_receipt_value is Dictionary else
		{}
	)
	if not compact_receipt.is_empty():
		receipt_parts.append("COMPACT %s" % String(
			compact_receipt.get("status", "FILED")
		).strip_edges().to_upper())
	var receipt_line := (
		"RECEIPTS / %s" % " / ".join(receipt_parts)
		if not receipt_parts.is_empty() else
		"RECEIPTS / NONE FILED"
	)
	_records_archive_label.text = "\n".join([contract_line, labor_line, receipt_line])
	_set_hud_font_color(
		_records_archive_label,
		Color("d68a68") if labor_urgent else Color("b9c8cc"),
	)


func _offline_elapsed_label(elapsed_seconds: int) -> String:
	var bounded_seconds := maxi(0, elapsed_seconds)
	if bounded_seconds < 60:
		return "UNDER 1 MINUTE SINCE LAST FILE"
	var total_minutes := bounded_seconds / 60
	if total_minutes < 60:
		return "%d MINUTE%s SINCE LAST FILE" % [
			total_minutes,
			"" if total_minutes == 1 else "S",
		]
	var total_hours := total_minutes / 60
	var remaining_minutes := total_minutes % 60
	if total_hours < 24:
		var hour_label := "%d HOUR%s" % [
			total_hours,
			"" if total_hours == 1 else "S",
		]
		if remaining_minutes > 0:
			hour_label += " %d MINUTE%s" % [
				remaining_minutes,
				"" if remaining_minutes == 1 else "S",
			]
		return "%s SINCE LAST FILE" % hour_label
	var total_days := total_hours / 24
	if total_days >= 30:
		return "30+ DAYS SINCE LAST FILE"
	var remaining_hours := total_hours % 24
	var day_label := "%d DAY%s" % [
		total_days,
		"" if total_days == 1 else "S",
	]
	if remaining_hours > 0:
		day_label += " %d HOUR%s" % [
			remaining_hours,
			"" if remaining_hours == 1 else "S",
		]
	return "%s SINCE LAST FILE" % day_label


func _offline_elapsed_short_label(elapsed_seconds: int) -> String:
	var bounded_seconds := maxi(0, elapsed_seconds)
	if bounded_seconds < 60:
		return "<1M"
	var total_minutes := bounded_seconds / 60
	if total_minutes < 60:
		return "%dM" % total_minutes
	var total_hours := total_minutes / 60
	if total_hours < 24:
		var remaining_minutes := total_minutes % 60
		return (
			"%dH" % total_hours
			if remaining_minutes == 0 else
			"%dH %dM" % [total_hours, remaining_minutes]
		)
	var total_days := total_hours / 24
	if total_days >= 30:
		return "30D+"
	var remaining_hours := total_hours % 24
	return (
		"%dD" % total_days
		if remaining_hours == 0 else
		"%dD %dH" % [total_days, remaining_hours]
	)


func _arm_routing_return_cue(return_recap: Dictionary) -> bool:
	_routing_return_cue.clear()
	if _routing_ui != null:
		_routing_ui.reset_return_cue_focus_state()
	var mastery := _resume_dictionary(return_recap.get("routing_mastery"))
	var best_chain := maxi(0, int(mastery.get("best_chain", 0)))
	var next_record := maxi(0, int(mastery.get("next_record", 0)))
	if (
		best_chain < DepartmentSimulation.ROUTING_MOMENTUM_CELEBRATION_MILESTONE
		or next_record <= best_chain
		or String(mastery.get("target_kind", "")) != "record"
	):
		return false
	_routing_return_cue_serial += 1
	_routing_return_cue = {
		"version": 1,
		"serial": _routing_return_cue_serial,
		"best_chain": best_chain,
		"next_record": next_record,
		"copy": "ROUTING RECORD  x%d  /  CHASE  x%d" % [best_chain, next_record],
		"accessible_text": (
			"Welcome back. Your best-fit routing record is %d consecutive recommended "
			+ "tray assignments. The next mastery record is %d. Activate to focus the "
			+ "most urgent intake tray; you still choose the best-fit hen."
		) % [best_chain, next_record],
		"armed_day": _simulation.day if _simulation != null else 0,
		"source": "verified_return_recap",
	}
	return true


func _dismiss_routing_return_cue(
	route_receipt: Dictionary,
	delivery_started := false,
) -> bool:
	if _routing_return_cue.is_empty() or not bool(route_receipt.get("accepted", false)):
		return false
	var focus_state := (
		_routing_ui.return_cue_focus_state()
		if _routing_ui != null else
		{}
	) as Dictionary
	var retired_resolved_alert := _retire_resolved_routing_action_toast(route_receipt)
	var settlement_handoff_armed := (
		_arm_route_settlement_handoff(route_receipt)
		if delivery_started else
		false
	)
	_last_routing_return_cue_dismissal = {
		"serial": int(_routing_return_cue.get("serial", 0)),
		"best_chain": int(_routing_return_cue.get("best_chain", 0)),
		"next_record": int(_routing_return_cue.get("next_record", 0)),
		"day": _simulation.day if _simulation != null else 0,
		"worker_id": int(route_receipt.get("worker_id", -1)),
		"lane": String(route_receipt.get("lane", "")),
		"focus_target_lane": String(focus_state.get("lane", "")),
		"focus_reason": String(focus_state.get("reason", "")),
		"reason": "first_accepted_route",
		"resolved_action_toast_retired": retired_resolved_alert,
		"settlement_handoff_armed": settlement_handoff_armed,
	}
	_routing_return_cue.clear()
	if _routing_ui != null:
		_routing_ui.clear_dispatch_tray_focus_fallback()
	_update_guidance(_simulation.snapshot())
	return true


func _arm_route_settlement_handoff(route_receipt: Dictionary) -> bool:
	var deferred_batch_count := _deferred_settlement_feedback_batch_count()
	if deferred_batch_count <= 0:
		return false
	_settlement_feedback_route_handoff_serial += 1
	var now_msec := Time.get_ticks_msec()
	_settlement_feedback_route_handoff = {
		"serial": _settlement_feedback_route_handoff_serial,
		"status": "awaiting_folder_landing",
		"worker_id": int(route_receipt.get("worker_id", -1)),
		"lane": String(route_receipt.get("lane", "")),
		"deferred_batch_count": deferred_batch_count,
		"armed_at_msec": now_msec,
		"elapsed_seconds": 0.0,
		"timeout_seconds": SETTLEMENT_ROUTE_HANDOFF_TIMEOUT_SECONDS,
		"physical_landing_cue_played": false,
		"causal_path": "accepted_route>folder_landing>receipt_fan",
	}
	return true


func _deferred_settlement_feedback_batch_count() -> int:
	var count := 0
	for visual in _active_fund_credit_chips:
		if visual.active and visual.deferred:
			count += 1
	for visual in _active_auxiliary_settlement_chips:
		if visual.active and visual.deferred:
			count += 1
	return count


func _accept_route_settlement_landing(worker_id: int, receipt: Dictionary) -> bool:
	if (
		_settlement_feedback_route_handoff.is_empty()
		or String(_settlement_feedback_route_handoff.get("status", ""))
		!= "awaiting_folder_landing"
		or worker_id != int(_settlement_feedback_route_handoff.get("worker_id", -1))
	):
		return false
	var expected_lane := String(_settlement_feedback_route_handoff.get("lane", ""))
	if not expected_lane.is_empty() and String(receipt.get("lane", "")) != expected_lane:
		return false
	var landing_world_point := Vector3.ZERO
	if (
		_workstation_feedback != null
	):
		landing_world_point = _workstation_feedback.dispatch_landing_point_global(worker_id)
	_settlement_feedback_route_handoff["status"] = "folder_landed"
	_settlement_feedback_route_handoff["landing_receipt_serial"] = int(receipt.get("serial", 0))
	_settlement_feedback_route_handoff["landing_world_point"] = landing_world_point
	_settlement_feedback_route_handoff["landing_screen_center"] = (
		_management_camera.unproject_position(landing_world_point)
		if _management_camera != null else
		Vector2.ZERO
	)
	_settlement_feedback_route_handoff["landed_at_msec"] = Time.get_ticks_msec()
	return true


func _expire_route_settlement_handoff_if_needed() -> bool:
	if (
		_settlement_feedback_route_handoff.is_empty()
		or String(_settlement_feedback_route_handoff.get("status", ""))
		!= "awaiting_folder_landing"
		or float(_settlement_feedback_route_handoff.get("elapsed_seconds", 0.0))
		< SETTLEMENT_ROUTE_HANDOFF_TIMEOUT_SECONDS
	):
		return false
	_settlement_feedback_route_handoff["status"] = "landing_timeout_fallback"
	_settlement_feedback_route_handoff["timed_out_at_msec"] = Time.get_ticks_msec()
	_settlement_feedback_last_route_handoff = (
		_settlement_feedback_route_handoff.duplicate(true)
	)
	_settlement_feedback_route_handoff.clear()
	return true


func _process_route_settlement_handoff(delta: float) -> void:
	if (
		_settlement_feedback_route_handoff.is_empty()
		or String(_settlement_feedback_route_handoff.get("status", ""))
		!= "awaiting_folder_landing"
	):
		return
	_settlement_feedback_route_handoff["elapsed_seconds"] = (
		float(_settlement_feedback_route_handoff.get("elapsed_seconds", 0.0))
		+ maxf(0.0, delta)
	)


func _retire_resolved_routing_action_toast(route_receipt: Dictionary) -> bool:
	if (
		not bool(route_receipt.get("accepted", false))
		or _ticker_panel == null
		or not _ticker_panel.visible
		or _status_priority(_ticker_visible_copy) != &"action"
	):
		return false
	var normalized := _ticker_visible_copy.to_upper()
	# Only retire a routing deadline the accepted route actually resolves. Other
	# action alerts keep their full hold and continue to arbitrate routine cards.
	if "OVERDUE" not in normalized or "ROUTE" not in normalized:
		return false
	var routed_lane := String(route_receipt.get("lane", "")).replace("_", " ").to_upper()
	if not routed_lane.is_empty() and routed_lane not in normalized:
		return false
	_ticker_panel.visible = false
	_ticker_visible_copy = ""
	_ticker_hide_at_msec = Time.get_ticks_msec()
	# A lower-priority route receipt may already be the archived latest record
	# even though priority preservation restored the old alert into the label.
	# Reconcile the legacy publisher surface so _process cannot resurrect the
	# resolved warning on its next frame.
	if _ticker_label != null and not _ticker_last_text.is_empty():
		_ticker_label.text = _ticker_last_text
	return true


func _resume_dictionary(value: Variant) -> Dictionary:
	return (value as Dictionary).duplicate(true) if value is Dictionary else {}


func _resume_integer(value: Variant, fallback: int) -> int:
	if value is int:
		return int(value)
	if value is float:
		var numeric := float(value)
		if not is_nan(numeric) and not is_inf(numeric) and floor(numeric) == numeric:
			return int(numeric)
	return fallback


func _resume_boolean(value: Variant, fallback: bool) -> bool:
	return bool(value) if value is bool else fallback


func _json_safe_variant(value: Variant) -> Variant:
	match typeof(value):
		TYPE_DICTIONARY:
			var safe_dictionary: Dictionary = {}
			for key: Variant in value as Dictionary:
				safe_dictionary[String(key)] = _json_safe_variant((value as Dictionary)[key])
			return safe_dictionary
		TYPE_ARRAY:
			var safe_array: Array = []
			for item: Variant in value as Array:
				safe_array.append(_json_safe_variant(item))
			return safe_array
		TYPE_STRING_NAME:
			return String(value)
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING:
			return value
		_:
			return str(value)


func _on_active_playbook_item_pressed(item_id: int) -> void:
	if _simulation == null or not _active_playbook_menu_map.has(item_id):
		return
	var option := _active_playbook_menu_map[item_id] as Dictionary
	var kind := StringName(option.get("kind", &""))
	var choice_id := StringName(option.get("id", &""))
	if kind == &"learn_care":
		if _blocking_management_surface_open():
			return
		var lesson_worker_id := maxi(0, _active_playbook_focused_worker_id)
		_camera_controller.select_worker(lesson_worker_id, false)
		_routing_ui.set_focus(lesson_worker_id)
		_routing_ui.begin_care_lesson()
		_publish_status_copy("OPTIONAL CHECK-IN · Try the highlighted choice, or Later.", false)
		return
	var before_playbook_snapshot := _simulation.snapshot()
	var result := _simulation.perform_playbook_action(
		kind,
		choice_id,
		_active_playbook_focused_worker_id,
	)
	var outcome := String(result.get("outcome", result.get("reason", "Playbook action unavailable.")))
	_publish_status_copy(outcome, true, outcome)
	if not bool(result.get("accepted", false)):
		return
	if String(result.get("playbook_kind", "")) == "teamwork":
		_begin_payoff_breath()
		for teammate_id in [int(result.get("worker_id", -1)), int(result.get("partner_id", -1))]:
			var teammate := _worker_views.get(teammate_id) as ChickenView
			if teammate != null:
				_hen_bark(teammate, "TOGETHER!", &"team")
	if kind == &"preset":
		_begin_payoff_breath()
		var plan_hen := _worker_views.get(maxi(0, _active_playbook_focused_worker_id)) as ChickenView
		_character_dialogue_ui.hold_ambient(3.0)
		if plan_hen != null:
			_hen_bark(plan_hen, "QUICK FILES, CAREFUL SHELLS!" if choice_id == &"fast" else "SHELL SAFETY FIRST!" if choice_id == &"safe" else "BREAKS ARE PART OF THE PLAN!", &"team")
		if _office_atmosphere != null:
			_office_atmosphere.pulse_strategy_reward()
	if String(result.get("playbook_kind", "")) == "partnership":
		for teammate_id in [int(result.get("worker_id", -1)), int(result.get("partner_id", -1))]:
			var teammate := _worker_views.get(teammate_id) as ChickenView
			if teammate != null:
				_hen_bark(teammate, "OUR MOVE!", &"team")
		if _camera_controller != null and int(result.get("worker_id", -1)) >= 0:
			_camera_controller.select_worker(int(result.get("worker_id", -1)), false)
		if _office_atmosphere != null:
			_office_atmosphere.pulse_strategy_reward()
	if String(result.get("playbook_kind", "")) in ["proposal", "toy", "rescue", "intervention"]:
		_character_dialogue_ui.hold_ambient(3.0)
		var reaction_worker_id := int(result.get("worker_id", _active_playbook_focused_worker_id))
		var reaction_worker := _worker_views.get(reaction_worker_id) as ChickenView
		if reaction_worker != null:
			var reaction_copy := (
				"MY IDEA!" if kind == &"proposal" else
				"BACK AT IT!" if kind == &"rescue" else
				("ON IT!" if choice_id == &"ring_bell" else "COFFEE!" if choice_id == &"coffee_run" else "CHECKING!") if kind == &"intervention" else
				"BOK!"
			)
			_hen_bark(reaction_worker, reaction_copy, &"team")
	if kind == &"hero_case":
		var hero_worker := _worker_views.get(int(result.get("worker_id", -1))) as ChickenView
		if hero_worker != null:
			_hen_bark(hero_worker, "FILED!", &"team")
		if _office_atmosphere != null:
			_office_atmosphere.pulse_strategy_reward()
	if kind in [&"toy", &"episode", &"display", &"modifier", &"intervention"] and _office_atmosphere != null:
		_office_atmosphere.pulse_strategy_reward()
	if kind == &"intervention" and _management_presence != null:
		_management_presence.play_manager_intervention(choice_id)
	elif _management_presence != null:
		_management_presence.play_core_loop_sequence(kind, choice_id)
	if kind == &"challenge":
		DisplayServer.clipboard_set(String(result.get("code", "")))
	if String(result.get("playbook_kind", "")) == "reward" and _office_atmosphere != null:
		_office_atmosphere.pulse_strategy_reward()
	var receipt_label := String(result.get("label", option.get("label", "PLAY FILED"))).to_upper()
	if kind == &"preset":
		receipt_label = LoopReadability.strategy_copy(String(choice_id))
	_latest_action_outcome_receipt = {
		"visible": true,
		"title": receipt_label,
		"entries": [{
			"id": String(kind),
			"icon": String(option.get("icon", "goal")),
			"copy": receipt_label,
			"detail": outcome,
		}],
		"accessible_text": "%s. %s" % [receipt_label, outcome],
	}
	var after_playbook_snapshot := _simulation.snapshot()
	if kind == &"reward":
		for worker_value in after_playbook_snapshot.get("workers", []):
			var reward_worker := worker_value as Dictionary
			if not bool(reward_worker.get("employed", false)):
				continue
			var reward_worker_id := int(reward_worker.get("id", -1))
			if choice_id == &"mastery" and int(reward_worker.get("career_xp", 0)) <= int(_worker_record(before_playbook_snapshot, reward_worker_id).get("career_xp", 0)):
				continue
			var reward_view := _worker_views.get(reward_worker_id) as ChickenView
			if reward_view != null:
				reward_view.play_emotion(&"relief" if choice_id == &"recovery" else &"proud", "reward:%d:%d" % [int(after_playbook_snapshot.get("day", 0)), int(result.get("receipt_serial", 0))])
	if not _decision_consequence_entries(
		before_playbook_snapshot,
		after_playbook_snapshot,
	).is_empty():
		var prior_decision := _active_decision
		_active_decision = {"options": [option.duplicate(true)]}
		_spawn_decision_consequence_receipts(
			before_playbook_snapshot,
			after_playbook_snapshot,
			{"option_id": String(choice_id)},
		)
		_active_decision = prior_decision
	_active_playbook_menu_state.clear()
	if _audio_feedback != null:
		if kind == &"intervention" and _audio_feedback.has_method("play_manager_intervention"):
			_audio_feedback.play_manager_intervention(choice_id)
		elif kind in [&"reward", &"teamwork", &"partnership"]:
			_audio_feedback.play_commendation()
		else:
			_audio_feedback.play_decision_resolved()
	if kind == &"preset":
		_pulse_action_target(_active_playbook_button)
	if kind == &"signature":
		var signature_worker_id := int(result.get("worker_id", _active_playbook_focused_worker_id))
		var signature_view := _worker_views.get(signature_worker_id) as ChickenView
		if signature_view != null and is_instance_valid(signature_view):
			signature_view.play_signature_feedback(StringName(result.get("action_id", &"")))
		if _camera_controller != null and signature_worker_id >= 0:
			_camera_controller.select_worker(signature_worker_id, false)
	if kind == &"teamwork":
		var authority_key := "playbook:%d" % int(result.get("receipt_serial", 0))
		for teammate_id in [int(result.get("worker_id", -1)), int(result.get("partner_id", -1))]:
			var teammate_view := _worker_views.get(teammate_id) as ChickenView
			if teammate_view == null or not is_instance_valid(teammate_view):
				continue
			teammate_view.play_team_lift_feedback({
				"authority_key": authority_key,
				"worker_id": teammate_id,
				"morale_delta": 6.0,
				"stress_delta": -4.0,
				"fatigue_delta": 0.0,
			})
		if _camera_controller != null and int(result.get("worker_id", -1)) >= 0:
			_camera_controller.select_worker(int(result.get("worker_id", -1)), false)
	if kind == &"reward" and _office_atmosphere != null:
		_office_atmosphere.pulse_farmer_review()
	var refreshed_snapshot := _simulation.snapshot()
	_publish_web_diagnostic_state(refreshed_snapshot)


func _on_active_playbook_popup_hide() -> void:
	if _simulation == null or _active_playbook_button == null:
		return
	call_deferred(
		"_refresh_active_playbook_menu",
		_simulation.playbook_snapshot(_active_playbook_focused_worker_id),
		_active_playbook_focused_worker_id,
	)


func _on_active_playbook_about_to_popup() -> void:
	# MenuButton computes a position below PLAN, which covers the hen this menu
	# is meant to help manage. Re-anchor its own PopupMenu after that placement.
	call_deferred("_place_active_playbook_popup")


func _place_active_playbook_popup() -> void:
	if _active_playbook_button == null:
		return
	var popup := _active_playbook_button.get_popup()
	if not popup.visible:
		return
	_show_other_playbook_actions = false
	var hud_bottom := _top_hud_panel.offset_bottom if _top_hud_panel != null else LIVE_HUD_HEIGHT
	popup.position = Vector2i(16, roundi(hud_bottom + 10.0))
	popup.set_meta("scene_safe_anchor", true)


func _open_flock_ties() -> void:
	if _character_dialogue_ui != null and _character_dialogue_ui.is_blocking():
		return
	if not _feature_introduced(&"flock_ties"):
		return
	if _flock_ties_ui == null:
		_flock_ties_ui = FlockTiesUI.new()
		_flock_ties_ui.name = "FlockTies"
		_ui_root.add_child(_flock_ties_ui)
		_flock_ties_ui.closed.connect(_close_flock_ties)
		_flock_ties_ui.pair_selected.connect(func(a: int, b: int) -> void: _flock_ties_ui.present(_simulation.relationship_panel_snapshot(a, b)))
		_flock_ties_ui.action_requested.connect(_on_flock_ties_action)
	var worker_id := _routing_ui.focused_worker_id() if _routing_ui != null else 0
	if worker_id < 0:
		worker_id = 0
	var partner_id := int(_simulation._worker_flock_bond_snapshot(_simulation.workers[worker_id]).get("partner_id", -1))
	if partner_id < 0:
		partner_id = 1 if worker_id == 0 else 0
	_set_flockwatch_open(false, false)
	_flock_ties_ui.present(_simulation.relationship_panel_snapshot(worker_id, partner_id))
	_on_interaction_safety_presentation_changed()


func _close_flock_ties() -> void:
	if _flock_ties_ui != null:
		_flock_ties_ui.hide()
	_on_interaction_safety_presentation_changed()


func _on_flock_ties_action(a: int, b: int, action: String) -> void:
	var result := _simulation.perform_relationship_action(a, b, action)
	if bool(result.get("accepted", false)):
		_hen_social.reflect_pair(a, b)
		for id in [a, b]:
			var view := _worker_views.get(id) as ChickenView
			if view != null:
				view.play_emotion(&"proud" if action == "friendly_contest" else &"relief", "ties:%d:%d" % [_simulation.day, int(result.get("receipt_serial", 0))])
	_flock_ties_ui.present(_simulation.relationship_panel_snapshot(a, b), String(result.get("outcome", result.get("reason", ""))))
	_publish_web_diagnostic_state(_simulation.snapshot(true))


func _on_pair_reward_earned(receipt: Dictionary) -> void:
	_hen_social.reflect_pair(int(receipt.worker_id), int(receipt.partner_id), receipt)
	for id in [int(receipt.worker_id), int(receipt.partner_id)]:
		var view := _worker_views.get(id) as ChickenView
		if view != null:
			view.play_emotion(&"proud", "pair:%d:%s" % [int(receipt.day), FlockRelationships.key(int(receipt.worker_id), int(receipt.partner_id))])


func _management_overlay_primary_action_state() -> Dictionary:
	# Highest visual layer first. Each surface derives its contract from the real
	# enabled Button currently rendered in its fixed action rail.
	for overlay: Control in [
		_campus_portfolio_reveal_ui,
		_commissioning_reveal_ui,
		_campus_expansion_ui,
		_campus_portfolio_ui,
		_capital_blueprint_ui,
	]:
		if overlay == null or not overlay.has_method("primary_action_state"):
			continue
		var state := overlay.call("primary_action_state") as Dictionary
		if not state.is_empty():
			return state
	return {}


func _focus_management_overlay_primary_action() -> bool:
	for overlay: Control in [
		_campus_portfolio_reveal_ui,
		_commissioning_reveal_ui,
		_campus_expansion_ui,
		_campus_portfolio_ui,
		_capital_blueprint_ui,
	]:
		if overlay == null or not overlay.has_method("focus_primary_action"):
			continue
		if bool(overlay.call("focus_primary_action")):
			return true
	return false


# --- OfficeStatusToastPresenter delegators ---
func _hen_bark(hen: Node, copy: String, tone: StringName = &"neutral") -> void:
	_status_toast_presenter.route_bark(hen, copy, tone)


func _flockwatch_context_primary_action_state() -> Dictionary:
	return _guidance_presenter._flockwatch_context_primary_action_state()


func _set_guidance(
	copy: String,
	icon_kind: StringName = &"goal",
	exact_detail: String = "",
	action_id: StringName = &"",
) -> void:
	_guidance_presenter._set_guidance(copy, icon_kind, exact_detail, action_id)


func _focus_guidance_hen() -> void:
	_guidance_presenter._focus_guidance_hen()


func _update_guidance(snapshot: Dictionary) -> void:
	_guidance_presenter._update_guidance(snapshot)


func _update_lighting(snapshot: Dictionary) -> void:
	if _environment == null or _office_sun == null:
		return
	var minute := float(snapshot["minute_of_day"])
	var shift_progress := clampf(inverse_lerp(480.0, 1020.0, minute), 0.0, 1.0)
	var late_day := smoothstep(0.68, 1.0, shift_progress)
	var morning_warmth := 1.0 - smoothstep(0.0, 0.28, shift_progress)
	var overtime_active := bool(snapshot["overtime_enabled"])

	var neutral_light := Color("f4eedc")
	var morning_light := Color("ffe9d1")
	var evening_light := Color("e6a273")
	_office_sun.light_color = neutral_light.lerp(morning_light, morning_warmth).lerp(evening_light, late_day)
	_office_sun.light_energy = lerpf(0.68, 0.52, late_day)
	_environment.ambient_light_color = Color("a9c5d7").lerp(Color("8396aa"), late_day)
	_environment.ambient_light_energy = lerpf(0.36, 0.38, late_day)
	_environment.background_color = Color("172029").lerp(Color("101823"), late_day)
	_bounce_light.light_energy = lerpf(0.18, 0.16, late_day)
	for fill in _office_fill_lights:
		fill.light_energy = lerpf(0.18, 0.30, late_day)
		fill.light_color = Color("e5e4d5").lerp(Color("cddbe1"), late_day)

	if overtime_active:
		_office_sun.light_energy *= 0.72
		_environment.ambient_light_energy *= 0.82
		_environment.background_color = Color("0b111a")
		for fill in _office_fill_lights:
			fill.light_energy = 0.44
			fill.light_color = Color("bed7e0")
	_apply_office_fill_light_stage(_displayed_office_capacity)


func _on_flockwatch_pressed() -> void:
	if _simulation != null and _simulation.continuous_economy_mode:
		var toys := find_child("OfficeFloorToys", true, false)
		if toys != null and toys.has_method("toggle_hub"):
			toys.call("toggle_hub")
		return
	var opening := not _flockwatch_open
	_set_flockwatch_open(opening, not opening)


func _refresh_flockwatch_camera_insets(is_open: bool) -> void:
	if _camera_controller != null:
		# Keep the inspected hen and zoom authoritative while reserving screen room
		# for the ledger. The controller shifts the unchanged subject into the safe
		# left-hand region and eases it back when the drawer closes.
		var zoomed_worker := _intent_focus_worker_id >= 0 and _camera_controller.camera_mode() == "worker_focus"
		_camera_controller.set_safe_viewport_insets(
			0.0,
			FLOCKWATCH_DRAWER_SAFE_RIGHT if is_open else 0.0,
			maxf(104.0, _live_hud_routing_top() + 8.0) if zoomed_worker else 0.0,
			(300.0 if _compact_physical_hud else 250.0) if zoomed_worker else 0.0,
		)

func _set_flockwatch_open(is_open: bool, restore_focus: bool = false) -> void:
	if is_open:
		_build_staffing_surface()
	var changed := _flockwatch_open != is_open
	if changed and is_open:
		# Flockwatch is a player-authored reading surface. Archive the semantic
		# receipt but remove its global transient cards before they can overlap the
		# ledger; the filing itself remains available through its durable systems.
		_retire_action_outcome_receipts(&"flockwatch", false)
		var focus_owner := get_viewport().gui_get_focus_owner()
		if (
			focus_owner != null
			and (_flockwatch_panel == null or not _flockwatch_panel.is_ancestor_of(focus_owner))
		):
			_flockwatch_prior_focus_owner = focus_owner
		elif _flockwatch_toggle != null:
			_flockwatch_prior_focus_owner = _flockwatch_toggle
	_refresh_flockwatch_camera_insets(is_open)
	_flockwatch_open = is_open
	_refresh_flockwatch_toggle_layout()
	var marker_context_page := (
		_flockwatch_navigation.current_page_id()
		if _flockwatch_navigation != null else
		FlockwatchNavigation.PAGE_TODAY
	)
	_set_capacity_marker_context_revealed(
		is_open
		and marker_context_page in [
			FlockwatchNavigation.PAGE_FLOCK,
			FlockwatchNavigation.PAGE_CAPITAL,
		]
	)
	if _flockwatch_panel != null:
		_flockwatch_panel.visible = is_open
		_flockwatch_panel.mouse_filter = Control.MOUSE_FILTER_STOP if is_open else Control.MOUSE_FILTER_IGNORE
	var another_surface_open := _blocking_management_surface_open()
	_refresh_floor_input_context()
	var settled_snapshot: Dictionary = (
		_simulation.snapshot()
		if _simulation != null else
		{}
	)
	if _flockwatch_toggle != null:
		_flockwatch_toggle.tooltip_text = ("Close the ledger and restore the full coop view." if is_open else "Open the rooster's performance ledger.")
	_update_flockwatch_toggle(settled_snapshot)
	if _simulation != null:
		var snapshot := settled_snapshot
		if is_open:
			_refresh_flockwatch_navigation(snapshot)
		_refresh_visible_management_surfaces(snapshot)
		if _routing_ui != null and not is_open:
			# Closing the ledger must restore the same routing projection used by
			# live ticks. Applying the broad simulation snapshot here silently
			# discarded presentation-only receipts such as LAST EGG.
			_routing_ui.apply_snapshot(
				_routing_visual_snapshot(_snapshot_with_active_workers(snapshot))
			)
		_update_guidance(snapshot)
		_publish_web_diagnostic_state(snapshot)
	if changed and is_open and _flockwatch_navigation != null:
		_flockwatch_navigation.focus_current_tab()
	elif changed and not is_open:
		var focus_target := _flockwatch_prior_focus_owner
		_flockwatch_prior_focus_owner = null
		if (
			restore_focus
			and not another_surface_open
			and focus_target != null
			and is_instance_valid(focus_target)
			and focus_target.is_visible_in_tree()
		):
			focus_target.call_deferred("grab_focus")
		elif (
			restore_focus
			and not another_surface_open
			and _flockwatch_toggle != null
			and _flockwatch_toggle.is_visible_in_tree()
		):
			_flockwatch_toggle.call_deferred("grab_focus")


func _on_flockwatch_page_changed(page_id: StringName) -> void:
	_set_capacity_marker_context_revealed(
		_flockwatch_open
		and page_id in [FlockwatchNavigation.PAGE_FLOCK, FlockwatchNavigation.PAGE_CAPITAL]
	)
	if _flockwatch_open and _simulation != null:
		var snapshot := _simulation.snapshot()
		_refresh_visible_management_surfaces(snapshot)
		_publish_web_diagnostic_state(snapshot)


func _on_flockwatch_show_all_filings_changed(_enabled: bool) -> void:
	# The navigator has already settled page availability before this signal is
	# emitted. Publish that presentation-only change immediately so browser
	# diagnostics and assistive tooling never lag behind the visible tab strip.
	if _flockwatch_open and _simulation != null:
		_publish_web_diagnostic_state(_simulation.snapshot())


func _open_flockwatch_page(page_id: StringName) -> void:
	if _flockwatch_navigation != null:
		var shared_snapshot := _simulation.snapshot()
		_refresh_flockwatch_navigation(shared_snapshot.duplicate(true))
		if not _flockwatch_navigation.is_page_available(page_id):
			# Deep links from authored review flows make their own filing relevant;
			# this discovers one page without exposing every future filing.
			var presentation := shared_snapshot.duplicate(true)
			presentation["first_clutch_active"] = false
			presentation["relevant_flockwatch_pages"] = [page_id]
			_flockwatch_navigation.apply_snapshot(presentation)
	_set_flockwatch_open(true)
	if _flockwatch_navigation != null:
		_flockwatch_navigation.open_page(page_id, true)


func _update_flockwatch_toggle(snapshot: Dictionary = {}) -> void:
	if _flockwatch_toggle == null:
		return
	var active_snapshot := (
		snapshot
		if not snapshot.is_empty() else
		_simulation.snapshot()
	)
	var headcount := int(active_snapshot.get("active_staff_count", _worker_views.size()))
	var capacity := _office_capacity_from_snapshot(active_snapshot)
	if _flockwatch_open:
		# Once open, the stable launcher becomes a compact action inside the
		# ledger header instead of repeating the drawer name above the panel.
		_flockwatch_toggle.text = "CLOSE  [V]"
		_flockwatch_toggle.tooltip_text = (
			"Close Flockwatch and restore the full coop view.\n"
			+ "Active flock: %d of %d authorized desks." % [headcount, capacity]
		)
		_apply_flockwatch_binding_hint("CLOSE")
		return
	# Capital facilities used to become actionable silently because this compact
	# badge counted only the three desk-upgrade buttons. Give real rooms priority
	# over the historical output summary while a review-time requisition is ready.
	var ready_facilities := 0
	var ready_facility_names: Array[String] = []
	for facility_value in active_snapshot.get("facility_catalog", []):
		if facility_value is not Dictionary:
			continue
		var facility := facility_value as Dictionary
		if bool(facility.get("maxed", false)) or not bool(facility.get("can_purchase", false)):
			continue
		ready_facilities += 1
		ready_facility_names.append(String(facility.get(
			"short_name", facility.get("display_name", facility.get("name", "CAPITAL PROJECT"))
		)))
	if ready_facilities > 0:
		_flockwatch_toggle.text = "FLOCKWATCH  ·  %d ACTION%s  [V]" % [
			ready_facilities,
			"" if ready_facilities == 1 else "S",
		]
		_flockwatch_toggle.tooltip_text = "%s\nOpen the capital file to compare exact benefits, liabilities, and reserve effects." % (
			", ".join(ready_facility_names)
		)
		_apply_flockwatch_binding_hint("FLOCKWATCH  %d" % ready_facilities)
		return
	if _pecking_order_ui != null:
		var leader_summary: String = String(_pecking_order_ui.call("leader_summary"))
		var has_ranked_output := int(active_snapshot.get("eggs_today", 0)) > 0
		if not has_ranked_output:
			for row_value in active_snapshot.get("last_pecking_order", []):
				if int((row_value as Dictionary).get("eggs", 0)) > 0:
					has_ranked_output = true
					break
		if has_ranked_output and not leader_summary.contains("NO ACTIVE RANKING"):
			_flockwatch_toggle.text = "FLOCKWATCH  [V]"
			_flockwatch_toggle.tooltip_text = "%s\nOpen the full credited-output ledger." % leader_summary
			_apply_flockwatch_binding_hint()
			return
	var affordable := 0
	var spendable := int(active_snapshot.get(
		"spendable_fund_cents",
		_simulation.revenue_cents,
	))
	for upgrade in _simulation.upgrade_catalog():
		if not bool(upgrade.get("maxed", false)) and spendable >= int(upgrade.get("cost_cents", 0)):
			affordable += 1
	_flockwatch_toggle.text = (
		"FLOCKWATCH  ·  %d ACTION%s  [V]" % [
			affordable,
			"" if affordable == 1 else "S",
		]
		if affordable > 0 else
		"FLOCKWATCH  [V]"
	)
	_flockwatch_toggle.tooltip_text = (
		"Open the rooster's performance ledger.\n"
		+ "Active flock: %d of %d authorized desks." % [headcount, capacity]
	)
	_apply_flockwatch_binding_hint(
		"FLOCKWATCH  %d" % affordable
		if affordable > 0 else
		"FLOCKWATCH"
	)


func _refresh_flockwatch_toggle_layout() -> void:
	if _flockwatch_toggle == null:
		return
	var routing_top := _live_hud_routing_top()
	if _flockwatch_open and _flockwatch_navigation != null:
		_flockwatch_navigation.adopt_header_action(_flockwatch_toggle)
		# The visible mark is intentionally terse inside the ledger header. The
		# complete action name and alternate bindings remain in accessibility_name
		# and the tooltip, so the header does not surrender a tab-width to "Close".
		_flockwatch_toggle.custom_minimum_size = Vector2(132.0, 34.0)
		_flockwatch_toggle.size_flags_horizontal = Control.SIZE_SHRINK_END
		_flockwatch_toggle.z_index = 0
		return
	if _ui_root != null and _flockwatch_toggle.get_parent() != _ui_root:
		_flockwatch_toggle.reparent(_ui_root, false)
	_flockwatch_toggle.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_flockwatch_toggle.custom_minimum_size = Vector2.ZERO
	_flockwatch_toggle.size_flags_horizontal = Control.SIZE_FILL
	_flockwatch_toggle.z_index = 5
	_flockwatch_toggle.offset_left = (
		-238.0
		if float(_flockwatch_toggle.get_meta("interface_scale", 1.0)) >= 1.25 else
		-218.0
	)
	_flockwatch_toggle.offset_top = routing_top
	_flockwatch_toggle.offset_right = -18.0
	_flockwatch_toggle.offset_bottom = routing_top + 44.0


func _apply_flockwatch_binding_hint(compact_label: String = "FLOCKWATCH") -> void:
	if _flockwatch_toggle == null:
		return
	var binding_hint := _action_hint(&"toggle_flockwatch")
	var full_text := _flockwatch_toggle.text.replace(
		"[V]",
		"[%s]" % binding_hint,
	)
	var primary_hint := binding_hint.split(" / ", false)[0]
	var compact_text := "%s  [%s]" % [compact_label, primary_hint]
	_flockwatch_toggle.set_meta("full_text", full_text)
	_flockwatch_toggle.set_meta("compact_text", compact_text)
	if not _flockwatch_toggle.tooltip_text.contains("Binding:"):
		_flockwatch_toggle.tooltip_text += "\nBinding: %s." % binding_hint
	_flockwatch_toggle.accessibility_name = "%s. %s" % [
		full_text,
		_flockwatch_toggle.tooltip_text,
	]
	_flockwatch_toggle.set_meta("accessible_text", _flockwatch_toggle.accessibility_name)
	_apply_flockwatch_toggle_scale(float(_player_preferences.get("ui_scale", 1.0)))


## The bound-ledger mark keeps Flockwatch recognizable at every scale. Preserve
## only the primary binding on the permanent action; the full secondary route
## remains in tooltip and assistive copy.
func _apply_flockwatch_toggle_scale(scale: float) -> void:
	if _flockwatch_toggle == null:
		return
	var sanitized_scale := clampf(scale, 1.0, 1.5)
	_flockwatch_toggle.set_meta("interface_scale", sanitized_scale)
	_flockwatch_toggle.set_meta("compact_action_mark", true)
	_flockwatch_toggle.set_meta("icon_led_action_mark", true)
	_flockwatch_toggle.text = String(_flockwatch_toggle.get_meta(
		"compact_text",
		_flockwatch_toggle.text,
	))


func _on_pecking_order_worker_selected(worker_id: int) -> void:
	_set_flockwatch_open(false)
	if _camera_controller != null:
		_camera_controller.select_worker(worker_id, false)


func _on_world_worker_selected(worker_id: int) -> void:
	# The camera-focus handler is already the single route commit edge. Reusing
	# it means tray -> physical hen produces the same folder travel, undo receipt,
	# and authoritative simulation command as selecting the dossier entry.
	_on_pecking_order_worker_selected(worker_id)


func _on_guidance_preview_entered() -> void:
	if _guidance_action_button == null or _guidance_action_button.disabled:
		return
	var target := _guidance_action_button.get_meta("world_target", {}) as Dictionary
	var target_worker_id := int(target.get("worker_id", -1))
	if target_worker_id < 0:
		return
	var view := _worker_views.get(target_worker_id) as ChickenView
	if view != null and is_instance_valid(view):
		view.set_consequence_preview(true, _guidance_action_id)


func _on_guidance_preview_exited() -> void:
	if (
		_guidance_action_button != null
		and (_guidance_action_button.is_hovered() or _guidance_action_button.has_focus())
	):
		return
	for view_value: Variant in _worker_views.values():
		var view := view_value as ChickenView
		if view != null and is_instance_valid(view):
			view.set_consequence_preview(false)


func _on_guidance_action_pressed() -> void:
	# Covered HUD guidance can receive a browser or test activation even while a
	# higher modal owns the canvas. Always route that request to the visible safe
	# action before consulting the underlying floor action id.
	if _focus_active_held_confirmation_safe_return():
		_publish_web_diagnostic_state(_simulation.snapshot())
		return
	if _settings_ui != null and _settings_ui.focus_primary_action():
		_publish_web_diagnostic_state(_simulation.snapshot())
		return
	if _focus_management_overlay_primary_action():
		_publish_web_diagnostic_state(_simulation.snapshot())
		return
	if _guidance_action_id == &"":
		return
	match _guidance_action_id:
		&"playbook":
			if _active_playbook_button != null and _feature_introduced(&"plan_menu"):
				_active_playbook_button.visible = true
				_active_playbook_button.disabled = false
				_active_playbook_button.grab_focus()
				_active_playbook_button.show_popup()
		&"decision":
			_focus_decision_primary_action()
		&"today":
			_open_flockwatch_page(FlockwatchNavigation.PAGE_TODAY)
		&"resume_shift":
			_on_speed_button_pressed(1)
		&"adaptive_route_recovery":
			_focus_adaptive_route_recovery()
		&"records":
			_open_flockwatch_page(FlockwatchNavigation.PAGE_GOVERNANCE_RECORDS)
		&"routing_chase":
			if _flockwatch_open:
				_set_flockwatch_open(false)
			if _routing_ui != null:
				_routing_ui.visible = not _blocking_management_surface_open()
				_routing_ui.focus_priority_dispatch_tray()
		&"capital":
			_open_flockwatch_page(FlockwatchNavigation.PAGE_CAPITAL)
		&"flockwatch_context_action":
			if _flockwatch_navigation != null:
				_flockwatch_navigation.focus_context_primary_action()
		&"select_hen":
			_focus_guidance_hen()
		&"peck":
			_request_peck_assist_from_input()
		&"feed":
			if _feed_button != null:
				_feed_button.grab_focus()
				_pulse_action_target(_feed_button)
	_publish_web_diagnostic_state(_simulation.snapshot())


func _office_clock_label(minute_of_day: int) -> String:
	var normalized := posmod(minute_of_day, 24 * 60)
	var hour_24 := normalized / 60
	var minute := normalized % 60
	var suffix := "AM" if hour_24 < 12 else "PM"
	var hour_12 := hour_24 % 12
	if hour_12 == 0:
		hour_12 = 12
	return "%d:%02d %s" % [hour_12, minute, suffix]


func _clock_stamp_for_snapshot(snapshot: Dictionary) -> Dictionary:
	var presented_day := int(snapshot.get("day", 1))
	var presented_time := String(snapshot.get("time_label", "8:00 AM"))
	var completed_day := int(_last_workday_report.get("day", 0))
	if (
		int(snapshot.get("shift_phase", DepartmentSimulation.ShiftPhase.RUNNING))
		== DepartmentSimulation.ShiftPhase.REVIEW
		and completed_day > 0
		and completed_day == presented_day - 1
	):
		# Authority prepares tomorrow's 8:00 AM state before the closing review.
		# Keep the visible clock on the day the player is actually reviewing.
		presented_day = completed_day
		presented_time = _office_clock_label(DepartmentSimulation.SHIFT_END_MINUTE)
	return {"day": presented_day, "time_label": presented_time}


func _update_campus_world_bounds(snapshot: Dictionary) -> void:
	var campus := snapshot.get("campus_expansion", {}) as Dictionary
	var parcel := campus.get("parcel", {}) as Dictionary
	var parcel_owned := bool(parcel.get("owned", campus.get("parcel_owned", false)))
	var portfolio := snapshot.get("campus_portfolio", {}) as Dictionary
	var office_capacity := _office_capacity_from_snapshot(snapshot)
	var bounds_fingerprint_parts: Array = [
		office_capacity,
		parcel_owned,
		portfolio.get("parcels", []),
		_campus_worker_assignments,
		_campus_worker_pads,
	]
	if _office_storytelling != null:
		bounds_fingerprint_parts.append(_office_storytelling.visible_campus_footprints())
		bounds_fingerprint_parts.append(_office_storytelling.visible_campus_camera_aabb())
	var next_bounds_fingerprint := hash(bounds_fingerprint_parts)
	if next_bounds_fingerprint == _campus_bounds_fingerprint:
		return
	_campus_bounds_fingerprint = next_bounds_fingerprint
	var commissioned_bounds := BASE_CAMPUS_BOUNDS
	var camera_bounds := BASE_CAMPUS_BOUNDS if _simulation.continuous_economy_mode else office_camera_bounds(office_capacity)
	var navigation_footprint := Rect2()
	var navigation_footprints: Array[Rect2] = []
	var maximum_height := 4.0
	if _office_storytelling != null:
		for footprint: Rect2 in _office_storytelling.visible_campus_footprints():
			if footprint.size.x > 0.0 and footprint.size.y > 0.0:
				commissioned_bounds = commissioned_bounds.merge(footprint)
				camera_bounds = camera_bounds.merge(footprint)
		var presentation_aabb := _office_storytelling.visible_campus_camera_aabb()
		if presentation_aabb.size.y > 0.0:
			maximum_height = maxf(maximum_height, presentation_aabb.end.y)
	if parcel_owned:
		commissioned_bounds = commissioned_bounds.merge(
			CampusExpansionVisualScript.declared_footprint()
		)
		camera_bounds = camera_bounds.merge(CampusExpansionVisualScript.declared_footprint())
		navigation_footprint = CampusExpansionVisualScript.navigation_footprint(snapshot)
		navigation_footprints.append(navigation_footprint)
		var visual_bounds := CampusExpansionVisualScript.camera_bounds(snapshot)
		maximum_height = maxf(maximum_height, visual_bounds.end.y)
	var portfolio_parcels: Dictionary = {}
	var portfolio_parcel_value: Variant = portfolio.get("parcels", [])
	if portfolio_parcel_value is Dictionary:
		for raw_id: Variant in (portfolio_parcel_value as Dictionary):
			var record_value: Variant = (portfolio_parcel_value as Dictionary)[raw_id]
			if record_value is Dictionary:
				portfolio_parcels[StringName(String(raw_id))] = record_value
	elif portfolio_parcel_value is Array:
		for record_value: Variant in portfolio_parcel_value as Array:
			if record_value is Dictionary:
				var record := record_value as Dictionary
				portfolio_parcels[StringName(String(record.get("id", "")))] = record
	var has_owned_portfolio_parcel := false
	for portfolio_parcel in CampusPortfolioVisualScript.parcel_catalog():
		var parcel_id := StringName(String((portfolio_parcel as Dictionary).get("id", "")))
		var record := portfolio_parcels.get(parcel_id, {}) as Dictionary
		if not bool(record.get("owned", record.get("purchased", false))):
			continue
		has_owned_portfolio_parcel = true
		commissioned_bounds = commissioned_bounds.merge(
			CampusPortfolioVisualScript.declared_footprint(parcel_id)
		)
		camera_bounds = camera_bounds.merge(
			CampusPortfolioVisualScript.declared_footprint(parcel_id)
		)
	if has_owned_portfolio_parcel:
		for route: Rect2 in CampusPortfolioVisualScript.navigation_footprints(snapshot):
			navigation_footprints.append(route)
		var portfolio_bounds := CampusPortfolioVisualScript.camera_bounds(snapshot)
		maximum_height = maxf(maximum_height, portfolio_bounds.end.y)
	if not _campus_worker_assignments.is_empty():
		commissioned_bounds = commissioned_bounds.merge(campus_duty_commute_bounds())
		camera_bounds = camera_bounds.merge(campus_duty_commute_bounds())
	set_meta(&"commissioned_campus_bounds", commissioned_bounds)
	set_meta(&"active_office_camera_bounds", camera_bounds)
	set_meta(&"campus_navigation_footprint", navigation_footprint)
	set_meta(&"campus_navigation_footprints", navigation_footprints)
	if _office_storytelling != null:
		set_meta(
			&"campus_presentation",
			_office_storytelling.campus_presentation_snapshot(),
		)
	if _camera_controller != null:
		_camera_controller.set_overview_bounds(
			camera_bounds,
			maximum_height,
			CAMPUS_PRESENTATION_MARGIN_RATIO,
			FULL_OFFICE_OVERVIEW_SIZE if _simulation.continuous_economy_mode else office_overview_minimum_size(office_capacity),
		)


func _campus_presentation_state_fingerprint(snapshot: Dictionary) -> int:
	var facility_states: Array = []
	for facility_value in snapshot.get("facility_catalog", []):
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
	var expansion := snapshot.get("campus_expansion", {}) as Dictionary
	var portfolio := snapshot.get("campus_portfolio", {}) as Dictionary
	return hash([
		int(snapshot.get("day", 0)),
		int(snapshot.get("shift_phase", 0)),
		snapshot.get("owned_facilities", {}),
		snapshot.get("pinned_capital_plan_id", ""),
		facility_states,
		bool(expansion.get("parcel_owned", false)),
		bool(expansion.get("pod_owned", false)),
		bool(expansion.get("pod_operational", false)),
		int(portfolio.get("capital_spend_total_cents", 0)),
		portfolio.get("parcels", []),
		portfolio.get("projects", []),
	])


## Wrappers: the implementation lives in OfficeDialogueCoordinator (office_dialogue_coordinator.gd).

func _queue_character_dialogue(entry: Dictionary) -> bool:
	return _dialogue_coordinator._queue_character_dialogue(entry)


func _on_character_dialogue_presented(entry: Dictionary) -> void:
	_dialogue_coordinator._on_character_dialogue_presented(entry)


func _on_character_dialogue_dismissed(_entry_id: StringName) -> void:
	_dialogue_coordinator._on_character_dialogue_dismissed(_entry_id)


func _hold_clock_for_character_dialogue() -> void:
	_dialogue_coordinator._hold_clock_for_character_dialogue()


func _try_restore_character_dialogue_clock() -> void:
	_dialogue_coordinator._try_restore_character_dialogue_clock()


func _queue_character_dialogues(entries: Array[Dictionary]) -> int:
	return _dialogue_coordinator._queue_character_dialogues(entries)


func _character_dialogue_projection(snapshot: Dictionary) -> Dictionary:
	return _dialogue_coordinator._character_dialogue_projection(snapshot)


func _on_snapshot_changed(snapshot: Dictionary) -> void:
	_hen_social.observe(snapshot)
	_hen_social_workers = snapshot.get("workers", [])
	if _clock != null and _clock.is_advancing_tick_batch():
		_pending_simulation_presentation_snapshot = snapshot
		return
	_apply_snapshot_presentation(snapshot)


func _on_clock_tick_batch_completed(_tick_count: int) -> void:
	if not _pending_simulation_presentation_snapshot.is_empty():
		var latest := _pending_simulation_presentation_snapshot
		_pending_simulation_presentation_snapshot = {}
		_apply_snapshot_presentation(latest)
	# The heavy presentation read model may be throttled or delayed on Web, but
	# the visible clock must always describe the authoritative ticks just filed.
	_sync_authoritative_clock_display()
	_sync_authoritative_shift_objective_display()


func _apply_snapshot_presentation(snapshot: Dictionary) -> void:
	var presentation_started := Time.get_ticks_usec()
	_presentation_update_count += 1
	_last_presented_tick_revision = int(snapshot.get("authoritative_tick_revision", 0))
	var presented_day := int(snapshot.get("day", 1))
	if _dispatch_last_day < 0:
		_dispatch_last_day = presented_day
	elif presented_day != _dispatch_last_day:
		_dispatch_last_day = presented_day
		_clear_dispatch_mode(true)
	var routing_momentum := snapshot.get("routing_momentum", {}) as Dictionary
	_dispatch_momentum_chain = int(routing_momentum.get("chain", 0))
	if int(routing_momentum.get("golden_charges", 0)) > 0:
		_dispatch_reward_label = (
			"* GOLD #%04d" % int(routing_momentum.get("golden_target_claim_id", 0))
			if bool(routing_momentum.get("golden_target_bound", false)) else
			"* GOLD READY"
		)
	elif int(routing_momentum.get("peck_recharge_bank", 0)) > 0:
		_dispatch_reward_label = "PECK +1"
	elif bool(routing_momentum.get("pace_active", false)):
		_dispatch_reward_label = "PACE +15%"
	else:
		_dispatch_reward_label = ""
	if _routing_ui != null:
		var recommended_name := ""
		if not _dispatch_candidates.is_empty():
			recommended_name = String(_dispatch_candidates[0].get("worker_name", ""))
		_routing_ui.set_dispatch_state(
			_dispatch_lane,
			_dispatch_momentum_chain,
			recommended_name,
			_dispatch_reward_label,
			_dispatch_file_preview,
		)
	var dialogue_projection := _character_dialogue_projection(snapshot)
	if not _character_dialogue_previous_snapshot.is_empty():
		_queue_character_dialogues(
			CharacterDialogueCatalogScript.beats_for_snapshot(
				_character_dialogue_previous_snapshot,
				dialogue_projection,
			)
		)
	_character_dialogue_previous_snapshot = dialogue_projection
	var active_snapshot := _snapshot_with_active_workers(snapshot)
	var scene_started := Time.get_ticks_usec()
	_apply_office_capacity_visibility(_office_capacity_from_snapshot(snapshot))
	_reconcile_worker_views(snapshot)
	if _management_presence != null:
		var operations := snapshot.get("operations", {}) as Dictionary
		_management_presence.apply_manager_roster(operations.get("manager_roster", []) as Array)
	var duties_started := Time.get_ticks_usec()
	_sync_campus_worker_duties(snapshot)
	_refresh_workstation_nameplates(snapshot)
	var atmosphere_started := Time.get_ticks_usec()
	_update_lighting(snapshot)
	if _office_atmosphere != null:
		_office_atmosphere.update_from_snapshot(active_snapshot)
	if _audio_director != null:
		_audio_director.update_from_snapshot(active_snapshot)
	var story_started := Time.get_ticks_usec()
	var campus_started := story_started
	if _office_storytelling != null:
		# Campus presentation is applied immediately below with its authored teaser
		# options; skip the default rebuild here. The campus filing changes on
		# purchases and planning beats, not every worker-progress tick, so coalesce
		# unchanged presentation work while keeping live clutch signage immediate.
		_office_storytelling.apply_snapshot(active_snapshot, false, _simulation.cost_probe)
		campus_started = Time.get_ticks_usec()
		var campus_fingerprint := _campus_presentation_state_fingerprint(snapshot)
		var campus_now_msec := Time.get_ticks_msec()
		if (
			campus_fingerprint != _campus_presentation_fingerprint
			or campus_now_msec >= _next_campus_presentation_refresh_msec
		):
			_campus_presentation_fingerprint = campus_fingerprint
			_next_campus_presentation_refresh_msec = (
				campus_now_msec + CAMPUS_PRESENTATION_REFRESH_MSEC
			)
			_office_storytelling.update_campus_presentation(
				active_snapshot,
				{
					# Day 1 already teases the next perch inside the bureau. Beginning
					# on Day 2, show at most one physical capital hint one shift before
					# its unchanged economic gate.
					"show_next_teaser": int(snapshot.get("day", 1)) >= 2,
					"teaser_window_days": 1,
				},
			)
	var bounds_started := Time.get_ticks_usec()
	_update_campus_world_bounds(snapshot)
	var feedback_started := Time.get_ticks_usec()
	if _workstation_feedback != null:
		_workstation_feedback.apply_snapshot(_workstation_visual_snapshot(active_snapshot))
	var surfaces_started := Time.get_ticks_usec()
	_refresh_visible_management_surfaces(snapshot)
	var routing_started := Time.get_ticks_usec()
	if _routing_ui != null:
		_routing_ui.apply_snapshot(_routing_visual_snapshot(active_snapshot))
	var coach_started := Time.get_ticks_usec()
	_refresh_priority_peck_precision_focus(snapshot)
	_update_break_even_milestone(snapshot)
	if _flockwatch_open:
		_refresh_flockwatch_navigation(snapshot)
	elif _flockwatch_navigation != null:
		_flockwatch_navigation.apply_accessibility_snapshot(snapshot)
		_flockwatch_navigation.set_first_clutch_active(false)
	if _flockwatch_navigation != null:
		_flockwatch_navigation.set_scheduled_hidden_pages(_scheduled_flockwatch_hidden_pages())
	var snapshot_day := int(snapshot.get("day", presented_day))
	if snapshot_day > _last_reviewed_day and _management_presence != null:
		_last_reviewed_day = snapshot_day
		if _office_atmosphere != null:
			_office_atmosphere.pulse_farmer_review()
		_management_presence.play_review()
		if _camera_controller != null:
			_camera_controller.focus_point(_management_presence.review_focus_point(), "FARMER INSPECTION", 0.85)
	var display_clock := _clock_stamp_for_snapshot(snapshot)
	_update_shift_clock_copy(
		int(display_clock.get("day", snapshot_day)),
		String(display_clock.get("time_label", "")),
	)
	_authoritative_revenue_cents = int(snapshot.get("revenue_cents", 0))
	var available_to_display := maxi(0, _authoritative_revenue_cents - _pending_collection_cents)
	if _displayed_revenue_cents < 0:
		_displayed_revenue_cents = available_to_display
		_fund_visual_target_cents = available_to_display
	if _fund_counter_active:
		if available_to_display != _fund_visual_target_cents:
			_tween_fund_to(available_to_display)
	else:
		_displayed_revenue_cents = available_to_display
		_fund_visual_target_cents = available_to_display
		_update_fund_label()
	var eggs_today := int(snapshot.get("eggs_today", 0))
	var quota_target := maxi(1, int(snapshot.get("quota_target", 1)))
	_quota_progress.max_value = quota_target
	_quota_progress.value = mini(eggs_today, quota_target)
	_quota_progress_label.text = "QUOTA  ·  %d / %d" % [eggs_today, quota_target]
	var eggs_remaining := maxi(0, quota_target - eggs_today)
	var quota_accessible := (
		"Shift quota met: %d of %d eggs laid. Flockwatch score goals are tracked separately."
		% [eggs_today, quota_target]
		if eggs_remaining == 0 else
		"Shift quota: %d of %d eggs laid; %d remaining. This operating target is separate from Flockwatch score goals, which may be higher." % [
			eggs_today,
			quota_target,
			eggs_remaining,
		]
	)
	_quota_progress.tooltip_text = quota_accessible
	_quota_progress.accessibility_name = quota_accessible
	_quota_progress_label.tooltip_text = quota_accessible
	_quota_progress_label.accessibility_name = quota_accessible
	# _shift_egg_goal_label is the secondary payoff counter; the pulse presenter
	# owns its copy. Writing the quota here left it describing the wrong goal.
	if _shift_goal_status_icon != null:
		_shift_goal_status_icon.tooltip_text = quota_accessible
		_shift_goal_status_icon.set_meta("accessible_text", quota_accessible)
	if _shift_goal_status_host != null:
		_shift_goal_status_host.set_meta("accessible_text", quota_accessible)
		_shift_goal_status_host.set_meta("laid", eggs_today)
		_shift_goal_status_host.set_meta("target", quota_target)
		_shift_goal_status_host.set_meta("remaining", eggs_remaining)
	var quality_streak := int(snapshot.get("quality_streak", 0))
	var reward_ladder := _clutch_reward_ladder_snapshot(quality_streak)
	var packing_status := snapshot.get("packing_contract", {}) as Dictionary
	if bool(packing_status.get("enabled", false)):
		_quality_streak_label.text = "×%d" % quality_streak
		_quality_streak_label.tooltip_text = "%s\n%s" % [
			"Sound and golden eggs fill the Packing Annex carton. The sixth pays $%.2f at annex level %d."
			% [
				float(packing_status.get("next_carton_bonus_cents", 0)) / 100.0,
				int(packing_status.get("level", 0)),
			],
			String(reward_ladder.get("accessible_text", "")),
		]
	else:
		_quality_streak_label.text = "×%d" % quality_streak
		_quality_streak_label.tooltip_text = String(reward_ladder.get(
			"accessible_text",
			"Consecutive sound or golden eggs increase the clean-clutch credit.",
		))
	_quality_streak_label.accessibility_name = _quality_streak_label.tooltip_text
	_quality_streak_label.set_meta("reward_ladder", reward_ladder.duplicate(true))
	_set_hud_font_color(
		_quality_streak_label,
		Color("f4cd66")
		if quality_streak >= 4 or int(packing_status.get("carton_progress", 0)) >= 5 else
		Color("9ccfc2")
	)
	# The Today filing owns the complete quality ledger. Keep the live rail quiet
	# until the streak or Packing Annex state is actionable.
	_quality_streak_label.visible = (
		quality_streak > 0
		or int(packing_status.get("carton_progress", 0)) > 0
	)
	var policy_started := Time.get_ticks_usec()
	var active_directive := snapshot.get("active_directive", {}) as Dictionary
	var directive_text := (
		"POLICY  ·  %s" % String(active_directive.get("short_name", "UNSET"))
		if not active_directive.is_empty() else
		"POLICY  ·  BRIEFING DUE"
	)
	var directive_compact_text := (
		String(active_directive.get("short_name", "BRIEFING"))
		if not active_directive.is_empty() else
		"BRIEFING"
	)
	var directive_icon_kind := _live_policy_icon(StringName(active_directive.get("id", &"")))
	var labor_tooltip := ""
	var active_compact := snapshot.get("flock_compact", {}) as Dictionary
	var work_to_rule := snapshot.get("work_to_rule", {}) as Dictionary
	if bool(work_to_rule.get("active", false)):
		directive_text = "WORK-TO-RULE ACTIVE"
		directive_compact_text = "WORK-TO-RULE"
		directive_icon_kind = &"pause"
		labor_tooltip = "The flock is following every written step; output is slower and shells are safer."
	elif not active_compact.is_empty():
		directive_text = "COMPACT %s" % String(active_compact.get("status", "active")).to_upper()
		directive_compact_text = "COMPACT"
		directive_icon_kind = &"compact"
		labor_tooltip = "%s: %s" % [
			String(active_compact.get("compact_name", "Binding flock compact")),
			String(active_compact.get("condition", "Closing ledger decides fulfillment.")),
		]
	elif bool(work_to_rule.get("scheduled", false)):
		directive_text = "FLOCK ACTION FILED"
		directive_compact_text = "ACTION FILED"
		directive_icon_kind = &"pause"
		labor_tooltip = "A work-to-rule shift is scheduled for Day %d." % int(work_to_rule.get("day", 0))
	_directive_badge.set_meta("full_text", directive_text)
	_directive_badge.set_meta("compact_text", directive_compact_text)
	_directive_badge.set_meta("semantic_icon", String(directive_icon_kind))
	var directive_accent := _live_policy_accent(directive_icon_kind)
	_set_hud_font_color(_directive_badge, directive_accent)
	if _directive_badge_icon != null:
		_directive_badge_icon.configure(
			directive_icon_kind,
			directive_accent,
		)
		_directive_badge_icon.set_meta("semantic_icon", String(directive_icon_kind))
	_apply_live_policy_scale(float(_player_preferences.get("ui_scale", 1.0)))
	_directive_badge.tooltip_text = String(active_directive.get(
		"preview",
		"Choose a morning policy to begin the shift.",
	))
	if not labor_tooltip.is_empty():
		_directive_badge.tooltip_text += "\n%s" % labor_tooltip
	if _directive_badge_icon != null:
		# Outside inspection only the icon shows, so it carries the full terms.
		_directive_badge_icon.tooltip_text = "%s\n%s" % [
			String(active_directive.get("name", directive_text)).to_upper(),
			_directive_badge.tooltip_text,
		]
	var exact_policy_name := String(active_directive.get(
		"name",
		directive_text.replace("  ·  ", " "),
	))
	_directive_badge.accessibility_name = "%s. %s" % [
		exact_policy_name,
		_directive_badge.tooltip_text,
	]
	_directive_badge.set_meta("accessible_text", _directive_badge.accessibility_name)
	if _directive_badge_host != null:
		_directive_badge_host.set_meta("full_text", directive_text)
		_directive_badge_host.set_meta("compact_text", directive_compact_text)
		_directive_badge_host.set_meta("semantic_icon", String(directive_icon_kind))
		_directive_badge_host.set_meta("accessible_text", _directive_badge.accessibility_name)
	var overdue_claims := int(snapshot.get("overdue_claims", (snapshot.get("routing", {}) as Dictionary).get("overdue_total", 0)))
	var ledger_started := Time.get_ticks_usec()
	_today_workload_label.text = "WORKLOAD · %d / %d LIVE · %d OVERDUE · %d TURNED AWAY" % [
		int(snapshot.get("claims_outstanding", snapshot.get("claims_waiting", 0))),
		int(snapshot.get("claim_capacity", 18)),
		overdue_claims,
		int(snapshot.get("intake_rejections_today", 0)),
	]
	_today_workload_label.tooltip_text = (
		"Live files against current intake capacity, including overdue files and files turned away today."
	)
	_today_clutch_label.text = "CLUTCH · %d / %d TODAY · %d CAREER EGGS" % [
		int(snapshot.get("eggs_today", 0)),
		int(snapshot.get("quota_target", 0)),
		int(snapshot.get("eggs_total", 0)),
	]
	_today_clutch_label.tooltip_text = (
		"Today's gathered eggs against the clutch target, followed by the career egg total."
	)

	var morale_total := 0.0
	var worker_data: Array = active_snapshot.get("workers", [])
	for worker_snapshot in worker_data:
		morale_total += float(worker_snapshot["morale"])
		var worker_id := int(worker_snapshot["id"])
		if _worker_views.has(worker_id):
			_worker_views[worker_id].apply_snapshot(worker_snapshot)
	_today_flock_label.text = "FLOCK · %d%% SPIRITS · %d%% UNITY RISK" % [
		int(morale_total / maxf(1.0, float(worker_data.size()))),
		int(snapshot.get("solidarity", 0)),
	]
	_today_flock_label.tooltip_text = (
		"Average flock morale and the current unity pressure behind labor petitions."
	)
	var economic_briefing := snapshot.get("economic_briefing", {}) as Dictionary
	var economic_cash := economic_briefing.get("cash", {}) as Dictionary
	var spendable_cents := int(economic_cash.get(
		"spendable_fund_cents",
		snapshot.get("spendable_fund_cents", 0),
	))
	var secured_margin_cents := int(economic_cash.get("secured_operating_margin_cents", 0))
	var break_even_remaining_cents := int(economic_cash.get("break_even_remaining_cents", 0))
	_today_ledger_label.text = (
		"LEDGER · FUND $%.2f · RESERVED $%.2f · FREE $%.2f\n"
		+ "NET %s · NEED $%.2f · STANDING %d · %d%% FARMER FAVOR · %d%% COOP OBEDIENCE"
	) % [
		float(int(economic_cash.get(
			"feed_fund_cents",
			snapshot.get("revenue_cents", 0),
		))) / 100.0,
		float(int(economic_cash.get(
			"protected_reserve_cents",
			snapshot.get("protected_reserve_cents", 0),
		))) / 100.0,
		float(spendable_cents) / 100.0,
		_signed_flockwatch_currency(secured_margin_cents),
		float(break_even_remaining_cents) / 100.0,
		int(snapshot.get("market_contract_standing", 0)),
		int(snapshot.get("executive_confidence", 0)),
		int(snapshot.get("compliance", 0)),
	]
	_today_ledger_label.tooltip_text = (
		"Feed Fund minus protected payroll, feed, upkeep, breach, arrears, and debt "
		+ "equals discretionary money. Secured net is credited income minus today's complete "
		+ "filed operating cost; NEED is the remaining credit required to break even. "
		+ "Open Capital for the exact run rate, market, "
		+ "bottleneck, five-close trend, resource map, and recovery file."
	)
	_sync_flockwatch_glance(
		_today_workload_glance,
		_today_workload_label,
		"%d / %d\n%d LATE" % [
			int(snapshot.get("claims_outstanding", snapshot.get("claims_waiting", 0))),
			int(snapshot.get("claim_capacity", 18)),
			overdue_claims,
		],
		Color("f0aa95") if overdue_claims > 0 else Color("dce7e8"),
	)
	_sync_flockwatch_glance(
		_today_clutch_glance,
		_today_clutch_label,
		"%d / %d\n%d TOTAL" % [
			int(snapshot.get("eggs_today", 0)),
			int(snapshot.get("quota_target", 0)),
			int(snapshot.get("eggs_total", 0)),
		],
		Color("dce7e8"),
	)
	var average_morale := int(morale_total / maxf(1.0, float(worker_data.size())))
	_sync_flockwatch_glance(
		_today_flock_glance,
		_today_flock_label,
		"%d%%\nRISK %d" % [
			average_morale,
			int(snapshot.get("solidarity", 0)),
		],
		Color("f0aa95") if int(snapshot.get("solidarity", 0)) >= 45 else Color("dce7e8"),
	)
	_sync_flockwatch_glance(
		_today_cash_glance,
		_today_ledger_label,
		"FREE $%s\nNET %s" % [
			_compact_flockwatch_currency(spendable_cents),
			_signed_flockwatch_currency(secured_margin_cents),
		],
		Color("f0aa95") if secured_margin_cents < 0 else Color("73b5a7"),
	)
	_today_cash_glance.set_meta("spendable_fund_cents", spendable_cents)
	_today_cash_glance.set_meta("secured_operating_margin_cents", secured_margin_cents)
	_today_cash_glance.set_meta("break_even_remaining_cents", break_even_remaining_cents)
	_today_cash_glance.set_meta(
		"margin_state",
		&"deficit" if secured_margin_cents < 0 else &"cleared",
	)
	var case_docket := snapshot.get("case_docket", {}) as Dictionary
	var active_precedents: Array[Dictionary] = []
	for precedent_value: Variant in case_docket.get("active_precedents", []):
		if precedent_value is Dictionary:
			active_precedents.append((precedent_value as Dictionary).duplicate(true))
	if active_precedents.is_empty():
		var legacy_active_precedent := case_docket.get("active_precedent", {}) as Dictionary
		if not legacy_active_precedent.is_empty():
			active_precedents.append(legacy_active_precedent.duplicate(true))
	var pivot_mastery := case_docket.get("pivot_mastery", {}) as Dictionary
	var pivot_mastered_count := int(pivot_mastery.get("mastered_count", 0))
	var pivot_total_count := int(pivot_mastery.get("total_count", 3))
	_today_precedent_label.visible = not active_precedents.is_empty() or pivot_mastered_count > 0
	if _today_precedent_label.visible:
		var precedent_lines: Array[String] = []
		var precedent_tooltips: Array[String] = []
		if pivot_mastered_count > 0:
			precedent_lines.append("ADAPTIVE CASEWORK · %d / %d PAIRS%s" % [
				pivot_mastered_count,
				pivot_total_count,
				" · COMMENDATION FILED" if bool(pivot_mastery.get("complete", false)) else "",
			])
		if active_precedents.size() > 1:
			precedent_lines.append("OPEN PRECEDENTS · %d" % active_precedents.size())
		for active_precedent: Dictionary in active_precedents:
			precedent_lines.append("%s%s // %s · %s" % [
				"OPEN PRECEDENT · " if active_precedents.size() == 1 else "- ",
				String(active_precedent.get("strategy_label", "PIVOT OPPORTUNITY")),
				String(active_precedent.get("target_label", "NEXT RELATED CASE")),
				String(active_precedent.get("summary", "A prior response changes the next related case.")),
			])
			precedent_tooltips.append("Day %d / %s" % [
				int(active_precedent.get("source_day", 0)),
				String(active_precedent.get("source_summary", "incident response")),
			])
		_today_precedent_label.text = "\n".join(precedent_lines)
		_today_precedent_label.tooltip_text = "Master each pair by filing its highlighted pivot."
		if not precedent_tooltips.is_empty():
			_today_precedent_label.tooltip_text += (
				" Open until each next related case. " + "; ".join(precedent_tooltips)
			)
	else:
		_today_precedent_label.text = ""
		_today_precedent_label.tooltip_text = ""

	var controls_started := Time.get_ticks_usec()
	var overtime_active := bool(snapshot.get("overtime_enabled", false))
	_overtime_button.text = "%s  [%s]" % [
		"END AFTER-HOURS PECKING" if overtime_active else "ENABLE AFTER-HOURS PECKING",
		_action_hint(&"toggle_overtime"),
	]
	_overtime_button.button_pressed = overtime_active
	var shift_phase := int(snapshot.get("shift_phase", DepartmentSimulation.ShiftPhase.RUNNING))
	var shift_running := shift_phase == DepartmentSimulation.ShiftPhase.RUNNING
	if _routing_ui != null:
		_routing_ui.set_peck_assist_clock_running(_clock.speed_index > 0)
	# Reuse the clock's settled read model. An exact snapshot here rebuilds all
	# management projections and invalidates the live cache on every tick.
	_refresh_floor_input_context(snapshot)
	_overtime_button.disabled = not shift_running or _feed_party_active
	_overtime_button.visible = _feature_introduced(&"overtime")
	_feed_button.visible = _feature_introduced(&"feed_party")

	var fund_cents := int(snapshot.get("revenue_cents", 0))
	var spendable_fund_cents := int(snapshot.get("spendable_fund_cents", fund_cents))
	var feed_used := bool(snapshot.get("feed_party_used_today", false))
	if not shift_running:
		_feed_button.text = "FEED PARTY UNAVAILABLE DURING REVIEW"
		_feed_button.disabled = true
	elif _feed_party_active:
		_feed_button.text = "FEED PARTY IN PROGRESS"
		_feed_button.disabled = true
	elif feed_used:
		_feed_button.text = "FEED PARTY USED THIS SHIFT"
		_feed_button.disabled = true
	else:
		_feed_button.text = "FUND FEED PARTY  ($20)  [%s]" % _action_hint(&"fund_feed_party")
		_feed_button.disabled = spendable_fund_cents < 2000

	for upgrade_value in snapshot.get("upgrade_catalog", []):
		var upgrade := upgrade_value as Dictionary
		var upgrade_id := StringName(upgrade.get("id", &""))
		var button: Button = _upgrade_buttons.get(upgrade_id)
		if button == null:
			continue
		var level := int(upgrade.get("level", 0))
		var max_level := int(upgrade.get("max_level", 5))
		var cost := int(upgrade.get("cost_cents", 0))
		var maxed := bool(upgrade.get("maxed", false))
		var benefit_names := {&"peckwork_tools": "TOOLS · FASTER WORK", &"shell_lamp": "LAMP · SAFER SHELLS", &"nest_cushion": "CUSHION · LESS STRAIN"}
		button.text = "%s · %d/%d\n%s" % [
			String(benefit_names.get(upgrade_id, upgrade.get("short_name", "UPGRADE"))), level, max_level,
			("FULLY APPROVED" if maxed else "$%.2f · $%.2f %s" % [cost / 100.0, absf(float(spendable_fund_cents - cost)) / 100.0, "LEFT" if spendable_fund_cents >= cost else "SHORT"]),
		]
		button.disabled = maxed or spendable_fund_cents < cost
		button.tooltip_text = "%s\n%s\n%s\nSpends the fund now; changes future work rates or odds, not a guaranteed result." % [
			String(upgrade.get("name", "")),
			String(upgrade.get("description", "")),
			_upgrade_effect_comparison(upgrade_id, level + 1) if not maxed else "MAXIMUM LEVEL",
		]
	_refresh_upgrade_disclosure(snapshot)
	_update_flockwatch_toggle(snapshot)
	var goals_started := Time.get_ticks_usec()
	_update_flock_labor_label(snapshot)
	_update_records_archive_summary(snapshot)
	_update_guidance(snapshot)
	var pulse_started := Time.get_ticks_usec()
	var finish_started := Time.get_ticks_usec()
	_publish_web_diagnostic_state(snapshot)
	_snapshot_presentation_usec = Time.get_ticks_usec() - presentation_started

	_snapshot_presentation_timing = {
		"presentation_usec": scene_started - presentation_started,
		"scene_usec": routing_started - scene_started,
		"roster_usec": duties_started - scene_started,
		"duties_usec": atmosphere_started - duties_started,
		"atmosphere_usec": story_started - atmosphere_started,
		"story_usec": bounds_started - story_started,
		"story_live_usec": campus_started - story_started,
		"campus_usec": bounds_started - campus_started,
		"bounds_usec": feedback_started - bounds_started,
		"feedback_usec": surfaces_started - feedback_started,
		"surfaces_usec": routing_started - surfaces_started,
		"routing_usec": coach_started - routing_started,
		"coach_usec": policy_started - coach_started,
		"policy_usec": ledger_started - policy_started,
		"ledger_usec": controls_started - ledger_started,
		"controls_usec": goals_started - controls_started,
		"goals_usec": pulse_started - goals_started,
		"pulse_usec": finish_started - pulse_started,
		"finish_usec": Time.get_ticks_usec() - finish_started,
	}


func _refresh_visible_management_surfaces(
	snapshot: Dictionary,
	_force_legacy_hidden_refresh: bool = false
) -> void:
	# Full-screen planners receive a fresh snapshot when opened. While hidden,
	# rebuilding their card trees on every accelerated tick creates allocations
	# the player can neither see nor act on.
	var active_filing := (
		_flockwatch_navigation.current_page_id()
		if _flockwatch_navigation != null else
		FlockwatchNavigation.PAGE_TODAY
	)
	var staffing_filing_visible := (
		_flockwatch_open
		and active_filing in [
			FlockwatchNavigation.PAGE_FLOCK,
			FlockwatchNavigation.PAGE_OPERATIONS,
			FlockwatchNavigation.PAGE_CAPITAL,
			FlockwatchNavigation.PAGE_GOVERNANCE_RECORDS,
		]
	)
	var staffing_fingerprint := _staffing_presentation_state_fingerprint(snapshot)
	var staffing_semantics_changed := (
		staffing_fingerprint != _staffing_presentation_fingerprint
	)
	if _staffing_ui != null and (staffing_filing_visible or staffing_semantics_changed):
		_staffing_ui.apply_snapshot(snapshot)
		_staffing_presentation_fingerprint = staffing_fingerprint
	if (
		_economic_briefing_ui != null
		and _flockwatch_open
		and active_filing == FlockwatchNavigation.PAGE_CAPITAL
	):
		_economic_briefing_ui.apply_snapshot(snapshot)
	if (
		_capital_blueprint_ui != null
		and _capital_blueprint_ui.visible
		and _capital_blueprint_ui.has_method("apply_snapshot")
	):
		_capital_blueprint_ui.call("apply_snapshot", snapshot)
	if _campus_expansion_ui != null and _campus_expansion_ui.visible:
		_campus_expansion_ui.call("set_snapshot", snapshot)
	if _campus_portfolio_ui != null and _campus_portfolio_ui.visible:
		_campus_portfolio_ui.call("apply_snapshot", snapshot)
	if _pecking_order_ui != null and _pecking_order_ui.is_visible_in_tree():
		_pecking_order_ui.call("apply_snapshot", snapshot)


func _initialize_management_surfaces(snapshot: Dictionary) -> void:
	# Build stable action nodes once behind the campaign title so filters and
	# accessibility retain node identity. Subsequent ticks use visibility gates.
	if _staffing_ui != null:
		_staffing_ui.apply_snapshot(snapshot)
		_staffing_presentation_fingerprint = _staffing_presentation_state_fingerprint(snapshot)
	if _economic_briefing_ui != null:
		_economic_briefing_ui.apply_snapshot(snapshot)
	if _capital_blueprint_ui != null:
		_capital_blueprint_ui.call("apply_snapshot", snapshot)
	if _campus_expansion_ui != null:
		_campus_expansion_ui.call("set_snapshot", snapshot)
	if _campus_portfolio_ui != null:
		_campus_portfolio_ui.call("apply_snapshot", snapshot)
	if _pecking_order_ui != null:
		_pecking_order_ui.call("apply_snapshot", snapshot)


func _staffing_presentation_state_fingerprint(snapshot: Dictionary) -> int:
	var capacity := snapshot.get("capacity_upgrade", {}) as Dictionary
	var pending := snapshot.get("pending_decision", {}) as Dictionary
	return hash([
		bool(snapshot.get("staffing_planning_open", false)),
		int(snapshot.get("shift_phase", 0)),
		String(snapshot.get("pending_decision_kind", pending.get("kind", ""))),
		int(snapshot.get("active_staff_count", 0)),
		int(snapshot.get("office_capacity", 0)),
		int(capacity.get("next_capacity", 0)),
		bool(capacity.get("can_purchase", capacity.get("available", false))),
		String(capacity.get("reason", "")),
		snapshot.get("last_staffing_action", {}),
		snapshot.get("internship_program", {}),
	])


func _refresh_upgrade_disclosure(snapshot: Dictionary) -> void:
	if _upgrade_disclosure_toggle == null:
		return
	var ready_count := 0
	var complete_count := 0
	var file_count := 0
	for upgrade_value: Variant in snapshot.get("upgrade_catalog", []):
		if not upgrade_value is Dictionary:
			continue
		var upgrade := upgrade_value as Dictionary
		var upgrade_id := StringName(String(upgrade.get("id", "")))
		var button: Button = _upgrade_buttons.get(upgrade_id)
		if button == null:
			continue
		file_count += 1
		if bool(upgrade.get("maxed", false)):
			complete_count += 1
		elif not button.disabled:
			ready_count += 1
	_upgrade_disclosure_toggle.set_summary(
		"%d READY" % ready_count if ready_count > 0 else "%d FILES" % file_count,
		"Desk requisitions: %d total, %d ready, %d complete." % [
			file_count,
			ready_count,
			complete_count,
		],
	)
	var actionable := ready_count > 0
	if actionable and not _had_actionable_upgrade:
		_upgrade_disclosure_toggle.set_expanded(true, false)
	_had_actionable_upgrade = actionable


func _refresh_flockwatch_navigation(snapshot: Dictionary) -> void:
	if _flockwatch_navigation == null:
		return
	# Flockwatch owns the one defensive deep copy it retains. This wrapper only
	# adds top-level presentation keys, so a shallow copy avoids duplicating the
	# complete economy twice whenever the visible ledger refreshes.
	var presentation := snapshot.duplicate()
	presentation["first_clutch_active"] = false
	presentation["flockwatch_relevance"] = {
		&"operations": true,
		&"capital": true,
		&"governance_records": true,
	}
	presentation["pause_context"] = _pause_context_state()
	_flockwatch_navigation.apply_snapshot(presentation)


func _on_worker_workstation_presence_changed(worker_id: int, is_present: bool) -> void:
	_simulation.set_worker_at_workstation(worker_id, is_present)


func _on_egg_laid(
	worker_id: int,
	quality: StringName,
	value_cents: int,
	claim_id: int = -1,
	priority_credit_cents: int = -1
) -> void:
	var probe_started := _simulation.cost_probe.begin()
	var worker_view: ChickenView = _worker_views.get(worker_id) as ChickenView
	if worker_view == null or not is_instance_valid(worker_view) or not worker_view.is_seated_at_workstation():
		push_error("Blocked egg spawn for worker %d because the hen is not seated at her workstation." % worker_id)
		return
	# The simulation has now completed the exact assisted active claim. Record this
	# before the existing egg checkpoint; the physical presentation callback below
	# is still required before the induction can celebrate completion.
	_eggs_in_flight_by_worker[worker_id] = int(_eggs_in_flight_by_worker.get(worker_id, 0)) + 1
	_queue_collection_claim(worker_id, claim_id)
	if _workstation_feedback != null:
		_workstation_feedback.pulse_completion(worker_id, quality)
	if not _upgrade_demonstration.is_empty() and not _upgrade_demonstration.has("claim_id") and claim_id >= 0:
		_upgrade_demonstration["claim_id"] = claim_id
		_upgrade_demonstration["worker_id"] = worker_id
	var presentation_cash_cents := _immediate_cash_for_completed_egg(
		claim_id,
		quality,
		value_cents,
	)
	_collection_cash_by_claim_id[claim_id] = presentation_cash_cents
	_collection_stocked_by_claim_id[claim_id] = presentation_cash_cents == 0 and quality in [
		&"sound", &"golden",
	]
	_pending_collection_cents += presentation_cash_cents
	_begin_egg_journey_receipt(
		worker_id,
		claim_id,
		quality,
		value_cents,
		presentation_cash_cents,
		priority_credit_cents,
	)
	var egg := MeshInstance3D.new()
	egg.name = "Egg_%s_%d" % [quality, Time.get_ticks_msec()]
	egg.mesh = ProceduralPrimitiveCache.sphere(0.5, 1.0, 18, 10)
	egg.scale = Vector3(0.32, 0.43, 0.32)
	egg.position = _egg_layer.to_local(worker_view.egg_lay_origin_global())
	var egg_color := Color("e9e2c8")
	if quality == &"cracked":
		egg_color = Color("b98f7b")
	elif quality == &"golden":
		egg_color = Color("f4c95d")
	egg.material_override = _material(egg_color)
	_egg_layer.add_child(egg)
	_spawn_egg_vfx(egg.position, quality, worker_id)
	if _office_atmosphere != null:
		_office_atmosphere.pulse_egg_laid(worker_view.egg_lay_origin_global(), quality)
	# The reaction and cause receipt describe the same completed egg. Build its
	# exact production counters without rebuilding unrelated management catalogs.
	var after_snapshot := _simulation.production_reaction_snapshot()
	var worker_after := _worker_record(after_snapshot, worker_id)
	var lifetime_eggs := int(worker_after.get("eggs_laid", 0))
	if int(_upgrade_demonstration.get("claim_id", -2)) == claim_id:
		_hen_bark(worker_view, "NEW KIT, FIRST EGG!", &"team")
	elif lifetime_eggs in [10, 25, 50, 100]:
		_hen_bark(worker_view, "THAT'S MY %dTH EGG!" % lifetime_eggs, &"success")
	else:
		_hen_bark(worker_view,
			"GOLDEN FILE!" if quality == &"golden" else "NEEDS REWORK." if quality == &"cracked" else "CLEAN SHELL!",
			&"success" if quality in [&"sound", &"golden"] else &"risk",
		)

	var streak := _simulation.quality_streak
	var streak_bonus := _simulation.last_streak_bonus_cents
	var collection_animated := false
	if _office_storytelling != null:
		collection_animated = _office_storytelling.animate_egg_collection(
			egg, worker_id, quality, true, value_cents, streak_bonus
		)
	if not collection_animated:
		var tween := _presentation_tween()
		tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(egg, "position", Vector3(9.4, 1.25, -6.85), 1.45)
		tween.parallel().tween_property(egg, "rotation_degrees:y", 540.0, 1.45)
		tween.tween_callback(_on_egg_graded.bind(
			worker_id, quality, value_cents, streak_bonus, egg.global_position
		))
		tween.tween_interval(0.18)
		tween.tween_callback(_on_egg_reached_presentation.bind(
			worker_id, quality, value_cents, streak_bonus
		))
		tween.tween_callback(egg.queue_free)
	if quality == &"cracked":
		_ticker_label.text = "CRACKED EGG ENTERED GRADING  ·  clean-clutch chain broken"
	else:
		var attention_suffix := (
			"  ·  PRIORITY CHARGE RETURNS AT FARMER"
			if priority_credit_cents > 0 else
			""
		)
		_ticker_label.text = "%s EGG ENTERED GRADING  ·  CLEAN CLUTCH ×%d%s" % [
			String(quality).to_upper(), streak, attention_suffix,
		]
		if _quality_streak_label != null:
			var streak_tween := _presentation_tween()
			_quality_streak_label.modulate = Color("ffe39a")
			streak_tween.tween_property(_quality_streak_label, "modulate", Color.WHITE, 0.65)

	_simulation.cost_probe.finish(&"egg_laid", probe_started)


func _immediate_cash_for_completed_egg(
	claim_id: int,
	quality: StringName,
	value_cents: int,
) -> int:
	if quality == &"cracked":
		return maxi(0, value_cents)
	# Egg completion is a high-frequency production event. Reading the focused
	# dispatch projection avoids rebuilding the entire authoritative economy for
	# a boolean and a handful of refrigerated lots.
	var dispatch := _simulation.farmgate_dispatch_snapshot()
	if not bool(dispatch.get("enabled", false)):
		return maxi(0, value_cents)
	for lot_value: Variant in dispatch.get("lots", []):
		if lot_value is Dictionary and int((lot_value as Dictionary).get("claim_id", -2)) == claim_id:
			return 0
	# A completed sound/golden egg that is absent from a commissioned cold store
	# used the authoritative 90% overflow pickup. Mirror that exact half-up amount
	# so the Feed Fund animation never invents the missing ten percent.
	return (maxi(0, value_cents) * 9_000 + 5_000) / 10_000


func _on_management_context_hover_changed(
	worker_id: int,
	context_id: StringName,
	hovered: bool,
) -> void:
	if context_id not in [&"work_progress", &"equipment", &"hen_intent"] or _workstation_feedback == null:
		return
	if hovered and _blocking_management_surface_open():
		return
	_workstation_feedback.set_work_progress_hover(worker_id if hovered else -1)
	if hovered:
		_context_hover_previous = _ticker_label.text
		# Hover copy needs only the current name, not an exact economic snapshot.
		# Read by ID so desk moves and renamed/restored hens remain correct.
		var worker_name := "HEN"
		if context_id == &"hen_intent":
			for worker in _simulation.workers:
				if worker.id == worker_id:
					worker_name = worker.display_name
					break
		_context_hover_copy = "VIEW UPGRADES" if context_id == &"equipment" else "HELP %s" % worker_name.to_upper() if context_id == &"hen_intent" else "VIEW FILE"
		_ticker_label.text = _context_hover_copy
	elif _ticker_label.text == _context_hover_copy:
		_ticker_label.text = _context_hover_previous


func _on_work_progress_context_selected(worker_id: int, context_id: StringName) -> void:
	if context_id not in [&"work_progress", &"hen_intent", &"equipment"] or _routing_ui == null:
		return
	if context_id != &"work_progress" and _blocking_management_surface_open():
		return
	if context_id == &"equipment":
		_open_flockwatch_page(FlockwatchNavigation.PAGE_CAPITAL)
		_upgrade_disclosure_toggle.set_expanded(true, false)
		var upgrade := _upgrade_buttons.get(&"peckwork_tools") as Button
		if upgrade != null:
			upgrade.call_deferred("grab_focus")
			_pulse_action_target(upgrade)
		_publish_status_copy("DESK UPGRADES · Compare price and benefit. Select a purchase only when ready.", false)
		return
	if worker_id == _work_progress_context_suppressed_worker_id:
		_work_progress_context_suppressed_worker_id = -1
		return
	var snapshot := _simulation.snapshot()
	var worker := _worker_record(snapshot, worker_id)
	var claim := worker.get("current_claim", {}) as Dictionary
	var intent := worker.get("hen_intent", {}) as Dictionary
	if worker.is_empty() or (claim.is_empty() and context_id == &"work_progress") or intent.is_empty():
		return
	# Do not depend on focus_changed signal ordering: the physical rail owns an
	# explicit worker-to-dossier handoff even when invoked by touch, restore, or a
	# future input adapter.
	_routing_ui.set_focus(worker_id)
	var action_id := StringName(intent.get("action_id", &"claim"))
	var target := _routing_ui.focus_intent_action(action_id)
	var rail_status := "working"
	if _workstation_feedback != null:
		for desk_value in _workstation_feedback.work_progress_snapshot().get("desks", []):
			var desk := desk_value as Dictionary
			if int(desk.get("worker_id", -1)) == worker_id:
				rail_status = String(desk.get("status", rail_status))
				break
	_last_work_progress_action = {
		"worker_id": worker_id,
		"worker_name": String(worker.get("name", "HEN")),
		"claim_id": int(claim.get("id", -1)),
		"rail_status": rail_status,
		"intent_id": String(intent.get("id", &"")),
		"action_id": String(action_id),
		"action_label": String(intent.get("action_label", "OPEN FILE")),
		"target": target.name if target != null else "",
		"economic_action_committed": false,
	}
	_publish_status_copy(
		"%s  ·  %s  ·  %s READY" % [
			String(worker.get("name", "HEN")).to_upper(),
			String(intent.get("action_label", "OPEN FILE")).to_upper(),
			String(target.name).replace("_", " ").to_upper() if target != null else "FILE",
		],
		false,
	)
	_pulse_action_target(target)
	if _audio_feedback != null:
		_audio_feedback.play_ui_tick()
	_publish_web_diagnostic_state(snapshot)


func _set_inspected_cubicle_cutaway(worker_id: int) -> void:
	var focused_view := _worker_views.get(worker_id) as ChickenView
	var focused_desk := focused_view.desk_index if focused_view != null and is_instance_valid(focused_view) else -1
	if _office_storytelling != null:
		_office_storytelling.set_inspection_collection_cutaway(focused_desk)
	for desk_index in _workstations_by_index:
		var workstation := _workstations_by_index[desk_index] as Node3D
		if workstation == null or not is_instance_valid(workstation):
			continue
		var cutaway := int(desk_index) == focused_desk
		for partition_name in ["CubicleBack", "CubicleWing_L", "PanelTopTrim", "Monitor", "Screen", "ScreenHeader", "ScreenAlert"]:
			var partition := workstation.find_child(partition_name, true, false) as MeshInstance3D
			if partition == null:
				continue
			# A true cutaway survives GL Compatibility's opaque imported material.
			# The monitor occupies the hen's body in this camera angle. It joins
			# the inspection-only cutaway; authored desk, collision and navigation
			# remain in place and all furniture returns in overview.
			partition.visible = not cutaway
			partition.transparency = INSPECTED_CUBICLE_TRANSPARENCY if cutaway else 0.0
			partition.cast_shadow = (
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if cutaway else
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			)
		for line in workstation.find_children("ScreenLine_*", "MeshInstance3D", true, false):
			(line as MeshInstance3D).visible = not cutaway


func _on_camera_focus_changed(label: String, worker_id: int) -> void:
	var dispatch_committed := false
	_intent_focus_worker_id = worker_id
	var zoomed_worker := (
		worker_id >= 0
		and _camera_controller != null
		and _camera_controller.camera_mode() == "worker_focus"
	)
	_set_inspected_cubicle_cutaway(worker_id if zoomed_worker else -1)
	for view_worker_id in _worker_views:
		var intent_view := _worker_views.get(view_worker_id) as ChickenView
		if intent_view != null and is_instance_valid(intent_view):
			intent_view.set_management_focus(
				int(view_worker_id) == worker_id,
				worker_id >= 0,
			)
	if _workstation_feedback != null:
		_workstation_feedback.set_work_progress_selected(worker_id)
	# Every explicit camera selection is a fresh management inspection and may
	# arm one new precision intervention, including clicking the same hen again.
	_priority_peck_focus_disarmed_worker_id = -1
	# A deliberate focus change dismisses the prior claim's result beat. The new
	# selected hen should own precision timing immediately, and overview/facility
	# navigation should restore the player's requested speed without stale drag.
	if _priority_peck_result_hold_worker_id >= 0 and worker_id != _priority_peck_result_hold_worker_id:
		_priority_peck_result_hold_until_msec = 0
		_priority_peck_result_hold_worker_id = -1
		_priority_peck_result_hold_claim_id = -1
		_priority_peck_result_hold_kind = &""
	var focused := (
		_camera_controller != null
		and _camera_controller.has_close_focus()
		and (worker_id >= 0 or not label.is_empty())
	)
	var focus_position := Vector3(INF, INF, INF)
	if focused and _camera_controller != null:
		focus_position = _camera_controller.focus_world_position()
	EnvironmentalSignageScript.set_camera_detail(self, focused, focus_position)
	# The Gallery is a compact exhibit room with four related evidence surfaces.
	# When its own landmark is focused, reveal that coherent group together instead
	# of applying the office-wide microcopy radius and leaving the attribution wall blank.
	if (
		_office_storytelling != null
		and _office_storytelling.farmer_relations_gallery_visual != null
		and _office_storytelling.farmer_relations_gallery_visual.has_method("set_camera_detail")
	):
		_office_storytelling.farmer_relations_gallery_visual.call(
			"set_camera_detail", focused, focus_position,
		)
	if worker_id >= 0 and _dispatch_lane != &"" and (_camera_controller == null or _camera_controller.active_selection_context() in [&"", &"work_progress"]):
		dispatch_committed = _commit_dispatch(worker_id)
		if (
			dispatch_committed
			and _camera_controller != null
			and _camera_controller.active_selection_context() == &"work_progress"
		):
			_work_progress_context_suppressed_worker_id = worker_id
	if _ticker_label == null:
		_publish_camera_diagnostic()
		return
	if worker_id >= 0 or not label.is_empty():
		if _flockwatch_open:
			_set_flockwatch_open(false)
		else:
			_refresh_flockwatch_camera_insets(false)
	if _routing_ui != null:
		_routing_ui.set_focus(worker_id if worker_id >= 0 else -1)
	# Camera reactions are read-only; retain exact live workers and reuse the
	# same immutable management projections as the clock.
	var focus_snapshot := _simulation.snapshot(true, true)
	_refresh_priority_peck_precision_focus(focus_snapshot)
	if dispatch_committed:
		_publish_camera_diagnostic(focus_snapshot)
		return
	if worker_id >= 0:
		var state_label := "ON TASK"
		var progress := 0
		var morale := 0
		var fatigue := 0
		var stress := 0
		for worker_variant in focus_snapshot.get("workers", []):
			var worker := worker_variant as Dictionary
			if int(worker.get("id", -1)) == worker_id:
				state_label = String(worker.get("state_label", state_label)).to_upper()
				progress = int(worker.get("progress", 0))
				morale = int(worker.get("morale", 0))
				fatigue = int(worker.get("fatigue", 0))
				stress = int(worker.get("stress", 0))
				break
		var crack_risk := int(_simulation.estimated_crack_risk(worker_id) * 100.0)
		_publish_status_copy(
			"%s  •  ♥ %d  •  Zz %d  •  ! %d  •  CRACK %d%%" % [
				label.to_upper(), morale, fatigue, stress, crack_risk,
			],
			true,
			"%s. %s, %d percent complete. Morale %d. Fatigue %d. Stress %d. Estimated shell crack risk %d percent." % [
				label, state_label.to_lower(), progress, morale, fatigue, stress, crack_risk,
			],
		)
		_ticker_label.set_meta("presentation_role", &"worker_vitals")
		_publish_camera_diagnostic(focus_snapshot)
		return
	if not label.is_empty():
		_publish_status_copy(label, false)
	else:
		_publish_status_copy(
			"Click a hen to inspect  ·  V opens Flockwatch  ·  Shift objective stays above.",
			false,
		)
	_publish_camera_diagnostic(focus_snapshot)


func _publish_camera_diagnostic(snapshot: Dictionary = {}) -> void:
	# Camera motion remains available while onboarding or Settings owns the
	# simulation clock. Retain the supplied immutable read for the on-demand
	# assistive mirror without creating another full management snapshot.
	if _simulation != null:
		_publish_web_diagnostic_state(snapshot if not snapshot.is_empty() else _simulation.snapshot(true, true))


func _on_egg_graded(
	worker_id: int,
	quality: StringName,
	value_cents: int,
	streak_bonus_cents: int,
	_grading_world_position: Vector3
) -> void:
	if quality == &"cracked":
		var graded_hen := _worker_views.get(worker_id) as ChickenView
		if graded_hen != null:
			graded_hen.play_emotion(&"disappointed", "grade:%d" % _peek_collection_claim(worker_id))
	_update_egg_journey_receipt(
		worker_id,
		_peek_collection_claim(worker_id),
		{"stage": &"graded"},
	)
	var base_value := maxi(0, value_cents - streak_bonus_cents)
	if _audio_feedback != null:
		_audio_feedback.play_sorter_clack(quality)
	var dispatch := _simulation.farmgate_dispatch_snapshot()
	var destination := (
		"FARMGATE STOCK"
		if bool(dispatch.get("enabled", false)) and quality in [&"sound", &"golden"] else
		"FARMER"
	)
	_ticker_label.text = "%s GRADED  ·  $%.2f%s  →  %s" % [
		String(quality).to_upper(),
		base_value / 100.0,
		(" + $%.2f CLUTCH" % (streak_bonus_cents / 100.0) if streak_bonus_cents > 0 else ""),
		destination,
	]
	var reward_ladder := _clutch_reward_ladder_snapshot(_simulation.quality_streak)
	var milestone_label := String(reward_ladder.get("milestone_label", ""))
	if quality in [&"sound", &"golden"] and not milestone_label.is_empty():
		_ticker_label.text += "  ·  %s" % milestone_label


func _on_egg_reached_presentation(
	worker_id: int,
	quality: StringName,
	value_cents: int,
	_streak_bonus_cents: int
) -> void:
	var delivered_claim_id := _take_collection_claim(worker_id)
	if quality in [&"sound", &"golden"]:
		_hen_social.celebrate(worker_id, "egg:%d" % delivered_claim_id)
	var rewarded_hen := _worker_views.get(worker_id) as ChickenView
	if rewarded_hen != null and quality in [&"sound", &"golden"]:
		rewarded_hen.play_emotion(&"golden" if quality == &"golden" else &"proud", "egg:%d" % delivered_claim_id)
	var presentation_cash_cents := int(_collection_cash_by_claim_id.get(
		delivered_claim_id,
		maxi(0, value_cents),
	))
	var stocked_for_dispatch := bool(_collection_stocked_by_claim_id.get(
		delivered_claim_id,
		false,
	))
	_collection_cash_by_claim_id.erase(delivered_claim_id)
	_collection_stocked_by_claim_id.erase(delivered_claim_id)
	var remaining_in_flight := maxi(0, int(_eggs_in_flight_by_worker.get(worker_id, 0)) - 1)
	if remaining_in_flight > 0:
		_eggs_in_flight_by_worker[worker_id] = remaining_in_flight
	else:
		_eggs_in_flight_by_worker.erase(worker_id)
	_pending_collection_cents = maxi(0, _pending_collection_cents - presentation_cash_cents)
	if _audio_feedback != null:
		_audio_feedback.play_basket_thunk(quality)
	_tween_fund_to(maxi(0, _authoritative_revenue_cents - _pending_collection_cents))
	if presentation_cash_cents > 0:
		_spawn_fund_credit_chip(presentation_cash_cents, quality)
	elif stocked_for_dispatch:
		_spawn_farmgate_stock_chip(value_cents, quality)
	if _office_atmosphere != null and _office_storytelling != null:
		_office_atmosphere.pulse_egg_laid(_office_storytelling.presentation_focus_point_global(), quality)
	# The combined receipt below supersedes the simulation's own plain notice
	# about this delivery; keep that notice in history but do not toast it.
	_suppress_announcement_toast = true
	var attention_receipt := _simulation.settle_peck_assist_delivery(delivered_claim_id, quality)
	_suppress_announcement_toast = false
	var hen_name := "HEN"
	for worker in _simulation.workers:
		if worker.id == worker_id:
			hen_name = worker.display_name.to_upper()
			break
	var receipt_copy := ""
	if bool(attention_receipt.get("accepted", false)):
		_spawn_attention_refund_chip(attention_receipt, quality)
		receipt_copy = "%s · %s DELIVERED · +$%.2f FUND · +1 PECK · %d/%d READY" % [
			hen_name, String(quality).to_upper(),
			float(presentation_cash_cents) / 100.0,
			int(attention_receipt.get("charges_after", 0)),
			DepartmentSimulation.PECK_ASSIST_LIMIT,
		]
	elif stocked_for_dispatch:
		receipt_copy = "%s · %s STOCKED · $%.2f LOT · ROUTE AT REVIEW" % [
			hen_name, String(quality).to_upper(),
			float(value_cents) / 100.0,
		]
	else:
		receipt_copy = "%s · %s DELIVERED · +$%.2f FEED FUND" % [
			hen_name, String(quality).to_upper(),
			float(presentation_cash_cents) / 100.0,
		]
	if _streak_bonus_cents > 0:
		receipt_copy += " · INCLUDES $%.2f CLEAN BONUS" % (float(_streak_bonus_cents) / 100.0)
	_publish_status_copy(receipt_copy, false)
	if _workstation_feedback != null:
		_workstation_feedback.play_egg_delivery_ack(
			worker_id,
			delivered_claim_id,
			quality,
			presentation_cash_cents,
			stocked_for_dispatch,
			bool(attention_receipt.get("accepted", false)),
		)
	_update_egg_journey_receipt(
		worker_id,
		delivered_claim_id,
		{
			"stage": &"stocked" if stocked_for_dispatch else &"delivered",
			"cash_cents": presentation_cash_cents,
			"stocked": stocked_for_dispatch,
			"priority_refunded": bool(attention_receipt.get("accepted", false)),
			"charges_after": int(attention_receipt.get("charges_after", 0)),
		},
	)
	if not _upgrade_demonstration.is_empty() and int(_upgrade_demonstration.get("claim_id", -2)) == delivered_claim_id:
		var upgrade_id := StringName(_upgrade_demonstration.get("id", ""))
		var upgrade := DepartmentSimulation.UPGRADE_DEFINITIONS.get(upgrade_id, {}) as Dictionary
		var level := int(_upgrade_demonstration.get("level", 1))
		var comparison := _upgrade_effect_comparison(upgrade_id, level)
		var kit_copy := "%s · %s" % [String(upgrade.get("short_name", "NEW KIT")), comparison]
		_publish_status_copy(kit_copy, false)
		_latest_action_outcome_receipt = {
			"visible": true, "title": kit_copy,
			"entries": [{"id": "upgrade_first_delivery", "icon": "egg", "copy": kit_copy,
				"detail": "First delivery after purchase. %s. The upgrade changes the odds or rate; it does not guarantee a clean egg." % String(upgrade.get("description", ""))}],
		}
		_upgrade_demonstration.clear()


func _upgrade_effect_comparison(upgrade_id: StringName, level: int) -> String:
	var before := maxi(0, level - 1)
	match upgrade_id:
		&"peckwork_tools": return "KIT SPEED +%d%% > +%d%%" % [before * 8, level * 8]
		&"shell_lamp": return "RISK REDUCTION %.1f > %.1f POINTS" % [before * 2.5, level * 2.5]
		&"nest_cushion": return "STRAIN REDUCTION %d%% > %d%%" % [mini(before * 10, 50), mini(level * 10, 50)]
	return "UPGRADE INSTALLED"


func _queue_collection_claim(worker_id: int, claim_id: int) -> void:
	var queue: Array = _collection_claim_ids_by_worker.get(worker_id, []) as Array
	queue.append(claim_id)
	_collection_claim_ids_by_worker[worker_id] = queue


func _take_collection_claim(worker_id: int) -> int:
	var queue: Array = _collection_claim_ids_by_worker.get(worker_id, []) as Array
	if queue.is_empty():
		return -1
	var claim_id := int(queue.pop_front())
	if queue.is_empty():
		_collection_claim_ids_by_worker.erase(worker_id)
	else:
		_collection_claim_ids_by_worker[worker_id] = queue
	return claim_id


func _peek_collection_claim(worker_id: int) -> int:
	var queue: Array = _collection_claim_ids_by_worker.get(worker_id, []) as Array
	return int(queue[0]) if not queue.is_empty() else -1


func _begin_egg_journey_receipt(
	worker_id: int,
	claim_id: int,
	quality: StringName,
	value_cents: int,
	cash_cents: int,
	priority_credit_cents: int,
) -> void:
	# Keep every in-flight egg, but only the latest settled outcome per hen. This
	# remains bounded at flock size plus physical overlap and never enters save data.
	for index in range(_egg_journey_receipts.size() - 1, -1, -1):
		var prior := _egg_journey_receipts[index]
		if (
			int(prior.get("worker_id", -1)) == worker_id
			and StringName(String(prior.get("stage", ""))) in [&"delivered", &"stocked"]
		):
			_egg_journey_receipts.remove_at(index)
	_egg_journey_receipt_serial += 1
	var refund_expected := false
	for pending_value in _simulation.peck_assist_delivery_status().get("pending_deliveries", []):
		var pending := pending_value as Dictionary
		if int(pending.get("claim_id", -2)) == claim_id:
			refund_expected = true
			break
	var worker_name := "HEN"
	for worker in _simulation.workers:
		if worker.id == worker_id:
			worker_name = worker.display_name
			break
	var stocked := bool(_collection_stocked_by_claim_id.get(claim_id, false))
	_egg_journey_receipts.append({
		"serial": _egg_journey_receipt_serial,
		"worker_id": worker_id,
		"worker_name": worker_name,
		"claim_id": claim_id,
		"stage": &"grading",
		"quality": quality,
		"value_cents": maxi(0, value_cents),
		"cash_cents": maxi(0, cash_cents),
		"stocked": stocked,
		"destination": &"farmgate" if stocked else &"farmer",
		"priority_refund_expected": refund_expected,
		"priority_refunded": false,
		"priority_credit_cents": maxi(0, priority_credit_cents),
		"charges_after": 0,
	})
	_publish_egg_journey_receipts()


func _update_egg_journey_receipt(
	worker_id: int,
	claim_id: int,
	changes: Dictionary,
) -> void:
	var receipt_index := -1
	for index in _egg_journey_receipts.size():
		var receipt := _egg_journey_receipts[index]
		if int(receipt.get("worker_id", -1)) != worker_id:
			continue
		var stage := StringName(String(receipt.get("stage", "")))
		if stage in [&"delivered", &"stocked"]:
			continue
		if claim_id < 0 or int(receipt.get("claim_id", -2)) == claim_id:
			receipt_index = index
			break
	if receipt_index < 0:
		return
	var receipt := _egg_journey_receipts[receipt_index]
	for key in changes:
		receipt[key] = changes[key]
	_egg_journey_receipts[receipt_index] = receipt
	_publish_egg_journey_receipts()


func _egg_journey_receipt_snapshot() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for receipt in _egg_journey_receipts:
		result.append(receipt.duplicate(true))
	return result


func _publish_egg_journey_receipts() -> void:
	if _routing_ui != null:
		_routing_ui.set_egg_journey_receipts(_egg_journey_receipt_snapshot())


## Wrappers: the implementation lives in OfficeSettlementFeedback (office_settlement_feedback.gd).

func _tween_fund_to(target_cents: int) -> void:
	_settlement_feedback._tween_fund_to(target_cents)


func _process_fund_counter(delta: float) -> void:
	_settlement_feedback._process_fund_counter(delta)


func _update_fund_label() -> void:
	_settlement_feedback._update_fund_label()


func _settlement_feedback_attention_state() -> Dictionary:
	return _settlement_feedback._settlement_feedback_attention_state()


func _settlement_destination_ack_receipt(visual: SettlementDestinationAckVisual, reduced_motion: bool) -> Dictionary:
	return _settlement_feedback._settlement_destination_ack_receipt(visual, reduced_motion)


func stage_settlement_destination_ack_capture() -> int:
	return _settlement_feedback.stage_settlement_destination_ack_capture()


func _fund_debit_control_is_actually_visible(control: Control) -> bool:
	return _settlement_feedback._fund_debit_control_is_actually_visible(control)


func _play_fund_debit_feedback(cost_cents: int, transaction_kind: StringName, target_id: StringName, preferred_target: Control) -> bool:
	return _settlement_feedback._play_fund_debit_feedback(cost_cents, transaction_kind, target_id, preferred_target)


func _play_fund_debit_from_result(result: Dictionary, transaction_kind: StringName, target_id: StringName, preferred_target: Control) -> bool:
	return _settlement_feedback._play_fund_debit_from_result(result, transaction_kind, target_id, preferred_target)


func _fund_debit_receipt(visual: FundDebitChipVisual, reduced_motion: bool) -> Dictionary:
	return _settlement_feedback._fund_debit_receipt(visual, reduced_motion)


func stage_fund_debit_feedback_capture() -> bool:
	return _settlement_feedback.stage_fund_debit_feedback_capture()


func _spawn_fund_credit_chip(value_cents: int, quality: StringName) -> void:
	_settlement_feedback._spawn_fund_credit_chip(value_cents, quality)


func stage_fund_credit_batch_capture() -> bool:
	return _settlement_feedback.stage_fund_credit_batch_capture()


func _process_fund_credit_chip_pool(delta: float) -> void:
	_settlement_feedback._process_fund_credit_chip_pool(delta)


func _ease_back_out(value: float) -> float:
	return _settlement_feedback._ease_back_out(value)


func _spawn_farmgate_stock_chip(value_cents: int, quality: StringName) -> void:
	_settlement_feedback._spawn_farmgate_stock_chip(value_cents, quality)


func _spawn_attention_refund_chip(receipt: Dictionary, quality: StringName) -> void:
	_settlement_feedback._spawn_attention_refund_chip(receipt, quality)


func _release_deferred_settlement_feedback_if_ready() -> bool:
	return _settlement_feedback._release_deferred_settlement_feedback_if_ready()


func stage_auxiliary_settlement_capture() -> bool:
	return _settlement_feedback.stage_auxiliary_settlement_capture()


func _process_auxiliary_settlement_chip_pool(delta: float) -> void:
	_settlement_feedback._process_auxiliary_settlement_chip_pool(delta)


func _on_farmer_review_finished() -> void:
	if _camera_controller != null:
		_camera_controller.show_overview()
	_ticker_label.text = "FARMER INSPECTION COMPLETE. Credit has been successfully harvested."


func _spawn_egg_vfx(origin: Vector3, quality: StringName, worker_id: int) -> void:
	var particle_count := 7 if quality == &"golden" else 4
	var particle_color := Color("f4c95d") if quality == &"golden" else Color("f3ead2")
	if quality == &"cracked":
		particle_color = Color("c38f7b")
	for particle_index in particle_count:
		var fleck := _acquire_egg_fleck()
		if fleck == null:
			return
		var angle := TAU * float(particle_index) / float(particle_count) + worker_id * 0.31
		var distance := 0.38 + (particle_index % 2) * 0.14
		fleck.origin = origin + Vector3(0.0, 0.10, 0.0)
		fleck.destination = origin + Vector3(
			cos(angle) * distance,
			0.38 + (particle_index % 3) * 0.10,
			sin(angle) * distance,
		)
		fleck.start_scale = Vector3.ONE * (0.09 if quality == &"golden" else 0.07)
		fleck.elapsed = 0.0
		fleck.node.position = fleck.origin
		fleck.node.scale = fleck.start_scale
		fleck.node.material_override = (
			_emissive_material(particle_color, 0.65)
			if quality == &"golden" else
			_material(particle_color)
		)
		fleck.node.visible = true


func _acquire_egg_fleck() -> EggFleckVisual:
	for fleck in _egg_fleck_pool:
		if fleck.active:
			continue
		fleck.active = true
		_active_egg_flecks.append(fleck)
		return fleck
	# Extreme 10x bursts recycle the oldest bounded slot rather than allocating
	# another node and Tween on the main thread.
	if _active_egg_flecks.is_empty():
		return null
	var oldest := _active_egg_flecks[0]
	for fleck in _active_egg_flecks:
		if fleck.elapsed > oldest.elapsed:
			oldest = fleck
	return oldest


func _process_egg_fleck_pool(delta: float) -> void:
	if _active_egg_flecks.is_empty():
		return
	var scaled_delta := delta * _animation_speed_multiplier
	for active_index in range(_active_egg_flecks.size() - 1, -1, -1):
		var fleck := _active_egg_flecks[active_index]
		if fleck.node == null or not is_instance_valid(fleck.node):
			fleck.active = false
			_active_egg_flecks.remove_at(active_index)
			continue
		fleck.elapsed += scaled_delta
		var progress := clampf(
			fleck.elapsed / EGG_FLECK_DURATION_SECONDS,
			0.0,
			1.0,
		)
		var position_progress := 1.0 - (1.0 - progress) * (1.0 - progress)
		var back_progress := progress * progress * (2.70158 * progress - 1.70158)
		fleck.node.position = fleck.origin.lerp(fleck.destination, position_progress)
		fleck.node.scale = fleck.start_scale * maxf(0.0, 1.0 - back_progress)
		if progress < 1.0:
			continue
		fleck.active = false
		fleck.node.visible = false
		fleck.node.scale = Vector3.ZERO
		_active_egg_flecks.remove_at(active_index)


func _on_announcement_posted(message: String) -> void:
	if _suppress_announcement_toast:
		_record_status_copy(message, false)
		return
	_publish_status_copy(message)
	var lowered := message.to_lower()
	var urgent := (
		lowered.contains("missed")
		or lowered.contains("denied")
		or lowered.contains("breach")
		or lowered.contains("overdue")
		or lowered.contains("incident")
	)
	if _office_atmosphere != null and urgent:
		_office_atmosphere.pulse_alert(0.8)
	if _audio_feedback != null and urgent:
		_audio_feedback.play_shift_alert(0.78)


func _on_feed_party_funded() -> void:
	if _feed_party_active:
		return
	_build_feed_party_station()
	_play_fund_debit_feedback(int(DepartmentSimulation.FEED_PARTY_TUNING["cost_cents"]), &"feed_party", &"feed_party", _feed_button)
	_feed_party_active = true
	# The event temporarily owns the clock but never owns the player's pause
	# intent. Preserve the exact authored speed index, including 0x, so funding a
	# morale break cannot silently start production afterward.
	_feed_party_previous_speed = _clock.speed_index
	_clock.set_speed(0)
	if _audio_feedback != null:
		_audio_feedback.play_feed_party()
	if _camera_controller != null:
		# Funding is an explicit transaction, so a brief reversible event shot may
		# interrupt the current inspection. The camera controller restores the
		# player's exact previous pan, zoom, and focus after the cart settles.
		_camera_controller.show_event_focus(
			FEED_PARTY_STATION_POSITION + Vector3.UP * 0.72,
			"FEED PARTY ARRIVAL",
			2.6,
			true,
		)
	_feed_party_release_scheduled = false
	_feed_party_arrivals.clear()
	_feed_party_returns.clear()
	_feed_party_expected_attendees.clear()

	var attendance_targets: Dictionary[int, Vector3] = {}
	for worker_id in _worker_views:
		var worker_view := _worker_views[worker_id] as ChickenView
		if (
			worker_view == null
			or not is_instance_valid(worker_view)
			or worker_view.has_campus_duty_assignment()
		):
			continue
		attendance_targets[worker_id] = _feed_party_attendance_target(worker_id)
		_feed_party_expected_attendees[worker_id] = true

	_feed_party_station.visible = true
	_feed_party_station.position = FEED_PARTY_STATION_POSITION + FEED_PARTY_ROLL_OFFSET
	_reset_feed_party_wheels()
	if _feed_party_tween != null and _feed_party_tween.is_valid():
		_feed_party_tween.kill()
	if _prefers_reduced_motion():
		_feed_party_station.position = FEED_PARTY_STATION_POSITION
		_on_feed_party_station_arrived()
	else:
		_feed_party_tween = _presentation_tween()
		_feed_party_tween.set_parallel(true)
		_feed_party_tween.tween_property(
			_feed_party_station,
			"position",
			FEED_PARTY_STATION_POSITION,
			FEED_PARTY_ROLL_DURATION,
		).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		for wheel in _feed_party_wheels:
			var base_rotation := float(wheel.get_meta("feed_party_base_rotation_x", wheel.rotation.x))
			_feed_party_tween.tween_property(
				wheel,
				"rotation:x",
				base_rotation + TAU * FEED_PARTY_WHEEL_TURNS,
				FEED_PARTY_ROLL_DURATION,
			).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_feed_party_tween.chain().tween_callback(_on_feed_party_station_arrived)

	var is_cont := _simulation != null and _simulation.continuous_economy_mode
	for worker_id in _feed_party_expected_attendees:
		var attendance: Vector3 = attendance_targets[worker_id]
		var worker_view: ChickenView = _worker_views[worker_id]
		var desk_index := worker_view.desk_index
		var outbound := feed_party_route(desk_index, is_cont)
		outbound[outbound.size() - 2].x = attendance.x
		outbound[outbound.size() - 1] = attendance
		var return_route := outbound.duplicate()
		return_route.reverse()
		return_route.append(chair_position(desk_index, is_cont))
		worker_view.attend_feed_party(
			outbound,
			return_route,
			attendance,
			FEED_PARTY_STATION_POSITION
		)
	if _feed_party_expected_attendees.is_empty():
		_feed_party_release_scheduled = true
		_release_feed_party_after_delay()


func _feed_party_attendance_target(worker_id: int) -> Vector3:
	var worker_view: ChickenView = _worker_views.get(worker_id)
	var desk_index := worker_view.desk_index if worker_view != null else worker_id
	var socket := _feed_party_station.find_child("AttendanceSocket_%d" % desk_index, true, false) as Node3D
	if socket == null:
		return feed_party_attendance_position(desk_index)
	var target := socket.global_position
	target.y = 0.0
	return target


func _on_feed_party_station_arrived() -> void:
	if not _feed_party_active:
		return
	if _office_atmosphere != null:
		# The existing bounded one-shot now fires where the grain actually stops,
		# rather than at the cart's destination before it has rolled into view.
		_office_atmosphere.pulse_feed_party(
			FEED_PARTY_STATION_POSITION + Vector3.UP * 0.72
		)


func _on_feed_party_attendance_ready(worker_id: int) -> void:
	if not _feed_party_active or not _feed_party_expected_attendees.has(worker_id):
		return
	_feed_party_arrivals[worker_id] = true
	if _audio_feedback != null:
		_audio_feedback.play_feed_nibble(worker_id)
	if _feed_party_arrivals.size() == _feed_party_expected_attendees.size() and not _feed_party_release_scheduled:
		_feed_party_release_scheduled = true
		_release_feed_party_after_delay()


func _release_feed_party_after_delay() -> void:
	await get_tree().create_timer(FEED_PARTY_DURATION).timeout
	if not _feed_party_active:
		return
	if _feed_party_expected_attendees.is_empty():
		_complete_feed_party_visual()
		return
	for worker_id: int in _feed_party_expected_attendees:
		var view := _worker_views.get(worker_id) as ChickenView
		if view != null and is_instance_valid(view):
			view.return_from_feed_party()
		else:
			_feed_party_returns[worker_id] = true
	if _feed_party_returns.size() >= _feed_party_expected_attendees.size():
		_complete_feed_party_visual()


func _on_feed_party_attendance_completed(worker_id: int) -> void:
	if not _feed_party_active or not _feed_party_expected_attendees.has(worker_id):
		return
	_feed_party_returns[worker_id] = true
	if _feed_party_returns.size() < _feed_party_expected_attendees.size():
		return
	_complete_feed_party_visual()


func _complete_feed_party_visual() -> void:
	_feed_party_active = false
	_feed_party_release_scheduled = false
	_feed_party_expected_attendees.clear()
	if _feed_party_tween != null and _feed_party_tween.is_valid():
		_feed_party_tween.kill()
	if _prefers_reduced_motion():
		_hide_feed_party_station()
	else:
		_feed_party_tween = _presentation_tween()
		_feed_party_tween.set_parallel(true)
		_feed_party_tween.tween_property(
			_feed_party_station,
			"position",
			FEED_PARTY_STATION_POSITION + FEED_PARTY_ROLL_OFFSET,
			FEED_PARTY_ROLL_DURATION * 0.82,
		).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		for wheel in _feed_party_wheels:
			var base_rotation := float(wheel.get_meta("feed_party_base_rotation_x", wheel.rotation.x))
			_feed_party_tween.tween_property(
				wheel,
				"rotation:x",
				base_rotation,
				FEED_PARTY_ROLL_DURATION * 0.82,
			).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		_feed_party_tween.chain().tween_callback(_hide_feed_party_station)
	# Defer to the same modal authority that owns floor input. This keeps an
	# arriving settings, campaign, decision, review, or capital file from being
	# undermined by the event's remembered clock speed.
	var can_restore_speed := (
		_simulation.shift_phase == DepartmentSimulation.ShiftPhase.RUNNING
		and not _blocking_management_surface_open()
		and not _capital_modal_holds_speed
	)
	var restored_speed := _feed_party_previous_speed if can_restore_speed else 0
	_clock.set_speed(restored_speed)
	if not can_restore_speed:
		_ticker_label.text = (
			"FEED PARTY COMPLETE. Production remains paused while a management file is open."
		)
	elif restored_speed == 0:
		_ticker_label.text = "FEED PARTY COMPLETE. Production remains paused; attendance has been archived."
	else:
		var restored_multiplier := int(SimulationClock.SPEED_MULTIPLIERS[restored_speed])
		_ticker_label.text = (
			"FEED PARTY COMPLETE. Production resumes at %dx; attendance has been archived."
			% restored_multiplier
		)


func _hide_feed_party_station() -> void:
	_feed_party_station.visible = false
	_feed_party_station.position = FEED_PARTY_STATION_POSITION
	_reset_feed_party_wheels()


func _reset_feed_party_wheels() -> void:
	for wheel in _feed_party_wheels:
		if wheel != null and is_instance_valid(wheel):
			wheel.rotation.x = float(
				wheel.get_meta("feed_party_base_rotation_x", wheel.rotation.x)
			)


func _on_compact_speed_selected(index: int) -> void:
	if index >= 1 and index <= 3:
		_on_speed_button_pressed(index)


func _on_speed_button_pressed(index: int) -> void:
	if _decision_host != null and _decision_host.visible:
		return
	if _day_review_scrim != null and _day_review_scrim.visible:
		return
	if _simulation.shift_phase != DepartmentSimulation.ShiftPhase.RUNNING:
		_publish_status_copy("CLOCK LOCKED. Complete the current policy or incident card first.")
		_simulation.announce_pending_decision()
		return
	if _feed_party_active:
		_publish_status_copy("CLOCK LOCKED. Feed Party attendance is still in progress.")
		return
	# A direct pace choice takes ownership from the temporary seek without first
	# restoring its older pace.
	if _next_moment_active:
		_next_moment_active = false
		_next_moment_previous_speed = 1
	_clock.set_speed(index)
	if _audio_feedback != null:
		_audio_feedback.play_ui_tick()


func _on_pause_requested() -> void:
	if _simulation.shift_phase != DepartmentSimulation.ShiftPhase.RUNNING:
		_on_speed_button_pressed(0)
		return
	_on_speed_button_pressed(1 if _clock.speed_index == 0 else 0)


func _on_speed_changed(speed_index: int, multiplier: float) -> void:
	if speed_index > 0:
		_next_moment_stop_reason = ""
	_sync_worker_route_progress_hold()
	# Speed controls own their active styling. Restore any tutorial overlay first,
	# then re-apply the currently relevant coach cue after the speed state settles.
	var controls_available := (
		_simulation != null
		and _simulation.shift_phase == DepartmentSimulation.ShiftPhase.RUNNING
		and not _feed_party_active
		and (_decision_host == null or not _decision_host.visible)
		and (_day_review_scrim == null or not _day_review_scrim.visible)
	)
	for index in _speed_buttons.size():
		_speed_buttons[index].disabled = not controls_available
		_speed_buttons[index].theme_type_variation = &"ActiveSpeedButton" if index == speed_index else &"SpeedButton"
	_sync_authoritative_clock_display()
	_sync_authoritative_shift_objective_display()
	_refresh_speed_button_copy()
	if _routing_ui != null:
		_routing_ui.set_peck_assist_clock_running(speed_index > 0)
	if _simulation != null:
		var snapshot := _simulation.snapshot(true)
		_update_guidance(snapshot)
	var review_open := _day_review_scrim != null and _day_review_scrim.visible
	var decision_open := _decision_host != null and _decision_host.visible
	if _ticker_label != null and not _feed_party_active and not review_open and not decision_open:
		var clock_copy := (
			"SHIFT PAUSED. Inspect the flock or resume when ready."
			if speed_index == 0 else
			"SHIFT RUNNING AT %dx. Click a hen to inspect; the clutch target stays above." % int(multiplier)
		)
		if _should_preserve_priority_toast(clock_copy, Time.get_ticks_msec()):
			_ticker_label.text = _ticker_visible_copy
		else:
			_ticker_label.text = clock_copy


func _on_feed_pressed() -> void:
	if not _feature_introduced(&"feed_party"):
		return
	if _feed_party_active:
		_publish_status_copy(
			"FEED PARTY ALREADY IN PROGRESS. No second morale debit was charged."
		)
		return
	_simulation.fund_feed_party()


func _on_overtime_pressed() -> void:
	if not _feature_introduced(&"overtime"):
		return
	if _simulation.shift_phase != DepartmentSimulation.ShiftPhase.RUNNING or _feed_party_active:
		_publish_status_copy(
			"AFTER-HOURS REQUEST HELD. Settle the current management action first."
		)
		return
	_simulation.toggle_overtime()


func _on_upgrade_pressed(upgrade_id: StringName) -> void:
	_simulation.purchase_upgrade(upgrade_id)


func _begin_payoff_breath() -> void:
	_payoff_quiet_until_msec = Time.get_ticks_msec() + 6000
	if _guidance_action_id == &"playbook" and _guidance_label != null:
		_set_guidance(_guidance_label.text, &"goal", _guidance_label.tooltip_text, &"playbook")
	if _character_dialogue_ui != null:
		_character_dialogue_ui.hold_ambient(6.0)


func _on_upgrade_purchased(upgrade_id: StringName, level: int, cost_cents: int) -> void:
	_begin_payoff_breath()
	_character_dialogue_ui.hold_ambient(3.0)
	_upgrade_demonstration = {"id": String(upgrade_id), "level": level, "day": _simulation.day}
	_play_fund_debit_feedback(
		cost_cents,
		&"upgrade",
		upgrade_id,
		_upgrade_buttons.get(upgrade_id) as Button,
	)
	if _audio_feedback != null:
		_audio_feedback.play_upgrade()
	var button: Button = _upgrade_buttons.get(upgrade_id)
	if button != null:
		button.modulate = Color("f7d77b")
		var tween := _presentation_tween()
		tween.tween_property(button, "modulate", Color.WHITE, 0.70).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _workstation_feedback != null:
		var active_snapshot := _snapshot_with_active_workers(_simulation.snapshot())
		_workstation_feedback.apply_snapshot(_workstation_visual_snapshot(active_snapshot))


func _prepare_capture_running() -> void:
	if OS.has_feature("web") and _audio_feedback != null:
		_audio_feedback.set_haptics_enabled(false)
	if _simulation.shift_phase == DepartmentSimulation.ShiftPhase.AWAITING_DIRECTIVE:
		_simulation.select_directive(&"shell_assurance")
	if _character_dialogue_ui != null:
		_character_dialogue_ui.clear_session()
	if _ticker_panel != null:
		_ticker_panel.visible = false
	_ticker_hide_at_msec = 0
	_clock.set_speed(0)


func _hide_world_capture_overlays() -> void:
	if _ui_root != null:
		_ui_root.visible = false


func _notification_diagnostic_state() -> Dictionary:
	return _web_bridge._notification_diagnostic_state()


func _dispatch_diagnostic_state() -> Dictionary:
	return _web_bridge._dispatch_diagnostic_state()


func _flockwatch_diagnostic_state() -> Dictionary:
	return _web_bridge._flockwatch_diagnostic_state()


func _next_moment_diagnostic_state(snapshot: Dictionary = {}) -> Dictionary:
	return _web_bridge._next_moment_diagnostic_state(snapshot)


func _routing_return_cue_diagnostic_state() -> Dictionary:
	return _web_bridge._routing_return_cue_diagnostic_state()


func _runtime_performance_diagnostic() -> Dictionary:
	return _web_bridge._runtime_performance_diagnostic()


func _next_action_diagnostic_state() -> Dictionary:
	return _guidance_presenter._next_action_diagnostic_state()


func _add_box(parent: Node, part_name: String, size: Vector3, part_position: Vector3, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = part_name
	instance.mesh = ProceduralPrimitiveCache.box(size)
	if part_name.begins_with("Basket") or part_name == "PresentationPlinth":
		instance.mesh = OfficePropGeometry.rounded_box(size, 0.02)
	if part_name in ["Copier", "CopierLid", "CopierPanel", "CopierOutputTray", "CopierBase", "CopierRecessedPull", "FileCabinet", "ArchiveBox", "FeedSnackPacket", "ChickPhotoFrame"]:
		instance.mesh = OfficePropGeometry.rounded_box(size, 0.045 if part_name == "Copier" else 0.025)
	instance.position = part_position
	instance.material_override = _material(color)
	if part_name.begins_with("Basket"):
		instance.material_override = SurfaceFinish.material(&"wood", color, 1.7)
	parent.add_child(instance)
	return instance


func _material(color: Color, roughness: float = 0.82, metallic: float = 0.0) -> StandardMaterial3D:
	var cache_key := "%s_%.2f_%.2f" % [color.to_html(), roughness, metallic]
	if _material_cache.has(cache_key):
		return _material_cache[cache_key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	# This cached solid palette is immutable; static siblings may bake its color
	# into vertices. Textured, emissive and animated props use separate paths.
	material.set_meta(&"static_office_solid", true)
	_material_cache[cache_key] = material
	return material


func _emissive_material(color: Color, energy: float) -> StandardMaterial3D:
	var cache_key := "emissive_%s_%.2f" % [color.to_html(), energy]
	if _material_cache.has(cache_key):
		return _material_cache[cache_key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.42
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	_material_cache[cache_key] = material
	return material


func _make_flockwatch_section(node_name: String) -> VBoxContainer:
	var section := VBoxContainer.new()
	section.name = node_name
	section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	section.add_theme_constant_override("separation", 8)
	return section


func _make_flockwatch_glance_grid(node_name: String, columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.name = node_name
	grid.columns = maxi(1, columns)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	return grid


func _add_flockwatch_glance_tile(
	parent: GridContainer,
	node_name: String,
	copy: String,
	icon_kind: StringName = &"goal",
) -> Label:
	var tile := PanelContainer.new()
	tile.name = "%sTile" % node_name
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := _panel_style(Color("182530"), 0.96, 6, 1)
	style.content_margin_left = 6.0
	style.content_margin_right = 6.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	tile.add_theme_stylebox_override("panel", style)
	parent.add_child(tile)
	var row := HBoxContainer.new()
	row.name = "%sRow" % node_name
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	tile.add_child(row)
	var icon := FlockwatchIconBadgeScript.new()
	icon.name = "%sIcon" % node_name
	icon.configure(icon_kind)
	row.add_child(icon)
	var label := _make_label(copy, 10, Color("dce7e8"))
	label.name = node_name
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.max_lines_visible = 2
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.custom_minimum_size = Vector2(0.0, 40.0)
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.set_meta("icon_kind", icon_kind)
	row.add_child(label)
	return label


func _set_flockwatch_glance_icon(
	glance: Label,
	icon_kind: StringName,
	accent: Color,
) -> void:
	if glance == null:
		return
	glance.set_meta("icon_kind", icon_kind)
	var icon := glance.get_parent().find_child("%sIcon" % glance.name, false, false)
	if icon != null and icon.has_method("configure"):
		icon.call("configure", icon_kind, accent)


func _flockwatch_glance_tile(glance: Label) -> Control:
	if glance == null:
		return null
	var row := glance.get_parent() as Control
	if row != null and row.get_parent() is Control:
		return row.get_parent() as Control
	return row


func _make_label(text: String, font_size: int, color: Color = Color("eef1f5")) -> Label:
	var label := Label.new()
	label.text = text
	label.set_meta(&"preference_base_font_size", font_size)
	var scale := float(_player_preferences.get("ui_scale", 1.0))
	label.add_theme_font_size_override("font_size", maxi(ManagementUITheme.MIN_READABLE_FONT_SIZE, roundi(font_size * scale)))
	label.add_theme_color_override("font_color", color)
	return label


func _panel_style(color: Color, opacity: float, corner_radius: int, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	color.a = opacity
	style.bg_color = color
	style.set_corner_radius_all(corner_radius)
	style.set_border_width_all(border_width)
	style.border_color = Color("5c6d7f")
	return style


