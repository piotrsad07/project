class_name LifeView
extends Node3D
## Draws wild animals, cats and dogs as small boxes, lit lamps, and the names of places.

const ANIMAL_COLOR := Color(0.6, 0.45, 0.25)
const CAT_COLOR := Color(0.2, 0.2, 0.22)
const DOG_COLOR := Color(0.85, 0.75, 0.55)
const LAMP_COLOR := Color(1.0, 0.75, 0.3)

## Set by Main: finds the settler the dog follows.
var system: WorkerSystem

var _state: GameState
var _map_view: MapView
var _animals: Array[MeshInstance3D] = []
var _cats: Array[MeshInstance3D] = []
var _dogs: Array[MeshInstance3D] = []
var _flames: Array[MeshInstance3D] = []
var _labels: Array[Label3D] = []
## One pool of boxes per kind of farm animal.
var _farm_animals: Dictionary[AnimalDef, Array] = {}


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
	_follow_friend()
	_place_flames()
	_place_labels()
	_place_herds()


## Farm animals stand on their pens, where Herd.spots says.
func _place_herds() -> void:
	var spots: Dictionary[AnimalDef, Array] = {}
	for def in _farm_animals:
		spots[def] = []
	for building in _state.buildings:
		if building.herd == null or building.is_under_construction():
			continue
		var def := building.herd.type
		if not spots.has(def):
			spots[def] = []
		var out := 0
		for rider in building.herd.riders:
			if not rider.is_indoors():
				out += 1
				spots[def].append(_world_spot(Herd.ridden_spot(rider), def.size.y / 2.0))
		for spot in Herd.spots(building, building.herd.count - out):
			spots[def].append(_world_spot(spot, building.type.height + def.size.y / 2.0))
	for def in spots:
		if not _farm_animals.has(def):
			_farm_animals[def] = [] as Array[MeshInstance3D]
		var pool: Array[MeshInstance3D] = _farm_animals[def]
		_fit(pool, spots[def].size(), def.size, def.color)
		for i in pool.size():
			pool[i].position = spots[def][i]


## A position in tile units as a point in the world, `lift` above the ground.
func _world_spot(spot: Vector2, lift: float) -> Vector3:
	var cell := Vector2i(floori(spot.x), floori(spot.y))
	var shift := (spot - Worker.tile_centre(cell)) * _map_view.settings.tile_size
	return _map_view.footprint_center(cell, Vector2i.ONE) + Vector3(shift.x, lift, shift.y)


## Pets sit by the doors of warehouses (cats) and hunter's lodges (dogs).
func _place_pets(pets: Array[MeshInstance3D], count: int, size: Vector3, color: Color, kind: int) -> void:
	var homes := _state.buildings.filter(func(b: PlacedBuilding) -> bool:
		return b.is_warehouse() if kind == 0 else b.type.hunts)
	_fit(pets, count if not homes.is_empty() else 0, size, color)
	for i in pets.size():
		var home: PlacedBuilding = homes[i % homes.size()]
		pets[i].position = _map_view.footprint_center(home.entrance_cell(), Vector2i.ONE) \
				+ Vector3(0.45 - 0.3 * i, size.y / 2.0, 0.3)


## The first dog walks beside its settler while they are outdoors.
func _follow_friend() -> void:
	if system == null or _state.life.dogs <= 0:
		return
	var friend := system.worker_by_id(_state.life.dog_friend)
	if friend == null or friend.is_indoors():
		return
	if _dogs.is_empty():
		_fit(_dogs, 1, Vector3(0.5, 0.35, 0.25), DOG_COLOR)
	_dogs[0].position = _map_view.footprint_center(friend.tile, Vector2i.ONE) + Vector3(0.45, 0.18, 0.3)


func _place_flames() -> void:
	var candles: CandleDef = _state.rules.candles if _state.rules != null else null
	var lit: Array[PlacedBuilding] = []
	if candles != null and candles.is_lit_in(_state.clock.season()):
		lit.assign(_state.buildings.filter(func(b: PlacedBuilding) -> bool: return b.type.is_lamp and b.candle_days > 0))
	_fit(_flames, lit.size(), Vector3(0.34, 0.16, 0.34), LAMP_COLOR)
	for i in lit.size():
		var material := (_flames[i].mesh as BoxMesh).material as StandardMaterial3D
		material.emission_enabled = true
		material.emission = LAMP_COLOR
		_flames[i].position = _map_view.footprint_center(lit[i].grid_position, Vector2i.ONE) \
				+ Vector3(0, lit[i].type.height + 0.11, 0)


func _place_labels() -> void:
	var cells := _state.life.places.keys()
	while _labels.size() < cells.size():
		var label := Label3D.new()
		PhotoMode.mark_overlay(label)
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
