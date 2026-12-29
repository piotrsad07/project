class_name RebuildBurntCommand
extends Command
## "Put back what burnt down." Every remembered spot that is free gets a site for the building
## one tier lower than the one that burnt (see FireSystem), at what that tier costs in full.
## What can't be paid yet is placed as a plan. Taken spots stay on the list.

var as_plan: bool
## Filled in by apply().
var placed: int = 0
var planned: int = 0
var blocked: int = 0


func _init(plan_all: bool = false) -> void:
	as_plan = plan_all


func is_valid(state: GameState) -> bool:
	return state.burnt.any(func(entry: Dictionary) -> bool: return _fits(state, entry))


func apply(state: GameState) -> void:
	for entry in state.burnt.duplicate():
		if not _fits(state, entry):
			blocked += 1
			continue
		var type: BuildingDef = entry["type"]
		var cost := BuildingTiers.full_cost(type)
		var as_planned := as_plan or not state.stockpile.can_afford(cost)
		# Placing it takes the entry off the list (see GameState._insert).
		state.add_construction_site(type, entry["position"], entry["rotation"], as_planned, cost)
		placed += 1
		planned += 1 if as_planned else 0
	state.history.forget()


func summary() -> String:
	var text := "Rebuilding %d" % placed
	if planned > 0:
		text += ", %d as plans" % planned
	if blocked > 0:
		text += ". %d spots are taken" % blocked
	return text


func _fits(state: GameState, entry: Dictionary) -> bool:
	return state.can_place(entry["type"], entry["position"], entry["rotation"])
