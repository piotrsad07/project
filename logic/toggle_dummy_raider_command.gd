class_name ToggleDummyRaiderCommand
extends Command
## Test command: puts the dummy raider on this tile, or takes him away if he is already there
## somewhere. See CombatSystem.

var _system: WorkerSystem
var cell: Vector2i


func _init(system: WorkerSystem, target_cell: Vector2i) -> void:
	_system = system
	cell = target_cell


func is_valid(_state: GameState) -> bool:
	return _system.combat.has_raider or _system.is_walkable(cell)


func apply(_state: GameState) -> void:
	if _system.combat.has_raider:
		_system.combat.remove_raider()
	else:
		_system.combat.set_raider(cell)
