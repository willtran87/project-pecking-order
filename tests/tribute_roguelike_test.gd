extends SceneTree

const FloorToyActionsScript := preload("res://core/simulation/floor_toy_actions.gd")
const TributeRunDefsScript := preload("res://core/roguelike/tribute_run_defs.gd")
const TributeRunStateScript := preload("res://core/roguelike/tribute_run_state.gd")
const TributeCardArtScript := preload("res://features/roguelike/tribute_card_art.gd")


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var failures: Array[String] = []
	var office := Office.new()
	root.add_child(office)
	await process_frame
	await process_frame

	var toys := office.find_child("OfficeFloorToys", true, false) as OfficeFloorToys
	_check(toys != null, "Office should include OfficeFloorToys", failures)
	if toys == null:
		quit(1)
		return

	toys.boot_continuous_economy(true)
	await process_frame

	var sim := office._simulation
	var run := FloorToyActionsScript.tribute_run_state(sim)
	_check(run != null, "boot_continuous_economy should initialize TributeRunState", failures)
	var hud := toys.find_child("TributeRunHud", true, false) as TributeRunHud
	_check(
		hud != null and hud.visible and hud.is_main_menu_open(),
		"Booting with show_main_menu=true should display the 3D-backed Main Menu before gameplay",
		failures,
	)

	# Start the 4-Step Interactive Tutorial from the Main Menu!
	hud.start_tutorial_run_requested.emit()
	await process_frame
	_check(
		not hud.is_main_menu_open() and hud.tutorial_step() == 1,
		"Clicking PLAY TUTORIAL & START RUN should close Main Menu and enter Tutorial Step 1",
		failures,
	)
	_check(
		run.shift_number == 1
		and run.quota_target_pts == 500
		and run.bells_left == 5
		and int(sim.office_capacity) == 2
		and is_zero_approx(float(office._clock.effective_multiplier())),
		"Shift 1 should start Turn-Based (0x clock, 5 Bells, 500 PTS Quota, 2 synergistic hens)",
		failures,
	)
	_check(
		office._shift_clock_status_host == null or not office._shift_clock_status_host.visible,
		"Legacy 8:00 AM real-time shift clock should be hidden in Turn-Based Tribute mode",
		failures,
	)

	# Verify HUD buttons are persistent across frames (never queue_free'd mid-click!)
	var aim_btn_0 := hud.find_child("AimRoosterBtn_0", true, false) as Button
	var cof_btn_0 := hud.find_child("HenCoffeeBtn_0", true, false) as Button
	var aim_id_before := aim_btn_0.get_instance_id() if aim_btn_0 != null else 0
	var cof_id_before := cof_btn_0.get_instance_id() if cof_btn_0 != null else 0
	await process_frame
	await process_frame
	var aim_btn_after := hud.find_child("AimRoosterBtn_0", true, false) as Button
	var cof_btn_after := hud.find_child("HenCoffeeBtn_0", true, false) as Button
	_check(
		aim_btn_after != null
		and cof_btn_after != null
		and aim_btn_after.get_instance_id() == aim_id_before
		and cof_btn_after.get_instance_id() == cof_id_before,
		"Dock per-hen buttons must persist across _process frames so real human mouse clicks never drop",
		failures,
	)

	# Tutorial Step 1 -> Step 2: Pin Rooster to Pip (id 1)!
	sim.perform_floor_toy_action(&"tribute_pin_rooster", 1)
	await process_frame
	_check(hud.tutorial_step() == 2, "Pinning Rooster to Pip should auto-advance Tutorial to Step 2", failures)

	# 1. Serve Coffee to Pip (id 1 — Espresso Intern) -> Tutorial Step 2 -> Step 3!
	var coffee_res: Dictionary = sim.perform_floor_toy_action(&"deliver_coffee", 1)
	await process_frame
	_check(
		bool(coffee_res.get("accepted", false))
		and bool(run.espresso_charged_workers.get(1, false))
		and hud.tutorial_step() == 3,
		"Serving Coffee to Pip should charge her for 2x Espresso Eggs and advance Tutorial to Step 3",
		failures,
	)

	# 2. Verify 0-card Bell is rejected (Balatro rule!), then select 2 cards & Ring Bell #1 -> Step 4!
	var zero_bell: Dictionary = FloorToyActionsScript.ring_tribute_bell(sim, false)
	_check(
		not bool(zero_bell.get("accepted", false)),
		"Ringing the Work Bell with 0 selected Claim Cards must be rejected",
		failures,
	)
	sim.perform_floor_toy_action(&"tribute_toggle_card", 0)
	sim.perform_floor_toy_action(&"tribute_toggle_card", 1)
	var bell_1: Dictionary = FloorToyActionsScript.ring_tribute_bell(sim, false)
	await process_frame
	var steps_1: Array = bell_1.get("steps", []) as Array
	_check(
		bool(bell_1.get("accepted", false))
		and run.bells_left == 4
		and steps_1.size() >= 3
		and run.quota_pts >= 80
		and run.shift_mult > 1.0
		and hud.tutorial_step() == 4,
		"Bell #1 with 2 played cards should fire Mabel + Pip (2x Espresso), boost Mult, and advance Tutorial to Step 4",
		failures,
	)

	while run.quota_pts < run.quota_target_pts and run.bells_left > 0:
		FloorToyActionsScript.settle_tribute_after_bell(sim)
		for pick_i in mini(4, run.current_hand.size()):
			sim.perform_floor_toy_action(&"tribute_toggle_card", pick_i)
		FloorToyActionsScript.ring_tribute_bell(sim, false)
	_check(run.quota_pts >= 500, "Shift 1 should reach the 500 PTS Quota within 5 Bells", failures)

	# 3. Claim Shift 1 Reward with unused Bells -> Unused Bell Cash Bonus + Interest -> Draft Shop!
	var cash_before_settle: int = sim.revenue_cents
	var settle_1: Dictionary = (
		sim.perform_floor_toy_action(&"tribute_cash_out_early", -1)
		if run.bells_left > 0 else
		FloorToyActionsScript.settle_tribute_after_bell(sim)
	)
	_check(
		bool(settle_1.get("passed", false))
		and int(settle_1.get("unused_bell_bonus_cents", 0)) >= 500
		and sim.revenue_cents > cash_before_settle
		and run.phase == TributeRunStateScript.Phase.SHOP
		and run.shop_offers.size() == 3,
		"Claiming Shift 1 early with unused Bells should pay +$5/Bell bonus + Interest and open the 3-card Draft Shop",
		failures,
	)

	await process_frame
	var shop_btn_0 := hud.find_child("BuyShopOfferButton_0", true, false) as Button
	var shop_id_before := shop_btn_0.get_instance_id() if shop_btn_0 != null else 0
	await process_frame
	var shop_btn_after := hud.find_child("BuyShopOfferButton_0", true, false) as Button
	_check(
		shop_btn_after != null and shop_btn_after.get_instance_id() == shop_id_before,
		"Draft Shop offer buttons must persist across _process frames",
		failures,
	)

	# Verify plots & workstations follow row-by-row left-to-right order (Back 1->2->3, Front 4->5->6)!
	var expected_coop_positions: Array[Vector3] = [
		Vector3(-6.0, 0.0, -2.8),
		Vector3(0.0, 0.0, -2.8),
		Vector3(6.0, 0.0, -2.8),
		Vector3(-6.0, 0.0, 3.0),
		Vector3(0.0, 0.0, 3.0),
		Vector3(6.0, 0.0, 3.0),
	]
	for p_idx in 6:
		var ws_node := office.find_child("Workstation_%02d" % p_idx, true, false) as Node3D
		var plot_node := office.find_child("HenPlotSquare_%d" % p_idx, true, false) as Node3D
		_check(
			ws_node != null
			and plot_node != null
			and ws_node.position.is_equal_approx(expected_coop_positions[p_idx])
			and plot_node.position.is_equal_approx(expected_coop_positions[p_idx] + Vector3(0.0, 0.0, 0.12)),
			"Coop plot & workstation %d should sit at row-by-row left-to-right position %s" % [p_idx + 1, str(expected_coop_positions[p_idx])],
			failures,
		)

	# 4. Recruit Henrietta (id 2 — Kintsugi Artisan), buy a Relic, Reroll, and start Shift 2!
	sim.revenue_cents = 15000
	var recruit_res: Dictionary = sim.perform_floor_toy_action(&"tribute_buy_hen_plot", -1)
	_check(
		bool(recruit_res.get("accepted", false))
		and int(recruit_res.get("hired_worker_id", -1)) == 2
		and (sim.workers[2] as ChickenState).desk_index == 2,
		"Recruiting Square 3 should unlock Henrietta (Kintsugi Artisan) at Back-East slot #3 (desk_index 2)",
		failures,
	)
	var buy_relic_res: Dictionary = sim.perform_floor_toy_action(&"tribute_buy_offer", 0)
	var bought_id := StringName(buy_relic_res.get("relic_id", &""))
	_check(
		bool(buy_relic_res.get("accepted", false)) and run.relic_stacks(bought_id) == 1,
		"Buying a Draft Shop card should increment owned_relics stack count to 1",
		failures,
	)
	var reroll_res: Dictionary = sim.perform_floor_toy_action(&"tribute_reroll_shop", -1)
	_check(bool(reroll_res.get("accepted", false)), "Rerolling the Draft Shop should refresh offers", failures)

	# Test buying a Shop Executive Memo & Stamp Pack into the run!
	run.pocket_memos.clear()
	var buy_memo_res: Dictionary = sim.perform_floor_toy_action(&"tribute_buy_memo", -1)
	_check(
		bool(buy_memo_res.get("accepted", false)) and run.pocket_memos.size() == 1,
		"tribute_buy_memo should add the featured Executive Memo into pocket_memos",
		failures,
	)
	sim.revenue_cents = 15000
	var buy_stamp_res: Dictionary = sim.perform_floor_toy_action(&"tribute_buy_stamp", -1)
	_check(
		bool(buy_stamp_res.get("accepted", false)),
		"tribute_buy_stamp should stamp upgraded seals onto cards in the Claim Deck",
		failures,
	)
	var buy_policy_res: Dictionary = sim.perform_floor_toy_action(&"tribute_buy_policy", -1)
	_check(
		bool(buy_policy_res.get("accepted", false)) and int(buy_policy_res.get("new_level", 1)) >= 2,
		"tribute_buy_policy should permanently upgrade a Bureau Hand Policy level to Lv.2+",
		failures,
	)

	# Test Foil Booster Pack opening & Corporate Voucher redemption!
	sim.revenue_cents = 15000
	run.shop_pack_offer["id"] = &"celestial_policy_pack"
	run.shop_pack_offer["sold"] = false
	var pack_open_res: Dictionary = sim.perform_floor_toy_action(&"tribute_open_pack", -1)
	_check(
		bool(pack_open_res.get("accepted", false)) and run.booster_pack_open and run.booster_pack_choices.size() == 3,
		"tribute_open_pack should rip open 3 Foil Booster Pack choices",
		failures,
	)
	var pack_pick_res: Dictionary = sim.perform_floor_toy_action(&"tribute_pick_pack", 0)
	_check(
		bool(pack_pick_res.get("accepted", false)) and not run.booster_pack_open,
		"tribute_pick_pack should apply the chosen Foil Pack card and close the pack overlay",
		failures,
	)
	run.shop_voucher_offer = {
		"id": &"industrial_shredder",
		"title": "TURBO SHREDDER PERMIT",
		"short": "VOUCHER: +2 SHREDS",
		"cost_cents": 1000,
		"sold": false,
	}
	var voucher_res: Dictionary = sim.perform_floor_toy_action(&"tribute_buy_voucher", -1)
	_check(
		bool(voucher_res.get("accepted", false)) and run.owned_vouchers.has(&"industrial_shredder"),
		"tribute_buy_voucher should redeem permanent Corporate Voucher into owned_vouchers",
		failures,
	)

	# Test 1-of-3 Randomized HR Candidate Dossier Draft!
	sim.revenue_cents = 15000
	var hr_open_res: Dictionary = sim.perform_floor_toy_action(&"tribute_open_hr_draft", -1)
	_check(
		bool(hr_open_res.get("accepted", false))
		and run.hr_draft_open
		and run.recruit_candidates.size() >= 1,
		"tribute_open_hr_draft should roll up to 3 HR specialist candidate resumes",
		failures,
	)
	var hr_pick_res: Dictionary = sim.perform_floor_toy_action(&"tribute_pick_hr_candidate", 0)
	var hr_hired_id := int(hr_pick_res.get("hired_worker_id", -1))
	_check(
		bool(hr_pick_res.get("accepted", false))
		and not run.hr_draft_open
		and hr_hired_id >= 0
		and run.worker_traits.has(hr_hired_id),
		"tribute_pick_hr_candidate should hire the chosen specialist and bind their bonus trait",
		failures,
	)

	sim.perform_floor_toy_action(&"tribute_next_shift", -1)
	_check(
		run.phase == TributeRunStateScript.Phase.PLANNING
		and run.shift_number == 2
		and run.quota_target_pts == 900
		and run.bells_left >= 5
		and run.current_hand.size() == 8
		and run.selected_card_uids.is_empty(),
		"Starting Shift 2 should enter 900 PTS Quota with an 8-card Claim Hand and 0 auto-selected cards",
		failures,
	)

	# Test toggling Claim Cards & Shredding Claims!
	var toggle_res_0: Dictionary = sim.perform_floor_toy_action(&"tribute_toggle_card", 0)
	var toggle_res_1: Dictionary = sim.perform_floor_toy_action(&"tribute_toggle_card", 1)
	_check(
		bool(toggle_res_0.get("accepted", false))
		and bool(toggle_res_1.get("accepted", false))
		and run.selected_card_uids.size() == 2,
		"Clicking 2 Claim Cards should arm them in click-order inside selected_card_uids",
		failures,
	)
	var shred_res: Dictionary = sim.perform_floor_toy_action(&"tribute_shred_claims", -1)
	_check(
		bool(shred_res.get("accepted", false))
		and run.shreds_left == run.shreds_max - 1
		and run.current_hand.size() == 8,
		"tribute_shred_claims should discard selected cards and refill the 8-card Claim Hand",
		failures,
	)

	# Test Left-to-Right Relic Reordering + Blueprint Clipboard copying right neighbor!
	run.owned_relics[&"blueprint_clipboard"] = 1
	run.owned_relics[&"cluck_fever_disco"] = 1
	run.fever_active = true
	run.relic_order = [&"cluck_fever_disco", &"blueprint_clipboard"]
	var bp_idx := TributeRunDefsScript.RELIC_ORDER.find(&"blueprint_clipboard")
	var mv_res: Dictionary = sim.perform_floor_toy_action(&"tribute_move_relic", -(bp_idx + 1) * 10)
	var chain_preview := run._resolve_relic_shelf_chain(sim, 100, &"dept_flush", 0, false)
	_check(
		bool(mv_res.get("accepted", false))
		and run.relic_order[0] == &"blueprint_clipboard"
		and int(chain_preview.get("extra_pts", 0)) >= 200,
		"Moving Blueprint Clipboard left of Cluck Fever Disco should copy its ×1.75 multiplier (100 -> 306 PTS)",
		failures,
	)

	# Test firing a Pocket Memo mid-shift + Permanent Deck Destruction (Burn) + 3D Floor Xerox Clone!
	var use_memo_res: Dictionary = sim.perform_floor_toy_action(&"tribute_use_memo", 0)
	_check(
		bool(use_memo_res.get("accepted", false)) and run.pocket_memos.is_empty(),
		"tribute_use_memo should consume the pocket memo and apply its tactical effect",
		failures,
	)
	var deck_before_burn := run.claim_deck.size()
	run.pocket_memos.append(&"burn_shredder")
	sim.perform_floor_toy_action(&"tribute_use_memo", 0)
	_check(
		run.claim_deck.size() == deck_before_burn - 2,
		"Industrial Burn memo should permanently destroy 2 junk cards from claim_deck",
		failures,
	)
	sim.revenue_cents = 5000
	var deck_before_xerox := run.claim_deck.size()
	var xerox_res: Dictionary = sim.perform_floor_toy_action(&"xerox_floor_copy", -1)
	_check(
		bool(xerox_res.get("accepted", false)) and run.claim_deck.size() == deck_before_xerox + 1,
		"Clicking the 3D Office Xerox Copier should permanently clone a card into claim_deck",
		failures,
	)

	# 5. Test Henrietta's Kintsugi 24k Repair when a high-stress hen cracks an egg on a Bell!
	var mabel := sim.workers[0] as ChickenState
	mabel.stress = 100.0
	var repaired_seen := false
	for _attempt in 4:
		mabel.stress = 100.0
		if run.selected_card_uids.is_empty() and not run.current_hand.is_empty():
			sim.perform_floor_toy_action(&"tribute_toggle_card", 0)
		var b_res: Dictionary = FloorToyActionsScript.ring_tribute_bell(sim, false)
		for st_val in b_res.get("steps", []):
			var st: Dictionary = st_val as Dictionary
			if bool(st.get("repaired", false)) and StringName(st.get("quality", &"")) == &"golden":
				repaired_seen = true
		FloorToyActionsScript.settle_tribute_after_bell(sim)
		if repaired_seen:
			break
	_check(
		repaired_seen and run.kintsugi_perm_pts >= 8,
		"Henrietta should repair a high-stress Cracked Egg into a 2.5x Golden Egg and add +8 perm Kintsugi PTS",
		failures,
	)

	# 5b. Test Perch Swapping & Drinking Bird Decoy + Diorama Stage presence!
	var diorama := office.find_child("OfficeDioramaStage", true, false)
	_check(diorama != null, "Office should build OfficeDioramaStage (walnut plinth, farm rim, sunbeams)", failures)
	var desk_0_before := (sim.workers[0] as ChickenState).desk_index
	var desk_1_before := (sim.workers[1] as ChickenState).desk_index
	var swap_res: Dictionary = sim.perform_floor_toy_action(&"tribute_swap_desks", 0 * 100 + 1)
	_check(
		bool(swap_res.get("accepted", false))
		and (sim.workers[0] as ChickenState).desk_index == desk_1_before
		and (sim.workers[1] as ChickenState).desk_index == desk_0_before,
		"tribute_swap_desks should swap Mabel and Pip's desk_index positions",
		failures,
	)
	sim.revenue_cents = maxi(sim.revenue_cents, 2000)
	(sim.workers[0] as ChickenState).stress = 72.0
	var mult_before_decoy := run.shift_mult
	var decoy_res: Dictionary = sim.perform_floor_toy_action(&"drinking_bird_decoy", 0)
	_check(
		bool(decoy_res.get("accepted", false))
		and (sim.workers[0] as ChickenState).stress < 40.0
		and run.shift_mult > mult_before_decoy,
		"drinking_bird_decoy should relieve stress and boost shift_mult once per shift",
		failures,
	)

	# 6. Test Boss Audit on Shift 9 -> Victory -> Endless Overtime (Shift 10+)!
	run.phase = TributeRunStateScript.Phase.PLANNING
	run.shift_number = 9
	run.quota_target_pts = TributeRunDefsScript.quota_target_for_shift(9)
	run.quota_pts = run.quota_target_pts + 500
	run.bells_left = 1
	var boss_settle := run.settle_current_shift(sim)
	_check(
		bool(boss_settle.get("victory", false)) and run.phase == TributeRunStateScript.Phase.VICTORY,
		"Beating Shift 9 Final Boss should award Golden Deed Victory",
		failures,
	)
	sim.perform_floor_toy_action(&"tribute_enter_overtime", -1)
	sim.perform_floor_toy_action(&"tribute_next_shift", -1)
	_check(
		run.endless_overtime and run.shift_number == 10 and run.quota_target_pts > 16500,
		"Entering Endless Overtime should scale into Shift 10+ exponential Quota PTS",
		failures,
	)

	# 6b. Test Phase 2 SVG Card Art, 3D Stage Props, and Starter Deck Selection (Venture Roost)!
	for r_id_val in TributeRunDefsScript.RELIC_ORDER:
		_check(
			TributeCardArtScript.relic_texture(r_id_val as StringName) != null,
			"TributeCardArt should generate non-null SVG texture for relic %s" % String(r_id_val),
			failures,
		)
	for m_id_val in TributeRunDefsScript.MEMO_ORDER:
		_check(
			TributeCardArtScript.memo_texture(m_id_val as StringName) != null,
			"TributeCardArt should generate non-null SVG texture for memo %s" % String(m_id_val),
			failures,
		)

	var stage_props := office.find_child("TributeStageProps", true, false) as Node3D
	_check(stage_props != null and stage_props.visible, "Office should mount visible TributeStageProps during Tribute runs", failures)
	run.owned_relics[&"cluck_fever_disco"] = 1
	toys.call("_refresh_tribute_ui")
	var disco_prop := stage_props.find_child("CluckFeverDiscoRig", true, false) as Node3D if stage_props != null else null
	_check(disco_prop != null and disco_prop.visible, "Drafting Cluck Fever Disco Ball should reveal 3D CluckFeverDiscoRig", failures)

	toys.toggle_main_menu()
	await process_frame
	while FloorToyActionsScript.tribute_run_state(sim).selected_deck_id != &"venture_roost":
		sim.perform_floor_toy_action(&"tribute_cycle_deck", 1)
	hud.start_quick_run_requested.emit()
	await process_frame
	var venture_run := FloorToyActionsScript.tribute_run_state(sim)
	_check(
		venture_run != null
		and venture_run.launched_deck_id == &"venture_roost"
		and int(sim.revenue_cents) == 4200
		and venture_run.bells_max == 4
		and (sim.workers[4] as ChickenState).employed
		and (sim.workers[1] as ChickenState).employed
		and not (sim.workers[0] as ChickenState).employed
		and office._worker_views.size() == 2,
		"Starting Venture Roost deck should launch with $42, 4 Bells, and exactly Agnes + Pip on the floor",
		failures,
	)

	# Test Skip-Shift Tag before Bell #1 on Shift 1!
	var skip_res: Dictionary = sim.perform_floor_toy_action(&"tribute_skip_shift", -1)
	_check(
		bool(skip_res.get("accepted", false)) and venture_run.shift_number == 2,
		"tribute_skip_shift before Bell #1 should claim the Skip Tag bonus and advance to Shift 2",
		failures,
	)

	if not failures.is_empty():
		for failure in failures:
			push_error("TRIBUTE_ROGUELIKE_TEST_FAILED: %s" % failure)
		quit(1)
		return

	print("TRIBUTE_ROGUELIKE_TEST_PASSED mode=turn_based_lively archetypes=6 relics=12 acts=3 overtime=active")
	quit(0)


func _check(condition: bool, message: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(message)
