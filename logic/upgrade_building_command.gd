class_name UpgradeBuildingCommand
extends Command
## "Upgrade the building on this tile to its next tier." Only valid if it has one, no upgrade is
## running and the player has the materials. Like placing, nothing is paid at once: an upgrade
## site reserves the materials until workers carry them over.

var cell: Vector2i
## The upgrade site this command created, filled in by apply().
var site: PlacedBuilding = null


func _init(target_cell: Vector2i) -> void:
	cell = target_cell


func is_valid(state: GameState) -> bool:
	var building := state.building_at(cell)
	return state.can_upgrade(building) and state.can_afford(building.type.upgrade_to)


func apply(state: GameState) -> void:
	site = state.add_upgrade_site(state.building_at(cell))
