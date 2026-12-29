class_name AutumnHuntCommand
extends Command
## "Call the autumn hunt from this lodge": once a year the hunters take many wild animals at
## once and the meat goes into the lodge. Fewer animals are left for the rest of the year.

var lodge: PlacedBuilding


func _init(hunters_lodge: PlacedBuilding) -> void:
	lodge = hunters_lodge


func is_valid(state: GameState) -> bool:
	var def := Wilds.def_of(state)
	var season := state.clock.season()
	if def == null or season == null or season.id != def.hunt_season:
		return false
	if lodge == null or not state.buildings.has(lodge) or lodge.is_under_construction() or not lodge.type.hunts:
		return false
	return state.life.last_hunt_year != state.clock.year() and not state.assigned_workers(lodge).is_empty() \
			and state.life.animals.size() > def.hunt_leave and lodge.storage.free_space(lodge.type.output) > 0


func apply(state: GameState) -> void:
	var def := Wilds.def_of(state)
	var per_animal := def.meat_per_animal
	if state.life.dogs > 0:
		per_animal += state.rules.life.dog_hunt_bonus
	var room := lodge.storage.free_space(lodge.type.output)
	var taken := mini(def.hunt_max_animals, state.life.animals.size() - def.hunt_leave)
	taken = mini(taken, ceili(float(room) / per_animal))
	state.life.animals.resize(state.life.animals.size() - taken)
	var meat := lodge.storage.add_produced(lodge.type.output, taken * per_animal)
	state.ledger.record(DailyLedger.MADE, lodge.type.output, meat)
	var hunters := state.assigned_workers(lodge)
	var hunter: Worker = null if hunters.is_empty() else hunters[state.clock.year() % hunters.size()]
	ProducedGoods.record(state, lodge, hunter, lodge.type.output, meat)
	state.life.last_hunt_year = state.clock.year()
	state.messages.add(&"village", "The autumn hunt brought home %d meat" % meat, null, lodge)
