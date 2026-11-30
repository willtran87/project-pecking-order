class_name ChickenState
extends RefCounted

enum WorkState {
	IDLE,
	WORKING,
	LAYING,
	BREAK,
}

const CAREER_PROFILES: Array[StringName] = [
	&"credit_conscious",
	&"advancement_minded",
	&"quota_conditioned",
]
const TEMPERAMENT_ORDER: Array[StringName] = [
	&"bright_eyed",
	&"quiet_professional",
	&"cozy_nester",
	&"office_gossip",
	&"methodical_pecker",
	&"gentle_rebel",
]
const TEMPERAMENT_DEFINITIONS := {
	&"bright_eyed": {
		"label": "BRIGHT-EYED",
		"description": "Curious, quick to look up from a file, and visibly energized by a busy floor.",
		"work_style_label": "FAST SCAN",
		"pace_basis_points": 400,
		"crack_basis_points": 100,
		"strain_basis_points": 10_000,
		"break_recovery_basis_points": 10_000,
		"dynamic_axis": &"",
		"idle_style": 0,
		"motion_scale": 1.08,
		"focus_scale": 1.04,
	},
	&"quiet_professional": {
		"label": "QUIET PROFESSIONAL",
		"description": "Keeps a compact posture, values predictable routines, and lets the paperwork speak.",
		"work_style_label": "STEADY FILE",
		"pace_basis_points": 0,
		"crack_basis_points": -150,
		"strain_basis_points": 9_800,
		"break_recovery_basis_points": 10_000,
		"dynamic_axis": &"",
		"idle_style": 1,
		"motion_scale": 0.88,
		"focus_scale": 0.98,
	},
	&"cozy_nester": {
		"label": "COZY NESTER",
		"description": "Settles deeply into a perch and recovers best when the flock has room to breathe.",
		"work_style_label": "DEEP PERCH",
		"pace_basis_points": -200,
		"crack_basis_points": -50,
		"strain_basis_points": 9_000,
		"break_recovery_basis_points": 11_500,
		"dynamic_axis": &"",
		"idle_style": 2,
		"motion_scale": 0.94,
		"focus_scale": 0.96,
	},
	&"office_gossip": {
		"label": "PERCH-SIDE NETWORKER",
		"description": "Tracks every nearby conversation and treats the break route as an informal org chart.",
		"work_style_label": "PERCH NETWORK",
		"pace_basis_points": 0,
		"crack_basis_points": 0,
		"strain_basis_points": 10_000,
		"break_recovery_basis_points": 10_000,
		"dynamic_axis": &"flock_bond",
		"idle_style": 3,
		"motion_scale": 1.12,
		"focus_scale": 1.00,
	},
	&"methodical_pecker": {
		"label": "METHODICAL PECKER",
		"description": "Works in an even cadence and notices when management changes the filing standard mid-clutch.",
		"work_style_label": "DOUBLE CHECK",
		"pace_basis_points": -500,
		"crack_basis_points": -250,
		"strain_basis_points": 9_700,
		"break_recovery_basis_points": 10_000,
		"dynamic_axis": &"",
		"idle_style": 4,
		"motion_scale": 0.90,
		"focus_scale": 0.91,
	},
	&"gentle_rebel": {
		"label": "GENTLE REBEL",
		"description": "Appears agreeable, remembers every stolen credit, and quietly checks whether the flock is together.",
		"work_style_label": "FLOCK RHYTHM",
		"pace_basis_points": 0,
		"crack_basis_points": 0,
		"strain_basis_points": 10_000,
		"break_recovery_basis_points": 10_000,
		"dynamic_axis": &"solidarity",
		"idle_style": 5,
		"motion_scale": 1.02,
		"focus_scale": 1.06,
	},
}
const PERSONNEL_ACTION_IDS: Array[StringName] = [
	&"share_credit",
	&"career_coaching",
	&"quota_pressure",
]
const AUTOMATION_POLICY_IDS: Array[StringName] = [
	&"specialty_first",
	&"deadline_first",
	&"protect_strain",
]
const PARTNERSHIP_STYLE_IDS: Array[StringName] = [
	&"precision_duet",
	&"recovery_pact",
]
const CAREER_THRESHOLDS: Array[int] = [0, 18, 45, 80]
const CAREER_TITLES: Array[String] = [
	"JUNIOR PECKWORK HEN",
	"ACCREDITED LAYER",
	"SENIOR PECKWORK HEN",
	"PRINCIPAL SHELL ADJUSTER",
]
const MAX_CAREER_XP := 999_999
const EMPLOYMENT_STATUS_EMPLOYED: StringName = &"employed"
const EMPLOYMENT_STATUS_APPLICANT: StringName = &"applicant"
const BASE_DAILY_WAGE_CENTS := 400
const CAREER_LEVEL_WAGE_CENTS := 100
const CROSS_TRAINING_WAGE_BONUS_CENTS := 100
const CROSS_TRAINING_WORK_MULTIPLIER := 0.85
const BASE_HIRE_COST_CENTS := 1200
const WORKER_ID_HIRE_COST_CENTS := 100
const CAREER_LEVEL_HIRE_COST_CENTS := 400
const BASE_RELEASE_COST_CENTS := 1000
const CAREER_LEVEL_RELEASE_COST_CENTS := 400
const HIRE_COUNT_RELEASE_COST_CENTS := 100

var id: int
var display_name: String
var desk_index: int
var skill: float
var accuracy: float
var specialty: StringName
var secondary_specialty: StringName = &""
var cross_training_target: StringName = &""
var cross_training_worked_this_shift: bool = false
var assigned_lane: StringName = &"auto"
var automation_policy_id: StringName = &"specialty_first"
var automation_policy_unlocked: bool = false
var partnership_partner_id: int = -1
var partnership_style_id: StringName = &""
var manually_routed: bool = false
var desk_inbox_lanes: Array[StringName] = []
var hand_sorted_active: bool = false
var current_claim: ClaimState
var morale: float = 74.0
var fatigue: float = 8.0
var stress: float = 12.0
var work_state: WorkState = WorkState.IDLE
var work_progress: float = 0.0
var state_ticks_remaining: int = 0
var eggs_laid: int = 0
var career_profile: StringName
var manager_trust: float = 58.0
var grievance: float = 6.0
var career_xp: int = 0
var last_personnel_action: StringName = &""
var last_personnel_action_day: int = 0
var last_personnel_action_serial: int = 0
var employed: bool = true
var available_for_hire_day: int = 0
var hire_count: int = 0
var employment_start_day: int = 1


func _init(
	worker_id: int,
	worker_name: String,
	assigned_desk: int,
	worker_skill: float,
	worker_accuracy: float,
	worker_specialty: StringName = &"nest_damage"
) -> void:
	id = worker_id
	display_name = worker_name
	desk_index = assigned_desk
	skill = worker_skill
	accuracy = worker_accuracy
	specialty = worker_specialty
	career_profile = default_career_profile(worker_id)


static func default_career_profile(worker_id: int) -> StringName:
	return CAREER_PROFILES[posmod(worker_id, CAREER_PROFILES.size())]


static func default_temperament(worker_id: int) -> StringName:
	return TEMPERAMENT_ORDER[posmod(worker_id, TEMPERAMENT_ORDER.size())]


static func is_valid_automation_policy(policy_id: StringName) -> bool:
	return policy_id in AUTOMATION_POLICY_IDS


static func is_valid_partnership_style(style_id: StringName) -> bool:
	return style_id == &"" or style_id in PARTNERSHIP_STYLE_IDS


static func temperament_definition(worker_id: int) -> Dictionary:
	var temperament_id := default_temperament(worker_id)
	return (TEMPERAMENT_DEFINITIONS.get(temperament_id, {}) as Dictionary).duplicate(true)


static func is_valid_career_profile(profile_id: StringName) -> bool:
	return profile_id in CAREER_PROFILES


static func is_valid_personnel_action(action_id: StringName) -> bool:
	return action_id == &"" or action_id in PERSONNEL_ACTION_IDS


func career_level() -> int:
	var level := 0
	for index in CAREER_THRESHOLDS.size():
		if career_xp < CAREER_THRESHOLDS[index]:
			break
		level = index
	return level


func career_title() -> String:
	return CAREER_TITLES[career_level()]


func career_next_threshold() -> int:
	var next_level := career_level() + 1
	if next_level >= CAREER_THRESHOLDS.size():
		return -1
	return CAREER_THRESHOLDS[next_level]


func career_progress() -> float:
	var level := career_level()
	if level >= CAREER_THRESHOLDS.size() - 1:
		return 1.0
	var current_threshold := CAREER_THRESHOLDS[level]
	var next_threshold := CAREER_THRESHOLDS[level + 1]
	return clampf(
		float(career_xp - current_threshold) / float(next_threshold - current_threshold),
		0.0,
		1.0
	)


func add_career_xp(amount: int) -> bool:
	var previous_level := career_level()
	career_xp = clampi(career_xp + maxi(0, amount), 0, MAX_CAREER_XP)
	return career_level() > previous_level


func relationship_label() -> String:
	if grievance >= 70.0 or manager_trust <= 25.0:
		return "OPEN GRIEVANCE"
	if grievance >= 45.0 or manager_trust <= 40.0:
		return "STRAINED"
	if manager_trust >= 75.0 and grievance <= 20.0:
		return "TRUSTED"
	if manager_trust >= 60.0 and grievance <= 35.0:
		return "COOPERATIVE"
	return "WARY"


func employment_status() -> StringName:
	return EMPLOYMENT_STATUS_EMPLOYED if employed else EMPLOYMENT_STATUS_APPLICANT


func has_specialty(lane: StringName) -> bool:
	return lane == specialty or (secondary_specialty != &"" and lane == secondary_specialty)


func has_secondary_specialty() -> bool:
	return secondary_specialty != &""


func cross_training_pending() -> bool:
	return cross_training_target != &""


func cross_training_work_multiplier() -> float:
	return CROSS_TRAINING_WORK_MULTIPLIER if cross_training_pending() else 1.0


func cross_training_wage_bonus_cents() -> int:
	return CROSS_TRAINING_WAGE_BONUS_CENTS if has_secondary_specialty() else 0


func begin_cross_training(target_lane: StringName) -> bool:
	if (
		target_lane == &""
		or target_lane == specialty
		or career_level() < 1
		or has_secondary_specialty()
		or cross_training_pending()
	):
		return false
	cross_training_target = target_lane
	cross_training_worked_this_shift = false
	return true


func complete_cross_training() -> StringName:
	if not cross_training_pending() or has_secondary_specialty():
		return &""
	secondary_specialty = cross_training_target
	cross_training_target = &""
	cross_training_worked_this_shift = false
	return secondary_specialty


func daily_wage_cents() -> int:
	return (
		BASE_DAILY_WAGE_CENTS
		+ career_level() * CAREER_LEVEL_WAGE_CENTS
		+ cross_training_wage_bonus_cents()
	)


func hire_cost_cents() -> int:
	return (
		BASE_HIRE_COST_CENTS
		+ id * WORKER_ID_HIRE_COST_CENTS
		+ career_level() * CAREER_LEVEL_HIRE_COST_CENTS
	)


func release_cost_cents() -> int:
	return (
		BASE_RELEASE_COST_CENTS
		+ career_level() * CAREER_LEVEL_RELEASE_COST_CENTS
		+ hire_count * HIRE_COUNT_RELEASE_COST_CENTS
	)


func state_label() -> String:
	match work_state:
		WorkState.WORKING:
			return "PECKING"
		WorkState.LAYING:
			return "LAYING"
		WorkState.BREAK:
			return "WELLNESS"
		_:
			return "AVAILABLE"


func snapshot(current_operational_minute: int = 0) -> Dictionary:
	var temperament_id := default_temperament(id)
	var temperament := TEMPERAMENT_DEFINITIONS.get(temperament_id, {}) as Dictionary
	var inbox_strings: Array[String] = []
	for inbox_lane in desk_inbox_lanes:
		inbox_strings.append(String(inbox_lane))
	return {
		"id": id,
		"name": display_name,
		"desk_index": desk_index,
		"desk_inbox_lanes": inbox_strings,
		"hand_sorted_active": hand_sorted_active,
		"skill": skill,
		"accuracy": accuracy,
		"specialty": specialty,
		"secondary_specialty": secondary_specialty,
		"has_secondary_specialty": has_secondary_specialty(),
		"cross_training_target": cross_training_target,
		"cross_training_pending": cross_training_pending(),
		"cross_training_worked_this_shift": cross_training_worked_this_shift,
		"cross_training_work_multiplier": cross_training_work_multiplier(),
		"cross_training_wage_bonus_cents": cross_training_wage_bonus_cents(),
		"assigned_lane": assigned_lane,
		"partnership_partner_id": partnership_partner_id,
		"partnership_style_id": partnership_style_id,
		"manually_routed": manually_routed,
		"current_claim": (
			current_claim.snapshot(current_operational_minute)
			if current_claim != null else {}
		),
		"morale": morale,
		"fatigue": fatigue,
		"stress": stress,
		"state": work_state,
		"state_label": state_label(),
		"progress": work_progress,
		"eggs_laid": eggs_laid,
		"career_profile": career_profile,
		"temperament_id": temperament_id,
		"temperament_label": String(temperament.get("label", "STEADY HEN")),
		"temperament_description": String(temperament.get("description", "")),
		"temperament_work_style_label": String(temperament.get("work_style_label", "STEADY RHYTHM")),
		"temperament_idle_style": int(temperament.get("idle_style", 0)),
		"temperament_motion_scale": float(temperament.get("motion_scale", 1.0)),
		"temperament_focus_scale": float(temperament.get("focus_scale", 1.0)),
		"manager_trust": manager_trust,
		"grievance": grievance,
		"career_xp": career_xp,
		"career_level": career_level(),
		"career_title": career_title(),
		"career_next_threshold": career_next_threshold(),
		"career_xp_next": career_next_threshold(),
		"career_progress": career_progress(),
		"relationship_label": relationship_label(),
		"last_personnel_action": last_personnel_action,
		"last_personnel_action_day": last_personnel_action_day,
		"last_personnel_action_serial": last_personnel_action_serial,
		"employed": employed,
		"employment_status": employment_status(),
		"available_for_hire_day": available_for_hire_day,
		"hire_count": hire_count,
		"employment_start_day": employment_start_day,
		"daily_wage_cents": daily_wage_cents(),
		"hire_cost_cents": hire_cost_cents(),
		"release_cost_cents": release_cost_cents(),
	}


func to_save_data() -> Dictionary:
	return {
		"id": id,
		"name": display_name,
		"desk_index": desk_index,
		"skill": skill,
		"accuracy": accuracy,
		"specialty": String(specialty),
		"secondary_specialty": String(secondary_specialty),
		"cross_training_target": String(cross_training_target),
		"cross_training_worked_this_shift": cross_training_worked_this_shift,
		"assigned_lane": String(assigned_lane),
		"automation_policy_id": String(automation_policy_id),
		"automation_policy_unlocked": automation_policy_unlocked,
		"partnership_partner_id": partnership_partner_id,
		"partnership_style_id": String(partnership_style_id),
		"manually_routed": manually_routed,
		"current_claim": current_claim.to_save_data() if current_claim != null else {},
		"morale": morale,
		"fatigue": fatigue,
		"stress": stress,
		"state": work_state,
		"progress": work_progress,
		"state_ticks_remaining": state_ticks_remaining,
		"eggs_laid": eggs_laid,
		"career_profile": String(career_profile),
		"manager_trust": manager_trust,
		"grievance": grievance,
		"career_xp": career_xp,
		"last_personnel_action": String(last_personnel_action),
		"last_personnel_action_day": last_personnel_action_day,
		"last_personnel_action_serial": last_personnel_action_serial,
		"employed": employed,
		"employment_status": String(employment_status()),
		"available_for_hire_day": available_for_hire_day,
		"hire_count": hire_count,
		"employment_start_day": employment_start_day,
	}


func apply_save_data(data: Dictionary) -> bool:
	if int(data.get("id", -1)) != id:
		return false
	display_name = String(data.get("name", display_name)).substr(0, 48)
	desk_index = clampi(int(data.get("desk_index", desk_index)), -1, 64)
	skill = clampf(float(data.get("skill", skill)), 0.25, 3.0)
	accuracy = clampf(float(data.get("accuracy", accuracy)), 0.25, 0.999)
	specialty = StringName(String(data.get("specialty", specialty)))
	assigned_lane = StringName(String(data.get("assigned_lane", assigned_lane)))
	var saved_automation_policy := StringName(String(data.get(
		"automation_policy_id",
		&"specialty_first",
	)))
	automation_policy_id = (
		saved_automation_policy
		if is_valid_automation_policy(saved_automation_policy) else
		&"specialty_first"
	)
	automation_policy_unlocked = bool(data.get("automation_policy_unlocked", false))
	var saved_partnership_partner_id := int(data.get("partnership_partner_id", -1))
	var saved_partnership_style_id := StringName(String(data.get("partnership_style_id", "")))
	if (
		saved_partnership_partner_id < -1
		or saved_partnership_partner_id > 64
		or saved_partnership_partner_id == id
		or not is_valid_partnership_style(saved_partnership_style_id)
		or (saved_partnership_style_id == &"") != (saved_partnership_partner_id == -1)
	):
		return false
	partnership_partner_id = saved_partnership_partner_id
	partnership_style_id = saved_partnership_style_id
	manually_routed = (
		bool(data.get("manually_routed", false))
		and assigned_lane != &"auto"
	)
	morale = clampf(float(data.get("morale", morale)), 0.0, 100.0)
	fatigue = clampf(float(data.get("fatigue", fatigue)), 0.0, 100.0)
	stress = clampf(float(data.get("stress", stress)), 0.0, 100.0)
	work_state = clampi(
		int(data.get("state", WorkState.IDLE)),
		WorkState.IDLE,
		WorkState.BREAK
	)
	work_progress = clampf(float(data.get("progress", 0.0)), 0.0, 100.0)
	state_ticks_remaining = clampi(int(data.get("state_ticks_remaining", 0)), 0, 10000)
	eggs_laid = maxi(0, int(data.get("eggs_laid", 0)))
	var saved_profile := StringName(String(data.get(
		"career_profile",
		default_career_profile(id)
	)))
	career_profile = (
		saved_profile
		if is_valid_career_profile(saved_profile)
		else default_career_profile(id)
	)
	manager_trust = clampf(float(data.get("manager_trust", 58.0)), 0.0, 100.0)
	grievance = clampf(float(data.get("grievance", 6.0)), 0.0, 100.0)
	career_xp = clampi(int(data.get("career_xp", 0)), 0, MAX_CAREER_XP)
	secondary_specialty = StringName(String(data.get("secondary_specialty", "")))
	cross_training_target = StringName(String(data.get("cross_training_target", "")))
	var saved_training_worked: Variant = data.get("cross_training_worked_this_shift", false)
	if typeof(saved_training_worked) != TYPE_BOOL:
		return false
	cross_training_worked_this_shift = bool(saved_training_worked)
	if (
		(secondary_specialty != &"" and secondary_specialty == specialty)
		or (cross_training_target != &"" and cross_training_target == specialty)
		or (secondary_specialty != &"" and cross_training_target != &"")
		or ((secondary_specialty != &"" or cross_training_target != &"") and career_level() < 1)
		or (cross_training_target == &"" and cross_training_worked_this_shift)
	):
		return false
	var saved_action := StringName(String(data.get("last_personnel_action", "")))
	last_personnel_action = saved_action if is_valid_personnel_action(saved_action) else &""
	last_personnel_action_day = clampi(
		int(data.get("last_personnel_action_day", 0)),
		0,
		9999
	)
	last_personnel_action_serial = clampi(
		int(data.get("last_personnel_action_serial", 0)),
		0,
		2_000_000_000
	)
	if last_personnel_action == &"":
		last_personnel_action_day = 0
		last_personnel_action_serial = 0
	var saved_employed: Variant = data.get("employed", true)
	if typeof(saved_employed) != TYPE_BOOL:
		return false
	employed = bool(saved_employed)
	var saved_employment_status := StringName(String(data.get(
		"employment_status",
		String(EMPLOYMENT_STATUS_EMPLOYED if employed else EMPLOYMENT_STATUS_APPLICANT)
	)))
	if saved_employment_status != employment_status():
		return false
	available_for_hire_day = clampi(
		int(data.get("available_for_hire_day", 0)),
		0,
		10000
	)
	hire_count = clampi(int(data.get("hire_count", 0)), 0, 9999)
	employment_start_day = clampi(
		int(data.get("employment_start_day", 1 if employed else 0)),
		0,
		9999
	)
	var claim_data := data.get("current_claim", {}) as Dictionary
	current_claim = ClaimState.from_save_data(claim_data) if not claim_data.is_empty() else null
	return true
