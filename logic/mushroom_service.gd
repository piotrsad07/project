class_name MushroomService
extends BushService
## Mushrooms under the trees, up on a rainy day and the day after it in the right season
## (GameRulesDef.mushrooms). Each tree gives one picking a day. Not saved: after loading a
## tree may be picked again the same day.

## Tree tile -> the day it was picked.
var _picked: Dictionary[Vector2i, int] = {}


## True if mushrooms are in the woods today.
func are_up() -> bool:
	var def := _state.rules.mushrooms if _state.rules != null else null
	if def == null or _state.clock == null:
		return false
	var season := _state.clock.season()
	if season == null or not def.seasons_after_rain.has(season.id):
		return false
	var day := _state.clock.day()
	return _rained(day) or _rained(day - 1)


func bush_at(cell: Vector2i) -> BushDef:
	if not are_up() or not holds(cell) or _picked.get(cell, -1) == _state.clock.day():
		return null
	return _state.rules.mushrooms


## Tile only (see HarvestNodeService.holds): any grown tree.
func holds(cell: Vector2i) -> bool:
	if not _state.is_on_map(cell):
		return false
	var terrain := _service.terrain_catalog().find(_state.map.get_tile(cell.x, cell.y))
	return terrain != null and terrain.tree != null


func pick(cell: Vector2i) -> BushDef:
	var found := bush_at(cell)
	if found != null:
		_reserved.erase(cell)
		_picked[cell] = _state.clock.day()
	return found


func _rained(day: int) -> bool:
	var weather := WeatherService.on_day(_state.rules.weather, _state.clock, day)
	return weather != null and weather.waters_fields
