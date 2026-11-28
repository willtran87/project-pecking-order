class_name SimulationContent
extends Resource

## Authored content the simulation reads: incidents and their follow-ups,
## market contracts and clauses, flock petitions, claim resolutions,
## personnel actions and manager candidates. Data file:
## core/simulation/balance/default_content.tres (edit in the inspector or as
## text). DepartmentSimulation exposes each table under its historical
## UPPER_CASE name as a deep-frozen static var.

@export var incident_definitions: Dictionary = {}
@export var incident_follow_through_definitions: Dictionary = {}
@export var market_contract_definitions: Dictionary = {}
@export var market_contract_clause_definitions: Dictionary = {}
@export var flock_petition_definitions: Dictionary = {}
@export var claim_resolution_definitions: Dictionary = {}
@export var personnel_action_definitions: Dictionary = {}
@export var manager_candidate_definitions: Dictionary = {}
