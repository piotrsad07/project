class_name UpgradeTool
extends Node3D
## Upgrade mode. Click a building, or drag a box: those the goods and research allow are marked
## green, the rest orange. After one question each is an UpgradeBuildingCommand. The nearest to
## where the drag started go first. Right-click or Escape (demolish_cancel) leaves the mode.

signal message(text: String)

const GO_COLOR := Color(0.2, 0.85, 0.3, 0.45)
const LEFT_COLOR := Color(1.0, 0.6, 0.1, 0.45)

## Set by Main. Without it nothing is asked.
var confirm_dialog: ConfirmDialog

var _state: GameState
var _map_view: MapView
var _camera_rig: CameraController
var _active := false
var _box := DemolishBox.new()
var _go_material := _material(GO_COLOR)
var _left_material := _material(LEFT_COLOR)
## The tile where the button went down.
var _from := Vector2.ZERO
var _pressed_building: PlacedBuilding


func setup(state: GameState, map_view: MapView, camera_rig: CameraController) -> void:
	_state = state
	_map_view = map_view
	_camera_rig = camera_rig
	_box.name = "UpgradeBox"
	add_child(_box)
	_box.setup(state, map_view, _go_material)
	_box.materials_for = _materials_for
	_box.clicked.connect(_on_clicked)
	_box.boxed.connect(upgrade_all)


func start() -> void:
	_active = true


func cancel() -> void:
	_active = false
	_box.cancel()
	_box.unmark()


func is_active() -> bool:
	return _active


func is_box_dragging() -> bool:
	return _box.is_dragging()


func _process(_delta: float) -> void:
	if confirm_dialog != null and confirm_dialog.visible:
		_box.cancel()   # a window opened while the button is held and will swallow the release
		_box.unmark()
		return
	if not _active or _box.is_dragging():
		return
	var cell: Variant = _cell_at(get_viewport().get_mouse_position())
	var building := _state.building_at(cell) if cell != null else null
	_box.mark([building] as Array[PlacedBuilding] if building != null else [] as Array[PlacedBuilding])


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	if event.is_action_pressed("demolish_cancel"):
		if _box.is_dragging():
			_box.cancel()
		else:
			cancel()
	elif event.is_action_pressed("demolish_confirm") and event is InputEventMouse:
		var at := (event as InputEventMouse).position
		var cell: Variant = _cell_at(at)
		if cell != null:
			_from = Vector2(cell as Vector2i)
			_pressed_building = _state.building_at(cell)
			_box.press(at)
	else:
		return
	get_viewport().set_input_as_handled()


## Asks, then upgrades as many of these as goods and research allow.
func upgrade_all(caught: Array[PlacedBuilding]) -> void:
	var plan := UpgradeMany.split(_state, caught, _from)
	var go: Array[PlacedBuilding] = plan["go"]
	var left := UpgradeMany.left_out_text(plan)
	if go.is_empty():
		message.emit(left if left != "" else "Nothing here can be upgraded")
		return
	if confirm_dialog == null:
		_upgrade(go)
		return
	var question := "Upgrade %d %s for %s? It can't be cancelled." % [go.size(),
			"building" if go.size() == 1 else "buildings", StockpileService.describe(plan["cost"])]
	if left != "":
		question += "\n" + left
	confirm_dialog.ask(question, _upgrade.bind(go))


## Some may have burned down, or the goods gone, while the question was open.
func _upgrade(buildings: Array[PlacedBuilding]) -> void:
	var count := 0
	for building in buildings:
		if _state.buildings.has(building) \
				and _state.execute(UpgradeBuildingCommand.new(DemolishMany.cell_of(_state, building))):
			count += 1
	message.emit("Upgrading %d %s" % [count, "building" if count == 1 else "buildings"])


func _on_clicked() -> void:
	if _pressed_building != null and _state.buildings.has(_pressed_building):
		upgrade_all([_pressed_building] as Array[PlacedBuilding])


## One per building: green, orange, or null (it has no next tier, so no mark).
func _materials_for(buildings: Array[PlacedBuilding]) -> Array:
	var go: Array[PlacedBuilding] = UpgradeMany.split(_state, buildings, _from)["go"]
	return buildings.map(func(building: PlacedBuilding) -> Material:
		if building.type.upgrade_to == null:
			return null
		return _go_material if go.has(building) else _left_material)


func _cell_at(at: Vector2) -> Variant:
	var hit: Variant = _camera_rig.ground_point_at(at)
	if hit == null:
		return null
	return _map_view.world_to_grid(hit as Vector3)


static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
