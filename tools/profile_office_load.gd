extends SceneTree

func _init() -> void:
	_profile.call_deferred()

func _profile() -> void:
	var paths := [
		"res://core/simulation/department_simulation.gd",
		"res://features/chickens/chicken_view.gd",
		"res://features/predator/predator_encounter.gd",
		"res://features/office/office_surface_finish.gd",
		"res://features/office/management_camera_controller.gd",
		"res://features/management/management_presence.gd",
		"res://features/office/workstation_feedback.gd",
		"res://features/office/office_atmosphere.gd",
		"res://features/office/office_storytelling.gd",
		"res://features/office/environmental_signage.gd",
		"res://features/office/management_ui_theme.gd",
		"res://features/office/office_audio_feedback.gd",
		"res://features/office/office_audio_director.gd",
		"res://core/settings/office_action_catalog.gd",
		"res://core/settings/player_preferences_store.gd",
		"res://core/settings/web_preferences_mirror.gd",
		"res://features/office/settings_ui.gd",
		"res://features/office/character_dialogue_ui.gd",
		"res://features/office/character_dialogue_catalog.gd",
		"res://core/roguelike/tribute_run_defs.gd",
		"res://core/roguelike/tribute_run_state.gd",
		"res://features/roguelike/tribute_run_hud.gd",
	]
	var retained: Array[Resource] = []
	if "--dependencies" in OS.get_cmdline_user_args():
		for path in paths:
			var before := Time.get_ticks_msec()
			retained.append(load(path))
			print("RESOURCE_LOAD %s %dms" % [path, Time.get_ticks_msec() - before])
	var start := Time.get_ticks_msec()
	var scene := load("res://features/office/office.tscn") as PackedScene
	var loaded := Time.get_ticks_msec()
	var office := scene.instantiate()
	var instantiated := Time.get_ticks_msec()
	root.add_child(office)
	var ready := Time.get_ticks_msec()
	print("OFFICE_LOAD_PROFILE %s" % JSON.stringify({"load_ms": loaded - start, "instantiate_ms": instantiated - loaded, "ready_ms": ready - instantiated}))
	office.queue_free()
	await process_frame
	quit()
