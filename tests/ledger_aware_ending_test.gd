extends SceneTree

## The Day-4 restructuring choice picks the ending; the campaign's complicity
## ledger decides whether the flock believes it.


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var simulation := DepartmentSimulation.new(4401, 4)

	var contested_company := _ending(&"collective_bargaining", &"company_bird")
	simulation._apply_ledger_to_ending(contested_company)
	_check(StringName(contested_company.get("id")) == &"late_objection", "contesting after a company-first campaign is a late objection", failures)
	_check(String(contested_company.get("ledger_alignment")) == "contradicted", "late objection is marked as contradicting the ledger", failures)
	_check("Mabel" in String(contested_company.get("consequence")), "late objection names the affected hen", failures)

	var contested_flock := _ending(&"collective_bargaining", &"flock_first")
	simulation._apply_ledger_to_ending(contested_flock)
	_check(StringName(contested_flock.get("id")) == &"collective_bargaining", "earned solidarity keeps collective bargaining", failures)
	_check(String(contested_flock.get("ledger_alignment")) == "aligned", "flock-first contest is aligned", failures)

	var favorite_flock := _ending(&"farmer_favorite", &"flock_first")
	var original_coda := String(favorite_flock.get("coda"))
	simulation._apply_ledger_to_ending(favorite_flock)
	_check(StringName(favorite_flock.get("id")) == &"farmer_favorite", "farmer's favorite keeps its id", failures)
	_check(String(favorite_flock.get("coda")).begins_with(original_coda) and String(favorite_flock.get("coda")).length() > original_coda.length(), "a contradicting ledger extends the coda", failures)

	var benevolent_company := _ending(&"benevolent_rooster", &"company_bird")
	simulation._apply_ledger_to_ending(benevolent_company)
	_check("filed as policy" in String(benevolent_company.get("consequence")), "company-first redeployment notes the rest of the ledger", failures)

	var unfiled := _ending(&"benevolent_rooster", &"unfiled")
	simulation._apply_ledger_to_ending(unfiled)
	_check(String(unfiled.get("ledger_line")).is_empty() and String(unfiled.get("ledger_alignment")) == "mixed", "an unfiled ledger adds no line", failures)

	var terminated := _ending(&"probation_terminated", &"company_bird")
	simulation._apply_ledger_to_ending(terminated)
	_check(StringName(terminated.get("id")) == &"probation_terminated" and String(terminated.get("ledger_alignment")) == "unfiled", "terminated files are not reinterpreted", failures)

	# The real snapshot path runs the ledger pass too.
	var live := simulation.campaign_ending_snapshot(true)
	_check(live.has("ledger_alignment") and live.has("ledger_line"), "campaign_ending_snapshot applies the ledger pass", failures)

	if not failures.is_empty():
		for failure in failures:
			push_error("LEDGER_AWARE_ENDING_TEST_FAILED: %s" % failure)
		quit(1)
		return
	print("LEDGER_AWARE_ENDING_TEST_PASSED late_objection=1 codas=2 untouched=2")
	quit(0)


func _ending(id: StringName, verdict: StringName) -> Dictionary:
	return {
		"id": id,
		"title": "TITLE",
		"coda": "Original coda.",
		"consequence": "Original consequence.",
		"affected_worker_name": "Mabel",
		"ledger": {"id": verdict, "title": "VERDICT", "summary": "2 FOR THE COMPANY  ·  1 FOR THE FLOCK"},
	}


func _check(condition: bool, message: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(message)
