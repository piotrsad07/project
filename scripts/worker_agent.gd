class_name WorkerAgent
extends Node3D
## The visible worker: a capsule drawn where its Worker (in /logic) is, turning toward the way
## it walks. Above it: icons for what it needs (hungry, cold, sleepy), and its name when the
## mouse is over it, it is selected, or "Show all names" is on.
## It moves nothing itself: the Worker walks in the rules (WorkerSystem.move_workers), and this
## node copies its position every frame.

## Sent when the worker has walked its whole route (after its task dealt with the arrival).
signal finished

const LABEL_HEIGHT_FACTOR := 1.3
const BAR_HEIGHT_FACTOR := 0.9
const LOG_COLOR := Color(0.45, 0.28, 0.14)
const NEED_ICONS: Dictionary[OverheadNeeds.Need, Texture2D] = {
	OverheadNeeds.Need.HUNGRY: preload("res://ui/icons/need_hungry.svg"),
	OverheadNeeds.Need.COLD: preload("res://ui/icons/need_cold.svg"),
	OverheadNeeds.Need.SLEEPY: preload("res://ui/icons/need_sleepy.svg"),
	OverheadNeeds.Need.BLEEDING: preload("res://ui/icons/need_bleeding.svg"),
}
const ICON_PIXEL_SIZE := 0.007
## Space between two icons, in icon pixels.
const ICON_GAP := 6.0
## How far above the label's middle the icons sit (world units): without a label, above a
## name, and above a name with its activity line.
const ICON_LIFT := 0.1
const ICON_LIFT_NAME := 0.45
const ICON_LIFT_TWO_LINES := 0.65

var worker: Worker
## Screen areas the HUD covers along the top (see WorkersView): icons slide down below them.
var hud_rects: Array[Rect2] = []
## The capsule model (turns toward the heading; the soft body pushes it, see set_body_offset).
var model: Node3D
var _system: WorkerSystem
var _look: Dictionary = {}
## How eagerly the model turns, in 1/seconds (see Facing). Taken from UnitDef.turn_speed.
var turn_speed: float = 8.0
## How far the visible body (model and label) is pushed off the worker's real position by
## its soft body (see SoftSeparation and WorkersView). The real position never changes.
var body_offset: Vector3 = Vector3.ZERO
## The direction the worker faces (from the rules), in world space.
var heading: Vector3:
	get:
		return Vector3(worker.walker.heading.x, 0.0, worker.walker.heading.y)
var _service: PathfindingService
var _map_view: MapView
var _label: Label3D
var _icons: Dictionary[OverheadNeeds.Need, Sprite3D] = {}
## True while the mouse is over this settler or it is selected: name and activity show.
var _focused := false
## The "Show all names" setting: the name shows all the time.
var _show_name := false
## The log on the shoulder, shown while a woodcutter carries logs home.
var _carried_log: MeshInstance3D
## Shown while the settler is hurt, under the mouse or selected.
var _health_bar: HealthBar
## The village banner, for the settler who carries it.
var _banner: Node3D
var _combat: CombatDef


func setup(worker_logic: Worker, system: WorkerSystem, service: PathfindingService, map_view: MapView) -> void:
	worker = worker_logic
	_combat = system.combat.def
	_system = system
	_service = service
	_map_view = map_view
	turn_speed = worker.type.turn_speed
	_add_body()
	_add_carried_log()
	_add_label()
	_add_icons()
	_health_bar = HealthBar.create()
	add_child(_health_bar)
	_health_bar.position = _bar_position()
	_add_banner()
	_sync_position()
	worker.state_changed.connect(_update_label)
	worker.arrived.connect(func() -> void: finished.emit())


func _process(delta: float) -> void:
	_dress()
	_sync_position()
	_turn_model(delta)
	_refresh_overhead()


## Which name text shows: `focused` adds the activity line, `show_all` shows the bare name.
func set_overhead(focused: bool, show_all: bool) -> void:
	if focused != _focused or show_all != _show_name:
		_focused = focused
		_show_name = show_all
		_update_label()
	_refresh_overhead()


## The need icons showing now.
func shown_needs() -> Array[OverheadNeeds.Need]:
	var result: Array[OverheadNeeds.Need] = []
	for need in _icons:
		if _icons[need].visible:
			result.append(need)
	return result


## Walks the worker for `delta` seconds and draws it there. In the game WorkerSystem.move_workers
## does the walking; scene tests that step one worker by hand use this.
func advance(delta: float) -> void:
	WorkerWalk.walk(worker, delta)
	_sync_position()
	_turn_model(delta)


## Runs the worker's stuck safety net (see Worker.check_stuck) and draws it where it ends up.
func check_stuck() -> void:
	WorkerWalk.check_stuck(worker, _service)
	_sync_position()


## True while the worker walks a route.
func is_moving() -> bool:
	return worker.is_walking()


## The waypoints the worker still has to reach, in world space.
func upcoming_waypoints() -> Array[Vector3]:
	var result: Array[Vector3] = []
	for point in worker.walker.upcoming_waypoints():
		result.append(_map_view.tile_units_to_world(point))
	return result


## Moves the visible body (model and label) to this offset from the real position.
func set_body_offset(offset: Vector3) -> void:
	body_offset = Vector3(offset.x, 0.0, offset.z)
	model.position = body_offset
	_label.position = _overhead_position()
	_health_bar.position = _bar_position()
	for icon: Sprite3D in _icons.values():
		icon.position = _overhead_position()


func _overhead_position() -> Vector3:
	return Vector3(body_offset.x, _map_view.settings.tile_size * LABEL_HEIGHT_FACTOR, body_offset.z)


func _bar_position() -> Vector3:
	return Vector3(body_offset.x, _map_view.settings.tile_size * BAR_HEIGHT_FACTOR, body_offset.z)


## Where the worker is drawn: its real position plus the soft-body offset.
func body_position() -> Vector3:
	return position + body_offset


## The soft body's radius in world units.
func body_radius() -> float:
	return worker.type.body_radius * _map_view.settings.tile_size


## A rider sits this high, on the horse's back.
const SADDLE_HEIGHT := 0.45


## True while a woodcutter carries logs home (the log on its shoulder shows).
func is_carrying_logs() -> bool:
	return worker.carried_amount > 0 and worker.job == null


func _sync_position() -> void:
	position = _map_view.tile_units_to_world(worker.walker.shown_position())
	if worker.is_riding():
		position.y += SADDLE_HEIGHT
	if model != null:
		model.rotation.x = -PI / 2.0 if worker.is_lying() else 0.0


## Puts on or changes the armour look when what is worn or studied changes.
func _dress() -> void:
	var look := _system.armour_look() if worker.armour != null else {}
	if look != _look:
		_look = look
		(model as UnitModel).dress(look)


## Turns the model toward the worker's heading a little, never snapping.
func _turn_model(delta: float) -> void:
	if worker.walker.heading == Vector2.ZERO:
		return
	model.rotation.y = Facing.turn_toward(model.rotation.y, Facing.yaw_for(heading), turn_speed, delta)


func _add_body() -> void:
	model = UnitModel.create(worker.type.color, _map_view.settings.tile_size)
	add_child(model)


func _add_label() -> void:
	_label = Label3D.new()
	_label.name = "StateLabel"
	PhotoMode.mark_overlay(_label)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.pixel_size = 0.008
	_label.font_size = 36
	_label.outline_size = 10
	_label.position = _overhead_position()
	_label.visible = false
	add_child(_label)
	_update_label()


## The name shown over the head (the one place to change which name that is).
func _overhead_name() -> String:
	return worker.first_name


func _add_icons() -> void:
	for need in NEED_ICONS:
		var icon := Sprite3D.new()
		PhotoMode.mark_overlay(icon)
		icon.texture = NEED_ICONS[need]
		icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		icon.no_depth_test = true
		icon.pixel_size = ICON_PIXEL_SIZE
		icon.position = _overhead_position()
		icon.visible = false
		add_child(icon)
		_icons[need] = icon


## A pole with a cloth, standing just behind the shoulder.
func _add_banner() -> void:
	_banner = Node3D.new()
	_banner.name = "Banner"
	_banner.visible = false
	var height := _bar_position().y * 1.5
	for part: Array in [[Vector3(0.04, height, 0.04), Vector3(0.2, height / 2.0, -0.1), Color(0.35, 0.24, 0.14)],
			[Vector3(0.32, 0.24, 0.03), Vector3(0.38, height - 0.14, -0.1), Color(0.65, 0.13, 0.11)]]:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[0]
		var material := StandardMaterial3D.new()
		material.albedo_color = part[2]
		box.material = material
		mesh.mesh = box
		mesh.position = part[1]
		_banner.add_child(mesh)
	add_child(_banner)


## Shows or hides the name and the need icons, side by side above the head.
func _refresh_overhead() -> void:
	_label.visible = _focused or _show_name
	_banner.visible = worker.carries_banner
	_health_bar.visible = _focused or worker.health < _combat.max_health
	if _health_bar.visible:
		_health_bar.show_share(float(worker.health) / _combat.max_health, worker.health < _combat.injured_below)
	var needs := OverheadNeeds.of(worker)
	var lift := ICON_LIFT
	if _label.visible:
		lift = ICON_LIFT_TWO_LINES if _focused else ICON_LIFT_NAME
	var down := _push_below_hud(needs.size(), lift)
	_label.offset = Vector2(0.0, -down / _label.pixel_size)
	var slot := 0
	for need in _icons:
		var icon := _icons[need]
		icon.visible = need in needs
		if icon.visible:
			var across := (slot - (needs.size() - 1) / 2.0) * (icon.texture.get_width() + ICON_GAP)
			icon.offset = Vector2(across, (lift - down) / ICON_PIXEL_SIZE)
			slot += 1


## How far down (world units) the icons must slide so the HUD along the top doesn't cover
## them: the HUD is always drawn over the world. 0 when nothing is in the way.
func _push_below_hud(count: int, lift: float) -> float:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if count == 0 or camera == null or hud_rects.is_empty():
		return 0.0
	var anchor := global_position + _overhead_position()
	if camera.is_position_behind(anchor):
		return 0.0
	var base := camera.unproject_position(anchor)
	var per_unit := base.distance_to(camera.unproject_position(anchor + camera.global_basis.y))
	var texture: Texture2D = NEED_ICONS.values()[0]
	var size := Vector2(count * texture.get_width() + (count - 1) * ICON_GAP, texture.get_height()) \
			* ICON_PIXEL_SIZE * per_unit
	var area := Rect2(base - Vector2(0.0, lift * per_unit) - size / 2.0, size)
	var top := area.position.y
	# Twice: sliding out from under one thing can put the icons under a taller neighbour.
	for attempt in 2:
		for rect in hud_rects:
			if rect.intersects(area):
				area.position.y = rect.end.y
	return (area.position.y - top) / per_unit


## Keeps the label text up to date, and hides the worker while it is inside a building.
func _update_label() -> void:
	_label.text = _overhead_name()
	if _focused:
		_label.text += "\n" + WorkerText.state_text(worker)
	visible = not worker.is_indoors()
	_carried_log.visible = is_carrying_logs()
	if _carried_log.visible and worker.carried_resource != null:
		(_carried_log.mesh.material as StandardMaterial3D).albedo_color = worker.carried_resource.color   # berries look red


## A log (tinted with the carried resource's colour) lying across the right shoulder, part of the model so it turns and sways with it.
func _add_carried_log() -> void:
	var t := _map_view.settings.tile_size
	var mesh := CylinderMesh.new()
	mesh.top_radius = t * 0.07
	mesh.bottom_radius = t * 0.07
	mesh.height = t * 0.6
	var material := StandardMaterial3D.new()
	material.albedo_color = LOG_COLOR
	mesh.material = material
	_carried_log = MeshInstance3D.new()
	_carried_log.name = "CarriedLog"
	_carried_log.mesh = mesh
	_carried_log.position = Vector3(t * 0.2, t * 0.75, 0)
	_carried_log.rotation = Vector3(PI / 2.0, 0, 0)   # lying along the walking direction
	_carried_log.visible = false
	model.add_child(_carried_log)
