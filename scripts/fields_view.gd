class_name FieldsView
extends Node3D
## Draws every farm field tile. A tile looks different for each crop state:
## UNPLOWED = rough light soil, PLOWED = dark soil with furrows, GROWING = sprouts that grow
## taller, RIPE = golden wheat. Tired soil is paler. A fruit tree is one tree per tile instead: it
## grows over the years and hangs full of fruit when RIPE. It only draws, the rules live in
## FieldService.

const UNPLOWED_COLOR := Color(0.62, 0.5, 0.34)
const PLOWED_COLOR := Color(0.3, 0.2, 0.12)
const FURROW_COLOR := Color(0.2, 0.13, 0.08)
const SOIL_HEIGHT := 0.06
const ORCHARD_GRASS_COLOR := Color(0.38, 0.52, 0.22)
const TRUNK_COLOR := Color(0.36, 0.24, 0.14)
## A full-grown tree, as shares of the tile size.
const TRUNK_HEIGHT := 0.4
const CROWN_RADIUS := 0.36
const FRUIT_RADIUS := 0.07
## Tired soil is mixed with this dry colour.
const TIRED_COLOR := Color(0.8, 0.76, 0.66)
const TIRED_MIX := 0.5
## How many plants per row and column on a tile (3 x 3).
const PLANTS_PER_SIDE := 3
## Tallest plant, as a share of the tile size, and the height of a fresh sprout.
const MAX_PLANT_HEIGHT := 0.5
const MIN_SPROUT_SCALE := 0.15
## How often (real seconds) the height of growing plants is refreshed.
const GROWTH_REFRESH_SECONDS := 0.5

var _state: GameState
var _map_view: MapView
## Field tile -> its node (soil plus decoration).
var _nodes: Dictionary[Vector2i, Node3D] = {}
## Field tile -> the CropState it is drawn as.
var _shown_state: Dictionary[Vector2i, int] = {}
## Field tiles drawn as tired.
var _shown_tired: Dictionary[Vector2i, bool] = {}
## Field tile -> the node scaled by growth (only for GROWING tiles).
var _plants: Dictionary[Vector2i, Node3D] = {}
var _materials: Dictionary[Color, StandardMaterial3D] = {}
var _refresh_timer: float = 0.0


func setup(state: GameState, map_view: MapView) -> void:
	_state = state
	_map_view = map_view
	state.fields.field_changed.connect(_on_field_changed)
	state.fields.crop_changed.connect(_on_crop_changed)
	# Fields that exist already (a loaded game).
	for building in state.buildings:
		_on_field_changed(building)


## True if a field tile is drawn on this cell.
func shows_field(cell: Vector2i) -> bool:
	return _nodes.has(cell)


## The CropState the tile is drawn as (-1 if no field is drawn there).
func stage_shown(cell: Vector2i) -> int:
	return _shown_state.get(cell, -1)


## How tall the plants on a tile are drawn, 0 to 1 (0 if there are none).
func plant_height(cell: Vector2i) -> float:
	var plants: Node3D = _plants.get(cell)
	return plants.scale.y if plants != null else 0.0


## True if the tile is drawn as tired soil.
func shows_tired(cell: Vector2i) -> bool:
	return _shown_tired.get(cell, false)


func field_count() -> int:
	return _nodes.size()


func _process(delta: float) -> void:
	_refresh_timer += delta
	if _refresh_timer < GROWTH_REFRESH_SECONDS:
		return
	_refresh_timer = 0.0
	refresh_growth()


## Sets the height of every growing plant from its growth (also called by tests).
func refresh_growth() -> void:
	for cell in _plants:
		var size := _height_for(_state.fields.growth(cell))
		var crop := _state.fields.crop_of(cell)
		if crop != null and crop.is_tree():
			_plants[cell].scale = Vector3.ONE * size   # a young tree is small all over
		else:
			_plants[cell].scale.y = size


func _on_field_changed(building: PlacedBuilding) -> void:
	_forget_removed_cells()
	for cell in _state.fields.cells_of(building):
		_draw_cell(cell)


func _on_crop_changed(cell: Vector2i) -> void:
	if _state.fields.is_field(cell):
		_draw_cell(cell)
	else:
		_forget_cell(cell)


func _forget_removed_cells() -> void:
	for cell in _nodes.keys():
		if not _state.fields.is_field(cell):
			_forget_cell(cell)


func _forget_cell(cell: Vector2i) -> void:
	if _nodes.has(cell):
		_nodes[cell].queue_free()
	_nodes.erase(cell)
	_shown_state.erase(cell)
	_shown_tired.erase(cell)
	_plants.erase(cell)


## Draws (or redraws) one tile for its current state; does nothing if it already looks right.
func _draw_cell(cell: Vector2i) -> void:
	var crop_state: int = _state.fields.crop_state(cell)
	var tired := _state.fields.is_tired(cell)
	if _nodes.has(cell) and _shown_state[cell] == crop_state and _shown_tired[cell] == tired:
		return
	_forget_cell(cell)
	var node := Node3D.new()
	node.name = "Field_%d_%d" % [cell.x, cell.y]
	node.transform = _map_view.ground_transform(cell)
	add_child(node)
	_nodes[cell] = node
	_shown_state[cell] = crop_state
	_shown_tired[cell] = tired
	_fill_tile(node, cell, crop_state)


func _fill_tile(node: Node3D, cell: Vector2i, crop_state: int) -> void:
	var t := _map_view.settings.tile_size
	var crop := _state.fields.crop_of(cell)
	if crop != null and crop.is_tree():
		_fill_tree_tile(node, cell, t, crop, crop_state == FieldService.CropState.RIPE)
		return
	var soil_color := UNPLOWED_COLOR if crop_state == FieldService.CropState.UNPLOWED else PLOWED_COLOR
	if _state.fields.is_tired(cell):
		soil_color = soil_color.lerp(TIRED_COLOR, TIRED_MIX)
	node.add_child(_box(Vector3(t, SOIL_HEIGHT, t), Vector3(0, SOIL_HEIGHT / 2.0, 0), soil_color))
	match crop_state:
		FieldService.CropState.UNPLOWED:
			_add_lumps(node, t)
		FieldService.CropState.PLOWED:
			_add_furrows(node, t)
		FieldService.CropState.GROWING:
			_add_furrows(node, t)
			_add_plants(node, cell, t, _color_of(cell, true), _height_for(_state.fields.growth(cell)))
		FieldService.CropState.RIPE:
			_add_furrows(node, t)
			_add_plants(node, cell, t, _color_of(cell, false), 1.0)
		FieldService.CropState.BLIGHTED:
			_add_furrows(node, t)
			_add_plants(node, cell, t, _state.fields.blight.color, _height_for(_state.fields.growth(cell)))


## Grass with one tree on it: a trunk and a round crown, with fruit when ripe.
func _fill_tree_tile(node: Node3D, cell: Vector2i, t: float, crop: CropDef, ripe: bool) -> void:
	node.add_child(_box(Vector3(t, SOIL_HEIGHT, t), Vector3(0, SOIL_HEIGHT / 2.0, 0), ORCHARD_GRASS_COLOR))
	var tree := Node3D.new()
	tree.name = "Plants"
	tree.position = Vector3(0, SOIL_HEIGHT, 0)
	tree.scale = Vector3.ONE * (1.0 if ripe else _height_for(_state.fields.growth(cell)))
	node.add_child(tree)
	var trunk_height := t * TRUNK_HEIGHT
	tree.add_child(_box(Vector3(t * 0.12, trunk_height, t * 0.12), Vector3(0, trunk_height / 2.0, 0), TRUNK_COLOR))
	var crown := Vector3(0, trunk_height + t * CROWN_RADIUS * 0.7, 0)
	tree.add_child(_ball(t * CROWN_RADIUS, crown, crop.growing_color))
	if ripe:
		for side: Vector3 in [Vector3(1, 0, 0.3), Vector3(-0.8, 0.2, 0.6), Vector3(0.1, 0.5, -0.9),
				Vector3(0.3, 0.9, 0.4), Vector3(-0.5, 0.7, -0.4), Vector3(0.2, -0.1, 1)]:
			tree.add_child(_ball(t * FRUIT_RADIUS, crown + side.normalized() * t * CROWN_RADIUS, crop.ripe_color))
	else:
		_plants[cell] = tree


## A few small clods, so unplowed ground looks rough.
func _add_lumps(node: Node3D, t: float) -> void:
	var offsets := [Vector2(-0.28, -0.2), Vector2(0.15, 0.25), Vector2(0.3, -0.3), Vector2(-0.1, 0.05)]
	for offset: Vector2 in offsets:
		var lump := _box(Vector3(t * 0.14, 0.05, t * 0.12),
			Vector3(offset.x * t, SOIL_HEIGHT + 0.025, offset.y * t), UNPLOWED_COLOR.darkened(0.2))
		node.add_child(lump)


## Rows of ridges across the tile (the plowed look).
func _add_furrows(node: Node3D, t: float) -> void:
	for i in PLANTS_PER_SIDE + 1:
		var z := (float(i) / PLANTS_PER_SIDE - 0.5) * t * 0.9
		node.add_child(_box(Vector3(t * 0.9, 0.025, t * 0.07), Vector3(0, SOIL_HEIGHT + 0.012, z), FURROW_COLOR))


## 3 x 3 plants as thin boxes. They sit under one node whose height scale follows growth.
func _add_plants(node: Node3D, cell: Vector2i, t: float, color: Color, height: float) -> void:
	var plants := Node3D.new()
	plants.name = "Plants"
	plants.position = Vector3(0, SOIL_HEIGHT, 0)
	plants.scale = Vector3(1, height, 1)
	node.add_child(plants)
	var plant_height_units := t * MAX_PLANT_HEIGHT
	for ix in PLANTS_PER_SIDE:
		for iz in PLANTS_PER_SIDE:
			var x := (float(ix) / (PLANTS_PER_SIDE - 1) - 0.5) * t * 0.7
			var z := (float(iz) / (PLANTS_PER_SIDE - 1) - 0.5) * t * 0.7
			plants.add_child(_box(Vector3(t * 0.08, plant_height_units, t * 0.08),
				Vector3(x, plant_height_units / 2.0, z), color))
	if height < 1.0 or _state.fields.crop_state(cell) == FieldService.CropState.GROWING:
		_plants[cell] = plants


func _height_for(growth: float) -> float:
	return lerpf(MIN_SPROUT_SCALE, 1.0, clampf(growth, 0.0, 1.0))


func _color_of(cell: Vector2i, young: bool) -> Color:
	var crop := _state.fields.crop_of(cell)
	if crop == null:
		return Color(0.5, 0.7, 0.3) if young else Color(0.9, 0.78, 0.3)
	return crop.growing_color if young else crop.ripe_color


func _box(size: Vector3, place: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _material_for(color)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = place
	return instance


func _ball(radius: float, place: Vector3, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	mesh.material = _material_for(color)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = place
	return instance


func _material_for(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.95
		_materials[color] = material
	return _materials[color]
