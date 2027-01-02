class_name Minimap
extends Control
## The small map in the bottom-right corner: one pixel a tile for the land, dots for people and
## a frame for what the camera sees. North stays up. A click or drag moves the camera; the
## corner button folds it away. View only.

## Emitted when the corner it covers changes (folded or opened).
signal space_changed

const ENEMY_COLOR := Color(0.9, 0.12, 0.08)
const SETTLER_COLOR := Color(1.0, 0.86, 0.25)
const FRAME_COLOR := Color(1.0, 1.0, 1.0, 0.9)
const BACK_COLOR := Color(0.09, 0.08, 0.06, 0.92)
## Ground colours by tile; anything else is grass.
const TILE_COLORS: Dictionary = {
	MapData.Tile.TREE: MapView.LEAVES_COLOR, MapData.Tile.SAPLING: MapView.SAPLING_LEAVES_COLOR,
	MapData.Tile.STUMP: MapView.STUMP_COLOR, MapData.Tile.STONE: MapView.STONE_COLOR,
	MapData.Tile.MOUNTAIN: MapView.MOUNTAIN_COLOR, MapData.Tile.WATER: MapView.WATER_COLOR,
	MapData.Tile.FORD: MapView.FORD_COLOR, MapData.Tile.CLAY: MapView.CLAY_COLOR,
	MapData.Tile.SAND: MapView.SAND_COLOR, MapData.Tile.RUIN: MapView.RUIN_COLOR,
	MapData.Tile.VOID: BACK_COLOR,
}

## Side of the square, the gap to the screen edges and how often a changed land is redrawn.
@export var side: float = 200.0
@export var margin: float = 16.0
@export var redraw_seconds: float = 1.0

var shown := true
## True while a scroll holds the camera still.
var blocked: Callable
var _state: GameState
var _system: WorkerSystem
var _map_view: MapView
var _camera_rig: CameraController
var _settings: ViewSettings
var _fold: Button
var _land: ImageTexture
var _stale := true
var _since_land := 0.0


func setup(state: GameState, system: WorkerSystem, map_view: MapView, camera_rig: CameraController,
		settings: ViewSettings) -> void:
	_state = state
	_system = system
	_map_view = map_view
	_camera_rig = camera_rig
	_settings = settings
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_fold = Button.new()
	_fold.name = "Fold"
	_fold.focus_mode = Control.FOCUS_NONE
	_fold.pressed.connect(func() -> void:
		set_shown(not shown)
		_settings.load_or_default()   # keep what was changed elsewhere since
		_settings.set_minimap(shown))
	add_child(_fold)
	for changed: Signal in [state.tile_changed, state.building_placed, state.building_removed,
			state.world_cell_merged]:
		changed.connect(_mark_stale.unbind(1))
	for changed: Signal in [state.road_placed, state.road_removed, state.building_moved,
			state.construction_finished]:
		changed.connect(_mark_stale.unbind(2))
	set_shown(settings.minimap)


## Opens or folds the map.
func set_shown(on: bool) -> void:
	shown = on
	var extent := Vector2(side, side) if on else Vector2(64, 32)
	offset_left = -margin - extent.x
	offset_top = -margin - extent.y
	offset_right = -margin
	offset_bottom = -margin
	_fold.text = "-" if on else "Map"
	_fold.size = Vector2(28, 28) if on else extent
	_fold.position = Vector2(extent.x - _fold.size.x, 0)
	queue_redraw()
	space_changed.emit()


## How much of the screen it takes from the right edge and from the bottom.
func taken() -> Vector2:
	return Vector2(-offset_left, -offset_top)


## The whole map, one pixel a tile.
func land_image() -> Image:
	var map := _state.map
	var image := Image.create_empty(map.width, map.height, false, Image.FORMAT_RGBA8)
	for y in map.height:
		for x in map.width:
			var cell := map.origin + Vector2i(x, y)
			var road := _state.road_at(cell)
			var color: Color = TILE_COLORS.get(map.get_tile(cell.x, cell.y), MapView.GRASS_COLOR)
			image.set_pixel(x, y, road.color if road != null else color)
	for building in _state.buildings:
		var color := building.type.color
		if building.is_under_construction():
			color = color.darkened(0.4)
		for cell in building.cells():
			image.set_pixelv(cell - map.origin, color)
	return image


## Where the drawn map sits inside the square (a map that isn't square keeps its shape).
func map_rect() -> Rect2:
	var tiles := Vector2(_state.map.width, _state.map.height)
	var drawn := tiles * (side / maxf(tiles.x, tiles.y))
	return Rect2((Vector2(side, side) - drawn) / 2.0, drawn)


## A point of the minimap in tile units on the map.
func tile_at(point: Vector2) -> Vector2:
	var rect := map_rect()
	var share := ((point - rect.position) / rect.size).clamp(Vector2.ZERO, Vector2.ONE)
	return Vector2(_state.map.origin) + share * Vector2(_state.map.width, _state.map.height)


func _point_of(tile: Vector2) -> Vector2:
	var rect := map_rect()
	return rect.position + (tile - Vector2(_state.map.origin)) / Vector2(_state.map.width, _state.map.height) * rect.size


func _mark_stale() -> void:
	_stale = true


func _process(delta: float) -> void:
	_since_land += delta
	if shown and is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	if _state == null or not shown:
		return
	if _land == null or (_stale and _since_land >= redraw_seconds):
		_land = ImageTexture.create_from_image(land_image())
		_stale = false
		_since_land = 0.0
	draw_rect(Rect2(Vector2.ZERO, Vector2(side, side)), BACK_COLOR)
	draw_texture_rect(_land, map_rect(), false)
	for worker in _system.workers:
		draw_rect(Rect2(_point_of(Vector2(worker.tile) + Vector2(0.5, 0.5)) - Vector2(1.5, 1.5), Vector2(3, 3)), SETTLER_COLOR)
	for enemy in _system.combat.enemies():
		draw_circle(_point_of(enemy.walker.position), 3.0, ENEMY_COLOR)
	_draw_view()


## The frame of the ground the camera sees.
func _draw_view() -> void:
	var screen := get_viewport_rect().size
	var corners: PackedVector2Array = []
	for corner: Vector2 in [Vector2.ZERO, Vector2(screen.x, 0), screen, Vector2(0, screen.y)]:
		var hit: Variant = _camera_rig.ground_point_at(corner)
		if hit == null:
			return
		var point := _point_of(_map_view.world_to_tile_units(hit as Vector3))
		corners.append(point.clamp(Vector2.ZERO, Vector2(side, side)))
	corners.append(corners[0])
	draw_polyline(corners, FRAME_COLOR, 1.0)


func _gui_input(event: InputEvent) -> void:
	if not shown or (blocked.is_valid() and blocked.call()):
		return
	var press: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	var drag: bool = event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT != 0
	if press or drag:
		_camera_rig.focus_on(_map_view.tile_units_to_world(tile_at(event.position)), press)
		accept_event()
