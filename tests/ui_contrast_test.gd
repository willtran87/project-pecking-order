extends SceneTree

## WCAG 2.x AA contrast for the management theme: every type that sets both a
## font colour and a flat "normal"/"panel" background must reach 4.5:1, in
## standard and high-contrast themes. Body text on the base panels too.

const MINIMUM := 4.5


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var checked := 0
	for high_contrast in [false, true]:
		var theme := ManagementUITheme.create_theme(high_contrast, 1.0)
		var mode := "high-contrast" if high_contrast else "standard"
		var navy := Color("081018") if high_contrast else ManagementUITheme.NAVY
		var raised := Color("111f2b") if high_contrast else ManagementUITheme.NAVY_RAISED
		var muted := Color("d4dde3") if high_contrast else ManagementUITheme.MUTED
		var ink := theme.get_color(&"font_color", &"Label")
		for background: Color in [navy, raised]:
			for text_color: Color in [ink, muted]:
				checked += 1
				_expect(text_color, background, "%s body text %s on %s" % [mode, text_color.to_html(false), background.to_html(false)], failures)
		for type_name: StringName in theme.get_type_list():
			if not theme.has_color(&"font_color", type_name):
				continue
			var font := theme.get_color(&"font_color", type_name)
			for box_name: StringName in [&"normal", &"panel"]:
				if not theme.has_stylebox(box_name, type_name):
					continue
				var box := theme.get_stylebox(box_name, type_name) as StyleBoxFlat
				if box == null or box.bg_color.a < 0.95:
					continue
				checked += 1
				_expect(font, box.bg_color, "%s %s/%s text %s on %s" % [mode, type_name, box_name, font.to_html(false), box.bg_color.to_html(false)], failures)
	if checked < 10:
		failures.append("expected to check the theme's text pairs, checked only %d" % checked)
	if not failures.is_empty():
		for failure in failures:
			push_error("UI_CONTRAST_TEST_FAILED: %s" % failure)
		quit(1)
		return
	print("UI_CONTRAST_TEST_PASSED pairs=%d" % checked)
	quit(0)


func _expect(text_color: Color, background: Color, label: String, failures: Array[String]) -> void:
	var ratio := contrast(text_color, background)
	if ratio < MINIMUM:
		failures.append("%s is %.2f:1 (needs %.1f:1)" % [label, ratio, MINIMUM])


static func contrast(a: Color, b: Color) -> float:
	var la := _luminance(a)
	var lb := _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


static func _luminance(color: Color) -> float:
	var linear := color.srgb_to_linear()
	return 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b
