class_name GameState
extends RefCounted
## Everything the game rules know about the current game.
## Change it only by passing commands to execute().

## Sent after a building has been added, so visuals can draw it.
signal building_placed(building: PlacedBuilding)

var map: MapData
var stock: ResourceStock = ResourceStock.new()
var buildings: Array[PlacedBuilding] = []
## Which building stands on each taken tile.
var _occupied: Dictionary[Vector2i, PlacedBuilding] = {}


func _init(game_map: MapData, starting_resources: Dictionary[int, int] = {}) -> void:
	map = game_map
	stock.add(starting_resources)


## Checks a command and applies it if allowed. Returns true if it was applied.
func execute(command: Command) -> bool:
	if not command.is_valid(self):
		return false
	command.apply(self)
	return true


## True if the rotation is allowed and every tile under the rotated
## building is on the map, grass, and free.
func can_place(type: BuildingType, grid_position: Vector2i, rotation_degrees: int = 0) -> bool:
	if not Footprint.is_valid_rotation(rotation_degrees):
		return false
	for cell in Footprint.cells(type.footprint, grid_position, rotation_degrees):
		if not is_tile_buildable(cell):
			return false
	return true


func is_tile_buildable(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= map.width or cell.y >= map.height:
		return false
	if map.get_tile(cell.x, cell.y) != MapData.Tile.GRASS:
		return false
	return not _occupied.has(cell)


## True if the player has enough resources for this building.
func can_afford(type: BuildingType) -> bool:
	return stock.can_afford(ResourceStock.cost_of(type))


## Adds a building without checking. Use execute(PlaceBuildingCommand) instead.
func add_building(type: BuildingType, grid_position: Vector2i, rotation_degrees: int = 0) -> PlacedBuilding:
	var building := PlacedBuilding.new(type, grid_position, rotation_degrees)
	buildings.append(building)
	for cell in building.cells():
		_occupied[cell] = building
	building_placed.emit(building)
	return building
