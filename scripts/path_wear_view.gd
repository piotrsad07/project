class_name PathWearView
extends Node3D
## Shows worn paths: a coloured, see-through tile over every grass tile that is at stage 1
## or higher (colour from its PathWearStage). The debug toggle (`debug_wear`) also writes
## each tile's footstep count above it.

const TINT_HEIGHT := 0.03
const LABEL_HEIGHT := 0.4
## Seconds between refreshes of the debug numbers.
const LABEL_REFRESH := 0.25

var _wear: PathWearSystem
var _map_view: MapView
## One tint tile per worn grass tile.
var _tints: Dictionary[Vector2i, MeshInstance3D] = {}
## One mesh per stage, shared by all tiles of that stage.
var _meshes: Dictionary[int, BoxMesh] = {}
var _labels: Dictionary[Vector2i, Label3D] = {}
var _debug_on: bool = false
var _label_timer: float = 0.0


func setup(wear: PathWearSystem, map_view: MapView) -> void:
	_wear = wear
	_map_view = map_view
	wear.stage_changed.connect(_on_stage_changed)
	# Worn tiles that exist already (a loaded game).
	for cell: Vector2i in wear.counts():
		var stage := wear.stage_at(cell)
		if stage > 0:
			_on_stage_changed(cell, 0, stage)


func _unhandled_input(event: InputEvent) -> void:
	if DebugKeys.pressed(event, &"debug_wear"):
		set_debug(not _debug_on)


func _process(delta: float) -> void:
	if not _debug_on:
		return
	_label_timer -= delta
	if _label_timer <= 0.0:
		_label_timer = LABEL_REFRESH
		_refresh_labels()


## Shows or hides the footstep numbers.
func set_debug(on: bool) -> void:
	_debug_on = on
	if on:
		_refresh_labels()
	else:
		_clear_labels()


func is_debug_on() -> bool:
	return _debug_on


## How many tinted tiles are shown.
func tint_count() -> int:
	return _tints.size()


## How many footstep numbers are shown.
func label_count() -> int:
	return _labels.size()


func _on_stage_changed(cell: Vector2i, _old_stage: int, new_stage: int) -> void:
	if new_stage == 0:
		_remove_tint(cell)
		return
	if not _tints.has(cell):
		var tile := MeshInstance3D.new()
		tile.name = "Wear_%d_%d" % [cell.x, cell.y]
		tile.transform = _map_view.ground_transform(cell).translated(Vector3(0, TINT_HEIGHT / 2.0, 0))
		add_child(tile)
		_tints[cell] = tile
	_tints[cell].mesh = _mesh_for(new_stage)


func _remove_tint(cell: Vector2i) -> void:
	if _tints.has(cell):
		_tints[cell].queue_free()
		_tints.erase(cell)


func _mesh_for(stage: int) -> BoxMesh:
	if not _meshes.has(stage):
		var mesh := BoxMesh.new()
		var t := _map_view.settings.tile_size
		mesh.size = Vector3(t, TINT_HEIGHT, t)
		var material := StandardMaterial3D.new()
		material.albedo_color = _wear.definition().stages[stage].tint
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.roughness = 1.0
		mesh.material = material
		_meshes[stage] = mesh
	return _meshes[stage]


## Brings the debug numbers up to date: one per counted tile, removed when the count is gone.
func _refresh_labels() -> void:
	var counts := _wear.counts()
	for cell in _labels.keys():
		if not counts.has(cell):
			_labels[cell].queue_free()
			_labels.erase(cell)
	for cell in counts:
		if not _labels.has(cell):
			_labels[cell] = _make_label(cell)
		_labels[cell].text = "%d" % int(counts[cell])


func _make_label(cell: Vector2i) -> Label3D:
	var label := Label3D.new()
	PhotoMode.mark_overlay(label)
	label.name = "WearCount_%d_%d" % [cell.x, cell.y]
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.pixel_size = 0.008
	label.font_size = 32
	label.outline_size = 8
	label.position = _map_view.footprint_center(cell, Vector2i.ONE) + Vector3(0, LABEL_HEIGHT, 0)
	add_child(label)
	return label


func _clear_labels() -> void:
	for label in _labels.values():
		label.queue_free()
	_labels.clear()
