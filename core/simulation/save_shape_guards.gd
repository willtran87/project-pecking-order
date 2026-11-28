class_name SaveShapeGuards
extends RefCounted

## Pre-mutation shape checks for save fields that restore_save_state converts
## late (found by save_fuzz_test: a wrong type there crashed the restore half
## way through). Returns the codec line to report, or 0 when the data is safe.


static func first_violation(data: Dictionary) -> int:
	# Found by save_fuzz_test: these were converted during the mutation phase,
	# where a wrong type crashed the restore half-way through.
	for key: String in ["overtime_enabled", "feed_party_used_today"]:
		if data.has(key) and typeof(data[key]) != TYPE_BOOL:
			return 404
	for key: String in ["rng_state", "claim_rng_state"]:
		if data.has(key) and (typeof(data[key]) != TYPE_STRING or not String(data[key]).is_valid_int()):
			return 407
	for key: String in ["campaign_unlocks", "lane_processed_totals", "lane_processed_today", "decision_modifiers"]:
		if data.has(key) and not data[key] is Dictionary:
			return 410
	for unlock_value: Variant in (data.get("campaign_unlocks", {}) as Dictionary).values():
		if typeof(unlock_value) != TYPE_BOOL:
			return 413
	for lane_key in ["lane_processed_totals", "lane_processed_today"]:
		for count_value: Variant in (data.get(lane_key, {}) as Dictionary).values():
			if not _is_integral(count_value):
				return 417
	for modifier_value: Variant in (data.get("decision_modifiers", {}) as Dictionary).values():
		if typeof(modifier_value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(modifier_value)):
			return 420
	return 0


static func _is_integral(value: Variant) -> bool:
	if typeof(value) == TYPE_INT:
		return true
	if typeof(value) != TYPE_FLOAT:
		return false
	var number := float(value)
	return is_finite(number) and number == floor(number)
