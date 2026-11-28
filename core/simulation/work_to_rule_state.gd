class_name WorkToRuleState
extends RefCounted

## The flock's work-to-rule labor action: one active day and at most one queued
## follow-up, each described by a typed Record.
##
## DepartmentSimulation owns one instance and reads its work and crack
## modifiers each tick; FlockRelationsDesk schedules actions through
## schedule(). The save slice keeps its historical top-level keys
## (work_to_rule_day, last_work_to_rule_record, queued_work_to_rule_day,
## queued_work_to_rule_record) so existing saves load unchanged.

const RECORD_VERSION := 1
const TRIGGERS: Array[StringName] = [&"petition_denied", &"compact_breached"]
const STATUSES: Array[StringName] = [&"scheduled", &"active", &"completed"]
const MAX_DAY := 9999
const OUTCOME := "The flock is following every written procedure, including the slow ones."


## One scheduled, active or completed work-to-rule day.
class Record:
	extends RefCounted

	var version: int = RECORD_VERSION
	var trigger: StringName = &""
	var petition_day: int = 0
	var effective_day: int = 0
	var status: StringName = &"scheduled"
	var sponsor_worker_id: int = -1
	var sponsor_worker_name: String = ""
	var work_multiplier: float = 1.0
	var crack_modifier: float = 0.0
	var outcome: String = ""
	## 0 until the day completes; only then written to the dictionary form.
	var completed_day: int = 0

	func to_dictionary() -> Dictionary:
		var result := {
			"version": version,
			"trigger": String(trigger),
			"petition_day": petition_day,
			"effective_day": effective_day,
			"status": String(status),
			"sponsor_worker_id": sponsor_worker_id,
			"sponsor_worker_name": sponsor_worker_name,
			"work_multiplier": work_multiplier,
			"crack_modifier": crack_modifier,
			"outcome": outcome,
		}
		if status == &"completed":
			result["completed_day"] = completed_day
		return result

	func duplicate_record() -> Record:
		return Record.from_dictionary(to_dictionary())

	## Lenient conversion for trusted in-process data (previews and fixtures).
	## Saves go through WorkToRuleState.validated_record() instead.
	static func from_dictionary(source: Dictionary) -> Record:
		if source.is_empty():
			return null
		var record := Record.new()
		record.version = int(source.get("version", RECORD_VERSION))
		record.trigger = StringName(String(source.get("trigger", "")))
		record.petition_day = int(source.get("petition_day", 0))
		record.effective_day = int(source.get("effective_day", 0))
		record.status = StringName(String(source.get("status", "scheduled")))
		record.sponsor_worker_id = int(source.get("sponsor_worker_id", -1))
		record.sponsor_worker_name = String(source.get("sponsor_worker_name", ""))
		record.work_multiplier = float(source.get("work_multiplier", DepartmentSimulation.WORK_TO_RULE_WORK_MULTIPLIER))
		record.crack_modifier = float(source.get("crack_modifier", DepartmentSimulation.WORK_TO_RULE_CRACK_MODIFIER))
		record.outcome = String(source.get("outcome", ""))
		record.completed_day = int(source.get("completed_day", 0))
		return record


var active_day: int = 0
var record: Record = null
var queued_day: int = 0
var queued_record: Record = null


func is_active(current_day: int) -> bool:
	return active_day == current_day


func work_multiplier(current_day: int) -> float:
	return DepartmentSimulation.WORK_TO_RULE_WORK_MULTIPLIER if is_active(current_day) else 1.0


func crack_modifier(current_day: int) -> float:
	return DepartmentSimulation.WORK_TO_RULE_CRACK_MODIFIER if is_active(current_day) else 0.0


func record_dictionary() -> Dictionary:
	return record.to_dictionary() if record != null else {}


func queued_record_dictionary() -> Dictionary:
	return queued_record.to_dictionary() if queued_record != null else {}


func snapshot(current_day: int) -> Dictionary:
	return {
		"active": is_active(current_day),
		"scheduled": active_day > current_day,
		"day": active_day,
		"queued_day": queued_day,
		"threshold": DepartmentSimulation.WORK_TO_RULE_SOLIDARITY_THRESHOLD,
		"work_multiplier": work_multiplier(current_day),
		"crack_modifier": crack_modifier(current_day),
		"record": record_dictionary(),
		"queued_record": queued_record_dictionary(),
	}


## Files a work-to-rule action. Returns false only when the day is out of
## range or both the active and queued slots are already taken by other days.
func schedule(
	trigger: StringName,
	sponsor_id: int,
	sponsor_name: String,
	petition_day: int,
	effective_day: int,
	current_day: int,
) -> bool:
	if effective_day < current_day or effective_day > MAX_DAY:
		return false
	var filed := Record.new()
	filed.trigger = trigger
	filed.petition_day = petition_day
	filed.effective_day = effective_day
	filed.status = &"active" if effective_day == current_day else &"scheduled"
	filed.sponsor_worker_id = sponsor_id
	filed.sponsor_worker_name = sponsor_name
	filed.work_multiplier = DepartmentSimulation.WORK_TO_RULE_WORK_MULTIPLIER
	filed.crack_modifier = DepartmentSimulation.WORK_TO_RULE_CRACK_MODIFIER
	filed.outcome = OUTCOME
	if active_day == 0:
		active_day = effective_day
		record = filed
		return true
	if active_day == effective_day:
		return true
	if active_day == current_day and effective_day > current_day and queued_day == 0:
		queued_day = effective_day
		queued_record = filed
		return true
	return queued_day == effective_day


## Called when a new shift opens: marks today's action active and promotes a
## queued action whose day has arrived.
func activate_for_day(current_day: int) -> void:
	if active_day == current_day and record != null:
		record.status = &"active"
	if active_day == 0 and queued_day == current_day:
		active_day = queued_day
		record = queued_record.duplicate_record() if queued_record != null else null
		if record != null:
			record.status = &"active"
		queued_day = 0
		queued_record = null


## Closes the action for a finished day and returns its final snapshot, or {}
## when no action ran that day.
func finish_day(completed_day: int, current_day: int) -> Dictionary:
	if active_day != completed_day:
		return {}
	var completed := snapshot(current_day)
	completed["completed"] = true
	if record != null:
		record.status = &"completed"
		record.completed_day = completed_day
	active_day = 0
	return completed


func to_save_data() -> Dictionary:
	return {
		"work_to_rule_day": active_day,
		"last_work_to_rule_record": record_dictionary(),
		"queued_work_to_rule_day": queued_day,
		"queued_work_to_rule_record": queued_record_dictionary(),
	}


## Validates a saved slice without touching any live state. Returns the
## restored state, or null when anything is malformed.
static func validated(data: Dictionary, saved_day: int, worker_count: int) -> WorkToRuleState:
	if not _is_integral(data.get("work_to_rule_day", null)) or not _is_integral(data.get("queued_work_to_rule_day", null)):
		return null
	var restored := WorkToRuleState.new()
	restored.active_day = int(data.get("work_to_rule_day", -1))
	restored.queued_day = int(data.get("queued_work_to_rule_day", -1))
	if restored.active_day < 0 or restored.active_day > MAX_DAY or restored.queued_day < 0 or restored.queued_day > MAX_DAY:
		return null
	var active_result := validated_record(data.get("last_work_to_rule_record", {}), saved_day, worker_count)
	var queued_result := validated_record(data.get("queued_work_to_rule_record", {}), saved_day, worker_count)
	if not bool(active_result.get("valid", false)) or not bool(queued_result.get("valid", false)):
		return null
	restored.record = active_result.get("record") as Record
	restored.queued_record = queued_result.get("record") as Record
	# The day fields and their records must describe the same action.
	if restored.active_day == 0:
		if restored.record != null and restored.record.status != &"completed":
			return null
	elif (
		restored.record == null
		or restored.record.effective_day != restored.active_day
		or restored.active_day < saved_day
	):
		return null
	if restored.queued_day == 0:
		if restored.queued_record != null:
			return null
	elif (
		restored.queued_record == null
		or restored.queued_record.effective_day != restored.queued_day
		or restored.queued_day <= saved_day
		or restored.active_day != saved_day
	):
		return null
	return restored


## {"valid": bool, "record": Record or null}. An empty dictionary is a valid
## absent record.
static func validated_record(value: Variant, saved_day: int, worker_count: int) -> Dictionary:
	var invalid := {"valid": false, "record": null}
	if not value is Dictionary:
		return invalid
	var source := value as Dictionary
	if source.is_empty():
		return {"valid": true, "record": null}
	for field in ["version", "petition_day", "effective_day", "sponsor_worker_id"]:
		if not _is_integral(source.get(field, null)):
			return invalid
	for field in ["trigger", "status", "sponsor_worker_name", "outcome"]:
		if typeof(source.get(field, null)) not in [TYPE_STRING, TYPE_STRING_NAME]:
			return invalid
	for field in ["work_multiplier", "crack_modifier"]:
		if typeof(source.get(field, null)) not in [TYPE_FLOAT, TYPE_INT]:
			return invalid
	var restored := Record.from_dictionary(source)
	if (
		restored.version != RECORD_VERSION
		or restored.trigger not in TRIGGERS
		or restored.status not in STATUSES
		or restored.petition_day not in DepartmentSimulation.FLOCK_PETITION_DAYS
		or restored.effective_day <= restored.petition_day
		or restored.effective_day > mini(MAX_DAY, restored.petition_day + 2)
		or restored.sponsor_worker_id < 0 or restored.sponsor_worker_id >= worker_count
		or restored.sponsor_worker_name.is_empty()
		or restored.outcome.is_empty()
		or not is_equal_approx(restored.work_multiplier, DepartmentSimulation.WORK_TO_RULE_WORK_MULTIPLIER)
		or not is_equal_approx(restored.crack_modifier, DepartmentSimulation.WORK_TO_RULE_CRACK_MODIFIER)
	):
		return invalid
	if (
		(restored.status == &"scheduled" and restored.effective_day <= saved_day)
		or (restored.status == &"active" and restored.effective_day != saved_day)
	):
		return invalid
	if restored.status == &"completed":
		if not _is_integral(source.get("completed_day", null)):
			return invalid
		if restored.completed_day != restored.effective_day or restored.effective_day > saved_day:
			return invalid
	# Saved modifiers are informational; the shipped tuning is authoritative.
	restored.work_multiplier = DepartmentSimulation.WORK_TO_RULE_WORK_MULTIPLIER
	restored.crack_modifier = DepartmentSimulation.WORK_TO_RULE_CRACK_MODIFIER
	return {"valid": true, "record": restored}


static func _is_integral(value: Variant) -> bool:
	if typeof(value) == TYPE_INT:
		return true
	if typeof(value) != TYPE_FLOAT:
		return false
	var number := float(value)
	return is_finite(number) and number == floor(number)
