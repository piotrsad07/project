class_name ToggleDummyRaiderCommand
extends Command
## Debug: puts the test raiders down around a tile, or takes every enemy away.

var _system: WorkerSystem
var cell: Vector2i


func _init(system: WorkerSystem, at: Vector2i) -> void:
	_system = system
	cell = at


func is_valid(state: GameState) -> bool:
	return _system.combat.is_fighting() or state.map.rect().has_point(cell)


func apply(_state: GameState) -> void:
	if _system.combat.is_fighting():
		_system.combat.clear_enemies()
	else:
		_system.combat.start_battle(_system.combat.def.test_raiders, cell)
