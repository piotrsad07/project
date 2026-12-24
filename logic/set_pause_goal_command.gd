class_name SetPauseGoalCommand
extends Command
## "Pause the game when this is reached." Replaces the current goal; kind &"" clears it.
## See PauseGoal for the kinds and which of the other values each one needs.

var kind: StringName
var resource: ResourceDef
var research: StringName
var amount: int


func _init(goal_kind: StringName = PauseGoal.NONE, goal_resource: ResourceDef = null,
		research_id: StringName = &"", goal_amount: int = 0) -> void:
	kind = goal_kind
	resource = goal_resource
	research = research_id
	amount = goal_amount


func is_valid(state: GameState) -> bool:
	match kind:
		PauseGoal.NONE:
			return true
		PauseGoal.GOODS:
			return resource != null and amount > 0 and state.stockpile.total(resource) < amount
		PauseGoal.SETTLERS:
			return amount > 0
		PauseGoal.SITES:
			return PauseGoal.has_open_sites(state)
		PauseGoal.RESEARCH:
			return research != &"" and not research in state.research.done
	return false


func apply(state: GameState) -> void:
	state.pause_goal.kind = kind
	state.pause_goal.resource = resource
	state.pause_goal.research = research
	state.pause_goal.amount = amount
