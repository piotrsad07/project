class_name LifeStories
extends RefCounted
## The longer stories of settlers' lives: ambitions, craft rivals, young people who seek their
## fortune, the wandering master, the village speaker and quarrels to judge. One per game, made after SocialSystem. No nodes.

var ambitions: AmbitionSystem
var rivalry: RivalrySystem
var journey: JourneySystem
var master: MasterSystem
var speaker: SpeakerSystem
var quarrels: QuarrelSystem
var visitors: VisitorSystem
var region: RegionSystem
var nature: NatureSystem
var expeditions: ExpeditionSystem
var world: WorldEvents
var thieves: Thieves
var caravans: CaravanSystem
var heroes: HeroSystem
var matches: MatchSystem
var aid: NeighbourAid
var fall: VillageFall
var _system: WorkerSystem


## `social` may be null (then there are no friends, feuds or craft rivals).
func _init(state: GameState, system: WorkerSystem, social: SocialSystem, unit: UnitDef) -> void:
	_system = system
	system.ties.connect_social(social)
	# First: a welcomed stranger's old village is known before their dream is picked.
	region = RegionSystem.new(state, system)
	region.found()
	ambitions = AmbitionSystem.new(state, system, social)
	rivalry = RivalrySystem.new(state, system, social)
	journey = JourneySystem.new(state, system, unit)
	master = MasterSystem.new(state, system)
	speaker = SpeakerSystem.new(state, system, social)
	quarrels = QuarrelSystem.new(state, system, social)
	visitors = VisitorSystem.new(state, system)
	nature = NatureSystem.new(state, system, region)
	expeditions = ExpeditionSystem.new(state, system)
	caravans = CaravanSystem.new(state, system)
	heroes = HeroSystem.new(state, system, unit)
	matches = MatchSystem.new(state, system, unit)
	system.stories_heroes = heroes
	world = WorldEvents.new(state, system, region)
	visitors.events = world
	thieves = Thieves.new(state, system)
	aid = NeighbourAid.new(state, system)
	fall = VillageFall.new(state, system, self)


## Call when a new game day starts, after the other daily systems.
func on_new_day() -> void:
	ambitions.on_new_day()
	rivalry.on_new_day()
	journey.on_new_day()
	master.on_new_day()
	speaker.on_new_day()
	quarrels.on_new_day()
	visitors.on_new_day()
	region.on_new_day()
	nature.on_new_day()
	world.on_new_day()
	aid.on_new_day()
	thieves.on_new_day()
	caravans.on_new_day()
	fall.on_new_day()
	heroes.on_new_day()
	matches.on_new_day()


## The dice, for ActionRecorder.seed_dice.
func dice() -> Array:
	return [rivalry, journey, master, quarrels, _system.ties.godparents, visitors, region, nature, expeditions, world, thieves, aid, caravans, heroes]
