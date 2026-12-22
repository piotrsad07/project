class_name SetStorehouseGoodsCommand
extends Command
## "Accept (or stop accepting) these goods in the storehouse on this tile." A switched-off good
## is not brought there any more; what is inside stays usable and haulers move it to another
## storehouse that accepts it, if one has room.

var cell: Vector2i
var resources: Array[ResourceDef]
var accept: bool


func _init(target_cell: Vector2i, goods: Array[ResourceDef], should_accept: bool) -> void:
	cell = target_cell
	resources = goods
	accept = should_accept


func is_valid(state: GameState) -> bool:
	var building := state.building_at(cell)
	return building != null and building.is_warehouse() and not _changes(building).is_empty()


func apply(state: GameState) -> void:
	var building := state.building_at(cell)
	var changes := _changes(building)
	for resource in changes:
		building.storage.set_accepted(resource, accept)
	state.storage_filter_changed.emit(building, changes, accept)


## The goods this storehouse can hold that are not already set this way.
func _changes(building: PlacedBuilding) -> Array[ResourceDef]:
	var result: Array[ResourceDef] = []
	for resource in resources:
		if building.storage.can_hold(resource) and building.storage.accepts(resource) != accept:
			result.append(resource)
	return result
