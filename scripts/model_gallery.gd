extends Node3D
## Debug scene (open scenes/debug/model_gallery.tscn and press F6): every villager mesh, the four
## presets, one villager to dress with the buttons, and a crowd to test speed.
## Q/E or dragging with the mouse turns everyone.

const VILLAGER := preload("res://scenes/villager_appearance.tscn")
const CLOTHES: Array[String] = ["cloth_chest", "cloth_shoulders", "cloth_legs", "cloth_boots"]
const PRESETS: Dictionary = {
	"Base villager": [],
	"Peasant / woodcutter": ["cloth_chest", "cloth_shoulders", "cloth_legs", "cloth_boots", "weapon_hand_R"],
	"Leather scout": ["leather_chest", "leather_shoulders", "leather_arms", "cloth_legs", "leather_boots",
			"weapon_hand_R"],
	"Iron guard": ["iron_chest", "iron_shoulders", "iron_arms", "iron_legs", "iron_boots", "iron_helmet",
			"weapon_hand_R"],
}
const TURN_SPEED := 2.0
const DRAG_TURN := 0.01
const CROWD := 100

var _turning: Array[VillagerAppearance] = []
var _chosen: VillagerAppearance
var _crowd: Array[VillagerAppearance] = []
var _boxes: Dictionary = {}  # piece -> CheckBox
var _stats: Label
var _triangles: int = 0  # yours; counting reads the meshes back, too slow to do every frame


func _ready() -> void:
	_add_stage()
	_add_parts_row()
	var x := -3.0
	for preset: String in PRESETS:
		var villager := _add_villager(Vector3(x, 0, 0), preset)
		villager.wear_only(Array(PRESETS[preset], TYPE_STRING, &"", null))
		x += 1.4
	_chosen = _add_villager(Vector3(3.2, 0, 1.0), "Yours")
	_add_panel()


func _process(delta: float) -> void:
	var turn := Input.get_axis("camera_turn_left", "camera_turn_right")
	_turn(turn * TURN_SPEED * delta)
	_stats.text = "Yours: %d triangles\nScreen: %d draw calls, %d triangles, %d FPS" % [
			_triangles,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			Engine.get_frames_per_second()]


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and (Input.is_action_pressed("camera_drag") or Input.is_action_pressed("build_place")):
		_turn(motion.relative.x * DRAG_TURN)


func _turn(angle: float) -> void:
	for villager in _turning:
		villager.rotation.y += angle


func _add_stage() -> void:
	var camera := Camera3D.new()
	camera.position = Vector3(0, 3.8, 4.2)
	camera.rotation_degrees = Vector3(-38, 0, 0)
	camera.fov = 55
	add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_color = Color(1.0, 0.9, 0.76)
	add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("3a3e44")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.6, 0.65, 0.75)
	world.environment.ambient_light_energy = 0.6
	add_child(world)


## One villager, showing nothing else, for each single mesh.
func _add_parts_row() -> void:
	var names: Array[String] = []
	var probe := _add_villager(Vector3.ZERO, "")
	for mesh in probe.meshes():
		names.append(String(mesh.name))
	_turning.erase(probe)
	probe.free()
	var per_row := ceili(names.size() / 2.0)
	for i in names.size():
		var villager := _add_villager(Vector3((i % per_row - (per_row - 1) / 2.0) * 0.7, 0,
				-3.4 + 1.5 * int(i / float(per_row))), "")
		villager.animation_player().stop()
		var only: Array[String] = [names[i]]
		villager.show_parts(only)


func _add_villager(at: Vector3, title: String) -> VillagerAppearance:
	var villager: VillagerAppearance = VILLAGER.instantiate()
	villager.position = at
	villager.rotation.y = PI  # face the camera
	add_child(villager)
	_turning.append(villager)
	if title != "":
		var label := Label3D.new()
		label.text = title
		label.position = at + Vector3(0, 1.45, 0)
		label.pixel_size = 0.004
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(label)
	return villager


func _add_panel() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(10, 10)
	layer.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	_stats = Label.new()
	column.add_child(_stats)
	var grid := GridContainer.new()
	grid.columns = 4
	column.add_child(grid)
	for piece: String in VillagerAppearance.manifest()["equipment"]:
		var box := CheckBox.new()
		box.text = piece.replace("_", " ")
		box.focus_mode = Control.FOCUS_NONE
		box.toggled.connect(_on_piece_toggled.bind(piece))
		grid.add_child(box)
		_boxes[piece] = box
	for slot: String in VillagerAppearance.manifest()["variants"]:
		var box := CheckBox.new()
		box.text = "short " + slot
		box.focus_mode = Control.FOCUS_NONE
		box.toggled.connect(_on_variant_toggled.bind(slot))
		grid.add_child(box)
	var crowd := CheckBox.new()
	crowd.text = "%d more, dressed like yours" % CROWD
	crowd.focus_mode = Control.FOCUS_NONE
	crowd.toggled.connect(_on_crowd_toggled)
	column.add_child(crowd)
	_tick_boxes()


func _on_piece_toggled(on: bool, piece: String) -> void:
	if on:
		_chosen.equip(piece)
	else:
		_chosen.unequip(piece)
	for villager in _crowd:
		villager.wear_only(_chosen_gear())
	_tick_boxes()


func _on_variant_toggled(on: bool, slot: String) -> void:
	_chosen.set_variant(slot, slot + "_short" if on else slot)
	_triangles = _chosen.visible_triangles()


func _tick_boxes() -> void:
	_triangles = _chosen.visible_triangles()
	for piece: String in _boxes:
		(_boxes[piece] as CheckBox).set_pressed_no_signal(_chosen.is_worn(piece))


func _chosen_gear() -> Array[String]:
	var gear: Array[String] = []
	for piece: String in _boxes:
		if _chosen.is_worn(piece):
			gear.append(piece)
	return gear


func _on_crowd_toggled(on: bool) -> void:
	if on:
		for i in CROWD:
			var villager := _add_villager(Vector3((i % 20 - 9.5) * 0.55, 0, -5.0 - int(i / 20.0) * 0.8), "")
			villager.wear_only(_chosen_gear())
			_crowd.append(villager)
	else:
		for villager in _crowd:
			_turning.erase(villager)
			villager.queue_free()
		_crowd.clear()
