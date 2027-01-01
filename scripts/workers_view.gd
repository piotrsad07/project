class_name WorkersView
extends Node3D
## Creates a visible WorkerAgent for every worker in the WorkerSystem, and keeps their
## soft bodies apart: workers closer than twice their body radius have their models gently
## pushed away from each other (see SoftSeparation). Only the models move; the workers' real
## positions, tiles and routes stay exactly as the rules planned them.

## How quickly a model slides toward its pushed-apart spot, in 1/seconds.
const SEPARATION_EASE := 10.0

var agents: Array[WorkerAgent] = []
## The "Show all names" setting (Main sets it).
var show_all_names := false
## Gives the screen areas the HUD covers along the top, as Array[Rect2] (Main sets it).
var hud_cover := Callable()
var _hovered: Worker
var _selected: Worker
var _service: PathfindingService
var _map_view: MapView


func setup(system: WorkerSystem, service: PathfindingService, map_view: MapView) -> void:
	_service = service
	_map_view = map_view
	var raider := RaiderView.new()
	raider.name = "Raider"
	add_child(raider)
	raider.setup(system.combat, map_view)
	var camp := CampView.new()
	camp.name = "Camp"
	add_child(camp)
	camp.setup(system.camps, map_view)
	var marks := BattleMarksView.new()
	marks.name = "BattleMarks"
	add_child(marks)
	marks.setup(system.raid_story.game(), system.raid_story.def.mark_days, map_view)
	var add_agent := func(worker: Worker) -> void:
		var agent := WorkerAgent.new()
		agent.name = "Worker%d" % (agents.size() + 1)
		add_child(agent)
		agent.setup(worker, system, service, map_view)
		agents.append(agent)
		agent.set_overhead(false, show_all_names)
	system.worker_spawned.connect(add_agent)
	system.worker_removed.connect(func(gone: Worker) -> void:
		for agent in agents.filter(func(a: WorkerAgent) -> bool: return a.worker == gone):
			agents.erase(agent)
			agent.queue_free())
	for worker in system.workers:
		add_agent.call(worker)


func _process(delta: float) -> void:
	separate(delta)
	if hud_cover.is_valid():
		var rects: Array[Rect2] = hud_cover.call()
		for agent in agents:
			agent.hud_rects = rects


## Labels the settler under the mouse and the selected one (null = none).
func set_focus(hovered: Worker, selected: Worker) -> void:
	_hovered = hovered
	_selected = selected
	_apply_overheads()


func set_show_all_names(on: bool) -> void:
	show_all_names = on
	_apply_overheads()


func _apply_overheads() -> void:
	for agent in agents:
		agent.set_overhead(agent.worker == _hovered or agent.worker == _selected, show_all_names)


## Moves every model a little toward its pushed-apart spot (call once per frame).
## Workers hidden inside a building take no part.
func separate(delta: float) -> void:
	var shown: Array[WorkerAgent] = agents.filter(func(agent: WorkerAgent) -> bool: return agent.visible)
	if shown.is_empty():
		return
	var centres: Array[Vector3] = []
	for agent in shown:
		centres.append(agent.position)
	var targets := SoftSeparation.target_offsets(centres, shown[0].body_radius(), _is_open)
	var weight := 1.0 - exp(-SEPARATION_EASE * delta)
	for i in shown.size():
		var eased := shown[i].body_offset.lerp(targets[i], weight)
		if not _is_open(shown[i].position + eased):
			eased = Vector3.ZERO   # never draw a worker over a building, stone or water
		shown[i].set_body_offset(eased)


func _is_open(world_position: Vector3) -> bool:
	return _service.is_walkable(_map_view.world_to_grid(world_position))
