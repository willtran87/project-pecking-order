extends SceneTree

## The optional playtest survey records clamped ratings and a short answer
## into the local telemetry export, per stage.


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var card := PlaytestSurveyCard.new()
	root.add_child(card)
	await process_frame
	var received: Array = []
	card.answered.connect(func(stage: StringName, answers: Dictionary) -> void: received.append([stage, answers]))
	card.ask(&"after_shift_1")
	_check(card.is_open(), "ask() should show the card", failures)
	(card.find_child("clarity_4", true, false) as Button).pressed.emit()
	(card.find_child("fun_5", true, false) as Button).pressed.emit()
	(card.find_child("PlaytestSurveyAbout", true, false) as LineEdit).text = "  running a bureau of hens  "
	(card.find_child("PlaytestSurveySubmit", true, false) as Button).pressed.emit()
	_check(not card.is_open(), "submitting should close the card", failures)
	_check(received.size() == 1 and StringName(received[0][0]) == &"after_shift_1", "one answer set for the stage", failures)

	var funnel := FirstSessionFunnel.new()
	funnel.begin_new_file(1000)
	funnel.record_survey(&"after_shift_1", received[0][1] if not received.is_empty() else {})
	funnel.record_survey(&"ending", {"clarity": 9, "fun": 0, "about": "x".repeat(400)})
	var survey := funnel.snapshot(2000).get("survey", {}) as Dictionary
	var first := survey.get("after_shift_1", {}) as Dictionary
	var ending := survey.get("ending", {}) as Dictionary
	_check(int(first.get("clarity", 0)) == 4 and int(first.get("fun", 0)) == 5, "ratings should be recorded", failures)
	_check(String(first.get("about", "")) == "running a bureau of hens", "the short answer should be trimmed", failures)
	_check(int(ending.get("clarity", 0)) == 5 and int(ending.get("fun", 0)) == 1, "ratings should clamp to 1-5", failures)
	_check(String(ending.get("about", "")).length() == 200, "answers are capped at 200 characters", failures)
	_check("\"survey\"" in funnel.export_receipt(2000), "the export should include the survey", failures)

	card.ask(&"ending")
	(card.find_child("PlaytestSurveySkip", true, false) as Button).pressed.emit()
	_check(not card.is_open() and received.size() == 1, "skip should close without answering", failures)
	if not failures.is_empty():
		for failure in failures:
			push_error("PLAYTEST_SURVEY_TEST_FAILED: %s" % failure)
		quit(1)
		return
	print("PLAYTEST_SURVEY_TEST_PASSED")
	quit(0)


func _check(condition: bool, message: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(message)
