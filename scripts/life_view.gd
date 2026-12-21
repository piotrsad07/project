class_name LifeView
extends Node3D
## Draws wild animals, cats and dogs as small boxes, and the names of places.

const ANIMAL_COLOR := Color(0.6, 0.45, 0.25)
const CAT_COLOR := Color(0.2, 0.2, 0.22)
const DOG_COLOR := Color(0.85, 0.75, 0.55)

var _state: GameState
var _map_view: MapView
var _animals: Array[MeshInstance3D] = []
var _cats: Array[MeshInstance3D] = []
var _dogs: Array[MeshInstance3D] = []
var _labels: Array[Label3D] = []


func setup(state: GameState, map_view: MapView) -> void:
	_state = state
	_map_view = map_view


func _process(_delta: float) -> void:
	if _state == null:
		return
	var life := _state.life
	_fit(_animals, life.animals.size(), Vector3(0.7, 0.5, 0.4), ANIMAL_COLOR)
	for i in life.animals.size():
		_animals[i].position = _map_view.footprint_center(life.animals[i], Vector2i.ONE) + Vector3(0, 0.25, 0)
	_place_pets(_cats, life.cats, Vector3(0.35, 0.25, 0.2), CAT_COLOR, 0)
	_place_pets(_dogs, life.dogs, Vector3(0.5, 0.35, 0.25), DOG_COLOR, 1)
	_place_labels()


## Pets sit by the doors of warehouses (cats) and hunter's lodges (dogs).
func _place_pets(pets: Array[MeshInstance3D], count: int, size: Vector3, color: Color, kind: int) -> void:
	var homes := _state.buildings.filter(func(b: PlacedBuilding) -> bool:
		return b.is_warehouse() if kind == 0 else b.type.hunts)
	_fit(pets, count if not homes.is_empty() else 0, size, color)
	for i in pets.size():
		var home: PlacedBuilding = homes[i % homes.size()]
		pets[i].position = _map_view.footprint_center(home.entrance_cell(), Vector2i.ONE) \
				+ Vector3(0.45 - 0.3 * i, size.y / 2.0, 0.3)


func _place_labels() -> void:
	var cells := _state.life.places.keys()
	while _labels.size() < cells.size():
		var label := Label3D.new()
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.pixel_size = 0.02
		label.outline_size = 8
		label.no_depth_test = true
		add_child(label)
		_labels.append(label)
	for i in _labels.size():
		_labels[i].visible = i < cells.size()
		if i < cells.size():
			_labels[i].text = _state.life.places[cells[i]]
			_labels[i].position = _map_view.footprint_center(cells[i], Vector2i.ONE) + Vector3(0, 2.0, 0)


## Makes the pool hold exactly `count` boxes.
func _fit(pool: Array[MeshInstance3D], count: int, size: Vector3, color: Color) -> void:
	while pool.size() > count:
		pool.pop_back().queue_free()
	while pool.size() < count:
		var mesh := BoxMesh.new()
		mesh.size = size
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		mesh.material = material
		var node := MeshInstance3D.new()
		node.mesh = mesh
		add_child(node)
		pool.append(node)
