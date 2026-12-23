class_name QueueResearchCommand
extends Command
## "Study this after what is being studied now" (queued = true), or take it out of the queue.

var research: ResearchDef
var queued: bool


func _init(target: ResearchDef, add: bool) -> void:
	research = target
	queued = add


func is_valid(state: GameState) -> bool:
	if queued:
		return state.research.can_queue(research)
	return research != null and research.id in state.research.queue


func apply(state: GameState) -> void:
	if queued:
		state.research.enqueue(research)
	else:
		state.research.dequeue(research)
