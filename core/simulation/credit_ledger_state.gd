class_name CreditLedgerState
extends RefCounted

## Who got the credit: running counts of each closing-credit style and the
## most recent allocation, as a typed Allocation record.
##
## Owned by DepartmentSimulation; FlockRelationsDesk files restructuring
## allocations through it. The save slice keeps its historical top-level keys
## (credit_choice_counts, last_credit_allocation).

const MAX_COUNT := 9999
const MAX_COST_CENTS := 2_000_000_000


## One filed closing-credit (or restructuring) decision.
class Allocation:
	extends RefCounted

	var day: int = 0
	var decision_id: String = ""
	var option_id: StringName = &""
	var style_id: StringName = &""
	var worker_id: int = -1
	var worker_name: String = ""
	var cost_cents: int = 0
	var outcome: String = ""
	var special_event: bool = false
	var projected: bool = false

	func to_dictionary() -> Dictionary:
		return {
			"day": day,
			"decision_id": decision_id,
			"option_id": String(option_id),
			"style_id": String(style_id),
			"worker_id": worker_id,
			"worker_name": worker_name,
			"cost_cents": cost_cents,
			"outcome": outcome,
			"special_event": special_event,
			"projected": projected,
		}

	## Lenient conversion for trusted in-process data (previews, fixtures).
	static func from_dictionary(source: Dictionary) -> Allocation:
		if source.is_empty():
			return null
		var allocation := Allocation.new()
		allocation.day = int(source.get("day", 0))
		allocation.decision_id = String(source.get("decision_id", ""))
		allocation.option_id = StringName(String(source.get("option_id", "")))
		allocation.style_id = StringName(String(source.get("style_id", "")))
		allocation.worker_id = int(source.get("worker_id", -1))
		allocation.worker_name = String(source.get("worker_name", ""))
		allocation.cost_cents = int(source.get("cost_cents", 0))
		allocation.outcome = String(source.get("outcome", ""))
		allocation.special_event = bool(source.get("special_event", false))
		allocation.projected = bool(source.get("projected", false))
		return allocation


var counts: Dictionary[StringName, int] = {}
var last: Allocation = null


func _init() -> void:
	for style_id in DepartmentSimulation.CREDIT_STYLE_IDS:
		counts[style_id] = 0


func count(style_id: StringName) -> int:
	return int(counts.get(style_id, 0))


func record_choice(style_id: StringName) -> void:
	counts[style_id] = count(style_id) + 1


func file(allocation: Allocation) -> void:
	last = allocation


func last_dictionary() -> Dictionary:
	return last.to_dictionary() if last != null else {}


func to_save_data() -> Dictionary:
	var saved_counts: Dictionary = {}
	for style_id in DepartmentSimulation.CREDIT_STYLE_IDS:
		saved_counts[String(style_id)] = maxi(0, count(style_id))
	return {"credit_choice_counts": saved_counts, "last_credit_allocation": last_dictionary()}


## Validates a saved slice without touching live state. Returns null on any
## malformed count or allocation.
static func validated(data: Dictionary, saved_day: int, worker_count: int) -> CreditLedgerState:
	var counts_value: Variant = data.get("credit_choice_counts", {})
	if not counts_value is Dictionary:
		return null
	var restored := CreditLedgerState.new()
	for style_id in DepartmentSimulation.CREDIT_STYLE_IDS:
		var raw: Variant = (counts_value as Dictionary).get(String(style_id), null)
		if not _is_integral(raw) or int(raw) < 0 or int(raw) > MAX_COUNT:
			return null
		restored.counts[style_id] = int(raw)
	var allocation_value: Variant = data.get("last_credit_allocation", {})
	if not allocation_value is Dictionary:
		return null
	var source := allocation_value as Dictionary
	if source.is_empty():
		return restored
	for field in ["day", "worker_id", "cost_cents"]:
		if not _is_integral(source.get(field, null)):
			return null
	for field in ["decision_id", "option_id", "style_id", "worker_name", "outcome"]:
		if typeof(source.get(field, null)) not in [TYPE_STRING, TYPE_STRING_NAME]:
			return null
	for field in ["special_event", "projected"]:
		if typeof(source.get(field, null)) != TYPE_BOOL:
			return null
	var allocation := Allocation.from_dictionary(source)
	if (
		allocation.day < 1 or allocation.day > saved_day
		or allocation.worker_id < -1 or allocation.worker_id >= worker_count
		or allocation.cost_cents < 0 or allocation.cost_cents > MAX_COST_CENTS
		or allocation.option_id not in DepartmentSimulation.CREDIT_OPTION_IDS
		or allocation.style_id not in DepartmentSimulation.CREDIT_STYLE_IDS
		or allocation.outcome.is_empty()
	):
		return null
	restored.last = allocation
	return restored


static func _is_integral(value: Variant) -> bool:
	if typeof(value) == TYPE_INT:
		return true
	if typeof(value) != TYPE_FLOAT:
		return false
	var number := float(value)
	return is_finite(number) and number == floor(number)
