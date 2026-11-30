class_name OfficeFloorToys
extends Control

## Unified Continuous Incremental Coop HUD, Hub & Floor Toys Coordinator:
## - Consolidates top HUD into one clean single-row bar ($ Cash, +$/s, Eggs, Speed, Coop Hub [V], Settings)
## - Merges Flockwatch + Coop Upgrades into one cohesive 3-tab COOP HUB (UPGRADES · FLOCK · STATS)
## - Boots directly onto the running floor (no Mabel intro, no rigid shift/incident stops)
## - Keeps manual Pause (Space / Pause button) & 1x/3x/10x speed 100% under player control
## - Supports single-click hen peck boosts, Auto-Sweeper + cursor-sweep eggs, 2-slot desk inboxes & Fox raids

const Palette := preload("res://core/settings/semantic_color_palette.gd")
const SurfaceFinish := preload("res://features/office/office_surface_finish.gd")
const FloorToyActionsScript := preload("res://core/simulation/floor_toy_actions.gd")
static var _coop_plot_kit_scene: PackedScene

const COFFEE_URN_WORLD := Vector3(-10.85, 1.35, -2.35)
const BREAK_COUCH_WORLD := Vector3(-9.80, 0.35, 0.0)
const EGG_BASKET_WORLD := Vector3(9.40, 0.92, -6.85)
const INTAKE_STACK_WORLD := Vector3(9.50, 1.35, 5.25)
const COPIER_WORLD := Vector3(10.25, 1.15, 0.0)
const FOX_ENTRY_WORLD := Vector3(-10.40, 0.0, 4.95)
const FOX_RAID_ROUTE: Array[Vector3] = [
	Vector3(-4.20, 0.0, 4.35),
	Vector3(2.80, 0.0, 3.85),
	Vector3(7.60, 0.0, 0.40),
	Vector3(8.65, 0.0, -5.40),
]
const HUB_TABS: Array[StringName] = [&"upgrades", &"flock", &"stats"]

var office: Node
var _continuous_active := false
var _desk_specialty_cache: Dictionary = {}
var _desk_inbox_meshes: Dictionary = {}
var _hen_plots_root: Node3D
var _hen_plot_squares: Array[Dictionary] = []
var _worker_tell_labels: Dictionary = {}
var _seated_worker_ids: Dictionary = {}

var _intake_stack_root: Node3D
var _intake_stack_layers: Array[MeshInstance3D] = []
var _intake_stack_materials: Array[StandardMaterial3D] = []
var _intake_overdue_ring: MeshInstance3D
var _intake_overdue_count := 0
var _intake_pred_overdue_count := 0
var _queue_total_cached := 0
var _eggs_total_cached := 0
var _current_day_cached := 1
var _elapsed := 0.0

var _top_rate_panel: PanelContainer
var _rate_readout: Label
var _top_hub_button: Button
var _last_cash_cents := -1
var _income_samples: Array[Dictionary] = []
var _smoothed_cents_per_sec := 0.0
var _affordable_upgrades_cached := 0

var _upgrade_dock: PanelContainer
var _hub_open := true
var _active_tab: StringName = &"upgrades"
var _tab_buttons: Dictionary = {}
var _upgrades_page: VBoxContainer
var _flock_page: VBoxContainer
var _flock_list_vbox: VBoxContainer
var _flock_header_label: Label
var _feed_party_btn: Button
var _flock_rows: Dictionary = {}
var _stats_page: VBoxContainer
var _stats_ledger_label: Label
var _stats_mult_label: Label
var _stats_restart_btn: Button
var _stats_restart_armed_until_msec := 0
var _upgrade_rows: Dictionary = {}

var _hover_pill: PanelContainer
var _hover_pill_label: Label
var _drag_ghost: PanelContainer
var _drag_ghost_label: Label

var _collectible_eggs: Array[Dictionary] = []
var _coffee_dragging := false
var _coffee_press_active := false
var _coffee_press_origin := Vector2.ZERO
var _couch_drag_worker_id := -1
var _couch_dragging := false
var _couch_press_origin := Vector2.ZERO

var _click_press_active := false
var _click_press_origin := Vector2.ZERO
var _rooster_boost_visit_counter := 0

var _copier_jam_root: Node3D
var _copier_smoke_puffs: Array[MeshInstance3D] = []
var _copier_jam_active := false
var _copier_jam_hits_left := 0
var _copier_jammed_this_shift := false
var _copier_shift_elapsed := 0.0

var _overdue_pressure_seconds := 0.0
var _fox_raid_cooldown := 12.0


func configure(owner_office: Node) -> void:
	office = owner_office
	name = "OfficeFloorToys"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_coop_hub()
	_build_hover_pill()
	_build_drag_ghost()
	_build_dynamic_intake_stack()
	_build_hen_plot_squares()
	_build_desk_inbox_props()
	_build_copier_jam_prop()
	if office != null and office._simulation != null:
		office._simulation.snapshot_changed.connect(_on_snapshot_changed)
		office._simulation.egg_laid.connect(_on_egg_produced)
		_on_snapshot_changed(office._simulation.snapshot())
	if office != null and office._predator_encounter != null:
		office._predator_encounter.raid_shooed.connect(_on_fox_raid_shooed)
		office._predator_encounter.raid_succeeded.connect(_on_fox_raid_succeeded)


func boot_continuous_economy() -> void:
	if office == null or office._simulation == null:
		return
	_continuous_active = true
	_desk_specialty_cache.clear()
	office._reset_first_clutch(false)
	office._set_campaign_modal_open(false)
	office._set_flockwatch_open(false)
	if office._campaign_ui != null:
		office._campaign_ui.visible = false
	if office._decision_host != null:
		office._decision_host.visible = false
	if office._day_review_scrim != null:
		office._day_review_scrim.visible = false
	if office._flockwatch_toggle != null:
		office._flockwatch_toggle.visible = false
	if office._next_moment_button != null:
		office._next_moment_button.visible = false
	if office._camera_controller != null:
		office._camera_controller.click_zoom_enabled = false
		office._camera_controller.show_overview()
	if office._character_dialogue_ui != null:
		office._character_dialogue_ui.ambient_only = true
		office._character_dialogue_ui.ambient_bottom_left = true
		office._character_dialogue_ui.call("_apply_responsive_layout")
	if int(office._simulation.day) == 1 and int(office._simulation.eggs_total) == 0 and not office._simulation.continuous_economy_mode:
		_purge_worker_views_from(1)
	office._simulation.enable_continuous_economy()
	if office._character_dialogue_previous_snapshot is Dictionary:
		(office._character_dialogue_previous_snapshot as Dictionary).clear()
	if office._character_dialogue_ui != null:
		office._character_dialogue_ui.clear_session()
	_hide_legacy_asymmetric_zones()
	if _hen_plots_root != null:
		_hen_plots_root.visible = true
	if office._west_lease_partition != null:
		office._west_lease_partition.visible = false
	if office._west_second_perch_flex_furnishings != null:
		office._west_second_perch_flex_furnishings.visible = false
	office._hud_layout_key = ""
	office._apply_live_hud_presentation(true)
	office._measure_live_hud_canvas()
	_install_unified_top_bar()
	_snap_employed_hens_to_desks()
	if office._camera_controller != null:
		office._camera_controller.show_overview()
	_hub_open = true
	_upgrade_dock.visible = true
	_last_cash_cents = int(office._simulation.revenue_cents)
	if office._routing_ui != null and office._routing_ui.get("_focus_panel") != null:
		(office._routing_ui.get("_focus_panel") as Control).visible = false
	if office._clock != null:
		office._clock.set_speed(1)
	_select_hub_tab(&"upgrades")
	_update_hen_plot_squares(office._simulation.snapshot())
	_refresh_incremental_ui(office._simulation.snapshot())
	office._publish_status_copy(
		"COOP LIVE  ·  CLICK HENS TO BOOST  ·  SWEEP EGGS  ·  COOP HUB ON RIGHT [V]  ·  SPACE PAUSES",
		false,
	)


func toggle_hub() -> void:
	if not _continuous_active or _upgrade_dock == null:
		return
	_hub_open = not _hub_open
	_upgrade_dock.visible = _hub_open
	_sync_top_hub_button()
	if office != null and office._audio_feedback != null:
		office._audio_feedback.play_ui_tick()


func clear_and_restart_coop() -> void:
	if office == null or office._simulation == null:
		return
	if office._campaign_store != null and office._campaign_store.has_method("delete"):
		office._campaign_store.delete()
	for i in range(_collectible_eggs.size() - 1, -1, -1):
		var item := _collectible_eggs[i] as Dictionary
		var node := item.get("node") as Node3D
		if node != null and is_instance_valid(node):
			node.queue_free()
	_collectible_eggs.clear()
	_set_copier_jam(false)
	_copier_jammed_this_shift = false
	_copier_shift_elapsed = 0.0
	_overdue_pressure_seconds = 0.0
	_fox_raid_cooldown = 12.0
	_income_samples.clear()
	_smoothed_cents_per_sec = 0.0
	_last_cash_cents = -1
	_seated_worker_ids.clear()
	_desk_specialty_cache.clear()
	_stats_restart_armed_until_msec = 0
	if _stats_restart_btn != null:
		_stats_restart_btn.text = "CLEAR & RESTART COOP"

	# Immediately remove extra hen views (ids >= 1) so restarting to 1 hen is instant
	# instead of playing delayed walk-out animations across the reset floor.
	_purge_worker_views_from(1)

	if office._character_dialogue_ui != null:
		office._character_dialogue_ui.clear_session()
	if office._office_storytelling != null:
		office._office_storytelling.set("_displayed_clutch_day", -1)

	office._simulation.reset_continuous_economy()
	office._reset_campaign_session_visuals()
	if office._settings_ui != null and bool(office._settings_ui.is_open()):
		office._on_settings_close_requested()
	boot_continuous_economy()
	office._publish_status_copy("COOP CLEARED & RESTARTED  ·  FRESH DAY 1 ($25.00, SQUARE 1)!", false)


func _purge_worker_views_from(min_worker_id: int) -> void:
	if office == null:
		return
	for wid in office._worker_views.keys().duplicate():
		if int(wid) >= min_worker_id:
			var extra_view := office._worker_views.get(wid) as ChickenView
			office._worker_views.erase(wid)
			if office._camera_controller != null:
				office._camera_controller.unregister_worker(int(wid))
			if extra_view != null and is_instance_valid(extra_view):
				extra_view.queue_free()
			_worker_tell_labels.erase(wid)


func _hide_legacy_asymmetric_zones() -> void:
	if office == null or office._office_storytelling == null:
		return
	var zm_root := office._office_storytelling.find_child("FarmBureauZoneMarkers", true, false) as Node3D
	if zm_root == null:
		return
	for z_name in ["Zone_MainLayingFloor", "Zone_WestPerch04", "Zone_WestPerch05"]:
		var z_node := zm_root.find_child(z_name, false, false) as Node3D
		if z_node != null:
			z_node.visible = false


func _install_unified_top_bar() -> void:
	if office == null or office._hud_top_bar == null or _top_rate_panel != null:
		return
	var top_bar := office._hud_top_bar as HBoxContainer
	_top_rate_panel = PanelContainer.new()
	_top_rate_panel.name = "CoopTopEconomyPill"
	_top_rate_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_rate_panel.add_theme_stylebox_override(
		"panel",
		_build_panel_style(Color("162832"), Color("4b737c"), 0.92, 8.0, 4.0),
	)
	_rate_readout = Label.new()
	_rate_readout.text = "+$0.00/s  ·  0 EGGS  ·  ×1.00"
	_rate_readout.add_theme_font_size_override("font_size", 13)
	_rate_readout.add_theme_color_override("font_color", Color("92e4c2"))
	_top_rate_panel.add_child(_rate_readout)
	top_bar.add_child(_top_rate_panel)
	if office._fund_status_host != null and office._fund_status_host.get_parent() == top_bar:
		top_bar.move_child(_top_rate_panel, office._fund_status_host.get_index() + 1)

	_top_hub_button = Button.new()
	_top_hub_button.name = "ToggleCoopHubTopButton"
	_top_hub_button.text = "HIDE HUB  [V]"
	_top_hub_button.theme_type_variation = &"SpeedButton"
	_top_hub_button.custom_minimum_size = Vector2(128.0, 32.0)
	_top_hub_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_top_hub_button.tooltip_text = "Open or hide the unified Coop Hub (Upgrades, Flock Care, and Economy Stats)."
	_top_hub_button.pressed.connect(toggle_hub)
	top_bar.add_child(_top_hub_button)
	if office._settings_button != null and office._settings_button.get_parent() == top_bar:
		top_bar.move_child(_top_hub_button, office._settings_button.get_index())
	_sync_top_hub_button()


func _sync_top_hub_button() -> void:
	if _top_hub_button == null:
		return
	if _hub_open:
		_top_hub_button.text = "COOP HUB  [V]"
	elif _affordable_upgrades_cached > 0:
		_top_hub_button.text = "COOP HUB · %d  [V]" % _affordable_upgrades_cached
	else:
		_top_hub_button.text = "COOP HUB  [V]"


func _snap_employed_hens_to_desks() -> void:
	if office == null or office._simulation == null:
		return
	if office._west_second_perch_flex_furnishings != null:
		office._west_second_perch_flex_furnishings.visible = false
	for w_val in office._simulation.workers:
		var w := w_val as ChickenState
		if w == null or not w.employed:
			continue
		var view := office._worker_views.get(w.id) as ChickenView
		if view != null and is_instance_valid(view) and not _seated_worker_ids.has(w.id):
			_seated_worker_ids[w.id] = true
			view.stage_at_workstation_for_introduction()
		office._simulation.set_worker_at_workstation(w.id, true)


func _build_panel_style(
	bg: Color,
	border: Color,
	alpha: float = 0.96,
	pad_x: float = 10.0,
	pad_y: float = 6.0
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(bg.r, bg.g, bg.b, alpha)
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = pad_x
	style.content_margin_right = pad_x
	style.content_margin_top = pad_y
	style.content_margin_bottom = pad_y
	return style


func _build_coop_hub() -> void:
	_upgrade_dock = PanelContainer.new()
	_upgrade_dock.name = "CoopIncrementalDock"
	_upgrade_dock.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_upgrade_dock.offset_left = -362.0
	_upgrade_dock.offset_right = -16.0
	_upgrade_dock.offset_top = 58.0
	_upgrade_dock.offset_bottom = 548.0
	_upgrade_dock.z_index = 24
	_upgrade_dock.visible = false
	_upgrade_dock.add_theme_stylebox_override(
		"panel",
		_build_panel_style(Color("13222b"), Color("d2ae61"), 0.96, 12.0, 10.0),
	)
	add_child(_upgrade_dock)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	_upgrade_dock.add_child(outer)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 8)
	outer.add_child(header_row)

	var title := Label.new()
	title.text = "COOP HUB"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color("f4d37d"))
	header_row.add_child(title)

	var close_btn := Button.new()
	close_btn.name = "ToggleUpgradeDockButton"
	close_btn.text = "×  [V]"
	close_btn.custom_minimum_size = Vector2(58.0, 26.0)
	close_btn.add_theme_font_size_override("font_size", 11)
	close_btn.theme_type_variation = &"DecisionChoiceButton"
	close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_btn.pressed.connect(toggle_hub)
	header_row.add_child(close_btn)

	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 6)
	outer.add_child(tab_bar)
	var tab_labels := {
		&"upgrades": "UPGRADES",
		&"flock": "FLOCK",
		&"stats": "STATS",
	}
	for tab_id in HUB_TABS:
		var t_btn := Button.new()
		t_btn.name = "CoopHubTab_%s" % String(tab_id)
		t_btn.text = String(tab_labels[tab_id])
		t_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t_btn.custom_minimum_size = Vector2(0.0, 30.0)
		t_btn.add_theme_font_size_override("font_size", 12)
		t_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		t_btn.pressed.connect(_select_hub_tab.bind(tab_id))
		tab_bar.add_child(t_btn)
		_tab_buttons[tab_id] = t_btn

	_build_upgrades_tab(outer)
	_build_flock_tab(outer)
	_build_stats_tab(outer)


func _build_upgrades_tab(outer: VBoxContainer) -> void:
	_upgrades_page = VBoxContainer.new()
	_upgrades_page.name = "CoopHubUpgradesPage"
	_upgrades_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_upgrades_page.add_theme_constant_override("separation", 6)
	outer.add_child(_upgrades_page)

	for up_id in FloorToyActionsScript.INCREMENTAL_UPGRADE_ORDER:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _build_panel_style(Color("1a2a33"), Color("364d57"), 0.94, 9.0, 6.0))
		_upgrades_page.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 1)
		row.add_child(info)
		var name_lbl := Label.new()
		name_lbl.add_theme_font_size_override("font_size", 13)
		name_lbl.add_theme_color_override("font_color", Color("f2ebd9"))
		info.add_child(name_lbl)
		var desc_lbl := Label.new()
		desc_lbl.add_theme_font_size_override("font_size", 11)
		desc_lbl.add_theme_color_override("font_color", Color("a8c0c7"))
		desc_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		info.add_child(desc_lbl)
		var buy_btn := Button.new()
		buy_btn.name = "BuyIncremental_%s" % String(up_id)
		buy_btn.custom_minimum_size = Vector2(82.0, 38.0)
		buy_btn.add_theme_font_size_override("font_size", 13)
		buy_btn.theme_type_variation = &"DecisionChoiceButton"
		buy_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		buy_btn.pressed.connect(_on_buy_incremental_pressed.bind(up_id))
		row.add_child(buy_btn)
		_upgrade_rows[up_id] = {
			"card": card,
			"name_label": name_lbl,
			"desc_label": desc_lbl,
			"button": buy_btn,
		}


func _build_flock_tab(outer: VBoxContainer) -> void:
	_flock_page = VBoxContainer.new()
	_flock_page.name = "CoopHubFlockPage"
	_flock_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_flock_page.add_theme_constant_override("separation", 6)
	_flock_page.visible = false
	outer.add_child(_flock_page)

	var top_strip := HBoxContainer.new()
	top_strip.add_theme_constant_override("separation", 8)
	_flock_page.add_child(top_strip)

	_flock_header_label = Label.new()
	_flock_header_label.text = "ACTIVE FLOCK  ·  4 / 6"
	_flock_header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_flock_header_label.add_theme_font_size_override("font_size", 12)
	_flock_header_label.add_theme_color_override("font_color", Color("a8c8cf"))
	top_strip.add_child(_flock_header_label)

	_feed_party_btn = Button.new()
	_feed_party_btn.name = "CoopHubFeedPartyButton"
	_feed_party_btn.text = "FEED PARTY"
	_feed_party_btn.custom_minimum_size = Vector2(138.0, 28.0)
	_feed_party_btn.add_theme_font_size_override("font_size", 11)
	_feed_party_btn.theme_type_variation = &"DecisionChoiceButton"
	_feed_party_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_feed_party_btn.pressed.connect(_on_hub_feed_party_pressed)
	top_strip.add_child(_feed_party_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_flock_page.add_child(scroll)

	_flock_list_vbox = VBoxContainer.new()
	_flock_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_flock_list_vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(_flock_list_vbox)


func _build_stats_tab(outer: VBoxContainer) -> void:
	_stats_page = VBoxContainer.new()
	_stats_page.name = "CoopHubStatsPage"
	_stats_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stats_page.add_theme_constant_override("separation", 8)
	_stats_page.visible = false
	outer.add_child(_stats_page)

	var ledger_card := PanelContainer.new()
	ledger_card.add_theme_stylebox_override("panel", _build_panel_style(Color("1a2a33"), Color("496873"), 0.94, 10.0, 8.0))
	_stats_page.add_child(ledger_card)
	_stats_ledger_label = Label.new()
	_stats_ledger_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_ledger_label.add_theme_font_size_override("font_size", 12)
	_stats_ledger_label.add_theme_color_override("font_color", Color("eef2e6"))
	ledger_card.add_child(_stats_ledger_label)

	var mult_card := PanelContainer.new()
	mult_card.add_theme_stylebox_override("panel", _build_panel_style(Color("1a2a33"), Color("496873"), 0.94, 10.0, 8.0))
	_stats_page.add_child(mult_card)
	_stats_mult_label = Label.new()
	_stats_mult_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_mult_label.add_theme_font_size_override("font_size", 12)
	_stats_mult_label.add_theme_color_override("font_color", Color("cde2dc"))
	mult_card.add_child(_stats_mult_label)

	var help_card := PanelContainer.new()
	help_card.add_theme_stylebox_override("panel", _build_panel_style(Color("17262f"), Color("3a535d"), 0.94, 10.0, 8.0))
	_stats_page.add_child(help_card)
	var help_lbl := Label.new()
	help_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help_lbl.add_theme_font_size_override("font_size", 11)
	help_lbl.add_theme_color_override("font_color", Color("a9c0c7"))
	help_lbl.text = (
		"FLOOR CONTROLS\n"
		+ "• Click any working hen for an instant Peck Boost\n"
		+ "• Drag files onto matching colored desks (+25% speed)\n"
		+ "• Sweep eggs or click smoking copier / fox for bonus cash\n"
		+ "• Space pauses anytime  ·  V toggles this Coop Hub"
	)
	help_card.add_child(help_lbl)

	_stats_restart_btn = Button.new()
	_stats_restart_btn.name = "CoopHubClearRestartButton"
	_stats_restart_btn.text = "CLEAR & RESTART COOP"
	_stats_restart_btn.custom_minimum_size = Vector2(0.0, 34.0)
	_stats_restart_btn.add_theme_font_size_override("font_size", 12)
	_stats_restart_btn.theme_type_variation = &"DecisionChoiceButton"
	_stats_restart_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_stats_restart_btn.pressed.connect(_on_hub_clear_restart_pressed)
	_stats_page.add_child(_stats_restart_btn)


func _on_hub_clear_restart_pressed() -> void:
	var now_msec := Time.get_ticks_msec()
	if _stats_restart_armed_until_msec > now_msec:
		clear_and_restart_coop()
		return
	_stats_restart_armed_until_msec = now_msec + 4500
	if _stats_restart_btn != null:
		_stats_restart_btn.text = "CONFIRM RESTART? (CLICK AGAIN)"
	if office != null:
		office._publish_status_copy("CLICK CONFIRM RESTART AGAIN TO WIPE PROGRESS & START DAY 1 ($25.00, SQUARE 1)", false)


func _select_hub_tab(tab_id: StringName) -> void:
	if tab_id not in HUB_TABS:
		return
	_active_tab = tab_id
	if _upgrades_page != null:
		_upgrades_page.visible = tab_id == &"upgrades"
	if _flock_page != null:
		_flock_page.visible = tab_id == &"flock"
	if _stats_page != null:
		_stats_page.visible = tab_id == &"stats"
	for id_key in _tab_buttons.keys():
		var btn := _tab_buttons[id_key] as Button
		if btn == null:
			continue
		var is_sel: bool = id_key == tab_id
		var style := _build_panel_style(
			Color("254348") if is_sel else Color("17262f"),
			Color("f4d37d") if is_sel else Color("38505a"),
			0.96,
			8.0,
			4.0,
		)
		btn.add_theme_stylebox_override("normal", style)
		btn.add_theme_stylebox_override("hover", style)
		btn.add_theme_stylebox_override("pressed", style)
		btn.add_theme_color_override("font_color", Color("fff1bd") if is_sel else Color("adc2c9"))
	if office != null and office._simulation != null:
		_refresh_incremental_ui(office._simulation.snapshot())


func _on_hub_feed_party_pressed() -> void:
	if office == null:
		return
	office.call("_on_feed_pressed")


func _on_buy_incremental_pressed(upgrade_id: StringName) -> void:
	if office == null or office._simulation == null:
		return
	var receipt: Dictionary = office._simulation.purchase_incremental_upgrade(upgrade_id) as Dictionary
	if not bool(receipt.get("accepted", false)):
		office._publish_status_copy(String(receipt.get("reason", "NOT ENOUGH CASH")), false)
		if office._audio_feedback != null:
			office._audio_feedback.play_denied(&"routing")
		return
	_snap_employed_hens_to_desks()
	var hired_id := int(receipt.get("hired_worker_id", -1))
	if hired_id >= 0:
		if office._camera_controller != null:
			office._camera_controller.show_overview()
		var hired_view := office._worker_views.get(hired_id) as ChickenView
		if hired_view != null and is_instance_valid(hired_view):
			hired_view.play_emotion(&"promotion")
			if office._office_atmosphere != null:
				office._office_atmosphere.pulse_egg_laid(hired_view.global_position + Vector3.UP * 0.9, &"golden")
			if office._management_presence != null:
				office._management_presence.dispatch_rooster_visit(
					hired_view.home_world_position() + Vector3(0.0, 0.0, -1.15),
					1.6,
				)
	elif office._management_presence != null:
		for w_val in office._simulation.workers:
			var w_state := w_val as ChickenState
			if w_state != null and w_state.employed:
				var target_view := office._worker_views.get(w_state.id) as ChickenView
				if target_view != null and is_instance_valid(target_view):
					target_view.play_emotion(&"proud")
					office._management_presence.dispatch_rooster_visit(
						target_view.home_world_position() + Vector3(0.0, 0.0, -1.15),
						1.25,
					)
					break
	if office._audio_feedback != null:
		office._audio_feedback.play_decision_resolved()
	if office._office_atmosphere != null:
		office._office_atmosphere.pulse_strategy_reward()
	office._publish_status_copy(String(receipt.get("label", "UPGRADE PURCHASED!")), false)


func _refresh_incremental_ui(snapshot: Dictionary) -> void:
	if not _continuous_active or office == null or office._simulation == null:
		return
	if office._routing_ui != null and office._routing_ui.get("_focus_panel") != null:
		(office._routing_ui.get("_focus_panel") as Control).visible = false
	var cash_cents: int = int(office._simulation.revenue_cents)
	if _last_cash_cents >= 0 and cash_cents > _last_cash_cents:
		_income_samples.append({"t": _elapsed, "cents": cash_cents - _last_cash_cents})
	_last_cash_cents = cash_cents
	_eggs_total_cached = int(snapshot.get("eggs_total", snapshot.get("eggs_today", 0)))

	var catalog: Array[Dictionary] = office._simulation.incremental_upgrade_catalog()
	var affordable_count := 0
	for entry in catalog:
		var up_id := StringName(entry.get("id", &""))
		var affordable := bool(entry.get("affordable", false))
		if affordable:
			affordable_count += 1
		var ui_row: Dictionary = _upgrade_rows.get(up_id, {}) as Dictionary
		if ui_row.is_empty():
			continue
		var name_lbl := ui_row["name_label"] as Label
		var desc_lbl := ui_row["desc_label"] as Label
		var btn := ui_row["button"] as Button
		var card := ui_row["card"] as PanelContainer
		var lvl := int(entry.get("level", 0))
		var maxed := bool(entry.get("maxed", false))
		name_lbl.text = "%s  ·  Lv.%d" % [String(entry.get("title", "")), lvl]
		desc_lbl.text = String(entry.get("description", ""))
		btn.disabled = not affordable
		btn.text = "MAX" if maxed else "$%d" % (int(entry.get("cost_cents", 0)) / 100)
		card.add_theme_stylebox_override(
			"panel",
			_build_panel_style(
				Color("1f3838") if affordable else Color("1a2a33"),
				Color("84d9ad") if affordable else Color("364d57"),
				0.94,
				9.0,
				6.0,
			),
		)
	_affordable_upgrades_cached = affordable_count
	var up_tab_btn := _tab_buttons.get(&"upgrades") as Button
	if up_tab_btn != null:
		up_tab_btn.text = "UPGRADES (%d)" % affordable_count if affordable_count > 0 else "UPGRADES"
	_sync_top_hub_button()
	_refresh_flock_tab(snapshot, cash_cents)
	_refresh_stats_tab(snapshot, cash_cents)


func _refresh_flock_tab(snapshot: Dictionary, cash_cents: int) -> void:
	if _flock_list_vbox == null:
		return
	var workers: Array = snapshot.get("workers", []) as Array
	var employed_list: Array[Dictionary] = []
	for w_val in workers:
		var w := w_val as Dictionary
		if bool(w.get("employed", true)):
			employed_list.append(w)
	var fl_tab_btn := _tab_buttons.get(&"flock") as Button
	if fl_tab_btn != null:
		fl_tab_btn.text = "FLOCK (%d)" % employed_list.size()
	var cap: int = int(snapshot.get("office_capacity", office._simulation.office_capacity))
	_flock_header_label.text = "ACTIVE FLOCK  ·  %d / %d DESKS" % [employed_list.size(), cap]
	var party_tuning: Dictionary = DepartmentSimulation.FEED_PARTY_TUNING
	var party_cost_cents: int = int(party_tuning.get("cost_cents", 1800))
	var party_used: bool = bool(snapshot.get("feed_party_used_today", false))
	_feed_party_btn.text = "PARTY USED" if party_used else "FEED PARTY  $%d" % (party_cost_cents / 100)
	_feed_party_btn.disabled = party_used or cash_cents < party_cost_cents

	var color_mode := StringName(String(office._player_preferences.get("color_vision_mode", "default")))
	for w in employed_list:
		var wid := int(w.get("id", -1))
		if wid < 0:
			continue
		var row_ui: Dictionary = _ensure_flock_worker_row(wid)
		var title_lbl := row_ui["title"] as Label
		var state_lbl := row_ui["state"] as Label
		var coffee_btn := row_ui["coffee_btn"] as Button
		var spec := StringName(String(w.get("specialty", "nest_damage")))
		var spec_col := Palette.lane_color(spec, color_mode).lightened(0.22)
		var spec_name := String(spec).replace("_", " ").to_upper()
		var w_name := String(w.get("name", "Hen")).to_upper()
		var progress_pct := roundi(float(w.get("work_progress", 0.0)))
		var fatigue := roundi(float(w.get("fatigue", 0.0)))
		var stress := roundi(float(w.get("stress", 0.0)))
		var working: bool = String(w.get("work_state", "idle")) == "working" or progress_pct > 0
		title_lbl.text = "● %s  ·  %s" % [w_name, spec_name]
		title_lbl.add_theme_color_override("font_color", spec_col)
		state_lbl.text = "%s  ·  FATIGUE %d%%  ·  STRESS %d%%" % [
			"PECKING %d%%" % progress_pct if working else "READY",
			fatigue,
			stress,
		]
		coffee_btn.disabled = cash_cents < 300


func _ensure_flock_worker_row(worker_id: int) -> Dictionary:
	if _flock_rows.has(worker_id):
		return _flock_rows[worker_id] as Dictionary
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _build_panel_style(Color("1a2a33"), Color("38505a"), 0.94, 8.0, 6.0))
	_flock_list_vbox.add_child(card)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	card.add_child(vbox)
	var title_lbl := Label.new()
	title_lbl.add_theme_font_size_override("font_size", 12)
	vbox.add_child(title_lbl)
	var state_lbl := Label.new()
	state_lbl.add_theme_font_size_override("font_size", 11)
	state_lbl.add_theme_color_override("font_color", Color("b4cad0"))
	vbox.add_child(state_lbl)
	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 5)
	vbox.add_child(act_row)

	var boost_btn := Button.new()
	boost_btn.text = "BOOST"
	boost_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boost_btn.custom_minimum_size = Vector2(0.0, 26.0)
	boost_btn.add_theme_font_size_override("font_size", 11)
	boost_btn.theme_type_variation = &"DecisionChoiceButton"
	boost_btn.pressed.connect(_execute_floor_action.bind(&"click_peck_boost", worker_id))
	act_row.add_child(boost_btn)

	var coffee_btn := Button.new()
	coffee_btn.text = "COFFEE $3"
	coffee_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coffee_btn.custom_minimum_size = Vector2(0.0, 26.0)
	coffee_btn.add_theme_font_size_override("font_size", 11)
	coffee_btn.theme_type_variation = &"DecisionChoiceButton"
	coffee_btn.pressed.connect(_execute_floor_action.bind(&"deliver_coffee", worker_id))
	act_row.add_child(coffee_btn)

	var break_btn := Button.new()
	break_btn.text = "REST"
	break_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	break_btn.custom_minimum_size = Vector2(0.0, 26.0)
	break_btn.add_theme_font_size_override("font_size", 11)
	break_btn.theme_type_variation = &"DecisionChoiceButton"
	break_btn.pressed.connect(_execute_floor_action.bind(&"couch_break", worker_id))
	act_row.add_child(break_btn)

	var entry := {
		"card": card,
		"title": title_lbl,
		"state": state_lbl,
		"coffee_btn": coffee_btn,
	}
	_flock_rows[worker_id] = entry
	return entry


func _refresh_stats_tab(snapshot: Dictionary, cash_cents: int) -> void:
	if _stats_ledger_label == null or _stats_mult_label == null:
		return
	var day_num := int(snapshot.get("day", 1))
	var eggs_today := int(snapshot.get("eggs_today", 0))
	var quota := maxi(1, int(snapshot.get("quota_target", 16)))
	var golden_total := int(snapshot.get("golden_eggs", 0))
	var cracked_total := int(snapshot.get("cracked_eggs", 0))
	var val_mult: float = FloorToyActionsScript.egg_value_multiplier(office._simulation)
	var rollover_dollars := roundi(25.0 * float(day_num) * val_mult) if eggs_today >= quota else 8 * day_num
	_stats_ledger_label.text = (
		"ECONOMY LEDGER  ·  DAY %d\n" % day_num
		+ "Cash Balance:  $%.2f  (+%.2f / sec)\n" % [float(cash_cents) / 100.0, _smoothed_cents_per_sec / 100.0]
		+ "Lifetime Eggs:  %d  (%d Golden · %d Cracked)\n" % [_eggs_total_cached, golden_total, cracked_total]
		+ "5:00 PM Rollover Bonus:  %d / %d Eggs  (+$%d)" % [eggs_today, quota, rollover_dollars]
	)
	var spd_mult: float = FloorToyActionsScript.peck_speed_multiplier(office._simulation)
	var gold_pct: int = roundi(FloorToyActionsScript.golden_egg_chance(office._simulation, null) * 100.0)
	var sweep_bonus: int = FloorToyActionsScript.sweep_bonus_dollars(office._simulation)
	var auto_on: bool = FloorToyActionsScript.incremental_level(office._simulation, &"auto_sweeper") > 0
	var crack_mult: float = FloorToyActionsScript.crack_risk_multiplier(office._simulation)
	_stats_mult_label.text = (
		"ACTIVE MULTIPLIERS\n"
		+ "Peck Speed:  ×%.2f      Egg Value:  ×%.2f\n" % [spd_mult, val_mult]
		+ "Golden Chance:  %d%%     Crack Risk:  ×%.2f\n" % [gold_pct, crack_mult]
		+ "Egg Sweep Bonus:  +$%d/egg  (%s)" % [sweep_bonus, "AUTO-SWEEP ON" if auto_on else "CURSOR SWEEP"]
	)


func _build_hover_pill() -> void:
	_hover_pill = PanelContainer.new()
	_hover_pill.name = "WorldPropHoverPill"
	_hover_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_pill.z_index = 85
	_hover_pill.visible = false
	_hover_pill.add_theme_stylebox_override("panel", _build_panel_style(Color("16252f"), Color("8dc5b8")))
	add_child(_hover_pill)
	_hover_pill_label = Label.new()
	_hover_pill_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_pill_label.add_theme_font_size_override("font_size", 12)
	_hover_pill_label.add_theme_color_override("font_color", Color("eef6f2"))
	_hover_pill.add_child(_hover_pill_label)


func _build_drag_ghost() -> void:
	_drag_ghost = PanelContainer.new()
	_drag_ghost.name = "FloorToyDragGhost"
	_drag_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drag_ghost.z_index = 92
	_drag_ghost.visible = false
	_drag_ghost.add_theme_stylebox_override("panel", _build_panel_style(Color("192832"), Color("f2ca68")))
	add_child(_drag_ghost)
	_drag_ghost_label = Label.new()
	_drag_ghost_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drag_ghost_label.add_theme_font_size_override("font_size", 13)
	_drag_ghost_label.add_theme_color_override("font_color", Color("fff0bd"))
	_drag_ghost.add_child(_drag_ghost_label)


func _build_dynamic_intake_stack() -> void:
	if office == null:
		return
	var claim_intake := office.find_child("ClaimIntake", true, false) as Node3D
	if claim_intake == null:
		return
	_intake_stack_root = Node3D.new()
	_intake_stack_root.name = "IntakeLiveBacklogStack"
	_intake_stack_root.position = Vector3(9.50, 1.37, 5.35)
	claim_intake.add_child(_intake_stack_root)
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(0.92, 0.048, 1.04)
	for idx in 14:
		var slab := MeshInstance3D.new()
		slab.name = "BacklogFolder_%02d" % idx
		slab.mesh = box_mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("d8d1be")
		mat.roughness = 0.78
		slab.material_override = mat
		slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		slab.position = Vector3(sin(float(idx) * 1.7) * 0.035, float(idx) * 0.052, cos(float(idx) * 2.1) * 0.03)
		slab.rotation_degrees.y = sin(float(idx) * 2.3) * 5.5
		slab.visible = false
		_intake_stack_root.add_child(slab)
		_intake_stack_layers.append(slab)
		_intake_stack_materials.append(mat)
	var ring_mesh := CylinderMesh.new()
	ring_mesh.top_radius = 0.78
	ring_mesh.bottom_radius = 0.78
	ring_mesh.height = 0.025
	_intake_overdue_ring = MeshInstance3D.new()
	_intake_overdue_ring.name = "IntakeOverduePulse"
	_intake_overdue_ring.mesh = ring_mesh
	_intake_overdue_ring.position = Vector3(0.0, -0.18, 0.0)
	_intake_overdue_ring.material_override = office._emissive_material(Color("e26a5a"), 0.75)
	_intake_overdue_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_intake_overdue_ring.visible = false
	_intake_stack_root.add_child(_intake_overdue_ring)


func _instantiate_plot_kit() -> Node3D:
	if _coop_plot_kit_scene == null and ResourceLoader.exists("res://assets/models/coop_plot_kit.glb"):
		_coop_plot_kit_scene = load("res://assets/models/coop_plot_kit.glb") as PackedScene
	if _coop_plot_kit_scene != null:
		return _coop_plot_kit_scene.instantiate() as Node3D
	return null


func _build_hen_plot_squares() -> void:
	if office == null:
		return
	_hen_plots_root = Node3D.new()
	_hen_plots_root.name = "UniformHenPlotGrid"
	_hen_plots_root.visible = false
	office.add_child(_hen_plots_root)
	var plot_w := 4.26
	var plot_d := 4.16
	var border_t := 0.13
	var pad_mesh := BoxMesh.new()
	pad_mesh.size = Vector3(plot_w - border_t * 1.8, 0.012, plot_d - border_t * 1.8)
	var inlay_x_mesh := BoxMesh.new()
	inlay_x_mesh.size = Vector3(plot_w - 0.52, 0.008, 0.032)
	var inlay_z_mesh := BoxMesh.new()
	inlay_z_mesh.size = Vector3(0.032, 0.008, plot_d - 0.52)

	for slot_idx in 6:
		var center: Vector3 = office.desk_position(slot_idx) + Vector3(0.0, 0.0, 0.12)
		var plot := Node3D.new()
		plot.name = "HenPlotSquare_%d" % slot_idx
		plot.position = center
		_hen_plots_root.add_child(plot)

		var pad_mat := StandardMaterial3D.new()
		pad_mat.albedo_color = Color("364f5b")
		pad_mat.roughness = 1.0
		pad_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		var pad := MeshInstance3D.new()
		pad.name = "PlotPad"
		pad.mesh = pad_mesh
		pad.position = Vector3(0.0, 0.018, 0.0)
		pad.material_override = pad_mat
		pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plot.add_child(pad)

		var border_mat := StandardMaterial3D.new()
		border_mat.albedo_color = Color("8b724b")
		border_mat.roughness = 0.82
		border_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		border_mat.emission_enabled = true
		border_mat.emission = Color("8b724b")
		border_mat.emission_energy_multiplier = 0.16
		for side_z in [-1.0, 1.0]:
			var ix := MeshInstance3D.new()
			ix.mesh = inlay_x_mesh
			ix.position = Vector3(0.0, 0.027, side_z * (plot_d * 0.5 - 0.28))
			ix.material_override = border_mat
			ix.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			plot.add_child(ix)
		for side_x in [-1.0, 1.0]:
			var iz := MeshInstance3D.new()
			iz.mesh = inlay_z_mesh
			iz.position = Vector3(side_x * (plot_w * 0.5 - 0.28), 0.027, 0.0)
			iz.material_override = border_mat
			iz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			plot.add_child(iz)

		var blueprint_props: MeshInstance3D = null
		var kit := _instantiate_plot_kit()
		if kit != null:
			var frame_mesh := kit.find_child("PlotTimberFrame", true, false) as MeshInstance3D
			if frame_mesh != null:
				frame_mesh.get_parent().remove_child(frame_mesh)
				frame_mesh.owner = null
				frame_mesh.position = Vector3(0.0, 0.012, 0.0)
				frame_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				plot.add_child(frame_mesh)
			var bp_mesh := kit.find_child("BlueprintPlotProps", true, false) as MeshInstance3D
			if bp_mesh != null:
				bp_mesh.get_parent().remove_child(bp_mesh)
				bp_mesh.owner = null
				bp_mesh.position = Vector3(0.0, 0.022, 0.0)
				bp_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				bp_mesh.visible = false
				plot.add_child(bp_mesh)
				blueprint_props = bp_mesh
			kit.free()

		var plot_lbl := Label3D.new()
		plot_lbl.name = "PlotSquareLabel"
		plot_lbl.position = Vector3(0.0, 0.44, 0.0)
		plot_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		plot_lbl.font_size = 44
		plot_lbl.pixel_size = 0.0074
		plot_lbl.outline_size = 13
		plot_lbl.outline_modulate = Color("122027")
		plot.add_child(plot_lbl)

		_hen_plot_squares.append({
			"root": plot,
			"center": center,
			"pad_mat": pad_mat,
			"border_mat": border_mat,
			"blueprint_props": blueprint_props,
			"label": plot_lbl,
		})


func _build_desk_inbox_props() -> void:
	if office == null:
		return
	var folder_mesh := BoxMesh.new()
	folder_mesh.size = Vector3(0.46, 0.042, 0.56)
	for desk_idx in office._workstations_by_index.keys():
		var ws := office._workstations_by_index[desk_idx] as Node3D
		if ws == null or not is_instance_valid(ws):
			continue
		var kit := _instantiate_plot_kit()
		if kit != null:
			var lamp := kit.find_child("BankerDeskLamp", true, false) as MeshInstance3D
			if lamp != null:
				lamp.get_parent().remove_child(lamp)
				lamp.owner = null
				lamp.position = Vector3(-0.96, 0.94, -0.22)
				lamp.rotation_degrees.y = 24.0
				lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				ws.add_child(lamp)
			kit.free()
		var tray_root := Node3D.new()
		tray_root.name = "PhysicalDeskInbox"
		tray_root.position = Vector3(-0.88, 1.05, 0.14)
		ws.add_child(tray_root)
		var slots: Array = []
		for slot_i in 2:
			var f_mesh := MeshInstance3D.new()
			f_mesh.name = "DeskInboxFolder_%d" % slot_i
			f_mesh.mesh = folder_mesh
			var f_mat := StandardMaterial3D.new()
			f_mat.albedo_color = Color("dcd4be")
			f_mat.roughness = 0.72
			f_mesh.material_override = f_mat
			f_mesh.position = Vector3(float(slot_i) * 0.04, float(slot_i) * 0.055, float(slot_i) * -0.03)
			f_mesh.rotation_degrees.y = -8.0 + float(slot_i) * 11.0
			f_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			f_mesh.visible = false
			tray_root.add_child(f_mesh)
			slots.append({"mesh": f_mesh, "material": f_mat})
		_desk_inbox_meshes[int(desk_idx)] = slots


func _build_copier_jam_prop() -> void:
	if office == null:
		return
	_copier_jam_root = Node3D.new()
	_copier_jam_root.name = "CopierJamCrisisProp"
	_copier_jam_root.position = COPIER_WORLD
	_copier_jam_root.visible = false
	office.add_child(_copier_jam_root)
	var badge := Label3D.new()
	badge.name = "CopierJamBadge"
	badge.position = Vector3(0.0, 0.78, 0.0)
	badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	badge.font_size = 36
	badge.pixel_size = 0.0052
	badge.outline_size = 10
	badge.modulate = Color("ff9e7d")
	badge.outline_modulate = Color("241614")
	badge.text = "COPIER JAM! CLICK 2×"
	_copier_jam_root.add_child(badge)
	for i in 4:
		var puff := MeshInstance3D.new()
		puff.mesh = ProceduralPrimitiveCache.sphere(0.5, 1.0, 10, 8)
		puff.scale = Vector3.ONE * (0.16 + float(i) * 0.05)
		puff.position = Vector3((i % 2 - 0.5) * 0.22, 0.24 + float(i) * 0.16, 0.0)
		puff.material_override = office._emissive_material(Color("5d666b"), 0.35)
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_copier_jam_root.add_child(puff)
		_copier_smoke_puffs.append(puff)


func _on_snapshot_changed(snapshot: Dictionary) -> void:
	if office == null:
		return
	var snap_day := int(snapshot.get("day", 1))
	if snap_day != _current_day_cached:
		_current_day_cached = snap_day
		_copier_jammed_this_shift = false
		_copier_shift_elapsed = 0.0
		_set_copier_jam(false)
	if _continuous_active:
		_hide_legacy_asymmetric_zones()
		_snap_employed_hens_to_desks()
		_update_hen_plot_squares(snapshot)
	_update_specialty_desk_colors_and_inboxes(snapshot)
	_update_worker_mood_tells(snapshot)
	_update_intake_stack(snapshot)
	_refresh_incremental_ui(snapshot)


func _update_specialty_desk_colors_and_inboxes(snapshot: Dictionary) -> void:
	var color_mode := StringName(String(office._player_preferences.get("color_vision_mode", "default")))
	var workers: Array = snapshot.get("workers", [])
	for worker_val in workers:
		var w := worker_val as Dictionary
		if not bool(w.get("employed", true)):
			continue
		var desk_idx := int(w.get("desk_index", -1))
		var spec := StringName(String(w.get("specialty", "nest_damage")))
		var inbox_lanes: Array = w.get("desk_inbox_lanes", []) as Array
		var slots: Array = _desk_inbox_meshes.get(desk_idx, []) as Array
		for s_idx in slots.size():
			var slot := slots[s_idx] as Dictionary
			var mesh := slot.get("mesh") as MeshInstance3D
			var mat := slot.get("material") as StandardMaterial3D
			if mesh != null and mat != null:
				mesh.visible = s_idx < inbox_lanes.size()
				if s_idx < inbox_lanes.size():
					var q_lane := StringName(String(inbox_lanes[s_idx]))
					mat.albedo_color = Palette.lane_color(q_lane, color_mode).lightened(0.18)
		var cache_key := "%s|%s" % [String(spec), String(color_mode)]
		if _desk_specialty_cache.get(desk_idx, "") == cache_key:
			continue
		var workstation := office._workstations_by_index.get(desk_idx) as Node3D
		if workstation == null or not is_instance_valid(workstation):
			continue
		_desk_specialty_cache[desk_idx] = cache_key
		var lane_col := Palette.lane_color(spec, color_mode)
		for part_name in ["CubicleBack", "CubicleWing_L"]:
			var part := workstation.find_child(part_name, true, false) as MeshInstance3D
			if part != null:
				part.material_override = SurfaceFinish.material(&"linen", Color("334c54").lerp(lane_col.darkened(0.22), 0.55), 2.0)
		var trim := workstation.find_child("PanelTopTrim", true, false) as MeshInstance3D
		if trim != null:
			trim.material_override = office._material(Color("7a5b3e").lerp(lane_col, 0.25), 0.52)
		for rug_part_name in ["PerchRug", "RugSeam", "RugFrontSeam", "RugWovenInlay"]:
			for rug_node in workstation.find_children(rug_part_name, "GeometryInstance3D", true, false):
				(rug_node as Node3D).visible = not _continuous_active


func _update_hen_plot_squares(snapshot: Dictionary) -> void:
	if _hen_plots_root == null or not is_instance_valid(_hen_plots_root):
		return
	var cap: int = int(snapshot.get("office_capacity", office._simulation.office_capacity))
	var color_mode := StringName(String(office._player_preferences.get("color_vision_mode", "default")))
	var worker_by_desk: Dictionary = {}
	for w_val in snapshot.get("workers", []):
		var w := w_val as Dictionary
		if bool(w.get("employed", false)):
			worker_by_desk[int(w.get("desk_index", -1))] = w
	var next_cost_dollars := FloorToyActionsScript.incremental_cost_cents(office._simulation, &"expand_flock") / 100
	var can_afford_next: bool = int(office._simulation.revenue_cents) >= next_cost_dollars * 100
	for slot_idx in _hen_plot_squares.size():
		var item := _hen_plot_squares[slot_idx] as Dictionary
		var pad_mat := item["pad_mat"] as StandardMaterial3D
		var border_mat := item["border_mat"] as StandardMaterial3D
		var bp_props := item.get("blueprint_props") as MeshInstance3D
		var lbl := item["label"] as Label3D
		if bp_props != null:
			bp_props.visible = slot_idx == cap
		if slot_idx < cap:
			var w_dict := worker_by_desk.get(slot_idx, {}) as Dictionary
			var spec := StringName(String(w_dict.get("specialty", "nest_damage")))
			var lane_col := Palette.lane_color(spec, color_mode)
			pad_mat.albedo_color = Color("364f5a").lerp(lane_col.darkened(0.28), 0.22)
			var frame_col := Color("d6b265").lerp(lane_col.lightened(0.20), 0.45)
			border_mat.albedo_color = frame_col
			border_mat.emission = frame_col
			border_mat.emission_energy_multiplier = 0.28
			lbl.visible = false
		elif slot_idx == cap:
			pad_mat.albedo_color = Color("34515b") if can_afford_next else Color("334b56")
			var next_col := Color("f5d26b") if can_afford_next else Color("9fc0c9")
			border_mat.albedo_color = next_col
			border_mat.emission = next_col
			border_mat.emission_energy_multiplier = 0.52 if can_afford_next else 0.22
			lbl.visible = true
			lbl.text = "UNLOCK #%d\n$%d" % [slot_idx + 1, next_cost_dollars]
			lbl.modulate = Color("fff0a6") if can_afford_next else Color("d8eaee")
		else:
			pad_mat.albedo_color = Color("38505c")
			border_mat.albedo_color = Color("6b8892")
			border_mat.emission = Color("6b8892")
			border_mat.emission_energy_multiplier = 0.08
			lbl.visible = true
			lbl.text = "PLOT %d" % (slot_idx + 1)
			lbl.modulate = Color("adc4cc")
	_sync_collection_tubes_to_capacity(cap)


func _sync_collection_tubes_to_capacity(cap: int) -> void:
	if office == null or office._office_storytelling == null:
		return
	var chain := office._office_storytelling.find_child("VisibleEggCollectionChain", true, false) as Node3D
	if chain == null:
		return
	for idx in 6:
		var unlocked := idx < cap
		for prefix in ["EggLiftTube_%02d", "DeskEggTray_%02d", "CollectionStatusLamp_%02d"]:
			var part := chain.find_child(prefix % idx, true, false) as Node3D
			if part != null:
				part.visible = unlocked
	# Hide the front-row overhead pneumatic rail until Square 3 (front row) is unlocked.
	for row_rail_name in ["OverheadRowRail_01", "OverheadRowRail_01Glow"]:
		var row_rail := chain.find_child(row_rail_name, true, false) as Node3D
		if row_rail != null:
			row_rail.visible = cap >= 3
	var rail_batch := chain.find_child("DeskTrayRailBatch", false, false) as MultiMeshInstance3D
	if rail_batch != null and rail_batch.multimesh != null:
		var mm := rail_batch.multimesh
		for idx in mini(6, mm.instance_count / 2):
			var pickup: Vector3 = office.desk_position(idx) + Vector3(1.33, 1.12, 0.70)
			for s_i in 2:
				var rail_x := -0.33 if s_i == 0 else 0.33
				var xform := (
					Transform3D(Basis.IDENTITY, pickup + Vector3(rail_x, 0.10, 0.0))
					if idx < cap else
					Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
				)
				mm.set_instance_transform(idx * 2 + s_i, xform)


func _update_worker_mood_tells(snapshot: Dictionary) -> void:
	var workers: Array = snapshot.get("workers", [])
	for worker_val in workers:
		var w := worker_val as Dictionary
		var wid := int(w.get("id", -1))
		var view := office._worker_views.get(wid) as ChickenView
		if view == null or not is_instance_valid(view):
			continue
		var lbl := _worker_tell_labels.get(wid) as Label3D
		if lbl == null or not is_instance_valid(lbl):
			lbl = Label3D.new()
			lbl.name = "DiegeticMoodTell"
			lbl.position = Vector3(0.0, 1.48, 0.0)
			lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lbl.font_size = 30
			lbl.pixel_size = 0.0046
			lbl.outline_size = 9
			lbl.outline_modulate = Color("18242b")
			lbl.visible = false
			view.add_child(lbl)
			_worker_tell_labels[wid] = lbl
		if not bool(w.get("employed", true)):
			lbl.visible = false
			continue
		var fatigue := float(w.get("fatigue", 0.0))
		var stress := float(w.get("stress", 0.0))
		if stress >= 58.0:
			lbl.visible = true
			lbl.text = "!! STEAM"
			lbl.modulate = Color("ff9478")
		elif fatigue >= 48.0:
			lbl.visible = true
			lbl.text = "zZz TIRED"
			lbl.modulate = Color("b9dcff")
		else:
			lbl.visible = false


func _update_intake_stack(snapshot: Dictionary) -> void:
	if _intake_stack_root == null or not is_instance_valid(_intake_stack_root):
		return
	var color_mode := StringName(String(office._player_preferences.get("color_vision_mode", "default")))
	var routing: Dictionary = snapshot.get("routing", {}) as Dictionary
	var q_counts: Dictionary = routing.get("queue_counts", snapshot.get("claim_queue_counts", {})) as Dictionary
	var overdue_by_lane: Dictionary = routing.get("overdue_by_lane", snapshot.get("claim_queue_overdue_counts", {})) as Dictionary
	var n_nest := int(q_counts.get(&"nest_damage", q_counts.get("nest_damage", 0)))
	var n_pred := int(q_counts.get(&"predator_loss", q_counts.get("predator_loss", 0)))
	var n_app := int(q_counts.get(&"appeals", q_counts.get("appeals", 0)))
	_queue_total_cached = n_nest + n_pred + n_app
	var total := clampi(_queue_total_cached, 0, _intake_stack_layers.size())
	_intake_overdue_count = int(routing.get("overdue_total", snapshot.get("overdue_claims", 0)))
	_intake_pred_overdue_count = int(overdue_by_lane.get(&"predator_loss", overdue_by_lane.get("predator_loss", 0)))
	var lane_palette: Array[Color] = []
	for _i in n_nest:
		lane_palette.append(Palette.lane_color(&"nest_damage", color_mode))
	for _i in n_pred:
		lane_palette.append(Palette.lane_color(&"predator_loss", color_mode))
	for _i in n_app:
		lane_palette.append(Palette.lane_color(&"appeals", color_mode))
	for idx in _intake_stack_layers.size():
		var slab := _intake_stack_layers[idx]
		slab.visible = idx < total
		if idx < total and idx < lane_palette.size():
			_intake_stack_materials[idx].albedo_color = lane_palette[idx].lightened(0.14)
	if _intake_overdue_ring != null:
		_intake_overdue_ring.visible = _intake_overdue_count > 0


func _execute_floor_action(action_id: StringName, worker_id: int) -> void:
	var receipt: Dictionary = office._simulation.perform_floor_toy_action(action_id, worker_id) as Dictionary
	if not bool(receipt.get("accepted", false)):
		office._publish_status_copy(String(receipt.get("reason", "")), false)
		return
	var view := office._worker_views.get(worker_id) as ChickenView
	if view != null and is_instance_valid(view):
		match action_id:
			&"click_peck_boost":
				office._hen_bark(view, "+%d%%" % int(receipt.get("boost", 22)), &"success")
				view.play_peck_assist_feedback(&"steady")
				_rooster_boost_visit_counter += 1
				if _rooster_boost_visit_counter % 4 == 0 and office._management_presence != null:
					office._management_presence.dispatch_rooster_visit(
						view.home_world_position() + Vector3(0.0, 0.0, -1.15),
						1.1,
					)
			&"deliver_coffee":
				office._hen_bark(view, "FRESH BREW!", &"team")
				view.play_emotion(&"relief")
				if office._office_atmosphere != null:
					office._office_atmosphere.pulse_egg_laid(view.global_position + Vector3.UP * 0.9, &"golden")
				if office._management_presence != null:
					office._management_presence.dispatch_rooster_visit(
						view.home_world_position() + Vector3(0.0, 0.0, -1.15),
						1.2,
					)
			&"couch_break":
				office._hen_bark(view, "REFRESHED!", &"team")
				view.play_emotion(&"relief")
				if office._office_atmosphere != null:
					office._office_atmosphere.pulse_egg_laid(view.global_position + Vector3.UP * 0.9, &"sound")
				if office._management_presence != null:
					office._management_presence.dispatch_rooster_visit(
						view.home_world_position() + Vector3(0.0, 0.0, -1.15),
						1.2,
					)
	if office._audio_feedback != null:
		office._audio_feedback.play_ui_tick()
	office._publish_status_copy(String(receipt.get("label", "")), false)


func _on_egg_produced(worker_id: int, quality: StringName, _value_cents: int) -> void:
	if office == null or quality == &"cracked":
		return
	if bool(office._blocking_management_surface_open()) or office._clock == null or float(office._clock.effective_multiplier()) <= 0.0:
		return
	var view := office._worker_views.get(worker_id) as ChickenView
	if view == null or not is_instance_valid(view) or office._egg_layer == null:
		return
	var bonus_dollars: int = FloorToyActionsScript.sweep_bonus_dollars(office._simulation)
	var auto_sweep: bool = FloorToyActionsScript.incremental_level(office._simulation, &"auto_sweeper") > 0
	var egg_node := Node3D.new()
	egg_node.name = "CollectibleDeskEgg_%d_%d" % [worker_id, Time.get_ticks_msec()]
	egg_node.global_position = view.home_world_position() + Vector3(0.56, 1.16, -0.22)
	office._egg_layer.add_child(egg_node)
	var nest_cup := MeshInstance3D.new()
	var nest_torus := TorusMesh.new()
	nest_torus.inner_radius = 0.09
	nest_torus.outer_radius = 0.19
	nest_torus.rings = 14
	nest_torus.ring_segments = 8
	nest_cup.mesh = nest_torus
	nest_cup.position = Vector3(0.0, -0.14, 0.0)
	var straw_mat := StandardMaterial3D.new()
	straw_mat.albedo_color = Color("d8b263") if quality == &"golden" else Color("b99252")
	straw_mat.roughness = 0.86
	nest_cup.material_override = straw_mat
	nest_cup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	egg_node.add_child(nest_cup)
	var shell := MeshInstance3D.new()
	shell.mesh = ProceduralPrimitiveCache.sphere(0.5, 1.0, 20, 14)
	shell.scale = Vector3(0.31, 0.42, 0.31)
	var col := Color("ffd65c") if quality == &"golden" else Color("f6efe0")
	shell.material_override = office._emissive_material(col, 0.58 if quality == &"golden" else 0.24)
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	egg_node.add_child(shell)
	if quality == &"golden":
		var crown_ring := MeshInstance3D.new()
		var halo_torus := TorusMesh.new()
		halo_torus.inner_radius = 0.20
		halo_torus.outer_radius = 0.24
		halo_torus.rings = 16
		halo_torus.ring_segments = 8
		crown_ring.mesh = halo_torus
		crown_ring.position = Vector3(0.0, 0.02, 0.0)
		crown_ring.rotation_degrees.x = 18.0
		crown_ring.material_override = office._emissive_material(Color("ffe484"), 0.85)
		crown_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		egg_node.add_child(crown_ring)
	var tag := Label3D.new()
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position = Vector3(0.0, 0.40, 0.0)
	tag.font_size = 28
	tag.pixel_size = 0.0044
	tag.outline_size = 8
	tag.modulate = Color("ffe682") if quality == &"golden" else Color("c9f5d5")
	tag.outline_modulate = Color("162228")
	tag.text = "AUTO +$%d" % bonus_dollars if auto_sweep else "SWEEP +$%d" % bonus_dollars
	egg_node.add_child(tag)
	_collectible_eggs.append({
		"node": egg_node,
		"base_pos": egg_node.global_position,
		"worker_id": worker_id,
		"quality": quality,
		"auto_sweep": auto_sweep,
		"ttl": 0.45 if auto_sweep else 7.5,
		"collected": false,
	})


func _process(delta: float) -> void:
	if office == null:
		return
	_elapsed += delta
	if _continuous_active:
		_update_income_rate_readout(delta)
	if _intake_stack_root != null and is_instance_valid(_intake_stack_root):
		if _intake_overdue_count > 0:
			_intake_stack_root.rotation_degrees.z = sin(_elapsed * 7.5) * 2.1
			if _intake_overdue_ring != null:
				var s := 1.0 + sin(_elapsed * 6.0) * 0.08
				_intake_overdue_ring.scale = Vector3(s, 1.0, s)
		else:
			_intake_stack_root.rotation_degrees.z = 0.0
	_process_collectible_eggs(delta)
	_process_copier_crisis(delta)
	_process_fox_raid_director(delta)


func _update_income_rate_readout(delta: float) -> void:
	var window_sec := 6.0
	var cutoff := _elapsed - window_sec
	while not _income_samples.is_empty() and float((_income_samples[0] as Dictionary).get("t", 0.0)) < cutoff:
		_income_samples.pop_front()
	var sum_cents := 0
	for s_val in _income_samples:
		sum_cents += int((s_val as Dictionary).get("cents", 0))
	var target_rate := float(sum_cents) / window_sec
	_smoothed_cents_per_sec = lerpf(_smoothed_cents_per_sec, target_rate, minf(1.0, delta * 3.0))
	if _rate_readout == null or office._simulation == null:
		return
	var paused: bool = office._clock == null or float(office._clock.effective_multiplier()) <= 0.0
	var spd_mult: float = FloorToyActionsScript.peck_speed_multiplier(office._simulation)
	if paused:
		_rate_readout.text = "PAUSED [SPACE]  ·  %d EGGS" % _eggs_total_cached
		_rate_readout.add_theme_color_override("font_color", Color("f2c96b"))
	else:
		_rate_readout.text = "+$%.2f/s  ·  %d EGGS  ·  ×%.2f" % [
			_smoothed_cents_per_sec / 100.0,
			_eggs_total_cached,
			spd_mult,
		]
		_rate_readout.add_theme_color_override("font_color", Color("92e4c2"))


func _process_copier_crisis(delta: float) -> void:
	if _copier_jam_root == null or office._clock == null:
		return
	if _copier_jam_active:
		_copier_jam_root.position = COPIER_WORLD + Vector3(sin(_elapsed * 32.0) * 0.04, 0.0, 0.0)
		for idx in _copier_smoke_puffs.size():
			var puff := _copier_smoke_puffs[idx]
			var cycle := fposmod(_elapsed * 0.9 + float(idx) * 0.25, 1.0)
			puff.position.y = 0.18 + cycle * 0.85
			puff.scale = Vector3.ONE * lerpf(0.14, 0.34, cycle)
		return
	if _copier_jammed_this_shift or bool(office._blocking_management_surface_open()) or bool(office._first_clutch_tracking_active()):
		return
	if float(office._clock.effective_multiplier()) <= 0.0:
		return
	_copier_shift_elapsed += delta
	if _copier_shift_elapsed >= 60.0:
		_copier_jammed_this_shift = true
		_set_copier_jam(true)
		office._publish_status_copy("COPIER SMOKING!  ·  CLICK IT 2× FOR BONUS CASH!", false)


func _set_copier_jam(jammed: bool) -> void:
	_copier_jam_active = jammed
	_copier_jam_hits_left = 2 if jammed else 0
	if _copier_jam_root != null and is_instance_valid(_copier_jam_root):
		_copier_jam_root.visible = jammed
		_copier_jam_root.position = COPIER_WORLD


func _process_collectible_eggs(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var pointer := get_viewport().get_mouse_position()
	var can_sweep: bool = (
		camera != null
		and is_instance_valid(camera)
		and not bool(office._blocking_management_surface_open())
		and get_viewport().gui_get_hovered_control() == null
	)
	for i in range(_collectible_eggs.size() - 1, -1, -1):
		var item := _collectible_eggs[i] as Dictionary
		var node := item.get("node") as Node3D
		if node == null or not is_instance_valid(node):
			_collectible_eggs.remove_at(i)
			continue
		if bool(item.get("collected", false)):
			continue
		var ttl := float(item.get("ttl", 0.0)) - delta
		item["ttl"] = ttl
		var base_pos := item.get("base_pos", node.global_position) as Vector3
		node.global_position = base_pos + Vector3(0.0, sin(_elapsed * 5.2 + float(i)) * 0.06, 0.0)
		node.rotation_degrees.y += delta * 95.0
		if can_sweep and not camera.is_position_behind(node.global_position):
			var screen_pos := camera.unproject_position(node.global_position)
			if pointer.distance_to(screen_pos) <= 58.0:
				_collect_desk_egg(i)
				continue
		if ttl <= 0.0:
			if bool(item.get("auto_sweep", false)):
				_collect_desk_egg(i)
			else:
				_collectible_eggs.remove_at(i)
				node.queue_free()


func _collect_desk_egg(index: int) -> void:
	if index < 0 or index >= _collectible_eggs.size():
		return
	var item := _collectible_eggs[index] as Dictionary
	item["collected"] = true
	var node := item.get("node") as Node3D
	var wid := int(item.get("worker_id", -1))
	_collectible_eggs.remove_at(index)
	var receipt: Dictionary = office._simulation.perform_floor_toy_action(&"collect_fresh_egg", wid) as Dictionary
	if bool(receipt.get("accepted", false)):
		if office._audio_feedback != null:
			office._audio_feedback.play_ui_tick()
	if node != null and is_instance_valid(node):
		var tw := create_tween()
		tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(node, "global_position", EGG_BASKET_WORLD + Vector3(0.0, 0.35, 0.0), 0.30)
		tw.parallel().tween_property(node, "scale", Vector3.ONE * 0.45, 0.30)
		tw.tween_callback(node.queue_free)


func _process_fox_raid_director(delta: float) -> void:
	if office._predator_encounter == null or office._simulation == null or office._clock == null:
		return
	if bool(office._blocking_management_surface_open()) or bool(office._first_clutch_tracking_active()):
		return
	if float(office._clock.effective_multiplier()) <= 0.0:
		return
	if _fox_raid_cooldown > 0.0:
		_fox_raid_cooldown = maxf(0.0, _fox_raid_cooldown - delta)
		return
	if bool(office._predator_encounter.is_raid_active()):
		return
	if _intake_pred_overdue_count >= 1 or _intake_overdue_count >= 2:
		_overdue_pressure_seconds += delta
		if _overdue_pressure_seconds >= 8.0:
			_overdue_pressure_seconds = 0.0
			_fox_raid_cooldown = 55.0
			if bool(office._predator_encounter.start_basket_raid(FOX_ENTRY_WORLD, FOX_RAID_ROUTE, 3)):
				office._publish_status_copy("FOX SNEAKING IN!  ·  CLICK IT 3× FOR BOUNTY!", false)
	else:
		_overdue_pressure_seconds = maxf(0.0, _overdue_pressure_seconds - delta * 0.5)


func _on_fox_raid_shooed(world_pos: Vector3) -> void:
	if office == null or office._simulation == null:
		return
	var receipt: Dictionary = office._simulation.perform_floor_toy_action(&"shoo_fox_bonus", -1) as Dictionary
	if office._office_atmosphere != null and is_finite(world_pos.x):
		office._office_atmosphere.pulse_egg_laid(world_pos, &"golden")
	if office._audio_feedback != null:
		office._audio_feedback.play_ui_tick()
	office._publish_status_copy(String(receipt.get("label", "FOX CHASED OUT!")), false)


func _on_fox_raid_succeeded(world_pos: Vector3) -> void:
	if office == null or office._simulation == null:
		return
	var receipt: Dictionary = office._simulation.perform_floor_toy_action(&"fox_raid_loss", -1) as Dictionary
	if office._office_atmosphere != null and is_finite(world_pos.x):
		office._office_atmosphere.pulse_egg_laid(world_pos, &"cracked")
	office._publish_status_copy(String(receipt.get("label", "FOX RAIDED BASKET!")), false)


func _unhandled_input(event: InputEvent) -> void:
	if office == null or office._simulation == null or bool(office._blocking_management_surface_open()):
		_cancel_floor_drags()
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_instance_valid(camera):
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F7:
		if office._predator_encounter != null and not bool(office._predator_encounter.is_raid_active()):
			office._predator_encounter.start_basket_raid(FOX_ENTRY_WORLD, FOX_RAID_ROUTE, 3)
		get_viewport().set_input_as_handled()
		return
	var pointer := get_viewport().get_mouse_position()
	if event is InputEventMouseButton or event is InputEventMouseMotion:
		pointer = event.position
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		pointer = event.position

	if (
		(event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)
		or event is InputEventScreenTouch
	):
		if event.pressed:
			if get_viewport().gui_get_hovered_control() != null:
				return
			if office._predator_encounter != null and bool(office._predator_encounter.is_raid_active()):
				var fox_world: Vector3 = office._predator_encounter.raid_world_position()
				if is_finite(fox_world.x) and not camera.is_position_behind(fox_world):
					if pointer.distance_to(camera.unproject_position(fox_world)) <= 78.0:
						var shoo: Dictionary = office._predator_encounter.shoo_hit(false) as Dictionary
						if bool(shoo.get("hit", false)):
							if office._office_atmosphere != null:
								office._office_atmosphere.pulse_egg_laid(fox_world, &"sound")
							if office._audio_feedback != null:
								office._audio_feedback.play_ui_tick()
							get_viewport().set_input_as_handled()
							return
			if _copier_jam_active and not camera.is_position_behind(COPIER_WORLD):
				if pointer.distance_to(camera.unproject_position(COPIER_WORLD)) <= 68.0:
					_copier_jam_hits_left -= 1
					if _copier_jam_hits_left <= 0:
						_set_copier_jam(false)
						var fix_rec: Dictionary = office._simulation.perform_floor_toy_action(&"fix_copier_jam", -1) as Dictionary
						office._publish_status_copy(String(fix_rec.get("label", "COPIER UNJAMMED!")), false)
					if office._audio_feedback != null:
						office._audio_feedback.play_ui_tick()
					get_viewport().set_input_as_handled()
					return
			if office._dispatch_lane != &"":
				return
			if not camera.is_position_behind(COFFEE_URN_WORLD) and pointer.distance_to(camera.unproject_position(COFFEE_URN_WORLD)) <= 56.0:
				_coffee_press_active = true
				_coffee_dragging = false
				_coffee_press_origin = pointer
				get_viewport().set_input_as_handled()
				return
			var tired_id := _find_tired_hen_at(camera, pointer)
			if tired_id >= 0:
				_couch_drag_worker_id = tired_id
				_couch_dragging = false
				_couch_press_origin = pointer
				get_viewport().set_input_as_handled()
				return
			if _continuous_active:
				_click_press_active = true
				_click_press_origin = pointer
			return

		if _coffee_press_active:
			var was_drag := _coffee_dragging
			_coffee_press_active = false
			_coffee_dragging = false
			_drag_ghost.visible = false
			if was_drag:
				var target_hen := _find_nearest_hen_or_desk(camera, pointer, 96.0)
				if target_hen >= 0:
					_execute_floor_action(&"deliver_coffee", target_hen)
			get_viewport().set_input_as_handled()
			return

		if _couch_drag_worker_id >= 0:
			var dragged_wid := _couch_drag_worker_id
			var was_couch_drag := _couch_dragging
			_couch_drag_worker_id = -1
			_couch_dragging = false
			_drag_ghost.visible = false
			if was_couch_drag:
				if not camera.is_position_behind(BREAK_COUCH_WORLD) and pointer.distance_to(camera.unproject_position(BREAK_COUCH_WORLD)) <= 135.0:
					_execute_floor_action(&"couch_break", dragged_wid)
			elif _continuous_active:
				_execute_floor_action(&"click_peck_boost", dragged_wid)
			elif office._camera_controller != null:
				office._camera_controller.focus_worker(dragged_wid)
			get_viewport().set_input_as_handled()
			return

		if _click_press_active:
			_click_press_active = false
			if pointer.distance_to(_click_press_origin) <= 8.0 and _continuous_active and office._dispatch_lane == &"":
				var clicked_hen := _find_nearest_hen_or_desk(camera, pointer, 72.0)
				if clicked_hen >= 0:
					_execute_floor_action(&"click_peck_boost", clicked_hen)
					get_viewport().set_input_as_handled()
					return
				if _is_pointer_on_next_unlock_square(camera, pointer):
					_on_buy_incremental_pressed(&"expand_flock")
					get_viewport().set_input_as_handled()
					return

	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		if _coffee_press_active:
			_hover_pill.visible = false
			if not _coffee_dragging and pointer.distance_to(_coffee_press_origin) >= 6.0:
				_coffee_dragging = true
			if _coffee_dragging:
				_drag_ghost.visible = true
				_drag_ghost.global_position = pointer + Vector2(16.0, 14.0)
				var hover_hen := _find_nearest_hen_or_desk(camera, pointer, 96.0)
				_drag_ghost_label.text = (
					"GIVE COFFEE ($3)  →  %s" % _worker_name(hover_hen)
					if hover_hen >= 0 else
					"HOT COFFEE ($3)  →  DROP ON ANY HEN"
				)
			get_viewport().set_input_as_handled()
			return
		if _couch_drag_worker_id >= 0:
			_hover_pill.visible = false
			if not _couch_dragging and pointer.distance_to(_couch_press_origin) >= 10.0:
				_couch_dragging = true
			if _couch_dragging:
				_drag_ghost.visible = true
				_drag_ghost.global_position = pointer + Vector2(16.0, 14.0)
				_drag_ghost_label.text = "DRAG %s  →  LEFT BREAK COUCH" % _worker_name(_couch_drag_worker_id)
			get_viewport().set_input_as_handled()
			return
		_update_world_prop_hover_pill(camera, pointer)


func _update_world_prop_hover_pill(camera: Camera3D, pointer: Vector2) -> void:
	if get_viewport().gui_get_hovered_control() != null or office._dispatch_lane != &"":
		_hover_pill.visible = false
		return
	var over_urn := not camera.is_position_behind(COFFEE_URN_WORLD) and pointer.distance_to(camera.unproject_position(COFFEE_URN_WORLD)) <= 56.0
	for steam_val in office._breakroom_coffee_steam:
		var steam := steam_val as Node3D
		if steam != null and is_instance_valid(steam):
			steam.visible = over_urn
	var copy := ""
	if _copier_jam_active and not camera.is_position_behind(COPIER_WORLD) and pointer.distance_to(camera.unproject_position(COPIER_WORLD)) <= 68.0:
		copy = "COPIER JAMMED!  ·  CLICK TO WHACK"
	elif over_urn:
		copy = "COFFEE URN ($3)  ·  DRAG MUG TO HEN"
	elif not camera.is_position_behind(INTAKE_STACK_WORLD) and pointer.distance_to(camera.unproject_position(INTAKE_STACK_WORLD)) <= 54.0:
		copy = "INTAKE (%d FILES)  ·  DRAG TO MATCHING DESK" % _queue_total_cached
	elif not camera.is_position_behind(BREAK_COUCH_WORLD) and pointer.distance_to(camera.unproject_position(BREAK_COUCH_WORLD)) <= 84.0:
		copy = "BREAK COUCH  ·  DROP TIRED HENS HERE"
	elif _continuous_active:
		var hover_hen := _find_nearest_hen_or_desk(camera, pointer, 60.0)
		if hover_hen >= 0:
			copy = "CLICK TO BOOST PECK  ·  DRAG FLOOR TO PAN"
		elif _is_pointer_on_next_unlock_square(camera, pointer):
			var next_cost := FloorToyActionsScript.incremental_cost_cents(office._simulation, &"expand_flock") / 100
			copy = "CLICK TO UNLOCK NEXT HEN SQUARE ($%d)" % next_cost
	if copy.is_empty():
		_hover_pill.visible = false
		return
	_hover_pill_label.text = copy
	_hover_pill.visible = true
	_hover_pill.global_position = pointer + Vector2(16.0, -34.0)


func _cancel_floor_drags() -> void:
	_coffee_press_active = false
	_coffee_dragging = false
	_couch_drag_worker_id = -1
	_couch_dragging = false
	_click_press_active = false
	if _drag_ghost != null:
		_drag_ghost.visible = false
	if _hover_pill != null:
		_hover_pill.visible = false


func _find_tired_hen_at(camera: Camera3D, pointer: Vector2) -> int:
	if office == null or office._simulation == null:
		return -1
	var best_id := -1
	var best_dist := 42.0
	for w_val in office._simulation.workers:
		var w := w_val as ChickenState
		if w == null or not w.employed or (w.fatigue < 48.0 and w.stress < 58.0):
			continue
		var view := office._worker_views.get(w.id) as ChickenView
		if view == null or not is_instance_valid(view):
			continue
		var world_pt := view.global_position + Vector3.UP * 0.95
		if camera.is_position_behind(world_pt):
			continue
		var d := pointer.distance_to(camera.unproject_position(world_pt))
		if d <= best_dist:
			best_dist = d
			best_id = w.id
	return best_id


func _find_nearest_hen_or_desk(camera: Camera3D, pointer: Vector2, radius: float) -> int:
	if office == null or office._simulation == null:
		return -1
	var best_id := -1
	var best_dist := radius
	for w_val in office._simulation.workers:
		var w := w_val as ChickenState
		if w == null or not w.employed:
			continue
		var view := office._worker_views.get(w.id) as ChickenView
		if view == null or not is_instance_valid(view):
			continue
		for pt in [view.global_position + Vector3.UP * 0.95, view.home_world_position() + Vector3(0.0, 0.9, -0.3)]:
			if camera.is_position_behind(pt):
				continue
			var d := pointer.distance_to(camera.unproject_position(pt))
			if d <= best_dist:
				best_dist = d
				best_id = w.id
	return best_id


func _is_pointer_on_next_unlock_square(camera: Camera3D, pointer: Vector2) -> bool:
	if office == null or office._simulation == null:
		return false
	var cap: int = int(office._simulation.office_capacity)
	if cap < 0 or cap >= _hen_plot_squares.size():
		return false
	var next_center := (_hen_plot_squares[cap] as Dictionary).get("center", Vector3.ZERO) as Vector3
	var label_pt := next_center + Vector3(0.0, 0.45, 0.0)
	if camera.is_position_behind(label_pt):
		return false
	return pointer.distance_to(camera.unproject_position(label_pt)) <= 78.0


func _worker_name(worker_id: int) -> String:
	if office != null and office._simulation != null:
		for w_val in office._simulation.workers:
			var w := w_val as ChickenState
			if w != null and w.id == worker_id:
				return w.display_name.to_upper()
	return "HEN"
