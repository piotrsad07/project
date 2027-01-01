class_name SaveStrangerSerializer
extends RefCounted
## The waiting stranger <-> Dictionary: a worker entry (see SaveWorkerSerializer) plus
## "days_left". Empty when nobody waits; saves from before strangers have no entry.


static func write(state: GameState) -> Dictionary:
	if state.stranger == null:
		return {}
	var entry := SaveWorkerSerializer._write_worker(state.stranger.person, state)
	entry["days_left"] = state.stranger.days_left
	return entry


static func apply(data: Dictionary, system: WorkerSystem, state: GameState, buildings: Array[PlacedBuilding], ctx: SaveContext) -> void:
	var unit := ctx.find_unit(StringName(str(data.get("unit", ""))))
	var house := SaveWorkerSerializer._building_at(buildings, int(data.get("home", -1)))
	if unit == null or house == null:
		return
	var person := Worker.new(unit, house, house.entrance_cell())
	person.display_name = str(data.get("name", ""))
	system.names.reserve(person.display_name)
	SaveWorkerSerializer._restore_names(data, person, system)
	SaveWorkerSerializer._restore_profile(data, person, ctx)
	person.hero = StringName(str(data.get("hero", "")))
	var passions: Variant = data.get("passions", {})
	if passions is Dictionary:
		person.skills.load_passions(passions, unit.passions)
	state.stranger = Stranger.new(person, maxi(int(data.get("days_left", 1)), 1))
