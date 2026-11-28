class_name EndingRoads
extends RefCounted

## "The road not taken" for the final review: the other Day-4 restructuring
## files the player could have closed, as short lines.

const ALTERNATIVES := {
	&"nominate_variance": "Release the lowest-ranked hen: FARMER'S FAVORITE.",
	&"fund_redeployment": "Pay to keep her and fix her route: BENEVOLENT ROOSTER.",
	&"contest_ranking": "Contest the ranking itself: THE FLOCK HAS A VOICE (if the flock believes you).",
}


## Empty when the campaign failed or the restructuring was never filed.
static func for_ending(ending: Dictionary, restructuring_resolved: bool) -> Array[String]:
	var roads: Array[String] = []
	if not bool(ending.get("passed", false)) or not restructuring_resolved:
		return roads
	var chosen := StringName(String(ending.get("option_id", "")))
	for option_id: StringName in ALTERNATIVES:
		if option_id != chosen:
			roads.append(String(ALTERNATIVES[option_id]))
	return roads
