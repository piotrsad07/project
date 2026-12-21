class_name StartResearchCommand
extends Command
## "Study this research now." Only valid if it is open and its goods are paid or affordable.

var research: ResearchDef


func _init(target: ResearchDef) -> void:
	research = target


func is_valid(state: GameState) -> bool:
	return state.research.can_start(research)


func apply(state: GameState) -> void:
	state.research.start(research)
