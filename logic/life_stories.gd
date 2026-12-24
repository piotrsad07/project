class_name LifeStories
extends RefCounted
## The longer stories of settlers' lives: ambitions, craft rivals, young people who seek their
## fortune, and the wandering master. One per game, made after SocialSystem. No nodes.

var ambitions: AmbitionSystem
var rivalry: RivalrySystem
var journey: JourneySystem
var master: MasterSystem


## `social` may be null (then there are no friends, feuds or craft rivals).
func _init(state: GameState, system: WorkerSystem, social: SocialSystem, unit: UnitDef) -> void:
	ambitions = AmbitionSystem.new(state, system, social)
	rivalry = RivalrySystem.new(state, system, social)
	journey = JourneySystem.new(state, system, unit)
	master = MasterSystem.new(state, system)


## Call when a new game day starts, after the other daily systems.
func on_new_day() -> void:
	ambitions.on_new_day()
	rivalry.on_new_day()
	journey.on_new_day()
	master.on_new_day()


## The dice, for ActionRecorder.seed_dice.
func dice() -> Array:
	return [rivalry, journey, master]
