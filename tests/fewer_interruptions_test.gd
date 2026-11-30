extends SceneTree

## With "pause for asides" off, character asides are ambient: they never
## block input or pause the running shift.


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var dialogue := CharacterDialogueUI.new()
	root.add_child(dialogue)
	await process_frame
	var entry := {
		"id": &"fewer_interruptions_probe",
		"speaker_id": &"mabel",
		"speaker_name": "Mabel",
		"portrait_id": &"mabel",
		"text": "The farmer wants it faster.",
		"presentation_mode": &"visual_novel",
	}
	dialogue.ambient_only = true
	dialogue.enqueue_dialogue(entry)
	await process_frame
	_check(dialogue.is_presenting(), "the aside should still be shown", failures)
	_check(not dialogue.has_blocking_dialogue(), "an aside in fewer-interruptions mode must not block", failures)
	_check(StringName(String(dialogue.diagnostic_state().get("presentation_mode", ""))) == &"ambient", "the aside should present as ambient", failures)
	dialogue.dismiss_current()
	dialogue.ambient_only = false
	var blocking := entry.duplicate(true)
	blocking["id"] = &"fewer_interruptions_probe_2"
	dialogue.enqueue_dialogue(blocking)
	await process_frame
	_check(dialogue.has_blocking_dialogue(), "the default still pauses for visual-novel asides", failures)

	var defaults := PlayerPreferencesStore.defaults()
	_check(not bool(defaults.get("pause_for_asides", true)), "non-blocking asides are now the default", failures)
	if not failures.is_empty():
		for failure in failures:
			push_error("FEWER_INTERRUPTIONS_TEST_FAILED: %s" % failure)
		quit(1)
		return
	print("FEWER_INTERRUPTIONS_TEST_PASSED")
	quit(0)


func _check(condition: bool, message: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(message)
