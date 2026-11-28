class_name SimulationBalance
extends Resource

## The simulation's core balance numbers and economy tables, kept in one
## designer-editable data file: core/simulation/balance/default_balance.tres
## (edit it in the Godot inspector or as text). DepartmentSimulation exposes
## each value under its historical UPPER_CASE name as a read-only static var,
## so gameplay code and tests read it unchanged.
##
## Not every number lives here yet: content definitions such as incidents,
## market contracts and the playbook remain constants in
## department_simulation.gd. Move them here the same way when they need tuning.
##
## Changing a value changes the game: re-record the frozen balance ledgers with
## tools/rerecord_balance_ledgers.ps1 and review the diff. Script defaults are
## zero on purpose so the .tres always lists every value.

@export_group("Production")
@export var base_work_progress: float = 0.0
@export var base_claim_capacity: int = 0
@export var claim_capacity_per_records_level: int = 0
@export var specialty_speed_multiplier: float = 0.0
@export var mismatch_speed_multiplier: float = 0.0
@export var specialty_crack_modifier: float = 0.0
@export var mismatch_crack_modifier: float = 0.0
@export var auto_specialty_grace_minutes: int = 0
@export var claim_resolution_cutoff_progress: float = 0.0

@export_group("Priority Peck")
@export var peck_assist_limit: int = 0
@export var peck_assist_window_start: float = 0.0
@export var peck_assist_window_end: float = 0.0
@export var peck_assist_ideal_progress: float = 0.0
@export var peck_assist_gold_start: float = 0.0
@export var peck_assist_gold_end: float = 0.0

@export_group("Routing momentum")
@export var routing_momentum_pace_milestone: int = 0
@export var routing_momentum_peck_milestone: int = 0
@export var routing_momentum_golden_milestone: int = 0
@export var routing_momentum_celebration_milestone: int = 0
@export var routing_momentum_mastery_interval: int = 0
@export var routing_momentum_pace_multiplier: float = 0.0

@export_group("Operating costs")
@export var base_feed_cost_cents: int = 0
@export var feed_cost_per_active_hen_cents: int = 0
@export var facility_cost_per_expanded_seat_cents: int = 0
@export var career_sponsorship_cost_cents: int = 0
@export var feed_base_spot_unit_price_cents: int = 0
@export var orientation_procurement_match_cap_cents: int = 0

@export_group("Market")
@export var packing_value_bonus_per_level: float = 0.0
@export var packing_carton_bonus_per_level_cents: int = 0
@export var market_standing_success_points: int = 0
@export var market_standing_breach_points: int = 0
@export var service_coop_premium_basis_points_per_level: int = 0
@export var market_pricing_estimated_handling_cost_cents: int = 0

@export_group("Flock")
@export var work_to_rule_solidarity_threshold: float = 0.0
@export var work_to_rule_work_multiplier: float = 0.0
@export var work_to_rule_crack_modifier: float = 0.0
@export var rested_flock_welfare_minimum: int = 0

@export_group("Tables")
@export var capacity_upgrade_costs: Dictionary = {}
@export var upgrade_definitions: Dictionary = {}
@export var facility_definitions: Dictionary = {}
@export var directive_definitions: Dictionary = {}
@export var peck_assist_timing_profiles: Dictionary = {}
@export var feed_party_tuning: Dictionary = {}
@export var senior_quarter_policy_costs: Dictionary = {}
@export var feed_procurement_offer_definitions: Dictionary = {}
@export var market_pricing_profile_definitions: Dictionary = {}

