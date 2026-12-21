class_name StartFireCommand
extends Command
## "Set this building on fire." Used by the debug key, to try out firefighting.

var fire: FireSystem
var building: PlacedBuilding


func _init(fire_system: FireSystem, target: PlacedBuilding) -> void:
	fire = fire_system
	building = target


func is_valid(_state: GameState) -> bool:
	return fire.def() != null and fire.can_catch_fire(building)


func apply(_state: GameState) -> void:
	fire.ignite(building)
