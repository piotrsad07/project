class_name AttackCommand
extends Command
## "Go after that one." Grown settlers leave what they are doing and attack the enemy.

var _system: WorkerSystem
var workers: Array[Worker]
var enemy_id: int
## How many set off (after apply).
var sent: int = 0


func _init(system: WorkerSystem, attackers: Array[Worker], enemy: int) -> void:
	_system = system
	workers = attackers
	enemy_id = enemy


func is_valid(_state: GameState) -> bool:
	return _system.combat.is_fighting() and _system.combat.battle.by_id(enemy_id) != null \
			and workers.any(func(worker: Worker) -> bool: return worker.can_march())


func apply(_state: GameState) -> void:
	sent = _system.combat.order_attack(workers, enemy_id)
