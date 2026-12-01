class_name DiegeticStampFx
extends RefCounted

## Shared NPC portrait bank, framed dossier portrait widgets, satirical Farmer
## Slide Deck copy, and tactile bureaucratic rubber-stamp slam animations.

const WORKER_PORTRAIT_PATHS: Dictionary = {
	0: "res://assets/npcs/mabel/portraits/mabel_portrait_anxious.png",
	1: "res://assets/npcs/pip/portraits/pip_portrait_skeptical.png",
	2: "res://assets/npcs/agnes/portraits/agnes_portrait_methodical.png",
	3: "res://assets/npcs/beatrice/portraits/beatrice_portrait_gentle-rebel.png",
	4: "res://assets/npcs/dot/portraits/dot_portrait_knowing.png",
	5: "res://assets/npcs/henrietta/portraits/henrietta_portrait_anxious.png",
}

const EXECUTIVE_PORTRAIT_PATHS: Dictionary = {
	&"rooster": "res://assets/npcs/bramwell-beakley/portraits/bramwell-beakley_portrait_quota.png",
	&"culture": "res://assets/npcs/clover-crowsby/portraits/clover-crowsby_portrait_culture.png",
	&"compliance": "res://assets/npcs/prudence-peckworth/portraits/prudence-peckworth_portrait_compliance.png",
	&"weary": "res://assets/npcs/cornelius-claimwell/portraits/cornelius-claimwell_portrait_weary.png",
}

static var _portrait_cache: Dictionary = {}


static func portrait_for_worker(worker_id: int) -> Texture2D:
	var idx := posmod(worker_id, 6)
	var path := String(WORKER_PORTRAIT_PATHS.get(idx, WORKER_PORTRAIT_PATHS[0]))
	return _load_cached(path)


static func portrait_for_executive(role: StringName = &"rooster") -> Texture2D:
	var path := String(EXECUTIVE_PORTRAIT_PATHS.get(role, EXECUTIVE_PORTRAIT_PATHS[&"rooster"]))
	return _load_cached(path)


static func _load_cached(path: String) -> Texture2D:
	if _portrait_cache.has(path):
		return _portrait_cache[path] as Texture2D
	if not ResourceLoader.exists(path):
		return null
	var tex := load(path) as Texture2D
	if tex != null:
		_portrait_cache[path] = tex
	return tex


static func create_portrait_badge(size_px: float, border_color: Color = Color("d9b35f")) -> Dictionary:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(size_px, size_px)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color("efe4ca")
	box.border_color = border_color
	box.set_border_width_all(2)
	box.set_corner_radius_all(7)
	box.content_margin_left = 2.0
	box.content_margin_right = 2.0
	box.content_margin_top = 2.0
	box.content_margin_bottom = 2.0
	frame.add_theme_stylebox_override("panel", box)

	var tex_rect := TextureRect.new()
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.custom_minimum_size = Vector2(size_px - 4.0, size_px - 4.0)
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(tex_rect)

	return {
		"frame": frame,
		"box": box,
		"tex": tex_rect,
	}


static func farmer_slide_headline(shift_num: int, quota_pts: int, target_pts: int, unused_bells: int) -> String:
	var overkill_pct := roundi((float(maxi(0, quota_pts - target_pts)) / float(maxi(1, target_pts))) * 100.0)
	var templates: Array[String] = [
		"FARMER'S SLIDE #%02d: \"My Visionary Barn Leadership Yielded %d Egg-Units (+%d%% Above Target)!\"  [Hens Credited: 0]" % [shift_num, quota_pts, overkill_pct],
		"INVESTOR TRANSPARENCY #%02d: \"Executive Rooster Synergy Unlocked %d Unused Bell-Hours of Pure Margin!\"  [Flock Bonus: Pending Forever]" % [shift_num, unused_bells],
		"QUARTERLY FLIP-CHART #%02d: \"%d PTS Delivered via Bold Top-Down Beak Alignment!\"  [Actual Work Done by Hens: 100%%]" % [shift_num, quota_pts],
		"BOARDROOM MEMO #%02d: \"Record Harvest (%d PTS) Proves Chickens Thrive Under Watchful Supervision!\"  [Coffee Budget Billed to Hens]" % [shift_num, quota_pts],
	]
	return templates[posmod(shift_num - 1, templates.size())]


static func play_stamp_slam(
	host: Control,
	stamp_text: String,
	ink_color: Color,
	center_pos: Vector2,
	reduced_motion: bool = false,
) -> void:
	if host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return
	var outer := PanelContainer.new()
	outer.name = "DiegeticRubberStamp"
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.z_index = 60

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.09, 0.07, 0.92)
	style.border_color = ink_color
	style.set_border_width_all(3)
	style.set_corner_radius_all(5)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	outer.add_theme_stylebox_override("panel", style)

	var inner := PanelContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inner_style := StyleBoxFlat.new()
	inner_style.bg_color = Color(ink_color.r * 0.16, ink_color.g * 0.16, ink_color.b * 0.16, 0.35)
	inner_style.border_color = ink_color.lightened(0.15)
	inner_style.set_border_width_all(1)
	inner_style.set_corner_radius_all(3)
	inner_style.content_margin_left = 10.0
	inner_style.content_margin_right = 10.0
	inner_style.content_margin_top = 3.0
	inner_style.content_margin_bottom = 3.0
	inner.add_theme_stylebox_override("panel", inner_style)
	outer.add_child(inner)

	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = "★  %s  ★" % stamp_text.strip_edges().to_upper()
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", ink_color.lightened(0.22))
	inner.add_child(lbl)

	host.add_child(outer)
	var est_w := maxf(180.0, float(lbl.text.length()) * 9.2 + 44.0)
	var est_h := 44.0
	outer.custom_minimum_size = Vector2(est_w, est_h)
	outer.size = Vector2(est_w, est_h)
	outer.pivot_offset = outer.size * 0.5
	var vp := host.get_viewport_rect().size
	outer.position = Vector2(
		clampf(center_pos.x - est_w * 0.5, 18.0, maxf(24.0, vp.x - est_w - 18.0)),
		clampf(center_pos.y - est_h * 0.5, 52.0, maxf(64.0, vp.y - est_h - 24.0)),
	)

	var tw := host.create_tween().bind_node(outer)
	if reduced_motion:
		outer.rotation_degrees = 0.0
		outer.scale = Vector2.ONE
		tw.tween_interval(0.78)
		tw.tween_property(outer, "modulate:a", 0.0, 0.24)
		tw.tween_callback(outer.queue_free)
		return

	outer.rotation_degrees = -6.5
	outer.scale = Vector2(1.78, 1.78)
	outer.modulate = Color(1.0, 1.0, 1.0, 0.25)
	tw.tween_property(outer, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(outer, "modulate:a", 1.0, 0.08)
	tw.tween_interval(0.68)
	tw.tween_property(outer, "position:y", outer.position.y - 12.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(outer, "modulate:a", 0.0, 0.30)
	tw.tween_callback(outer.queue_free)
