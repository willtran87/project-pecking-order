extends SceneTree

## "Skip the tutorial" on the title card starts a campaign without the First
## Clutch coach, keeps it replayable, and defaults on for returning players.


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var office := Office.new()
	root.add_child(office)
	await process_frame
	await process_frame
	var campaign_ui := office.get("_campaign_ui") as ProbationCampaignUI
	campaign_ui.show_title(false)
	await process_frame
	var toggle := office.find_child("SkipTutorialToggle", true, false) as CheckButton
	_check(toggle != null and toggle.is_visible_in_tree(), "the title card should offer Skip the tutorial", failures)
	campaign_ui.set_skip_tutorial_default(true)
	_check(toggle != null and toggle.button_pressed, "returning players should get skip pre-selected", failures)
	(office.find_child("NewCampaignButton", true, false) as Button).pressed.emit()
	await process_frame
	await process_frame
	var state := office.first_clutch_snapshot()
	_check(bool(state.get("dismissed", false)), "a skipped campaign should start without the coach", failures)
	_check(bool(state.get("route_first_lesson", false)), "a skipped coach should replay as the current route-first lesson", failures)
	_check(bool(office.call("_first_clutch_can_reopen")), "the skipped coach should stay replayable", failures)

	campaign_ui.show_title(false)
	await process_frame
	campaign_ui.set_skip_tutorial_default(false)
	(office.find_child("NewCampaignButton", true, false) as Button).pressed.emit()
	await process_frame
	await process_frame
	_check(not bool(office.first_clutch_snapshot().get("dismissed", true)), "an unskipped new campaign should start the coach", failures)

	office.queue_free()
	await process_frame
	if not failures.is_empty():
		for failure in failures:
			push_error("SKIP_TUTORIAL_TEST_FAILED: %s" % failure)
		quit(1)
		return
	print("SKIP_TUTORIAL_TEST_PASSED")
	quit(0)


func _check(condition: bool, message: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(message)
