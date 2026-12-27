class_name Drought
extends RefCounted
## Dry summers and which ground has water: near the river or a lake, or near a ditch that is
## joined to water (directly or through other ditch tiles). FieldService owns one.

var def: DroughtDef = preload("res://data/drought.tres")

var _state_ref: WeakRef
## Ditch tiles with water in them; worked out again after a road changes.
var _filled: Dictionary[Vector2i, bool] = {}
var _stale := true


func _init(game_state: GameState) -> void:
	_state_ref = weakref(game_state)
	game_state.road_placed.connect(func(_cell: Vector2i, _road: RoadDef) -> void: _stale = true)
	game_state.road_removed.connect(func(_cell: Vector2i, _road: RoadDef) -> void: _stale = true)


func _state() -> GameState:
	return _state_ref.get_ref() as GameState


## True while this year's summer is a dry one and it is that summer now.
func is_dry_now() -> bool:
	var clock := _state().clock
	var season := clock.season()
	if season == null or season.id != def.season_id:
		return false
	var year := clock.seasons.year_at(clock.total_hours)
	return year >= def.first_year and rand_from_seed(year * 6151 + 29)[0] % 1000 < int(def.chance * 1000.0)


## Growth speed on this field tile today (1.0 unless it is thirsty).
func growth_factor(cell: Vector2i) -> float:
	return def.thirsty_growth if is_thirsty(cell) else 1.0


## True if the tile lacks water in a dry summer on a day without rain.
func is_thirsty(cell: Vector2i) -> bool:
	if not is_dry_now():
		return false
	var state := _state()
	var weather := WeatherService.today(state.rules.weather, state.clock)
	if weather != null and weather.waters_fields:
		return false
	return not is_watered(cell)


## True if water or a filled ditch is within reach of the tile.
func is_watered(cell: Vector2i) -> bool:
	if WeatherService.is_near_water(_state().map, cell, def.water_reach):
		return true
	_refresh()
	for y in range(-def.water_reach, def.water_reach + 1):
		for x in range(-def.water_reach, def.water_reach + 1):
			if _filled.has(cell + Vector2i(x, y)):
				return true
	return false


## Fills the ditches next to water, then every ditch joined to them.
func _refresh() -> void:
	if not _stale:
		return
	_stale = false
	_filled.clear()
	var state := _state()
	var open: Array[Vector2i] = []
	for cell in state.road_cells():
		if state.road_at(cell).carries_water and WeatherService.is_near_water(state.map, cell, 1):
			_filled[cell] = true
			open.append(cell)
	while not open.is_empty():
		var cell: Vector2i = open.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + step
			var road := state.road_at(next)
			if road != null and road.carries_water and not _filled.has(next):
				_filled[next] = true
				open.append(next)
