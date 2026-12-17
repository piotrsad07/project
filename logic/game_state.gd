class_name GameState
extends RefCounted
## Everything the game rules know about the current game.
## Change it only by passing commands to execute().

## Sent after a building has been added, so visuals can draw it.
signal building_placed(building: PlacedBuilding)
## Sent after a road tile has been added.
signal road_placed(cell: Vector2i, road: RoadDef)
## Sent after a building has been removed (demolished), so visuals and workers can react.
signal building_removed(building: PlacedBuilding)

var map: MapData
var stock: ResourceStock = ResourceStock.new()
## The rules of this game (refund ratio and so on). Main gives it the chosen set.
var rules: GameRulesDef = GameRulesDef.new()
var buildings: Array[PlacedBuilding] = []
## Which building stands on each taken tile.
var _occupied: Dictionary[Vector2i, PlacedBuilding] = {}
## Which road lies on each road tile. Roads sit on top of the terrain (always grass).
var _roads: Dictionary[Vector2i, RoadDef] = {}
## Optional question "is a unit standing on this tile?" (Callable taking a Vector2i, returning bool).
## The worker system sets it, so buildings can't be placed on top of workers.
var unit_tile_check: Callable = Callable()


func _init(game_map: MapData, starting_resources: Dictionary[ResourceDef, int] = {}) -> void:
	map = game_map
	stock.add(starting_resources)


## Checks a command and applies it if allowed. Returns true if it was applied.
func execute(command: Command) -> bool:
	if not command.is_valid(self):
		return false
	command.apply(self)
	return true


## True if the rotation is allowed and every tile under the rotated
## building is on the map, grass, free, and has no unit standing on it.
func can_place(type: BuildingDef, grid_position: Vector2i, rotation_degrees: int = 0) -> bool:
	if not Footprint.is_valid_rotation(rotation_degrees):
		return false
	for cell in Footprint.cells(type.footprint, grid_position, rotation_degrees):
		if not is_tile_buildable(cell) or _has_unit_on(cell):
			return false
	return true


## True if the tile is on the map, grass, and has no building or road on it.
func is_tile_buildable(cell: Vector2i) -> bool:
	if not is_on_map(cell):
		return false
	if map.get_tile(cell.x, cell.y) != MapData.Tile.GRASS:
		return false
	return not _occupied.has(cell) and not _roads.has(cell)


func is_on_map(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < map.width and cell.y < map.height


## The building on a tile, or null.
func building_at(cell: Vector2i) -> PlacedBuilding:
	return _occupied.get(cell)


## The road on a tile, or null.
func road_at(cell: Vector2i) -> RoadDef:
	return _roads.get(cell)


## True if a road can go on this tile: same rules as a building (grass, free).
func can_place_road(cell: Vector2i) -> bool:
	return is_tile_buildable(cell)


## Adds a road tile without checking. Use execute(PlaceRoadCommand) instead.
func add_road(road: RoadDef, cell: Vector2i) -> void:
	_roads[cell] = road
	road_placed.emit(cell, road)


## True if the player has enough resources for this building.
func can_afford(type: BuildingDef) -> bool:
	return stock.can_afford(type.cost)


## Adds a building without checking. Use execute(PlaceBuildingCommand) instead.
func add_building(type: BuildingDef, grid_position: Vector2i, rotation_degrees: int = 0) -> PlacedBuilding:
	var building := PlacedBuilding.new(type, grid_position, rotation_degrees)
	buildings.append(building)
	for cell in building.cells():
		_occupied[cell] = building
	building_placed.emit(building)
	return building


## True if some unit stands on this tile (see unit_tile_check).
func _has_unit_on(cell: Vector2i) -> bool:
	return unit_tile_check.is_valid() and unit_tile_check.call(cell)


## Removes a building and frees its tiles, without checks or refunds. Use
## execute(DemolishBuildingCommand) instead.
func remove_building(building: PlacedBuilding) -> void:
	buildings.erase(building)
	for cell in building.cells():
		if _occupied.get(cell) == building:
			_occupied.erase(cell)
	building_removed.emit(building)
