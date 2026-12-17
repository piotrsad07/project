class_name MapView
extends Node3D
## Draws a generated map with simple placeholder shapes.
## The map itself comes from MapGenerator (in /logic); this script only draws it.

## Which settings to generate from. Edit this resource to change seed or size.
@export var settings: MapSettings

const GRASS_COLOR := Color(0.33, 0.6, 0.27)
const TRUNK_COLOR := Color(0.45, 0.3, 0.18)
const LEAVES_COLOR := Color(0.16, 0.4, 0.17)
const STONE_COLOR := Color(0.55, 0.55, 0.55)
const STUMP_COLOR := Color(0.5, 0.36, 0.22)

var map: MapData
## Which copy in the tree multimeshes draws the tree on each tile (to hide it once chopped).
var _tree_index: Dictionary[Vector2i, int] = {}
var _trunks: MultiMeshInstance3D
var _leaves: MultiMeshInstance3D
## The stump drawn on each chopped tile.
var _stumps: Dictionary[Vector2i, MeshInstance3D] = {}


func _ready() -> void:
	map = MapGenerator.generate(settings)
	_draw_map()


## The area the map covers on the ground (X and Z), for the camera limits.
func get_world_bounds() -> Rect2:
	var size := Vector2(map.width, map.height) * settings.tile_size
	return Rect2(-size / 2.0, size)


## Which grid tile a world position falls on (may be outside the map).
func world_to_grid(world_position: Vector3) -> Vector2i:
	var units := world_to_tile_units(world_position)
	return Vector2i(floori(units.x), floori(units.y))


## Where a world position is on the map, in tile units with fractions (tile (3, 5) covers
## x 3 to 4 and y 5 to 6), so it can be compared with the pathfinding grid exactly.
func world_to_tile_units(world_position: Vector3) -> Vector2:
	var t := settings.tile_size
	return Vector2(world_position.x / t + map.width / 2.0, world_position.z / t + map.height / 2.0)


## World position (on the ground) of a point in tile units, the opposite of world_to_tile_units.
func tile_units_to_world(units: Vector2) -> Vector3:
	var t := settings.tile_size
	return Vector3((units.x - map.width / 2.0) * t, 0.0, (units.y - map.height / 2.0) * t)


## World position of the middle of a building footprint whose corner is on `corner`.
func footprint_center(corner: Vector2i, footprint: Vector2i) -> Vector3:
	var far_corner := corner + footprint - Vector2i.ONE
	return (_tile_center(corner.x, corner.y) + _tile_center(far_corner.x, far_corner.y)) / 2.0


func _draw_map() -> void:
	var grass: Array[Transform3D] = []
	var trees: Array[Transform3D] = []
	var stones: Array[Transform3D] = []
	for y in map.height:
		for x in map.width:
			var center := _tile_center(x, y)
			grass.append(Transform3D(Basis(), center))
			match map.get_tile(x, y):
				MapData.Tile.TREE:
					_tree_index[Vector2i(x, y)] = trees.size()
					trees.append(Transform3D(Basis(), center))
				MapData.Tile.STONE:
					stones.append(Transform3D(Basis(), center))

	var t := settings.tile_size
	_add_shapes("Grass", _box(Vector3(t, 0.2, t), GRASS_COLOR), grass, Vector3(0, -0.1, 0))
	_trunks = _add_shapes("TreeTrunks", _cylinder(0.15, 1.2, TRUNK_COLOR), trees, Vector3(0, 0.6, 0))
	_leaves = _add_shapes("TreeLeaves", _box(Vector3(1.0, 1.0, 1.0), LEAVES_COLOR), trees, Vector3(0, 1.6, 0))
	_add_shapes("Stones", _box(Vector3(t * 0.9, 0.3, t * 0.9), STONE_COLOR), stones, Vector3(0, 0.15, 0))


## World position of the middle of a tile, with the whole map centred on (0, 0, 0).
func _tile_center(x: int, y: int) -> Vector3:
	var t := settings.tile_size
	return Vector3((x - map.width / 2.0 + 0.5) * t, 0.0, (y - map.height / 2.0 + 0.5) * t)


## Draws one mesh at many places at once (fast, even for thousands of copies).
func _add_shapes(node_name: String, mesh: Mesh, places: Array[Transform3D], offset: Vector3) -> MultiMeshInstance3D:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = places.size()
	for i in places.size():
		multimesh.set_instance_transform(i, places[i].translated(offset))
	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = multimesh
	add_child(instance)
	return instance


func _box(size: Vector3, color: Color) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _material(color)
	return mesh


func _cylinder(radius: float, height: float, color: Color) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.material = _material(color)
	return mesh


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	return material


## Starts redrawing tiles that change during play (chopped trees become stumps).
func watch(state: GameState) -> void:
	state.tile_changed.connect(refresh_tile)


## Draws one tile again after it changed kind: a chopped tree is hidden and a stump appears.
func refresh_tile(cell: Vector2i) -> void:
	var tile := map.get_tile(cell.x, cell.y)
	if tile != MapData.Tile.TREE and _tree_index.has(cell):
		var hidden := Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO)
		_trunks.multimesh.set_instance_transform(_tree_index[cell], hidden)
		_leaves.multimesh.set_instance_transform(_tree_index[cell], hidden)
		_tree_index.erase(cell)
	if tile == MapData.Tile.STUMP and not _stumps.has(cell):
		var stump := MeshInstance3D.new()
		stump.name = "Stump_%d_%d" % [cell.x, cell.y]
		stump.mesh = _cylinder(0.18, 0.25, STUMP_COLOR)
		stump.position = _tile_center(cell.x, cell.y) + Vector3(0, 0.125, 0)
		add_child(stump)
		_stumps[cell] = stump


## True if a tree is drawn on this tile (used by tests).
func shows_tree(cell: Vector2i) -> bool:
	return _tree_index.has(cell)


## True if a stump is drawn on this tile (used by tests).
func shows_stump(cell: Vector2i) -> bool:
	return _stumps.has(cell)
