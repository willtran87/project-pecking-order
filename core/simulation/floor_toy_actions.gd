class_name FloorToyActions
extends RefCounted

## Deterministic simulation authority for Continuous Incremental Coop mode and
## tactile floor actions. Zero wall-clock or unseeded RNG reads.

const MAX_DESK_INBOX_SLOTS := 2

const INCREMENTAL_UPGRADE_ORDER: Array[StringName] = [
	&"expand_flock",
	&"peck_speed",
	&"shell_value",
	&"golden_genetics",
	&"auto_sweeper",
	&"coop_espresso",
]

const INCREMENTAL_DEFS := {
	&"expand_flock": {
		"title": "EXPAND FLOCK",
		"base_cost_cents": 1500,
		"growth": 2.00,
		"max_level": 5,
	},
	&"peck_speed": {
		"title": "PECK AUTOMATION",
		"base_cost_cents": 1200,
		"growth": 1.65,
		"max_level": 99,
	},
	&"shell_value": {
		"title": "SHELL VALUE",
		"base_cost_cents": 1500,
		"growth": 1.72,
		"max_level": 99,
	},
	&"golden_genetics": {
		"title": "GOLDEN GENETICS",
		"base_cost_cents": 3000,
		"growth": 1.82,
		"max_level": 10,
	},
	&"auto_sweeper": {
		"title": "AUTO-SWEEPER",
		"base_cost_cents": 2000,
		"growth": 1.80,
		"max_level": 99,
	},
	&"coop_espresso": {
		"title": "COOP ESPRESSO",
		"base_cost_cents": 1800,
		"growth": 1.75,
		"max_level": 99,
	},
}


static func enable_continuous_economy(sim: Object) -> void:
	if sim == null:
		return
	var first_boot: bool = not bool(sim.get("continuous_economy_mode"))
	sim.set("continuous_economy_mode", true)
	sim.set("manual_routing_only", false)
	var pending: Dictionary = sim.get("pending_decision") as Dictionary
	if pending != null:
		pending.clear()
	sim.set("shift_phase", 1) # ShiftPhase.RUNNING
	if first_boot and int(sim.day) == 1 and int(sim.eggs_total) == 0:
		sim.office_capacity = 1
		sim.revenue_cents = 2500
		sim.quota_target = 6
		for w_val in sim.workers:
			var w := w_val as ChickenState
			if w == null:
				continue
			if w.id == 0:
				w.employed = true
				w.desk_index = 0
				w.available_for_hire_day = 0
				w.assigned_lane = &"auto"
				w.manually_routed = false
				sim.set_worker_at_workstation(w.id, true)
			else:
				w.employed = false
				w.desk_index = -1
				w.available_for_hire_day = 1
				w.current_claim = null
				w.work_state = ChickenState.WorkState.IDLE
				w.work_progress = 0.0
				w.desk_inbox_lanes.clear()
				sim.set_worker_at_workstation(w.id, false)
		_trim_initial_claims_for_solo_start(sim, 3)
	else:
		for w_val in sim.workers:
			var w := w_val as ChickenState
			if w != null and w.employed:
				w.assigned_lane = &"auto"
				w.manually_routed = false
				sim.set_worker_at_workstation(w.id, true)
	_refill_continuous_claims(sim)
	sim.office_capacity_changed.emit(int(sim.office_capacity), 0)
	sim.shift_phase_changed.emit(1)
	sim.snapshot_changed.emit(sim.snapshot())


static func _trim_initial_claims_for_solo_start(sim: Object, max_total: int) -> void:
	var guard := 0
	while int(sim.claims_waiting) > max_total and guard < 16:
		guard += 1
		var removed_any := false
		for lane in [&"nest_damage", &"predator_loss", &"appeals"]:
			if int(sim.claim_queue_count(lane)) > 1 and int(sim.claims_waiting) > max_total:
				var idx: int = int(sim._earliest_claim_index(lane))
				if sim._remove_claim_at(lane, idx) != null:
					removed_any = true
		if not removed_any:
			break


static func reset_continuous_economy(sim: Object, fresh_state: Dictionary) -> void:
	if sim == null:
		return
	var levels: Dictionary = sim.get("incremental_levels") as Dictionary
	if levels != null:
		levels.clear()
	sim.restore_save_state(fresh_state)
	sim.set("continuous_economy_mode", false)
	enable_continuous_economy(sim)


static func incremental_level(sim: Object, upgrade_id: StringName) -> int:
	if sim == null:
		return 0
	var levels: Dictionary = sim.get("incremental_levels") as Dictionary
	return int(levels.get(upgrade_id, 0))


static func incremental_cost_cents(sim: Object, upgrade_id: StringName) -> int:
	var def: Dictionary = INCREMENTAL_DEFS.get(upgrade_id, {}) as Dictionary
	if def.is_empty():
		return 999999
	var lvl := incremental_level(sim, upgrade_id)
	var base := float(def.get("base_cost_cents", 1500))
	var growth := float(def.get("growth", 1.75))
	return roundi(base * pow(growth, float(lvl)) / 100.0) * 100


static func incremental_catalog(sim: Object) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var cash: int = int(sim.get("revenue_cents")) if sim != null else 0
	var employed_count := _employed_worker_count(sim)
	for up_id in INCREMENTAL_UPGRADE_ORDER:
		var def: Dictionary = INCREMENTAL_DEFS[up_id] as Dictionary
		var lvl := incremental_level(sim, up_id)
		var max_lvl := int(def.get("max_level", 99))
		var cost := incremental_cost_cents(sim, up_id)
		var desc := ""
		var is_maxed := lvl >= max_lvl
		match up_id:
			&"expand_flock":
				var next_hen := _find_next_bench_hen(sim)
				if next_hen == null or employed_count >= 6:
					is_maxed = true
					desc = "All 6 Squares Active (6/6)"
				else:
					desc = "Unlock Square %d · %s (%d/6)" % [
						employed_count + 1,
						next_hen.display_name,
						employed_count,
					]
			&"peck_speed":
				desc = "+28%% Global Peck Speed (×%.2f)" % peck_speed_multiplier(sim)
			&"shell_value":
				desc = "+35%% Egg Payout (×%.2f)" % egg_value_multiplier(sim)
			&"golden_genetics":
				desc = "%d%% Golden Chance (4× Value)" % roundi(golden_egg_chance(sim, null) * 100.0)
			&"auto_sweeper":
				desc = "Unlock Auto-Sweep (+$3/egg)" if lvl == 0 else "Auto-Sweep +$%d / Egg" % sweep_bonus_dollars(sim)
			&"coop_espresso":
				desc = "-Fatigue/Stress & -25% Crack Risk"
		rows.append({
			"id": up_id,
			"title": String(def.get("title", "")),
			"level": lvl,
			"max_level": max_lvl,
			"cost_cents": cost,
			"affordable": cash >= cost and not is_maxed,
			"maxed": is_maxed,
			"description": desc,
		})
	return rows


static func purchase_incremental_upgrade(sim: Object, upgrade_id: StringName) -> Dictionary:
	if sim == null or not INCREMENTAL_DEFS.has(upgrade_id):
		return {"accepted": false, "reason": "UNKNOWN UPGRADE"}
	var def: Dictionary = INCREMENTAL_DEFS[upgrade_id] as Dictionary
	var lvl := incremental_level(sim, upgrade_id)
	var max_lvl := int(def.get("max_level", 99))
	if lvl >= max_lvl or (upgrade_id == &"expand_flock" and _find_next_bench_hen(sim) == null):
		return {"accepted": false, "reason": "FULL FLOCK (6/6 DESKS)"}
	var cost := incremental_cost_cents(sim, upgrade_id)
	if int(sim.revenue_cents) < cost:
		return {"accepted": false, "reason": "NEED $%d" % (cost / 100)}
	sim.revenue_cents -= cost
	var levels: Dictionary = sim.get("incremental_levels") as Dictionary
	levels[upgrade_id] = lvl + 1
	var hired_id := -1
	var hired_name := ""
	if upgrade_id == &"expand_flock":
		var hired_hen := _hire_next_bench_hen(sim)
		if hired_hen != null:
			hired_id = hired_hen.id
			hired_name = hired_hen.display_name.to_upper()
	sim.snapshot_changed.emit(sim.snapshot())
	return {
		"accepted": true,
		"upgrade_id": upgrade_id,
		"level": lvl + 1,
		"cost_cents": cost,
		"hired_worker_id": hired_id,
		"label": (
			"SQUARE %d UNLOCKED  ·  %s WORKING! (%d/6)" % [_employed_worker_count(sim), hired_name, _employed_worker_count(sim)]
			if hired_id >= 0 else
			"%s UPGRADED TO LV.%d!" % [String(def.get("title", "UPGRADE")), lvl + 1]
		),
	}


static func _find_next_bench_hen(sim: Object) -> ChickenState:
	if sim == null:
		return null
	for w_val in sim.workers:
		var w := w_val as ChickenState
		if w != null and not w.employed:
			return w
	return null


static func _hire_next_bench_hen(sim: Object) -> ChickenState:
	var w := _find_next_bench_hen(sim)
	if w == null:
		return null
	var target_cap: int = mini(6, maxi(int(sim.office_capacity), _employed_worker_count(sim)) + 1)
	if target_cap > int(sim.office_capacity):
		sim.office_capacity = target_cap
		sim.office_capacity_changed.emit(int(sim.office_capacity), 0)
	var desk: int = int(sim._lowest_vacant_desk())
	if desk < 0:
		desk = clampi(w.id, 0, 5)
	w.desk_index = desk
	w.available_for_hire_day = 0
	w.employed = true
	w.hire_count += 1
	w.employment_start_day = int(sim.day)
	w.assigned_lane = &"auto"
	w.manually_routed = false
	w.current_claim = null
	w.work_state = ChickenState.WorkState.IDLE
	w.work_progress = 0.0
	w.morale = 84.0
	w.fatigue = 0.0
	w.stress = 6.0
	sim.set_worker_at_workstation(w.id, true)
	_refill_continuous_claims(sim)
	return w


static func peck_speed_multiplier(sim: Object) -> float:
	if sim == null or not bool(sim.get("continuous_economy_mode")):
		return 1.0
	var speed_lvl := incremental_level(sim, &"peck_speed")
	return pow(1.28, float(speed_lvl))


static func egg_value_multiplier(sim: Object) -> float:
	if sim == null or not bool(sim.get("continuous_economy_mode")):
		return 1.0
	var val_lvl := incremental_level(sim, &"shell_value")
	return pow(1.35, float(val_lvl))


static func scaled_base_egg_cents(sim: Object, claim: ClaimState) -> int:
	var raw := claim.value_cents if claim != null else 420
	if sim == null or not bool(sim.get("continuous_economy_mode")):
		return raw
	return maxi(100, roundi(float(raw) * egg_value_multiplier(sim)))


static func crack_risk_multiplier(sim: Object) -> float:
	if sim == null or not bool(sim.get("continuous_economy_mode")):
		return 1.0
	var esp_lvl := incremental_level(sim, &"coop_espresso")
	return pow(0.72, float(esp_lvl)) * 0.65


static func golden_egg_chance(sim: Object, worker: ChickenState) -> float:
	var morale := worker.morale if worker != null else 75.0
	var mod := float(sim.get("_incident_golden_modifier")) if sim != null else 0.0
	var base := clampf(0.025 + maxf(0.0, morale - 70.0) * 0.0005 + mod, 0.025, 0.08)
	if sim == null or not bool(sim.get("continuous_economy_mode")):
		return base
	var gen_lvl := incremental_level(sim, &"golden_genetics")
	return clampf(0.05 + float(gen_lvl) * 0.08, 0.05, 0.85)


static func sweep_bonus_dollars(sim: Object) -> int:
	var sw_lvl := incremental_level(sim, &"auto_sweeper")
	var val_mult := egg_value_multiplier(sim)
	return maxi(2, roundi((2.0 + float(sw_lvl) * 2.5) * sqrt(val_mult)))


static func tick_continuous_economy(sim: Object) -> void:
	if sim == null:
		return
	var esp_lvl := incremental_level(sim, &"coop_espresso")
	if esp_lvl > 0:
		var recovery := 0.32 * float(esp_lvl)
		for w_val in sim.workers:
			var w := w_val as ChickenState
			if w != null and w.employed:
				w.fatigue = maxf(0.0, w.fatigue - recovery)
				w.stress = maxf(0.0, w.stress - recovery * 0.85)
				w.morale = minf(100.0, w.morale + 0.12 * float(esp_lvl))
	_refill_continuous_claims(sim)
	if int(sim.minute_of_day) >= int(sim.SHIFT_END_MINUTE):
		var cur_day: int = int(sim.day)
		var eggs_done: int = int(sim.eggs_today)
		var quota_goal: int = maxi(1, int(sim.quota_target))
		var met := eggs_done >= quota_goal
		var day_bonus_cents := roundi(2500.0 * float(cur_day) * egg_value_multiplier(sim)) if met else 800 * cur_day
		sim.revenue_cents += day_bonus_cents
		sim.day = cur_day + 1
		sim.minute_of_day = int(sim.SHIFT_START_MINUTE)
		sim.quota_target = quota_goal + 4
		sim.eggs_today = 0
		sim.cracked_today = 0
		sim.golden_today = 0
		sim.feed_party_used_today = false
		for w_val in sim.workers:
			var w := w_val as ChickenState
			if w != null and w.employed:
				w.fatigue = maxf(0.0, w.fatigue - 22.0)
				w.stress = maxf(0.0, w.stress - 16.0)
				w.morale = minf(100.0, w.morale + 8.0)
		sim.announcement_posted.emit(
			"DAY %d ROLLOVER  ·  +$%d DAILY PAYOUT!" % [int(sim.day), day_bonus_cents / 100]
		)


static func _refill_continuous_claims(sim: Object) -> void:
	var active_hens := maxi(1, _employed_worker_count(sim))
	var target_buffer := mini(12, active_hens * 2 + 1)
	var guard := 0
	while int(sim.claims_waiting) < target_buffer and guard < 8:
		guard += 1
		var lane: StringName = sim._choose_arrival_lane()
		if not bool(sim._enqueue_new_claim(lane)):
			break


static func _employed_worker_count(sim: Object) -> int:
	if sim == null:
		return 0
	var n := 0
	for w_val in sim.workers:
		var w := w_val as ChickenState
		if w != null and w.employed:
			n += 1
	return n


static func queue_desk_inbox(sim: Object, worker_id: int, lane: StringName) -> Dictionary:
	if sim == null:
		return {"accepted": false, "reason": "SIMULATION UNAVAILABLE"}
	var target: ChickenState = _find_employed_worker(sim, worker_id)
	if target == null:
		return {"accepted": false, "reason": "CHOOSE AN EMPLOYED HEN"}
	var waiting_in_lane: int = int(sim.claim_queue_count(lane))
	var already_reserved := 0
	for existing_lane in target.desk_inbox_lanes:
		if existing_lane == lane:
			already_reserved += 1
	if waiting_in_lane <= already_reserved:
		return {"accepted": false, "reason": "NO MORE %s FILES WAITING" % String(lane).replace("_", " ").to_upper()}
	if target.work_state == ChickenState.WorkState.IDLE and target.current_claim == null and bool(sim.is_worker_at_workstation(target.id)):
		var idx: int = int(sim._earliest_claim_index(lane))
		var pulled: ClaimState = sim._remove_claim_at(lane, idx) as ClaimState
		if pulled != null:
			target.current_claim = pulled
			target.work_state = ChickenState.WorkState.WORKING
			target.work_progress = 0.0
			target.hand_sorted_active = true
			sim._bind_routing_golden_target()
			sim.snapshot_changed.emit(sim.snapshot())
			return {
				"accepted": true,
				"worker_id": target.id,
				"worker_name": target.display_name,
				"lane": lane,
				"inbox_count": target.desk_inbox_lanes.size(),
				"label": "HAND-DELIVERED TO %s  ·  +25%% SPEED!" % target.display_name.to_upper(),
			}
	if target.desk_inbox_lanes.size() >= MAX_DESK_INBOX_SLOTS:
		return {
			"accepted": false,
			"reason": "%s'S DESK INBOX IS FULL (2 / 2 FILES)" % target.display_name.to_upper(),
		}
	target.desk_inbox_lanes.append(lane)
	sim.snapshot_changed.emit(sim.snapshot())
	return {
		"accepted": true,
		"worker_id": target.id,
		"worker_name": target.display_name,
		"lane": lane,
		"inbox_count": target.desk_inbox_lanes.size(),
		"label": "QUEUED IN %s'S DESK INBOX (%d / %d)  ·  +25%% SPEED" % [
			target.display_name.to_upper(),
			target.desk_inbox_lanes.size(),
			MAX_DESK_INBOX_SLOTS,
		],
	}


static func try_pull_desk_inbox(sim: Object, worker: ChickenState) -> ClaimState:
	while not worker.desk_inbox_lanes.is_empty():
		var next_lane: StringName = worker.desk_inbox_lanes.pop_front()
		var idx: int = int(sim._earliest_claim_index(next_lane))
		if idx >= 0:
			var pulled: ClaimState = sim._remove_claim_at(next_lane, idx) as ClaimState
			if pulled != null:
				worker.hand_sorted_active = true
				return pulled
	worker.hand_sorted_active = false
	if bool(sim.get("manual_routing_only")):
		return null
	return sim._take_claim_for_worker(worker) as ClaimState


static func perform(
	sim: Object,
	action_id: StringName,
	worker_id: int = -1,
) -> Dictionary:
	if sim == null:
		return {"accepted": false, "reason": "SHIFT NOT RUNNING"}
	if action_id == &"toggle_manual_routing":
		var next_manual: bool = not bool(sim.get("manual_routing_only"))
		sim.set("manual_routing_only", next_manual)
		sim.snapshot_changed.emit(sim.snapshot())
		return {
			"accepted": true,
			"action_id": action_id,
			"manual_only": next_manual,
			"label": (
				"MANUAL INBOX MODE  ·  DRAG FILES TO DESKS (+25% SPEED)"
				if next_manual else
				"AUTO-PULL MODE  ·  HENS PULL FILES AUTOMATICALLY"
			),
		}
	if int(sim.get("shift_phase")) != 1:
		return {"accepted": false, "reason": "SHIFT NOT RUNNING"}
	var target: ChickenState = _find_employed_worker(sim, worker_id)
	match action_id:
		&"click_peck_boost":
			if target == null:
				return {"accepted": false, "reason": "CLICK A WORKING HEN"}
			if target.work_state == ChickenState.WorkState.BREAK:
				target.work_state = ChickenState.WorkState.IDLE
				target.state_ticks_remaining = 0
			if target.current_claim == null and bool(sim.is_worker_at_workstation(target.id)):
				var pulled: ClaimState = try_pull_desk_inbox(sim, target)
				if pulled != null:
					target.current_claim = pulled
					target.work_state = ChickenState.WorkState.WORKING
			if target.current_claim != null and target.work_state == ChickenState.WorkState.WORKING:
				var boost := 22.0 + float(incremental_level(sim, &"peck_speed")) * 3.0
				target.work_progress = minf(100.0, target.work_progress + boost)
				if target.work_progress >= 100.0 and bool(sim.is_worker_at_workstation(target.id)):
					target.work_state = ChickenState.WorkState.LAYING
					target.state_ticks_remaining = 2
				sim.snapshot_changed.emit(sim.snapshot())
				return {
					"accepted": true,
					"action_id": action_id,
					"worker_id": target.id,
					"boost": roundi(boost),
					"label": "+%d%% PECK BOOST!" % roundi(boost),
				}
			return {"accepted": false, "reason": "WAITING FOR NEXT FILE"}
		&"collect_fresh_egg":
			var bonus_cents := sweep_bonus_dollars(sim) * 100
			sim.revenue_cents += bonus_cents
			if target != null:
				target.morale = minf(100.0, target.morale + 2.5)
				target.stress = maxf(0.0, target.stress - 1.5)
			sim.snapshot_changed.emit(sim.snapshot())
			return {
				"accepted": true,
				"action_id": action_id,
				"cash_delta_cents": bonus_cents,
				"label": "+$%d FRESH EGG!" % (bonus_cents / 100),
			}
		&"deliver_coffee":
			if target == null:
				return {"accepted": false, "reason": "DROP COFFEE ON AN EMPLOYED HEN"}
			var cost_cents := 300
			if int(sim.spendable_fund_cents()) < cost_cents:
				return {"accepted": false, "reason": "NEED $3 FOR COFFEE"}
			sim.revenue_cents -= cost_cents
			target.fatigue = maxf(0.0, target.fatigue - 28.0)
			target.stress = maxf(0.0, target.stress - 16.0)
			target.morale = minf(100.0, target.morale + 10.0)
			sim.snapshot_changed.emit(sim.snapshot())
			return {
				"accepted": true,
				"action_id": action_id,
				"worker_id": target.id,
				"cash_delta_cents": -cost_cents,
				"label": "HOT COFFEE (-$3)  ·  %s REFRESHED!" % target.display_name.to_upper(),
			}
		&"couch_break":
			if target == null:
				return {"accepted": false, "reason": "CHOOSE A HEN"}
			target.fatigue = maxf(0.0, target.fatigue - 32.0)
			target.stress = maxf(0.0, target.stress - 26.0)
			target.morale = minf(100.0, target.morale + 10.0)
			sim.snapshot_changed.emit(sim.snapshot())
			return {
				"accepted": true,
				"action_id": action_id,
				"worker_id": target.id,
				"label": "%s RESTED  ·  STRESS & FATIGUE DOWN" % target.display_name.to_upper(),
			}
		&"fix_copier_jam":
			var fix_bonus := 400 * maxi(1, roundi(egg_value_multiplier(sim)))
			sim.revenue_cents += fix_bonus
			for w_val in sim.workers:
				var w := w_val as ChickenState
				if w != null and w.employed:
					w.stress = maxf(0.0, w.stress - 5.0)
			sim.snapshot_changed.emit(sim.snapshot())
			return {
				"accepted": true,
				"action_id": action_id,
				"cash_delta_cents": fix_bonus,
				"label": "COPIER UNJAMMED!  ·  +$%d BONUS" % (fix_bonus / 100),
			}
		&"shoo_fox_bonus":
			var fox_bounty := 600 * maxi(1, roundi(egg_value_multiplier(sim)))
			sim.revenue_cents += fox_bounty
			for w_val in sim.workers:
				var w := w_val as ChickenState
				if w != null and w.employed:
					w.morale = minf(100.0, w.morale + 5.0)
					w.stress = maxf(0.0, w.stress - 4.0)
			sim.snapshot_changed.emit(sim.snapshot())
			return {
				"accepted": true,
				"action_id": action_id,
				"cash_delta_cents": fox_bounty,
				"label": "FOX CHASED OUT!  ·  +$%d BOUNTY" % (fox_bounty / 100),
			}
		&"fox_raid_loss":
			var loss: int = mini(maxi(0, int(sim.revenue_cents)), 600)
			sim.revenue_cents -= loss
			sim.snapshot_changed.emit(sim.snapshot())
			return {
				"accepted": true,
				"action_id": action_id,
				"cash_delta_cents": -loss,
				"label": "FOX RAIDED BASKET!  ·  -$%d" % (loss / 100),
			}
	return {"accepted": false, "reason": "UNKNOWN ACTION"}


static func _find_employed_worker(sim: Object, worker_id: int) -> ChickenState:
	if worker_id < 0:
		return null
	for worker_val in sim.workers:
		var worker := worker_val as ChickenState
		if worker != null and worker.id == worker_id and worker.employed:
			return worker
	return null
