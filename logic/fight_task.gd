class_name FightTask
extends WorkerTask
## A settler in a fight. The Battle does the walking and hitting; this only keeps every other
## kind of work away until CombatSystem ends it.


func _init(path_service: PathfindingService) -> void:
	service = path_service


func start() -> bool:
	worker.route = []
	worker.route_changed.emit()
	worker.enter_state(Worker.State.FIGHTING)
	return true


func label() -> String:
	return "Fighting"
