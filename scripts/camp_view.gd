class_name CampView
extends Node3D
## The bandit camp on the map: tents, the chest and the leader's name. The bandits themselves
## are drawn by RaiderView once the fight starts.

const TENT_COLOR := Color(0.45, 0.3, 0.2)
const CHEST_COLOR := Color(0.85, 0.65, 0.15)
const TENTS: Array[Vector2i] = [Vector2i(-2, -1), Vector2i(2, -1), Vector2i(0, 2)]

var _camps: CampSystem
var _map_view: MapView
var _shown := BanditState.NO_CAMP
var _label: Label3D


func setup(camps: CampSystem, map_view: MapView) -> void:
	_camps = camps
	_map_view = map_view
	_process(0.0)


func _process(_delta: float) -> void:
	var bandits := _camps.bandits()
	if bandits.camp != _shown:
		_shown = bandits.camp
		_build()
	if _label != null:
		_label.text = "%s's camp\n%d bandits" % [bandits.leader, bandits.garrison.size()]


func _build() -> void:
	for child in get_children():
		child.queue_free()
	_label = null
	if _shown == BanditState.NO_CAMP:
		return
	var tile := _map_view.settings.tile_size
	for offset in TENTS:
		var tent := PrismMesh.new()
		tent.size = Vector3(1.6, 0.9, 1.4) * tile
		_add(tent, TENT_COLOR, _shown + offset, 0.45 * tile)
	var chest := BoxMesh.new()
	chest.size = Vector3(0.6, 0.4, 0.4) * tile
	_add(chest, CHEST_COLOR, _shown, 0.2 * tile)
	_label = Label3D.new()
	PhotoMode.mark_overlay(_label)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.pixel_size = 0.01
	_label.position = _map_view.footprint_center(_shown, Vector2i.ONE) + Vector3(0.0, 1.8 * tile, 0.0)
	add_child(_label)


func _add(mesh: PrimitiveMesh, color: Color, cell: Vector2i, lift: float) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = _map_view.footprint_center(cell, Vector2i.ONE) + Vector3(0.0, lift, 0.0)
	add_child(node)
