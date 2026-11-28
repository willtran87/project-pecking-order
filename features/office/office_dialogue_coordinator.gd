class_name OfficeDialogueCoordinator
extends RefCounted

## Glue between the office and its character asides: queueing dialogue,
## holding and restoring the shift clock while a blocking aside is open, and the
## input-context refresh when asides appear and close.
##
## Extracted from office.gd; holds no state of its own. Office keeps thin
## wrappers for the entry points other code calls.

var office: Office


func _init(owner_node: Office) -> void:
	office = owner_node


func _queue_character_dialogue(entry: Dictionary) -> bool:
	if office._character_dialogue_ui == null or entry.is_empty():
		return false
	# Keep the introductory route -> egg -> reward loop in the player's hands.
	# Reactions still appear, but only actual management choices take over input.
	if (
		bool(office._first_clutch.get("route_first_lesson", false))
		and not bool(office._first_clutch.get("dismissed", false))
		and not bool(office._first_clutch.get("orders_handoff_acknowledged", false))
	):
		entry = entry.duplicate(true)
		entry["presentation_mode"] = "ambient"
	var accepted: bool = office._character_dialogue_ui.enqueue_dialogue(entry)
	if accepted and office._ticker_panel != null:
		office._ticker_panel.visible = false
		office._ticker_visible_copy = ""
	return accepted


func _on_character_dialogue_presented(entry: Dictionary) -> void:
	if office._audio_feedback != null:
		office._audio_feedback.play_dialogue_cutout(StringName(String(
			entry.get("speaker_id", "")
		)))
	if StringName(String(entry.get("presentation_mode", &"visual_novel"))) != &"ambient":
		_hold_clock_for_character_dialogue()
	_refresh_character_dialogue_input_context()


func _on_character_dialogue_dismissed(_entry_id: StringName) -> void:
	_try_restore_character_dialogue_clock()
	_refresh_character_dialogue_input_context()


func _refresh_character_dialogue_input_context() -> void:
	# Ambient dialogue may dismiss and present in the same frame. Its input
	# ownership changes, not the economy: share one current read for both the
	# Next Moment hint and Priority Peck focus instead of rebuilding catalogs.
	var snapshot := office._simulation.snapshot(true, true) if office._simulation != null else {}
	office._refresh_floor_input_context(snapshot)
	if office._simulation != null:
		office._refresh_priority_peck_precision_focus(snapshot)


func _hold_clock_for_character_dialogue() -> void:
	if office._character_dialogue_previous_speed >= 0:
		if office._clock != null and office._clock.speed_index > 0:
			office._clock.set_speed(0)
		return
	if (
		office._clock == null
		or office._clock.speed_index <= 0
		or office._simulation == null
		or office._simulation.shift_phase != DepartmentSimulation.ShiftPhase.RUNNING
	):
		return
	office._character_dialogue_previous_speed = office._clock.speed_index
	office._clock.set_speed(0)


func _try_restore_character_dialogue_clock() -> void:
	if office._character_dialogue_previous_speed < 0:
		return
	if (
		office._character_dialogue_ui != null
		and office._character_dialogue_ui.has_blocking_dialogue()
	):
		return
	if (
		office._clock == null
		or office._simulation == null
		or office._simulation.shift_phase != DepartmentSimulation.ShiftPhase.RUNNING
	):
		office._character_dialogue_previous_speed = -1
		return
	if (
		office._focus_pause_active
		or office._feed_party_active
		or office._flockwatch_open
		or office._blocking_management_surface_open()
	):
		return
	var restore_speed := office._character_dialogue_previous_speed
	office._character_dialogue_previous_speed = -1
	office._clock.set_speed(restore_speed)


func _queue_character_dialogues(entries: Array[Dictionary]) -> int:
	var accepted := 0
	for entry in entries:
		if _queue_character_dialogue(entry):
			accepted += 1
	return accepted


func _character_dialogue_projection(snapshot: Dictionary) -> Dictionary:
	# Keep the event comparison tiny. The simulation can publish many snapshots
	# at accelerated speed; dialogue only needs threshold crossings, not a deep
	# copy of the full economy and campus filings.
	var workers: Array[Dictionary] = []
	for worker_value in snapshot.get("workers", []):
		if not worker_value is Dictionary:
			continue
		var worker := worker_value as Dictionary
		workers.append({
			"id": int(worker.get("id", -1)),
			"name": String(worker.get("name", "")),
			"employed": bool(worker.get("employed", true)),
			"stress": float(worker.get("stress", 0.0)),
			"morale": float(worker.get("morale", 0.0)),
			"career_level": int(worker.get("career_level", 0)),
			"career_title": String(worker.get("career_title", "")),
		})
	var operations := snapshot.get("operations", {}) as Dictionary
	return {
		"day": int(snapshot.get("day", 1)),
		"eggs_today": int(snapshot.get("eggs_today", 0)),
		"first_clutch_tracking": office._first_clutch_tracking_active(),
		"cracked_today": int(snapshot.get("cracked_today", 0)),
		"wage_arrears_cents": int(snapshot.get("wage_arrears_cents", 0)),
		"overtime_enabled": bool(snapshot.get("overtime_enabled", false)),
		"feed_party_used_today": bool(snapshot.get("feed_party_used_today", false)),
		"workers": workers,
		"operations": {
			"manager_roster": (
				operations.get("manager_roster", []) as Array
			).duplicate(true),
		},
	}
