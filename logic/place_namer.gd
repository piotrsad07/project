class_name PlaceNamer
extends RefCounted
## Places that name themselves: the first harvest, masterwork, old-age death and burned
## building each give their spot a name (the player can rename it with L). No nodes.

var _state: GameState


func _init(state: GameState, system: WorkerSystem) -> void:
	_state = state
	state.fields.crop_harvested.connect(func(cell: Vector2i, _crop: CropDef, farmer: Worker) -> void:
		if farmer != null and _def() != null:
			_name(cell, "harvest", _def().harvest_place, farmer))
	system.life.masterwork_made.connect(func(who: Worker, _skill: SkillDef) -> void:
		if _def() != null:
			_name(who.tile, "masterwork", _def().masterwork_place, who))
	system.life.died.connect(func(who: Worker, _line: String) -> void:
		if _def() != null:
			_name(who.tile, "death", _def().death_place, who))
	system.combat.died.connect(func(who: Worker, _line: String) -> void:
		if _def() != null:
			_name(who.tile, "death", _def().death_place, who))
	system.fire.building_burned.connect(func(building: PlacedBuilding) -> void:
		if _def() != null:
			_name(building.cells()[0], "fire", _def().fire_place, null))


func _def() -> LegacyDef:
	return _state.rules.legacy if _state.rules != null else null


func _name(cell: Vector2i, event: String, pattern: String, who: Worker) -> void:
	if _state.legacy.named.has(event) or _is_crowded(cell):
		return
	var first := "" if who == null else who.display_name.get_slice(" ", 0)
	var place := pattern.format({"name": first}).left(NamePlaceCommand.MAX_LENGTH)
	_state.legacy.named.append(event)
	_state.life.places[cell] = place
	var text := _def().place_text.format({"place": place})
	_state.chronicle.add(&"place", text)
	_state.messages.add(&"village", text)


func _is_crowded(cell: Vector2i) -> bool:
	for other: Vector2i in _state.life.places:
		if Vector2(other - cell).length() <= _def().place_spacing:
			return true
	return false
