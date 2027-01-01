class_name ToggleDummyRaiderCommand
extends Command
## Debug: arms a few settlers and puts the test raiders down around a tile, or takes every
## enemy away. The handed-out weapons are free and stay.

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
		_arm()
		_system.combat.start_battle(_system.combat.def.test_raiders, cell)


func _arm() -> void:
	var left := _system.combat.def.test_armed
	for worker in _system.workers:
		if left > 0 and not worker.is_child() and worker.weapon == null and not worker.carries_banner:
			worker.weapon = _system.combat.def.test_weapon
			worker.state_changed.emit()
			left -= 1
