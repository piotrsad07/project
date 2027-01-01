class_name GroupControls
extends Node
## Everything about selecting several settlers: the box, the group and its panel, the gold
## rings, the walking routes (of the group or of the one selected settler), and "Put to work
## at..." (the next click on a workplace fills it from the group).

## Sent with a line for the message label.
signal message(text: String)

## The selected settlers. Battle orders can use it later.
var group := WorkerGroup.new()

var _state: GameState
var _system: WorkerSystem
var _map_view: MapView
var _camera_rig: CameraController
var _worker_selector: WorkerSelector
var _building_selector: BuildingSelector
var _box := BoxSelector.new()
var _routes := RouteView.new()
var _panel := GroupPanel.new()
var _rings: Array[HoverHighlight] = []
var _picking := false
var _busy_check: Callable


## `busy_check` is true while any mouse tool (including picking a workplace) is running.
func setup(state: GameState, system: WorkerSystem, map_view: MapView, camera_rig: CameraController,
		worker_selector: WorkerSelector, building_selector: BuildingSelector, busy_check: Callable) -> void:
	_state = state
	_system = system
	_map_view = map_view
	_camera_rig = camera_rig
	_worker_selector = worker_selector
	_building_selector = building_selector
	_busy_check = busy_check
	_routes.name = "RouteView"
	add_child(_routes)
	_routes.setup(map_view)
	_box.name = "BoxSelector"
	add_child(_box)
	_box.setup(system, map_view, busy_check)
	_box.drag_started.connect(_drop_selection)
	_box.boxed.connect(select_workers)
	_box.clicked.connect(group.clear)
	group.changed.connect(_on_group_changed)
	system.worker_removed.connect(group.remove)
	state.worker_assignment_changed.connect(func(_w: Worker, _b: PlacedBuilding) -> void: _fill_panel.call_deferred())
	worker_selector.selection_changed.connect(_on_worker_selected)
	building_selector.selection_changed.connect(func(building: PlacedBuilding) -> void:
		if building != null:
			group.clear())


## Puts the panel on the HUD, at the same place in the draw order as `below`.
func add_panel(ui: Node, below: Node) -> void:
	ui.add_child(_panel)
	ui.move_child(_panel, below.get_index() + 1)
	_panel.settler_clicked.connect(func(worker: Worker) -> void: _worker_selector.select(worker))
	_panel.work_pressed.connect(toggle_picking)
	_panel.close_requested.connect(clear)
	_panel.release_pressed.connect(func() -> void: release(group.members()))
	_panel.stance_pressed.connect(func() -> void: change_orders(true, false))
	_panel.formation_pressed.connect(func() -> void: change_orders(false, true))


func panel() -> GroupPanel:
	return _panel


func box() -> BoxSelector:
	return _box


func routes() -> RouteView:
	return _routes


## How many gold rings the group shows. Used by tests.
func ring_count() -> int:
	return _rings.filter(func(ring: HoverHighlight) -> bool: return ring.shown_worker() != null).size()


## What a box does: nobody deselects, one opens the settler panel, more make a group.
func select_workers(workers: Array[Worker]) -> void:
	_drop_selection()
	if workers.size() == 1:
		_worker_selector.select(workers[0])
	elif workers.size() > 1:
		group.set_members(workers)


## The group, or else the one selected settler.
func chosen() -> Array[Worker]:
	var result := group.members()
	if result.is_empty() and _worker_selector.selected() != null:
		result.append(_worker_selector.selected())
	return result


## Sends the chosen settlers at an enemy.
func attack(enemy: Combatant) -> void:
	var command := AttackCommand.new(_system, chosen(), enemy.id)
	if not _state.execute(command) or command.sent == 0:
		message.emit("Nobody here can fight")
		return
	_refresh()


## Switches the group between holding and charging, or to the next formation.
func change_orders(next_stance: bool, next_formation: bool) -> void:
	var members := group.members().filter(func(worker: Worker) -> bool: return worker.can_march())
	if members.is_empty():
		return
	var formations := _system.combat.def.formations
	var at := formations.find(_system.combat.def.formation(members[0].formation))
	var formation: FormationDef = formations[(at + int(next_formation)) % formations.size()]
	var typed: Array[Worker] = []
	typed.assign(members)
	_state.execute(SetBattleOrderCommand.new(_system, typed, members[0].charge != next_stance, formation.id))
	_refresh()


## Orders the chosen settlers to walk to this tile.
func march_to(cell: Vector2i) -> void:
	var command := MarchCommand.new(_system, chosen(), cell)
	if not _state.execute(command) or command.sent == 0:
		message.emit("Nobody can march there")
		return
	var staying := command.workers.size() - command.sent
	if staying > 0:
		message.emit("%d stay behind (children, elders or no way there)" % staying)
	_refresh()


## Sends posted settlers back to their normal life.
func release(workers: Array[Worker]) -> void:
	if _state.execute(ReleasePostCommand.new(workers)):
		_refresh()


func save_squad(slot: int) -> void:
	var members := chosen()
	if members.is_empty():
		message.emit("Select settlers first, then %s saves them" % KeyBindings.label("group_save_%d" % slot))
		return
	_state.squads.store(slot, members.map(func(worker: Worker) -> int: return worker.settler_id))
	message.emit("Group %d saved (%d)" % [slot, members.size()])


func select_squad(slot: int) -> void:
	var members: Array[Worker] = []
	for id: int in _state.squads.ids(slot):
		var worker := _system.worker_by_id(id)
		if worker != null:
			members.append(worker)
	if members.is_empty():
		message.emit("No group %d yet (%s saves one)" % [slot, KeyBindings.label("group_save_%d" % slot)])
		return
	select_workers(members)


## True while waiting for a click on a workplace.
func is_picking() -> bool:
	return _picking


func toggle_picking() -> void:
	_set_picking(not _picking and not group.is_empty())
	if _picking:
		message.emit("Click a workplace. Right-click or Esc to cancel")


## Drops the group and stops picking.
func clear() -> void:
	_set_picking(false)
	group.clear()


## Fills the building on this tile from the group. False if there is no building there.
func put_to_work_at(cell: Vector2i) -> bool:
	var building := _state.building_at(cell)
	if building == null or building.type.is_pile:
		return false
	var members := group.members()
	release(members)
	var added := GroupWork.put_to_work(_state, members, building)
	message.emit(GroupWork.summary(_state, members, building, added))
	_set_picking(false)
	return true


func _unhandled_input(event: InputEvent) -> void:
	if _squad_key(event):
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_order") and not _busy_check.call() and not chosen().is_empty():
		var spot: Variant = _camera_rig.ground_point_at(get_viewport().get_mouse_position())
		if spot != null:
			var cell := _map_view.world_to_grid(spot as Vector3)
			var enemy := _system.combat.enemy_at(cell)
			if enemy != null:
				attack(enemy)
			else:
				march_to(cell)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("select_cancel") and not group.is_empty():
		if _picking:
			_set_picking(false)
		else:
			group.clear()
		get_viewport().set_input_as_handled()
	elif _picking and event.is_action_pressed("select_building"):
		var hit: Variant = _camera_rig.ground_point_at(get_viewport().get_mouse_position())
		if hit == null or not put_to_work_at(_map_view.world_to_grid(hit as Vector3)):
			message.emit("That is not a workplace")
		get_viewport().set_input_as_handled()


func _squad_key(event: InputEvent) -> bool:
	if not _camera_rig.is_processing():
		return false   # a menu or scroll is open
	for slot in range(1, Squads.COUNT + 1):
		if event.is_action_pressed("group_save_%d" % slot, false, true):
			save_squad(slot)
			return true
		if event.is_action_pressed("group_%d" % slot, false, true):
			select_squad(slot)
			return true
	return false


func _refresh() -> void:
	_fill_panel()
	_show_routes()


func _set_picking(on: bool) -> void:
	_picking = on
	_panel.set_picking(on)


func _drop_selection() -> void:
	_worker_selector.deselect()
	_building_selector.deselect()
	clear()


func _on_worker_selected(worker: Worker) -> void:
	if worker != null:
		clear()
	_show_routes()


func _on_group_changed() -> void:
	if group.is_empty():
		_set_picking(false)
	var members := group.members()
	while _rings.size() < members.size():
		var ring := HoverHighlight.new()
		add_child(ring)
		ring.setup(_state, _map_view)
		_rings.append(ring)
	for i in _rings.size():
		_rings[i].show_worker(members[i] if i < members.size() else null)
	_fill_panel()
	_show_routes()


func _fill_panel() -> void:
	_panel.show_members(_state, group.members(), _system.combat.def)


func _show_routes() -> void:
	var shown := group.members()
	if _worker_selector.selected() != null:
		shown.append(_worker_selector.selected())
	_routes.show_workers(shown)
