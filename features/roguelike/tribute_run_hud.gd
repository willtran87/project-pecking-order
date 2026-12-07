class_name TributeRunHud
extends Control

## Phase 4 Balatro-Caliber Toybox HUD:
## - 1 Unified Warm Walnut & Brass Left Scoreboard Column (x = 12..252), freeing 80% of the screen!
## - Frameless Top-Right Floating Relic Pins (reorderable L -> R)
## - Frameless Curved 8-Card Ivory/Manila Claim Hand Fan (-6.5°..+6.5°) with Hover-Tilt Glint,
##   Held-in-Tray Steel/Coupon badges, Live 3D Desk Tethers, and Card-to-Desk Flight!
## - 1-of-3 HR Candidate Dossier Draft Modal & Policy Manual Hand-Level Sheet!

signal ring_bell_requested
signal claim_reward_requested
signal shoo_fox_requested
signal quick_coffee_requested
signal quick_rest_requested
signal hen_coffee_requested(worker_id: int)
signal hen_rest_requested(worker_id: int)
signal buy_offer_requested(offer_index: int)
signal reroll_shop_requested
signal buy_hen_plot_requested
signal open_hr_draft_requested
signal pick_hr_candidate_requested(choice_index: int)
signal close_hr_draft_requested
signal start_next_shift_requested
signal enter_overtime_requested
signal restart_run_requested
signal start_tutorial_run_requested
signal start_quick_run_requested
signal open_settings_requested
signal rooster_target_requested(worker_id: int)
signal swap_hen_requested(worker_id: int)
signal cycle_deck_requested(step: int)
signal use_memo_requested(slot_index: int)
signal buy_memo_requested
signal toggle_card_requested(card_index: int)
signal shred_claims_requested
signal move_relic_requested(relic_id: StringName, step: int)
signal skip_shift_requested
signal buy_stamp_requested
signal buy_policy_requested
signal buy_voucher_requested
signal open_pack_requested
signal pick_pack_requested(choice_index: int)
signal skip_pack_requested
signal hover_card_changed(card_index: int)

const Defs := preload("res://core/roguelike/tribute_run_defs.gd")
const RunState := preload("res://core/roguelike/tribute_run_state.gd")
const StampFx := preload("res://features/office/diegetic_stamp_fx.gd")
const CardArt := preload("res://features/roguelike/tribute_card_art.gd")
const CardFoilShader := preload("res://assets/shaders/card_foil_sheen.gdshader")
const CardHoverTiltShader := preload("res://assets/shaders/card_hover_tilt.gdshader")
const ScoreFireShader := preload("res://assets/shaders/score_fire_glow.gdshader")

static var _display_font: FontVariation

# Left Walnut Scoreboard Column
var _left_board: PanelContainer
var _shift_badge_label: Label
var _boss_strip_label: Label
var _quota_ghost_bar: ProgressBar
var _quota_bar: ProgressBar
var _quota_bar_fill: StyleBoxFlat
var _quota_value_label: Label
var _hand_combo_label: Label
var _hand_levels_btn: Button
var _chips_pill: PanelContainer
var _chips_label: Label
var _mult_pill: PanelContainer
var _mult_label: Label
var _score_fire_rect: ColorRect
var _score_fire_mat: ShaderMaterial
var _bells_pill: PanelContainer
var _bells_label: Label
var _shreds_pill: PanelContainer
var _shreds_label: Label
var _combo_ticker_label: Label
var _skip_shift_btn: Button
var _memo_btns: Array[Button] = []
var _whiteout_armed_pill: PanelContainer

# Embedded Perch Polaroid in Left Column
var _perch_portrait_tex: TextureRect
var _perch_portrait_box: StyleBoxFlat
var _perch_title_lbl: Label
var _perch_sub_lbl: Label
var _perch_aim_btn: Button
var _perch_cof_btn: Button
var _perch_rest_btn: Button
var _perch_swap_btn: Button
var _perch_recruit_btn: Button
var _inspected_worker_id: int = 0

# Hand Levels Popover
var _hand_levels_popup: PanelContainer
var _hand_levels_open: bool = false
var _hand_levels_body: Label

# Frameless Top-Right Floating Relic Shelf
var _relic_shelf_panel: Control
var _relic_shelf_slots: Array[Dictionary] = []

# Frameless Bottom-Right Curved 8-Card Ivory Fan & Tactile Controls
var _hand_fan_root: Control
var _hand_card_widgets: Array[Dictionary] = []
var _tether_layer: Control
var _desk_tether_pills: Array[PanelContainer] = []
var _desk_tether_labels: Array[Label] = []
var _tether_arcs: Array[Dictionary] = []
var _hovered_card_index: int = -1

var _right_controls_root: Control
var _deck_count_pill: PanelContainer
var _deck_count_label: Label
var _hover_card_preview: PanelContainer
var _hover_card_title: Label
var _hover_card_body: Label
var _shred_btn: Button
var _shoo_fox_btn: Button
var _coffee_quick_btn: Button
var _rest_quick_btn: Button
var _claim_reward_btn: Button
var _ring_bell_btn: Button

# Optional [V] Roster Drawer (kept persistent)
var _dock: PanelContainer
var _dock_open: bool = false
var _active_tab: StringName = &"flock"
var _tab_buttons: Dictionary = {}
var _flock_page: VBoxContainer
var _flock_list: VBoxContainer
var _flock_row_widgets: Dictionary = {}
var _recruit_dock_btn: Button
var _rooster_status_lbl: Label
var _relics_page: VBoxContainer
var _relics_list: VBoxContainer
var _relic_empty_lbl: Label
var _relic_row_widgets: Dictionary = {}
var _run_page: VBoxContainer
var _run_stats_label: Label

# Modals (Shop, 1-of-3 HR Candidate Draft, Victory/Game Over)
var _modal_scrim: ColorRect
var _shop_panel: PanelContainer
var _shop_header_title: Label
var _shop_settlement_label: Label
var _shop_farmer_slide_label: Label
var _shop_next_warning_label: Label
var _shop_bank_label: Label
var _shop_cards_row: HBoxContainer
var _shop_card_widgets: Array[Dictionary] = []
var _shop_recruit_btn: Button
var _shop_buy_memo_btn: Button
var _shop_buy_stamp_btn: Button
var _shop_buy_policy_btn: Button
var _shop_open_pack_btn: Button
var _shop_buy_voucher_btn: Button
var _shop_reroll_btn: Button
var _shop_next_shift_btn: Button

var _hr_draft_panel: PanelContainer
var _hr_candidate_widgets: Array[Dictionary] = []

var _pack_panel: PanelContainer
var _pack_title_lbl: Label
var _pack_sub_lbl: Label
var _pack_choice_widgets: Array[Dictionary] = []

var _end_panel: PanelContainer
var _end_title_label: Label
var _end_subtitle_label: Label
var _end_stats_label: Label
var _end_overtime_btn: Button
var _end_restart_btn: Button

var _main_menu_scrim: ColorRect
var _main_menu_open: bool = false
var _run_started_once: bool = false
var _menu_resume_btn: Button
var _menu_tutorial_btn: Button
var _menu_play_btn: Button
var _menu_deck_box: PanelContainer
var _menu_deck_title_lbl: Label
var _menu_deck_desc_lbl: Label

var _tutorial_card: PanelContainer
var _tutorial_step: int = 0
var _tutorial_portrait_tex: TextureRect
var _tutorial_step_badge: Label
var _tutorial_title_lbl: Label
var _tutorial_body_lbl: Label
var _tutorial_prompt_lbl: Label
var _tutorial_next_btn: Button

var _floating_layer: Control
var _swap_source_worker_id: int = -1
var _last_refresh_sig: String = ""
var _button_style_cache: Dictionary = {}


static func display_font() -> FontVariation:
	if _display_font == null:
		var sys := SystemFont.new()
		sys.font_names = PackedStringArray(["Bahnschrift", "Trebuchet MS", "Segoe UI", "Verdana", "DejaVu Sans"])
		sys.font_weight = 800
		_display_font = FontVariation.new()
		_display_font.base_font = sys
		_display_font.variation_embolden = 0.16
		_display_font.spacing_glyph = 1
	return _display_font


func _ready() -> void:
	name = "TributeRunHud"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_tether_layer = Control.new()
	_tether_layer.name = "DeskCardTetherLayer"
	_tether_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tether_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tether_layer.z_index = 18
	_tether_layer.draw.connect(_draw_tether_layer)
	add_child(_tether_layer)
	for d_i in 6:
		var t_pill := PanelContainer.new()
		t_pill.visible = false
		t_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t_pill.add_theme_stylebox_override("panel", _make_box(Color("1c1610"), Color("e8b64c"), 0.96, 8.0, 3.0, 2, 7, 4))
		var t_lbl := Label.new()
		t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t_lbl.add_theme_font_override("font", display_font())
		t_lbl.add_theme_font_size_override("font_size", 10)
		t_lbl.add_theme_color_override("font_color", Color("fff7e0"))
		t_pill.add_child(t_lbl)
		_tether_layer.add_child(t_pill)
		_desk_tether_pills.append(t_pill)
		_desk_tether_labels.append(t_lbl)

	_floating_layer = Control.new()
	_floating_layer.name = "TributeFloatingPopups"
	_floating_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_floating_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floating_layer.z_index = 38
	add_child(_floating_layer)

	_build_left_scoreboard()
	_build_hand_levels_popover()
	_build_relic_shelf()
	_build_fanned_ivory_hand_and_controls()
	_build_tactical_dock()
	_build_tutorial_coach()
	_build_modal_layer()
	_build_main_menu_layer()


func open_main_menu(can_resume: bool) -> void:
	_main_menu_open = true
	_run_started_once = can_resume
	_last_refresh_sig = ""
	if _main_menu_scrim != null:
		_main_menu_scrim.visible = true
	if _menu_resume_btn != null:
		_menu_resume_btn.visible = can_resume
	if _left_board != null:
		_left_board.visible = false
	if _hand_fan_root != null:
		_hand_fan_root.visible = false
	if _right_controls_root != null:
		_right_controls_root.visible = false
	if _relic_shelf_panel != null:
		_relic_shelf_panel.visible = false
	if _tether_layer != null:
		_tether_layer.visible = false
	if _dock != null:
		_dock.visible = false
	if _tutorial_card != null:
		_tutorial_card.visible = false


func close_main_menu() -> void:
	_main_menu_open = false
	_run_started_once = true
	_last_refresh_sig = ""
	if _main_menu_scrim != null:
		_main_menu_scrim.visible = false
	if _left_board != null:
		_left_board.visible = true
	if _tether_layer != null:
		_tether_layer.visible = true
	if _dock != null:
		_dock.visible = _dock_open


func is_main_menu_open() -> bool:
	return _main_menu_open


func begin_tutorial() -> void:
	close_main_menu()
	_dock_open = false
	if _dock != null:
		_dock.visible = false
	_select_tab(&"flock")
	_tutorial_step = 1
	_last_refresh_sig = ""


func skip_tutorial() -> void:
	_tutorial_step = 0
	if _tutorial_card != null:
		_tutorial_card.visible = false
	_last_refresh_sig = ""


func tutorial_step() -> int:
	return _tutorial_step


func set_dock_open(open: bool) -> void:
	_dock_open = open
	if _dock != null:
		_dock.visible = _dock_open and (not _main_menu_open)
	_last_refresh_sig = ""


func is_dock_open() -> bool:
	return _dock_open


func is_modal_open() -> bool:
	return _main_menu_open or (_modal_scrim != null and _modal_scrim.visible)


func set_swap_source_worker_id(wid: int) -> void:
	if _swap_source_worker_id == wid:
		return
	_swap_source_worker_id = wid
	_last_refresh_sig = ""


func set_inspected_worker_id(wid: int) -> void:
	if wid < 0 or _inspected_worker_id == wid:
		return
	_inspected_worker_id = wid
	_last_refresh_sig = ""


func set_live_tumblers(chips_val: int, mult_val: float, fire_intensity: float = 0.0) -> void:
	if _chips_label != null:
		_chips_label.text = "%d" % chips_val
	if _mult_label != null:
		_mult_label.text = "×%.2f" % mult_val
	if _score_fire_mat != null:
		_score_fire_mat.set_shader_parameter("intensity", clampf(fire_intensity, 0.0, 1.35))


func play_stamp(stamp_text: String, ink_color: Color = Color("ffd86b"), y_ratio: float = 0.22, reduced_motion: bool = false) -> void:
	if _floating_layer == null:
		return
	var vp := get_viewport_rect().size
	var x_ratio := 0.62 if _modal_scrim != null and _modal_scrim.visible else 0.56
	StampFx.play_stamp_slam(_floating_layer, stamp_text, ink_color, Vector2(vp.x * x_ratio, vp.y * y_ratio), reduced_motion)


func set_hovered_card_index(idx: int) -> void:
	if _hovered_card_index == idx:
		return
	_hovered_card_index = idx
	if _tether_layer != null:
		_tether_layer.queue_redraw()


func pulse_active_cascade_card(
	cascade_idx: int,
	camera: Camera3D,
	desk_world: Vector3,
	accent_color: Color,
	reduced_motion: bool = false,
) -> void:
	if reduced_motion or camera == null or not is_instance_valid(camera) or _floating_layer == null:
		return
	if camera.is_position_behind(desk_world):
		return
	var dst_pt := camera.unproject_position(desk_world + Vector3(0.0, 0.85, 0.0))
	var ring := PanelContainer.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.custom_minimum_size = Vector2(68.0, 68.0)
	ring.size = Vector2(68.0, 68.0)
	ring.pivot_offset = Vector2(34.0, 34.0)
	var ring_style := StyleBoxFlat.new()
	ring_style.bg_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.16)
	ring_style.border_color = accent_color.lightened(0.22)
	ring_style.set_border_width_all(3)
	ring_style.set_corner_radius_all(34)
	ring.add_theme_stylebox_override("panel", ring_style)
	_floating_layer.add_child(ring)
	ring.position = dst_pt - Vector2(34.0, 34.0)
	ring.scale = Vector2.ONE * 0.45
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "scale", Vector2.ONE * 1.65, 0.34)
	tw.parallel().tween_property(ring, "modulate:a", 0.0, 0.34)
	tw.tween_callback(ring.queue_free)
	if cascade_idx >= 0 and cascade_idx < _desk_tether_pills.size():
		var t_pill := _desk_tether_pills[cascade_idx]
		if t_pill != null and t_pill.visible:
			t_pill.pivot_offset = t_pill.size * 0.5
			t_pill.scale = Vector2.ONE * 1.22
			var p_tw := create_tween()
			p_tw.tween_property(t_pill, "scale", Vector2.ONE, 0.22)


func animate_played_cards_to_desks(camera: Camera3D, desk_world_positions: Array[Vector3], reduced_motion: bool = false) -> void:
	if reduced_motion or camera == null or not is_instance_valid(camera) or _floating_layer == null:
		return
	var selected_btns: Array[Control] = []
	var selected_texs: Array[Texture2D] = []
	for cw in _hand_card_widgets:
		var btn := cw["btn"] as Button
		if btn.visible and bool(cw.get("is_selected", false)):
			selected_btns.append(btn)
			selected_texs.append((cw["face_tex"] as TextureRect).texture)
	for idx in mini(selected_btns.size(), desk_world_positions.size()):
		var src_pos := selected_btns[idx].global_position + Vector2(12.0, 6.0)
		var dst_world := desk_world_positions[idx]
		if camera.is_position_behind(dst_world):
			continue
		var dst_pos := camera.unproject_position(dst_world) - Vector2(32.0, 44.0)
		var flyer := TextureRect.new()
		flyer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		flyer.texture = selected_texs[idx]
		flyer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		flyer.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		flyer.custom_minimum_size = Vector2(64.0, 90.0)
		flyer.size = Vector2(64.0, 90.0)
		flyer.pivot_offset = Vector2(32.0, 45.0)
		_floating_layer.add_child(flyer)
		flyer.position = src_pos
		flyer.rotation_degrees = -8.0 + float(idx) * 5.0
		var tw := create_tween()
		tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(flyer, "position", dst_pos, 0.24).set_delay(float(idx) * 0.04)
		tw.parallel().tween_property(flyer, "scale", Vector2(0.72, 0.72), 0.24).set_delay(float(idx) * 0.04)
		tw.tween_property(flyer, "scale", Vector2(1.08, 0.86), 0.07)
		tw.tween_property(flyer, "modulate:a", 0.0, 0.14)
		tw.tween_callback(flyer.queue_free)


func _draw_tether_layer() -> void:
	if _tether_layer == null or _tether_arcs.is_empty():
		return
	for arc_val in _tether_arcs:
		var arc: Dictionary = arc_val as Dictionary
		var p0 := arc.get("p0", Vector2.ZERO) as Vector2
		var p2 := arc.get("p2", Vector2.ZERO) as Vector2
		var col := arc.get("col", Color("ffd86b")) as Color
		var is_ghost := bool(arc.get("ghost", false))
		var mid := (p0 + p2) * 0.5
		var lift := clampf(p0.distance_to(p2) * 0.22, 32.0, 88.0)
		var p1 := mid + Vector2(0.0, -lift)
		var pts := PackedVector2Array()
		var segs := 18
		for s in (segs + 1):
			var t := float(s) / float(segs)
			var omt := 1.0 - t
			pts.append(omt * omt * p0 + 2.0 * omt * t * p1 + t * t * p2)
		if is_ghost:
			for s in range(0, segs, 2):
				_tether_layer.draw_line(pts[s], pts[s + 1], Color(col.r, col.g, col.b, 0.55), 2.4, true)
			_tether_layer.draw_circle(p2, 5.5, Color(col.r, col.g, col.b, 0.65))
		else:
			_tether_layer.draw_polyline(pts, Color(col.r, col.g, col.b, 0.24), 7.5, true)
			_tether_layer.draw_polyline(pts, Color(col.r, col.g, col.b, 0.92), 2.8, true)
			_tether_layer.draw_polyline(pts, Color(1.0, 0.98, 0.90, 0.55), 1.1, true)
			_tether_layer.draw_circle(p0, 4.5, col.lightened(0.25))
			_tether_layer.draw_circle(p2, 6.0, Color(0.10, 0.08, 0.06, 0.88))
			_tether_layer.draw_arc(p2, 6.5, 0.0, TAU, 20, col.lightened(0.22), 2.2, true)


func sync_world_card_tethers(camera: Camera3D, office: Node, run_state: TributeRunState, sim: Object) -> void:
	if _tether_layer == null:
		return
	_tether_arcs.clear()
	var can_plan := (
		(not _main_menu_open)
		and run_state != null
		and sim != null
		and run_state.phase == RunState.Phase.PLANNING
		and camera != null
		and is_instance_valid(camera)
		and office != null
	)
	if not can_plan:
		for p in _desk_tether_pills:
			p.visible = false
		_tether_layer.queue_redraw()
		return
	var ordered: Array[ChickenState] = []
	for w_val in sim.workers:
		var w := w_val as ChickenState
		if w != null and w.employed:
			ordered.append(w)
	ordered.sort_custom(func(a: ChickenState, b: ChickenState) -> bool: return a.desk_index < b.desk_index)
	if ordered.is_empty():
		for p in _desk_tether_pills:
			p.visible = false
		_tether_layer.queue_redraw()
		return

	var has_selected := not run_state.selected_card_uids.is_empty()
	var est := run_state.estimate_selected_hand_score(sim) if has_selected else {}
	var matched_map: Dictionary = est.get("matched_by_worker", {}) as Dictionary
	var est_map: Dictionary = est.get("est_by_worker", {}) as Dictionary

	# Position front-apron Suit & Projected Score badges cleanly below each Chicken!
	var worker_pill_centers: Dictionary = {}
	for i in _desk_tether_pills.size():
		var pill := _desk_tether_pills[i]
		if not has_selected or i >= ordered.size():
			pill.visible = false
			continue
		var w := ordered[i]
		var w_pos: Vector3 = (office.call("desk_world_position", w.desk_index) as Vector3) + Vector3(0.18, 0.34, 0.72)
		if camera.is_position_behind(w_pos):
			pill.visible = false
			continue
		var arch: Dictionary = Defs.HEN_ARCHETYPES.get(w.id, {}) as Dictionary
		var w_col := Color(String(arch.get("color", "f0a824")))
		var m_cnt := int(matched_map.get(w.id, 0))
		var w_pts := int(est_map.get(w.id, 25))
		var suit_lbl := String(arch.get("suit_label", "SUIT"))
		pill.visible = true
		if m_cnt > 0:
			pill.add_theme_stylebox_override("panel", _make_box(Color("1c1610"), w_col.lightened(0.15), 0.98, 8.0, 3.0, 2, 7, 4))
			_desk_tether_labels[i].text = "★ %s ×%d!  ~+%d PTS" % [suit_lbl, m_cnt, w_pts]
			_desk_tether_labels[i].add_theme_color_override("font_color", w_col.lightened(0.35))
		else:
			pill.add_theme_stylebox_override("panel", _make_box(Color("18201d"), Color("5a7a6e"), 0.92, 7.0, 2.0, 1, 6, 2))
			_desk_tether_labels[i].text = "%s · ~+%d PTS" % [w.display_name.to_upper(), w_pts]
			_desk_tether_labels[i].add_theme_color_override("font_color", Color("cfe6dc"))
		var sp := camera.unproject_position(w_pos)
		var pill_pos := Vector2(clampf(sp.x - 74.0, 264.0, 1060.0), clampf(sp.y + 20.0, 96.0, 518.0))
		pill.position = pill_pos
		worker_pill_centers[w.id] = pill_pos + Vector2(74.0, 10.0)

	# Draw automatic Color-Matched Bezier Tethers from each selected card to matching Suit Chickens!
	if has_selected:
		for h_i in mini(run_state.current_hand.size(), _hand_card_widgets.size()):
			var hc: Dictionary = run_state.current_hand[h_i] as Dictionary
			if not bool(hc.get("selected", false)):
				continue
			var cw: Dictionary = _hand_card_widgets[h_i] as Dictionary
			var btn := cw["btn"] as Button
			if not btn.visible:
				continue
			var c_suit := StringName(hc.get("suit", &"gold_yolk"))
			var is_wild := StringName(hc.get("enhancement", &"")) == &"wild"
			var s_def: Dictionary = Defs.CLAIM_SUITS.get(c_suit, Defs.CLAIM_SUITS[&"gold_yolk"]) as Dictionary
			var s_col := Color("c57aff") if is_wild else Color(String(s_def.get("card_accent", "f0a824")))
			var p0 := btn.global_position + Vector2(btn.size.x * 0.5, 8.0)
			for w in ordered:
				if (is_wild or TributeRunState.suit_for_worker_id(w.id) == c_suit) and worker_pill_centers.has(w.id):
					_tether_arcs.append({
						"p0": p0,
						"p2": worker_pill_centers[w.id],
						"col": s_col,
						"ghost": false,
					})

	# Hovering ANY unselected card previews dotted Suit-Match arcs to Chickens of that Suit!
	if (
		_hovered_card_index >= 0
		and _hovered_card_index < run_state.current_hand.size()
		and _hovered_card_index < _hand_card_widgets.size()
	):
		var h_card: Dictionary = run_state.current_hand[_hovered_card_index] as Dictionary
		if not bool(h_card.get("selected", false)):
			var hs_id := StringName(h_card.get("suit", &"gold_yolk"))
			var h_wild := StringName(h_card.get("enhancement", &"")) == &"wild"
			var hs_def: Dictionary = Defs.CLAIM_SUITS.get(hs_id, Defs.CLAIM_SUITS[&"gold_yolk"]) as Dictionary
			var hs_col := Color("c57aff") if h_wild else Color(String(hs_def.get("card_accent", "f0a824")))
			var h_btn := _hand_card_widgets[_hovered_card_index]["btn"] as Button
			var hp0 := h_btn.global_position + Vector2(h_btn.size.x * 0.5, 8.0)
			for hw in ordered:
				if h_wild or TributeRunState.suit_for_worker_id(hw.id) == hs_id:
					var hw_pos: Vector3 = (office.call("desk_world_position", hw.desk_index) as Vector3) + Vector3(0.18, 0.34, 0.72)
					if not camera.is_position_behind(hw_pos):
						_tether_arcs.append({
							"p0": hp0,
							"p2": camera.unproject_position(hw_pos),
							"col": hs_col,
							"ghost": true,
						})
	_tether_layer.queue_redraw()


func pulse_relic_card(relic_id: StringName, popup_tag: String = "", reduced_motion: bool = false) -> void:
	for slot in _relic_shelf_slots:
		var card := slot["card"] as PanelContainer
		if not card.visible or StringName(slot.get("relic_id", &"")) != relic_id:
			continue
		if not reduced_motion:
			card.pivot_offset = card.size * 0.5
			card.scale = Vector2.ONE * 1.24
			var tw := create_tween()
			tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(card, "scale", Vector2.ONE, 0.24)
		if not popup_tag.is_empty() and _floating_layer != null:
			var g_pos := card.global_position + Vector2(card.size.x * 0.5 - 42.0, card.size.y + 4.0)
			var pill := PanelContainer.new()
			pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pill.add_theme_stylebox_override("panel", _make_box(Color("2b1628"), Color("ff80d5"), 0.98, 8.0, 3.0, 2, 6, 4))
			var lbl := Label.new()
			lbl.text = popup_tag
			lbl.add_theme_font_override("font", display_font())
			lbl.add_theme_font_size_override("font_size", 13)
			lbl.add_theme_color_override("font_color", Color("fff0fb"))
			pill.add_child(lbl)
			_floating_layer.add_child(pill)
			pill.position = g_pos
			pill.scale = Vector2.ONE * 1.18
			var p_tw := create_tween()
			p_tw.tween_property(pill, "position", g_pos + Vector2(0.0, 22.0), 0.72)
			p_tw.parallel().tween_property(pill, "scale", Vector2.ONE, 0.18)
			p_tw.parallel().tween_property(pill, "modulate:a", 0.0, 0.72).set_delay(0.28)
			p_tw.tween_callback(pill.queue_free)
		break


func pulse_quota_hit(big_hit: bool = false, reduced_motion: bool = false) -> void:
	if _quota_bar == null or reduced_motion:
		return
	if _quota_bar_fill != null:
		var prev_col := _quota_bar_fill.bg_color
		_quota_bar_fill.bg_color = Color("fff3a8") if big_hit else Color("aaf7ce")
		var c_tw := create_tween()
		c_tw.tween_property(_quota_bar_fill, "bg_color", prev_col, 0.22)
	if _chips_pill != null:
		_chips_pill.pivot_offset = _chips_pill.size * 0.5
		_chips_pill.scale = Vector2.ONE * (1.14 if big_hit else 1.07)
		var ch_tw := create_tween()
		ch_tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		ch_tw.tween_property(_chips_pill, "scale", Vector2.ONE, 0.18)
	if _mult_pill != null:
		_mult_pill.pivot_offset = _mult_pill.size * 0.5
		_mult_pill.scale = Vector2.ONE * (1.18 if big_hit else 1.09)
		var m_tw := create_tween()
		m_tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		m_tw.tween_property(_mult_pill, "scale", Vector2.ONE, 0.20)


func spawn_world_combo_popup(
	camera: Camera3D,
	world_pos: Vector3,
	text: String,
	color: Color,
	big: bool = false,
	scale_boost: float = 1.0,
) -> void:
	if camera == null or not is_instance_valid(camera) or camera.is_position_behind(world_pos):
		return
	var vp_w := get_viewport_rect().size.x
	var screen_pt := camera.unproject_position(world_pos)
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", _make_box(Color("1c1510"), color, 0.96, 9.0, 4.0, 2, 7, 4))
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = text
	lbl.add_theme_font_override("font", display_font())
	var base_font := 15 if big else 12
	lbl.add_theme_font_size_override("font_size", clampi(roundi(float(base_font) * scale_boost), 12, 22))
	lbl.add_theme_color_override("font_color", color)
	pill.add_child(lbl)
	_floating_layer.add_child(pill)
	var right_margin := 685.0 if (_dock != null and _dock.visible) else 280.0
	var px := clampf(screen_pt.x - 84.0, 264.0, maxf(270.0, vp_w - right_margin))
	pill.position = Vector2(px, clampf(screen_pt.y - 26.0, 54.0, 520.0))
	pill.scale = Vector2.ONE * ((1.20 if big else 1.0) * clampf(scale_boost, 1.0, 1.35))
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(pill, "position", pill.position + Vector2(0.0, -56.0), 1.18)
	tw.parallel().tween_property(pill, "scale", Vector2.ONE, 0.26)
	tw.parallel().tween_property(pill, "modulate:a", 0.0, 1.18).set_delay(0.42)
	tw.tween_callback(pill.queue_free)


func _compute_refresh_sig(run_state: TributeRunState, sim: Object, resolving_bell: bool, fox_lurking: bool) -> String:
	var parts: Array[String] = [
		str(_main_menu_open),
		str(_tutorial_step),
		str(_hand_levels_open),
		str(run_state.hr_draft_open),
		str(run_state.booster_pack_open),
		str(run_state.claim_deck.size()),
		str(int(run_state.phase)),
		str(run_state.shift_number),
		str(run_state.quota_pts),
		str(run_state.quota_target_pts),
		str(run_state.bells_left),
		str(run_state.bells_max),
		"%.2f" % run_state.shift_mult,
		str(run_state.fever_active),
		str(int(sim.revenue_cents)),
		str(run_state.pinned_rooster_worker_id),
		str(resolving_bell),
		str(fox_lurking),
		str(run_state.free_couch_rests_left),
		str(run_state.reroll_count_this_shop),
		str(run_state.kintsugi_perm_pts),
		str(_swap_source_worker_id),
		str(_inspected_worker_id),
		str(run_state.shreds_left),
		String(run_state.selected_deck_id),
		str(run_state.whiteout_armed_this_bell),
		String(run_state.skip_shift_tag.get("id", &"")),
		run_state.last_combo_headline,
	]
	for uid in run_state.selected_card_uids:
		parts.append("su:%d" % uid)
	for c in run_state.current_hand:
		parts.append("ch:%d:%s:%d:%s:%s:%s:%s" % [
			int(c.get("uid", 0)),
			String(c.get("suit", &"")),
			int(c.get("rank", 0)),
			String(c.get("seal", &"")),
			String(c.get("in_tray", &"")),
			String(c.get("enhancement", &"")),
			"1" if bool(c.get("selected", false)) else "0",
		])
	if not run_state.shop_pack_offer.is_empty():
		parts.append("pk:%s:%s" % [String(run_state.shop_pack_offer.get("id", &"")), "1" if bool(run_state.shop_pack_offer.get("sold", false)) else "0"])
	if not run_state.shop_voucher_offer.is_empty():
		parts.append("vo:%s:%s" % [String(run_state.shop_voucher_offer.get("id", &"")), "1" if bool(run_state.shop_voucher_offer.get("sold", false)) else "0"])
	for h_id in Defs.BUREAU_HAND_ORDER:
		parts.append("hl:%d" % int(run_state.hand_levels.get(h_id, 1)))
	for ro_id in run_state.relic_order:
		parts.append("ro:%s" % String(ro_id))
	for m_id in run_state.pocket_memos:
		parts.append("pm:%s" % String(m_id))
	if not run_state.shop_memo_offer.is_empty():
		parts.append("sm:%s:%s" % [
			String(run_state.shop_memo_offer.get("id", &"")),
			"1" if bool(run_state.shop_memo_offer.get("sold", false)) else "0",
		])
	if not run_state.shop_stamp_offer.is_empty():
		parts.append("st:%s:%s" % [
			String(run_state.shop_stamp_offer.get("id", &"")),
			"1" if bool(run_state.shop_stamp_offer.get("sold", false)) else "0",
		])
	if not run_state.shop_policy_offer.is_empty():
		parts.append("po:%s:%s" % [
			String(run_state.shop_policy_offer.get("hand_id", &"")),
			"1" if bool(run_state.shop_policy_offer.get("sold", false)) else "0",
		])
	for w_val in sim.workers:
		var w := w_val as ChickenState
		if w != null:
			parts.append("%d:%d:%s:%d:%s:%s" % [
				w.id,
				w.desk_index,
				"1" if w.employed else "0",
				roundi(w.stress),
				"1" if run_state.espresso_charged_workers.has(w.id) else "0",
				String(run_state.worker_traits.get(w.id, &"")),
			])
	for r_id in run_state.owned_relics.keys():
		parts.append("%s=%d" % [String(r_id), int(run_state.owned_relics[r_id])])
	for offer in run_state.shop_offers:
		parts.append("%s:%s:%d" % [
			String(offer.get("id", &"")),
			"1" if bool(offer.get("sold", false)) else "0",
			int(offer.get("owned", 0)),
		])
	return "|".join(parts)


func refresh(run_state: TributeRunState, sim: Object, resolving_bell: bool, fox_lurking: bool) -> void:
	if run_state == null or sim == null:
		return

	if _tutorial_step > 0 and not _main_menu_open:
		if run_state.phase not in [RunState.Phase.PLANNING, RunState.Phase.RESOLVING_BELL]:
			_tutorial_step = 0
		elif _tutorial_step == 1 and run_state.pinned_rooster_worker_id == 1:
			_tutorial_step = 2
		elif _tutorial_step == 2 and not run_state.espresso_charged_workers.is_empty():
			_tutorial_step = 3
		elif _tutorial_step == 3 and run_state.bells_left < run_state.bells_max and not resolving_bell:
			_tutorial_step = 4
		elif _tutorial_step == 4 and run_state.bells_left <= run_state.bells_max - 2 and not resolving_bell:
			_tutorial_step = 0

	var sig := _compute_refresh_sig(run_state, sim, resolving_bell, fox_lurking)
	if sig == _last_refresh_sig:
		return
	_last_refresh_sig = sig

	if _main_menu_scrim != null:
		_main_menu_scrim.visible = _main_menu_open
	if _menu_resume_btn != null:
		_menu_resume_btn.visible = _run_started_once
	if _menu_deck_title_lbl != null:
		var d_def: Dictionary = Defs.STARTER_DECKS.get(run_state.selected_deck_id, Defs.STARTER_DECKS[&"standard_coop"]) as Dictionary
		var d_col := Color(String(d_def.get("color", "f4d37d")))
		_menu_deck_title_lbl.text = "%s  ·  [%s]" % [String(d_def.get("title", "")), String(d_def.get("badge", ""))]
		_menu_deck_title_lbl.add_theme_color_override("font_color", d_col)
		if _menu_deck_desc_lbl != null:
			_menu_deck_desc_lbl.text = String(d_def.get("summary", ""))
		if _menu_deck_box != null:
			_menu_deck_box.add_theme_stylebox_override("panel", _make_box(Color("1e1813"), d_col, 0.96, 10.0, 6.0, 2, 8))
	if _main_menu_open:
		_left_board.visible = false
		_hand_fan_root.visible = false
		_right_controls_root.visible = false
		_relic_shelf_panel.visible = false
		_hand_levels_popup.visible = false
		_dock.visible = false
		_tutorial_card.visible = false
		_modal_scrim.visible = false
		return

	_left_board.visible = true
	_dock.visible = _dock_open
	_hand_levels_popup.visible = _hand_levels_open

	var bank_cents := int(sim.revenue_cents)
	var boss := Defs.boss_audit_for_shift(run_state.shift_number)
	var is_boss := not boss.is_empty()
	var act_num := Defs.act_number_for_shift(run_state.shift_number)

	# 1. Left Walnut & Brass Scoreboard Column
	if is_boss:
		_shift_badge_label.text = "★ BOSS AUDIT · SHIFT %d" % run_state.shift_number
		_shift_badge_label.add_theme_color_override("font_color", Color(String(boss.get("banner_color", "f0b942"))))
		_boss_strip_label.visible = true
		_boss_strip_label.text = String(boss.get("subtitle", ""))
	else:
		var act_tag := "OVERTIME" if run_state.endless_overtime else ("ACT %s" % ["I", "II", "III", "IV"][clampi(act_num - 1, 0, 3)])
		_shift_badge_label.text = "%s  ·  SHIFT %d%s" % [act_tag, run_state.shift_number, "" if run_state.endless_overtime else " / 9"]
		_shift_badge_label.add_theme_color_override("font_color", Color("ffd97d"))
		_boss_strip_label.visible = false

	var tgt := maxi(10, run_state.quota_target_pts)
	var cur := run_state.quota_pts
	var met := cur >= tgt
	var hand_eval := run_state.evaluate_selected_hand()
	var none_sel := bool(hand_eval.get("none_selected", true))
	var h_lvl := int(hand_eval.get("level", 1))
	var score_est := run_state.estimate_selected_hand_score(sim) if not none_sel else {}
	var proj_pts := int(score_est.get("est_pts", 0))

	if _quota_ghost_bar != null:
		_quota_ghost_bar.max_value = float(tgt)
		_quota_ghost_bar.value = float(mini(tgt, cur + proj_pts)) if (not none_sel and not resolving_bell) else float(mini(cur, tgt))
	_quota_bar.max_value = float(tgt)
	_quota_bar.value = float(mini(cur, tgt))
	_quota_bar_fill.bg_color = Color("3ac486") if met else Color("e0962b")
	if not none_sel and not resolving_bell and proj_pts > 0 and not met:
		_quota_value_label.text = "%d (+~%d) / %d PTS" % [cur, proj_pts, tgt]
		_quota_value_label.add_theme_color_override("font_color", Color("9ef7c6") if (cur + proj_pts >= tgt) else Color("fff2b8"))
	else:
		_quota_value_label.text = "%d / %d PTS%s" % [cur, tgt, " ★" if met else ""]
		_quota_value_label.add_theme_color_override("font_color", Color("eafff2") if met else Color("fff8e6"))

	var est_chips := (0 if none_sel else int(hand_eval.get("chips", 0))) + 25 * maxi(1, _count_employed(sim))
	var est_mult := run_state.shift_mult + (0.0 if none_sel else float(hand_eval.get("mult_add", 0.0)))
	for hc in run_state.current_hand:
		if not bool(hc.get("selected", false)) and StringName(hc.get("in_tray", &"")) == &"steel_clip":
			est_mult *= 1.30
	if run_state.fever_active:
		est_mult *= 1.75

	if not resolving_bell:
		_chips_label.text = "%d" % est_chips
		_mult_label.text = "×%.2f" % est_mult
		_mult_pill.add_theme_stylebox_override(
			"panel",
			_make_box(Color("781c52") if run_state.fever_active else Color("8c241e"), Color("ff80df") if run_state.fever_active else Color("ff8870"), 0.98, 6.0, 4.0, 2, 8),
		)
		if _score_fire_mat != null:
			var fire_lvl := 1.05 if run_state.fever_active else (0.78 if (met or (not none_sel and cur + proj_pts >= tgt)) else 0.0)
			_score_fire_mat.set_shader_parameter("intensity", fire_lvl)

	if none_sel:
		_hand_combo_label.text = "PICK 1–5 CARDS BELOW"
		_hand_combo_label.add_theme_color_override("font_color", Color("e6cfa3"))
	else:
		var h_col := Color(String(hand_eval.get("color", "9ec4d1")))
		_hand_combo_label.text = "%s  Lv.%d" % [String(hand_eval.get("title", "HIGH CARD")), h_lvl]
		_hand_combo_label.add_theme_color_override("font_color", h_col)

	_bells_label.text = "HANDS\n%d / %d" % [run_state.bells_left, run_state.bells_max]
	_shreds_label.text = "DISCARDS\n%d / %d" % [run_state.shreds_left, run_state.shreds_max]

	if fox_lurking:
		_combo_ticker_label.text = "! FOX LURKING! Click Fox BEFORE Playing (+PTS) or lose 20%!"
		_combo_ticker_label.add_theme_color_override("font_color", Color("ffad66"))
	elif none_sel:
		_combo_ticker_label.text = "Match Card Colors to your Chickens' Rugs! Click a Chicken to send Boss (×2.0)!"
		_combo_ticker_label.add_theme_color_override("font_color", Color("dfd3be"))
	else:
		_combo_ticker_label.text = "%s · Est. ~+%d PTS across %d Chicken%s!" % [
			String(hand_eval.get("title", "HIGH CARD")),
			proj_pts,
			_count_employed(sim),
			"" if _count_employed(sim) == 1 else "s",
		]
		_combo_ticker_label.add_theme_color_override("font_color", Color("a8f0c2") if (met or cur + proj_pts >= tgt) else Color("ffe8a6"))

	var in_turn := run_state.phase in [RunState.Phase.PLANNING, RunState.Phase.RESOLVING_BELL]
	# Progressive Onboarding: hide Skip Tag & Starter Memos on Shift 1 (standard deck) so Turn 1 stays crystal clear!
	var advanced_shift := run_state.shift_number >= 2 or run_state.selected_deck_id != &"standard_coop"
	var show_skip := (
		advanced_shift
		and run_state.phase == RunState.Phase.PLANNING
		and (not resolving_bell)
		and run_state.bells_left == run_state.bells_max
		and (not run_state.skip_shift_tag.is_empty())
		and (not run_state.is_boss_shift())
	)
	_skip_shift_btn.visible = show_skip
	if show_skip:
		var sk_col := Color(String(run_state.skip_shift_tag.get("color", "ffd866")))
		_skip_shift_btn.text = String(run_state.skip_shift_tag.get("label", "SKIP SHIFT")).replace("SKIP SHIFT -> ", "SKIP -> ")
		_skip_shift_btn.tooltip_text = String(run_state.skip_shift_tag.get("tooltip", ""))
		_apply_button_colors(_skip_shift_btn, Color("382914"), sk_col, Color("fff8e0"))

	_whiteout_armed_pill.visible = in_turn and run_state.whiteout_armed_this_bell
	for m_idx in _memo_btns.size():
		var mb := _memo_btns[m_idx]
		if not in_turn or not advanced_shift or m_idx >= run_state.pocket_memos.size():
			mb.visible = false
			continue
		var m_id := run_state.pocket_memos[m_idx]
		var m_def: Dictionary = Defs.MEMO_DEFS.get(m_id, {}) as Dictionary
		var m_col := Color(String(m_def.get("color", "92e8a7")))
		mb.visible = true
		mb.disabled = resolving_bell
		mb.icon = CardArt.memo_texture(m_id)
		mb.text = String(m_def.get("short", "USE MEMO"))
		mb.tooltip_text = "%s — %s" % [String(m_def.get("title", "")), String(m_def.get("description", ""))]
		_apply_button_colors(mb, Color("292118"), m_col, Color("fff8eb"))

	# 2. Clean Balatro Bottom-Right Controls: ONLY [PLAY HAND] & [DISCARD] + Deck Count!
	var ready_to_claim := met and (not resolving_bell) and run_state.phase == RunState.Phase.PLANNING
	_right_controls_root.visible = in_turn
	if in_turn:
		_shoo_fox_btn.visible = fox_lurking and (not ready_to_claim)
		_shoo_fox_btn.disabled = resolving_bell
		_shoo_fox_btn.text = "SHOO FOX!"
		_apply_button_colors(_shoo_fox_btn, Color("5c2b14"), Color("ffab5e"), Color("fff2e0"))

		# Eliminate duplicate Coffee & Rest buttons from Bottom-Right (kept cleanly on Selected Chicken card / 3D props!)
		_coffee_quick_btn.visible = (_tutorial_step == 2)
		if _coffee_quick_btn.visible:
			var c_cost := run_state.coffee_cost_cents()
			var can_coffee := (not resolving_bell) and bank_cents >= c_cost
			_coffee_quick_btn.disabled = not can_coffee
			_coffee_quick_btn.text = ">> COFFEE ($%d) <<" % (c_cost / 100)
			_apply_button_colors(_coffee_quick_btn, Color("1f4552"), Color("ffe066"), Color("fff9d6"))
		_rest_quick_btn.visible = false

		var can_shred := (not resolving_bell) and (not ready_to_claim) and run_state.shreds_left > 0 and not none_sel
		_shred_btn.visible = not ready_to_claim
		_shred_btn.disabled = not can_shred
		_shred_btn.text = "DISCARD (%d)" % run_state.shreds_left
		_apply_button_colors(
			_shred_btn,
			Color("5c221c") if can_shred else Color("241d19"),
			Color("ff8d70") if can_shred else Color("4d423b"),
			Color("fff0eb") if can_shred else Color("8f837a"),
		)

		_claim_reward_btn.visible = ready_to_claim
		_claim_reward_btn.disabled = not ready_to_claim
		var bonus_dollars := (run_state.bells_left * Defs.UNUSED_BELL_BONUS_CENTS) / 100
		_claim_reward_btn.text = (
			"CASH OUT & SHOP (+$%d) [SPACE]" % bonus_dollars
			if bonus_dollars > 0 else
			"OPEN SHOP [SPACE]"
		)
		_apply_button_colors(_claim_reward_btn, Color("574114"), Color("ffd866"), Color("fff9e0"))

		if _deck_count_label != null:
			var deck_sz := run_state.claim_deck.size()
			_deck_count_label.text = "DECK %d" % deck_sz
			_deck_count_label.add_theme_color_override("font_color", Color("7ef2b3") if deck_sz != 36 else Color("f4e6c8"))

		var can_ring := (not resolving_bell) and run_state.phase == RunState.Phase.PLANNING and run_state.bells_left > 0 and (not none_sel)
		var tut_bell := _tutorial_step == 3 and can_ring
		_ring_bell_btn.disabled = not can_ring
		if resolving_bell:
			_ring_bell_btn.text = "SCORING..."
			_apply_button_colors(_ring_bell_btn, Color("2e3c28"), Color("a8d878"), Color("eefce0"))
		elif none_sel:
			_ring_bell_btn.text = "PICK 1–5 CARDS TO PLAY"
			_apply_button_colors(_ring_bell_btn, Color("2b231b"), Color("b8924f"), Color("ffe8ba"))
		elif ready_to_claim:
			_ring_bell_btn.text = "PLAY EXTRA HAND (%d)" % run_state.bells_left
			_apply_button_colors(_ring_bell_btn, Color("1f3c36"), Color("63c7b2"), Color("dffaf2"))
		else:
			var h_name := String(hand_eval.get("title", "HAND"))
			var b_txt := "PLAY %s · ~%d PTS" % [h_name, proj_pts]
			_ring_bell_btn.text = (">> %s <<" % b_txt) if tut_bell else b_txt
			_apply_button_colors(
				_ring_bell_btn,
				Color("1f6944") if not fox_lurking else Color("542d18"),
				Color("ffe066") if tut_bell else (Color("7ef2b3") if not fox_lurking else Color("ff9f59")),
				Color("f4fff8"),
			)

	_sync_hand_levels_popup(run_state)
	_sync_relic_shelf(run_state, resolving_bell)
	_sync_claim_hand(run_state, resolving_bell, in_turn)
	_sync_perch_inspector(run_state, sim, bank_cents, resolving_bell)
	_sync_dock_pages(run_state, sim, bank_cents, resolving_bell)
	_sync_tutorial_coach(run_state)
	_sync_modals(run_state, sim, bank_cents)


func _build_left_scoreboard() -> void:
	_left_board = PanelContainer.new()
	_left_board.name = "BalatroLeftScoreboard"
	_left_board.anchor_left = 0.0
	_left_board.anchor_right = 0.0
	_left_board.anchor_top = 0.0
	_left_board.anchor_bottom = 1.0
	_left_board.offset_left = 10.0
	_left_board.offset_right = 258.0
	_left_board.offset_top = 48.0
	_left_board.offset_bottom = -10.0
	_left_board.z_index = 24
	_left_board.add_theme_stylebox_override("panel", _make_box(Color("1c1612"), Color("d9a84e"), 0.96, 10.0, 9.0, 2, 12, 6))
	add_child(_left_board)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_left_board.add_child(vb)

	# 1. Shift & Boss Header Box
	var hdr_card := PanelContainer.new()
	hdr_card.add_theme_stylebox_override("panel", _make_box(Color("292019"), Color("8f6d38"), 0.98, 8.0, 5.0, 1, 8))
	vb.add_child(hdr_card)
	var hdr_v := VBoxContainer.new()
	hdr_v.add_theme_constant_override("separation", 2)
	hdr_card.add_child(hdr_v)

	_shift_badge_label = Label.new()
	_shift_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shift_badge_label.add_theme_font_override("font", display_font())
	_shift_badge_label.add_theme_font_size_override("font_size", 13)
	_shift_badge_label.add_theme_color_override("font_color", Color("ffd97d"))
	hdr_v.add_child(_shift_badge_label)

	_boss_strip_label = Label.new()
	_boss_strip_label.visible = false
	_boss_strip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_boss_strip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_strip_label.add_theme_font_size_override("font_size", 10)
	_boss_strip_label.add_theme_color_override("font_color", Color("ffbe73"))
	hdr_v.add_child(_boss_strip_label)

	# 2. Shift Quota Target & Ghost Preview Progress Bar
	var q_holder := Control.new()
	q_holder.custom_minimum_size = Vector2(0.0, 32.0)
	vb.add_child(q_holder)

	_quota_ghost_bar = ProgressBar.new()
	_quota_ghost_bar.name = "QuotaGhostPreviewBar"
	_quota_ghost_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_quota_ghost_bar.show_percentage = false
	var bar_bg := _make_box(Color("120e0b"), Color("6e5530"), 0.98, 0.0, 0.0, 2, 8)
	var ghost_fill := _make_box(Color("ffe27a"), Color("fff7cf"), 0.44, 0.0, 0.0, 0, 7)
	_quota_ghost_bar.add_theme_stylebox_override("background", bar_bg)
	_quota_ghost_bar.add_theme_stylebox_override("fill", ghost_fill)
	q_holder.add_child(_quota_ghost_bar)

	_quota_bar = ProgressBar.new()
	_quota_bar.name = "QuotaProgressBar"
	_quota_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_quota_bar.show_percentage = false
	var empty_bar_bg := StyleBoxEmpty.new()
	_quota_bar_fill = _make_box(Color("e0962b"), Color("ffe596"), 1.0, 0.0, 0.0, 0, 7)
	_quota_bar.add_theme_stylebox_override("background", empty_bar_bg)
	_quota_bar.add_theme_stylebox_override("fill", _quota_bar_fill)
	q_holder.add_child(_quota_bar)

	_quota_value_label = Label.new()
	_quota_value_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_quota_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quota_value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_quota_value_label.add_theme_font_override("font", display_font())
	_quota_value_label.add_theme_font_size_override("font_size", 14)
	_quota_value_label.add_theme_color_override("font_color", Color("fff8e6"))
	q_holder.add_child(_quota_value_label)

	# 3. Evaluated Hand Name + [LV.] Popout + Twin CHIPS × MULT Fire Box!
	var score_stage := PanelContainer.new()
	score_stage.add_theme_stylebox_override("panel", _make_box(Color("14100d"), Color("6b5335"), 0.98, 8.0, 6.0, 1, 9))
	vb.add_child(score_stage)
	var sc_v := VBoxContainer.new()
	sc_v.add_theme_constant_override("separation", 5)
	score_stage.add_child(sc_v)

	var h_row := HBoxContainer.new()
	h_row.add_theme_constant_override("separation", 4)
	sc_v.add_child(h_row)

	_hand_combo_label = Label.new()
	_hand_combo_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hand_combo_label.clip_text = true
	_hand_combo_label.add_theme_font_override("font", display_font())
	_hand_combo_label.add_theme_font_size_override("font_size", 12)
	_hand_combo_label.add_theme_color_override("font_color", Color("e6cfa3"))
	h_row.add_child(_hand_combo_label)

	_hand_levels_btn = Button.new()
	_hand_levels_btn.name = "HandLevelsReferenceButton"
	_hand_levels_btn.text = "HANDS"
	_hand_levels_btn.custom_minimum_size = Vector2(52.0, 20.0)
	_hand_levels_btn.add_theme_font_size_override("font_size", 9)
	_hand_levels_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_button_colors(_hand_levels_btn, Color("2e251d"), Color("b8924f"), Color("ffeac2"))
	_hand_levels_btn.pressed.connect(func() -> void:
		_hand_levels_open = not _hand_levels_open
		_last_refresh_sig = ""
	)
	h_row.add_child(_hand_levels_btn)

	var tumbler_wrap := Control.new()
	tumbler_wrap.custom_minimum_size = Vector2(0.0, 38.0)
	sc_v.add_child(tumbler_wrap)

	_score_fire_rect = ColorRect.new()
	_score_fire_rect.name = "ScoreFireOverlay"
	_score_fire_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_score_fire_rect.offset_left = -6.0
	_score_fire_rect.offset_right = 6.0
	_score_fire_rect.offset_top = -8.0
	_score_fire_rect.offset_bottom = 6.0
	_score_fire_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_score_fire_mat = ShaderMaterial.new()
	_score_fire_mat.shader = ScoreFireShader
	_score_fire_rect.material = _score_fire_mat
	tumbler_wrap.add_child(_score_fire_rect)

	var t_row := HBoxContainer.new()
	t_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	t_row.add_theme_constant_override("separation", 5)
	tumbler_wrap.add_child(t_row)

	_chips_pill = PanelContainer.new()
	_chips_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chips_pill.add_theme_stylebox_override("panel", _make_box(Color("144a8a"), Color("75cbff"), 0.98, 6.0, 4.0, 2, 8))
	t_row.add_child(_chips_pill)
	_chips_label = Label.new()
	_chips_label.text = "50"
	_chips_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chips_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_chips_label.add_theme_font_override("font", display_font())
	_chips_label.add_theme_font_size_override("font_size", 17)
	_chips_label.add_theme_color_override("font_color", Color("f2faff"))
	_chips_pill.add_child(_chips_label)

	var x_lbl := Label.new()
	x_lbl.text = "×"
	x_lbl.add_theme_font_override("font", display_font())
	x_lbl.add_theme_font_size_override("font_size", 17)
	x_lbl.add_theme_color_override("font_color", Color("ffd970"))
	t_row.add_child(x_lbl)

	_mult_pill = PanelContainer.new()
	_mult_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mult_pill.add_theme_stylebox_override("panel", _make_box(Color("8c241e"), Color("ff8870"), 0.98, 6.0, 4.0, 2, 8))
	t_row.add_child(_mult_pill)
	_mult_label = Label.new()
	_mult_label.text = "×1.00"
	_mult_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mult_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_mult_label.add_theme_font_override("font", display_font())
	_mult_label.add_theme_font_size_override("font_size", 17)
	_mult_label.add_theme_color_override("font_color", Color("fff4f0"))
	_mult_pill.add_child(_mult_label)

	# 4. Side-by-Side BELLS & SHREDS Counters
	var counters_row := HBoxContainer.new()
	counters_row.add_theme_constant_override("separation", 6)
	vb.add_child(counters_row)

	_bells_pill = PanelContainer.new()
	_bells_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bells_pill.add_theme_stylebox_override("panel", _make_box(Color("262015"), Color("e0b858"), 0.96, 6.0, 4.0, 2, 7))
	counters_row.add_child(_bells_pill)
	_bells_label = Label.new()
	_bells_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bells_label.add_theme_font_override("font", display_font())
	_bells_label.add_theme_font_size_override("font_size", 11)
	_bells_label.add_theme_color_override("font_color", Color("ffeaab"))
	_bells_pill.add_child(_bells_label)

	_shreds_pill = PanelContainer.new()
	_shreds_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shreds_pill.add_theme_stylebox_override("panel", _make_box(Color("2b1b18"), Color("e87d64"), 0.96, 6.0, 4.0, 2, 7))
	counters_row.add_child(_shreds_pill)
	_shreds_label = Label.new()
	_shreds_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shreds_label.add_theme_font_override("font", display_font())
	_shreds_label.add_theme_font_size_override("font_size", 11)
	_shreds_label.add_theme_color_override("font_color", Color("ffd8cf"))
	_shreds_pill.add_child(_shreds_label)

	# 5. Pocket Memos & Skip-Shift Tag
	for m_i in Defs.MAX_POCKET_MEMOS:
		var m_btn := Button.new()
		m_btn.name = "UseMemoButton_%d" % m_i
		m_btn.custom_minimum_size = Vector2(0.0, 28.0)
		m_btn.expand_icon = true
		m_btn.add_theme_font_size_override("font_size", 11)
		m_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		m_btn.pressed.connect(func() -> void: use_memo_requested.emit(m_i))
		vb.add_child(m_btn)
		_memo_btns.append(m_btn)

	_whiteout_armed_pill = PanelContainer.new()
	_whiteout_armed_pill.visible = false
	_whiteout_armed_pill.add_theme_stylebox_override("panel", _make_box(Color("3a3012"), Color("ffe066"), 0.96, 6.0, 2.0, 1, 6))
	var wo_lbl := Label.new()
	wo_lbl.text = "★ 24K WHITE-OUT ARMED"
	wo_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wo_lbl.add_theme_font_size_override("font_size", 10)
	wo_lbl.add_theme_color_override("font_color", Color("fff3b0"))
	_whiteout_armed_pill.add_child(wo_lbl)
	vb.add_child(_whiteout_armed_pill)

	_skip_shift_btn = Button.new()
	_skip_shift_btn.name = "SkipShiftTagButton"
	_skip_shift_btn.visible = false
	_skip_shift_btn.custom_minimum_size = Vector2(0.0, 28.0)
	_skip_shift_btn.clip_text = true
	_skip_shift_btn.add_theme_font_size_override("font_size", 10)
	_skip_shift_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_skip_shift_btn.pressed.connect(func() -> void: skip_shift_requested.emit())
	vb.add_child(_skip_shift_btn)

	_combo_ticker_label = Label.new()
	_combo_ticker_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_combo_ticker_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_combo_ticker_label.add_theme_font_size_override("font_size", 10)
	_combo_ticker_label.add_theme_color_override("font_color", Color("d8ccb8"))
	vb.add_child(_combo_ticker_label)

	# 6. Bottom-of-Left-Board Polaroid Hen Inspector
	var perch_box := PanelContainer.new()
	perch_box.add_theme_stylebox_override("panel", _make_box(Color("261e18"), Color("c99c49"), 0.98, 8.0, 7.0, 1, 9))
	vb.add_child(perch_box)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 5)
	perch_box.add_child(pv)

	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 7)
	pv.add_child(ph)

	var p_badge := StampFx.create_portrait_badge(42.0, Color("f4d37d"))
	_perch_portrait_tex = p_badge["tex"] as TextureRect
	_perch_portrait_box = p_badge["box"] as StyleBoxFlat
	ph.add_child(p_badge["frame"] as Control)

	var ptxt := VBoxContainer.new()
	ptxt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ptxt.add_theme_constant_override("separation", 1)
	ph.add_child(ptxt)

	_perch_title_lbl = Label.new()
	_perch_title_lbl.clip_text = true
	_perch_title_lbl.add_theme_font_override("font", display_font())
	_perch_title_lbl.add_theme_font_size_override("font_size", 10)
	ptxt.add_child(_perch_title_lbl)

	_perch_sub_lbl = Label.new()
	_perch_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_perch_sub_lbl.add_theme_font_size_override("font_size", 9)
	ptxt.add_child(_perch_sub_lbl)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 3)
	pv.add_child(act_row)

	_perch_aim_btn = Button.new()
	_perch_aim_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_perch_aim_btn.custom_minimum_size = Vector2(0.0, 25.0)
	_perch_aim_btn.add_theme_font_size_override("font_size", 9)
	_perch_aim_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_perch_aim_btn.pressed.connect(func() -> void: rooster_target_requested.emit(_inspected_worker_id))
	act_row.add_child(_perch_aim_btn)

	_perch_cof_btn = Button.new()
	_perch_cof_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_perch_cof_btn.custom_minimum_size = Vector2(0.0, 25.0)
	_perch_cof_btn.add_theme_font_size_override("font_size", 9)
	_perch_cof_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_perch_cof_btn.pressed.connect(func() -> void: hen_coffee_requested.emit(_inspected_worker_id))
	act_row.add_child(_perch_cof_btn)

	_perch_rest_btn = Button.new()
	_perch_rest_btn.custom_minimum_size = Vector2(38.0, 25.0)
	_perch_rest_btn.add_theme_font_size_override("font_size", 9)
	_perch_rest_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_perch_rest_btn.pressed.connect(func() -> void: hen_rest_requested.emit(_inspected_worker_id))
	act_row.add_child(_perch_rest_btn)

	_perch_swap_btn = Button.new()
	_perch_swap_btn.custom_minimum_size = Vector2(42.0, 25.0)
	_perch_swap_btn.add_theme_font_size_override("font_size", 9)
	_perch_swap_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_perch_swap_btn.pressed.connect(func() -> void: swap_hen_requested.emit(_inspected_worker_id))
	act_row.add_child(_perch_swap_btn)

	_perch_recruit_btn = Button.new()
	_perch_recruit_btn.custom_minimum_size = Vector2(0.0, 27.0)
	_perch_recruit_btn.add_theme_font_size_override("font_size", 10)
	_perch_recruit_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_perch_recruit_btn.pressed.connect(func() -> void: open_hr_draft_requested.emit())
	pv.add_child(_perch_recruit_btn)


func _build_hand_levels_popover() -> void:
	_hand_levels_popup = PanelContainer.new()
	_hand_levels_popup.name = "BureauHandLevelsPopover"
	_hand_levels_popup.visible = false
	_hand_levels_popup.offset_left = 258.0
	_hand_levels_popup.offset_right = 562.0
	_hand_levels_popup.offset_top = 128.0
	_hand_levels_popup.offset_bottom = 358.0
	_hand_levels_popup.z_index = 34
	_hand_levels_popup.add_theme_stylebox_override("panel", _make_box(Color("fbf3df"), Color("b88430"), 0.98, 12.0, 10.0, 3, 10, 6))
	add_child(_hand_levels_popup)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_hand_levels_popup.add_child(vb)

	var hdr := Label.new()
	hdr.text = "BUREAU HAND POLICY LEVELS"
	hdr.add_theme_font_override("font", display_font())
	hdr.add_theme_font_size_override("font_size", 13)
	hdr.add_theme_color_override("font_color", Color("261b12"))
	vb.add_child(hdr)

	_hand_levels_body = Label.new()
	_hand_levels_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hand_levels_body.add_theme_font_size_override("font_size", 11)
	_hand_levels_body.add_theme_color_override("font_color", Color("33261b"))
	vb.add_child(_hand_levels_body)


func _sync_hand_levels_popup(run_state: TributeRunState) -> void:
	if _hand_levels_body == null or not _hand_levels_open:
		return
	var lines: Array[String] = []
	for h_id in Defs.BUREAU_HAND_ORDER:
		var def: Dictionary = Defs.BUREAU_HAND_DEFS[h_id] as Dictionary
		var lvl := maxi(1, int(run_state.hand_levels.get(h_id, 1)))
		var ch := int(def.get("chips", 10)) + (lvl - 1) * int(def.get("lvl_chips", 30))
		var mu := float(def.get("mult_add", 0.0)) + float(lvl - 1) * float(def.get("lvl_mult", 0.45))
		lines.append("Lv.%d  %s  ->  +%d Chips  ·  +%.2f×" % [lvl, String(def.get("title", "")), ch, mu])
	_hand_levels_body.text = "\n".join(lines)


func _build_relic_shelf() -> void:
	_relic_shelf_panel = Control.new()
	_relic_shelf_panel.name = "ReorderableRelicShelf"
	_relic_shelf_panel.anchor_left = 1.0
	_relic_shelf_panel.anchor_right = 1.0
	_relic_shelf_panel.anchor_top = 0.0
	_relic_shelf_panel.anchor_bottom = 0.0
	_relic_shelf_panel.offset_left = -540.0
	_relic_shelf_panel.offset_right = -14.0
	_relic_shelf_panel.offset_top = 48.0
	_relic_shelf_panel.offset_bottom = 112.0
	_relic_shelf_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_relic_shelf_panel.z_index = 23
	add_child(_relic_shelf_panel)

	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	_relic_shelf_panel.add_child(row)

	for slot_idx in 6:
		var card := PanelContainer.new()
		card.name = "RelicShelfSlot_%d" % slot_idx
		card.visible = false
		card.custom_minimum_size = Vector2(102.0, 68.0)
		row.add_child(card)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 2)
		card.add_child(vb)
		var art := TextureRect.new()
		art.custom_minimum_size = Vector2(88.0, 34.0)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(art)
		var b_lbl := Label.new()
		b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b_lbl.clip_text = true
		b_lbl.add_theme_font_override("font", display_font())
		b_lbl.add_theme_font_size_override("font_size", 9)
		vb.add_child(b_lbl)
		var arrows := HBoxContainer.new()
		arrows.alignment = BoxContainer.ALIGNMENT_CENTER
		arrows.add_theme_constant_override("separation", 3)
		vb.add_child(arrows)
		var l_btn := Button.new()
		l_btn.text = "◀"
		l_btn.custom_minimum_size = Vector2(20.0, 14.0)
		l_btn.add_theme_font_size_override("font_size", 8)
		l_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		arrows.add_child(l_btn)
		var r_btn := Button.new()
		r_btn.text = "▶"
		r_btn.custom_minimum_size = Vector2(20.0, 14.0)
		r_btn.add_theme_font_size_override("font_size", 8)
		r_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		arrows.add_child(r_btn)
		var slot_dict: Dictionary = {
			"card": card,
			"art": art,
			"lbl": b_lbl,
			"l_btn": l_btn,
			"r_btn": r_btn,
			"relic_id": StringName(),
		}
		l_btn.pressed.connect(func() -> void:
			var rid := StringName(slot_dict.get("relic_id", &""))
			if not rid.is_empty():
				move_relic_requested.emit(rid, -1)
		)
		r_btn.pressed.connect(func() -> void:
			var rid := StringName(slot_dict.get("relic_id", &""))
			if not rid.is_empty():
				move_relic_requested.emit(rid, 1)
		)
		_relic_shelf_slots.append(slot_dict)


func _sync_relic_shelf(run_state: TributeRunState, resolving_bell: bool) -> void:
	if _relic_shelf_panel == null:
		return
	run_state.call("_sync_relic_order_integrity")
	var order := run_state.relic_order
	_relic_shelf_panel.visible = (not _main_menu_open) and (not order.is_empty())
	for i in _relic_shelf_slots.size():
		var sl: Dictionary = _relic_shelf_slots[i] as Dictionary
		var card := sl["card"] as PanelContainer
		if i >= order.size():
			card.visible = false
			sl["relic_id"] = StringName()
			continue
		var r_id := order[i]
		var stacks := run_state.relic_stacks(r_id)
		var def: Dictionary = Defs.RELIC_DEFS.get(r_id, {}) as Dictionary
		var col := Color(String(def.get("color", "92e4c2")))
		sl["relic_id"] = r_id
		card.visible = true
		card.add_theme_stylebox_override("panel", _make_box(Color("1e1813"), col, 0.96, 4.0, 2.0, 2, 8, 4))
		card.tooltip_text = "%s (Slot #%d) — %s\nUse ◀ / ▶ to reorder (+Pts left of ×Mult!)" % [
			String(def.get("title", "")),
			i + 1,
			String(def.get("description", "")),
		]
		(sl["art"] as TextureRect).texture = CardArt.relic_texture(r_id)
		var lbl := sl["lbl"] as Label
		lbl.text = "%s%s" % [String(def.get("badge", "")), (" ×%d" % stacks) if stacks > 1 else ""]
		lbl.add_theme_color_override("font_color", col)
		var l_btn := sl["l_btn"] as Button
		var r_btn := sl["r_btn"] as Button
		l_btn.disabled = resolving_bell or i == 0
		r_btn.disabled = resolving_bell or i >= order.size() - 1
		_apply_button_colors(l_btn, Color("2e251d"), Color("786040"), Color("fff0d4"))
		_apply_button_colors(r_btn, Color("2e251d"), Color("786040"), Color("fff0d4"))


func _build_fanned_ivory_hand_and_controls() -> void:
	# 1. Frameless Curved Illustrated Playing-Card Hand Fan (supports up to 9 cards with Voucher!)
	_hand_fan_root = Control.new()
	_hand_fan_root.name = "FramelessIvoryHandFan"
	_hand_fan_root.anchor_left = 0.0
	_hand_fan_root.anchor_right = 0.0
	_hand_fan_root.anchor_top = 1.0
	_hand_fan_root.anchor_bottom = 1.0
	_hand_fan_root.offset_left = 264.0
	_hand_fan_root.offset_right = 988.0
	_hand_fan_root.offset_top = -172.0
	_hand_fan_root.offset_bottom = -6.0
	_hand_fan_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hand_fan_root.z_index = 25
	add_child(_hand_fan_root)

	# Floating Hover Card Magnifier Tooltip above the fan!
	_hover_card_preview = PanelContainer.new()
	_hover_card_preview.name = "HoverCardMagnifier"
	_hover_card_preview.visible = false
	_hover_card_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_card_preview.z_index = 40
	_hover_card_preview.custom_minimum_size = Vector2(230.0, 0.0)
	_hover_card_preview.add_theme_stylebox_override("panel", _make_box(Color("1c1612"), Color("f4d37d"), 0.98, 10.0, 7.0, 2, 9, 6))
	add_child(_hover_card_preview)
	var hp_vb := VBoxContainer.new()
	hp_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_vb.add_theme_constant_override("separation", 3)
	_hover_card_preview.add_child(hp_vb)
	_hover_card_title = Label.new()
	_hover_card_title.add_theme_font_override("font", display_font())
	_hover_card_title.add_theme_font_size_override("font_size", 12)
	_hover_card_title.add_theme_color_override("font_color", Color("ffe284"))
	hp_vb.add_child(_hover_card_title)
	_hover_card_body = Label.new()
	_hover_card_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hover_card_body.add_theme_font_size_override("font_size", 10)
	_hover_card_body.add_theme_color_override("font_color", Color("f0e6d6"))
	hp_vb.add_child(_hover_card_body)

	for c_i in (Defs.CLAIM_HAND_SIZE + 2):
		var card_btn := Button.new()
		card_btn.name = "ClaimCardBtn_%d" % c_i
		card_btn.size = Vector2(98.0, 138.0)
		card_btn.pivot_offset = Vector2(49.0, 122.0)
		card_btn.flat = true
		card_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var empty_sb := StyleBoxEmpty.new()
		card_btn.add_theme_stylebox_override("normal", empty_sb)
		card_btn.add_theme_stylebox_override("hover", empty_sb)
		card_btn.add_theme_stylebox_override("pressed", empty_sb)
		card_btn.add_theme_stylebox_override("disabled", empty_sb)
		card_btn.add_theme_stylebox_override("focus", empty_sb)
		card_btn.pressed.connect(func() -> void: toggle_card_requested.emit(c_i))
		_hand_fan_root.add_child(card_btn)

		# Soft tactile poker-card drop shadow behind the SVG face
		var shadow_panel := Panel.new()
		shadow_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		shadow_panel.offset_left = 3.0
		shadow_panel.offset_right = 3.0
		shadow_panel.offset_top = 5.0
		shadow_panel.offset_bottom = 6.0
		shadow_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sh_sb := StyleBoxFlat.new()
		sh_sb.bg_color = Color(0.03, 0.04, 0.04, 0.46)
		sh_sb.set_corner_radius_all(9)
		shadow_panel.add_theme_stylebox_override("panel", sh_sb)
		card_btn.add_child(shadow_panel)

		# Full-bleed supersampled Art-Deco Playing Card SVG Face!
		var face_tex := TextureRect.new()
		face_tex.name = "CardIllustratedFace"
		face_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		face_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		face_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_btn.add_child(face_tex)

		# Crisp Native Playing-Card Corner Indices, Wax Seal Emblem, & Bottom Ribbon Typography!
		var rank_tl := Label.new()
		rank_tl.position = Vector2(5.0, 5.0)
		rank_tl.size = Vector2(24.0, 22.0)
		rank_tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rank_tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rank_tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rank_tl.add_theme_font_override("font", display_font())
		rank_tl.add_theme_font_size_override("font_size", 15)
		card_btn.add_child(rank_tl)

		var rank_br := Label.new()
		rank_br.position = Vector2(69.0, 111.0)
		rank_br.size = Vector2(24.0, 22.0)
		rank_br.pivot_offset = Vector2(12.0, 11.0)
		rank_br.rotation_degrees = 180.0
		rank_br.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rank_br.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rank_br.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rank_br.add_theme_font_override("font", display_font())
		rank_br.add_theme_font_size_override("font_size", 15)
		card_btn.add_child(rank_br)

		var seal_lbl := Label.new()
		seal_lbl.position = Vector2(65.0, 16.0)
		seal_lbl.size = Vector2(23.0, 18.0)
		seal_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		seal_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		seal_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seal_lbl.add_theme_font_override("font", display_font())
		seal_lbl.add_theme_font_size_override("font_size", 8)
		seal_lbl.add_theme_color_override("font_color", Color("ffffff"))
		seal_lbl.visible = false
		card_btn.add_child(seal_lbl)

		var badge_lbl := Label.new()
		badge_lbl.position = Vector2(12.0, 109.0)
		badge_lbl.size = Vector2(74.0, 15.0)
		badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge_lbl.clip_text = true
		badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge_lbl.add_theme_font_override("font", display_font())
		badge_lbl.add_theme_font_size_override("font_size", 8)
		card_btn.add_child(badge_lbl)

		var foil := ColorRect.new()
		foil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		foil.offset_left = 2.0
		foil.offset_right = -2.0
		foil.offset_top = 2.0
		foil.offset_bottom = -2.0
		foil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		foil.visible = false
		var f_mat := ShaderMaterial.new()
		f_mat.shader = CardFoilShader
		foil.material = f_mat
		card_btn.add_child(foil)

		var tilt_glint := ColorRect.new()
		tilt_glint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tilt_glint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var t_mat := ShaderMaterial.new()
		t_mat.shader = CardHoverTiltShader
		tilt_glint.material = t_mat
		card_btn.add_child(tilt_glint)

		# Floating Emerald & Brass Perch Target Medallion perched cleanly above armed cards!
		var perch_pill := PanelContainer.new()
		perch_pill.visible = false
		perch_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		perch_pill.set_anchors_preset(Control.PRESET_CENTER_TOP)
		perch_pill.offset_left = -36.0
		perch_pill.offset_right = 36.0
		perch_pill.offset_top = -12.0
		perch_pill.offset_bottom = 9.0
		perch_pill.add_theme_stylebox_override("panel", _make_box(Color("115c3d"), Color("82f7be"), 0.98, 5.0, 1.0, 2, 7, 3))
		card_btn.add_child(perch_pill)
		var perch_lbl := Label.new()
		perch_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		perch_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		perch_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		perch_lbl.add_theme_font_override("font", display_font())
		perch_lbl.add_theme_font_size_override("font_size", 9)
		perch_lbl.add_theme_color_override("font_color", Color("f2fff8"))
		perch_pill.add_child(perch_lbl)

		var cw_dict: Dictionary = {
			"btn": card_btn,
			"face_tex": face_tex,
			"rank_tl": rank_tl,
			"rank_br": rank_br,
			"seal_lbl": seal_lbl,
			"badge_lbl": badge_lbl,
			"foil": foil,
			"foil_mat": f_mat,
			"tilt_mat": t_mat,
			"perch_pill": perch_pill,
			"perch_lbl": perch_lbl,
			"rest_rot": 0.0,
			"is_selected": false,
			"accent_col": Color("d98c14"),
			"hover_title": "",
			"hover_body": "",
		}
		card_btn.mouse_entered.connect(func() -> void:
			card_btn.z_index = 16
			t_mat.set_shader_parameter("hovered", 1.0)
			hover_card_changed.emit(c_i)
			if _hover_card_preview != null and not String(cw_dict.get("hover_title", "")).is_empty():
				_hover_card_title.text = String(cw_dict.get("hover_title", ""))
				_hover_card_body.text = String(cw_dict.get("hover_body", ""))
				_hover_card_preview.visible = true
				_hover_card_preview.position = Vector2(
					clampf(card_btn.global_position.x - 68.0, 268.0, 1020.0),
					maxf(380.0, card_btn.global_position.y - 98.0),
				)
			var tw := create_tween()
			tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(card_btn, "scale", Vector2.ONE * 1.10, 0.12)
			tw.parallel().tween_property(card_btn, "rotation_degrees", 0.0, 0.12)
		)
		card_btn.mouse_exited.connect(func() -> void:
			card_btn.z_index = int(cw_dict.get("base_z", 1))
			t_mat.set_shader_parameter("hovered", 0.0)
			hover_card_changed.emit(-1)
			if _hover_card_preview != null:
				_hover_card_preview.visible = false
			var tw := create_tween()
			tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(card_btn, "scale", Vector2.ONE, 0.12)
			tw.parallel().tween_property(card_btn, "rotation_degrees", float(cw_dict.get("rest_rot", 0.0)), 0.12)
		)
		_hand_card_widgets.append(cw_dict)

	# 2. Tactile Bottom-Right Bell, Deck Stack & Shred Controls (x = 994..1268, y = 574..710)
	_right_controls_root = Control.new()
	_right_controls_root.name = "TactileBellAndShredCluster"
	_right_controls_root.anchor_left = 1.0
	_right_controls_root.anchor_right = 1.0
	_right_controls_root.anchor_top = 1.0
	_right_controls_root.anchor_bottom = 1.0
	_right_controls_root.offset_left = -286.0
	_right_controls_root.offset_right = -12.0
	_right_controls_root.offset_top = -138.0
	_right_controls_root.offset_bottom = -10.0
	_right_controls_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_controls_root.z_index = 25
	add_child(_right_controls_root)

	var r_vb := VBoxContainer.new()
	r_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r_vb.add_theme_constant_override("separation", 6)
	_right_controls_root.add_child(r_vb)

	var util_row := HBoxContainer.new()
	util_row.add_theme_constant_override("separation", 4)
	r_vb.add_child(util_row)

	_deck_count_pill = PanelContainer.new()
	_deck_count_pill.custom_minimum_size = Vector2(68.0, 34.0)
	_deck_count_pill.tooltip_text = "Your personal Claim Deck! Burn junk cards to shrink it, or Xerox-clone your best cards!"
	_deck_count_pill.add_theme_stylebox_override("panel", _make_box(Color("1c1612"), Color("d9a84e"), 0.96, 6.0, 4.0, 2, 7))
	util_row.add_child(_deck_count_pill)
	_deck_count_label = Label.new()
	_deck_count_label.text = "DECK 36"
	_deck_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_deck_count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_deck_count_label.add_theme_font_override("font", display_font())
	_deck_count_label.add_theme_font_size_override("font_size", 10)
	_deck_count_label.add_theme_color_override("font_color", Color("f4e6c8"))
	_deck_count_pill.add_child(_deck_count_label)

	_shred_btn = Button.new()
	_shred_btn.name = "ShredClaimsButton"
	_shred_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shred_btn.custom_minimum_size = Vector2(0.0, 34.0)
	_shred_btn.add_theme_font_override("font", display_font())
	_shred_btn.add_theme_font_size_override("font_size", 10)
	_shred_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_shred_btn.tooltip_text = "Discard selected Claim Cards for this Shift and draw fresh replacements!"
	_shred_btn.pressed.connect(func() -> void: shred_claims_requested.emit())
	util_row.add_child(_shred_btn)

	_coffee_quick_btn = Button.new()
	_coffee_quick_btn.name = "TurnServeCoffeeButton"
	_coffee_quick_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_coffee_quick_btn.custom_minimum_size = Vector2(0.0, 34.0)
	_coffee_quick_btn.add_theme_font_size_override("font_size", 10)
	_coffee_quick_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_coffee_quick_btn.pressed.connect(func() -> void: quick_coffee_requested.emit())
	util_row.add_child(_coffee_quick_btn)

	_rest_quick_btn = Button.new()
	_rest_quick_btn.name = "TurnCouchRestButton"
	_rest_quick_btn.custom_minimum_size = Vector2(56.0, 34.0)
	_rest_quick_btn.add_theme_font_size_override("font_size", 10)
	_rest_quick_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_rest_quick_btn.pressed.connect(func() -> void: quick_rest_requested.emit())
	util_row.add_child(_rest_quick_btn)

	_shoo_fox_btn = Button.new()
	_shoo_fox_btn.name = "TurnShooFoxButton"
	_shoo_fox_btn.visible = false
	_shoo_fox_btn.custom_minimum_size = Vector2(0.0, 32.0)
	_shoo_fox_btn.add_theme_font_override("font", display_font())
	_shoo_fox_btn.add_theme_font_size_override("font_size", 11)
	_shoo_fox_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_shoo_fox_btn.pressed.connect(func() -> void: shoo_fox_requested.emit())
	r_vb.add_child(_shoo_fox_btn)

	_claim_reward_btn = Button.new()
	_claim_reward_btn.name = "ClaimShiftRewardButton"
	_claim_reward_btn.visible = false
	_claim_reward_btn.custom_minimum_size = Vector2(0.0, 44.0)
	_claim_reward_btn.add_theme_font_override("font", display_font())
	_claim_reward_btn.add_theme_font_size_override("font_size", 13)
	_claim_reward_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_claim_reward_btn.pressed.connect(func() -> void: claim_reward_requested.emit())
	r_vb.add_child(_claim_reward_btn)

	_ring_bell_btn = Button.new()
	_ring_bell_btn.name = "RingWorkBellButton"
	_ring_bell_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ring_bell_btn.custom_minimum_size = Vector2(0.0, 46.0)
	_ring_bell_btn.add_theme_font_override("font", display_font())
	_ring_bell_btn.add_theme_font_size_override("font_size", 14)
	_ring_bell_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_ring_bell_btn.pressed.connect(func() -> void: ring_bell_requested.emit())
	r_vb.add_child(_ring_bell_btn)


func _sync_claim_hand(run_state: TributeRunState, resolving_bell: bool, show_hand: bool) -> void:
	if _hand_fan_root == null:
		return
	var n_cards := run_state.current_hand.size()
	_hand_fan_root.visible = show_hand and n_cards > 0
	if not _hand_fan_root.visible:
		if _hover_card_preview != null:
			_hover_card_preview.visible = false
		return
	var fox_debuffed := run_state.active_boss_id() in [&"fox_subpoena", &"overtime_audit"]
	var spacing := clampf(636.0 / float(maxi(1, n_cards)), 72.0, 92.0)
	var start_x := (724.0 - spacing * float(n_cards - 1) - 98.0) * 0.5
	var center_i := float(n_cards - 1) * 0.5

	for i in _hand_card_widgets.size():
		var cw: Dictionary = _hand_card_widgets[i] as Dictionary
		var btn := cw["btn"] as Button
		if i >= n_cards:
			btn.visible = false
			cw["is_selected"] = false
			continue
		btn.visible = true
		btn.disabled = resolving_bell
		var c: Dictionary = run_state.current_hand[i] as Dictionary
		var uid := int(c.get("uid", -1))
		var suit_id := StringName(c.get("suit", &"gold_yolk"))
		var enh := StringName(c.get("enhancement", &""))
		var s_def: Dictionary = Defs.CLAIM_SUITS.get(suit_id, Defs.CLAIM_SUITS[&"gold_yolk"]) as Dictionary
		var accent_col := Color("b866ff") if enh == &"wild" else Color(String(s_def.get("card_accent", "f0a824")))
		var sel := bool(c.get("selected", false))
		var order_pos := run_state.selected_card_uids.find(uid)
		var rk := int(c.get("rank", 5))
		var chips := int(c.get("chips", 20)) + (12 if (suit_id == &"fox_hazard" or enh == &"wild") else 0)
		var is_debuffed := fox_debuffed and suit_id == &"fox_hazard" and enh != &"wild"
		var seal := StringName(c.get("seal", &""))
		var in_tray := StringName(c.get("in_tray", &""))

		var norm := (float(i) - center_i) / maxf(1.0, center_i)
		var arc_rot := 0.0 if sel else (norm * 5.8)
		var arc_y := 24.0 + pow(absf(norm), 1.65) * 13.0 - (24.0 if sel else 0.0)
		btn.position = Vector2(start_x + float(i) * spacing, arc_y)
		btn.rotation_degrees = arc_rot
		btn.z_index = (10 + i) if sel else (1 + i)
		cw["rest_rot"] = arc_rot
		cw["base_z"] = btn.z_index
		cw["is_selected"] = sel
		cw["accent_col"] = accent_col

		# Render full-bleed collector Playing Card SVG face (symmetric indices, court crowns, wax seals, paperclips)!
		(cw["face_tex"] as TextureRect).texture = CardArt.claim_card_face_texture(
			suit_id, rk, chips, enh, seal, in_tray, sel, is_debuffed
		)

		var rk_col := Color("6e655c") if is_debuffed else accent_col.darkened(0.32)
		var rank_tl := cw["rank_tl"] as Label
		var rank_br := cw["rank_br"] as Label
		rank_tl.text = "%d" % rk
		rank_br.text = "%d" % rk
		rank_tl.add_theme_color_override("font_color", rk_col)
		rank_br.add_theme_color_override("font_color", rk_col)

		var seal_lbl := cw["seal_lbl"] as Label
		if seal == &"red_encore":
			seal_lbl.visible = true
			seal_lbl.text = "2×"
		elif seal == &"polychrome":
			seal_lbl.visible = true
			seal_lbl.text = "×1.5"
		elif seal == &"gold_wax":
			seal_lbl.visible = true
			seal_lbl.text = "+$3"
		else:
			seal_lbl.visible = false

		var badge_lbl := cw["badge_lbl"] as Label
		var b_fg := Color("2e2216")
		if is_debuffed:
			badge_lbl.text = "DEBUFFED"
			b_fg = Color("ffd9d9")
		elif enh == &"glass":
			badge_lbl.text = "GLASS ×2.0"
			b_fg = Color("effcff")
		elif enh == &"wild":
			badge_lbl.text = "WILD 4-SUIT"
			b_fg = Color("faf0ff")
		elif seal == &"red_encore":
			badge_lbl.text = "ENCORE 2×"
			b_fg = Color("fff0f2")
		elif seal == &"polychrome":
			badge_lbl.text = "POLY ×1.5"
			b_fg = Color("fdf0ff")
		elif seal == &"gold_wax":
			badge_lbl.text = "WAX +$3"
			b_fg = Color("fff8db")
		elif enh == &"lucky":
			badge_lbl.text = "★ LUCKY"
			b_fg = Color("ebfff2")
		elif in_tray == &"steel_clip":
			badge_lbl.text = "TRAY ×1.30"
			b_fg = Color("edf7ff")
		elif in_tray == &"bond_coupon":
			badge_lbl.text = "TRAY +$2"
			b_fg = Color("ecfff3")
		else:
			badge_lbl.text = "+%d CHIPS" % chips
			b_fg = Color("f2fff8") if sel else Color("2e2216")
		badge_lbl.add_theme_color_override("font_color", b_fg)

		var perch_pill := cw["perch_pill"] as PanelContainer
		var perch_lbl := cw["perch_lbl"] as Label
		if sel:
			perch_pill.visible = true
			perch_lbl.text = "★ PLAY"
		else:
			perch_pill.visible = false

		var foil := cw["foil"] as ColorRect
		var foil_mat := cw["foil_mat"] as ShaderMaterial
		var show_foil := (not is_debuffed) and (enh in [&"glass", &"wild", &"lucky"] or seal != &"" or rk >= 9)
		foil.visible = show_foil
		if show_foil and foil_mat != null:
			if enh == &"glass":
				foil_mat.set_shader_parameter("foil_tint", Color(0.55, 0.92, 1.0, 0.22))
				foil_mat.set_shader_parameter("prism_mix", 0.35)
			elif enh == &"wild" or seal == &"polychrome":
				foil_mat.set_shader_parameter("foil_tint", Color(0.95, 0.55, 1.0, 0.24))
				foil_mat.set_shader_parameter("prism_mix", 0.72)
			else:
				foil_mat.set_shader_parameter("foil_tint", Color(1.0, 0.86, 0.42, 0.20))
				foil_mat.set_shader_parameter("prism_mix", 0.28)

		var extra_lines: Array[String] = ["• Base Score: +%d Chips" % chips, "• Hen Synergy: %s" % String(s_def.get("perk", ""))]
		if enh == &"glass":
			extra_lines.append("• EGGSHELL GLASS: ×2.0 Mult when scored (1-in-4 chance to shatter)!")
		elif enh == &"wild":
			extra_lines.append("• OMNI-WILD: Counts as ALL 4 Suits & triggers ALL Suit perks!")
		elif enh == &"lucky":
			extra_lines.append("• LUCKY: 1-in-3 for ×1.6 Mult, 1-in-6 for +$8 Cash!")
		if seal == &"red_encore":
			extra_lines.append("• RED ENCORE SEAL: Re-triggers this Perch an extra time!")
		elif seal == &"polychrome":
			extra_lines.append("• POLYCHROME SEAL: ×1.50 Egg Mult when scored!")
		elif seal == &"gold_wax":
			extra_lines.append("• GOLD WAX SEAL: Pays +$3 Cash when scored!")
		if in_tray == &"steel_clip":
			extra_lines.append("• STEEL PAPERCLIP: ×1.30 Bell Mult if left UNPLAYED in hand!")
		elif in_tray == &"bond_coupon":
			extra_lines.append("• TREASURY COUPON: +$2 Cash if left UNPLAYED in hand!")
		cw["hover_title"] = "%s  ·  RANK %d" % [("OMNI-WILD" if enh == &"wild" else String(s_def.get("title", "CLAIM"))), rk]
		cw["hover_body"] = "\n".join(extra_lines)


func _sync_perch_inspector(run_state: TributeRunState, sim: Object, bank_cents: int, resolving_bell: bool) -> void:
	var w: ChickenState = null
	var employed_n := 0
	for w_val in sim.workers:
		var cand := w_val as ChickenState
		if cand != null and cand.employed:
			employed_n += 1
			if cand.id == _inspected_worker_id:
				w = cand
	if w == null:
		for w_val in sim.workers:
			var cand := w_val as ChickenState
			if cand != null and cand.employed:
				if cand.id == run_state.pinned_rooster_worker_id or w == null:
					w = cand
		if w != null:
			_inspected_worker_id = w.id
	if w == null:
		return

	var arch: Dictionary = Defs.HEN_ARCHETYPES.get(w.id, {}) as Dictionary
	var arch_col := Color(String(arch.get("color", "f4d37d")))
	var is_pinned := w.id == run_state.pinned_rooster_worker_id
	var is_charged := run_state.espresso_charged_workers.has(w.id)
	var tr_id := StringName(run_state.worker_traits.get(w.id, &""))
	var tr_badge := String((Defs.SPECIALIST_TRAITS.get(tr_id, {}) as Dictionary).get("badge", ""))
	var r_mult := 2.0 + float(run_state.relic_stacks(&"rooster_megaphone")) * 0.60
	var suit_lbl := String(arch.get("suit_label", "SUIT"))
	var pips := TributeRunState.stress_pips_for_value(w.stress)
	var pip_txt: String = ["○○○ CALM", "●○○ WARM", "●●○ SWEAT", "●●● BURNOUT!"][clampi(pips, 0, 3)]
	_perch_portrait_tex.texture = StampFx.portrait_for_worker(w.id)
	if _perch_portrait_box != null:
		_perch_portrait_box.border_color = Color("6ff2ff") if is_charged else (Color("ffa35c") if is_pinned else arch_col)
	_perch_title_lbl.text = "%s · %s%s" % [suit_lbl, w.display_name.to_upper(), (" · " + tr_badge) if not tr_badge.is_empty() else ""]
	_perch_title_lbl.add_theme_color_override("font_color", arch_col)
	_perch_sub_lbl.text = "%s · [%s]%s" % [
		String(arch.get("tag", "")),
		pip_txt,
		" · 2×COF" if is_charged else "",
	]
	_perch_sub_lbl.add_theme_color_override("font_color", Color("ff8888") if pips >= 3 else Color("dfd2bf"))

	_perch_aim_btn.disabled = resolving_bell
	_perch_aim_btn.text = ("BOSS ×%.1f" % r_mult) if not is_pinned else ("★ BOSS ON")
	_apply_button_colors(_perch_aim_btn, Color("4a2d18") if is_pinned else Color("2e241b"), Color("ffa366") if is_pinned else Color("7a6348"), Color("fff0e0"))

	var c_cost := run_state.coffee_cost_cents()
	var can_cof := (not resolving_bell) and (not is_charged) and bank_cents >= c_cost
	_perch_cof_btn.disabled = not can_cof
	_perch_cof_btn.text = "2× ON" if is_charged else ("COF $%d" % (c_cost / 100))
	_apply_button_colors(_perch_cof_btn, Color("1f424d") if can_cof else Color("241e19"), Color("6fd4e8") if (can_cof or is_charged) else Color("4a4037"), Color("e6fbff"))

	var can_rst := (not resolving_bell) and run_state.free_couch_rests_left > 0 and w.stress > 1.0
	_perch_rest_btn.disabled = not can_rst
	_perch_rest_btn.text = "REST"
	_apply_button_colors(_perch_rest_btn, Color("263d29") if can_rst else Color("241e19"), Color("8ed698") if can_rst else Color("4a4037"), Color("ebffed"))

	var is_swap_src := _swap_source_worker_id == w.id
	var swap_armed := _swap_source_worker_id >= 0 and not is_swap_src
	_perch_swap_btn.disabled = resolving_bell
	_perch_swap_btn.text = "STOP" if is_swap_src else ("HERE!" if swap_armed else "SWAP")
	_apply_button_colors(_perch_swap_btn, Color("4a3814") if is_swap_src else Color("2b231b"), Color("ffe066") if is_swap_src else Color("705c45"), Color("fff4db"))

	if employed_n < 6:
		var h_cost := Defs.hen_plot_unlock_cost_cents(employed_n)
		var can_rec := (not resolving_bell) and bank_cents >= h_cost
		_perch_recruit_btn.visible = true
		_perch_recruit_btn.disabled = not can_rec
		_perch_recruit_btn.text = "+ DRAFT 1-OF-3 HEN · $%d" % (h_cost / 100)
		_apply_button_colors(_perch_recruit_btn, Color("214d38") if can_rec else Color("241e1a"), Color("72e5ab") if can_rec else Color("4d4239"), Color("ebfff4"))
	else:
		_perch_recruit_btn.visible = false


func _build_tactical_dock() -> void:
	_dock = PanelContainer.new()
	_dock.name = "TributeTacticalDock"
	_dock.anchor_left = 1.0
	_dock.anchor_right = 1.0
	_dock.anchor_top = 0.0
	_dock.anchor_bottom = 1.0
	_dock.offset_left = -356.0
	_dock.offset_right = -12.0
	_dock.offset_top = 120.0
	_dock.offset_bottom = -14.0
	_dock.visible = _dock_open
	_dock.z_index = 30
	_dock.add_theme_stylebox_override("panel", _make_box(Color("1f1813"), Color("cfa958"), 0.97, 10.0, 8.0, 2, 10, 6))
	add_child(_dock)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 7)
	_dock.add_child(outer)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 6)
	outer.add_child(hdr)

	var title := Label.new()
	title.text = "COOP ROSTER  [V]"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", display_font())
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color("f4d37d"))
	hdr.add_child(title)

	var hide_btn := Button.new()
	hide_btn.text = "HIDE"
	hide_btn.custom_minimum_size = Vector2(52.0, 24.0)
	hide_btn.add_theme_font_size_override("font_size", 10)
	hide_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_button_colors(hide_btn, Color("2e251d"), Color("786042"), Color("efe0cc"))
	hide_btn.pressed.connect(func() -> void: set_dock_open(false))
	hdr.add_child(hide_btn)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 5)
	outer.add_child(tabs)
	for pair in [[&"flock", "HENS"], [&"relics", "RELICS"], [&"run", "RUN"]]:
		var tid := pair[0] as StringName
		var btn := Button.new()
		btn.name = "TributeDockTab_%s" % String(tid)
		btn.text = String(pair[1])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, 28.0)
		btn.add_theme_font_size_override("font_size", 11)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.pressed.connect(_select_tab.bind(tid))
		tabs.add_child(btn)
		_tab_buttons[tid] = btn

	_flock_page = VBoxContainer.new()
	_flock_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_flock_page.add_theme_constant_override("separation", 6)
	outer.add_child(_flock_page)

	_rooster_status_lbl = Label.new()
	_rooster_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rooster_status_lbl.add_theme_font_size_override("font_size", 11)
	_rooster_status_lbl.add_theme_color_override("font_color", Color("ffd996"))
	_flock_page.add_child(_rooster_status_lbl)

	var f_scroll := ScrollContainer.new()
	f_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	f_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_flock_page.add_child(f_scroll)
	_flock_list = VBoxContainer.new()
	_flock_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_flock_list.add_theme_constant_override("separation", 6)
	f_scroll.add_child(_flock_list)

	for wid in 6:
		_flock_row_widgets[wid] = _create_persistent_hen_row(wid)

	_recruit_dock_btn = Button.new()
	_recruit_dock_btn.name = "TributeDockRecruitHenButton"
	_recruit_dock_btn.custom_minimum_size = Vector2(0.0, 34.0)
	_recruit_dock_btn.add_theme_font_size_override("font_size", 11)
	_recruit_dock_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_recruit_dock_btn.pressed.connect(func() -> void: open_hr_draft_requested.emit())
	_flock_page.add_child(_recruit_dock_btn)

	_relics_page = VBoxContainer.new()
	_relics_page.visible = false
	_relics_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_relics_page.add_theme_constant_override("separation", 6)
	outer.add_child(_relics_page)
	var r_scroll := ScrollContainer.new()
	r_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_relics_page.add_child(r_scroll)
	_relics_list = VBoxContainer.new()
	_relics_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_relics_list.add_theme_constant_override("separation", 6)
	r_scroll.add_child(_relics_list)

	_relic_empty_lbl = Label.new()
	_relic_empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_relic_empty_lbl.add_theme_font_size_override("font_size", 12)
	_relic_empty_lbl.add_theme_color_override("font_color", Color("d2c4b0"))
	_relics_list.add_child(_relic_empty_lbl)

	for r_id_val in Defs.RELIC_ORDER:
		var r_id := r_id_val as StringName
		var def: Dictionary = Defs.RELIC_DEFS[r_id] as Dictionary
		var col := Color(String(def.get("color", "92e4c2")))
		var r_card := PanelContainer.new()
		r_card.visible = false
		r_card.add_theme_stylebox_override("panel", _make_box(Color("282019"), col, 0.94, 8.0, 6.0, 1, 6))
		_relics_list.add_child(r_card)
		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 8)
		r_card.add_child(rh)
		var r_art := TextureRect.new()
		r_art.texture = CardArt.relic_texture(r_id)
		r_art.custom_minimum_size = Vector2(54.0, 34.0)
		r_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rh.add_child(r_art)
		var rv := VBoxContainer.new()
		rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rv.add_theme_constant_override("separation", 2)
		rh.add_child(rv)
		var rt := Label.new()
		rt.add_theme_font_size_override("font_size", 12)
		rt.add_theme_color_override("font_color", col)
		rv.add_child(rt)
		var rd := Label.new()
		rd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rd.text = String(def.get("description", ""))
		rd.add_theme_font_size_override("font_size", 10)
		rd.add_theme_color_override("font_color", Color("e6dac8"))
		rv.add_child(rd)
		_relic_row_widgets[r_id] = {"card": r_card, "title": rt}

	_run_page = VBoxContainer.new()
	_run_page.visible = false
	_run_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_run_page.add_theme_constant_override("separation", 8)
	outer.add_child(_run_page)

	var stats_box := PanelContainer.new()
	stats_box.add_theme_stylebox_override("panel", _make_box(Color("282019"), Color("7a6240"), 0.94, 10.0, 8.0, 1, 7))
	_run_page.add_child(stats_box)
	_run_stats_label = Label.new()
	_run_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_run_stats_label.add_theme_font_size_override("font_size", 12)
	_run_stats_label.add_theme_color_override("font_color", Color("f2ead9"))
	stats_box.add_child(_run_stats_label)

	var tut_replay_btn := Button.new()
	tut_replay_btn.name = "TributeDockReplayTutorialButton"
	tut_replay_btn.text = "REPLAY INTERACTIVE TUTORIAL"
	tut_replay_btn.custom_minimum_size = Vector2(0.0, 32.0)
	tut_replay_btn.add_theme_font_size_override("font_size", 11)
	tut_replay_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_button_colors(tut_replay_btn, Color("203c36"), Color("6de8b5"), Color("e8fff5"))
	tut_replay_btn.pressed.connect(func() -> void: begin_tutorial())
	_run_page.add_child(tut_replay_btn)

	var restart_btn := Button.new()
	restart_btn.name = "TributeDockNewRunButton"
	restart_btn.text = "START FRESH TRIBUTE RUN"
	restart_btn.custom_minimum_size = Vector2(0.0, 34.0)
	restart_btn.add_theme_font_size_override("font_size", 12)
	restart_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_button_colors(restart_btn, Color("3b2c1a"), Color("d9b35f"), Color("fff0c4"))
	restart_btn.pressed.connect(func() -> void: restart_run_requested.emit())
	_run_page.add_child(restart_btn)

	_select_tab(&"flock")


func _build_tutorial_coach() -> void:
	_tutorial_card = PanelContainer.new()
	_tutorial_card.name = "TributeTutorialCoach"
	_tutorial_card.offset_left = 262.0
	_tutorial_card.offset_right = 626.0
	_tutorial_card.offset_top = 50.0
	_tutorial_card.offset_bottom = 278.0
	_tutorial_card.z_index = 32
	_tutorial_card.visible = false
	_tutorial_card.add_theme_stylebox_override("panel", _make_box(Color("fbf3df"), Color("c98d2e"), 0.98, 12.0, 10.0, 3, 11, 6))
	add_child(_tutorial_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	_tutorial_card.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	vb.add_child(hdr)

	var tut_port := StampFx.create_portrait_badge(36.0, Color("c98d2e"))
	_tutorial_portrait_tex = tut_port["tex"] as TextureRect
	_tutorial_portrait_tex.texture = StampFx.portrait_for_worker(1)
	hdr.add_child(tut_port["frame"] as Control)

	_tutorial_step_badge = Label.new()
	_tutorial_step_badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tutorial_step_badge.add_theme_font_override("font", display_font())
	_tutorial_step_badge.add_theme_font_size_override("font_size", 11)
	_tutorial_step_badge.add_theme_color_override("font_color", Color("1f7a4c"))
	hdr.add_child(_tutorial_step_badge)

	var skip_btn := Button.new()
	skip_btn.name = "SkipTutorialButton"
	skip_btn.text = "CLOSE"
	skip_btn.custom_minimum_size = Vector2(54.0, 22.0)
	skip_btn.add_theme_font_size_override("font_size", 10)
	skip_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_button_colors(skip_btn, Color("33281e"), Color("8f7352"), Color("f5ebd9"))
	skip_btn.pressed.connect(func() -> void: skip_tutorial())
	hdr.add_child(skip_btn)

	_tutorial_title_lbl = Label.new()
	_tutorial_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tutorial_title_lbl.add_theme_font_override("font", display_font())
	_tutorial_title_lbl.add_theme_font_size_override("font_size", 13)
	_tutorial_title_lbl.add_theme_color_override("font_color", Color("241a12"))
	vb.add_child(_tutorial_title_lbl)

	_tutorial_body_lbl = Label.new()
	_tutorial_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tutorial_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tutorial_body_lbl.add_theme_font_size_override("font_size", 11)
	_tutorial_body_lbl.add_theme_color_override("font_color", Color("3b2d20"))
	vb.add_child(_tutorial_body_lbl)

	_tutorial_prompt_lbl = Label.new()
	_tutorial_prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tutorial_prompt_lbl.add_theme_font_override("font", display_font())
	_tutorial_prompt_lbl.add_theme_font_size_override("font_size", 11)
	_tutorial_prompt_lbl.add_theme_color_override("font_color", Color("b35912"))
	vb.add_child(_tutorial_prompt_lbl)

	_tutorial_next_btn = Button.new()
	_tutorial_next_btn.name = "TutorialAdvanceButton"
	_tutorial_next_btn.custom_minimum_size = Vector2(0.0, 30.0)
	_tutorial_next_btn.add_theme_font_size_override("font_size", 11)
	_tutorial_next_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_tutorial_next_btn.pressed.connect(func() -> void:
		if _tutorial_step >= 4:
			skip_tutorial()
		elif _tutorial_step > 0:
			_tutorial_step += 1
			_last_refresh_sig = ""
	)
	vb.add_child(_tutorial_next_btn)


func _build_main_menu_layer() -> void:
	_main_menu_scrim = ColorRect.new()
	_main_menu_scrim.name = "TributeMainMenuScrim"
	_main_menu_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_main_menu_scrim.color = Color(0.05, 0.04, 0.03, 0.48)
	_main_menu_scrim.visible = false
	_main_menu_scrim.z_index = 48
	_main_menu_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_main_menu_scrim)

	var card := PanelContainer.new()
	card.name = "TributeMainMenuCard"
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -280.0
	card.offset_right = 280.0
	card.offset_top = -290.0
	card.offset_bottom = 290.0
	card.add_theme_stylebox_override("panel", _make_box(Color("1c1612"), Color("ecc668"), 0.97, 22.0, 16.0, 3, 14, 8))
	_main_menu_scrim.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	card.add_child(vb)

	var kicker := Label.new()
	kicker.text = "TACTICAL COOP DECKBUILDER  ·  TURN-BASED EDITION"
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kicker.add_theme_font_override("font", display_font())
	kicker.add_theme_font_size_override("font_size", 11)
	kicker.add_theme_color_override("font_color", Color("8ef2be"))
	vb.add_child(kicker)

	var big_title := Label.new()
	big_title.text = "PECKING ORDER"
	big_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big_title.add_theme_font_override("font", display_font())
	big_title.add_theme_font_size_override("font_size", 34)
	big_title.add_theme_color_override("font_color", Color("ffe284"))
	vb.add_child(big_title)

	var portrait_ribbon := HBoxContainer.new()
	portrait_ribbon.alignment = BoxContainer.ALIGNMENT_CENTER
	portrait_ribbon.add_theme_constant_override("separation", 8)
	vb.add_child(portrait_ribbon)
	for wid in 6:
		var arch_col := Color(String((Defs.HEN_ARCHETYPES.get(wid, {}) as Dictionary).get("color", "d9b35f")))
		var p_badge := StampFx.create_portrait_badge(52.0, arch_col)
		(p_badge["tex"] as TextureRect).texture = StampFx.portrait_for_worker(wid)
		portrait_ribbon.add_child(p_badge["frame"] as Control)

	var sub := Label.new()
	sub.text = "Play 1–5 card Poker Hands, match Card Colors to your 3D Suit Chickens, and move the Boss Rooster (×2.0 Score, +1 Stress Pip) across 9 Shifts!"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Color("e8dccb"))
	vb.add_child(sub)

	_menu_deck_box = PanelContainer.new()
	_menu_deck_box.name = "StarterDeckSelectorBox"
	_menu_deck_box.add_theme_stylebox_override("panel", _make_box(Color("282018"), Color("f4d37d"), 0.96, 10.0, 6.0, 2, 8))
	vb.add_child(_menu_deck_box)

	var deck_vb := VBoxContainer.new()
	deck_vb.add_theme_constant_override("separation", 3)
	_menu_deck_box.add_child(deck_vb)

	var deck_hdr := HBoxContainer.new()
	deck_hdr.add_theme_constant_override("separation", 8)
	deck_vb.add_child(deck_hdr)

	var prev_deck_btn := Button.new()
	prev_deck_btn.name = "DeckPrevButton"
	prev_deck_btn.text = "◀"
	prev_deck_btn.custom_minimum_size = Vector2(34.0, 28.0)
	prev_deck_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_button_colors(prev_deck_btn, Color("382d21"), Color("b8924f"), Color("fff4db"))
	prev_deck_btn.pressed.connect(func() -> void: cycle_deck_requested.emit(-1))
	deck_hdr.add_child(prev_deck_btn)

	_menu_deck_title_lbl = Label.new()
	_menu_deck_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_menu_deck_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu_deck_title_lbl.add_theme_font_override("font", display_font())
	_menu_deck_title_lbl.add_theme_font_size_override("font_size", 13)
	_menu_deck_title_lbl.add_theme_color_override("font_color", Color("f4d37d"))
	deck_hdr.add_child(_menu_deck_title_lbl)

	var next_deck_btn := Button.new()
	next_deck_btn.name = "DeckNextButton"
	next_deck_btn.text = "▶"
	next_deck_btn.custom_minimum_size = Vector2(34.0, 28.0)
	next_deck_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_button_colors(next_deck_btn, Color("382d21"), Color("b8924f"), Color("fff4db"))
	next_deck_btn.pressed.connect(func() -> void: cycle_deck_requested.emit(1))
	deck_hdr.add_child(next_deck_btn)

	_menu_deck_desc_lbl = Label.new()
	_menu_deck_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu_deck_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_menu_deck_desc_lbl.add_theme_font_size_override("font_size", 11)
	_menu_deck_desc_lbl.add_theme_color_override("font_color", Color("dfd2bf"))
	deck_vb.add_child(_menu_deck_desc_lbl)

	_menu_resume_btn = Button.new()
	_menu_resume_btn.name = "MainMenuResumeButton"
	_menu_resume_btn.visible = false
	_menu_resume_btn.text = "RESUME CURRENT SHIFT »"
	_menu_resume_btn.custom_minimum_size = Vector2(0.0, 42.0)
	_menu_resume_btn.add_theme_font_override("font", display_font())
	_menu_resume_btn.add_theme_font_size_override("font_size", 14)
	_menu_resume_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_button_colors(_menu_resume_btn, Color("4a3a18"), Color("ffd866"), Color("fff9e0"))
	_menu_resume_btn.pressed.connect(func() -> void: close_main_menu())
	vb.add_child(_menu_resume_btn)

	_menu_tutorial_btn = Button.new()
	_menu_tutorial_btn.name = "MainMenuPlayTutorialButton"
	_menu_tutorial_btn.text = "PLAY TUTORIAL & START RUN »"
	_menu_tutorial_btn.custom_minimum_size = Vector2(0.0, 44.0)
	_menu_tutorial_btn.add_theme_font_override("font", display_font())
	_menu_tutorial_btn.add_theme_font_size_override("font_size", 15)
	_menu_tutorial_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_button_colors(_menu_tutorial_btn, Color("23573d"), Color("7ef2b3"), Color("f0fff6"))
	_menu_tutorial_btn.pressed.connect(func() -> void: start_tutorial_run_requested.emit())
	vb.add_child(_menu_tutorial_btn)

	_menu_play_btn = Button.new()
	_menu_play_btn.name = "MainMenuSkipTutorialPlayButton"
	_menu_play_btn.text = "PLAY NEW RUN (SKIP TUTORIAL) »"
	_menu_play_btn.custom_minimum_size = Vector2(0.0, 40.0)
	_menu_play_btn.add_theme_font_override("font", display_font())
	_menu_play_btn.add_theme_font_size_override("font_size", 13)
	_menu_play_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_button_colors(_menu_play_btn, Color("2a3a45"), Color("6dd5ed"), Color("e8fbff"))
	_menu_play_btn.pressed.connect(func() -> void: start_quick_run_requested.emit())
	vb.add_child(_menu_play_btn)

	var menu_settings_btn := Button.new()
	menu_settings_btn.name = "MainMenuSettingsButton"
	menu_settings_btn.text = "SETTINGS  [F10]"
	menu_settings_btn.custom_minimum_size = Vector2(0.0, 36.0)
	menu_settings_btn.add_theme_font_size_override("font_size", 12)
	menu_settings_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_button_colors(menu_settings_btn, Color("2b231c"), Color("756048"), Color("dfd2bf"))
	menu_settings_btn.pressed.connect(func() -> void: open_settings_requested.emit())
	vb.add_child(menu_settings_btn)


func _sync_tutorial_coach(run_state: TributeRunState) -> void:
	if _tutorial_card == null:
		return
	var show_tut := _tutorial_step > 0 and (not _main_menu_open) and run_state.phase in [RunState.Phase.PLANNING, RunState.Phase.RESOLVING_BELL]
	_tutorial_card.visible = show_tut
	if not show_tut:
		return
	if _tutorial_portrait_tex != null:
		_tutorial_portrait_tex.texture = StampFx.portrait_for_worker(1 if _tutorial_step in [1, 2] else 0)
	match _tutorial_step:
		1:
			_tutorial_step_badge.text = "HOW TO PLAY  ·  STEP 1 OF 4"
			_tutorial_title_lbl.text = "1. SEND THE BOSS ROOSTER (×2.0 SCORE)"
			_tutorial_body_lbl.text = "Every Chicken lays 1 Egg per Hand! Wherever the Boss Rooster stands, that Chicken scores ×2.0 Points (+1 Stress Pip). Click PIP (Green Rug, Desk #2)!"
			_tutorial_prompt_lbl.text = "TRY IT: Click PIP on the 3D floor!"
			_tutorial_next_btn.text = "NEXT »"
		2:
			_tutorial_step_badge.text = "HOW TO PLAY  ·  STEP 2 OF 4"
			_tutorial_title_lbl.text = "2. POUR COFFEE ($3) FOR 2× EGGS"
			_tutorial_body_lbl.text = "Coffee ($3) clears Stress Pips AND charges that Chicken to lay DOUBLE EGGS on your next Hand!"
			_tutorial_prompt_lbl.text = "TRY IT: Click [>> COFFEE ($3) <<]!"
			_tutorial_next_btn.text = "NEXT »"
		3:
			_tutorial_step_badge.text = "HOW TO PLAY  ·  STEP 3 OF 4"
			_tutorial_title_lbl.text = "3. MATCH CARD COLORS & PLAY A HAND!"
			_tutorial_body_lbl.text = "Pick 1–5 Cards (Pairs, Straights, Flushes)! AMBER cards boost Mabel; GREEN cards boost Pip & heal Stress. Watch the gold preview bar, then click [PLAY]!"
			_tutorial_prompt_lbl.text = "TRY IT: Pick 1–5 Cards & click [PLAY]!"
			_tutorial_next_btn.text = "NEXT »"
		_:
			_tutorial_step_badge.text = "HOW TO PLAY  ·  STEP 4 OF 4"
			_tutorial_title_lbl.text = "4. WATCH 3-PIP STRESS & GROW YOUR FLOCK!"
			_tutorial_body_lbl.text = "• At 3 Stress Pips [●●●!], a Chicken hits Burnout (Crack Risk)—move the Boss Rooster or pour Coffee!\n• Beat 500 PTS in 5 Hands to hire new Suit Chickens & Relics in the Shop!"
			_tutorial_prompt_lbl.text = "Beat 500 PTS to open the Draft Shop!"
			_tutorial_next_btn.text = "LET'S PLAY! »"
	_apply_button_colors(_tutorial_next_btn, Color("23573d"), Color("228a58"), Color("f0fff6"))


func _create_persistent_hen_row(wid: int) -> Dictionary:
	var arch: Dictionary = Defs.HEN_ARCHETYPES.get(wid, {}) as Dictionary
	var arch_col := Color(String(arch.get("color", "f2ebd9")))
	var card := PanelContainer.new()
	card.name = "HenDockRow_%d" % wid
	card.visible = false
	_flock_list.add_child(card)

	var outer_v := VBoxContainer.new()
	outer_v.add_theme_constant_override("separation", 4)
	card.add_child(outer_v)

	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 7)
	outer_v.add_child(head_row)

	var p_badge := StampFx.create_portrait_badge(38.0, arch_col)
	(p_badge["tex"] as TextureRect).texture = StampFx.portrait_for_worker(wid)
	head_row.add_child(p_badge["frame"] as Control)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 1)
	head_row.add_child(text_col)

	var top_lbl := Label.new()
	top_lbl.add_theme_font_size_override("font_size", 11)
	top_lbl.add_theme_color_override("font_color", arch_col)
	text_col.add_child(top_lbl)

	var sub_lbl := Label.new()
	sub_lbl.add_theme_font_size_override("font_size", 10)
	sub_lbl.add_theme_color_override("font_color", Color("dfd2bf"))
	text_col.add_child(sub_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 4)
	outer_v.add_child(btn_row)

	var aim_btn := Button.new()
	aim_btn.name = "AimRoosterBtn_%d" % wid
	aim_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aim_btn.custom_minimum_size = Vector2(0.0, 26.0)
	aim_btn.add_theme_font_size_override("font_size", 10)
	aim_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	aim_btn.pressed.connect(func() -> void: rooster_target_requested.emit(wid))
	btn_row.add_child(aim_btn)

	var cof_btn := Button.new()
	cof_btn.name = "HenCoffeeBtn_%d" % wid
	cof_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cof_btn.custom_minimum_size = Vector2(0.0, 26.0)
	cof_btn.add_theme_font_size_override("font_size", 10)
	cof_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cof_btn.pressed.connect(func() -> void: hen_coffee_requested.emit(wid))
	btn_row.add_child(cof_btn)

	var rest_btn := Button.new()
	rest_btn.name = "HenRestBtn_%d" % wid
	rest_btn.custom_minimum_size = Vector2(46.0, 26.0)
	rest_btn.add_theme_font_size_override("font_size", 10)
	rest_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	rest_btn.pressed.connect(func() -> void: hen_rest_requested.emit(wid))
	btn_row.add_child(rest_btn)

	var swap_btn := Button.new()
	swap_btn.name = "SwapDeskBtn_%d" % wid
	swap_btn.custom_minimum_size = Vector2(48.0, 26.0)
	swap_btn.add_theme_font_size_override("font_size", 10)
	swap_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	swap_btn.pressed.connect(func() -> void: swap_hen_requested.emit(wid))
	btn_row.add_child(swap_btn)

	return {
		"card": card,
		"portrait_box": p_badge["box"],
		"top_lbl": top_lbl,
		"sub_lbl": sub_lbl,
		"aim_btn": aim_btn,
		"cof_btn": cof_btn,
		"rest_btn": rest_btn,
		"swap_btn": swap_btn,
	}


func _build_modal_layer() -> void:
	_modal_scrim = ColorRect.new()
	_modal_scrim.name = "TributeModalScrim"
	_modal_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_scrim.color = Color(0.05, 0.04, 0.03, 0.78)
	_modal_scrim.visible = false
	_modal_scrim.z_index = 45
	_modal_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_modal_scrim)

	# 1. BETWEEN-SHIFT DRAFT SHOP MODAL (Warm Walnut + Ivory Cards!)
	_shop_panel = PanelContainer.new()
	_shop_panel.name = "TributeDraftShopModal"
	_shop_panel.set_anchors_preset(Control.PRESET_CENTER)
	_shop_panel.offset_left = -504.0
	_shop_panel.offset_right = 504.0
	_shop_panel.offset_top = -306.0
	_shop_panel.offset_bottom = 306.0
	_shop_panel.add_theme_stylebox_override("panel", _make_box(Color("1e1712"), Color("e8c266"), 0.98, 18.0, 14.0, 3, 14, 8))
	_modal_scrim.add_child(_shop_panel)

	var shop_vbox := VBoxContainer.new()
	shop_vbox.add_theme_constant_override("separation", 8)
	_shop_panel.add_child(shop_vbox)

	var shop_top := HBoxContainer.new()
	shop_top.add_theme_constant_override("separation", 12)
	shop_vbox.add_child(shop_top)

	_shop_header_title = Label.new()
	_shop_header_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_header_title.add_theme_font_override("font", display_font())
	_shop_header_title.add_theme_font_size_override("font_size", 20)
	_shop_header_title.add_theme_color_override("font_color", Color("ffe083"))
	shop_top.add_child(_shop_header_title)

	_shop_bank_label = Label.new()
	_shop_bank_label.add_theme_font_override("font", display_font())
	_shop_bank_label.add_theme_font_size_override("font_size", 19)
	_shop_bank_label.add_theme_color_override("font_color", Color("8bf2ba"))
	shop_top.add_child(_shop_bank_label)

	var slide_card := PanelContainer.new()
	slide_card.add_theme_stylebox_override("panel", _make_box(Color("2e2318"), Color("d9aa55"), 0.96, 10.0, 5.0, 1, 8))
	shop_vbox.add_child(slide_card)
	var slide_row := HBoxContainer.new()
	slide_row.add_theme_constant_override("separation", 8)
	slide_card.add_child(slide_row)
	var exec_badge := StampFx.create_portrait_badge(32.0, Color("d9aa55"))
	(exec_badge["tex"] as TextureRect).texture = StampFx.portrait_for_executive(&"culture")
	slide_row.add_child(exec_badge["frame"] as Control)
	_shop_farmer_slide_label = Label.new()
	_shop_farmer_slide_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_farmer_slide_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_shop_farmer_slide_label.add_theme_font_size_override("font_size", 11)
	_shop_farmer_slide_label.add_theme_color_override("font_color", Color("f7dfb0"))
	slide_row.add_child(_shop_farmer_slide_label)

	_shop_settlement_label = Label.new()
	_shop_settlement_label.add_theme_font_size_override("font_size", 12)
	_shop_settlement_label.add_theme_color_override("font_color", Color("dfd9c8"))
	shop_vbox.add_child(_shop_settlement_label)

	_shop_next_warning_label = Label.new()
	_shop_next_warning_label.add_theme_font_override("font", display_font())
	_shop_next_warning_label.add_theme_font_size_override("font_size", 12)
	_shop_next_warning_label.add_theme_color_override("font_color", Color("ffbe70"))
	shop_vbox.add_child(_shop_next_warning_label)

	_shop_cards_row = HBoxContainer.new()
	_shop_cards_row.name = "TributeDraftCardsRow"
	_shop_cards_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_shop_cards_row.add_theme_constant_override("separation", 12)
	shop_vbox.add_child(_shop_cards_row)

	for idx in 3:
		_shop_card_widgets.append(_create_persistent_shop_card(idx))

	var pack_voucher_row := HBoxContainer.new()
	pack_voucher_row.add_theme_constant_override("separation", 8)
	shop_vbox.add_child(pack_voucher_row)

	_shop_open_pack_btn = Button.new()
	_shop_open_pack_btn.name = "ShopOpenFoilPackButton"
	_shop_open_pack_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_open_pack_btn.custom_minimum_size = Vector2(0.0, 36.0)
	_shop_open_pack_btn.expand_icon = true
	_shop_open_pack_btn.add_theme_font_override("font", display_font())
	_shop_open_pack_btn.add_theme_font_size_override("font_size", 11)
	_shop_open_pack_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_shop_open_pack_btn.pressed.connect(func() -> void: open_pack_requested.emit())
	pack_voucher_row.add_child(_shop_open_pack_btn)

	_shop_buy_voucher_btn = Button.new()
	_shop_buy_voucher_btn.name = "ShopBuyVoucherButton"
	_shop_buy_voucher_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_buy_voucher_btn.custom_minimum_size = Vector2(0.0, 36.0)
	_shop_buy_voucher_btn.add_theme_font_override("font", display_font())
	_shop_buy_voucher_btn.add_theme_font_size_override("font_size", 11)
	_shop_buy_voucher_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_shop_buy_voucher_btn.pressed.connect(func() -> void: buy_voucher_requested.emit())
	pack_voucher_row.add_child(_shop_buy_voucher_btn)

	var shop_footer := HBoxContainer.new()
	shop_footer.add_theme_constant_override("separation", 7)
	shop_vbox.add_child(shop_footer)

	_shop_recruit_btn = Button.new()
	_shop_recruit_btn.name = "ShopRecruitHenButton"
	_shop_recruit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_recruit_btn.custom_minimum_size = Vector2(0.0, 42.0)
	_shop_recruit_btn.add_theme_font_size_override("font_size", 11)
	_shop_recruit_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_shop_recruit_btn.pressed.connect(func() -> void: open_hr_draft_requested.emit())
	shop_footer.add_child(_shop_recruit_btn)

	_shop_buy_policy_btn = Button.new()
	_shop_buy_policy_btn.name = "ShopBuyPolicyButton"
	_shop_buy_policy_btn.custom_minimum_size = Vector2(168.0, 42.0)
	_shop_buy_policy_btn.clip_text = true
	_shop_buy_policy_btn.add_theme_font_size_override("font_size", 11)
	_shop_buy_policy_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_shop_buy_policy_btn.pressed.connect(func() -> void: buy_policy_requested.emit())
	shop_footer.add_child(_shop_buy_policy_btn)

	_shop_buy_memo_btn = Button.new()
	_shop_buy_memo_btn.name = "ShopBuyMemoButton"
	_shop_buy_memo_btn.custom_minimum_size = Vector2(158.0, 42.0)
	_shop_buy_memo_btn.expand_icon = true
	_shop_buy_memo_btn.clip_text = true
	_shop_buy_memo_btn.add_theme_font_size_override("font_size", 11)
	_shop_buy_memo_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_shop_buy_memo_btn.pressed.connect(func() -> void: buy_memo_requested.emit())
	shop_footer.add_child(_shop_buy_memo_btn)

	_shop_buy_stamp_btn = Button.new()
	_shop_buy_stamp_btn.name = "ShopBuyStampButton"
	_shop_buy_stamp_btn.custom_minimum_size = Vector2(166.0, 42.0)
	_shop_buy_stamp_btn.expand_icon = true
	_shop_buy_stamp_btn.clip_text = true
	_shop_buy_stamp_btn.add_theme_font_size_override("font_size", 11)
	_shop_buy_stamp_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_shop_buy_stamp_btn.pressed.connect(func() -> void: buy_stamp_requested.emit())
	shop_footer.add_child(_shop_buy_stamp_btn)

	_shop_reroll_btn = Button.new()
	_shop_reroll_btn.name = "ShopRerollButton"
	_shop_reroll_btn.custom_minimum_size = Vector2(106.0, 42.0)
	_shop_reroll_btn.add_theme_font_size_override("font_size", 11)
	_shop_reroll_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_shop_reroll_btn.pressed.connect(func() -> void: reroll_shop_requested.emit())
	shop_footer.add_child(_shop_reroll_btn)

	_shop_next_shift_btn = Button.new()
	_shop_next_shift_btn.name = "ShopStartNextShiftButton"
	_shop_next_shift_btn.custom_minimum_size = Vector2(182.0, 42.0)
	_shop_next_shift_btn.add_theme_font_override("font", display_font())
	_shop_next_shift_btn.add_theme_font_size_override("font_size", 12)
	_shop_next_shift_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_button_colors(_shop_next_shift_btn, Color("22573e"), Color("7bf0b5"), Color("f0fff6"))
	_shop_next_shift_btn.pressed.connect(func() -> void: start_next_shift_requested.emit())
	shop_footer.add_child(_shop_next_shift_btn)

	# 2. 1-OF-3 HR CANDIDATE DOSSIER DRAFT MODAL
	_hr_draft_panel = PanelContainer.new()
	_hr_draft_panel.name = "HrCandidateDossierModal"
	_hr_draft_panel.visible = false
	_hr_draft_panel.set_anchors_preset(Control.PRESET_CENTER)
	_hr_draft_panel.offset_left = -450.0
	_hr_draft_panel.offset_right = 450.0
	_hr_draft_panel.offset_top = -235.0
	_hr_draft_panel.offset_bottom = 235.0
	_hr_draft_panel.add_theme_stylebox_override("panel", _make_box(Color("f7edd8"), Color("b8822e"), 0.99, 20.0, 16.0, 3, 14, 8))
	_modal_scrim.add_child(_hr_draft_panel)

	var hr_vb := VBoxContainer.new()
	hr_vb.add_theme_constant_override("separation", 10)
	_hr_draft_panel.add_child(hr_vb)

	var hr_top := HBoxContainer.new()
	hr_vb.add_child(hr_top)
	var hr_title := Label.new()
	hr_title.text = "HR PERSONNEL ENVELOPE  ·  CHOOSE 1 SPECIALIST CANDIDATE"
	hr_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hr_title.add_theme_font_override("font", display_font())
	hr_title.add_theme_font_size_override("font_size", 18)
	hr_title.add_theme_color_override("font_color", Color("261b12"))
	hr_top.add_child(hr_title)
	var hr_cancel := Button.new()
	hr_cancel.text = "LATER"
	hr_cancel.custom_minimum_size = Vector2(76.0, 30.0)
	hr_cancel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_button_colors(hr_cancel, Color("382c21"), Color("8f7352"), Color("fff4e0"))
	hr_cancel.pressed.connect(func() -> void: close_hr_draft_requested.emit())
	hr_top.add_child(hr_cancel)

	var hr_row := HBoxContainer.new()
	hr_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hr_row.add_theme_constant_override("separation", 12)
	hr_vb.add_child(hr_row)

	for c_idx in 3:
		var c_card := PanelContainer.new()
		c_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c_card.add_theme_stylebox_override("panel", _make_box(Color("fffaf0"), Color("c49648"), 0.99, 12.0, 10.0, 2, 10, 4))
		hr_row.add_child(c_card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		c_card.add_child(cv)
		var pb := StampFx.create_portrait_badge(58.0, Color("c49648"))
		cv.add_child(pb["frame"] as Control)
		var n_lbl := Label.new()
		n_lbl.add_theme_font_override("font", display_font())
		n_lbl.add_theme_font_size_override("font_size", 15)
		n_lbl.add_theme_color_override("font_color", Color("211810"))
		cv.add_child(n_lbl)
		var tr_lbl := Label.new()
		tr_lbl.add_theme_font_override("font", display_font())
		tr_lbl.add_theme_font_size_override("font_size", 11)
		cv.add_child(tr_lbl)
		var d_lbl := Label.new()
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		d_lbl.add_theme_font_size_override("font_size", 11)
		d_lbl.add_theme_color_override("font_color", Color("3d2f22"))
		cv.add_child(d_lbl)
		var h_btn := Button.new()
		h_btn.custom_minimum_size = Vector2(0.0, 38.0)
		h_btn.add_theme_font_override("font", display_font())
		h_btn.add_theme_font_size_override("font_size", 13)
		h_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		h_btn.pressed.connect(func() -> void: pick_hr_candidate_requested.emit(c_idx))
		cv.add_child(h_btn)
		_hr_candidate_widgets.append({
			"card": c_card,
			"tex": pb["tex"],
			"name_lbl": n_lbl,
			"trait_lbl": tr_lbl,
			"desc_lbl": d_lbl,
			"btn": h_btn,
		})

	# 2b. FOIL BOOSTER PACK OPENING CEREMONY MODAL (CHOOSE 1 OF 3!)
	_pack_panel = PanelContainer.new()
	_pack_panel.name = "FoilBoosterPackModal"
	_pack_panel.visible = false
	_pack_panel.set_anchors_preset(Control.PRESET_CENTER)
	_pack_panel.offset_left = -460.0
	_pack_panel.offset_right = 460.0
	_pack_panel.offset_top = -230.0
	_pack_panel.offset_bottom = 230.0
	_pack_panel.add_theme_stylebox_override("panel", _make_box(Color("161224"), Color("df88ff"), 0.99, 20.0, 16.0, 3, 14, 10))
	_modal_scrim.add_child(_pack_panel)

	var pk_vb := VBoxContainer.new()
	pk_vb.add_theme_constant_override("separation", 10)
	_pack_panel.add_child(pk_vb)

	var pk_top := HBoxContainer.new()
	pk_vb.add_child(pk_top)
	var pk_hdr_vb := VBoxContainer.new()
	pk_hdr_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pk_top.add_child(pk_hdr_vb)
	_pack_title_lbl = Label.new()
	_pack_title_lbl.add_theme_font_override("font", display_font())
	_pack_title_lbl.add_theme_font_size_override("font_size", 19)
	_pack_title_lbl.add_theme_color_override("font_color", Color("f7d6ff"))
	pk_hdr_vb.add_child(_pack_title_lbl)
	_pack_sub_lbl = Label.new()
	_pack_sub_lbl.add_theme_font_size_override("font_size", 12)
	_pack_sub_lbl.add_theme_color_override("font_color", Color("d8c8eb"))
	pk_hdr_vb.add_child(_pack_sub_lbl)

	var pk_skip := Button.new()
	pk_skip.text = "SKIP PACK"
	pk_skip.custom_minimum_size = Vector2(96.0, 32.0)
	pk_skip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_button_colors(pk_skip, Color("2e2238"), Color("9975b8"), Color("f0e2ff"))
	pk_skip.pressed.connect(func() -> void: skip_pack_requested.emit())
	pk_top.add_child(pk_skip)

	var pk_row := HBoxContainer.new()
	pk_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pk_row.add_theme_constant_override("separation", 14)
	pk_vb.add_child(pk_row)

	for p_idx in 3:
		var p_card := PanelContainer.new()
		p_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p_card.clip_contents = true
		p_card.add_theme_stylebox_override("panel", _make_box(Color("fcf5e6"), Color("df88ff"), 0.99, 14.0, 12.0, 3, 12, 6))
		pk_row.add_child(p_card)

		var p_foil := ColorRect.new()
		p_foil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		p_foil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pf_mat := ShaderMaterial.new()
		pf_mat.shader = CardFoilShader
		pf_mat.set_shader_parameter("foil_tint", Color(0.92, 0.52, 1.0, 0.24))
		pf_mat.set_shader_parameter("prism_mix", 0.65)
		p_foil.material = pf_mat
		p_card.add_child(p_foil)

		var p_cv := VBoxContainer.new()
		p_cv.add_theme_constant_override("separation", 7)
		p_card.add_child(p_cv)

		var p_badge := Label.new()
		p_badge.add_theme_font_override("font", display_font())
		p_badge.add_theme_font_size_override("font_size", 11)
		p_cv.add_child(p_badge)

		var p_art := TextureRect.new()
		p_art.custom_minimum_size = Vector2(0.0, 68.0)
		p_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		p_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p_cv.add_child(p_art)

		var p_name := Label.new()
		p_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		p_name.add_theme_font_override("font", display_font())
		p_name.add_theme_font_size_override("font_size", 15)
		p_name.add_theme_color_override("font_color", Color("1f1629"))
		p_cv.add_child(p_name)

		var p_desc := Label.new()
		p_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		p_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		p_desc.add_theme_font_size_override("font_size", 11)
		p_desc.add_theme_color_override("font_color", Color("382945"))
		p_cv.add_child(p_desc)

		var p_btn := Button.new()
		p_btn.custom_minimum_size = Vector2(0.0, 38.0)
		p_btn.add_theme_font_override("font", display_font())
		p_btn.add_theme_font_size_override("font_size", 13)
		p_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		p_btn.pressed.connect(func() -> void: pick_pack_requested.emit(p_idx))
		p_cv.add_child(p_btn)

		_pack_choice_widgets.append({
			"card": p_card,
			"badge": p_badge,
			"art": p_art,
			"name": p_name,
			"desc": p_desc,
			"btn": p_btn,
		})

	# 3. VICTORY / GAME OVER MODAL
	_end_panel = PanelContainer.new()
	_end_panel.name = "TributeRunEndModal"
	_end_panel.set_anchors_preset(Control.PRESET_CENTER)
	_end_panel.offset_left = -310.0
	_end_panel.offset_right = 310.0
	_end_panel.offset_top = -190.0
	_end_panel.offset_bottom = 190.0
	_end_panel.visible = false
	_end_panel.add_theme_stylebox_override("panel", _make_box(Color("1e1712"), Color("e8b954"), 0.98, 20.0, 18.0, 3, 12, 8))
	_modal_scrim.add_child(_end_panel)

	var end_vbox := VBoxContainer.new()
	end_vbox.add_theme_constant_override("separation", 12)
	_end_panel.add_child(end_vbox)

	_end_title_label = Label.new()
	_end_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title_label.add_theme_font_override("font", display_font())
	_end_title_label.add_theme_font_size_override("font_size", 22)
	end_vbox.add_child(_end_title_label)

	_end_subtitle_label = Label.new()
	_end_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_subtitle_label.add_theme_font_size_override("font_size", 13)
	_end_subtitle_label.add_theme_color_override("font_color", Color("e6dac8"))
	end_vbox.add_child(_end_subtitle_label)

	var end_stats_card := PanelContainer.new()
	end_stats_card.add_theme_stylebox_override("panel", _make_box(Color("140f0c"), Color("6e5536"), 0.95, 12.0, 10.0, 1, 8))
	end_vbox.add_child(end_stats_card)
	_end_stats_label = Label.new()
	_end_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_stats_label.add_theme_font_size_override("font_size", 13)
	_end_stats_label.add_theme_color_override("font_color", Color("f2ebd9"))
	end_stats_card.add_child(_end_stats_label)

	var end_btns := HBoxContainer.new()
	end_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	end_btns.add_theme_constant_override("separation", 12)
	end_vbox.add_child(end_btns)

	_end_overtime_btn = Button.new()
	_end_overtime_btn.name = "EnterEndlessOvertimeButton"
	_end_overtime_btn.text = "ENTER ENDLESS OVERTIME (SHIFT 10+) »"
	_end_overtime_btn.custom_minimum_size = Vector2(265.0, 42.0)
	_end_overtime_btn.add_theme_font_override("font", display_font())
	_end_overtime_btn.add_theme_font_size_override("font_size", 13)
	_end_overtime_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_button_colors(_end_overtime_btn, Color("451d47"), Color("ff80d5"), Color("ffe8f7"))
	_end_overtime_btn.pressed.connect(func() -> void: enter_overtime_requested.emit())
	end_btns.add_child(_end_overtime_btn)

	_end_restart_btn = Button.new()
	_end_restart_btn.name = "RunItBackButton"
	_end_restart_btn.text = "RUN IT BACK! (SHIFT 1)"
	_end_restart_btn.custom_minimum_size = Vector2(230.0, 42.0)
	_end_restart_btn.add_theme_font_override("font", display_font())
	_end_restart_btn.add_theme_font_size_override("font_size", 13)
	_end_restart_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_button_colors(_end_restart_btn, Color("224d3b"), Color("7ce8b0"), Color("ebfff4"))
	_end_restart_btn.pressed.connect(func() -> void: restart_run_requested.emit())
	end_btns.add_child(_end_restart_btn)


func _create_persistent_shop_card(index: int) -> Dictionary:
	var card := PanelContainer.new()
	card.name = "ShopOfferCard_%d" % index
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.clip_contents = true
	card.visible = false
	_shop_cards_row.add_child(card)

	var overlay_host := Control.new()
	overlay_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(overlay_host)

	var foil_rect := ColorRect.new()
	foil_rect.name = "FoilSheenOverlay"
	foil_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	foil_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foil_rect.visible = false
	var foil_mat := ShaderMaterial.new()
	foil_mat.shader = CardFoilShader
	foil_rect.material = foil_mat
	overlay_host.add_child(foil_rect)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	card.add_child(vb)

	var rar_lbl := Label.new()
	rar_lbl.add_theme_font_override("font", display_font())
	rar_lbl.add_theme_font_size_override("font_size", 10)
	vb.add_child(rar_lbl)

	var art_tex := TextureRect.new()
	art_tex.name = "RelicCardArt"
	art_tex.custom_minimum_size = Vector2(0.0, 106.0)
	art_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(art_tex)

	var title_lbl := Label.new()
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.add_theme_font_override("font", display_font())
	title_lbl.add_theme_font_size_override("font_size", 14)
	vb.add_child(title_lbl)

	var stack_lbl := Label.new()
	stack_lbl.add_theme_font_size_override("font_size", 10)
	stack_lbl.add_theme_color_override("font_color", Color("6e5a44"))
	vb.add_child(stack_lbl)

	var desc_lbl := Label.new()
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_lbl.add_theme_font_size_override("font_size", 11)
	vb.add_child(desc_lbl)

	var buy_btn := Button.new()
	buy_btn.name = "BuyShopOfferButton_%d" % index
	buy_btn.custom_minimum_size = Vector2(0.0, 36.0)
	buy_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	buy_btn.add_theme_font_override("font", display_font())
	buy_btn.add_theme_font_size_override("font_size", 13)
	buy_btn.pressed.connect(func() -> void: buy_offer_requested.emit(index))
	vb.add_child(buy_btn)

	card.mouse_entered.connect(func() -> void:
		card.pivot_offset = card.size * 0.5
		var tw := create_tween()
		tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(card, "scale", Vector2.ONE * 1.03, 0.14)
	)
	card.mouse_exited.connect(func() -> void:
		card.pivot_offset = card.size * 0.5
		var tw := create_tween()
		tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(card, "scale", Vector2.ONE, 0.14)
	)

	return {
		"card": card,
		"foil_rect": foil_rect,
		"foil_mat": foil_mat,
		"art_tex": art_tex,
		"rar_lbl": rar_lbl,
		"title_lbl": title_lbl,
		"stack_lbl": stack_lbl,
		"desc_lbl": desc_lbl,
		"buy_btn": buy_btn,
	}


func _select_tab(tab_id: StringName) -> void:
	_active_tab = tab_id
	_flock_page.visible = tab_id == &"flock"
	_relics_page.visible = tab_id == &"relics"
	_run_page.visible = tab_id == &"run"
	for key in _tab_buttons.keys():
		var btn := _tab_buttons[key] as Button
		var sel: bool = key == tab_id
		_apply_button_colors(
			btn,
			Color("423424") if sel else Color("261e16"),
			Color("f4d37d") if sel else Color("5c4a36"),
			Color("fff1bd") if sel else Color("c7b8a3"),
		)


func _count_employed(sim: Object) -> int:
	var n := 0
	for w_val in sim.workers:
		var w := w_val as ChickenState
		if w != null and w.employed:
			n += 1
	return n


func _sync_dock_pages(run_state: TributeRunState, sim: Object, bank_cents: int, resolving_bell: bool) -> void:
	var pinned := run_state.pinned_rooster_worker_id
	var pinned_desk := pinned
	if pinned >= 0:
		for pw_val in sim.workers:
			var pw := pw_val as ChickenState
			if pw != null and pw.id == pinned and pw.employed:
				pinned_desk = pw.desk_index
				break
	var r_mult := 2.0 + float(run_state.relic_stacks(&"rooster_megaphone")) * 0.60
	_rooster_status_lbl.text = (
		"BOSS SUPERVISING: Desk #%d (×%.1f Score, +1 Stress Pip)." % [pinned_desk + 1, r_mult]
		if pinned >= 0 else
		"BOSS IDLE: Click any Chicken for ×%.1f Score!" % r_mult
	)
	var c_cost := run_state.coffee_cost_cents()
	var employed_count := 0
	for wid in 6:
		var row_ui: Dictionary = _flock_row_widgets[wid] as Dictionary
		var card := row_ui["card"] as PanelContainer
		var w: ChickenState = null
		for w_val in sim.workers:
			var cand := w_val as ChickenState
			if cand != null and cand.id == wid:
				w = cand
				break
		if w == null or not w.employed:
			card.visible = false
			continue
		employed_count += 1
		card.visible = true
		var arch: Dictionary = Defs.HEN_ARCHETYPES.get(w.id, {}) as Dictionary
		var is_pinned := w.id == pinned
		var is_charged := run_state.espresso_charged_workers.has(w.id)
		var pips := TributeRunState.stress_pips_for_value(w.stress)
		var pip_txt: String = ["○○○", "●○○", "●●○", "●●● BURNOUT!"][clampi(pips, 0, 3)]
		card.add_theme_stylebox_override(
			"panel",
			_make_box(Color("2e2318") if is_pinned else Color("241c15"), Color("ffa35c") if is_pinned else Color("66533e"), 0.96, 8.0, 5.0, 2 if is_pinned else 1, 6),
		)
		var top_lbl := row_ui["top_lbl"] as Label
		top_lbl.text = "#%d %s · %s" % [w.desk_index + 1, String(arch.get("suit_label", "SUIT")), w.display_name.to_upper()]
		var sub_lbl := row_ui["sub_lbl"] as Label
		sub_lbl.text = "%s · Stress [%s]" % [String(arch.get("tag", "")), pip_txt]

		var aim_btn := row_ui["aim_btn"] as Button
		aim_btn.disabled = resolving_bell
		aim_btn.text = "★ BOSS ON" if is_pinned else "BOSS ×%.1f" % r_mult
		_apply_button_colors(aim_btn, Color("42291d") if is_pinned else Color("2e251d"), Color("ffa366") if is_pinned else Color("6e5a44"), Color("ffe6d1"))

		var cof_btn := row_ui["cof_btn"] as Button
		var can_cof := (not resolving_bell) and (not is_charged) and bank_cents >= c_cost
		cof_btn.disabled = not can_cof
		cof_btn.text = "2× ARMED" if is_charged else ("COFFEE $%d" % (c_cost / 100))
		_apply_button_colors(cof_btn, Color("1f424d") if can_cof else Color("241e19"), Color("6fd4e8") if can_cof else Color("4a4037"), Color("e6fbff"))

		var rest_btn := row_ui["rest_btn"] as Button
		var can_rst := (not resolving_bell) and run_state.free_couch_rests_left > 0 and w.stress > 1.0
		rest_btn.disabled = not can_rst
		rest_btn.text = "REST"
		_apply_button_colors(rest_btn, Color("26392b") if can_rst else Color("241e19"), Color("8ed698") if can_rst else Color("4a4037"), Color("ebffed"))

		var swap_btn := row_ui["swap_btn"] as Button
		swap_btn.disabled = resolving_bell
		swap_btn.text = "SWAP"
		_apply_button_colors(swap_btn, Color("2e251d"), Color("6e5a44"), Color("efe0cc"))

	if employed_count < 6:
		var h_cost := Defs.hen_plot_unlock_cost_cents(employed_count)
		var can_buy := (not resolving_bell) and bank_cents >= h_cost
		_recruit_dock_btn.disabled = not can_buy
		_recruit_dock_btn.text = "+ DRAFT 1-OF-3 SPECIALIST HEN · $%d" % (h_cost / 100)
		_apply_button_colors(_recruit_dock_btn, Color("214938") if can_buy else Color("241e1a"), Color("72e5ab") if can_buy else Color("4d4239"), Color("ebfff4"))
	else:
		_recruit_dock_btn.disabled = true
		_recruit_dock_btn.text = "ALL 6 PERCHES ACTIVE"
		_apply_button_colors(_recruit_dock_btn, Color("192a26"), Color("4a7a67"), Color("9ed4be"))

	var has_any_relic := not run_state.owned_relics.is_empty()
	_relic_empty_lbl.visible = not has_any_relic
	if not has_any_relic:
		_relic_empty_lbl.text = "No Relics drafted yet! Clear Shift Quota to open the Draft Shop."
	for r_id_val in Defs.RELIC_ORDER:
		var r_id := r_id_val as StringName
		var rw: Dictionary = _relic_row_widgets[r_id] as Dictionary
		var r_card := rw["card"] as PanelContainer
		var st := run_state.relic_stacks(r_id)
		r_card.visible = st > 0
		if st > 0:
			var def: Dictionary = Defs.RELIC_DEFS[r_id] as Dictionary
			(rw["title"] as Label).text = "%s  (×%d / %d)" % [String(def.get("title", "")), st, int(def.get("max_stacks", 1))]

	_run_stats_label.text = (
		"Shifts Cleared: %d / 9\nBest Egg: %d PTS  ·  Best Bell: %d PTS\nDeck Size: %d Claim Cards" % [
			run_state.shifts_cleared,
			run_state.best_egg_pts,
			run_state.best_bell_pts,
			run_state.claim_deck.size(),
		]
	)


func _sync_modals(run_state: TributeRunState, sim: Object, bank_cents: int) -> void:
	if run_state.booster_pack_open and not run_state.booster_pack_choices.is_empty():
		_modal_scrim.visible = true
		_pack_panel.visible = true
		_hr_draft_panel.visible = false
		_shop_panel.visible = false
		_end_panel.visible = false
		var is_arc := run_state.booster_pack_kind == &"arcana_dossier_pack"
		_pack_title_lbl.text = "★ FOIL %s PACK RIPPED OPEN! · CHOOSE 1 OF 3" % ("HR ARCANA" if is_arc else "CELESTIAL POLICY")
		_pack_sub_lbl.text = (
			"Sculpt your %d-card Claim Deck right now (Burn junk forever, Xerox-clone cards, or coat ×2.0 Glass / Omni-Wild)!" % run_state.claim_deck.size()
			if is_arc else
			"Permanently surge one of your Bureau Hand Policy levels for massive Chips × Mult scaling!"
		)
		for idx in _pack_choice_widgets.size():
			var pw: Dictionary = _pack_choice_widgets[idx] as Dictionary
			var p_card := pw["card"] as PanelContainer
			if idx >= run_state.booster_pack_choices.size():
				p_card.visible = false
				continue
			p_card.visible = true
			var ch: Dictionary = run_state.booster_pack_choices[idx] as Dictionary
			var col := Color(String(ch.get("color", "df88ff")))
			p_card.add_theme_stylebox_override("panel", _make_box(Color("fcf5e6"), col.darkened(0.15), 0.99, 14.0, 12.0, 3, 12, 6))
			var b_lbl := pw["badge"] as Label
			b_lbl.text = "FOIL PULL  ·  [%s]" % String(ch.get("badge", ""))
			b_lbl.add_theme_color_override("font_color", col.darkened(0.32))
			var art := pw["art"] as TextureRect
			if StringName(ch.get("kind", &"memo")) == &"memo":
				art.texture = CardArt.memo_texture(StringName(ch.get("id", &"burn_shredder")))
			else:
				art.texture = CardArt.booster_pack_texture(&"celestial_policy_pack")
			(pw["name"] as Label).text = String(ch.get("title", ""))
			(pw["desc"] as Label).text = String(ch.get("description", ""))
			var btn := pw["btn"] as Button
			btn.text = "APPLY NOW! »"
			_apply_button_colors(btn, Color("3c1d52") if is_arc else Color("19425e"), col, Color("fff5ff"))
		return

	if _pack_panel != null:
		_pack_panel.visible = false

	if run_state.hr_draft_open and not run_state.recruit_candidates.is_empty():
		_modal_scrim.visible = true
		_hr_draft_panel.visible = true
		_shop_panel.visible = false
		_end_panel.visible = false
		for idx in _hr_candidate_widgets.size():
			var cw: Dictionary = _hr_candidate_widgets[idx] as Dictionary
			var card := cw["card"] as PanelContainer
			if idx >= run_state.recruit_candidates.size():
				card.visible = false
				continue
			card.visible = true
			var cand: Dictionary = run_state.recruit_candidates[idx] as Dictionary
			var wid := int(cand.get("worker_id", 0))
			var cost := int(cand.get("cost_cents", 2200))
			var can_afford := bank_cents >= cost
			(cw["tex"] as TextureRect).texture = StampFx.portrait_for_worker(wid)
			(cw["name_lbl"] as Label).text = "%s  ·  %s" % [String(cand.get("name", "HEN")).to_upper(), String(cand.get("role", ""))]
			var tr_lbl := cw["trait_lbl"] as Label
			tr_lbl.text = "★ TRAIT: %s  |  %s" % [String(cand.get("trait_badge", "")), String(cand.get("arch_tag", ""))]
			tr_lbl.add_theme_color_override("font_color", Color("9e4b14"))
			(cw["desc_lbl"] as Label).text = "%s\n\n• Bonus Passive: %s" % [
				String(cand.get("arch_summary", "")),
				String(cand.get("trait_summary", "")),
			]
			var btn := cw["btn"] as Button
			btn.disabled = not can_afford
			btn.text = "HIRE %s · $%d" % [String(cand.get("name", "HEN")).to_upper(), cost / 100]
			_apply_button_colors(btn, Color("22573e") if can_afford else Color("42382f"), Color("34b87a") if can_afford else Color("786858"), Color("f4fff8"))
		return

	_hr_draft_panel.visible = false
	if run_state.phase in [RunState.Phase.PLANNING, RunState.Phase.RESOLVING_BELL]:
		_modal_scrim.visible = false
		return

	_modal_scrim.visible = true
	if run_state.phase == RunState.Phase.SHOP:
		_shop_panel.visible = true
		_end_panel.visible = false
		var st := run_state.last_settlement
		_shop_header_title.text = "SHIFT %d QUOTA CLEARED!  ·  COOP DRAFT SHOP" % int(st.get("shift_number", run_state.shift_number))
		_shop_bank_label.text = "CASH: $%d" % (bank_cents / 100)
		_shop_farmer_slide_label.text = StampFx.farmer_slide_headline(
			int(st.get("shift_number", run_state.shift_number)),
			int(st.get("quota_pts", run_state.quota_pts)),
			int(st.get("target_pts", run_state.quota_target_pts)),
			int(st.get("unused_bells", 0)),
		)
		_shop_settlement_label.text = (
			"Scored %d / %d PTS   ·   Shift Pay +$%d   ·   %d Unused Hand%s +$%d   ·   Overkill +$%d   ·   Interest +$%d   =   +$%d CASH!" % [
				int(st.get("quota_pts", 0)),
				int(st.get("target_pts", 0)),
				int(st.get("base_pay_cents", 0)) / 100,
				int(st.get("unused_bells", 0)),
				"" if int(st.get("unused_bells", 0)) == 1 else "s",
				int(st.get("unused_bell_bonus_cents", 0)) / 100,
				int(st.get("overkill_bonus_cents", 0)) / 100,
				int(st.get("interest_cents", 0)) / 100,
				int(st.get("total_bank_gain_cents", 0)) / 100,
			]
		)
		var nxt_shift := run_state.shift_number + 1
		var nxt_target := Defs.quota_target_for_shift(nxt_shift)
		var nxt_boss := Defs.boss_audit_for_shift(nxt_shift)
		if not nxt_boss.is_empty():
			_shop_next_warning_label.text = "! UP NEXT — SHIFT %d (%d PTS): %s — %s" % [
				nxt_shift,
				nxt_target,
				String(nxt_boss.get("title", "")),
				String(nxt_boss.get("subtitle", "")),
			]
		else:
			_shop_next_warning_label.text = "UP NEXT — SHIFT %d QUOTA: %d PTS IN %d HANDS" % [nxt_shift, nxt_target, run_state.bells_max]

		for idx in _shop_card_widgets.size():
			var cw: Dictionary = _shop_card_widgets[idx] as Dictionary
			var card := cw["card"] as PanelContainer
			if idx >= run_state.shop_offers.size():
				card.visible = false
				continue
			card.visible = true
			_update_persistent_shop_card(cw, run_state.shop_offers[idx], bank_cents)

		if _shop_open_pack_btn != null:
			var pk_offer := run_state.shop_pack_offer
			if pk_offer.is_empty():
				_shop_open_pack_btn.visible = false
			else:
				_shop_open_pack_btn.visible = true
				var pk_id := StringName(pk_offer.get("id", &"arcana_dossier_pack"))
				var pk_sold := bool(pk_offer.get("sold", false))
				var pk_cost := int(pk_offer.get("cost_cents", 600))
				var can_pk := (not pk_sold) and bank_cents >= pk_cost
				_shop_open_pack_btn.disabled = not can_pk
				_shop_open_pack_btn.icon = CardArt.booster_pack_texture(pk_id)
				_shop_open_pack_btn.tooltip_text = String(pk_offer.get("description", ""))
				_shop_open_pack_btn.text = "PACK OPENED!" if pk_sold else ("★ %s  ·  RIP OPEN $%d" % [String(pk_offer.get("title", "FOIL PACK")), pk_cost / 100])
				_apply_button_colors(_shop_open_pack_btn, Color("3a1c4d") if can_pk else Color("28211b"), Color("df88ff") if can_pk else Color("54473a"), Color("fbf0ff"))

		if _shop_buy_voucher_btn != null:
			var v_offer := run_state.shop_voucher_offer
			if v_offer.is_empty():
				_shop_buy_voucher_btn.visible = false
			else:
				_shop_buy_voucher_btn.visible = true
				var v_sold := bool(v_offer.get("sold", false))
				var v_cost := int(v_offer.get("cost_cents", 1200))
				var can_v := (not v_sold) and bank_cents >= v_cost
				_shop_buy_voucher_btn.disabled = not can_v
				_shop_buy_voucher_btn.tooltip_text = String(v_offer.get("description", ""))
				_shop_buy_voucher_btn.text = "REDEEMED!" if v_sold else ("★ %s  ·  $%d" % [String(v_offer.get("short", "VOUCHER")), v_cost / 100])
				_apply_button_colors(_shop_buy_voucher_btn, Color("3d3015") if can_v else Color("28211b"), Color("ffd866") if can_v else Color("54473a"), Color("fff9e3"))

		var employed := _count_employed(sim)
		if employed < 6:
			var h_cost := Defs.hen_plot_unlock_cost_cents(employed)
			var afford_h := bank_cents >= h_cost
			_shop_recruit_btn.disabled = not afford_h
			_shop_recruit_btn.text = "+ DRAFT 1-OF-3 HEN · $%d" % (h_cost / 100)
			_apply_button_colors(_shop_recruit_btn, Color("214738") if afford_h else Color("28211b"), Color("72e5ab") if afford_h else Color("54473a"), Color("ebfff4"))
		else:
			_shop_recruit_btn.disabled = true
			_shop_recruit_btn.text = "6/6 PERCHES FULL"
			_apply_button_colors(_shop_recruit_btn, Color("192a26"), Color("4a7a67"), Color("9ed4be"))

		if _shop_buy_policy_btn != null:
			var p_offer := run_state.shop_policy_offer
			if p_offer.is_empty():
				_shop_buy_policy_btn.visible = false
			else:
				_shop_buy_policy_btn.visible = true
				var p_sold := bool(p_offer.get("sold", false))
				var p_cost := int(p_offer.get("cost_cents", 800))
				var can_p := (not p_sold) and bank_cents >= p_cost
				_shop_buy_policy_btn.disabled = not can_p
				_shop_buy_policy_btn.tooltip_text = String(p_offer.get("description", ""))
				_shop_buy_policy_btn.text = "UPGRADED!" if p_sold else ("%s · $%d" % [String(p_offer.get("short", "POLICY")), p_cost / 100])
				_apply_button_colors(_shop_buy_policy_btn, Color("1c3952") if can_p else Color("28211b"), Color("6fd8ff") if can_p else Color("54473a"), Color("eefaff"))

		if _shop_buy_memo_btn != null:
			var m_offer := run_state.shop_memo_offer
			if m_offer.is_empty():
				_shop_buy_memo_btn.visible = false
			else:
				_shop_buy_memo_btn.visible = true
				var m_id := StringName(m_offer.get("id", &"pizza_party_memo"))
				var m_sold := bool(m_offer.get("sold", false))
				var m_cost := int(m_offer.get("cost_cents", 700))
				var pocket_full := run_state.pocket_memos.size() >= Defs.MAX_POCKET_MEMOS
				var can_m := (not m_sold) and (not pocket_full) and bank_cents >= m_cost
				_shop_buy_memo_btn.disabled = not can_m
				_shop_buy_memo_btn.icon = CardArt.memo_texture(m_id)
				_shop_buy_memo_btn.tooltip_text = String(m_offer.get("description", ""))
				_shop_buy_memo_btn.text = "FILED!" if m_sold else ("FULL" if pocket_full else ("%s $%d" % [String(m_offer.get("short", "MEMO")), m_cost / 100]))
				_apply_button_colors(_shop_buy_memo_btn, Color("263a2a") if can_m else Color("28211b"), Color("92e8a7") if can_m else Color("54473a"), Color("f2fff5"))

		if _shop_buy_stamp_btn != null:
			var st_offer := run_state.shop_stamp_offer
			if st_offer.is_empty():
				_shop_buy_stamp_btn.visible = false
			else:
				_shop_buy_stamp_btn.visible = true
				var st_seal := StringName(st_offer.get("seal", &"red_encore"))
				var st_sold := bool(st_offer.get("sold", false))
				var st_cost := int(st_offer.get("cost_cents", 900))
				var can_st := (not st_sold) and bank_cents >= st_cost
				_shop_buy_stamp_btn.disabled = not can_st
				_shop_buy_stamp_btn.icon = CardArt.stamp_pack_texture(st_seal)
				_shop_buy_stamp_btn.tooltip_text = String(st_offer.get("description", ""))
				_shop_buy_stamp_btn.text = "STAMPED!" if st_sold else ("%s · $%d" % [String(st_offer.get("short", "STAMP")), st_cost / 100])
				_apply_button_colors(_shop_buy_stamp_btn, Color("3b1e2e") if can_st else Color("28211b"), Color("ff78a8") if can_st else Color("54473a"), Color("fff2f8"))

		var r_cost := run_state.current_reroll_cost_cents()
		var can_reroll := bank_cents >= r_cost
		_shop_reroll_btn.disabled = not can_reroll
		_shop_reroll_btn.text = "REROLL $%d" % (r_cost / 100)
		_apply_button_colors(_shop_reroll_btn, Color("382d22") if can_reroll else Color("261f19"), Color("d9b366") if can_reroll else Color("54473a"), Color("fff5de"))
		_shop_next_shift_btn.text = "SHIFT %d (%d) »" % [nxt_shift, nxt_target]
		return

	_shop_panel.visible = false
	_end_panel.visible = true
	var is_win := run_state.phase == RunState.Phase.VICTORY
	_end_overtime_btn.visible = is_win
	if is_win:
		_end_title_label.text = "GOLDEN DEED WON — COOP BOUGHT OUT!"
		_end_title_label.add_theme_color_override("font_color", Color("ffe074"))
		_end_subtitle_label.text = "You crushed all 9 Shifts! Take a victory lap or push your deck into Endless Overtime!"
	else:
		var short_pts := int(run_state.last_settlement.get("shortfall_pts", 0))
		_end_title_label.text = "ROTISSERIE NOTICE — OUT OF BELLS!"
		_end_title_label.add_theme_color_override("font_color", Color("ff8080"))
		_end_subtitle_label.text = "Shift %d ended %d PTS short (%d / %d PTS). Sculpt your Claim Deck, aim Blueprint Relics, and run it back!" % [
			run_state.shift_number,
			short_pts,
			run_state.quota_pts,
			run_state.quota_target_pts,
		]
	_end_stats_label.text = (
		"Shifts Cleared: %d   ·   Lifetime Score: %d PTS\nBest Egg: %d PTS   ·   Best Bell: %d PTS" % [
			run_state.shifts_cleared,
			run_state.total_pts_in_run,
			run_state.best_egg_pts,
			run_state.best_bell_pts,
		]
	)


func _update_persistent_shop_card(cw: Dictionary, offer: Dictionary, bank_cents: int) -> void:
	# Bright Ivory Physical Trading Cards in the Draft Shop too!
	var rarity := StringName(offer.get("rarity", &"common"))
	var border_col := Color("288a6e")
	var rarity_text := "COMMON GADGET"
	if rarity == &"uncommon":
		border_col = Color("c98218")
		rarity_text = "UNCOMMON SYNERGY"
	elif rarity == &"rare":
		border_col = Color("c92b7c")
		rarity_text = "RARE RELIC"
	var sold := bool(offer.get("sold", false))
	var cost := int(offer.get("cost_cents", 2000))
	var affordable := (not sold) and bank_cents >= cost

	var card := cw["card"] as PanelContainer
	card.add_theme_stylebox_override(
		"panel",
		_make_box(Color("fbf4e3") if not sold else Color("cfc7b8"), border_col if not sold else Color("7a7062"), 0.99, 12.0, 10.0, 3, 11, 5),
	)
	var art_tex := cw.get("art_tex") as TextureRect
	if art_tex != null:
		art_tex.texture = CardArt.relic_texture(StringName(offer.get("id", &"rubber_stamp_turbo")))
		art_tex.modulate = Color(1.0, 1.0, 1.0, 1.0) if not sold else Color(0.6, 0.6, 0.6, 0.72)
	var foil_rect := cw.get("foil_rect") as ColorRect
	var foil_mat := cw.get("foil_mat") as ShaderMaterial
	if foil_rect != null and foil_mat != null:
		var show_foil := (not sold) and rarity in [&"uncommon", &"rare"]
		foil_rect.visible = show_foil
		if show_foil:
			foil_mat.set_shader_parameter("foil_tint", Color(1.0, 0.45, 0.82, 0.24) if rarity == &"rare" else Color(1.0, 0.82, 0.36, 0.20))
			foil_mat.set_shader_parameter("prism_mix", 0.58 if rarity == &"rare" else 0.22)

	var rar_lbl := cw["rar_lbl"] as Label
	rar_lbl.text = "%s  ·  [%s]" % [rarity_text, String(offer.get("badge", ""))]
	rar_lbl.add_theme_color_override("font_color", border_col)

	var title_lbl := cw["title_lbl"] as Label
	title_lbl.text = String(offer.get("title", ""))
	title_lbl.add_theme_color_override("font_color", Color("1f1710") if not sold else Color("635a50"))

	var stack_lbl := cw["stack_lbl"] as Label
	stack_lbl.text = "Owned: %d / %d" % [int(offer.get("owned", 0)), int(offer.get("max_stacks", 1))]

	var desc_lbl := cw["desc_lbl"] as Label
	desc_lbl.text = String(offer.get("description", ""))
	desc_lbl.add_theme_color_override("font_color", Color("362a1e") if not sold else Color("6e6459"))

	var buy_btn := cw["buy_btn"] as Button
	buy_btn.disabled = not affordable
	buy_btn.text = "DRAFTED!" if sold else ("DRAFT  ·  $%d" % (cost / 100))
	_apply_button_colors(
		buy_btn,
		Color("21593d") if affordable else Color("453c33"),
		border_col if affordable else Color("706355"),
		Color("f5fff8") if affordable else Color("bfb3a4"),
	)


func _apply_ivory_card_style(btn: Button, bg: Color, border: Color, border_w: int) -> void:
	var key := "iv:%s|%s|%d" % [bg.to_html(false), border.to_html(false), border_w]
	if _button_style_cache.get(btn.get_instance_id(), "") == key:
		return
	_button_style_cache[btn.get_instance_id()] = key
	var normal := _make_box(bg, border, 0.99, 5.0, 4.0, border_w, 9, 5)
	var hover := _make_box(Color("ffffff"), border.lightened(0.10), 1.0, 5.0, 4.0, border_w + 1, 9, 7)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("disabled", normal)


func _apply_button_colors(btn: Button, bg: Color, border: Color, font_col: Color) -> void:
	var key := "%s|%s|%s" % [bg.to_html(false), border.to_html(false), font_col.to_html(false)]
	if _button_style_cache.get(btn.get_instance_id(), "") == key:
		return
	_button_style_cache[btn.get_instance_id()] = key
	var normal := _make_box(bg, border, 0.96, 8.0, 4.0, 2, 7, 3)
	var hover := _make_box(bg.lightened(0.12), border.lightened(0.15), 0.98, 8.0, 4.0, 2, 7, 4)
	var disabled := _make_box(bg.darkened(0.22), border.darkened(0.32), 0.88, 8.0, 4.0, 1, 7, 0)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", font_col.lightened(0.12))
	btn.add_theme_color_override("font_disabled_color", font_col.darkened(0.28))


func _make_box(
	bg: Color,
	border: Color,
	alpha: float,
	pad_x: float,
	pad_y: float,
	border_w: int = 2,
	radius: int = 8,
	shadow_sz: int = 0,
) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(bg.r, bg.g, bg.b, alpha)
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	if shadow_sz > 0:
		s.shadow_color = Color(0.04, 0.03, 0.02, 0.42)
		s.shadow_size = shadow_sz
		s.shadow_offset = Vector2(0.0, 3.0)
	return s
