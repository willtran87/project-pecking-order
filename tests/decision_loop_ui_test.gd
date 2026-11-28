extends SceneTree


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var failures: Array[String] = []
	var office := Office.new()
	root.add_child(office)
	await process_frame
	await process_frame

	var simulation := office.get("_simulation") as DepartmentSimulation
	var clock := office.get("_clock") as SimulationClock
	var decision_host := office.find_child("ManagementDecisionHost", true, false) as Control
	var confirm_button := office.find_child("ConfirmDecisionButton", true, false) as Button
	var stay_paused_button := office.find_child("ResolveStayPausedButton", true, false) as Button
	var decision_title := office.find_child("DecisionTitle", true, false) as Label
	var decision_body := office.find_child("DecisionBody", true, false) as Label
	var decision_order_heading := office.find_child("DecisionOrderHeading", true, false) as Label
	var decision_order_glance := office.find_child("DecisionOrderGlance", true, false) as GridContainer
	var decision_preview := office.find_child("DecisionPreview", true, false) as Label
	var directive_badge := office.get("_directive_badge") as Label
	var directive_badge_host := office.find_child("LivePolicyBadge", true, false) as HBoxContainer
	var directive_badge_icon := office.find_child("LivePolicyIcon", true, false) as FlockwatchIconBadge
	var review_scrim := office.find_child("DayReviewScrim", true, false) as ColorRect
	var next_shift_button := office.find_child("BeginNextShiftButton", true, false) as Button
	var probation_report := office.find_child("ProbationReportPanel", true, false) as PanelContainer
	var probation_continue := office.find_child("ContinueProbationButton", true, false) as Button
	var filed_credit_label := office.find_child("FiledCreditMemoLabel", true, false) as Label
	var review_results := office.find_child("FarmerReviewAccountingDetails", true, false) as Label
	var character_dialogue = office.get("_character_dialogue_ui")
	var character_dialogue_panel := office.find_child(
		"CharacterDialoguePanel", true, false
	) as PanelContainer
	var character_dialogue_dismiss := office.find_child(
		"CharacterDialogueDismiss", true, false
	) as Button
	var pause_toggle := office.find_child("SpeedButton_0", true, false) as Button

	_check(simulation != null, "office should expose its authoritative simulation", failures)
	_check(clock != null and clock.speed_index == 0, "morning briefing should pause the simulation clock", failures)
	_check(decision_host != null and decision_host.visible, "morning directive card should open on first presentation", failures)
	_check(
		character_dialogue != null
		and character_dialogue_panel != null
		and not character_dialogue_panel.visible,
		"character cutouts should remain respectfully suspended behind management decisions",
		failures,
	)
	_check(simulation != null and simulation.shift_phase == DepartmentSimulation.ShiftPhase.AWAITING_DIRECTIVE, "opening shift should await a directive", failures)
	_check(office.find_children("DecisionOption_*", "Button", true, false).size() == 3, "directive card should present three policy choices", failures)
	_check(
		decision_title != null
		and decision_title.text == "PICK TODAY'S FLOCK RULE"
		and decision_order_heading != null
		and decision_order_heading.text == "TODAY'S GOALS"
		and decision_order_heading.is_visible_in_tree()
		and decision_order_glance != null
		and decision_order_glance.is_visible_in_tree()
		and decision_order_glance.columns == 3,
		"the opening policy should lead with one short action and one row of three scored orders",
		failures,
	)
	_check(
		decision_preview != null
		and not decision_preview.is_visible_in_tree()
		and confirm_button != null
		and confirm_button.disabled
		and confirm_button.text == "SELECT A RULE ABOVE",
		"unselected opening policy should omit the duplicate lower prompt and point to the real choices",
		failures,
	)
	var opening_accessibility := String(office.call(
		"_web_accessibility_summary",
		simulation.snapshot(),
	))
	_check(
		"PICK TODAY'S FLOCK RULE" in opening_accessibility
		and "Opening clutch, Gather at least 18 eggs., worth 3 score" in opening_accessibility
		and "HARVEST helps 1 and risks 2 orders" in opening_accessibility,
		"assistive narration should retain the full order terms and policy tradeoffs hidden from the glance view",
		failures,
	)
	var decision_diagnostic := office.call("_pending_decision_diagnostic_state") as Dictionary
	var diagnostic_options := decision_diagnostic.get("options", []) as Array
	_check(
		bool(decision_diagnostic.get("visible", false))
		and String(decision_diagnostic.get("id", "")) == "morning_directive"
		and String(decision_diagnostic.get("title", "")) == "CHOOSE TODAY'S MANAGEMENT POLICY"
		and diagnostic_options.size() == 3,
		"player diagnostics should expose the visible decision identity and three bounded choices",
		failures,
	)
	if diagnostic_options.size() >= 3:
		var harvest_effects := (diagnostic_options[0] as Dictionary).get("effect_chips", []) as Array
		var assurance_effects := (diagnostic_options[1] as Dictionary).get("effect_chips", []) as Array
		var care_effects := (diagnostic_options[2] as Dictionary).get("effect_chips", []) as Array
		var harvest_fit := (diagnostic_options[0] as Dictionary).get("order_fit", {}) as Dictionary
		var assurance_fit := (diagnostic_options[1] as Dictionary).get("order_fit", {}) as Dictionary
		var care_fit := (diagnostic_options[2] as Dictionary).get("order_fit", {}) as Dictionary
		_check(
			String((diagnostic_options[0] as Dictionary).get("id", "")) == "record_harvest"
			and int((diagnostic_options[0] as Dictionary).get("index", 0)) == 1
			and bool((diagnostic_options[0] as Dictionary).get("available", false))
			and String((diagnostic_options[2] as Dictionary).get("id", "")) == "sustainable_flock",
			"decision diagnostics should preserve visible ordering, stable IDs, and availability",
			failures,
		)
		_check(
			harvest_effects.size() == 3
			and String((harvest_effects[0] as Dictionary).get("copy", "")) == "PACE +10%"
			and String((harvest_effects[1] as Dictionary).get("copy", "")) == "STRAIN +20%"
			and String((harvest_effects[2] as Dictionary).get("copy", "")) == "RISK +4%"
			and assurance_effects.size() == 3
			and String((assurance_effects[0] as Dictionary).get("copy", "")) == "PACE -7%"
			and String((assurance_effects[1] as Dictionary).get("copy", "")) == "RISK -5%"
			and String((assurance_effects[2] as Dictionary).get("copy", "")) == "RULES +3"
			and care_effects.size() == 3
			and String((care_effects[2] as Dictionary).get("copy", "")) == "FEED +$6",
			"directive authority should expose three compact, exact effect chips for every policy",
			failures,
		)
		_check(
			int(harvest_fit.get("support_count", -1)) == 1
			and int(harvest_fit.get("risk_count", -1)) == 2
			and (harvest_fit.get("supports", []) as Array) == ["OPENING CLUTCH"]
			and (harvest_fit.get("risks", []) as Array) == ["SOUND START", "SETTLED FLOCK"]
			and int(assurance_fit.get("support_count", -1)) == 1
			and int(assurance_fit.get("risk_count", -1)) == 1
			and int(care_fit.get("support_count", -1)) == 1
			and int(care_fit.get("risk_count", -1)) == 1,
			"Day 1 policy diagnostics should map real directive modifiers onto the exact three opening orders",
			failures,
		)

	var harvest_button := office.find_child("DecisionOption_record_harvest", true, false) as Button
	var assurance_button := office.find_child("DecisionOption_shell_assurance", true, false) as Button
	var care_button := office.find_child("DecisionOption_sustainable_flock", true, false) as Button
	var harvest_chip_row := office.find_child("DecisionEffectChips_record_harvest", true, false) as HBoxContainer
	_check(
		harvest_button != null
		and not harvest_button.disabled
		and "1  HARVEST" in harvest_button.text
		and "INITIATIVE" not in harvest_button.text
		and "HELPS 1  ·  RISKS 2" in harvest_button.text
		and harvest_chip_row != null
		and harvest_chip_row.get_child_count() == 3,
		"record harvest should expose a readable short label and intuitive Day 1 tradeoff before selection",
		failures,
	)
	_check(
		harvest_button.modulate == Color.WHITE
		and assurance_button != null
		and assurance_button.modulate == Color.WHITE
		and care_button != null
		and care_button.modulate == Color.WHITE,
		"unselected policy cards should begin as equally weighted choices",
		failures,
	)
	_press(harvest_button)
	_check(confirm_button != null and not confirm_button.disabled, "selecting a directive should enable authorization", failures)
	_check(
		decision_title != null
		and not decision_title.is_visible_in_tree()
		and decision_title.text == "PICK TODAY'S FLOCK RULE"
		and decision_body != null
		and not decision_body.is_visible_in_tree(),
		"selecting a rule should collapse all completed instructional copy",
		failures,
	)
	_check(
		confirm_button != null and confirm_button.text == "START SHIFT  ·  HARVEST",
		"the opening confirmation should state the immediate action without another briefing phrase",
		failures,
	)
	_check(
		decision_preview != null
		and decision_preview.text == "SELECTED  ·  HARVEST  ·  BEST FOR MORE EGGS + FEWER WAITING FILES"
		and "TODAY'S ORDER FIT" in String(decision_preview.get_meta("accessible_text", ""))
		and "SUPPORTS: OPENING CLUTCH" in String(decision_preview.get_meta("accessible_text", ""))
		and "RISKS: SOUND START, SETTLED FLOCK" in String(decision_preview.get_meta("accessible_text", "")),
		"selected policy should show one plain result while retaining exact fit for assistive output",
		failures,
	)
	var selected_policy_action := office.call(
		"_next_action_diagnostic_state",
	) as Dictionary
	var selected_policy_announcement := office.call(
		"_web_accessibility_announcement",
		simulation.snapshot(),
	) as Dictionary
	var selected_policy_summary := String(office.call(
		"_web_accessibility_summary",
		simulation.snapshot(),
	))
	_check(
		String(selected_policy_action.get("copy", ""))
		== confirm_button.text
		and String(selected_policy_action.get("visible_label", ""))
		== confirm_button.text
		and String(selected_policy_action.get("stage", "")) == "confirm"
		and ("Press Enter to %s" % confirm_button.text.replace("  ", " "))
		in selected_policy_summary
		and "choose a response" not in selected_policy_summary.to_lower()
		and ("Press Enter to %s" % confirm_button.text.replace("  ", " "))
		in String(selected_policy_announcement.get("text", "")),
		"selected policy guidance, inspection summary, and live narration should advance to the exact visible start action (action=%s summary=%s announcement=%s)"
		% [
			JSON.stringify(selected_policy_action),
			selected_policy_summary,
			JSON.stringify(selected_policy_announcement),
		],
		failures,
	)
	_check(
		decision_order_heading != null
		and decision_order_heading.text == "TODAY'S GOALS  ·  + HELPS  ·  ! RISKS"
		and (office.find_child("DecisionOrderValue_0", true, false) as Label).text == "+  18+ EGGS"
		and (office.find_child("DecisionOrderValue_1", true, false) as Label).text == "!  CRACKS <=20%"
		and (office.find_child("DecisionOrderValue_2", true, false) as Label).text == "!  WELFARE 48+",
		"selected policy should explain each affected goal without relying on color alone",
		failures,
	)
	_check(
		harvest_button.text.begins_with("> 1  HARVEST")
		and harvest_button.modulate == Color.WHITE
		and StringName(harvest_button.get_meta("selection_visual_role", &"")) == &"selected"
		and is_equal_approx(assurance_button.modulate.a, 0.64)
		and is_equal_approx(care_button.modulate.a, 0.64)
		and StringName(assurance_button.get_meta("selection_visual_role", &"")) == &"alternative",
		"a selected opening rule should gain a shape marker while the two alternatives recede",
		failures,
	)
	_press(assurance_button)
	_check(
		assurance_button.text.begins_with("> 2  ASSURANCE")
		and assurance_button.modulate == Color.WHITE
		and is_equal_approx(harvest_button.modulate.a, 0.64)
		and harvest_button.text.begins_with("1  HARVEST"),
		"changing the policy choice should transfer the visual hierarchy without stale selection marks",
		failures,
	)
	_press(harvest_button)
	decision_diagnostic = office.call("_pending_decision_diagnostic_state") as Dictionary
	_check(
		String(decision_diagnostic.get("selected_option_id", "")) == "record_harvest"
		and bool(decision_diagnostic.get("confirm_enabled", false)),
		"decision diagnostics should publish the selected response and enabled authorization",
		failures,
	)
	_press(confirm_button)
	await process_frame

	_check(not decision_host.visible, "authorized directive should close the management card", failures)
	var character_dialogue_state := (
		character_dialogue.diagnostic_state() as Dictionary
		if character_dialogue != null else
		{}
	)
	_check(
		bool(character_dialogue_state.get("visible", false))
		and String(character_dialogue_state.get("speaker_name", "")) == "Mabel"
		and "speed is a value" in String(character_dialogue_state.get("text", "")),
		"a real directive result should surface one short Mabel aside after the modal closes",
		failures,
	)
	decision_diagnostic = office.call("_pending_decision_diagnostic_state") as Dictionary
	_check(not bool(decision_diagnostic.get("visible", true)), "closed decisions should not leak stale choice text", failures)
	_check(clock.speed_index == 0, "the directive result aside should pause the running shift while it is visible", failures)
	_press(character_dialogue_dismiss)
	await process_frame
	_check(clock.speed_index == 1, "authorized morning directive should begin the shift at 1x", failures)
	_check(simulation.shift_phase == DepartmentSimulation.ShiftPhase.RUNNING, "directive authorization should enter the running phase", failures)
	_check(directive_badge != null and "HARVEST" in directive_badge.text, "top HUD should identify the active policy", failures)
	_check(
		 directive_badge != null
		and "SUPPORTS: OPENING CLUTCH" in directive_badge.tooltip_text
		and "RISKS: SOUND START, SETTLED FLOCK" in directive_badge.tooltip_text,
		"active policy tooltip should retain its Day 1 order fit after authorization",
		failures,
	)
	# The live policy mark is an inspection detail: the floor carries the loop
	# and detailed counters appear while the player inspects (hold-to-explain).
	Input.action_press(&"explain_mode")
	office.call("_begin_explain_mode")
	var scaled_preferences := (office.get("_player_preferences") as Dictionary).duplicate(true)
	scaled_preferences["ui_scale"] = 1.5
	office.set("_player_preferences", scaled_preferences)
	office.call("_apply_management_ui_preferences")
	office.call("_refresh_gameplay_pulse", simulation.snapshot())
	await process_frame
	await process_frame
	_check(
		directive_badge != null and directive_badge.text == "HARVEST"
		and directive_badge_host != null
		and bool(directive_badge_host.get_meta("compact_policy_mark", false))
		and directive_badge_icon != null and directive_badge_icon.is_visible_in_tree()
		and directive_badge_icon.icon_kind() == &"egg"
		and String(directive_badge.get_meta("semantic_icon", "")) == "egg"
		and directive_badge.get_theme_color("font_color") == Color("e99479")
		and directive_badge.is_visible_in_tree()
		and directive_badge.size.x >= 90.0
		and "RECORD HARVEST INITIATIVE" in String(directive_badge.get_meta("accessible_text", ""))
		and "SUPPORTS: OPENING CLUTCH" in String(directive_badge.get_meta("accessible_text", "")),
		"150-percent HUD should pair the complete short policy name with its semantic mark and exact assistive terms [text=%s compact=%s icon=%s visible=%s color=%s width=%.1f a11y=%s]" % [
			directive_badge.text, directive_badge_host.get_meta("compact_policy_mark", false),
			directive_badge_icon.icon_kind() if directive_badge_icon != null else &"", directive_badge_icon.is_visible_in_tree() if directive_badge_icon != null else false,
			directive_badge.get_theme_color("font_color").to_html(), directive_badge.size.x, directive_badge.get_meta("accessible_text", ""),
		],
		failures,
	)
	scaled_preferences["ui_scale"] = 1.0
	office.set("_player_preferences", scaled_preferences)
	office.call("_apply_management_ui_preferences")
	office.call("_refresh_gameplay_pulse", simulation.snapshot())
	await process_frame
	await process_frame
	_check(
		directive_badge.text == "HARVEST"
		and directive_badge_host != null
		and bool(directive_badge_host.get_meta("icon_led_policy_mark", false))
		and directive_badge_icon != null
		and directive_badge_icon.is_visible_in_tree()
		and directive_badge_icon.icon_kind() == &"egg"
		and "POLICY  ·  HARVEST" == String(directive_badge.get_meta("full_text", "")),
		"returning to 100 percent should preserve the icon-led policy and its complete semantic copy [icon_vis=%s strip=%s compact=%s text=%s icon_led=%s full=%s]" % [
			directive_badge_icon.is_visible_in_tree(), (office.get("_explain_strip") as Control).visible, office.get("_compact_physical_hud"), directive_badge.text, directive_badge_host.get_meta("icon_led_policy_mark", false), directive_badge.get_meta("full_text", ""),
		],
		failures,
	)
	Input.action_release(&"explain_mode")
	office.call("_end_explain_mode")
	await process_frame

	# The first scheduled incident should stop the clock and replace normal controls
	# with a response card. Resolve it without resuming to verify deliberate pause.
	simulation.minute_of_day = DepartmentSimulation.INCIDENT_MINUTES[0] - DepartmentSimulation.MINUTES_PER_TICK
	simulation.advance_tick()
	await process_frame
	_check(decision_host.visible, "first scheduled incident should open a management card", failures)
	_check(clock.speed_index == 0, "incident card should auto-pause the clock", failures)
	_check(simulation.shift_phase == DepartmentSimulation.ShiftPhase.AWAITING_INCIDENT, "incident should block the running phase until resolved", failures)
	_check(stay_paused_button != null and stay_paused_button.visible, "incident card should offer a stay-paused resolution", failures)
	var incident_pause_context := office.call("_pause_context_state") as Dictionary
	_check(
		pause_toggle != null
		and pause_toggle.text == "PAUSED"
		and pause_toggle.disabled
		and StringName(pause_toggle.get_meta("clock_action", &"")) == &"blocked"
		and StringName(pause_toggle.get_meta("pause_owner_id", &"")) == &"incident"
		and "Next action: INCIDENT: CHOOSE A RESPONSE" in pause_toggle.tooltip_text
		and String(incident_pause_context.get("owner_id", "")) == "incident"
		and String(incident_pause_context.get("next_action", "")) == "INCIDENT: CHOOSE A RESPONSE"
		and not bool(incident_pause_context.get("speed_button_actionable", true)),
		"incident auto-pause should replace the misleading Resume control with its owner and exact response action",
		failures,
	)

	var spreadsheet_button := office.find_child("DecisionOption_spreadsheet", true, false) as Button
	var patch_button := office.find_child("DecisionOption_patch", true, false) as Button
	_check(
		patch_button != null
		and "EMERGENCY PATCH" in patch_button.text
		and "$18 COST  /  SAFETY +  /  ORDER +" in patch_button.text
		and "AUTHORIZE" not in patch_button.text,
		"paid incident response should lead with a short action, live cost, and directional stakes",
		failures,
	)
	_check(
		spreadsheet_button != null
		and not spreadsheet_button.disabled
		and "SHADOW SHEET" in spreadsheet_button.text
		and "FREE  /  SPEED +  /  SAFETY -" in spreadsheet_button.text
		and "unofficial" not in spreadsheet_button.text.to_lower(),
		"free incident response should communicate its speed-for-safety tradeoff without clipped prose",
		failures,
	)
	_check(
		patch_button.modulate == Color.WHITE
		and spreadsheet_button.modulate == Color.WHITE
		and not patch_button.text.begins_with(">")
		and not spreadsheet_button.text.begins_with(">"),
		"focused incident options should begin as equal candidates without implying a filed selection",
		failures,
	)
	var incident_accessibility := String(office.call(
		"_web_accessibility_summary",
		simulation.snapshot(),
	))
	_check(
		"AUTHORIZE EMERGENCY PATCH" in incident_accessibility
		and "Cost $18" in incident_accessibility
		and "USE THE UNOFFICIAL SPREADSHEET" in incident_accessibility
		and "+6.0% crack risk" in incident_accessibility,
		"assistive narration should retain both full incident actions and exact consequences",
		failures,
	)
	_press(spreadsheet_button)
	_check(
		spreadsheet_button.text.begins_with("> 2  //  SHADOW SHEET")
		and spreadsheet_button.modulate == Color.WHITE
		and StringName(spreadsheet_button.get_meta("selection_visual_role", &"")) == &"selected"
		and is_equal_approx(patch_button.modulate.a, 0.72)
		and StringName(patch_button.get_meta("selection_visual_role", &"")) == &"alternative",
		"an incident selection should gain a non-color commitment marker while another available response recedes",
		failures,
	)
	_press(patch_button)
	_check(
		patch_button.text.begins_with("> 1  //  EMERGENCY PATCH")
		and patch_button.modulate == Color.WHITE
		and is_equal_approx(spreadsheet_button.modulate.a, 0.72)
		and spreadsheet_button.text.begins_with("2  //  SHADOW SHEET"),
		"changing an incident response should transfer the commitment hierarchy without stale markers",
		failures,
	)
	_press(spreadsheet_button)
	_check(
		decision_preview != null
		and "Keep the Fund; trade safety and obedience for speed." not in decision_preview.text
		and "No cost" in decision_preview.text
		and "+5% speed" in decision_preview.text
		and "+6.0% crack risk" in decision_preview.text
		and "-6.0 obedience" in decision_preview.text
		and "NEXT CLAIM" in decision_preview.text
		and "Keep the Fund; trade safety and obedience for speed." in String(
			decision_preview.get_meta("accessible_text", "")
		),
		"selected incidents should show exact effects without repeated prose while assistive output retains it [text=%s a11y=%s]" % [decision_preview.text, decision_preview.get_meta("accessible_text", "")],
		failures,
	)
	var selected_incident_action := office.call(
		"_next_action_diagnostic_state",
	) as Dictionary
	var selected_incident_announcement := office.call(
		"_web_accessibility_announcement",
		simulation.snapshot(),
	) as Dictionary
	var selected_incident_summary := String(office.call(
		"_web_accessibility_summary",
		simulation.snapshot(),
	))
	_check(
		String(selected_incident_action.get("copy", ""))
		== confirm_button.text
		and String(selected_incident_action.get("visible_label", ""))
		== confirm_button.text
		and String(selected_incident_action.get("stage", "")) == "confirm"
		and ("Press Enter to %s" % confirm_button.text.replace("  ", " "))
		in selected_incident_summary
		and "choose a response" not in selected_incident_summary.to_lower()
		and ("Press Enter to %s" % confirm_button.text.replace("  ", " "))
		in String(selected_incident_announcement.get("text", "")),
		"selected incident guidance, inspection summary, and live narration should advance to the exact visible resolution action",
		failures,
	)
	_check(not stay_paused_button.disabled, "selecting an incident response should enable stay-paused resolution", failures)
	_press(stay_paused_button)
	await process_frame
	_check(not decision_host.visible, "resolved incident should close its card", failures)
	_check(clock.speed_index == 0, "resolve-and-stay-paused should preserve a stopped clock", failures)
	_check(simulation.shift_phase == DepartmentSimulation.ShiftPhase.RUNNING, "resolved incident should return simulation authority to the running phase", failures)
	if character_dialogue_panel != null and character_dialogue_panel.visible:
		_press(character_dialogue_dismiss)
		await process_frame
	var settled_pause_context := office.call("_pause_context_state") as Dictionary
	_check(
		pause_toggle.text == "RESUME"
		and not pause_toggle.disabled
		and StringName(pause_toggle.get_meta("clock_action", &"")) == &"resume"
		and String(settled_pause_context.get("owner_id", "")) == "player"
		and bool(settled_pause_context.get("speed_button_actionable", false)),
		"choosing resolve-and-stay-paused should return pause ownership and Resume to the player",
		failures,
	)

	# Resume at 3x, then prove the second incident remembers and restores that speed.
	clock.set_speed(2)
	simulation.minute_of_day = DepartmentSimulation.INCIDENT_MINUTES[1] - DepartmentSimulation.MINUTES_PER_TICK
	simulation.advance_tick()
	await process_frame
	_check(decision_host.visible and clock.speed_index == 0, "second incident should auto-pause a running 3x shift", failures)
	var deny_breaks_button := office.find_child("DecisionOption_deny_breaks", true, false) as Button
	_check(deny_breaks_button != null and not deny_breaks_button.disabled, "free wellness response should be selectable", failures)
	_press(deny_breaks_button)
	_press(confirm_button)
	await process_frame
	_check(not decision_host.visible, "resolve-and-resume should close the incident card", failures)
	_check(clock.speed_index == 0, "the incident result aside should pause before restoring the running speed", failures)
	if character_dialogue_panel != null and character_dialogue_panel.visible:
		_press(character_dialogue_dismiss)
		await process_frame
	_check(clock.speed_index == 2, "resolve-and-resume should restore the pre-incident 3x speed", failures)
	_check(simulation.incidents_resolved_today == 2, "both incident choices should be recorded for the farmer review", failures)
	var incident_responses := simulation.incident_responses_for_day(1)
	_check(
		incident_responses.size() == 2
		and String((incident_responses[0] as Dictionary).get("summary", "")) == "LEDGER MOLT / USE THE UNOFFICIAL SPREADSHEET"
		and String((incident_responses[1] as Dictionary).get("summary", "")) == "WELLNESS REQUEST / DENY THE ATTITUDE VARIANCE",
		"the live shift should retain the two actual incident responses, not only a count",
		failures,
	)

	# Completing the day first reveals the detailed farmer accounting, then the
	# cumulative probation report, before routing into a fresh daily directive.
	simulation.minute_of_day = DepartmentSimulation.SHIFT_END_MINUTE - DepartmentSimulation.MINUTES_PER_TICK
	simulation.advance_tick()
	await process_frame
	_check(review_scrim != null and review_scrim.visible, "shift completion should show the full-screen farmer review", failures)
	_check(clock.speed_index == 0, "farmer review should pause the next shift", failures)
	_check(simulation.shift_phase == DepartmentSimulation.ShiftPhase.REVIEW, "completed day should remain in review until planning continues", failures)
	_check(
		review_results != null
		and "Incident files: LEDGER MOLT / USE THE UNOFFICIAL SPREADSHEET; WELLNESS REQUEST / DENY THE ATTITUDE VARIANCE" in review_results.text,
		"farmer accounting should name every actual standard incident response",
		failures,
	)
	_check(
		next_shift_button != null
		and next_shift_button.text in ["CONTINUE  >", "REVIEW CREDIT  >"]
		and "allocate closing credit" in next_shift_button.tooltip_text.to_lower(),
		"review should keep one stable closing-file action while clearly naming credit allocation as the next step [text=%s tooltip=%s]" % [next_shift_button.text, next_shift_button.tooltip_text],
		failures,
	)

	_press(next_shift_button)
	await process_frame
	_check(not review_scrim.visible, "opening the credit memo should close the farmer review", failures)
	_check(decision_host.visible, "closing review should open the required Pecking Order credit memo", failures)
	_check(not probation_report.visible, "probation report must wait until credit is attributed", failures)
	_check(stay_paused_button != null and not stay_paused_button.visible, "credit memo should hide the in-shift stay-paused action", failures)
	_check(confirm_button != null and confirm_button.text == "FILE CREDIT MEMO", "credit memo should use a dedicated filing action", failures)
	_check(clock.speed_index == 0 and simulation.shift_phase == DepartmentSimulation.ShiftPhase.REVIEW, "credit allocation must keep the review clock locked", failures)
	var reward_button := office.find_child("DecisionOption_reward_top_layer", true, false) as Button
	_check(reward_button != null and not reward_button.disabled, "individual merit should be a valid closing attribution", failures)
	_press(reward_button)
	var selected_credit_action := office.call(
		"_next_action_diagnostic_state",
	) as Dictionary
	_check(
		String(selected_credit_action.get("copy", "")) == "FILE CREDIT MEMO"
		and String(selected_credit_action.get("visible_label", ""))
		== confirm_button.text
		and String(selected_credit_action.get("stage", "")) == "confirm",
		"selected closing credit should advance to the exact visible filing action",
		failures,
	)
	_press(confirm_button)
	await process_frame
	_check(not decision_host.visible, "filed credit memo should close its dossier", failures)
	_check(probation_report != null and probation_report.visible, "filed credit should advance to the cumulative probation report", failures)
	_check(
		filed_credit_label != null and filed_credit_label.text == "CREDIT GOES TO"
		and "REWARD TOP LAYER" in filed_credit_label.tooltip_text
		and bool(filed_credit_label.get_meta("outcome_first_credit_heading", false)),
		"probation report should show a plain credit heading and retain the exact filed attribution on demand",
		failures,
	)
	_check(simulation.shift_phase == DepartmentSimulation.ShiftPhase.REVIEW and clock.speed_index == 0, "probation report should keep the completed shift locked", failures)
	_press(probation_continue)
	await process_frame
	_check(not probation_report.visible, "filing the probation report should return to the office", failures)
	_check(decision_host.visible, "planning the next shift should open a fresh directive card", failures)
	_check(clock.speed_index == 0, "next morning directive should remain paused for a choice", failures)
	_check(simulation.shift_phase == DepartmentSimulation.ShiftPhase.AWAITING_DIRECTIVE, "next shift should await a new daily policy", failures)
	decision_diagnostic = office.call("_pending_decision_diagnostic_state") as Dictionary
	diagnostic_options = decision_diagnostic.get("options", []) as Array
	if diagnostic_options.size() >= 3:
		var day_two_harvest_fit := (diagnostic_options[0] as Dictionary).get("order_fit", {}) as Dictionary
		var day_two_care_fit := (diagnostic_options[2] as Dictionary).get("order_fit", {}) as Dictionary
		_check(
			int(day_two_harvest_fit.get("support_count", -1)) == 2
			and int(day_two_harvest_fit.get("risk_count", -1)) == 0
			and (day_two_harvest_fit.get("supports", []) as Array) == ["MEET THE CLUTCH", "TRIM THE TRAYS"]
			and int(day_two_care_fit.get("support_count", -1)) == 0
			and int(day_two_care_fit.get("risk_count", -1)) == 2,
			"policy fit should recompute from Day 2 orders instead of carrying stale opening guidance",
			failures,
		)

	office.free()
	await process_frame

	if not failures.is_empty():
		for failure in failures:
			push_error("DECISION_LOOP_UI_TEST_FAILED: %s" % failure)
		quit(1)
		return
	print("DECISION_LOOP_UI_TEST_PASSED directive=harvest incidents=2 review=credit+probation+briefing")
	quit(0)


func _press(button: Button) -> void:
	if button != null and not button.disabled:
		button.pressed.emit()


func _check(condition: bool, message: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(message)
