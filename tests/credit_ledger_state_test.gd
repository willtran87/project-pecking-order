extends SceneTree

## CreditLedgerState: counts, typed allocation, exact save round trip and
## fail-closed validation.


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var ledger := CreditLedgerState.new()
	_check(ledger.count(&"shared_scoop") == 0 and ledger.counts.size() == DepartmentSimulation.CREDIT_STYLE_IDS.size(), "every style starts at zero", failures)
	ledger.record_choice(&"shared_scoop")
	ledger.record_choice(&"shared_scoop")
	_check(ledger.count(&"shared_scoop") == 2, "choices accumulate", failures)
	ledger.file(CreditLedgerState.Allocation.from_dictionary({
		"day": 2, "decision_id": "closing_credit_memo", "option_id": "share_feed_credit",
		"style_id": "shared_scoop", "worker_id": 1, "worker_name": "Pip", "cost_cents": 0,
		"outcome": "Shared.", "special_event": false, "projected": false,
	}))
	var saved := JSON.parse_string(JSON.stringify(ledger.to_save_data())) as Dictionary
	var restored := CreditLedgerState.validated(saved, 3, 6)
	_check(restored != null and JSON.parse_string(JSON.stringify(restored.to_save_data())) == saved, "the slice round-trips exactly", failures)
	var future := saved.duplicate(true)
	(future["last_credit_allocation"] as Dictionary)["day"] = 9
	_check(CreditLedgerState.validated(future, 3, 6) == null, "an allocation after the saved day is rejected", failures)
	var bad_style := saved.duplicate(true)
	(bad_style["last_credit_allocation"] as Dictionary)["style_id"] = "bribery"
	_check(CreditLedgerState.validated(bad_style, 3, 6) == null, "unknown styles are rejected", failures)
	var negative := saved.duplicate(true)
	(negative["credit_choice_counts"] as Dictionary)["shared_scoop"] = -1
	_check(CreditLedgerState.validated(negative, 3, 6) == null, "negative counts are rejected", failures)
	var missing := saved.duplicate(true)
	(missing["credit_choice_counts"] as Dictionary).erase("individual_merit")
	_check(CreditLedgerState.validated(missing, 3, 6) == null, "every style count must be present", failures)
	_check(CreditLedgerState.validated(CreditLedgerState.new().to_save_data(), 1, 6) != null, "an empty ledger is valid", failures)

	var sim := DepartmentSimulation.new(5, 4)
	sim.credit_choice_counts[&"management_innovation"] = 3
	_check(sim._credit_ledger.count(&"management_innovation") == 3, "the forwarding counts are the live ledger", failures)
	if not failures.is_empty():
		for failure in failures:
			push_error("CREDIT_LEDGER_STATE_TEST_FAILED: %s" % failure)
		quit(1)
		return
	print("CREDIT_LEDGER_STATE_TEST_PASSED")
	quit(0)


func _check(condition: bool, message: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(message)
