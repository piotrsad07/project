class_name RoadsView
extends Node3D
## Draws a flat coloured tile for every road in the game state.

const ROAD_HEIGHT := 0.05

var _map_view: MapView
## One mesh per road type, shared by all tiles of that type.
var _meshes: Dictionary[RoadDef, BoxMesh] = {}


func setup(state: GameState, map_view: MapView) -> void:
	_map_view = map_view
	state.road_placed.connect(_on_road_placed)
	# Roads that exist already (a loaded game).
	var area := state.map.rect()
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var road := state.road_at(Vector2i(x, y))
			if road != null:
				_on_road_placed(Vector2i(x, y), road)


func _on_road_placed(cell: Vector2i, road: RoadDef) -> void:
	var tile := MeshInstance3D.new()
	tile.name = "Road_%d_%d" % [cell.x, cell.y]
	tile.mesh = _mesh_for(road)
	tile.position = _map_view.footprint_center(cell, Vector2i.ONE) + Vector3(0, ROAD_HEIGHT / 2.0, 0)
	add_child(tile)


func _mesh_for(road: RoadDef) -> BoxMesh:
	if not _meshes.has(road):
		var mesh := BoxMesh.new()
		var t := _map_view.settings.tile_size
		mesh.size = Vector3(t, ROAD_HEIGHT, t)
		var material := StandardMaterial3D.new()
		material.albedo_color = road.color
		material.roughness = 0.95
		mesh.material = material
		_meshes[road] = mesh
	return _meshes[road]
