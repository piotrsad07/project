class_name VisitView
extends Control
## Watching a practice raid on a friend's village: their map in a window of its own, over the
## Esc menu, so your own village stands still and cannot be touched. The layout is built in code.

## Game seconds of fighting per real second.
const SPEED := 1.5
const ZOOM_STEP := 3.0

var visit: VillageVisit
var _camera: Camera3D
var _target := Vector3.ZERO
var _distance := 30.0
var _text: Label
var _skip: Button


## `friend` has already started the raid.
func show_visit(friend: VillageVisit) -> void:
	visit = friend
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	holder.add_child(viewport)
	_build_world(viewport)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	column.position = Vector2(16, 16)
	var panel := PanelContainer.new()
	panel.add_child(column)
	add_child(panel)
	var identity := visit.session.state.identity
	var banner := VillageBanner.new()
	banner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	banner.show_identity(identity)
	column.add_child(banner)
	_text = Label.new()
	_text.text = "Your squad attacks %s (your settlers are in red)." % identity.village_name
	column.add_child(_text)
	_skip = _add_button(column, "Skip to the end", func() -> void: visit.skip())
	_add_button(column, "Back to my village", queue_free)


func result_label() -> Label:
	return _text


func _build_world(viewport: SubViewport) -> void:
	var session := visit.session
	var map_view := MapView.new()
	MapView.pending_map = session.state.map
	MapView.pending_settings = session.settings
	viewport.add_child(map_view)
	var buildings := BuildingsView.new()
	viewport.add_child(buildings)
	buildings.setup(session.state, map_view)
	var workers := WorkersView.new()
	viewport.add_child(workers)
	workers.setup(session.worker_system, session.pathfinding, map_view)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, 30, 0)
	viewport.add_child(light)
	var sky := WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.55, 0.7, 0.85)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.5, 0.5, 0.5)
	viewport.add_child(sky)
	_camera = Camera3D.new()
	viewport.add_child(_camera)
	var door: Vector2i = session.worker_system.raids.raid.loot_tile
	_target = map_view.tile_units_to_world(Worker.tile_centre(door))
	_place_camera()


func _place_camera() -> void:
	_camera.position = _target + Vector3(0.0, 0.8, 0.6) * _distance
	_camera.look_at(_target)


func _process(delta: float) -> void:
	visit.step(delta * SPEED)
	if visit.is_over() and _skip.visible:
		_skip.visible = false
		_text.text = visit.result_text()


## Keys never reach the menu or the game behind; Esc goes back; the wheel zooms.
func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.is_action_pressed("pause_menu"):
			queue_free()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed \
			and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var step := -ZOOM_STEP if event.button_index == MOUSE_BUTTON_WHEEL_UP else ZOOM_STEP
		_distance = clampf(_distance + step, 10.0, 90.0)
		_place_camera()
		get_viewport().set_input_as_handled()


func _add_button(parent: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	parent.add_child(button)
	return button
