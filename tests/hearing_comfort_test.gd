extends SceneTree

## Mono and soften-highs toggle Master bus effects without stacking them.


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var preferences := PlayerPreferencesStore.defaults()
	PlayerPreferencesStore.apply_audio(preferences)
	var master := AudioServer.get_bus_index(&"Master")
	var before := AudioServer.get_bus_effect_count(master)
	preferences["audio_mono"] = true
	preferences["audio_soften"] = true
	PlayerPreferencesStore.apply_audio(preferences)
	PlayerPreferencesStore.apply_audio(preferences)
	_check(AudioServer.get_bus_effect_count(master) == before, "re-applying must not stack effects", failures)
	var states := _comfort_states(master)
	_check(states.get(&"mono", false) and states.get(&"soften", false), "both comfort effects should be enabled", failures)
	preferences["audio_mono"] = false
	PlayerPreferencesStore.apply_audio(preferences)
	states = _comfort_states(master)
	_check(not states.get(&"mono", true) and states.get(&"soften", false), "mono should switch off independently", failures)
	_check(PlayerPreferencesStore.validate(PlayerPreferencesStore.sanitize(preferences)).is_empty(), "comfort keys should validate", failures)
	if not failures.is_empty():
		for failure in failures:
			push_error("HEARING_COMFORT_TEST_FAILED: %s" % failure)
		quit(1)
		return
	print("HEARING_COMFORT_TEST_PASSED")
	quit(0)


func _comfort_states(master: int) -> Dictionary:
	var states := {}
	for index in AudioServer.get_bus_effect_count(master):
		var effect := AudioServer.get_bus_effect(master, index)
		if effect.has_meta(&"hearing_comfort"):
			states[StringName(effect.get_meta(&"hearing_comfort"))] = AudioServer.is_bus_effect_enabled(master, index)
	return states


func _check(condition: bool, message: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(message)
