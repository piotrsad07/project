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
const WATER_COLOR := Color(0.22, 0.45, 0.7)
const ICE_COLOR := Color(0.75, 0.86, 0.92)
const MOUNTAIN_COLOR := Color(0.42, 0.38, 0.36)
## Mountain heights in metres: blocks inside a clump stand taller than the ones on its edge.
const MOUNTAIN_EDGE_HEIGHT := 1.1
const MOUNTAIN_CORE_HEIGHT := 2.1
## How much one block's height may differ from its neighbours'.
const MOUNTAIN_HEIGHT_SPREAD := 0.6
## Ground shade at height 0, and how much each metre up or down changes it.
const HILL_SHADE := 0.88
const HILL_SHADE_PER_METRE := 0.18
const RUIN_COLOR := Color(0.68, 0.66, 0.58)
const CLAY_COLOR := Color(0.72, 0.45, 0.3)
const SAND_COLOR := Color(0.88, 0.8, 0.5)
const DEPOSIT_MARKER_COLOR := Color(0.12, 0.12, 0.15)
const STUMP_COLOR := Color(0.5, 0.36, 0.22)
const SAPLING_LEAVES_COLOR := Color(0.3, 0.62, 0.25)
const GROVE_LEAVES_COLOR := Color(0.83, 0.68, 0.2)
const BUSH_COLOR := Color(0.22, 0.5, 0.2)
const BERRY_COLOR := Color(0.8, 0.1, 0.18)

## Tree sizes (map trees and trees grown from saplings look the same).
const TRUNK_RADIUS := 0.15
const TRUNK_HEIGHT := 1.2
const LEAVES_SIZE := 1.0
const LEAVES_HEIGHT := 1.6
## Stump sizes.
const STUMP_RADIUS := 0.18
const STUMP_HEIGHT := 0.25
## Sapling sizes: a thin stem with a small crown on top.
const SAPLING_TRUNK_RADIUS := 0.05
const SAPLING_TRUNK_HEIGHT := 0.5
const SAPLING_CROWN_SIZE := 0.35
## Berry bush: a green lump, with red berry dots when full.
const BUSH_SIZE := 0.7
const BUSH_HEIGHT := 0.45
const BERRY_RADIUS := 0.07

## Real seconds the grass takes to change colour when a new season starts.
@export var season_fade_seconds: float = 2.0

var map: MapData
## Hills and dips of this map (flat when the settings say so).
var heights: TerrainHeight
## The grass material, so the season can change its colour.
var _grass_material: StandardMaterial3D
var _water_mesh: BoxMesh
var _frozen: bool = false
var _ground_target: Color = GRASS_COLOR
var _fade_start: Color = GRASS_COLOR
var _fade_time: float = 0.0
## Which copy in the tree multimeshes draws the tree on each tile (to hide it once chopped),
## and which two multimeshes (trunks, leaves) hold it: every world cell has its own pair.
var _tree_index: Dictionary[Vector2i, int] = {}
var _tree_meshes: Dictionary[Vector2i, Array] = {}
## The grass box mesh shared by every cell, so one material can change colour with the season.
var _grass_mesh: BoxMesh
## The stump drawn on each chopped tile.
var _stumps: Dictionary[Vector2i, MeshInstance3D] = {}
## The sapling drawn on each planted tile.
var _saplings: Dictionary[Vector2i, Node3D] = {}
## The berry bushes drawn: full ones (with berries) and picked ones (plain green).
var _full_bushes: Dictionary[Vector2i, Node3D] = {}
var _empty_bushes: Dictionary[Vector2i, Node3D] = {}
## The clay and sand patches drawn (a flat coloured slab on the grass; removed when dug out).
var _patches: Dictionary[Vector2i, Node3D] = {}
## Dark markers on revealed deep deposits (coal), so the player can see where a shaft may stand.
var _deposit_markers: Dictionary[Vector2i, Node3D] = {}
var _watched: GameState
## The broken walls drawn on ruin tiles.
var _ruins: Dictionary[Vector2i, Node3D] = {}
## Trees that grew from saplings during play (map trees are in the multimeshes instead).
var _grown_trees: Dictionary[Vector2i, Node3D] = {}
## The golden trees of the sacred grove.
var _grove_trees: Dictionary[Vector2i, Node3D] = {}


## Set by Main right before it reloads the scene for a loaded save: the map and the settings
## it was made from. Used once by the next MapView, then cleared.
static var pending_map: MapData
static var pending_settings: MapSettings
## Set by Main before it reloads the scene for a new game with a chosen seed (-1 = none).
static var pending_seed: int = -1


func _ready() -> void:
	set_process(false)   # only runs while the grass colour fades
	if pending_map != null:
		map = pending_map
		settings = pending_settings
		pending_map = null
		pending_settings = null
	else:
		if pending_seed >= 0:
			settings = settings.duplicate() as MapSettings
			settings.map_seed = pending_seed
			pending_seed = -1
		map = MapGenerator.generate(settings)
	heights = TerrainHeight.new(settings)
	_draw_region(map.rect(), "")


## The area the map covers on the ground (X and Z), for the camera limits.
func get_world_bounds() -> Rect2:
	var area := map.rect()
	var t := settings.tile_size
	return Rect2((Vector2(area.position) - _anchor()) * t, Vector2(area.size) * t)


## The middle of the start cell in tile units. The ground is laid out around this point, so
## nothing moves in the world when the map grows to another side.
func _anchor() -> Vector2:
	return Vector2(settings.width, settings.height) / 2.0


## Which grid tile a world position falls on (may be outside the map).
func world_to_grid(world_position: Vector3) -> Vector2i:
	var units := world_to_tile_units(world_position)
	return Vector2i(floori(units.x), floori(units.y))


## Where a world position is on the map, in tile units with fractions (tile (3, 5) covers
## x 3 to 4 and y 5 to 6), so it can be compared with the pathfinding grid exactly.
func world_to_tile_units(world_position: Vector3) -> Vector2:
	var t := settings.tile_size
	return Vector2(world_position.x / t, world_position.z / t) + _anchor()


## World position (on the ground) of a point in tile units, the opposite of world_to_tile_units.
func tile_units_to_world(units: Vector2) -> Vector3:
	var t := settings.tile_size
	return Vector3((units.x - _anchor().x) * t, heights.height_at(units), (units.y - _anchor().y) * t)


## Height of the ground under a world position (its y is ignored). Anything that stands on
## the ground uses this; footprint_center and tile_units_to_world already include it.
func ground_height(world_position: Vector3) -> float:
	return heights.height_at(world_to_tile_units(world_position))


## Where to put something flat that lies on one tile (road, tint, soil): the middle of the
## tile, leaning with the slope so neighbouring tiles meet.
func ground_transform(cell: Vector2i) -> Transform3D:
	var lean := heights.slope(cell) / settings.tile_size
	var slope := Basis(Vector3(1, lean.x, 0), Vector3.UP, Vector3(0, lean.y, 1))
	return Transform3D(slope, _tile_center(cell.x, cell.y))


## World position of the middle of a building footprint whose corner is on `corner`. On a
## slope it is as low as the lowest corner, so no side of a building floats.
func footprint_center(corner: Vector2i, footprint: Vector2i) -> Vector3:
	var far_corner := corner + footprint - Vector2i.ONE
	var centre := (_tile_center(corner.x, corner.y) + _tile_center(far_corner.x, far_corner.y)) / 2.0
	if footprint != Vector2i.ONE:
		centre.y = heights.lowest(Rect2i(corner, footprint))
	return centre


## Draws the tiles of `area` (VOID tiles stay empty). `suffix` keeps the node names of one
## world cell apart from the others'.
func _draw_region(area: Rect2i, suffix: String) -> void:
	var grass: Array[Transform3D] = []
	var trees: Array[Transform3D] = []
	var stones: Array[Transform3D] = []
	var water: Array[Transform3D] = []
	var mountains: Array[Transform3D] = []
	var bushes: Array[Vector2i] = []
	var tree_cells: Array[Vector2i] = []
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if map.get_tile(x, y) == MapData.Tile.VOID:
				continue
			var center := _tile_center(x, y)
			grass.append(Transform3D(Basis(), Vector3(center.x, 0.0, center.z)))
			match map.get_tile(x, y):
				MapData.Tile.TREE:
					_tree_index[Vector2i(x, y)] = trees.size()
					tree_cells.append(Vector2i(x, y))
					trees.append(Transform3D(Basis(), center))
				MapData.Tile.BERRY_BUSH, MapData.Tile.BERRY_BUSH_EMPTY, \
				MapData.Tile.STUMP, MapData.Tile.SAPLING, MapData.Tile.CLAY, MapData.Tile.SAND, MapData.Tile.RUIN:
					bushes.append(Vector2i(x, y))
				MapData.Tile.MOUNTAIN:
					mountains.append(_mountain_transform(Vector2i(x, y)))
				MapData.Tile.STONE:
					stones.append(Transform3D(Basis(), center))
				MapData.Tile.WATER:
					water.append(Transform3D(Basis(), center))

	var t := settings.tile_size
	if _grass_mesh == null:
		_grass_mesh = _box(Vector3(t, 0.2, t), GRASS_COLOR)
		_grass_material = _grass_mesh.material as StandardMaterial3D
		_apply_ground_color(_ground_target)
	if heights.is_flat():
		_add_shapes("Grass" + suffix, _grass_mesh, grass, Vector3(0, -0.1, 0))
	else:
		_add_hills("Grass" + suffix, area)
	var trunks := _add_shapes("TreeTrunks" + suffix, _tree_trunk_mesh(), trees, Vector3(0, TRUNK_HEIGHT / 2.0, 0))
	var leaves := _add_shapes("TreeLeaves" + suffix, _tree_leaves_mesh(), trees, Vector3(0, LEAVES_HEIGHT, 0))
	for cell in tree_cells:
		_tree_meshes[cell] = [trunks, leaves]
	_add_shapes("Stones" + suffix, _box(Vector3(t * 0.9, 0.3, t * 0.9), STONE_COLOR), stones, Vector3(0, 0.15, 0))
	if _water_mesh == null:
		_water_mesh = _box(Vector3(t, 0.04, t), ICE_COLOR if _frozen else WATER_COLOR)
	_add_shapes("Water" + suffix, _water_mesh, water, Vector3(0, 0.0, 0))
	_add_shapes("Mountains" + suffix, _box(Vector3(t, 1.0, t), MOUNTAIN_COLOR), mountains, Vector3.ZERO)
	for cell in bushes:
		refresh_tile(cell)


## A one metre block stretched to this mountain tile's height, standing on the ground. The
## height depends only on the tile and its neighbours, so it is the same after loading.
func _mountain_transform(cell: Vector2i) -> Transform3D:
	var height := MOUNTAIN_CORE_HEIGHT
	for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var next: Vector2i = cell + offset
		if map.in_bounds(next.x, next.y) and map.get_tile(next.x, next.y) != MapData.Tile.MOUNTAIN:
			height = MOUNTAIN_EDGE_HEIGHT
	height += (posmod(hash(cell), 100) / 100.0 - 0.5) * MOUNTAIN_HEIGHT_SPREAD
	var stretch := Basis.from_scale(Vector3(1.0, height, 1.0))
	var foot := _tile_center(cell.x, cell.y)
	foot.y = heights.lowest(Rect2i(cell, Vector2i.ONE))
	return Transform3D(stretch, foot + Vector3(0, height / 2.0, 0))


## A world cell was merged: draws the tiles the map gained (the cell's own tiles).
func _on_world_cell_merged(cell: Vector2i) -> void:
	var size := Vector2i(settings.width, settings.height)
	_draw_region(Rect2i(cell * size, size), "_%d_%d" % [cell.x, cell.y])


## World position of the middle of a tile, with the whole map centred on (0, 0, 0).
func _tile_center(x: int, y: int) -> Vector3:
	var t := settings.tile_size
	return Vector3((x - _anchor().x + 0.5) * t, heights.height_at(Vector2(x + 0.5, y + 0.5)),
			(y - _anchor().y + 0.5) * t)


## The ground of one region as a single bent surface. Low ground is shaded darker than high
## ground, so hills and dips show from above.
func _add_hills(node_name: String, area: Rect2i) -> void:
	var t := settings.tile_size
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if map.get_tile(x, y) == MapData.Tile.VOID:
				continue
			for step in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var corner: Vector2i = Vector2i(x, y) + step
				var height := heights.corner_height(corner)
				var at := (Vector2(corner) - _anchor()) * t
				vertices.append(Vector3(at.x, height, at.y))
				normals.append(Vector3(
						heights.corner_height(corner + Vector2i.LEFT) - heights.corner_height(corner + Vector2i.RIGHT),
						2.0 * t,
						heights.corner_height(corner + Vector2i.UP) - heights.corner_height(corner + Vector2i.DOWN)).normalized())
				var shade := clampf(HILL_SHADE + height * HILL_SHADE_PER_METRE, 0.6, 1.0)
				colors.append(Color(shade, shade, shade))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_grass_material.vertex_color_use_as_albedo = true
	mesh.surface_set_material(0, _grass_material)
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	add_child(instance)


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


func _tree_trunk_mesh() -> CylinderMesh:
	return _cylinder(TRUNK_RADIUS, TRUNK_HEIGHT, TRUNK_COLOR)


func _tree_leaves_mesh() -> BoxMesh:
	return _box(Vector3.ONE * LEAVES_SIZE, LEAVES_COLOR)


## Starts redrawing tiles that change during play (chopped trees become stumps,
## planted saplings appear and grow into trees).
func watch(state: GameState) -> void:
	state.tile_changed.connect(refresh_tile)
	_watched = state
	state.underground.revealed.connect(func(_id: StringName) -> void: refresh_deposit_markers())
	state.world_cell_merged.connect(func(_cell: Vector2i) -> void: refresh_deposit_markers())
	refresh_deposit_markers()
	state.world_cell_merged.connect(_on_world_cell_merged)
	state.grove.changed.connect(refresh_grove)
	refresh_grove()
	_set_ground_target(_season_tint(state.clock), false)
	_set_frozen(state.clock.season())
	if state.clock.has_signal("season_changed"):
		state.clock.connect("season_changed", _on_season_changed)


## The grass colour of the clock's current season (the plain grass colour with no seasons).
func _season_tint(clock: GameClock) -> Color:
	var season: SeasonDef = clock.season()
	return GRASS_COLOR if season == null else season.ground_tint


## Lakes turn to ice in a freezing season.
func _set_frozen(season: SeasonDef) -> void:
	_frozen = season != null and season.freezes_water
	if _water_mesh != null:
		(_water_mesh.material as StandardMaterial3D).albedo_color = ICE_COLOR if _frozen else WATER_COLOR


func _on_season_changed(season: SeasonDef) -> void:
	_set_frozen(season)
	_set_ground_target(GRASS_COLOR if season == null else season.ground_tint, true)


## Sets the colour the grass should have; with `fade` it eases there over `season_fade_seconds`.
func _set_ground_target(color: Color, fade: bool) -> void:
	_ground_target = color
	if fade and season_fade_seconds > 0.0:
		_fade_start = ground_color()
		_fade_time = 0.0
		set_process(true)
		return
	_apply_ground_color(color)
	set_process(false)


func _process(delta: float) -> void:
	_fade_time += delta
	var amount := clampf(_fade_time / season_fade_seconds, 0.0, 1.0)
	_apply_ground_color(_fade_start.lerp(_ground_target, amount))
	if amount >= 1.0:
		set_process(false)


func _apply_ground_color(color: Color) -> void:
	if _grass_material != null:
		_grass_material.albedo_color = color


## The colour the grass has right now (used by tests).
func ground_color() -> Color:
	return GRASS_COLOR if _grass_material == null else _grass_material.albedo_color


## The colour the grass is easing towards (used by tests).
func target_ground_color() -> Color:
	return _ground_target


## Draws one tile again after it changed kind: whatever no longer belongs there is removed
## (map tree, grown tree, stump, sapling) and the drawing for the new kind is added.
func refresh_tile(cell: Vector2i) -> void:
	var tile := map.get_tile(cell.x, cell.y)
	if tile != MapData.Tile.TREE:
		_hide_map_tree(cell)
		_remove_node(_grown_trees, cell)
		_remove_node(_grove_trees, cell)
	if tile != MapData.Tile.STUMP:
		_remove_node(_stumps, cell)
	if tile != MapData.Tile.SAPLING:
		_remove_node(_saplings, cell)
	if tile != MapData.Tile.BERRY_BUSH:
		_remove_node(_full_bushes, cell)
	if tile != MapData.Tile.BERRY_BUSH_EMPTY:
		_remove_node(_empty_bushes, cell)
	if tile != MapData.Tile.CLAY and tile != MapData.Tile.SAND:
		_remove_node(_patches, cell)
	if tile != MapData.Tile.RUIN:
		_remove_node(_ruins, cell)
	match tile:
		MapData.Tile.RUIN:
			_add_ruin(cell)
		MapData.Tile.STUMP:
			_add_stump(cell)
		MapData.Tile.SAPLING:
			_add_sapling(cell)
		MapData.Tile.TREE:
			_add_grown_tree(cell)
		MapData.Tile.BERRY_BUSH:
			_add_bush(cell, true)
		MapData.Tile.BERRY_BUSH_EMPTY:
			_add_bush(cell, false)
		MapData.Tile.CLAY:
			_add_patch(cell, CLAY_COLOR)
		MapData.Tile.SAND:
			_add_patch(cell, SAND_COLOR)


## Draws the trees of the sacred grove with golden leaves instead of green ones.
func refresh_grove() -> void:
	for cell in _watched.grove.cells():
		if _grove_trees.has(cell):
			continue
		_hide_map_tree(cell)
		_remove_node(_grown_trees, cell)
		var tree := Node3D.new()
		tree.name = "GroveTree_%d_%d" % [cell.x, cell.y]
		tree.position = _tile_center(cell.x, cell.y)
		tree.add_child(_mesh_node(_tree_trunk_mesh(), TRUNK_HEIGHT / 2.0))
		tree.add_child(_mesh_node(_box(Vector3.ONE * LEAVES_SIZE, GROVE_LEAVES_COLOR), LEAVES_HEIGHT))
		add_child(tree)
		_grove_trees[cell] = tree


## True if a golden grove tree is drawn on this tile (used by tests).
func shows_grove_tree(cell: Vector2i) -> bool:
	return _grove_trees.has(cell)


## Two broken walls.
func _add_ruin(cell: Vector2i) -> void:
	if _ruins.has(cell):
		return
	var ruin := Node3D.new()
	ruin.position = _tile_center(cell.x, cell.y)
	var tall := _mesh_node(_box(Vector3(1.2, 0.9, 0.25), RUIN_COLOR), 0.45)
	tall.position.z = -0.4
	var low := _mesh_node(_box(Vector3(0.25, 0.4, 0.8), RUIN_COLOR), 0.2)
	low.position.x = -0.45
	ruin.add_child(tall)
	ruin.add_child(low)
	add_child(ruin)
	_ruins[cell] = ruin


## Hides the multimesh copy of a generated tree on this tile (if it still shows one).
func _hide_map_tree(cell: Vector2i) -> void:
	if not _tree_index.has(cell):
		return
	var hidden := Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO)
	var meshes: Array = _tree_meshes[cell]
	(meshes[0] as MultiMeshInstance3D).multimesh.set_instance_transform(_tree_index[cell], hidden)
	(meshes[1] as MultiMeshInstance3D).multimesh.set_instance_transform(_tree_index[cell], hidden)
	_tree_index.erase(cell)
	_tree_meshes.erase(cell)


## Frees the node drawn on this tile in `nodes` (stumps, saplings or grown trees), if any.
func _remove_node(nodes: Dictionary, cell: Vector2i) -> void:
	if not nodes.has(cell):
		return
	(nodes[cell] as Node).queue_free()
	nodes.erase(cell)


## A clay or sand patch: a flat coloured slab just above the grass.
func _add_patch(cell: Vector2i, color: Color) -> void:
	if _patches.has(cell):
		return
	var patch := MeshInstance3D.new()
	patch.name = "Patch_%d_%d" % [cell.x, cell.y]
	patch.mesh = _box(Vector3(settings.tile_size * 0.96, 0.04, settings.tile_size * 0.96), color)
	patch.transform = ground_transform(cell).translated(Vector3(0, 0.02, 0))
	add_child(patch)
	_patches[cell] = patch


## Draws a dark marker on every revealed deep deposit that still holds something, and removes
## the others.
func refresh_deposit_markers() -> void:
	if _watched == null:
		return
	var wanted := _watched.underground.visible_cells()
	for cell in _deposit_markers.keys():
		if not cell in wanted:
			_remove_node(_deposit_markers, cell)
	for cell in wanted:
		if _deposit_markers.has(cell):
			continue
		var marker := MeshInstance3D.new()
		PhotoMode.mark_overlay(marker)
		marker.name = "Deposit_%d_%d" % [cell.x, cell.y]
		marker.mesh = _cylinder(settings.tile_size * 0.32, 0.05, DEPOSIT_MARKER_COLOR)
		marker.position = _tile_center(cell.x, cell.y) + Vector3(0, 0.03, 0)
		add_child(marker)
		_deposit_markers[cell] = marker


## True if a deposit marker is drawn on this tile (used by tests).
func shows_deposit_marker(cell: Vector2i) -> bool:
	return _deposit_markers.has(cell)


## True if a clay or sand patch is drawn on this tile (used by tests).
func shows_patch(cell: Vector2i) -> bool:
	return _patches.has(cell)


func _add_stump(cell: Vector2i) -> void:
	if _stumps.has(cell):
		return
	var stump := MeshInstance3D.new()
	stump.name = "Stump_%d_%d" % [cell.x, cell.y]
	stump.mesh = _cylinder(STUMP_RADIUS, STUMP_HEIGHT, STUMP_COLOR)
	stump.position = _tile_center(cell.x, cell.y) + Vector3(0, STUMP_HEIGHT / 2.0, 0)
	add_child(stump)
	_stumps[cell] = stump


func _add_sapling(cell: Vector2i) -> void:
	if _saplings.has(cell):
		return
	var sapling := Node3D.new()
	sapling.name = "Sapling_%d_%d" % [cell.x, cell.y]
	sapling.position = _tile_center(cell.x, cell.y)
	var stem := _cylinder(SAPLING_TRUNK_RADIUS, SAPLING_TRUNK_HEIGHT, TRUNK_COLOR)
	var crown := _box(Vector3.ONE * SAPLING_CROWN_SIZE, SAPLING_LEAVES_COLOR)
	sapling.add_child(_mesh_node(stem, SAPLING_TRUNK_HEIGHT / 2.0))
	sapling.add_child(_mesh_node(crown, SAPLING_TRUNK_HEIGHT))
	add_child(sapling)
	_saplings[cell] = sapling


## Draws a tree that grew during play (generated trees are already in the multimeshes).
func _add_grown_tree(cell: Vector2i) -> void:
	if _tree_index.has(cell) or _grown_trees.has(cell) or _grove_trees.has(cell):
		return
	var tree := Node3D.new()
	tree.name = "GrownTree_%d_%d" % [cell.x, cell.y]
	tree.position = _tile_center(cell.x, cell.y)
	tree.add_child(_mesh_node(_tree_trunk_mesh(), TRUNK_HEIGHT / 2.0))
	tree.add_child(_mesh_node(_tree_leaves_mesh(), LEAVES_HEIGHT))
	add_child(tree)
	_grown_trees[cell] = tree


## A mesh lifted `height` above its parent's origin.
func _mesh_node(mesh: Mesh, height: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = Vector3(0, height, 0)
	return node


## True if a tree is drawn on this tile: a generated one or one grown from a sapling.
func shows_tree(cell: Vector2i) -> bool:
	return _tree_index.has(cell) or _grown_trees.has(cell) or _grove_trees.has(cell)


## True if a sapling is drawn on this tile (used by tests).
func shows_sapling(cell: Vector2i) -> bool:
	return _saplings.has(cell)


## True if a stump is drawn on this tile (used by tests).
func shows_stump(cell: Vector2i) -> bool:
	return _stumps.has(cell)


## A bush: a green lump, with red berry dots when it is full.
func _add_bush(cell: Vector2i, full: bool) -> void:
	var nodes := _full_bushes if full else _empty_bushes
	if nodes.has(cell):
		return
	var bush := Node3D.new()
	bush.name = "%s_%d_%d" % ["Bush" if full else "EmptyBush", cell.x, cell.y]
	bush.position = _tile_center(cell.x, cell.y)
	bush.add_child(_mesh_node(_box(Vector3(BUSH_SIZE, BUSH_HEIGHT, BUSH_SIZE), BUSH_COLOR), BUSH_HEIGHT / 2.0))
	if full:
		var berry := SphereMesh.new()
		berry.radius = BERRY_RADIUS
		berry.height = BERRY_RADIUS * 2.0
		berry.material = _material(BERRY_COLOR)
		for spot in [Vector2(-0.2, -0.15), Vector2(0.18, -0.2), Vector2(0.0, 0.05), Vector2(-0.15, 0.22), Vector2(0.22, 0.18)]:
			var dot := _mesh_node(berry, BUSH_HEIGHT)
			dot.position += Vector3(spot.x, 0.0, spot.y)
			bush.add_child(dot)
	add_child(bush)
	nodes[cell] = bush


## True if a bush with berries is drawn on this tile (used by tests).
func shows_bush(cell: Vector2i) -> bool:
	return _full_bushes.has(cell)


## True if a picked (plain green) bush is drawn on this tile (used by tests).
func shows_empty_bush(cell: Vector2i) -> bool:
	return _empty_bushes.has(cell)
