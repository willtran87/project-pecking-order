class_name OfficeStatusToastPresenter
extends RefCounted

## The floor's single transient notification lane.
##
## Systems publish status copy by writing Office._ticker_label.text (the stable
## legacy contract; many callers and the Web bridge rely on it). Once per frame
## this presenter turns a new publication into a short-lived toast, keeps a
## higher-priority toast on screen while it is still needed, and hides the lane
## while a character aside, a blocking management surface or Flockwatch owns
## the player's attention. Hen barks that would be covered by the tutorial card
## are routed here too (see route_bark), so only one notification surface is
## ever competing with the coach.
##
## Holds no state of its own: it reads and writes the owning Office's
## _ticker_* fields so existing tests and diagnostics observe the same values.

var office: Office


func _init(owner_node: Office) -> void:
	office = owner_node


## Hides the toast. When restore_archive is true the label is returned to the
## last archived publication so legacy readers keep seeing the newest copy.
func hide_toast(restore_archive: bool = true) -> void:
	office._ticker_panel.visible = false
	office._ticker_visible_copy = ""
	office._ticker_visible_accessible_text = ""
	if restore_archive and not office._ticker_last_text.is_empty():
		office._ticker_label.text = office._ticker_last_text


func process(blocking_surface_open: bool) -> void:
	if office._ticker_label == null or office._ticker_panel == null:
		return
	var copy := office._ticker_label.text.strip_edges()
	var now_msec := Time.get_ticks_msec()
	var restored_priority_display := (
		office._ticker_panel.visible
		and not office._ticker_visible_copy.is_empty()
		and copy == office._ticker_visible_copy
		and copy != office._ticker_last_text
	)
	var copy_changed := copy != office._ticker_last_text
	if copy_changed and not restored_priority_display:
		office._ticker_last_accessible_text = copy
		office._ticker_last_publish_msec = now_msec
		office._record_status_copy(copy)
	var aside_presenting := (
		office._character_dialogue_ui != null
		and office._character_dialogue_ui.is_presenting()
	)
	if aside_presenting or blocking_surface_open or office._flockwatch_open:
		# Every exact receipt is still archived in Shift Record/Flockwatch; the
		# lane simply yields the reading surface to whatever owns attention.
		hide_toast()
		return
	if restored_priority_display:
		if now_msec >= office._ticker_hide_at_msec:
			hide_toast()
		return
	if copy_changed:
		if office._should_preserve_priority_toast(copy, now_msec):
			# Archive the incoming lower-priority publication while the player still
			# needs the held action or milestone.
			office._ticker_label.text = office._ticker_visible_copy
		elif not copy.is_empty() and office._should_present_status_toast(copy):
			var starts_new_toast := (
				not office._ticker_panel.visible
				or office._ticker_visible_copy != copy
			)
			office._ticker_panel.visible = true
			office._ticker_visible_copy = copy
			office._ticker_visible_accessible_text = copy
			if starts_new_toast:
				office._ticker_shown_at_msec = now_msec
				office._ticker_hide_at_msec = now_msec + office._status_toast_hold_msec()
		else:
			hide_toast(false)
	elif office._ticker_panel.visible and now_msec >= office._ticker_hide_at_msec:
		hide_toast(false)


## Plays a hen's short bark in the world, unless the First Clutch coach card
## would cover it; then the same copy is published through this lane so it is
## never drawn underneath the tutorial.
func route_bark(hen: Node, copy: String, tone: StringName = &"neutral") -> void:
	if hen == null or not is_instance_valid(hen):
		return
	if _coach_card_covers(hen):
		office._ticker_label.text = copy.strip_edges().to_upper()
		return
	hen.call(&"play_short_bark", copy, tone)


func _coach_card_covers(hen: Node) -> bool:
	if office._ticker_label == null:
		return false
	var card := office._first_clutch_coach_card_control()
	if card == null or not card.is_visible_in_tree():
		return false
	var camera := office.get_viewport().get_camera_3d()
	var hen_3d := hen as Node3D
	if camera == null or hen_3d == null:
		return false
	# Barks float roughly a body-height above the hen.
	var bark_world := hen_3d.global_position + Vector3(0.0, 1.6, 0.0)
	if camera.is_position_behind(bark_world):
		return false
	var screen := camera.unproject_position(bark_world)
	return card.get_global_rect().grow(24.0).has_point(screen)
