class_name TributeRunState
extends RefCounted

## Deterministic Turn-Based ("5 Work Bells per Shift") engine for
## "Pecking Order: Rotisserie Tribute". Zero timers, zero wall-clock reads, seeded RNG.

const Defs := preload("res://core/roguelike/tribute_run_defs.gd")

enum Phase {
	PLANNING,
	RESOLVING_BELL,
	SHOP,
	VICTORY,
	GAME_OVER,
}

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var card_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var phase: int = Phase.PLANNING
var shift_number: int = 1
var endless_overtime: bool = false

var bells_max: int = Defs.BASE_BELLS_PER_SHIFT
var bells_left: int = Defs.BASE_BELLS_PER_SHIFT
var quota_pts: int = 0
var quota_target_pts: int = Defs.SHIFT_QUOTA_TARGETS_PTS[0]

var shift_mult: float = 1.0
var clean_eggs_this_shift: int = 0
var fever_active: bool = false
var kintsugi_perm_pts: int = 0

var owned_relics: Dictionary = {} # StringName -> int stack count
var relic_order: Array[StringName] = []
var shop_offers: Array[Dictionary] = []
var shop_memo_offer: Dictionary = {}
var shop_stamp_offer: Dictionary = {}
var shop_policy_offer: Dictionary = {}
var shop_voucher_offer: Dictionary = {}
var shop_pack_offer: Dictionary = {}
var owned_vouchers: Dictionary = {}
var booster_pack_open: bool = false
var booster_pack_kind: StringName = &""
var booster_pack_choices: Array[Dictionary] = []
var skip_shift_tag: Dictionary = {}
var hand_levels: Dictionary = {}
var worker_traits: Dictionary = {} # worker_id -> StringName trait_id
var recruit_candidates: Array[Dictionary] = []
var hr_draft_open: bool = false
var selected_deck_id: StringName = &"standard_coop"
var launched_deck_id: StringName = &"standard_coop"
var pocket_memos: Array[StringName] = []
var claim_deck: Array[Dictionary] = []
var draw_pile: Array[Dictionary] = []
var current_hand: Array[Dictionary] = []
var selected_card_uids: Array[int] = []
var shreds_max: int = 2
var shreds_left: int = 2
var shreds_used_this_shift: int = 0
var next_card_uid: int = 1
var last_bell_chips: int = 0
var last_bell_mult: float = 1.0
var whiteout_armed_this_bell: bool = false
var reroll_count_this_shop: int = 0
var last_settlement: Dictionary = {}

## Turn-preparation buffs (persist until next Bell is rung!)
var espresso_charged_workers: Dictionary = {} # worker_id -> true (lays 2x eggs next Bell!)
var pip_coffee_triggered_this_bell: bool = false
var pinned_rooster_worker_id: int = 0
var free_couch_rests_left: int = 1

## Lifetime run telemetry
var shifts_cleared: int = 0
var total_pts_in_run: int = 0
var best_egg_pts: int = 0
var best_bell_pts: int = 0
var total_eggs_in_run: int = 0
var foxes_shooed_in_run: int = 0
var last_combo_headline: String = ""
var recent_triggered_relics: Array[StringName] = []


func _init(seed_value: int = 20261130) -> void:
	rng.seed = seed_value
	card_rng.seed = seed_value ^ 0x5A17C3


func relic_stacks(relic_id: StringName) -> int:
	return int(owned_relics.get(relic_id, 0))


func effective_hand_size() -> int:
	return Defs.CLAIM_HAND_SIZE + (1 if owned_vouchers.has(&"ergonomic_perches") else 0)


func adjacent_desks_for_run(desk_index: int) -> Array[int]:
	if relic_stacks(&"open_floor_plan") > 0:
		var all_other: Array[int] = []
		for d in 6:
			if d != desk_index:
				all_other.append(d)
		return all_other
	return Defs.adjacent_desks(desk_index)


func cycle_starter_deck(step: int = 1) -> StringName:
	var idx := Defs.STARTER_DECK_ORDER.find(selected_deck_id)
	if idx < 0:
		idx = 0
	idx = posmod(idx + step, Defs.STARTER_DECK_ORDER.size())
	selected_deck_id = Defs.STARTER_DECK_ORDER[idx]
	return selected_deck_id


func start_new_run(sim: Object, seed_value: int = 20261130) -> void:
	rng.seed = seed_value
	card_rng.seed = seed_value ^ 0x5A17C3
	shift_number = 1
	endless_overtime = false
	owned_relics.clear()
	relic_order.clear()
	shop_offers.clear()
	shop_memo_offer.clear()
	shop_stamp_offer.clear()
	shop_policy_offer.clear()
	shop_voucher_offer.clear()
	shop_pack_offer.clear()
	owned_vouchers.clear()
	booster_pack_open = false
	booster_pack_kind = &""
	booster_pack_choices.clear()
	skip_shift_tag.clear()
	hand_levels.clear()
	for h_id in Defs.BUREAU_HAND_ORDER:
		hand_levels[h_id] = 1
	worker_traits.clear()
	recruit_candidates.clear()
	hr_draft_open = false
	pocket_memos.clear()
	claim_deck.clear()
	draw_pile.clear()
	current_hand.clear()
	selected_card_uids.clear()
	next_card_uid = 1
	last_bell_chips = 0
	last_bell_mult = 1.0
	whiteout_armed_this_bell = false
	reroll_count_this_shop = 0
	last_settlement.clear()
	espresso_charged_workers.clear()
	pip_coffee_triggered_this_bell = false
	kintsugi_perm_pts = 0
	shifts_cleared = 0
	total_pts_in_run = 0
	best_egg_pts = 0
	best_bell_pts = 0
	total_eggs_in_run = 0
	foxes_shooed_in_run = 0
	last_combo_headline = ""
	recent_triggered_relics.clear()

	var deck: Dictionary = Defs.STARTER_DECKS.get(selected_deck_id, Defs.STARTER_DECKS[&"standard_coop"]) as Dictionary
	launched_deck_id = selected_deck_id
	var starter_ids: Array = deck.get("starter_workers", [0, 1]) as Array
	pinned_rooster_worker_id = int(starter_ids[0]) if not starter_ids.is_empty() else 0
	var start_relic := StringName(deck.get("starter_relic", &""))
	if not start_relic.is_empty():
		owned_relics[start_relic] = 1
		relic_order.append(start_relic)
	var start_memo := StringName(deck.get("starter_memo", &""))
	if not start_memo.is_empty():
		pocket_memos.append(start_memo)
	_init_starter_claim_deck()

	if sim != null:
		sim.office_capacity = maxi(2, starter_ids.size())
		sim.revenue_cents = int(deck.get("starting_bank_cents", Defs.STARTING_BANK_CENTS))
		sim.day = 1
		sim.eggs_today = 0
		sim.eggs_total = 0
		sim.cracked_today = 0
		sim.golden_today = 0
		for w_val in sim.workers:
			var w := w_val as ChickenState
			if w == null:
				continue
			var slot_pos := starter_ids.find(w.id)
			if slot_pos >= 0:
				w.employed = true
				w.desk_index = slot_pos
				w.available_for_hire_day = 0
				w.assigned_lane = &"auto"
				w.manually_routed = false
				w.current_claim = null
				w.work_state = ChickenState.WorkState.IDLE
				w.work_progress = 0.0
				w.morale = 90.0
				w.fatigue = 0.0
				w.stress = 10.0
				w.desk_inbox_lanes.clear()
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
		sim.office_capacity_changed.emit(int(sim.office_capacity), 0)
	_begin_shift_internal(sim, 1)


func _begin_shift_internal(sim: Object, next_shift: int) -> void:
	shift_number = maxi(1, next_shift)
	phase = Phase.PLANNING
	quota_pts = 0
	quota_target_pts = Defs.quota_target_for_shift(shift_number)
	var deck: Dictionary = Defs.STARTER_DECKS.get(selected_deck_id, Defs.STARTER_DECKS[&"standard_coop"]) as Dictionary
	var bells_delta := int(deck.get("bells_delta", 0))
	bells_max = maxi(2, Defs.BASE_BELLS_PER_SHIFT + bells_delta + relic_stacks(&"executive_stopwatch"))
	bells_left = bells_max
	shift_mult = 1.0
	clean_eggs_this_shift = 0
	fever_active = false
	whiteout_armed_this_bell = false
	espresso_charged_workers.clear()
	pip_coffee_triggered_this_bell = false
	recent_triggered_relics.clear()
	var has_dot := _find_employed_worker(sim, 3) != null
	free_couch_rests_left = (2 if has_dot else 1) + (2 if selected_deck_id == &"union_solidarity" else 0)
	if active_boss_id() in [&"farmers_harvest", &"overtime_audit"]:
		shreds_max = 1
	else:
		shreds_max = 2 + relic_stacks(&"shredder_confetti") + (2 if owned_vouchers.has(&"industrial_shredder") else 0)
	shreds_left = shreds_max
	shreds_used_this_shift = 0
	last_bell_chips = 0
	last_bell_mult = 1.0
	hr_draft_open = false
	booster_pack_open = false
	booster_pack_choices.clear()
	recruit_candidates.clear()
	_reshuffle_and_deal_hand(effective_hand_size())
	_roll_skip_shift_tag()
	last_combo_headline = "PICK 1–5 CLAIM CARDS TO WAKE UP PERCHES (OR SHRED), THEN RING BELL!"

	if sim != null:
		sim.day = shift_number
		sim.minute_of_day = int(sim.SHIFT_START_MINUTE)
		sim.eggs_today = 0
		sim.cracked_today = 0
		sim.golden_today = 0
		for w_val in sim.workers:
			var w := w_val as ChickenState
			if w != null and w.employed:
				w.work_state = ChickenState.WorkState.IDLE
				w.work_progress = 0.0
				w.fatigue = maxf(0.0, w.fatigue * 0.30)
				w.stress = clampf(w.stress * 0.40, 28.0 if w.id == 5 else 6.0, 52.0)
				w.morale = minf(100.0, w.morale + 12.0)
		sim.snapshot_changed.emit(sim.snapshot())


func active_boss_id() -> StringName:
	var boss := Defs.boss_audit_for_shift(shift_number)
	return StringName(boss.get("id", &""))


func is_boss_shift() -> bool:
	return not Defs.boss_audit_for_shift(shift_number).is_empty()


func coffee_cost_cents() -> int:
	return 0 if relic_stacks(&"espresso_iv_drip") > 0 else 300


func fox_hits_required() -> int:
	return 1 if relic_stacks(&"bouncer_goose_whistle") > 0 else 3


static func stress_pips_for_value(stress_val: float) -> int:
	if stress_val >= 82.0:
		return 3
	if stress_val >= 55.0:
		return 2
	if stress_val >= 28.0:
		return 1
	return 0


static func suit_for_worker_id(worker_id: int) -> StringName:
	var arch: Dictionary = Defs.HEN_ARCHETYPES.get(worker_id, {}) as Dictionary
	return StringName(arch.get("suit", &"gold_yolk"))


func crack_risk_for_worker(worker: ChickenState) -> float:
	if worker == null or worker.id == 5:
		# Beatrice (id 5 — Red Daredevil) never cracks from stress!
		return 0.0
	var pips := stress_pips_for_value(worker.stress)
	if pips < 3:
		return 0.0
	var risk := 0.55
	if active_boss_id() in [&"farmers_harvest", &"overtime_audit"]:
		risk = 0.72
	return risk


func pin_rooster_to_worker(worker_id: int) -> Dictionary:
	if pinned_rooster_worker_id == worker_id:
		pinned_rooster_worker_id = -1
		last_combo_headline = "BOSS STEPPED BACK · Click any Chicken on the floor to boost her ×2.0!"
	else:
		pinned_rooster_worker_id = worker_id
		last_combo_headline = "BOSS SUPERVISING #%d (×2.0 Score, +1 Stress Pip) · Play a Hand!" % (worker_id + 1)
	return {
		"accepted": true,
		"pinned_worker_id": pinned_rooster_worker_id,
	}


func estimate_selected_hand_score(sim: Object) -> Dictionary:
	var ev := evaluate_selected_hand()
	var played: Array = ev.get("cards", []) as Array
	if played.is_empty() or sim == null:
		return {
			"est_pts": 0,
			"hand_title": "PICK 1–5 CARDS",
			"hand_id": &"single_filing",
			"chips": 0,
			"mult": shift_mult,
			"matched_by_worker": {},
			"est_by_worker": {},
		}
	var hand_id := StringName(ev.get("hand_id", &"single_filing"))
	var hand_mult := shift_mult + float(ev.get("mult_add", 0.0))
	if active_boss_id() in [&"rooster_micro_blitz", &"overtime_audit"] and (played.size() < 2 or hand_id == &"single_filing"):
		hand_mult = maxf(0.5, hand_mult * 0.5)
	var ordered: Array[ChickenState] = []
	for w_val in sim.workers:
		var w := w_val as ChickenState
		if w != null and w.employed:
			ordered.append(w)
	ordered.sort_custom(func(a: ChickenState, b: ChickenState) -> bool: return a.desk_index < b.desk_index)

	var matched_by_worker: Dictionary = {}
	var est_by_worker: Dictionary = {}
	var total_est := 0
	var per_hen_hand_chips := roundi(float(int(ev.get("chips", 10))) / float(maxi(1, ordered.size())))
	var r_mult := 2.0 + float(relic_stacks(&"rooster_megaphone")) * 0.60
	for w in ordered:
		var w_suit := suit_for_worker_id(w.id)
		var m_count := 0
		var m_chips := 0
		var c_mult := 1.0
		for pc_v in played:
			var pc := pc_v as Dictionary
			var cs := StringName(pc.get("suit", &""))
			var enh := StringName(pc.get("enhancement", &""))
			if cs == w_suit or enh == &"wild":
				m_count += 1
				m_chips += 25 + int(pc.get("chips", 12))
				if w_suit == &"vip_appeal" or enh == &"wild":
					c_mult *= 1.25
			if enh == &"glass":
				c_mult *= 1.35
		matched_by_worker[w.id] = m_count
		var base_c := 24 + (shift_number - 1) * 6 + kintsugi_perm_pts + per_hen_hand_chips + m_chips
		base_c += relic_stacks(&"rubber_stamp_turbo") * 18
		var w_mult := hand_mult * c_mult
		if w.id == pinned_rooster_worker_id:
			w_mult *= r_mult
		if w.id == 5:
			w_mult *= (1.0 + clampf(w.stress / 42.0, 0.0, 2.0))
		var launches := 1 + (1 if espresso_charged_workers.has(w.id) else 0)
		var w_est := maxi(10, roundi(float(base_c) * w_mult)) * launches
		est_by_worker[w.id] = w_est
		total_est += w_est
	return {
		"est_pts": total_est,
		"hand_title": String(ev.get("title", "HIGH CARD")),
		"hand_id": hand_id,
		"chips": int(ev.get("chips", 10)),
		"mult": hand_mult,
		"matched_by_worker": matched_by_worker,
		"est_by_worker": est_by_worker,
	}


## Executes 1 complete Turn ("Work Bell") across all employed hens in desk order!
## Returns a structured list of `steps` so the 3D floor plays a crisp sequential cascade.
func ring_work_bell(sim: Object, fox_was_lurking: bool = false) -> Dictionary:
	if phase != Phase.PLANNING or bells_left <= 0 or sim == null:
		return {"accepted": false, "reason": "CANNOT RING BELL RIGHT NOW"}
	if selected_card_uids.is_empty():
		return {"accepted": false, "reason": "SELECT 1–5 CLAIM CARDS FIRST!"}

	var prev_quota_pts := quota_pts
	recent_triggered_relics.clear()
	bells_left -= 1
	var bell_index := bells_max - bells_left
	var steps: Array[Dictionary] = []
	var bell_total_pts := 0
	var fox_stolen_pts := 0

	# 0. If the player ignored a lurking Fox on the floor and rang the Bell anyway, Fox steals 20%!
	if fox_was_lurking and quota_pts > 0:
		fox_stolen_pts = maxi(15, roundi(float(quota_pts) * 0.20))
		quota_pts = maxi(0, quota_pts - fox_stolen_pts)

	# Advance wall-clock hands slightly per Bell for cozy visual progression (8:00 AM -> 5:00 PM)
	var start_m := int(sim.SHIFT_START_MINUTE)
	var end_m := int(sim.SHIFT_END_MINUTE) - 15
	var bell_ratio := float(bell_index) / float(maxi(1, bells_max))
	sim.minute_of_day = clampi(roundi(lerpf(float(start_m), float(end_m), bell_ratio)), start_m, end_m)

	# Collect employed workers sorted by desk_index (Square 1 -> Square 6)
	var ordered_workers: Array[ChickenState] = []
	for w_val in sim.workers:
		var w := w_val as ChickenState
		if w != null and w.employed:
			ordered_workers.append(w)
	ordered_workers.sort_custom(func(a: ChickenState, b: ChickenState) -> bool: return a.desk_index < b.desk_index)

	# Pre-compute Mabel Gossip bonuses (+15 Base Pts to Mabel's adjacent neighbors!)
	var gossip_bonus_by_worker: Dictionary = {}
	var mabel := _find_employed_worker(sim, 0)
	if mabel != null:
		var mabel_adj := adjacent_desks_for_run(mabel.desk_index)
		for w in ordered_workers:
			if w.id != 0 and w.desk_index in mabel_adj:
				gossip_bonus_by_worker[w.id] = 15

	# Evaluate played Claim Hand & trigger ONLY fed Perches (1-to-1 Card -> Hen, wrapping on 4-5 card combos)!
	var hand_eval := evaluate_selected_hand()
	var hand_id := StringName(hand_eval.get("hand_id", &"single_filing"))
	var hand_chips := int(hand_eval.get("chips", 0))
	var hand_mult_add := float(hand_eval.get("mult_add", 0.0))
	var played_cards: Array = hand_eval.get("cards", []) as Array
	var saved_shift_mult := shift_mult
	var bell_mult_pool := shift_mult + hand_mult_add
	if active_boss_id() in [&"rooster_micro_blitz", &"overtime_audit"] and (played_cards.size() < 2 or hand_id == &"single_filing"):
		bell_mult_pool = maxf(0.5, bell_mult_pool * 0.5)
	shift_mult = bell_mult_pool
	var low_cash_at_start := int(sim.revenue_cents) <= 800

	# Pre-apply Suit Effects across the Coop (Green heals -1 Stress Pip; Red adds +35 Pts / +Stress; Purple buffs Mult)!
	var green_played := 0
	var red_played := 0
	var shattered_uids: Array[int] = []
	var fox_debuffed_boss := active_boss_id() in [&"fox_subpoena", &"overtime_audit"]
	for ac_v in played_cards:
		var ac := ac_v as Dictionary
		var c_suit := StringName(ac.get("suit", &""))
		var c_enh := StringName(ac.get("enhancement", &""))
		var is_wild := c_enh == &"wild"
		if c_suit == &"coop_union" or is_wild:
			green_played += 1
		if c_suit == &"fox_hazard" and not is_wild:
			red_played += 1
		if StringName(ac.get("seal", &"")) == &"gold_wax" and sim != null:
			sim.revenue_cents += 300
		if c_enh == &"lucky" and sim != null and card_rng.randf() < 0.18:
			sim.revenue_cents += 800
		if c_enh == &"glass" and card_rng.randf() < 0.25:
			var c_uid := int(ac.get("uid", -1))
			if c_uid >= 0 and c_uid not in shattered_uids:
				shattered_uids.append(c_uid)
				_destroy_card_uid_from_deck(c_uid)

	if green_played > 0:
		for w in ordered_workers:
			w.stress = maxf(0.0, w.stress - 30.0 * float(green_played))

	var dot := _find_employed_worker(sim, 3)
	var calm_union_triggered := false
	if dot != null and _all_employed_hens_calm(sim, 82.0):
		shift_mult += 0.35
		calm_union_triggered = true
	if selected_deck_id == &"union_solidarity" and _all_employed_hens_calm(sim, 55.0):
		shift_mult += 0.40
		calm_union_triggered = true

	var henrietta_active := _find_employed_worker(sim, 2) != null
	var agnes_active := _find_employed_worker(sim, 4) != null
	var bell_chips_acc := hand_chips
	var golden_or_porcelain_this_bell := 0
	var per_hen_hand_chips := roundi(float(hand_chips) / float(maxi(1, ordered_workers.size())))

	# Every Employed Chicken activates Left-to-Right as a Living Suit Joker!
	for w in ordered_workers:
		var w_suit := suit_for_worker_id(w.id)
		var adj := adjacent_desks_for_run(w.desk_index)
		if StringName(worker_traits.get(w.id, &"")) == &"stress_vampire":
			for nb in ordered_workers:
				if nb.id != w.id and nb.desk_index in adj and nb.stress >= 10.0:
					nb.stress = maxf(0.0, nb.stress - 20.0)
					shift_mult += 0.25

		# Gather all played cards matching this Chicken's Department Suit!
		var matched_cards: Array[Dictionary] = []
		var suit_bonus_chips := 0
		var has_encore_seal := false
		var primary_card: Dictionary = played_cards[0] as Dictionary if not played_cards.is_empty() else {}
		for pc_v in played_cards:
			var pc := pc_v as Dictionary
			var cs := StringName(pc.get("suit", &""))
			var ce := StringName(pc.get("enhancement", &""))
			if cs == w_suit or ce == &"wild":
				matched_cards.append(pc)
				primary_card = pc
				var deb := (cs == &"fox_hazard" and ce != &"wild") and fox_debuffed_boss
				if not deb:
					suit_bonus_chips += (32 if w_suit == &"fox_hazard" else 25)
					if w_suit == &"gold_yolk" and sim != null:
						sim.revenue_cents += 100
					if w_suit == &"vip_appeal":
						shift_mult += 0.20
				if StringName(pc.get("seal", &"")) == &"red_encore":
					has_encore_seal = true

		var egg_launches := 1
		if espresso_charged_workers.has(w.id):
			egg_launches += 1
		elif w.id == 1 and pip_coffee_triggered_this_bell:
			egg_launches += 1
		if has_encore_seal:
			egg_launches += 1
		if w.id == pinned_rooster_worker_id and relic_stacks(&"encore_red_wax") > 0:
			egg_launches += 1
			if &"encore_red_wax" not in recent_triggered_relics:
				recent_triggered_relics.append(&"encore_red_wax")

		var twin_stacks := relic_stacks(&"double_yolk_incubator")
		for _s in twin_stacks:
			if rng.randf() < 0.40:
				egg_launches += 1
				if &"double_yolk_incubator" not in recent_triggered_relics:
					recent_triggered_relics.append(&"double_yolk_incubator")

		for launch_idx in egg_launches:
			var step := _score_single_egg_for_bell(
				sim,
				w,
				ordered_workers,
				int(gossip_bonus_by_worker.get(w.id, 0)) + per_hen_hand_chips + suit_bonus_chips,
				henrietta_active,
				agnes_active,
				launch_idx > 0,
				primary_card if not matched_cards.is_empty() else {},
				hand_id,
			)
			if not matched_cards.is_empty() and launch_idx == 0:
				step["suit_matched"] = matched_cards.size()
				step["popup"] = "★ %s ×%d!  %s" % [
					String((Defs.HEN_ARCHETYPES.get(w.id, {}) as Dictionary).get("suit_label", "MATCH")),
					matched_cards.size(),
					String(step.get("popup", "")),
				]
			bell_total_pts += int(step.get("pts", 0))
			bell_chips_acc += int(step.get("base_pts", 0))
			if StringName(step.get("quality", &"")) == &"golden" or StringName(step.get("egg_variant", &"")) == &"porcelain":
				golden_or_porcelain_this_bell += 1
			steps.append(step)

		# Clean 3-Pip Stress Progression: Boss adds +1 Pip (+30.0); Red cards add +1 Pip to Red/unshielded hens!
		var stress_add := 4.0
		if w.id == pinned_rooster_worker_id:
			stress_add = 34.0 if active_boss_id() in [&"rooster_micro_blitz", &"overtime_audit"] else 30.0
		elif red_played > 0 and w_suit == &"fox_hazard":
			stress_add = 26.0 * float(red_played)
		if selected_deck_id == &"chaos_kitchen":
			stress_add *= 1.35
		w.stress = clampf(w.stress + stress_add, 0.0, 96.0)
		w.eggs_laid += egg_launches
		sim.eggs_today += egg_launches
		sim.eggs_total += egg_launches

	var ramped_delta := maxf(0.0, shift_mult - bell_mult_pool)
	shift_mult = saved_shift_mult + ramped_delta

	# Clear per-Bell espresso & whiteout charges now that the Bell resolved
	espresso_charged_workers.clear()
	pip_coffee_triggered_this_bell = false
	whiteout_armed_this_bell = false

	# Held-in-Tray ("In-Hand") Card Powers: Steel Clips (×1.30 Mult) & Bond Coupons (+$2 Cash)!
	var tray_mult := 1.0
	var tray_cash := 0
	for hc in current_hand:
		if bool(hc.get("selected", false)):
			continue
		var tray_mod := StringName(hc.get("in_tray", &""))
		if tray_mod == &"steel_clip":
			tray_mult *= 1.30
		elif tray_mod == &"bond_coupon":
			tray_cash += 200
	if tray_cash > 0 and sim != null:
		sim.revenue_cents += tray_cash
	if tray_mult > 1.001:
		var tray_bonus := roundi(float(bell_total_pts) * (tray_mult - 1.0))
		if tray_bonus > 0:
			bell_total_pts += tray_bonus
			quota_pts += tray_bonus
			total_pts_in_run += tray_bonus

	# Execute Left-to-Right Relic Shelf Chain (putting +Pts left of ×Mult genuinely multiplies!)
	var relic_chain := _resolve_relic_shelf_chain(
		sim,
		bell_total_pts,
		hand_id,
		golden_or_porcelain_this_bell,
		low_cash_at_start,
	)
	var shelf_delta_pts := int(relic_chain.get("extra_pts", 0))
	if shelf_delta_pts > 0:
		bell_total_pts += shelf_delta_pts
		quota_pts += shelf_delta_pts
		total_pts_in_run += shelf_delta_pts
	last_bell_chips = maxi(10, bell_chips_acc)
	last_bell_mult = maxf(1.0, float(bell_total_pts) / float(maxi(1, last_bell_chips)))

	# Replace played Claim Cards and clear Shift-1-only Skip Tag once Bell #1 rings!
	skip_shift_tag.clear()
	if bells_left > 0:
		_replace_played_hand_cards()

	best_bell_pts = maxi(best_bell_pts, bell_total_pts)
	var met_quota := quota_pts >= quota_target_pts
	var should_spawn_fox := false
	var should_spawn_copier := false

	if not met_quota and bells_left > 0:
		var boss_id := active_boss_id()
		if boss_id in [&"fox_subpoena", &"farmers_harvest", &"overtime_audit"]:
			should_spawn_fox = true
		elif shift_number >= 2 and bell_index == 1:
			should_spawn_fox = true
		elif shift_number == 1 and bell_index == 2:
			should_spawn_fox = true
		if bell_index == 2 and rng.randf() < 0.70:
			should_spawn_copier = true

	var fox_note := ("  ·  FOX STOLE -%d PTS!" % fox_stolen_pts) if fox_stolen_pts > 0 else ""
	var union_note := "  ·  CALM UNION +0.35×" if calm_union_triggered else ""
	var hand_title := String(hand_eval.get("title", "STANDARD FILING"))
	if met_quota and bells_left > 0:
		var b_bonus := (bells_left * Defs.UNUSED_BELL_BONUS_CENTS) / 100
		last_combo_headline = "QUOTA MET! (%d / %d PTS)  ·  CLAIM REWARD [SPACE] (+$%d Bell Bonus!) or ring %d extra Bell(s)!" % [
			quota_pts,
			quota_target_pts,
			b_bonus,
			bells_left,
		]
	else:
		last_combo_headline = "%s -> +%d PTS! (TOTAL: %d / %d PTS)%s%s" % [
			hand_title,
			bell_total_pts,
			quota_pts,
			quota_target_pts,
			union_note,
			fox_note,
		]
	sim.snapshot_changed.emit(sim.snapshot())
	return {
		"accepted": true,
		"bell_index": bell_index,
		"bell_pts": bell_total_pts,
		"bell_chips": last_bell_chips,
		"bell_mult": last_bell_mult,
		"hand_title": hand_title,
		"hand_id": hand_id,
		"relic_chain": relic_chain.get("events", []),
		"fox_stolen_pts": fox_stolen_pts,
		"steps": steps,
		"quota_pts": quota_pts,
		"quota_target_pts": quota_target_pts,
		"quota_met": met_quota,
		"quota_just_crossed": prev_quota_pts < quota_target_pts and met_quota,
		"bells_left": bells_left,
		"will_settle": bells_left <= 0,
		"spawn_fox": should_spawn_fox,
		"spawn_copier": should_spawn_copier,
		"headline": last_combo_headline,
	}


func _score_single_egg_for_bell(
	sim: Object,
	w: ChickenState,
	ordered_workers: Array[ChickenState],
	gossip_pts: int,
	henrietta_active: bool,
	agnes_active: bool,
	is_bonus_launch: bool,
	assigned_card: Dictionary = {},
	hand_id: StringName = &"single_filing",
) -> Dictionary:
	var tags: Array[String] = []
	if is_bonus_launch:
		tags.append("BONUS EGG!")

	var w_trait := StringName(worker_traits.get(w.id, &""))
	var crack_chance := 0.0 if (whiteout_armed_this_bell or w_trait == &"iron_shell") else crack_risk_for_worker(w)
	var quality: StringName = &"sound"
	var egg_variant: StringName = &"standard"
	var repaired := false
	if rng.randf() < crack_chance:
		quality = &"cracked"

	# Henrietta (id 2 — Kintsugi Artisan) repairs Cracked Eggs into 2.5x Golden Eggs!
	if quality == &"cracked" and henrietta_active:
		quality = &"golden"
		egg_variant = &"kintsugi"
		repaired = true
		kintsugi_perm_pts += 8
		shift_mult += 0.30
		tags.append("KINTSUGI GOLD!")

	if quality == &"cracked":
		var shelter_stacks := relic_stacks(&"broken_shell_shelter")
		if shelter_stacks > 0:
			var cash_gain := 800 * shelter_stacks
			sim.revenue_cents += cash_gain
			shift_mult += 0.60 * float(shelter_stacks)
			if &"broken_shell_shelter" not in recent_triggered_relics:
				recent_triggered_relics.append(&"broken_shell_shelter")
			return {
				"worker_id": w.id,
				"desk_index": w.desk_index,
				"quality": &"cracked",
				"pts": 0,
				"base_pts": 0,
				"mult": shift_mult,
				"popup": "WRITE-OFF +$%d & +%.1f×!" % [cash_gain / 100, 0.6 * float(shelter_stacks)],
				"splashed_desks": [],
			}
		var pen := 0
		if active_boss_id() in [&"farmers_harvest", &"overtime_audit"]:
			pen = mini(quota_pts, 80)
			quota_pts = maxi(0, quota_pts - pen)
		return {
			"worker_id": w.id,
			"desk_index": w.desk_index,
			"quality": &"cracked",
			"pts": -pen,
			"base_pts": 0,
			"mult": shift_mult,
			"popup": ("CRACKED! -%d PTS" % pen) if pen > 0 else "CRACKED! (0 PTS)",
			"splashed_desks": [],
		}

	# Roll Golden or Specialty Porcelain / Double-Yolk Egg chance!
	var card_suit := StringName(assigned_card.get("suit", &""))
	var card_enh := StringName(assigned_card.get("enhancement", &""))
	var is_wild := card_enh == &"wild"
	if w_trait == &"flush_alchemist" and hand_id in [&"dept_flush", &"class_action", &"supreme_court"]:
		quality = &"golden"
		tags.append("FLUSH GOLD!")
	elif quality != &"golden":
		var gold_chance := clampf(
			0.10
			+ float(relic_stacks(&"golden_goose_cert")) * 0.28
			+ (0.28 if (card_suit == &"gold_yolk" or is_wild) else 0.0)
			+ (0.45 if whiteout_armed_this_bell else 0.0),
			0.10,
			0.95,
		)
		if rng.randf() < gold_chance:
			quality = &"golden"
		elif w.stress <= 24.0 and rng.randf() < (0.34 if whiteout_armed_this_bell else 0.16):
			egg_variant = &"porcelain"
		elif rng.randf() < 0.16:
			egg_variant = &"double_yolk"

	total_eggs_in_run += 1
	clean_eggs_this_shift += 1

	# Base PTS calculation
	var base_pts := 24 + (shift_number - 1) * 6 + kintsugi_perm_pts
	if w_trait == &"iron_shell":
		base_pts += roundi(w.stress)
	elif w_trait == &"shred_scaler":
		base_pts += shreds_used_this_shift * 14
	elif w_trait == &"copycat_desk":
		base_pts += 22
	if not assigned_card.is_empty():
		var fox_debuffed := (card_suit == &"fox_hazard" and not is_wild) and active_boss_id() in [&"fox_subpoena", &"overtime_audit"]
		var c_chips := 0 if fox_debuffed else int(assigned_card.get("chips", 0))
		if (card_suit == &"fox_hazard" or is_wild) and not fox_debuffed:
			c_chips += 12
		if (card_suit == &"gold_yolk" or is_wild) and not is_bonus_launch and sim != null:
			sim.revenue_cents += 100
		base_pts += c_chips
		if fox_debuffed:
			tags.append("FOX DEBUFF!")
		var c_seal := StringName(assigned_card.get("seal", &""))
		if c_seal == &"gold_wax" and not is_bonus_launch and sim != null:
			sim.revenue_cents += 300
			tags.append("WAX +$3!")
		elif c_seal == &"red_encore" and is_bonus_launch:
			tags.append("ENCORE 2×!")
		if card_enh == &"lucky" and not is_bonus_launch and sim != null and card_rng.randf() < 0.18:
			sim.revenue_cents += 800
			tags.append("LUCKY +$8!")
	if w.id == 1: # Pip: Espresso Intern
		base_pts += 12
	var stamp_stacks := relic_stacks(&"rubber_stamp_turbo")
	if stamp_stacks > 0:
		base_pts += 18 * stamp_stacks
		if &"rubber_stamp_turbo" not in recent_triggered_relics:
			recent_triggered_relics.append(&"rubber_stamp_turbo")
	if gossip_pts > 0:
		base_pts += gossip_pts
		tags.append("COMBO +%d" % gossip_pts)

	# Adjacency Neighborhood Tubes
	var adj_desks := adjacent_desks_for_run(w.desk_index)
	var neighbor_count := 0
	var splashed_desks: Array[int] = []
	for other in ordered_workers:
		if other.id != w.id and other.desk_index in adj_desks:
			neighbor_count += 1
			if w.id == 0 and not is_bonus_launch:
				splashed_desks.append(other.id)
	var tube_stacks := relic_stacks(&"adjacent_pneumatic_tube")
	if tube_stacks > 0 and neighbor_count > 0:
		base_pts += 20 * tube_stacks * neighbor_count
		if &"adjacent_pneumatic_tube" not in recent_triggered_relics:
			recent_triggered_relics.append(&"adjacent_pneumatic_tube")

	if quality == &"golden":
		base_pts = roundi(float(base_pts) * 2.5)
		var goose_st := relic_stacks(&"golden_goose_cert")
		if goose_st > 0:
			shift_mult += 0.45 * float(goose_st)
			if &"golden_goose_cert" not in recent_triggered_relics:
				recent_triggered_relics.append(&"golden_goose_cert")
		if not repaired:
			tags.append("GOLDEN!")
	elif egg_variant == &"porcelain":
		base_pts = roundi(float(base_pts) * 3.0)
		shift_mult += 0.15
		tags.append("PORCELAIN 3×!")
	elif egg_variant == &"double_yolk":
		base_pts = roundi(float(base_pts) * 1.85)
		tags.append("DOUBLE-YOLK!")

	# Mabel (id 0 — Gossip Queen) ramps Shift Mult
	if w.id == 0:
		shift_mult += 0.25

	# Polished Chute relic ramps Shift Mult on every clean egg!
	var chute_st := relic_stacks(&"pneumatic_egg_magnet")
	if chute_st > 0:
		shift_mult += 0.18 * float(chute_st)
		if &"pneumatic_egg_magnet" not in recent_triggered_relics:
			recent_triggered_relics.append(&"pneumatic_egg_magnet")

	# Cluck Fever check
	if relic_stacks(&"cluck_fever_disco") > 0 and clean_eggs_this_shift >= 4:
		if not fever_active:
			fever_active = true
			if &"cluck_fever_disco" not in recent_triggered_relics:
				recent_triggered_relics.append(&"cluck_fever_disco")
			tags.append("FEVER IGNITED!")

	# Total Multiplier for this Egg
	var egg_mult := shift_mult
	if agnes_active:
		var blocks := floorf(float(maxi(0, int(sim.revenue_cents))) / 2000.0)
		if blocks > 0.0:
			egg_mult += blocks * (0.40 if w.id == 4 else 0.12)
	if w.id == 5: # Beatrice: Stress Thriller (scales up to 3.0x!)
		var thrill := 1.0 + clampf(w.stress / 42.0, 0.0, 2.0)
		egg_mult *= thrill
		if thrill >= 1.4:
			tags.append("THRILL ×%.1f" % thrill)
	if w.id == pinned_rooster_worker_id:
		var mega_st := relic_stacks(&"rooster_megaphone")
		var r_mult := 2.0 + float(mega_st) * 0.60
		if active_boss_id() in [&"rooster_micro_blitz", &"overtime_audit"]:
			r_mult = maxf(r_mult, 2.5)
		egg_mult *= r_mult
		if mega_st > 0:
			shift_mult += 0.35 * float(mega_st)
			if &"rooster_megaphone" not in recent_triggered_relics:
				recent_triggered_relics.append(&"rooster_megaphone")
		tags.append("ROOSTER ×%.1f" % r_mult)
	if fever_active:
		egg_mult *= 1.20
	if w_trait == &"trail_sprinter" and hand_id in [&"paper_trail", &"class_action", &"supreme_court"]:
		egg_mult *= 2.20
		tags.append("SPRINTER ×2.2!")
	if card_enh == &"glass":
		egg_mult *= 2.0
		tags.append("GLASS ×2.0!")
	elif card_enh == &"lucky" and card_rng.randf() < 0.34:
		egg_mult *= 1.60
		tags.append("LUCKY ×1.6!")
	if StringName(assigned_card.get("seal", &"")) == &"polychrome":
		egg_mult *= 1.50
		tags.append("POLY ×1.5!")

	var pts := maxi(5, roundi(float(base_pts) * egg_mult))
	quota_pts += pts
	total_pts_in_run += pts
	best_egg_pts = maxi(best_egg_pts, pts)

	var tag_txt := (" · " + tags[0]) if not tags.is_empty() else ""
	return {
		"worker_id": w.id,
		"desk_index": w.desk_index,
		"quality": quality,
		"egg_variant": egg_variant,
		"repaired": repaired,
		"pts": pts,
		"base_pts": base_pts,
		"mult": egg_mult,
		"ignited_fever": "FEVER IGNITED!" in tags,
		"popup": "+%d PTS (%d × %.1f)%s" % [pts, base_pts, egg_mult, tag_txt],
		"splashed_desks": splashed_desks,
	}


func settle_after_bell_if_done(sim: Object) -> Dictionary:
	if phase not in [Phase.PLANNING, Phase.RESOLVING_BELL]:
		return last_settlement
	if bells_left > 0:
		phase = Phase.PLANNING
		return {}
	return settle_current_shift(sim)


func cash_out_early_if_quota_met(sim: Object) -> Dictionary:
	if phase != Phase.PLANNING or quota_pts < quota_target_pts:
		return {}
	return settle_current_shift(sim)


func settle_current_shift(sim: Object) -> Dictionary:
	var passed := quota_pts >= quota_target_pts
	if not passed:
		phase = Phase.GAME_OVER
		last_settlement = {
			"passed": false,
			"shift_number": shift_number,
			"quota_pts": quota_pts,
			"target_pts": quota_target_pts,
			"shortfall_pts": quota_target_pts - quota_pts,
			"shifts_cleared": shifts_cleared,
			"best_egg_pts": best_egg_pts,
			"total_pts": total_pts_in_run,
		}
		return last_settlement

	shifts_cleared += 1
	var base_pay_cents := 1800 + shift_number * 400
	var unused_bell_bonus_cents := bells_left * Defs.UNUSED_BELL_BONUS_CENTS
	var over_pts := maxi(0, quota_pts - quota_target_pts)
	var overkill_bonus_cents := mini(3500, roundi(sqrt(float(over_pts)) * 55.0 / 100.0) * 100)
	var nest_stacks := relic_stacks(&"compound_nest_egg")
	var is_venture := selected_deck_id == &"venture_roost"
	var divisor := 400 if (nest_stacks > 0 or is_venture) else 500
	var base_cap := 3000 if owned_vouchers.has(&"offshore_nest_egg") else 1500
	var interest_cap := 999900 if is_venture else (base_cap + nest_stacks * 3000)
	var current_bank := int(sim.revenue_cents) if sim != null else 0
	var interest_cents := mini(interest_cap, (current_bank / divisor) * 100)
	var total_cash_gain := base_pay_cents + unused_bell_bonus_cents + overkill_bonus_cents + interest_cents
	if sim != null:
		sim.revenue_cents += total_cash_gain

	if shift_number == 9 and not endless_overtime:
		phase = Phase.VICTORY
	else:
		phase = Phase.SHOP
		reroll_count_this_shop = 0
		_roll_shop_offers()

	last_settlement = {
		"passed": true,
		"victory": phase == Phase.VICTORY,
		"shift_number": shift_number,
		"quota_pts": quota_pts,
		"target_pts": quota_target_pts,
		"unused_bells": bells_left,
		"base_pay_cents": base_pay_cents,
		"unused_bell_bonus_cents": unused_bell_bonus_cents,
		"overkill_bonus_cents": overkill_bonus_cents,
		"interest_cents": interest_cents,
		"total_bank_gain_cents": total_cash_gain,
		"new_bank_cents": int(sim.revenue_cents) if sim != null else total_cash_gain,
	}
	if sim != null:
		sim.snapshot_changed.emit(sim.snapshot())
	return last_settlement


func on_coffee_delivered(sim: Object, primary_worker_id: int) -> Dictionary:
	if phase != Phase.PLANNING:
		return {"accepted": false, "reason": "FINISH CURRENT BELL FIRST"}
	var cost := coffee_cost_cents()
	if int(sim.revenue_cents) < cost:
		return {"accepted": false, "reason": "NEED $%d CASH FOR COFFEE" % (cost / 100)}
	var primary := _find_employed_worker(sim, primary_worker_id)
	if primary == null:
		return {"accepted": false, "reason": "CHOOSE AN ACTIVE HEN"}
	sim.revenue_cents -= cost
	var drip_stacks := relic_stacks(&"espresso_iv_drip")
	var targets: Array[ChickenState] = [primary]
	if drip_stacks > 0:
		if &"espresso_iv_drip" not in recent_triggered_relics:
			recent_triggered_relics.append(&"espresso_iv_drip")
		for w_val in sim.workers:
			var w := w_val as ChickenState
			if w != null and w.employed and w not in targets and not espresso_charged_workers.has(w.id):
				targets.append(w)
				if targets.size() >= 1 + drip_stacks:
					break
	for t in targets:
		t.stress = maxf(0.0, t.stress - 25.0)
		t.fatigue = maxf(0.0, t.fatigue - 30.0)
		t.morale = minf(100.0, t.morale + 10.0)
		espresso_charged_workers[t.id] = true

	var pip_active := _find_employed_worker(sim, 1) != null
	if pip_active:
		pip_coffee_triggered_this_bell = true
	var msg := "%s ESPRESSO-CHARGED (2× EGGS NEXT BELL!)%s" % [
		primary.display_name.to_upper(),
		"  ·  PIP BONUS EGG ARMED!" if (pip_active and primary.id != 1) else "",
	]
	last_combo_headline = msg
	sim.snapshot_changed.emit(sim.snapshot())
	return {
		"accepted": true,
		"cost_cents": cost,
		"charged_count": targets.size(),
		"label": msg,
	}


func on_couch_break(sim: Object, worker_id: int) -> Dictionary:
	if phase != Phase.PLANNING:
		return {"accepted": false, "reason": "WAIT FOR BELL TO FINISH"}
	if free_couch_rests_left <= 0:
		return {"accepted": false, "reason": "NO FREE COUCH RESTS LEFT THIS SHIFT!"}
	var target := _find_employed_worker(sim, worker_id)
	if target == null:
		return {"accepted": false, "reason": "CHOOSE A STRESSED HEN"}
	free_couch_rests_left -= 1
	target.stress = maxf(0.0, target.stress - 38.0)
	target.fatigue = maxf(0.0, target.fatigue - 35.0)
	target.morale = minf(100.0, target.morale + 12.0)
	var rest_msg := "%s RESTED (-38%% STRESS)  ·  %d FREE REST LEFT THIS SHIFT" % [
		target.display_name.to_upper(),
		free_couch_rests_left,
	]
	last_combo_headline = rest_msg
	sim.snapshot_changed.emit(sim.snapshot())
	return {
		"accepted": true,
		"rests_left": free_couch_rests_left,
		"label": rest_msg,
	}


func on_copier_unjammed(sim: Object) -> Dictionary:
	var shelter_stacks := relic_stacks(&"broken_shell_shelter")
	var pts := 35 + shift_number * 12
	quota_pts += pts
	total_pts_in_run += pts
	shift_mult += 0.25 + float(shelter_stacks) * 0.40
	var cash_bonus := 800 * shelter_stacks
	if sim != null and cash_bonus > 0:
		sim.revenue_cents += cash_bonus
	var fix_msg := "COPIER FIXED! +%d PTS & +MULT!" % pts
	last_combo_headline = fix_msg
	return {
		"pts_delta": pts,
		"label": fix_msg,
	}


func on_fox_shooed() -> Dictionary:
	foxes_shooed_in_run += 1
	var whistle_stacks := relic_stacks(&"bouncer_goose_whistle")
	var boss_mult := 1.6 if active_boss_id() in [&"fox_subpoena", &"farmers_harvest", &"overtime_audit"] else 1.0
	var pts := roundi((45.0 + float(shift_number) * 18.0) * boss_mult * (1.0 + float(whistle_stacks) * 1.5))
	var mult_gain := 0.35 + float(whistle_stacks) * 0.75
	quota_pts += pts
	total_pts_in_run += pts
	shift_mult += mult_gain
	if whistle_stacks > 0 and &"bouncer_goose_whistle" not in recent_triggered_relics:
		recent_triggered_relics.append(&"bouncer_goose_whistle")
	var shoo_msg := "FOX SHOOED! +%d PTS & +%.2f× MULT!" % [pts, mult_gain]
	last_combo_headline = shoo_msg
	return {
		"pts_delta": pts,
		"label": shoo_msg,
	}


func on_fox_raid_succeeded() -> Dictionary:
	var stolen := mini(quota_pts, maxi(15, roundi(float(quota_target_pts) * 0.18)))
	quota_pts = maxi(0, quota_pts - stolen)
	var loss_msg := "FOX SNATCHED -%d PTS FROM BASKET!" % stolen
	last_combo_headline = loss_msg
	return {
		"pts_delta": -stolen,
		"label": loss_msg,
	}


func enter_endless_overtime(sim: Object) -> void:
	endless_overtime = true
	phase = Phase.SHOP
	reroll_count_this_shop = 0
	_roll_shop_offers()
	if sim != null:
		sim.snapshot_changed.emit(sim.snapshot())


func advance_from_shop_to_next_shift(sim: Object) -> void:
	if phase not in [Phase.SHOP, Phase.VICTORY]:
		return
	_begin_shift_internal(sim, shift_number + 1)


func current_reroll_cost_cents() -> int:
	return Defs.BASE_REROLL_COST_CENTS + reroll_count_this_shop * 400


func reroll_shop(sim: Object) -> Dictionary:
	if phase != Phase.SHOP or sim == null:
		return {"accepted": false, "reason": "SHOP NOT OPEN"}
	var cost := current_reroll_cost_cents()
	if int(sim.revenue_cents) < cost:
		return {"accepted": false, "reason": "NEED $%d CASH TO REROLL" % (cost / 100)}
	sim.revenue_cents -= cost
	reroll_count_this_shop += 1
	_roll_shop_offers()
	sim.snapshot_changed.emit(sim.snapshot())
	return {"accepted": true, "cost_cents": cost}


func buy_shop_offer(sim: Object, offer_index: int) -> Dictionary:
	if phase != Phase.SHOP or sim == null or offer_index < 0 or offer_index >= shop_offers.size():
		return {"accepted": false, "reason": "INVALID OFFER"}
	var offer := shop_offers[offer_index]
	if bool(offer.get("sold", false)):
		return {"accepted": false, "reason": "ALREADY DRAFTED"}
	var relic_id := StringName(offer.get("id", &""))
	var def: Dictionary = Defs.RELIC_DEFS.get(relic_id, {}) as Dictionary
	if def.is_empty():
		return {"accepted": false, "reason": "UNKNOWN RELIC"}
	var cur_stacks := relic_stacks(relic_id)
	var max_stacks := int(def.get("max_stacks", 1))
	if cur_stacks >= max_stacks:
		return {"accepted": false, "reason": "MAX STACKS OWNED"}
	var cost := int(offer.get("cost_cents", 2000))
	if int(sim.revenue_cents) < cost:
		return {"accepted": false, "reason": "NEED $%d CASH" % (cost / 100)}
	sim.revenue_cents -= cost
	owned_relics[relic_id] = cur_stacks + 1
	if relic_id not in relic_order:
		relic_order.append(relic_id)
	offer["owned"] = cur_stacks + 1
	offer["sold"] = true
	shop_offers[offer_index] = offer
	if relic_id == &"executive_stopwatch":
		bells_max = Defs.BASE_BELLS_PER_SHIFT + relic_stacks(&"executive_stopwatch")
	sim.snapshot_changed.emit(sim.snapshot())
	return {
		"accepted": true,
		"relic_id": relic_id,
		"stacks": cur_stacks + 1,
		"title": String(def.get("title", "")),
	}


func buy_next_hen_plot(sim: Object) -> Dictionary:
	if sim == null:
		return {"accepted": false, "reason": "SIMULATION UNAVAILABLE"}
	var employed := _employed_count(sim)
	if employed >= 6:
		return {"accepted": false, "reason": "ALL 6 HEN SQUARES UNLOCKED!"}
	var cost := Defs.hen_plot_unlock_cost_cents(employed)
	if int(sim.revenue_cents) < cost:
		return {"accepted": false, "reason": "NEED $%d CASH TO RECRUIT NEXT HEN" % (cost / 100)}
	var next_hen: ChickenState = null
	for w_val in sim.workers:
		var w := w_val as ChickenState
		if w != null and not w.employed:
			next_hen = w
			break
	if next_hen == null:
		return {"accepted": false, "reason": "FLOCK FULL"}
	sim.revenue_cents -= cost
	sim.office_capacity = mini(6, employed + 1)
	var used_desks: Dictionary = {}
	for w_chk_val in sim.workers:
		var w_chk := w_chk_val as ChickenState
		if w_chk != null and w_chk.employed and w_chk.desk_index >= 0:
			used_desks[w_chk.desk_index] = true
	var target_desk := 0
	for cand_d in 6:
		if not used_desks.has(cand_d):
			target_desk = cand_d
			break
	next_hen.desk_index = target_desk
	next_hen.available_for_hire_day = 0
	next_hen.employed = true
	next_hen.hire_count += 1
	next_hen.employment_start_day = shift_number
	next_hen.assigned_lane = &"auto"
	next_hen.manually_routed = false
	next_hen.current_claim = null
	next_hen.work_state = ChickenState.WorkState.IDLE
	next_hen.work_progress = 0.0
	next_hen.morale = 90.0
	next_hen.fatigue = 0.0
	next_hen.stress = 36.0 if next_hen.id == 5 else 8.0
	if next_hen.id == 3:
		free_couch_rests_left += 1
	sim.set_worker_at_workstation(next_hen.id, true)
	sim.office_capacity_changed.emit(int(sim.office_capacity), 0)
	sim.snapshot_changed.emit(sim.snapshot())
	var arch: Dictionary = Defs.HEN_ARCHETYPES.get(next_hen.id, {}) as Dictionary
	return {
		"accepted": true,
		"hired_worker_id": next_hen.id,
		"worker_name": next_hen.display_name,
		"role": String(arch.get("role", "SPECIALIST")),
		"cost_cents": cost,
		"label": "RECRUITED %s (%s) ON SQUARE %d!" % [
			next_hen.display_name.to_upper(),
			String(arch.get("role", "SPECIALIST")),
			employed + 1,
		],
	}


func _roll_shop_offers() -> void:
	shop_offers.clear()
	var pool: Array[StringName] = []
	for relic_id in Defs.RELIC_ORDER:
		var def: Dictionary = Defs.RELIC_DEFS[relic_id] as Dictionary
		if relic_stacks(relic_id) < int(def.get("max_stacks", 1)):
			var rarity := StringName(def.get("rarity", &"common"))
			var copies := 3 if rarity == &"common" else (2 if rarity == &"uncommon" else (2 if shift_number >= 4 else 1))
			for _i in copies:
				pool.append(relic_id)
	var chosen: Array[StringName] = []
	var safety := 0
	while chosen.size() < 3 and not pool.is_empty() and safety < 40:
		safety += 1
		var pick := pool[rng.randi_range(0, pool.size() - 1)]
		if pick not in chosen:
			chosen.append(pick)
	for relic_id in chosen:
		var def: Dictionary = Defs.RELIC_DEFS[relic_id] as Dictionary
		var cur := relic_stacks(relic_id)
		var base_cost := int(def.get("cost_cents", 2000))
		var scaled_cost := roundi(float(base_cost) * pow(1.35, float(cur)) / 100.0) * 100
		shop_offers.append({
			"id": relic_id,
			"title": String(def.get("title", "")),
			"rarity": StringName(def.get("rarity", &"common")),
			"badge": String(def.get("badge", "")),
			"color": String(def.get("color", "92e4c2")),
			"description": String(def.get("description", "")),
			"cost_cents": scaled_cost,
			"owned": cur,
			"max_stacks": int(def.get("max_stacks", 1)),
			"sold": false,
		})
	var memo_pick := Defs.MEMO_ORDER[rng.randi_range(0, Defs.MEMO_ORDER.size() - 1)]
	var m_def: Dictionary = Defs.MEMO_DEFS[memo_pick] as Dictionary
	shop_memo_offer = {
		"id": memo_pick,
		"title": String(m_def.get("title", "")),
		"short": String(m_def.get("short", "")),
		"color": String(m_def.get("color", "92e8a7")),
		"description": String(m_def.get("description", "")),
		"cost_cents": int(m_def.get("cost_cents", 800)),
		"sold": false,
	}
	var st_pick := Defs.STAMP_PACK_ORDER[card_rng.randi_range(0, Defs.STAMP_PACK_ORDER.size() - 1)]
	var st_def: Dictionary = Defs.STAMP_PACK_DEFS[st_pick] as Dictionary
	shop_stamp_offer = {
		"id": st_pick,
		"title": String(st_def.get("title", "")),
		"short": String(st_def.get("short", "")),
		"seal": StringName(st_def.get("seal", &"red_encore")),
		"count": int(st_def.get("count", 2)),
		"color": String(st_def.get("color", "ff6e7a")),
		"description": String(st_def.get("description", "")),
		"cost_cents": int(st_def.get("cost_cents", 900)),
		"sold": false,
	}
	var upgradeable_hands: Array[StringName] = [
		&"double_docket",
		&"two_desk_audit",
		&"triple_stamp",
		&"paper_trail",
		&"dept_flush",
		&"full_coop",
		&"class_action",
		&"supreme_court",
	]
	var pol_pick := upgradeable_hands[card_rng.randi_range(0, upgradeable_hands.size() - 1)]
	var pol_def: Dictionary = Defs.BUREAU_HAND_DEFS[pol_pick] as Dictionary
	var cur_lvl := int(hand_levels.get(pol_pick, 1))
	shop_policy_offer = {
		"hand_id": pol_pick,
		"title": "POLICY MANUAL: %s" % String(pol_def.get("title", "")),
		"short": "LV.%d %s" % [cur_lvl + 1, String(pol_def.get("title", ""))],
		"color": String(pol_def.get("color", "6fd8ff")),
		"cost_cents": 800,
		"description": "Permanently upgrades %s to Lv.%d (+%d Chips & +%.2f× Mult every time you play it!)" % [
			String(pol_def.get("title", "")),
			cur_lvl + 1,
			int(pol_def.get("lvl_chips", 35)),
			float(pol_def.get("lvl_mult", 0.50)),
		],
		"sold": false,
	}
	# Roll Foil Booster Pack (Arcana Deck-Sculpting Pack or Celestial Policy Pack!)
	var pack_id := Defs.BOOSTER_PACK_ORDER[card_rng.randi_range(0, Defs.BOOSTER_PACK_ORDER.size() - 1)]
	var p_def: Dictionary = Defs.BOOSTER_PACK_DEFS[pack_id] as Dictionary
	shop_pack_offer = {
		"id": pack_id,
		"title": String(p_def.get("title", "")),
		"short": String(p_def.get("short", "FOIL PACK")),
		"color": String(p_def.get("color", "df88ff")),
		"cost_cents": int(p_def.get("cost_cents", 600)),
		"description": String(p_def.get("description", "")),
		"sold": false,
	}
	# Roll Corporate Voucher (1 unowned permanent run-wide rule upgrade!)
	shop_voucher_offer.clear()
	var avail_vouchers: Array[StringName] = []
	for v_id in Defs.VOUCHER_ORDER:
		if not owned_vouchers.has(v_id):
			avail_vouchers.append(v_id)
	if not avail_vouchers.is_empty():
		var v_pick := avail_vouchers[card_rng.randi_range(0, avail_vouchers.size() - 1)]
		var v_def: Dictionary = Defs.VOUCHER_DEFS[v_pick] as Dictionary
		shop_voucher_offer = {
			"id": v_pick,
			"title": String(v_def.get("title", "")),
			"short": String(v_def.get("short", "VOUCHER")),
			"color": String(v_def.get("color", "ffd866")),
			"cost_cents": int(v_def.get("cost_cents", 1200)),
			"description": String(v_def.get("description", "")),
			"sold": false,
		}


func buy_shop_memo(sim: Object) -> Dictionary:
	if phase != Phase.SHOP or sim == null or shop_memo_offer.is_empty():
		return {"accepted": false, "reason": "NO MEMO AVAILABLE"}
	if bool(shop_memo_offer.get("sold", false)):
		return {"accepted": false, "reason": "MEMO ALREADY BOUGHT"}
	if pocket_memos.size() >= Defs.MAX_POCKET_MEMOS:
		return {"accepted": false, "reason": "POCKET MEMO SLOTS FULL (2/2)!"}
	var cost := int(shop_memo_offer.get("cost_cents", 800))
	if int(sim.revenue_cents) < cost:
		return {"accepted": false, "reason": "NEED $%d FOR MEMO" % (cost / 100)}
	sim.revenue_cents -= cost
	var m_id := StringName(shop_memo_offer.get("id", &"pizza_party_memo"))
	pocket_memos.append(m_id)
	shop_memo_offer["sold"] = true
	sim.snapshot_changed.emit(sim.snapshot())
	return {
		"accepted": true,
		"memo_id": m_id,
		"title": String(shop_memo_offer.get("title", "MEMO")),
	}


func use_pocket_memo(sim: Object, slot_index: int, fox_lurking: bool = false) -> Dictionary:
	if phase != Phase.PLANNING or sim == null:
		return {"accepted": false, "reason": "USE MEMOS DURING PLANNING"}
	if slot_index < 0 or slot_index >= pocket_memos.size():
		return {"accepted": false, "reason": "EMPTY MEMO SLOT"}
	var m_id := pocket_memos[slot_index]
	pocket_memos.remove_at(slot_index)
	var exec_res := _execute_memo_effect(sim, m_id, fox_lurking)
	last_combo_headline = String(exec_res.get("label", "MEMO FILED!"))
	sim.snapshot_changed.emit(sim.snapshot())
	return exec_res


func _execute_memo_effect(sim: Object, m_id: StringName, fox_lurking: bool = false) -> Dictionary:
	var label := "MEMO FILED!"
	match m_id:
		&"burn_shredder":
			var burned := _burn_selected_or_lowest_cards(2)
			label = "INDUSTRIAL BURN! Permanently destroyed %d junk Card%s (%d Cards in Deck)!" % [
				burned, "" if burned == 1 else "s", claim_deck.size(),
			]
		&"xerox_clone":
			var cloned_title := _clone_selected_or_best_card()
			label = "XEROX DUPLICATE! Cloned %s into Deck & Hand (%d Cards in Deck)!" % [cloned_title, claim_deck.size()]
		&"glass_coat":
			var g_cnt := _enhance_selected_or_top_cards(&"glass", 2)
			label = "EGGSHELL GLASS COAT! %d Card%s upgraded to ×2.0 GLASS!" % [g_cnt, "" if g_cnt == 1 else "s"]
		&"omni_wild_stamp":
			var w_cnt := _enhance_selected_or_top_cards(&"wild", 2)
			label = "OMNI-SUIT STAMP! %d Card%s upgraded to ALL-4-SUIT WILD!" % [w_cnt, "" if w_cnt == 1 else "s"]
		&"pizza_party_memo":
			if sim != null:
				for w_val in sim.workers:
					var w := w_val as ChickenState
					if w != null and w.employed:
						w.stress = maxf(0.0, w.stress - 45.0)
						w.fatigue = maxf(0.0, w.fatigue - 35.0)
						w.morale = minf(100.0, w.morale + 18.0)
			shift_mult += 0.30
			_enhance_selected_or_top_cards(&"lucky", 1)
			label = "PIZZA PARTY! All Stress -45%, +0.30× Mult, & +1 LUCKY Scratch-Off!"
		&"audit_whiteout":
			whiteout_armed_this_bell = true
			label = "24K WHITE-OUT ARMED! Next Bell: 0% Cracks & +45% Gold/Porcelain!"
		&"triple_shot_carafe":
			if sim != null:
				for w_val in sim.workers:
					var w := w_val as ChickenState
					if w != null and w.employed:
						espresso_charged_workers[w.id] = true
						w.stress = maxf(0.0, w.stress - 12.0)
				if _find_employed_worker(sim, 1) != null:
					pip_coffee_triggered_this_bell = true
			label = "TRIPLE-SHOT CARAFE! Every Hen Armed for 2× Eggs Next Bell!"
		&"goose_subpoena":
			bells_left += 1
			var bounced_fox := false
			if fox_lurking:
				on_fox_shooed()
				bounced_fox = true
			else:
				shift_mult += 0.25
			label = "GOOSE SUBPOENA! +1 Work Bell" + (" & FOX BOUNCED!" if bounced_fox else " & +0.25× Mult!")
	return {
		"accepted": true,
		"memo_id": m_id,
		"bounced_fox": m_id == &"goose_subpoena" and fox_lurking,
		"label": label,
	}


func _destroy_card_uid_from_deck(uid: int) -> void:
	for i in range(claim_deck.size() - 1, -1, -1):
		if int(claim_deck[i].get("uid", -1)) == uid:
			if claim_deck.size() > 6:
				claim_deck.remove_at(i)
			break
	for i in range(draw_pile.size() - 1, -1, -1):
		if int(draw_pile[i].get("uid", -1)) == uid:
			draw_pile.remove_at(i)
			break


func _burn_selected_or_lowest_cards(max_burn: int) -> int:
	var target_uids: Array[int] = []
	for uid in selected_card_uids:
		if target_uids.size() < max_burn:
			target_uids.append(uid)
	if target_uids.is_empty():
		var sorted_hand := current_hand.duplicate()
		sorted_hand.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("rank", 5)) < int(b.get("rank", 5)))
		for c_v in sorted_hand:
			var c := c_v as Dictionary
			if target_uids.size() < max_burn:
				target_uids.append(int(c.get("uid", -1)))
		if target_uids.is_empty():
			var sorted_deck := claim_deck.duplicate()
			sorted_deck.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("rank", 5)) < int(b.get("rank", 5)))
			for dc_v in sorted_deck:
				var dc := dc_v as Dictionary
				if target_uids.size() < max_burn and claim_deck.size() - target_uids.size() > 6:
					target_uids.append(int(dc.get("uid", -1)))
	var burned := 0
	for b_uid in target_uids:
		if b_uid < 0 or claim_deck.size() <= 6:
			continue
		_destroy_card_uid_from_deck(b_uid)
		for hi in range(current_hand.size() - 1, -1, -1):
			if int(current_hand[hi].get("uid", -1)) == b_uid:
				current_hand.remove_at(hi)
				var repl := _draw_one_claim_card()
				if not repl.is_empty():
					current_hand.append(repl)
				break
		selected_card_uids.erase(b_uid)
		burned += 1
	return burned


func _clone_selected_or_best_card() -> String:
	var src: Dictionary = {}
	if not selected_card_uids.is_empty():
		for c in current_hand:
			if int(c.get("uid", -1)) == selected_card_uids[0]:
				src = c
				break
	if src.is_empty() and not current_hand.is_empty():
		var best_idx := 0
		for i in current_hand.size():
			if int(current_hand[i].get("rank", 0)) > int(current_hand[best_idx].get("rank", 0)):
				best_idx = i
		src = current_hand[best_idx]
	if src.is_empty() and not claim_deck.is_empty():
		src = claim_deck[claim_deck.size() - 1]
	if src.is_empty():
		return "CLAIM"
	var clone := src.duplicate(true)
	clone["uid"] = next_card_uid
	clone["selected"] = false
	next_card_uid += 1
	# If a 2nd card was selected, overwrite that 2nd card (Balatro Death style!), else add twin to deck & hand!
	if selected_card_uids.size() >= 2:
		var dst_uid := selected_card_uids[1]
		for di in claim_deck.size():
			if int(claim_deck[di].get("uid", -1)) == dst_uid:
				var rep_d := clone.duplicate(true)
				rep_d["uid"] = dst_uid
				claim_deck[di] = rep_d
				break
		for hi in current_hand.size():
			if int(current_hand[hi].get("uid", -1)) == dst_uid:
				var rep_h := clone.duplicate(true)
				rep_h["uid"] = dst_uid
				current_hand[hi] = rep_h
				break
		selected_card_uids.erase(dst_uid)
	else:
		claim_deck.append(clone.duplicate(true))
		if phase == Phase.PLANNING and current_hand.size() < effective_hand_size() + 2:
			current_hand.append(clone)
	var s_short := String((Defs.CLAIM_SUITS.get(StringName(src.get("suit", &"gold_yolk")), {}) as Dictionary).get("short", "CLAIM"))
	return "%s #%d" % [s_short, int(src.get("rank", 5))]


func _enhance_selected_or_top_cards(enh: StringName, max_count: int) -> int:
	var target_uids: Array[int] = []
	for uid in selected_card_uids:
		if target_uids.size() < max_count:
			target_uids.append(uid)
	if target_uids.is_empty():
		var sorted_hand := current_hand.duplicate()
		sorted_hand.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("rank", 5)) > int(b.get("rank", 5)))
		for c_v in sorted_hand:
			var c := c_v as Dictionary
			if target_uids.size() < max_count:
				target_uids.append(int(c.get("uid", -1)))
		if target_uids.is_empty():
			for dc in claim_deck:
				if target_uids.size() < max_count and StringName(dc.get("enhancement", &"")).is_empty():
					target_uids.append(int(dc.get("uid", -1)))
	var count := 0
	for t_uid in target_uids:
		if t_uid < 0:
			continue
		for di in claim_deck.size():
			if int(claim_deck[di].get("uid", -1)) == t_uid:
				claim_deck[di]["enhancement"] = enh
				break
		for hi in current_hand.size():
			if int(current_hand[hi].get("uid", -1)) == t_uid:
				current_hand[hi]["enhancement"] = enh
				break
		count += 1
	return count


func xerox_floor_copy(sim: Object) -> Dictionary:
	if phase != Phase.PLANNING or sim == null:
		return {"accepted": false, "reason": "XEROX DURING PLANNING"}
	var used_shift := int(sim.get_meta(&"xerox_shift_used", -1))
	if used_shift == shift_number:
		return {"accepted": false, "reason": "XEROX COPIER COOLING DOWN (1/SHIFT)"}
	var cost := 500
	if int(sim.revenue_cents) < cost:
		return {"accepted": false, "reason": "NEED $5 FOR XEROX CLONE"}
	sim.revenue_cents -= cost
	sim.set_meta(&"xerox_shift_used", shift_number)
	var cloned := _clone_selected_or_best_card()
	var msg := "XEROX COPIED %s! (%d Cards in Deck)" % [cloned, claim_deck.size()]
	last_combo_headline = msg
	sim.snapshot_changed.emit(sim.snapshot())
	return {"accepted": true, "cloned": cloned, "label": msg}


func _employed_count(sim: Object) -> int:
	var count := 0
	for w_val in sim.workers:
		var w := w_val as ChickenState
		if w != null and w.employed:
			count += 1
	return count


func _find_employed_worker(sim: Object, worker_id: int) -> ChickenState:
	if sim == null or worker_id < 0:
		return null
	for w_val in sim.workers:
		var w := w_val as ChickenState
		if w != null and w.id == worker_id and w.employed:
			return w
	return null


func _all_employed_hens_calm(sim: Object, max_stress: float) -> bool:
	var any_employed := false
	for w_val in sim.workers:
		var w := w_val as ChickenState
		if w != null and w.employed:
			any_employed = true
			if w.stress >= max_stress:
				return false
	return any_employed


func _init_starter_claim_deck() -> void:
	claim_deck.clear()
	selected_card_uids.clear()
	# Clean, readable 36-card Poker Deck: Ranks 1..9 across all 4 Suits (Amber, Red, Green, Purple)!
	# Foil Seals, Glass, Wilds, and Clips are earned via Shop Packs & Memos as your run grows!
	for suit_idx in Defs.CLAIM_SUIT_ORDER.size():
		var suit_id := Defs.CLAIM_SUIT_ORDER[suit_idx]
		for rk in range(1, 10):
			claim_deck.append({
				"uid": next_card_uid,
				"suit": suit_id,
				"rank": rk,
				"chips": rk * 4 + 6,
				"seal": &"",
				"in_tray": &"",
				"enhancement": &"",
				"selected": false,
			})
			next_card_uid += 1


func _reshuffle_and_deal_hand(hand_size: int = Defs.CLAIM_HAND_SIZE) -> void:
	draw_pile.clear()
	selected_card_uids.clear()
	for c in claim_deck:
		var copy := c.duplicate(true)
		copy["selected"] = false
		draw_pile.append(copy)
	for i in range(draw_pile.size() - 1, 0, -1):
		var j := card_rng.randi_range(0, i)
		var tmp := draw_pile[i]
		draw_pile[i] = draw_pile[j]
		draw_pile[j] = tmp
	current_hand.clear()
	for _k in mini(hand_size, draw_pile.size()):
		current_hand.append(draw_pile.pop_back())


func _draw_one_claim_card() -> Dictionary:
	if draw_pile.is_empty():
		for c in claim_deck:
			var copy := c.duplicate(true)
			copy["selected"] = false
			draw_pile.append(copy)
		for i in range(draw_pile.size() - 1, 0, -1):
			var j := card_rng.randi_range(0, i)
			var tmp := draw_pile[i]
			draw_pile[i] = draw_pile[j]
			draw_pile[j] = tmp
	if draw_pile.is_empty():
		return {}
	return draw_pile.pop_back()


func _replace_played_hand_cards() -> void:
	var kept: Array[Dictionary] = []
	var needed := 0
	for c in current_hand:
		if bool(c.get("selected", false)):
			needed += 1
		else:
			kept.append(c)
	if needed == 0 and not current_hand.is_empty():
		kept = current_hand.slice(1)
		needed = 1
	current_hand = kept
	selected_card_uids.clear()
	for _n in needed:
		var drawn := _draw_one_claim_card()
		if not drawn.is_empty():
			current_hand.append(drawn)


func toggle_hand_card(card_index: int) -> Dictionary:
	if phase != Phase.PLANNING or card_index < 0 or card_index >= current_hand.size():
		return {"accepted": false}
	var uid := int(current_hand[card_index].get("uid", -1))
	var cur := bool(current_hand[card_index].get("selected", false))
	if not cur and selected_card_uids.size() >= Defs.MAX_PLAYED_CLAIMS:
		return {"accepted": false, "reason": "MAX 5 CLAIM CARDS PER BELL!"}
	current_hand[card_index]["selected"] = not cur
	if not cur:
		if uid not in selected_card_uids:
			selected_card_uids.append(uid)
	else:
		selected_card_uids.erase(uid)
	var ev := evaluate_selected_hand()
	if selected_card_uids.is_empty():
		last_combo_headline = "SELECT 1–5 CLAIM CARDS TO WAKE UP PERCHES (OR SHRED)!"
	else:
		last_combo_headline = "AIMING: %s Lv.%d (+%d Chips · +%.2f× Mult)" % [
			String(ev.get("title", "SINGLE FILING")),
			int(ev.get("level", 1)),
			int(ev.get("chips", 0)),
			float(ev.get("mult_add", 0.0)),
		]
	return {"accepted": true, "selected": not cur, "hand_title": String(ev.get("title", ""))}


func shred_selected_claims(sim: Object) -> Dictionary:
	if phase != Phase.PLANNING or shreds_left <= 0:
		return {"accepted": false, "reason": "NO SHREDS LEFT THIS SHIFT!"}
	if current_hand.is_empty():
		return {"accepted": false, "reason": "NO CARDS IN HAND"}
	var shred_indices: Array[int] = []
	for i in current_hand.size():
		if bool(current_hand[i].get("selected", false)):
			shred_indices.append(i)
	if shred_indices.is_empty():
		shred_indices.append(0)
	shreds_left -= 1
	var shredded_n := shred_indices.size()
	shreds_used_this_shift += shredded_n
	var shred_relic := relic_stacks(&"shredder_confetti")
	if shred_relic > 0:
		shift_mult += 0.20 * float(shred_relic * shredded_n)
		if &"shredder_confetti" not in recent_triggered_relics:
			recent_triggered_relics.append(&"shredder_confetti")
	var remaining: Array[Dictionary] = []
	for i in current_hand.size():
		if i not in shred_indices:
			remaining.append(current_hand[i])
	current_hand = remaining
	selected_card_uids.clear()
	for _k in shredded_n:
		var drawn := _draw_one_claim_card()
		if not drawn.is_empty():
			current_hand.append(drawn)
	last_combo_headline = "SHREDDED %d CLAIM%s! Pick 1–4 fresh Cards (%d Shred%s left)" % [
		shredded_n,
		"" if shredded_n == 1 else "S",
		shreds_left,
		"" if shreds_left == 1 else "s",
	]
	if sim != null:
		sim.snapshot_changed.emit(sim.snapshot())
	return {
		"accepted": true,
		"shredded": shredded_n,
		"shreds_left": shreds_left,
		"hand_title": "SHREDDED",
	}


func evaluate_selected_hand() -> Dictionary:
	var sel: Array[Dictionary] = []
	# Preserve exact player click order (Card #1 -> Perch #1, Card #2 -> Perch #2)!
	for uid in selected_card_uids:
		for c in current_hand:
			if int(c.get("uid", -1)) == uid and bool(c.get("selected", false)):
				sel.append(c)
				break
	if sel.is_empty():
		for c in current_hand:
			if bool(c.get("selected", false)):
				sel.append(c)
	var none_selected := sel.is_empty()
	if none_selected and not current_hand.is_empty():
		sel.append(current_hand[0])

	var suit_counts: Dictionary = {}
	var wild_count := 0
	var rank_counts: Dictionary = {}
	var sorted_ranks: Array[int] = []
	var card_chips_sum := 0
	var fox_debuffed_shift := active_boss_id() in [&"fox_subpoena", &"overtime_audit"]
	for c in sel:
		var s := StringName(c.get("suit", &"gold_yolk"))
		var enh := StringName(c.get("enhancement", &""))
		var r := int(c.get("rank", 5))
		if enh == &"wild":
			wild_count += 1
		else:
			suit_counts[s] = int(suit_counts.get(s, 0)) + 1
		rank_counts[r] = int(rank_counts.get(r, 0)) + 1
		if r not in sorted_ranks:
			sorted_ranks.append(r)
		if not (fox_debuffed_shift and s == &"fox_hazard" and enh != &"wild"):
			card_chips_sum += int(c.get("chips", 12)) + (12 if (s == &"fox_hazard" or enh == &"wild") else 0)
	sorted_ranks.sort()

	var max_non_wild_suit := 0
	for s_k in suit_counts.keys():
		max_non_wild_suit = maxi(max_non_wild_suit, int(suit_counts[s_k]))
	var max_suit := max_non_wild_suit + wild_count

	var max_rank := 0
	var pair_count := 0
	for r_k in rank_counts.keys():
		var cnt := int(rank_counts[r_k])
		max_rank = maxi(max_rank, cnt)
		if cnt >= 2:
			pair_count += 1

	var has_conveyor := relic_stacks(&"straight_conveyor") > 0
	var req_run := 3 if has_conveyor else 4
	var req_flush := 3 if relic_stacks(&"flush_filing_cabinet") > 0 else 4
	var max_gap := 2 if has_conveyor else 1
	var longest_run := 1 if not sorted_ranks.is_empty() else 0
	var cur_run := 1
	for i in range(1, sorted_ranks.size()):
		var diff := sorted_ranks[i] - sorted_ranks[i - 1]
		if diff <= max_gap:
			cur_run += 1
			longest_run = maxi(longest_run, cur_run)
		else:
			cur_run = 1

	var is_straight := longest_run >= req_run and sel.size() >= req_run
	var is_flush := max_suit >= req_flush and sel.size() >= req_flush
	var hand_id: StringName = &"single_filing"
	if max_rank >= 5 or (is_straight and is_flush and sel.size() >= 4):
		hand_id = &"supreme_court"
	elif max_rank >= 4 or max_suit >= 5:
		hand_id = &"class_action"
	elif max_rank >= 3 and pair_count >= 2:
		hand_id = &"full_coop"
	elif is_flush:
		hand_id = &"dept_flush"
	elif is_straight:
		hand_id = &"paper_trail"
	elif max_rank >= 3:
		hand_id = &"triple_stamp"
	elif pair_count >= 2:
		hand_id = &"two_desk_audit"
	elif max_rank >= 2:
		hand_id = &"double_docket"

	var def: Dictionary = Defs.BUREAU_HAND_DEFS.get(hand_id, Defs.BUREAU_HAND_DEFS[&"single_filing"]) as Dictionary
	var lvl := maxi(1, int(hand_levels.get(hand_id, 1)))
	var extra_lvls := lvl - 1
	var total_hand_chips := int(def.get("chips", 8)) + extra_lvls * int(def.get("lvl_chips", 28))
	var total_hand_mult := float(def.get("mult_add", 0.0)) + float(extra_lvls) * float(def.get("lvl_mult", 0.45))
	return {
		"hand_id": hand_id,
		"level": lvl,
		"none_selected": none_selected,
		"title": String(def.get("title", "SINGLE FILING")),
		"chips": total_hand_chips + card_chips_sum,
		"base_hand_chips": total_hand_chips,
		"mult_add": total_hand_mult,
		"color": String(def.get("color", "9ec4d1")),
		"cards": sel,
	}


func buy_shop_voucher(sim: Object) -> Dictionary:
	if phase != Phase.SHOP or sim == null or shop_voucher_offer.is_empty():
		return {"accepted": false, "reason": "NO VOUCHER AVAILABLE"}
	if bool(shop_voucher_offer.get("sold", false)):
		return {"accepted": false, "reason": "VOUCHER ALREADY REDEEMED"}
	var cost := int(shop_voucher_offer.get("cost_cents", 1200))
	if int(sim.revenue_cents) < cost:
		return {"accepted": false, "reason": "NEED $%d FOR VOUCHER" % (cost / 100)}
	sim.revenue_cents -= cost
	var v_id := StringName(shop_voucher_offer.get("id", &"ergonomic_perches"))
	owned_vouchers[v_id] = true
	shop_voucher_offer["sold"] = true
	if v_id == &"executive_nepotism":
		for h_id in Defs.BUREAU_HAND_ORDER:
			hand_levels[h_id] = int(hand_levels.get(h_id, 1)) + 1
	sim.snapshot_changed.emit(sim.snapshot())
	return {
		"accepted": true,
		"voucher_id": v_id,
		"title": String(shop_voucher_offer.get("title", "VOUCHER")),
	}


func open_shop_pack(sim: Object) -> Dictionary:
	if phase != Phase.SHOP or sim == null or shop_pack_offer.is_empty():
		return {"accepted": false, "reason": "NO BOOSTER PACK AVAILABLE"}
	if bool(shop_pack_offer.get("sold", false)):
		return {"accepted": false, "reason": "BOOSTER PACK ALREADY OPENED"}
	var cost := int(shop_pack_offer.get("cost_cents", 600))
	if int(sim.revenue_cents) < cost:
		return {"accepted": false, "reason": "NEED $%d FOR FOIL PACK" % (cost / 100)}
	sim.revenue_cents -= cost
	shop_pack_offer["sold"] = true
	booster_pack_kind = StringName(shop_pack_offer.get("id", &"arcana_dossier_pack"))
	booster_pack_choices.clear()
	if booster_pack_kind == &"arcana_dossier_pack":
		var arcana_pool: Array[StringName] = [&"burn_shredder", &"xerox_clone", &"glass_coat", &"omni_wild_stamp", &"pizza_party_memo"]
		for i in range(arcana_pool.size() - 1, 0, -1):
			var j := card_rng.randi_range(0, i)
			var tmp := arcana_pool[i]
			arcana_pool[i] = arcana_pool[j]
			arcana_pool[j] = tmp
		for idx in 3:
			var m_id := arcana_pool[idx]
			var m_def: Dictionary = Defs.MEMO_DEFS[m_id] as Dictionary
			booster_pack_choices.append({
				"kind": &"memo",
				"id": m_id,
				"title": String(m_def.get("title", "")),
				"badge": String(m_def.get("short", "")),
				"color": String(m_def.get("color", "df88ff")),
				"description": String(m_def.get("description", "")),
			})
	else:
		var cel_pool: Array[StringName] = [&"double_docket", &"two_desk_audit", &"triple_stamp", &"paper_trail", &"dept_flush", &"full_coop", &"class_action"]
		for i in range(cel_pool.size() - 1, 0, -1):
			var j := card_rng.randi_range(0, i)
			var tmp := cel_pool[i]
			cel_pool[i] = cel_pool[j]
			cel_pool[j] = tmp
		for idx in 3:
			var h_id := cel_pool[idx]
			var h_def: Dictionary = Defs.BUREAU_HAND_DEFS[h_id] as Dictionary
			var lvl_gain := 2 if idx == 0 else 1
			var cur_l := int(hand_levels.get(h_id, 1))
			booster_pack_choices.append({
				"kind": &"policy",
				"id": h_id,
				"levels": lvl_gain,
				"title": String(h_def.get("title", "")),
				"badge": "+%d LVL (Lv.%d -> Lv.%d)" % [lvl_gain, cur_l, cur_l + lvl_gain],
				"color": String(h_def.get("color", "6fd8ff")),
				"description": "Permanently upgrades %s by +%d Level%s (+%d Chips & +%.2f× Mult)!" % [
					String(h_def.get("title", "")),
					lvl_gain,
					"" if lvl_gain == 1 else "s",
					int(h_def.get("lvl_chips", 35)) * lvl_gain,
					float(h_def.get("lvl_mult", 0.50)) * float(lvl_gain),
				],
			})
	booster_pack_open = true
	sim.snapshot_changed.emit(sim.snapshot())
	return {"accepted": true, "pack_id": booster_pack_kind, "choices": booster_pack_choices.size()}


func pick_booster_pack_choice(sim: Object, choice_index: int) -> Dictionary:
	if not booster_pack_open or choice_index < 0 or choice_index >= booster_pack_choices.size():
		return {"accepted": false}
	var ch: Dictionary = booster_pack_choices[choice_index] as Dictionary
	var kind := StringName(ch.get("kind", &"memo"))
	var res_label := "PACK CARD CLAIMED!"
	if kind == &"memo":
		var m_id := StringName(ch.get("id", &"burn_shredder"))
		var ex := _execute_memo_effect(sim, m_id, false)
		res_label = String(ex.get("label", "DOSSIER EXECUTED!"))
	else:
		var h_id := StringName(ch.get("id", &"dept_flush"))
		var lvls := int(ch.get("levels", 1))
		hand_levels[h_id] = int(hand_levels.get(h_id, 1)) + lvls
		res_label = "%s UPGRADED TO LV.%d!" % [String(ch.get("title", "HAND")), int(hand_levels[h_id])]
	booster_pack_open = false
	booster_pack_choices.clear()
	if sim != null:
		sim.snapshot_changed.emit(sim.snapshot())
	return {"accepted": true, "label": res_label}


func skip_booster_pack(sim: Object) -> Dictionary:
	booster_pack_open = false
	booster_pack_choices.clear()
	if sim != null:
		sim.snapshot_changed.emit(sim.snapshot())
	return {"accepted": true}


func buy_shop_policy(sim: Object) -> Dictionary:
	if phase != Phase.SHOP or sim == null or shop_policy_offer.is_empty():
		return {"accepted": false, "reason": "NO POLICY AVAILABLE"}
	if bool(shop_policy_offer.get("sold", false)):
		return {"accepted": false, "reason": "POLICY ALREADY FILED"}
	var cost := int(shop_policy_offer.get("cost_cents", 800))
	if int(sim.revenue_cents) < cost:
		return {"accepted": false, "reason": "NEED $%d FOR POLICY" % (cost / 100)}
	sim.revenue_cents -= cost
	var h_id := StringName(shop_policy_offer.get("hand_id", &"dept_flush"))
	var next_lvl := int(hand_levels.get(h_id, 1)) + 1
	hand_levels[h_id] = next_lvl
	shop_policy_offer["sold"] = true
	sim.snapshot_changed.emit(sim.snapshot())
	return {
		"accepted": true,
		"hand_id": h_id,
		"level": next_lvl,
		"new_level": next_lvl,
		"title": String(shop_policy_offer.get("title", "POLICY")),
	}


func open_hr_dossier_draft(sim: Object) -> Dictionary:
	if sim == null:
		return {"accepted": false}
	var employed := _employed_count(sim)
	if employed >= 6:
		return {"accepted": false, "reason": "ALL 6 PERCHES FULL!"}
	var cost := Defs.hen_plot_unlock_cost_cents(employed)
	if int(sim.revenue_cents) < cost:
		return {"accepted": false, "reason": "NEED $%d CASH TO RECRUIT" % (cost / 100)}
	if recruit_candidates.is_empty():
		var pool_workers: Array[ChickenState] = []
		for w_val in sim.workers:
			var w := w_val as ChickenState
			if w != null and not w.employed:
				pool_workers.append(w)
		for i in range(pool_workers.size() - 1, 0, -1):
			var j := card_rng.randi_range(0, i)
			var tmp := pool_workers[i]
			pool_workers[i] = pool_workers[j]
			pool_workers[j] = tmp
		var trait_pool: Array = Defs.SPECIALIST_TRAIT_ORDER.duplicate()
		for i in range(trait_pool.size() - 1, 0, -1):
			var j := card_rng.randi_range(0, i)
			var t_tmp := StringName(trait_pool[i])
			trait_pool[i] = trait_pool[j]
			trait_pool[j] = t_tmp
		for idx in mini(3, pool_workers.size()):
			var cand_w := pool_workers[idx]
			var tr_id := StringName(trait_pool[idx % trait_pool.size()])
			var arch: Dictionary = Defs.HEN_ARCHETYPES.get(cand_w.id, {}) as Dictionary
			var tr_def: Dictionary = Defs.SPECIALIST_TRAITS.get(tr_id, {}) as Dictionary
			recruit_candidates.append({
				"worker_id": cand_w.id,
				"name": cand_w.display_name,
				"role": String(arch.get("role", "SPECIALIST")),
				"arch_tag": String(arch.get("tag", "")),
				"arch_summary": String(arch.get("summary", "")),
				"color": String(arch.get("color", "f4c76b")),
				"trait_id": tr_id,
				"trait_badge": String(tr_def.get("badge", "")),
				"trait_summary": String(tr_def.get("summary", "")),
				"cost_cents": cost,
			})
	hr_draft_open = true
	sim.snapshot_changed.emit(sim.snapshot())
	return {"accepted": true, "candidates": recruit_candidates.size()}


func close_hr_dossier_draft(sim: Object) -> Dictionary:
	hr_draft_open = false
	if sim != null:
		sim.snapshot_changed.emit(sim.snapshot())
	return {"accepted": true}


func pick_hr_candidate(sim: Object, choice_index: int) -> Dictionary:
	if sim == null or choice_index < 0 or choice_index >= recruit_candidates.size():
		return {"accepted": false, "reason": "INVALID CANDIDATE"}
	var employed := _employed_count(sim)
	if employed >= 6:
		hr_draft_open = false
		return {"accepted": false, "reason": "FLOCK FULL"}
	var cost := Defs.hen_plot_unlock_cost_cents(employed)
	if int(sim.revenue_cents) < cost:
		return {"accepted": false, "reason": "NEED $%d CASH" % (cost / 100)}
	var choice: Dictionary = recruit_candidates[choice_index] as Dictionary
	var target_wid := int(choice.get("worker_id", -1))
	var chosen_hen: ChickenState = null
	for w_val in sim.workers:
		var cand := w_val as ChickenState
		if cand != null and cand.id == target_wid and not cand.employed:
			chosen_hen = cand
			break
	if chosen_hen == null:
		return buy_next_hen_plot(sim)
	sim.revenue_cents -= cost
	sim.office_capacity = mini(6, employed + 1)
	var used_desks: Dictionary = {}
	for w_chk_val in sim.workers:
		var w_chk := w_chk_val as ChickenState
		if w_chk != null and w_chk.employed and w_chk.desk_index >= 0:
			used_desks[w_chk.desk_index] = true
	var target_desk := 0
	for cand_d in 6:
		if not used_desks.has(cand_d):
			target_desk = cand_d
			break
	chosen_hen.desk_index = target_desk
	chosen_hen.available_for_hire_day = 0
	chosen_hen.employed = true
	chosen_hen.hire_count += 1
	chosen_hen.employment_start_day = shift_number
	chosen_hen.assigned_lane = &"auto"
	chosen_hen.manually_routed = false
	chosen_hen.current_claim = null
	chosen_hen.work_state = ChickenState.WorkState.IDLE
	chosen_hen.work_progress = 0.0
	chosen_hen.morale = 92.0
	chosen_hen.fatigue = 0.0
	chosen_hen.stress = 36.0 if chosen_hen.id == 5 else 8.0
	if chosen_hen.id == 3:
		free_couch_rests_left += 1
	var tr_id := StringName(choice.get("trait_id", &""))
	if not tr_id.is_empty():
		worker_traits[chosen_hen.id] = tr_id
	hr_draft_open = false
	recruit_candidates.clear()
	sim.set_worker_at_workstation(chosen_hen.id, true)
	sim.office_capacity_changed.emit(int(sim.office_capacity), 0)
	sim.snapshot_changed.emit(sim.snapshot())
	return {
		"accepted": true,
		"hired_worker_id": chosen_hen.id,
		"worker_name": chosen_hen.display_name,
		"trait_id": tr_id,
		"cost_cents": cost,
	}


func move_relic_in_order(relic_id: StringName, step: int) -> Dictionary:
	_sync_relic_order_integrity()
	var idx := relic_order.find(relic_id)
	if idx < 0:
		return {"accepted": false}
	var target := clampi(idx + step, 0, relic_order.size() - 1)
	if target == idx:
		return {"accepted": false}
	relic_order.remove_at(idx)
	relic_order.insert(target, relic_id)
	return {"accepted": true, "new_index": target}


func _sync_relic_order_integrity() -> void:
	for k_val in owned_relics.keys():
		var k := StringName(k_val)
		if int(owned_relics[k]) > 0 and k not in relic_order:
			relic_order.append(k)
	for i in range(relic_order.size() - 1, -1, -1):
		if relic_stacks(relic_order[i]) <= 0:
			relic_order.remove_at(i)


func _resolve_relic_shelf_chain(
	sim: Object,
	initial_pts: int,
	hand_id: StringName,
	gold_count: int,
	low_cash: bool,
) -> Dictionary:
	_sync_relic_order_integrity()
	var running_pts := float(maxi(0, initial_pts))
	var events: Array[Dictionary] = []
	for idx in relic_order.size():
		var r_id := relic_order[idx]
		var target_id := r_id
		var is_copy := false
		if r_id == &"blueprint_clipboard":
			is_copy = true
			target_id = &""
			for look in range(idx + 1, relic_order.size()):
				if relic_order[look] != &"blueprint_clipboard":
					target_id = relic_order[look]
					break
			if target_id.is_empty():
				continue
		var stacks := maxi(1, relic_stacks(r_id)) if is_copy else relic_stacks(target_id)
		var pts_add := 0.0
		var mult_x := 1.0
		var cash_gain := 0
		var tag := ""
		match target_id:
			&"shredder_confetti":
				if shreds_used_this_shift > 0:
					pts_add = float(28 * shreds_used_this_shift * stacks)
					tag = "+%d PTS" % roundi(pts_add)
			&"flush_filing_cabinet":
				if hand_id in [&"dept_flush", &"class_action", &"supreme_court"]:
					mult_x = pow(1.75, float(stacks))
					tag = "×%.2f!" % mult_x
			&"straight_conveyor":
				if hand_id in [&"paper_trail", &"supreme_court"]:
					mult_x = pow(1.60, float(stacks))
					tag = "×%.2f!" % mult_x
			&"vagabond_thermos":
				if low_cash:
					mult_x = pow(1.65, float(stacks))
					cash_gain = 200 * stacks
					tag = "×%.2f & +$%d!" % [mult_x, cash_gain / 100]
			&"glass_incubator":
				if gold_count > 0:
					mult_x = pow(1.45, float(mini(3, gold_count) * stacks))
					tag = "×%.2f!" % mult_x
			&"cluck_fever_disco":
				if fever_active:
					mult_x = 1.75
					tag = "FEVER ×1.75!"
		if pts_add > 0.0 or mult_x > 1.001 or cash_gain > 0:
			running_pts = (running_pts + pts_add) * mult_x
			if cash_gain > 0 and sim != null:
				sim.revenue_cents += cash_gain
			if r_id not in recent_triggered_relics:
				recent_triggered_relics.append(r_id)
			events.append({
				"relic_id": r_id,
				"copied_id": target_id if is_copy else &"",
				"tag": ("COPY " + tag) if is_copy else tag,
				"pts_after": roundi(running_pts),
			})
	var final_pts := roundi(running_pts)
	return {
		"extra_pts": maxi(0, final_pts - initial_pts),
		"events": events,
	}


func _roll_skip_shift_tag() -> void:
	skip_shift_tag.clear()
	if is_boss_shift():
		return
	var mod := posmod(shift_number + card_rng.randi_range(0, 2), 3)
	if mod == 0:
		skip_shift_tag = {
			"id": &"tag_encore_cash",
			"label": "SKIP SHIFT -> +$16 & +2 ENCORE STAMPS!",
			"tooltip": "Skip this Shift right now to pocket +$16 Cash and stamp 2 RED ENCORE (2× Desk Re-Trigger!) seals onto your Claim Deck!",
			"color": "ff8090",
		}
	elif mod == 1:
		skip_shift_tag = {
			"id": &"tag_free_relic",
			"label": "SKIP SHIFT -> FREE SYNERGY RELIC + $10!",
			"tooltip": "Skip this Shift right now to receive 1 random Uncommon/Rare Relic for FREE plus +$10 Cash!",
			"color": "ffd866",
		}
	else:
		skip_shift_tag = {
			"id": &"tag_venture_dividend",
			"label": "SKIP SHIFT -> DOUBLE BANK (MAX +$32)!",
			"tooltip": "Skip this Shift right now to instantly double your current Cash (up to +$32) and jump to the next Shift!",
			"color": "7ef2b3",
		}


func skip_current_shift(sim: Object) -> Dictionary:
	if phase != Phase.PLANNING or bells_left < bells_max or skip_shift_tag.is_empty() or is_boss_shift() or sim == null:
		return {"accepted": false, "reason": "CAN ONLY SKIP BEFORE BELL #1 ON NON-BOSS SHIFTS"}
	var tag_id := StringName(skip_shift_tag.get("id", &""))
	var reward_note := "SHIFT SKIPPED!"
	if tag_id == &"tag_encore_cash":
		sim.revenue_cents += 1600
		_apply_stamp_to_deck(&"red_encore", 2)
		reward_note = "SKIPPED SHIFT! +$16 & +2 ENCORE STAMPS ADDED!"
	elif tag_id == &"tag_free_relic":
		sim.revenue_cents += 1000
		var cands: Array[StringName] = []
		for r_id in Defs.RELIC_ORDER:
			var def: Dictionary = Defs.RELIC_DEFS[r_id] as Dictionary
			if StringName(def.get("rarity", &"common")) in [&"uncommon", &"rare"] and relic_stacks(r_id) < int(def.get("max_stacks", 1)):
				cands.append(r_id)
		if not cands.is_empty():
			var won := cands[card_rng.randi_range(0, cands.size() - 1)]
			owned_relics[won] = relic_stacks(won) + 1
			if won not in relic_order:
				relic_order.append(won)
			var w_title := String((Defs.RELIC_DEFS[won] as Dictionary).get("title", "RELIC"))
			reward_note = "SKIPPED SHIFT! FREE %s + $10!" % w_title
	else:
		var gain := clampi(int(sim.revenue_cents), 1200, 3200)
		sim.revenue_cents += gain
		reward_note = "SKIPPED SHIFT! DIVIDEND +$%d!" % (gain / 100)
	_begin_shift_internal(sim, shift_number + 1)
	last_combo_headline = reward_note
	sim.snapshot_changed.emit(sim.snapshot())
	return {
		"accepted": true,
		"shift_number": shift_number,
		"spawn_boss_fox": active_boss_id() in [&"fox_subpoena", &"farmers_harvest", &"overtime_audit"],
		"label": reward_note,
	}


func buy_shop_stamp(sim: Object) -> Dictionary:
	if phase != Phase.SHOP or sim == null or shop_stamp_offer.is_empty():
		return {"accepted": false, "reason": "NO STAMP PACK AVAILABLE"}
	if bool(shop_stamp_offer.get("sold", false)):
		return {"accepted": false, "reason": "STAMP PACK ALREADY OPENED"}
	var cost := int(shop_stamp_offer.get("cost_cents", 900))
	if int(sim.revenue_cents) < cost:
		return {"accepted": false, "reason": "NEED $%d FOR STAMP PACK" % (cost / 100)}
	sim.revenue_cents -= cost
	var seal := StringName(shop_stamp_offer.get("seal", &"red_encore"))
	var cnt := int(shop_stamp_offer.get("count", 2))
	_apply_stamp_to_deck(seal, cnt)
	shop_stamp_offer["sold"] = true
	sim.snapshot_changed.emit(sim.snapshot())
	return {
		"accepted": true,
		"seal": seal,
		"count": cnt,
		"title": String(shop_stamp_offer.get("title", "STAMP PACK")),
	}


func _apply_stamp_to_deck(seal: StringName, count: int) -> void:
	var unstamped: Array[int] = []
	for i in claim_deck.size():
		if StringName(claim_deck[i].get("seal", &"")).is_empty():
			unstamped.append(i)
	for _c in count:
		if not unstamped.is_empty():
			var pick_pos := card_rng.randi_range(0, unstamped.size() - 1)
			var d_idx := unstamped[pick_pos]
			unstamped.remove_at(pick_pos)
			claim_deck[d_idx]["seal"] = seal
		elif not claim_deck.is_empty():
			var fallback := card_rng.randi_range(0, claim_deck.size() - 1)
			claim_deck[fallback]["seal"] = seal
