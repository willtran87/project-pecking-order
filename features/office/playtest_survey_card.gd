class_name PlaytestSurveyCard
extends CanvasLayer

## Optional three-question playtest survey (playtest mode only: ?playtest=1 on
## the Web build or --playtest natively). Answers go into the local telemetry
## export; nothing is transmitted. It never blocks the game: Skip always works
## and the card sits beside, not over, the report's actions.

signal answered(stage: StringName, answers: Dictionary)

const QUESTIONS := [
	{"id": "clarity", "label": "How clear was what to do?", "low": "lost", "high": "clear"},
	{"id": "fun", "label": "How much did you enjoy it?", "low": "not at all", "high": "a lot"},
]

var _stage: StringName = &""
var _panel: PanelContainer
var _title: Label
var _ratings: Dictionary = {}
var _about: LineEdit
var _submit: Button


func _ready() -> void:
	layer = 60
	_panel = PanelContainer.new()
	_panel.name = "PlaytestSurveyPanel"
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_panel.offset_left = 16.0
	_panel.offset_bottom = -16.0
	_panel.offset_top = -16.0
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.custom_minimum_size = Vector2(320.0, 0.0)
	_panel.theme = ManagementUITheme.create_theme(false, 1.0)
	_panel.visible = false
	add_child(_panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	_panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)
	_title = Label.new()
	_title.name = "PlaytestSurveyTitle"
	_title.text = "PLAYTEST: THREE QUICK QUESTIONS"
	column.add_child(_title)
	for question: Dictionary in QUESTIONS:
		var label := Label.new()
		label.text = String(question["label"])
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(label)
		var row := HBoxContainer.new()
		row.name = "PlaytestSurvey_%s" % String(question["id"])
		column.add_child(row)
		var group := ButtonGroup.new()
		for score in range(1, 6):
			var option := Button.new()
			option.name = "%s_%d" % [String(question["id"]), score]
			option.text = str(score)
			option.toggle_mode = true
			option.button_group = group
			option.custom_minimum_size = Vector2(44.0, 44.0)
			option.accessibility_name = "%s %d of 5 (1 %s, 5 %s)" % [String(question["label"]), score, String(question["low"]), String(question["high"])]
			option.pressed.connect(_on_rating.bind(String(question["id"]), score))
			row.add_child(option)
	var about_label := Label.new()
	about_label.text = "In a few words, what was the game about?"
	about_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(about_label)
	_about = LineEdit.new()
	_about.name = "PlaytestSurveyAbout"
	_about.max_length = 200
	_about.placeholder_text = "optional"
	column.add_child(_about)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	column.add_child(actions)
	_submit = Button.new()
	_submit.name = "PlaytestSurveySubmit"
	_submit.text = "SAVE ANSWERS"
	_submit.theme_type_variation = &"PrimaryButton"
	_submit.pressed.connect(_on_submit)
	actions.add_child(_submit)
	var skip := Button.new()
	skip.name = "PlaytestSurveySkip"
	skip.text = "SKIP"
	skip.pressed.connect(_close)
	actions.add_child(skip)


## Shows the card for a stage ("after_shift_1", "ending").
func ask(stage: StringName) -> void:
	_stage = stage
	_ratings.clear()
	_about.text = ""
	for question: Dictionary in QUESTIONS:
		var row := _panel.find_child("PlaytestSurvey_%s" % String(question["id"]), true, false)
		for option: Node in row.get_children():
			(option as Button).set_pressed_no_signal(false)
	_panel.visible = true


func is_open() -> bool:
	return _panel != null and _panel.visible


func _on_rating(question_id: String, score: int) -> void:
	_ratings[question_id] = score


func _on_submit() -> void:
	var answers := _ratings.duplicate()
	var about := _about.text.strip_edges()
	if not about.is_empty():
		answers["about"] = about
	answered.emit(_stage, answers)
	_close()


func _close() -> void:
	_panel.visible = false
	_stage = &""
