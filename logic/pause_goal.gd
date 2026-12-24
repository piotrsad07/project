class_name PauseGoal
extends RefCounted
## The one goal the player waits for: the game pauses when it is reached. No nodes. GameState
## owns one (`GameState.pause_goal`); set it with SetPauseGoalCommand.

const NONE: StringName = &""
## `amount` of `resource` in the stores.
const GOODS: StringName = &"goods"
## `amount` settlers in the village.
const SETTLERS: StringName = &"settlers"
## Every started building site is finished (planned ones don't count).
const SITES: StringName = &"sites"
## The research `research` is done.
const RESEARCH: StringName = &"research"

var kind: StringName = NONE
var resource: ResourceDef
var research: StringName = &""
var amount: int = 0


func clear() -> void:
	kind = NONE
	resource = null
	research = &""
	amount = 0


func is_reached(state: GameState, settlers: int) -> bool:
	match kind:
		GOODS:
			return resource != null and state.stockpile.total(resource) >= amount
		SETTLERS:
			return settlers >= amount
		SITES:
			return not has_open_sites(state)
		RESEARCH:
			return research in state.research.done
	return false


static func has_open_sites(state: GameState) -> bool:
	for building in state.buildings:
		if building.is_under_construction() and not building.is_planned():
			return true
	return false


## "50 Planks in the stores", "" with no goal.
func describe(state: GameState) -> String:
	match kind:
		GOODS:
			return "%d %s in the stores" % [amount, resource.display_name]
		SETTLERS:
			return "%d settlers in the village" % amount
		SITES:
			return "All building sites are finished"
		RESEARCH:
			var found := state.research.catalog.find(research) if state.research.catalog != null else null
			return "%s is researched" % (found.display_name if found != null else String(research))
	return ""


func to_dictionary() -> Dictionary:
	return {"kind": String(kind), "resource": String(resource.id) if resource != null else "",
			"research": String(research), "amount": amount}


## `find_resource` turns an id into a ResourceDef. A goal that no longer makes sense is dropped.
func read(data: Dictionary, find_resource: Callable) -> void:
	clear()
	var saved := StringName(str(data.get("kind", "")))
	if not saved in [GOODS, SETTLERS, SITES, RESEARCH]:
		return
	if saved == GOODS:
		resource = find_resource.call(StringName(str(data.get("resource", ""))))
		if resource == null:
			return
	kind = saved
	research = StringName(str(data.get("research", "")))
	amount = maxi(int(data.get("amount", 0)), 0)
