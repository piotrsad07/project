class_name FieldForecast
extends RefCounted
## What the player can expect from a farm or orchard: days until the harvest, the fruit autumns an
## orchard has left, and how much of the soil is tired. It only reads the game. No nodes.

## How far ahead a ripening time is looked for.
const MAX_DAYS_AHEAD := 1000


## The lines about this building's fields, for its panel ([] if it has none).
static func lines(state: GameState, building: PlacedBuilding) -> Array[String]:
	var work := building.type.work as FarmWork
	if work == null:
		return []
	var cells := state.fields.cells_of(building)
	if cells.is_empty():
		return []
	if not work.tires_soil():
		return _orchard_lines(state, cells)
	return _farm_lines(state, cells)


## Game hours until the GROWING crop on this tile is ripe, at the season's and the bees' speed,
## without the farmer's work. -1 if it dies first (or never ripens), or nothing is growing there.
static func hours_until_ripe(state: GameState, cell: Vector2i,
		helpers: Array[PlacedBuilding]) -> float:
	var crop := state.fields.crop_of(cell)
	if crop == null or crop.is_tree() \
			or state.fields.crop_state(cell) != FieldService.CropState.GROWING:
		return -1.0
	var day_hours := float(state.clock.def.hours_per_day)
	var bees := Pollination.factor_from(helpers, cell)
	var now := state.clock.total_hours
	var time := now
	var needed := (1.0 - state.fields.growth(cell)) * crop.grow_game_hours
	for i in MAX_DAYS_AHEAD:
		if crop.dies_in_season(state.clock.seasons.season_at(time)):
			return -1.0
		var speed := state.clock.seasons.growth_multiplier_at(time) * bees
		var next_day := (floorf(time / day_hours) + 1.0) * day_hours
		var gain := (next_day - time) * speed
		if gain >= needed and speed > 0.0:
			return time + needed / speed - now
		needed -= gain
		time = next_day
	return -1.0


static func _farm_lines(state: GameState, cells: Array[Vector2i]) -> Array[String]:
	var helpers := Pollination.helpers(state)
	var ripe := 0
	var lost := 0
	var soonest := INF
	for cell in cells:
		match state.fields.crop_state(cell):
			FieldService.CropState.RIPE:
				ripe += 1
			FieldService.CropState.GROWING:
				var hours := hours_until_ripe(state, cell, helpers)
				if hours < 0.0:
					lost += 1
				else:
					soonest = minf(soonest, hours)
	var result: Array[String] = []
	if ripe > 0:
		result.append("%s ripe now." % _tiles(ripe))
	if soonest < INF:
		result.append("Next harvest in %s." % _days(soonest / state.clock.def.hours_per_day))
	if lost > 0:
		result.append("%s will not ripen in time." % _tiles(lost))
	if result.is_empty():
		result.append("Nothing is growing yet.")
	result.append_array(_soil_lines(state, cells))
	return result


## "3 of 12 tiles are tired of wheat." for each crop the soil is tired of.
static func _soil_lines(state: GameState, cells: Array[Vector2i]) -> Array[String]:
	var tired: Dictionary[StringName, int] = {}
	for cell in cells:
		if state.fields.is_tired(cell):
			var id := state.fields.tired_crop(cell)
			tired[id] = tired.get(id, 0) + 1
	var crops: CropCatalog = load("res://data/crop_catalog.tres")
	var result: Array[String] = []
	for id in tired:
		var crop := crops.find(id)
		var crop_name := String(id) if crop == null else crop.display_name.to_lower()
		result.append("%d of %s tired of %s." % [tired[id], _tiles(cells.size()).to_lower(), crop_name])
	return result


static func _orchard_lines(state: GameState, cells: Array[Vector2i]) -> Array[String]:
	var trees := 0
	var ripe := 0
	var young := 0
	var first_fruit := 0
	var fewest := 0
	var most := 0
	for cell in cells:
		var crop := state.fields.crop_of(cell)
		if crop == null or not crop.is_tree():
			continue
		var age := state.fields.tree_age(cell)
		# Autumns with fruit still to come, not counting the one whose fruit hangs now.
		var left := crop.barren_seasons + crop.bearing_seasons - maxi(age, crop.barren_seasons)
		fewest = left if trees == 0 else mini(fewest, left)
		most = maxi(most, left)
		trees += 1
		if state.fields.crop_state(cell) == FieldService.CropState.RIPE:
			ripe += 1
		if not crop.bears_at(age):
			var wait := crop.barren_seasons + 1 - age
			first_fruit = wait if young == 0 else mini(first_fruit, wait)
			young += 1
	if trees == 0:
		return ["No trees planted yet."]
	var result: Array[String] = []
	if ripe > 0:
		result.append("Fruit ripe on %s." % _count(ripe, "tree"))
	if young > 0:
		result.append("%s still young, first fruit in %s." % [_count(young, "tree"),
				_count(first_fruit, "autumn")])
	if most == 0:
		result.append("This is the last fruit of these trees.")
	elif fewest == most:
		result.append("Fruit autumns left after this: %d." % most if ripe > 0
				else "Fruit autumns left: %d." % most)
	else:
		result.append("Fruit autumns left: %d to %d." % [fewest, most])
	return result


static func _days(days: float) -> String:
	if days < 1.0:
		return "less than a day"
	return "about %s" % _count(roundi(days), "day")


static func _tiles(count: int) -> String:
	return _count(count, "tile")


static func _count(count: int, word: String) -> String:
	return "%d %s%s" % [count, word, "" if count == 1 else "s"]
