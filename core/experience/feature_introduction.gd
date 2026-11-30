class_name FeatureIntroduction
extends RefCounted

## Progressive disclosure for the five-shift probation file.
##
## Shift 1 is only the core loop: route claim files, Priority Peck, deliver
## eggs, answer incidents and file the closing credit memo. Each later shift
## introduces a focused set of floor or ledger tools. Retired Playbook HUD
## layers stay disabled across all modes so they never clutter the screen.

const RETIRED: Array[StringName] = [
	&"plan_menu",
	&"guided_strategies",
	&"manager_intervention",
	&"playbook_extras",
	&"career_workshop",
]

## feature id -> first probation shift on which the player sees it.
const SCHEDULE := {
	&"feed_party": 2,
	&"overtime": 2,
	&"flock_ties": 3,
	&"flockwatch_operations": 3,
	&"flockwatch_records": 3,
	# Shift 4: the capital layer (facilities, treasury terms, campus, managers).
	# Shifts 1-3 teach the floor; buying the office comes after the player can
	# read what a purchase would change.
	&"flockwatch_capital": 4,
	&"capital_blueprint": 4,
}

## Short, player-facing names for the "NEW THIS SHIFT" briefing line.
const LABELS := {
	&"feed_party": "FEED PARTY [P]",
	&"overtime": "OVERTIME [O]",
	&"flock_ties": "FLOCK TIES [B]",
	&"flockwatch_operations": "FLOCKWATCH OPS",
	&"flockwatch_capital": "FLOCKWATCH CAPITAL",
	&"flockwatch_records": "FLOCKWATCH RECORDS",
	&"capital_blueprint": "BUILD [CAPITAL]",
}

## Features the briefing line names (sub-features are folded into a parent).
const ANNOUNCED := [
	&"feed_party",
	&"overtime",
	&"flock_ties",
	&"flockwatch_capital",
]


static func first_shift(feature: StringName) -> int:
	return int(SCHEDULE.get(feature, 1))


## shift: current probation shift (1-based). gated: false for Senior Roost
## files, completed careers, or when the player has opted out.
static func introduced(feature: StringName, shift: int, gated: bool = true) -> bool:
	if feature in RETIRED:
		return false
	if not gated:
		return true
	return maxi(1, shift) >= first_shift(feature)


## Player-facing names of features that first appear on exactly this shift.
static func new_on_shift(shift: int) -> PackedStringArray:
	var names := PackedStringArray()
	for feature: StringName in ANNOUNCED:
		if first_shift(feature) == shift:
			names.append(String(LABELS.get(feature, String(feature).to_upper())))
	return names


static func briefing_line(shift: int) -> String:
	var names := new_on_shift(shift)
	if names.is_empty():
		return ""
	return "NEW THIS SHIFT: %s" % " · ".join(names)
