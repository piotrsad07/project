class_name FieldService
extends RefCounted
## Farm fields. Which map tiles are fields (MapData.Tile.FIELD, walkable, a bit slower), which
## farmhouse owns each, and the crop state of each tile:
## UNPLOWED (new, or after a harvest, or after the crop died) -> PLOWED (by a farmer) ->
## GROWING (planted) -> RIPE (grown) -> harvested -> UNPLOWED.
## A sick tile (BlightDef) is BLIGHTED until a farmer cuts it out or the night takes it.
## In a dry summer (Drought) tiles without water grow slowly.
## Growth runs on game time x the season's growth multiplier (state.clock.growth_multiplier()).
## Crops die (back to UNPLOWED) while the current season is in their CropDef.dies_in.
## Fruit trees (CropDef.is_tree) don't grow by the hour: each start of their fruit_season adds one
## to their age. A young tree stays GROWING; an old enough one turns RIPE. Picked fruit (or fruit
## still hanging when the season ends) puts it back to GROWING, and after its last fruit season
## it dies (UNPLOWED). Bees of a working apiary nearby give more fruit (Pollination).
## A demolished farmhouse's fields turn back into grass.
## Soil (SoilDef): harvesting one crop again and again tires a tile, so it gives less. The tile
## keeps its tiredness when the field is removed; bare ground and orchard land recover like a
## resting field. Trees never tire the soil.
## GameState owns one (`GameState.fields`).
## It keeps only a weak reference to the GameState (GameState holds it, so no reference loop).
## OWNER: teammate "fields".

## The order is saved as a number: never reorder, add new states at the end.
enum CropState { UNPLOWED, PLOWED, GROWING, RIPE, BLIGHTED }

## Growing crops send crop_changed each time they grow by this much (so views can grow sprouts).
const GROWTH_VIEW_STEP: float = 0.25

## Field tiles were added to or removed from this farmhouse.
signal field_changed(building: PlacedBuilding)
## A field tile's crop state changed (plowed, planted, ripe, harvested, died, removed).
signal crop_changed(cell: Vector2i)
## A ripe tile was harvested, by the farmer who had claimed it (null if nobody had).
signal crop_harvested(cell: Vector2i, crop: CropDef, farmer: Worker)

## The tiredness numbers (data/soil.tres).
var soil: SoilDef = preload("res://data/soil.tres")

## The blight numbers (data/blight.tres) and water for dry summers.
var blight: BlightDef = preload("res://data/blight.tres")
var drought: Drought
var rng := RandomNumberGenerator.new()

## The last day blight was looked at (-1 = not yet).
var _blight_day: int = -1
var _state_ref: WeakRef
## Tiredness of each tile that has any, and the id of the crop it is tired of.
var _tiredness: Dictionary[Vector2i, int] = {}
var _tired_crop: Dictionary[Vector2i, StringName] = {}
## The crop each tile was sown with last (for rotating farms).
var _last_crop: Dictionary[Vector2i, StringName] = {}
## The last day the soil was looked at (-1 = not yet, so a loaded game gets no extra rest).
var _soil_day: int = -1
## Which farmhouse owns each field tile.
var _owners: Dictionary[Vector2i, PlacedBuilding] = {}
## The CropState (as int) of each field tile.
var _states: Dictionary[Vector2i, int] = {}
## The crop on each GROWING or RIPE tile.
var _crops: Dictionary[Vector2i, CropDef] = {}
## How far each GROWING or RIPE tile has grown, 0 to 1.
var _growth: Dictionary[Vector2i, float] = {}
## How many fruit seasons each tree has seen since it was planted.
var _ages: Dictionary[Vector2i, int] = {}
## The season of the last tick ("" before the first), to notice when a new one starts.
var _season_id: StringName = &""
## The farmer who has claimed each tile.
var _claims: Dictionary[Vector2i, Worker] = {}
## Field tiles drawn over a stump no plow has dug out yet: removing the field leaves the stump.
var _stumps: Dictionary[Vector2i, bool] = {}


func _init(game_state: GameState) -> void:
	_state_ref = weakref(game_state)
	drought = Drought.new(game_state)
	rng.randomize()
	game_state.building_removed.connect(_on_building_removed)
	game_state.building_moved.connect(_on_building_moved)


func _state() -> GameState:
	return _state_ref.get_ref() as GameState


# --- reading -------------------------------------------------------------

func is_field(cell: Vector2i) -> bool:
	return _owners.has(cell)


## The farmhouse that owns this field tile, or null.
func owner_of(cell: Vector2i) -> PlacedBuilding:
	return _owners.get(cell)


func cells_of(building: PlacedBuilding) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for cell in _owners:
		if _owners[cell] == building:
			result.append(cell)
	return result


func crop_state(cell: Vector2i) -> CropState:
	return _states.get(cell, CropState.UNPLOWED) as CropState


## The crop growing or ripe on the tile, or null.
func crop_of(cell: Vector2i) -> CropDef:
	return _crops.get(cell)


## How far the crop has grown, 0.0 to 1.0 (1.0 = ripe; 0.0 if nothing is planted).
func growth(cell: Vector2i) -> float:
	return _growth.get(cell, 0.0)


## How many fruit seasons the tree on this tile has seen (0 if there is no tree).
func tree_age(cell: Vector2i) -> int:
	return _ages.get(cell, 0)
# --- soil ------------------------------------------------------------------

## Steps of tiredness, 0 = fresh.
func tiredness(cell: Vector2i) -> int:
	return _tiredness.get(cell, 0)


## The id of the crop the tile is tired of (&"" for a fresh tile).
func tired_crop(cell: Vector2i) -> StringName:
	return _tired_crop.get(cell, &"")


func is_tired(cell: Vector2i) -> bool:
	return tiredness(cell) >= soil.tired_from


## Units a harvest of this crop on this tile gives. Every field harvest goes through here.
func yield_for(cell: Vector2i, crop: CropDef) -> int:
	if crop.is_tree():
		var state := _state()
		var bees := Pollination.fruit_factor(state, cell) if state != null else 1.0
		return roundi(crop.yield_per_tile * bees)
	if not is_tired(cell) or tired_crop(cell) != crop.id:
		return crop.yield_per_tile
	return mini(crop.yield_per_tile, maxi(soil.min_yield, crop.yield_per_tile - soil.tired_penalty))


## A harvest of the same crop tires the tile more; another crop eases it.
func _wear_soil(cell: Vector2i, crop: CropDef) -> void:
	if tiredness(cell) == 0 or tired_crop(cell) == crop.id:
		_set_soil(cell, crop.id, mini(tiredness(cell) + 1, soil.max_tiredness))
	else:
		_set_soil(cell, tired_crop(cell), tiredness(cell) - 1)


func _set_soil(cell: Vector2i, crop_id: StringName, steps: int) -> void:
	if steps <= 0:
		_tiredness.erase(cell)
		_tired_crop.erase(cell)
		return
	_tiredness[cell] = steps
	_tired_crop[cell] = crop_id


## Takes steps off a tile and tells the views if it stopped being tired.
func _recover(cell: Vector2i, steps: int) -> void:
	var was_tired := is_tired(cell)
	_set_soil(cell, tired_crop(cell), tiredness(cell) - steps)
	if was_tired != is_tired(cell):
		crop_changed.emit(cell)


## Bare ground, and a resting farm's tiles with nothing on them.
func _is_resting(cell: Vector2i) -> bool:
	if not _owners.has(cell) or not (_owners[cell].type.work as FarmWork).tires_soil():
		return true
	return _owners[cell].fields_resting and crop_state(cell) < CropState.GROWING


## Catches up the days that began since the last tick: a growing day rests the resting tiles, the
## first day of winter rests every tile a little.
func _rest_soil(clock: GameClock) -> void:
	var today := clock.day()
	if _soil_day < 0:
		_soil_day = today
	while _soil_day < today:
		_soil_day += 1
		if _grows_on(clock, _soil_day):
			for cell in _tiredness.keys():
				if _is_resting(cell):
					_recover(cell, soil.rest_day_recovery)
		elif _grows_on(clock, _soil_day - 1):
			for cell in _tiredness.keys():
				_recover(cell, soil.winter_recovery)


func _grows_on(clock: GameClock, day: int) -> bool:
	return clock.seasons.growth_multiplier_at((day - 1) * clock.seasons.hours_per_day) > 0.0


## Every tired tile as [x, y, crop_id, steps]. JSON-safe.
func export_soil() -> Array:
	var result: Array = []
	for cell in _tiredness:
		result.append([cell.x, cell.y, String(tired_crop(cell)), _tiredness[cell]])
	return result


## Restores export_soil output. Call before import_entries, so the views draw it.
func import_soil(entries: Array) -> void:
	for entry in entries:
		if entry is Array and entry.size() >= 4:
			_set_soil(Vector2i(int(entry[0]), int(entry[1])), StringName(str(entry[2])),
					clampi(int(entry[3]), 0, soil.max_tiredness))


# --- placing (used by PlaceFieldCommand / RemoveFieldCommand and the field tool) -------------

## True if this tile could become a field of the building: open grass or stump, no building,
## road or entrance, not already a field, within the building's max_field_distance.
func can_add_cell(building: PlacedBuilding, cell: Vector2i) -> bool:
	var state := _state()
	if state == null or building == null or not state.is_on_map(cell):
		return false
	var tile := state.map.get_tile(cell.x, cell.y)
	if tile != MapData.Tile.GRASS and tile != MapData.Tile.STUMP:
		return false
	if state.building_at(cell) != null or state.road_at(cell) != null:
		return false
	if state.is_entrance_tile(cell) or _owners.has(cell):
		return false
	return _is_cell_in_reach(building, cell)


## The tiles of `rect` that can_add_cell accepts (unsuitable tiles are skipped).
func cells_to_add(building: PlacedBuilding, rect: Rect2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if can_add_cell(building, Vector2i(x, y)):
				result.append(Vector2i(x, y))
	return result


## True if every tile middle of `rect` is within the building's max_field_distance.
func is_rect_in_reach(building: PlacedBuilding, rect: Rect2i) -> bool:
	if building == null or rect.size.x <= 0 or rect.size.y <= 0:
		return false
	for x in [rect.position.x, rect.end.x - 1]:
		for y in [rect.position.y, rect.end.y - 1]:
			if not _is_cell_in_reach(building, Vector2i(x, y)):
				return false
	return true


func _is_cell_in_reach(building: PlacedBuilding, cell: Vector2i) -> bool:
	var middle := Vector2(cell) + Vector2(0.5, 0.5)
	return building.footprint_centre().distance_to(middle) <= building.type.max_field_distance


## Makes the tiles fields of the building (tile -> FIELD, state UNPLOWED). Emits field_changed.
func add_cells(building: PlacedBuilding, cells: Array[Vector2i]) -> void:
	var state := _state()
	if state == null or cells.is_empty():
		return
	for cell in cells:
		_owners[cell] = building
		state.nature.fallow.erase(cell)
		_set_unplowed(cell)
		if state.map.get_tile(cell.x, cell.y) == MapData.Tile.STUMP:
			_stumps[cell] = true
		state.set_tile(cell, MapData.Tile.FIELD)
		crop_changed.emit(cell)
	field_changed.emit(building)


## Turns the tiles back into grass, drops their crops and claims. Emits field_changed.
func remove_cells(cells: Array[Vector2i]) -> void:
	var state := _state()
	var touched: Array[PlacedBuilding] = []
	for cell in cells:
		if not _owners.has(cell):
			continue
		var farm: PlacedBuilding = _owners[cell]
		if not touched.has(farm):
			touched.append(farm)
		_owners.erase(cell)
		_set_unplowed(cell)
		_states.erase(cell)
		_claims.erase(cell)
		if state != null:
			state.set_tile(cell, MapData.Tile.STUMP if _stumps.has(cell) else MapData.Tile.GRASS)
		_stumps.erase(cell)
		if state != null and state.clock != null:
			state.nature.fallow[cell] = state.clock.day()
		crop_changed.emit(cell)
	for farm in touched:
		field_changed.emit(farm)


func _set_unplowed(cell: Vector2i) -> void:
	_states[cell] = CropState.UNPLOWED
	_crops.erase(cell)
	_growth.erase(cell)
	_ages.erase(cell)


## Fields drawn over stumps that no plow has dug out yet, as [x, y]. JSON-safe.
func export_stumps() -> Array:
	return _stumps.keys().map(func(cell: Vector2i) -> Array: return [cell.x, cell.y])


## Call after import_entries.
func import_stumps(entries: Array) -> void:
	for entry in entries:
		if entry is Array and entry.size() >= 2:
			var cell := Vector2i(int(entry[0]), int(entry[1]))
			if _owners.has(cell):
				_stumps[cell] = true


# --- farming (used by the farm tasks) ------------------------------------

## UNPLOWED -> PLOWED (spreading manure on a tired tile, if the village has any). Returns false if the tile is not an unplowed field.
func plow(cell: Vector2i) -> bool:
	if not _owners.has(cell) or crop_state(cell) != CropState.UNPLOWED:
		return false
	_states[cell] = CropState.PLOWED
	_stumps.erase(cell)   # plowing digs it out
	_spread_manure(cell)
	crop_changed.emit(cell)
	return true


## PLOWED -> GROWING with this crop. Returns false if the tile is not plowed.
func plant(cell: Vector2i, crop: CropDef) -> bool:
	if crop == null or not _owners.has(cell) or crop_state(cell) != CropState.PLOWED:
		return false
	_states[cell] = CropState.GROWING
	_crops[cell] = crop
	_last_crop[cell] = crop.id
	_growth[cell] = 0.0
	crop_changed.emit(cell)
	return true


## The id of the crop last sown here (&"" if never).
func last_crop(cell: Vector2i) -> StringName:
	return _last_crop.get(cell, &"")


## RIPE -> UNPLOWED (a tree that still has years left: GROWING). Returns the units harvested (yield_for), 0 if not ripe.
func harvest(cell: Vector2i) -> int:
	if not _owners.has(cell) or crop_state(cell) != CropState.RIPE:
		return 0
	var crop := _crops[cell]
	var farmer: Worker = _claims.get(cell)
	var amount := yield_for(cell, crop)
	if crop.is_tree() and not crop.is_worn_out(tree_age(cell)):
		_states[cell] = CropState.GROWING
	else:
		if not crop.is_tree():
			_wear_soil(cell, crop)
		_set_unplowed(cell)
	crop_changed.emit(cell)
	crop_harvested.emit(cell, crop, farmer)
	return amount


## One manure from the village's stores takes steps of tiredness off a tired tile.
func _spread_manure(cell: Vector2i) -> void:
	var state := _state()
	if state == null or soil.manure == null or not is_tired(cell):
		return
	var cost: Dictionary[ResourceDef, int] = {soil.manure: 1}
	if not state.stockpile.spend(cost):
		return
	_recover(cell, soil.manure_recovery)


## A flood takes what is sown within `reach` of water (fruit trees stand it). Returns how many tiles.
func flood(reach: int) -> int:
	var state := _state()
	var lost := 0
	for cell: Vector2i in _crops.keys():
		if not _crops[cell].is_tree() and WeatherService.is_near_water(state.map, cell, reach):
			_set_unplowed(cell)
			crop_changed.emit(cell)
			lost += 1
	return lost


# --- blight ----------------------------------------------------------------

## The number of sick tiles.
func blighted_count() -> int:
	return _blighted().size()


## Makes a growing or ripe crop sick. False if there is no such crop (trees never are).
func infect(cell: Vector2i) -> bool:
	var crop := crop_of(cell)
	if crop == null or crop.is_tree() or not crop_state(cell) in [CropState.GROWING, CropState.RIPE]:
		return false
	_states[cell] = CropState.BLIGHTED
	crop_changed.emit(cell)
	return true


## BLIGHTED -> UNPLOWED.
func cut_blight(cell: Vector2i) -> void:
	if crop_state(cell) != CropState.BLIGHTED:
		return
	_set_unplowed(cell)
	crop_changed.emit(cell)


func _blighted() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for cell in _crops:
		if crop_state(cell) == CropState.BLIGHTED:
			result.append(cell)
	return result


## When a new day starts, sick tiles spread and are lost; with none, a new outbreak may start.
func _tick_blight(clock: GameClock) -> void:
	var today := clock.day()
	if _blight_day < 0 or today == _blight_day:
		_blight_day = today
		return
	_blight_day = today
	var sick := _blighted()
	for cell in sick:
		var crop := _crops[cell]
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + step
			var other := crop_of(next)
			if other != null and other.id == crop.id and rng.randf() < blight.spread_chance:
				infect(next)
		cut_blight(cell)
	if sick.is_empty():
		_start_blight(clock)


func _start_blight(clock: GameClock) -> void:
	if clock.growth_multiplier() <= 0.0 or clock.seasons.year_at(clock.total_hours) < blight.first_year:
		return
	var planted: Array[Vector2i] = []
	for cell in _crops:
		if not _crops[cell].is_tree() and crop_state(cell) in [CropState.GROWING, CropState.RIPE]:
			planted.append(cell)
	if planted.size() < blight.min_planted_tiles or rng.randf() >= blight.chance_per_day:
		return
	var cell := planted[rng.randi() % planted.size()]
	var crop := _crops[cell]
	infect(cell)
	_state().messages.add(&"blight", "Blight in the %s! Farmers must cut it out before it spreads."
			% crop.display_name.to_lower(), null, owner_of(cell))


## Game time passes: crops grow (x season growth multiplier), ripen, or die in their dies_in season.
func tick(game_delta: float) -> void:
	var state := _state()
	if state == null:
		return
	_rest_soil(state.clock)
	_tick_blight(state.clock)
	var season := state.clock.season()
	var multiplier := state.clock.growth_multiplier()
	var bees: Array[PlacedBuilding] = []
	if not _crops.is_empty():
		bees = Pollination.helpers(state)
	var new_season := &""
	if season != null and season.id != _season_id:
		if _season_id != &"":
			new_season = season.id
		_season_id = season.id
	if new_season != &"" and drought.is_dry_now():
		state.messages.add(&"drought", "A dry summer. Fields away from water grow slowly: dig ditches from the river.")
	for cell in _crops.keys():
		var crop: CropDef = _crops[cell]
		if crop.is_tree():
			_tick_tree(cell, crop, season, new_season)
		elif crop.dies_in_season(season):
			_set_unplowed(cell)
			crop_changed.emit(cell)
		elif crop_state(cell) == CropState.GROWING:
			_grow(cell, crop, game_delta, multiplier * Pollination.factor_from(bees, cell) * drought.growth_factor(cell), state.clock.def.seconds_per_game_hour)


## A tree ages when its fruit season starts, and loses the fruit nobody picked when it ends.
func _tick_tree(cell: Vector2i, crop: CropDef, season: SeasonDef, new_season: StringName) -> void:
	if new_season == crop.fruit_season.id:
		_ages[cell] = tree_age(cell) + 1
		_growth[cell] = _tree_growth(crop, tree_age(cell))
		if crop.bears_at(tree_age(cell)):
			_states[cell] = CropState.RIPE
		crop_changed.emit(cell)
	elif crop_state(cell) == CropState.RIPE and season != null and season.id != crop.fruit_season.id:
		if crop.is_worn_out(tree_age(cell)):
			_set_unplowed(cell)
		else:
			_states[cell] = CropState.GROWING
		crop_changed.emit(cell)


## How big the tree is drawn: it is full size in the first season it bears fruit.
func _tree_growth(crop: CropDef, age: int) -> float:
	return minf(1.0, float(age) / (crop.barren_seasons + 1))


func _grow(cell: Vector2i, crop: CropDef, game_delta: float, multiplier: float, seconds_per_hour: float) -> void:
	var before: float = _growth.get(cell, 0.0)
	var after := minf(1.0, before + game_delta / (crop.grow_game_hours * seconds_per_hour) * multiplier)
	if after == before:
		return
	_growth[cell] = after
	if after >= 1.0:
		_states[cell] = CropState.RIPE
		crop_changed.emit(cell)
	elif int(after / GROWTH_VIEW_STEP) != int(before / GROWTH_VIEW_STEP):
		crop_changed.emit(cell)


# --- claims (one farmer per tile) -----------------------------------------

func reserve(cell: Vector2i, worker: Worker) -> void:
	_claims[cell] = worker


func release(cell: Vector2i) -> void:
	_claims.erase(cell)


func reserved_by(cell: Vector2i) -> Worker:
	return _claims.get(cell)


## Drops claims whose worker no longer works at the field's farmhouse.
func release_stale() -> void:
	var state := _state()
	if state == null:
		return
	for cell in _claims.keys():
		var worker: Worker = _claims[cell]
		if worker == null or state.workplace_of(worker) != _owners.get(cell):
			_claims.erase(cell)


## The cheapest-to-walk free (unclaimed) tile of the building's fields in `wanted` state:
## {"cell": Vector2i, "path": Array[Vector2i]} (the path ends ON the tile), or {} if none.
## `accepts`, if given, is a Callable(Vector2i) -> bool that can turn tiles down.
func find_nearest(building: PlacedBuilding, from: Vector2i, wanted: CropState,
		service: PathfindingService, accepts := Callable()) -> Dictionary:
	var best: Dictionary = {}
	var best_cost := INF
	for cell in cells_of(building):
		if crop_state(cell) != wanted or _claims.has(cell):
			continue
		if accepts.is_valid() and not accepts.call(cell):
			continue
		var path := service.find_path(from, cell)
		if path.is_empty():
			continue
		var cost := service.path_cost(path)
		if cost < best_cost:
			best_cost = cost
			best = {"cell": cell, "path": path}
	return best


# --- saving ---------------------------------------------------------------

## The age of every tree as [x, y, age]. JSON-safe.
func export_ages() -> Array:
	var result: Array = []
	for cell: Vector2i in _ages:
		result.append([cell.x, cell.y, _ages[cell]])
	return result


## Restores export_ages output (after import_entries: only tiles with a tree take an age).
func import_ages(entries: Array) -> void:
	for entry in entries:
		var cell := Vector2i(int(entry[0]), int(entry[1]))
		var crop := crop_of(cell)
		if crop != null and crop.is_tree():
			_ages[cell] = maxi(int(entry[2]), 0)
			crop_changed.emit(cell)

## Every field tile as [x, y, building_index, state_int, crop_id_string_or_empty, growth]
## (building_index = index in `buildings`, i.e. GameState.buildings order). JSON-safe.
func export_entries(buildings: Array[PlacedBuilding]) -> Array:
	var result: Array = []
	for cell in _owners:
		var index := buildings.find(_owners[cell])
		if index < 0:
			continue
		var crop: CropDef = _crops.get(cell)
		result.append([cell.x, cell.y, index, _states.get(cell, 0), String(crop.id) if crop != null else "", growth(cell),
				String(last_crop(cell))])
	return result


## Restores export_entries output. `find_crop` is a Callable(StringName) -> CropDef.
## Sets the FIELD tile where needed. Entries with a bad building index are skipped.
func import_entries(entries: Array, buildings: Array[PlacedBuilding], find_crop: Callable) -> void:
	var state := _state()
	if state == null:
		return
	_season_id = &""   # the loaded season is not a new one
	for entry in entries:
		if not (entry is Array) or entry.size() < 6:
			continue
		var index := int(entry[2])
		if index < 0 or index >= buildings.size():
			continue
		var cell := Vector2i(int(entry[0]), int(entry[1]))
		_owners[cell] = buildings[index]
		_restore_crop(cell, int(entry[3]), String(entry[4]), float(entry[5]), find_crop)
		if entry.size() > 6 and String(entry[6]) != "":
			_last_crop[cell] = StringName(String(entry[6]))
		state.set_tile(cell, MapData.Tile.FIELD)
		crop_changed.emit(cell)


func _restore_crop(cell: Vector2i, state_int: int, crop_id: String, grown: float, find_crop: Callable) -> void:
	_set_unplowed(cell)
	var crop: CropDef = null
	if crop_id != "":
		crop = find_crop.call(StringName(crop_id)) as CropDef
	var wanted := clampi(state_int, CropState.UNPLOWED, CropState.BLIGHTED)
	if crop == null and wanted >= CropState.GROWING:
		wanted = CropState.PLOWED   # the crop is unknown now: keep the soil plowed
	_states[cell] = wanted
	if crop != null and wanted >= CropState.GROWING:
		_crops[cell] = crop
		_growth[cell] = clampf(grown, 0.0, 1.0)


# --- events ---------------------------------------------------------------

## A moved farm keeps the fields it can still reach; the others are removed, crops and all.
func _on_building_moved(building: PlacedBuilding, _old_cells: Array[Vector2i]) -> void:
	var too_far := cells_of(building).filter(
			func(cell: Vector2i) -> bool: return not _is_cell_in_reach(building, cell))
	if not too_far.is_empty():
		remove_cells(too_far)


func _on_building_removed(building: PlacedBuilding) -> void:
	var cells := cells_of(building)
	if not cells.is_empty():
		remove_cells(cells)
