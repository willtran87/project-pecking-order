class_name FloorToyActions
extends RefCounted

## Deterministic simulation authority for Rotisserie Tribute Roguelike mode,
## Continuous Incremental Coop, and tactile floor actions. Zero wall-clock or unseeded RNG reads.

const TributeRunStateScript := preload("res://core/roguelike/tribute_run_state.gd")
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


static func tribute_run_state(sim: Object) -> TributeRunState:
	if sim == null or not sim.has_meta(&"tribute_run_state"):
		return null
	return sim.get_meta(&"tribute_run_state") as TributeRunState


static func ensure_tribute_run_state(sim: Object) -> TributeRunState:
	var existing := tribute_run_state(sim)
	if existing != null:
		return existing
	var created := TributeRunStateScript.new(int(sim.get("seed_value")) if sim.get("seed_value") != null else 20261130)
	sim.set_meta(&"tribute_run_state", created)
	return created


static func ring_tribute_bell(sim: Object, fox_was_lurking: bool = false) -> Dictionary:
	var run := tribute_run_state(sim)
	if run == null:
		return {"accepted": false}
	return run.ring_work_bell(sim, fox_was_lurking)


static func settle_tribute_after_bell(sim: Object) -> Dictionary:
	var run := tribute_run_state(sim)
	if run == null:
		return {}
	return run.settle_after_bell_if_done(sim)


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
	var run := ensure_tribute_run_state(sim)
	if first_boot and run.shifts_cleared == 0 and run.quota_pts == 0 and run.total_eggs_in_run == 0:
		run.start_new_run(sim, 20261130 + int(sim.day))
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
	var prev_deck_id: StringName = &"standard_coop"
	var existing_run := tribute_run_state(sim)
	if existing_run != null and not existing_run.selected_deck_id.is_empty():
		prev_deck_id = existing_run.selected_deck_id
	var levels: Dictionary = sim.get("incremental_levels") as Dictionary
	if levels != null:
		levels.clear()
	if sim.has_meta(&"tribute_run_state"):
		sim.remove_meta(&"tribute_run_state")
	sim.restore_save_state(fresh_state)
	var next_run := ensure_tribute_run_state(sim)
	next_run.selected_deck_id = prev_deck_id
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
	if tribute_run_state(sim) != null:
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
	var run := tribute_run_state(sim)
	if run != null:
		return 1.25 if run.active_boss_id() in [&"farmers_harvest", &"overtime_audit"] else 0.78
	var esp_lvl := incremental_level(sim, &"coop_espresso")
	return pow(0.72, float(esp_lvl)) * 0.65


static func golden_egg_chance(sim: Object, worker: ChickenState) -> float:
	var morale := worker.morale if worker != null else 75.0
	var mod := float(sim.get("_incident_golden_modifier")) if sim != null else 0.0
	var base := clampf(0.025 + maxf(0.0, morale - 70.0) * 0.0005 + mod, 0.025, 0.08)
	if sim == null or not bool(sim.get("continuous_economy_mode")):
		return base
	var run := tribute_run_state(sim)
	if run != null:
		return clampf(0.10 + float(run.relic_stacks(&"golden_goose_cert")) * 0.28, 0.10, 0.90)
	var gen_lvl := incremental_level(sim, &"golden_genetics")
	return clampf(0.05 + float(gen_lvl) * 0.08, 0.05, 0.85)


static func sweep_bonus_dollars(sim: Object) -> int:
	var sw_lvl := incremental_level(sim, &"auto_sweeper")
	var val_mult := egg_value_multiplier(sim)
	return maxi(2, roundi((2.0 + float(sw_lvl) * 2.5) * sqrt(val_mult)))


static func tick_continuous_economy(sim: Object) -> void:
	if sim == null:
		return
	_refill_continuous_claims(sim)
	if tribute_run_state(sim) != null:
		# TributeRunState.step_realtime owns the shift timer, boss rules, and Tribute settlement.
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
	var run := tribute_run_state(sim)
	if run != null:
		match action_id:
			&"tribute_cycle_deck":
				var next_deck := run.cycle_starter_deck(1 if worker_id >= 0 else -1)
				sim.snapshot_changed.emit(sim.snapshot())
				return {"accepted": true, "deck_id": next_deck}
			&"tribute_buy_memo":
				return run.buy_shop_memo(sim)
			&"tribute_use_memo":
				var slot_idx := worker_id % 10
				var fox_flag := (worker_id / 10) > 0
				return run.use_pocket_memo(sim, slot_idx, fox_flag)
			&"tribute_toggle_card":
				var t_res := run.toggle_hand_card(worker_id)
				sim.snapshot_changed.emit(sim.snapshot())
				return t_res
			&"tribute_shred_claims":
				return run.shred_selected_claims(sim)
			&"tribute_move_relic":
				var r_idx := absi(worker_id) / 10 - 1
				var dir := 1 if worker_id > 0 else -1
				if r_idx >= 0 and r_idx < TributeRunDefs.RELIC_ORDER.size():
					var r_id := TributeRunDefs.RELIC_ORDER[r_idx]
					var mv := run.move_relic_in_order(r_id, dir)
					sim.snapshot_changed.emit(sim.snapshot())
					return mv
				return {"accepted": false}
			&"tribute_skip_shift":
				return run.skip_current_shift(sim)
			&"tribute_buy_stamp":
				return run.buy_shop_stamp(sim)
			&"tribute_buy_policy":
				return run.buy_shop_policy(sim)
			&"tribute_buy_voucher":
				return run.buy_shop_voucher(sim)
			&"tribute_open_pack":
				return run.open_shop_pack(sim)
			&"tribute_pick_pack":
				return run.pick_booster_pack_choice(sim, worker_id)
			&"tribute_skip_pack":
				return run.skip_booster_pack(sim)
			&"xerox_floor_copy":
				return run.xerox_floor_copy(sim)
			&"tribute_open_hr_draft":
				return run.open_hr_dossier_draft(sim)
			&"tribute_close_hr_draft":
				return run.close_hr_dossier_draft(sim)
			&"tribute_pick_hr_candidate":
				var pick_res := run.pick_hr_candidate(sim, worker_id)
				if bool(pick_res.get("accepted", false)):
					_refill_continuous_claims(sim)
				return pick_res
			&"tribute_buy_offer":
				return run.buy_shop_offer(sim, worker_id)
			&"tribute_reroll_shop":
				return run.reroll_shop(sim)
			&"tribute_buy_hen_plot":
				var plot_res := run.buy_next_hen_plot(sim)
				if bool(plot_res.get("accepted", false)):
					_refill_continuous_claims(sim)
				return plot_res
			&"tribute_next_shift":
				run.advance_from_shop_to_next_shift(sim)
				var boss_fox := run.active_boss_id() in [&"fox_subpoena", &"farmers_harvest", &"overtime_audit"]
				return {"accepted": true, "shift_number": run.shift_number, "spawn_boss_fox": boss_fox}
			&"tribute_cash_out_early":
				return run.cash_out_early_if_quota_met(sim)
			&"tribute_enter_overtime":
				run.enter_endless_overtime(sim)
				return {"accepted": true}
			&"tribute_pin_rooster":
				var pin_res := run.pin_rooster_to_worker(worker_id)
				sim.snapshot_changed.emit(sim.snapshot())
				return pin_res
			&"tribute_swap_desks":
				var a_id := worker_id / 100
				var b_id := worker_id % 100
				var w_a := _find_employed_worker(sim, a_id)
				var w_b := _find_employed_worker(sim, b_id)
				if w_a == null or w_b == null or w_a.id == w_b.id:
					return {"accepted": false, "reason": "PICK TWO DIFFERENT HENS"}
				var tmp_desk := w_a.desk_index
				w_a.desk_index = w_b.desk_index
				w_b.desk_index = tmp_desk
				sim.set_worker_at_workstation(w_a.id, true)
				sim.set_worker_at_workstation(w_b.id, true)
				run.last_combo_headline = "PERCHES SWAPPED: %s <-> %s! Check your new Neighbor Synergies!" % [
					w_a.display_name.to_upper(),
					w_b.display_name.to_upper(),
				]
				sim.snapshot_changed.emit(sim.snapshot())
				return {
					"accepted": true,
					"worker_a_id": w_a.id,
					"worker_b_id": w_b.id,
					"desk_a": w_a.desk_index,
					"desk_b": w_b.desk_index,
					"label": "%s <-> %s SWAPPED!" % [w_a.display_name.to_upper(), w_b.display_name.to_upper()],
				}
			&"drinking_bird_decoy":
				var used_shift := int(sim.get_meta(&"drinking_bird_shift_used", -1))
				if used_shift == run.shift_number:
					return {"accepted": false, "reason": "DECOY ALREADY DEPLOYED THIS SHIFT"}
				var decoy_cost := 400
				if int(sim.revenue_cents) < decoy_cost:
					return {"accepted": false, "reason": "NEED $4 FOR DRINKING BIRD DECOY"}
				var d_target := _find_employed_worker(sim, worker_id)
				if d_target == null and run.pinned_rooster_worker_id >= 0:
					d_target = _find_employed_worker(sim, run.pinned_rooster_worker_id)
				if d_target == null:
					for w_val in sim.workers:
						var cand := w_val as ChickenState
						if cand != null and cand.employed:
							d_target = cand
							break
				if d_target == null:
					return {"accepted": false, "reason": "NO ACTIVE HEN"}
				sim.revenue_cents -= decoy_cost
				sim.set_meta(&"drinking_bird_shift_used", run.shift_number)
				d_target.stress = maxf(0.0, d_target.stress - 38.0)
				d_target.fatigue = maxf(0.0, d_target.fatigue - 30.0)
				d_target.morale = minf(100.0, d_target.morale + 14.0)
				run.shift_mult += 0.20
				run.last_combo_headline = "DRINKING BIRD DECOY ON %s! Rooster fooled: -38%% Stress & +0.20× Shift Mult!" % d_target.display_name.to_upper()
				sim.snapshot_changed.emit(sim.snapshot())
				return {
					"accepted": true,
					"worker_id": d_target.id,
					"desk_index": d_target.desk_index,
					"label": "DECOY DEPLOYED! -38% STRESS & +0.20×!",
				}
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
			if run != null:
				return run.pin_rooster_to_worker(worker_id)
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
			if run != null:
				var cof_res := run.on_coffee_delivered(sim, target.id)
				if not bool(cof_res.get("accepted", false)):
					return cof_res
				return {
					"accepted": true,
					"action_id": action_id,
					"worker_id": target.id,
					"label": String(cof_res.get("label", "ESPRESSO CHARGED!")),
				}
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
			if run != null:
				var c_res := run.on_couch_break(sim, target.id)
				if not bool(c_res.get("accepted", false)):
					return c_res
				return {
					"accepted": true,
					"action_id": action_id,
					"worker_id": target.id,
					"label": String(c_res.get("label", "COUCH BREAK!")),
				}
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
			if run != null:
				var jam_res := run.on_copier_unjammed(sim)
				for w_val in sim.workers:
					var w := w_val as ChickenState
					if w != null and w.employed:
						w.stress = maxf(0.0, w.stress - 5.0)
				sim.snapshot_changed.emit(sim.snapshot())
				return {
					"accepted": true,
					"action_id": action_id,
					"pts_delta": int(jam_res.get("pts_delta", 0)),
					"label": String(jam_res.get("label", "COPIER UNJAMMED!")),
				}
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
			if run != null:
				var fox_res := run.on_fox_shooed()
				for w_val in sim.workers:
					var w := w_val as ChickenState
					if w != null and w.employed:
						w.morale = minf(100.0, w.morale + 6.0)
						w.stress = maxf(0.0, w.stress - 5.0)
				sim.snapshot_changed.emit(sim.snapshot())
				return {
					"accepted": true,
					"action_id": action_id,
					"pts_delta": int(fox_res.get("pts_delta", 0)),
					"label": String(fox_res.get("label", "FOX BOUNCED!")),
				}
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
			if run != null:
				var loss_res := run.on_fox_raid_succeeded()
				sim.snapshot_changed.emit(sim.snapshot())
				return {
					"accepted": true,
					"action_id": action_id,
					"pts_delta": int(loss_res.get("pts_delta", 0)),
					"label": String(loss_res.get("label", "FOX SNATCHED PTS!")),
				}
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
