extends SceneTree

## The balance data file is complete, read-only at runtime, and is what
## DepartmentSimulation actually reads.


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var exported := 0
	var sources := {
		"res://core/simulation/balance/default_balance.tres": DepartmentSimulation.BALANCE,
		"res://core/simulation/balance/default_content.tres": DepartmentSimulation.CONTENT,
	}
	for path: String in sources:
		exported += _check_data_file(path, sources[path] as Resource, failures)
	_check(exported >= 50, "the data files should expose the shipped tuning and content (found %d)" % exported, failures)
	var facilities := DepartmentSimulation.FACILITY_DEFINITIONS
	var nested_frozen := true
	for value: Variant in facilities.values():
		if value is Dictionary and not (value as Dictionary).is_read_only():
			nested_frozen = false
	_check(nested_frozen, "nested balance tables should be read-only too", failures)

	if not failures.is_empty():
		for failure in failures:
			push_error("SIMULATION_BALANCE_DATA_TEST_FAILED: %s" % failure)
		quit(1)
		return
	print("SIMULATION_BALANCE_DATA_TEST_PASSED values=%d" % exported)
	quit(0)


func _check_data_file(path: String, balance: Resource, failures: Array[String]) -> int:
	var text := FileAccess.get_file_as_string(path)
	var exported := 0
	for property: Dictionary in balance.get_property_list():
		if not (int(property.get("usage", 0)) & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var property_name := String(property.get("name", ""))
		exported += 1
		# Script defaults are zero, so a value missing from the .tres would
		# silently become zero in game.
		_check(("\n%s = " % property_name) in text, "%s must be written in %s" % [property_name, path.get_file()], failures)
		var constant_name := property_name.to_upper()
		var live: Variant = _static_value(constant_name)
		_check(live == balance.get(property_name), "DepartmentSimulation.%s should come from the data file" % constant_name, failures)
		if balance.get(property_name) is Dictionary:
			var table := _static_value(constant_name) as Dictionary
			_check(table != null and table.is_read_only(), "%s should be read-only at runtime" % constant_name, failures)
			_check(table != null and not table.is_empty(), "%s should not be empty" % constant_name, failures)
	return exported


func _static_value(constant_name: String) -> Variant:
	var script := load("res://core/simulation/department_simulation.gd") as GDScript
	return script.get(constant_name)


func _check(condition: bool, message: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(message)
