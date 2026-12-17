class_name WorkersView
extends Node3D
## Creates a visible WorkerAgent for every worker in the WorkerSystem.

var agents: Array[WorkerAgent] = []


func setup(system: WorkerSystem, service: PathfindingService, map_view: MapView) -> void:
	var add_agent := func(worker: Worker) -> void:
		var agent := WorkerAgent.new()
		agent.name = "Worker%d" % (agents.size() + 1)
		add_child(agent)
		agent.setup(worker, system, service, map_view)
		agents.append(agent)
	system.worker_spawned.connect(add_agent)
	for worker in system.workers:
		add_agent.call(worker)
