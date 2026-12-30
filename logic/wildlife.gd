class_name Wildlife
extends RefCounted
## Wild animals: they wander a tile every game hour, breed, and are hunted.
## Positions live in VillageLifeState.animals.

const STEPS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]


static func populate(state: GameState, count: int, rng: RandomNumberGenerator) -> void:
	var area := state.map.rect()
	for _try in count * 20:
		if state.life.animals.size() >= count:
			return
		var cell := Vector2i(rng.randi_range(area.position.x, area.end.x - 1), rng.randi_range(area.position.y, area.end.y - 1))
		if state.is_tile_buildable(cell):
			state.life.animals.append(cell)


static func wander(state: GameState, rng: RandomNumberGenerator, wilds: WildsDef = null) -> void:
	var haunts := _haunts(state, wilds)
	for i in state.life.animals.size():
		var here := state.life.animals[i]
		var next := here + STEPS[rng.randi() % STEPS.size()]
		if not haunts.is_empty() and rng.randf() < wilds.drift_chance:
			next = _step_towards(state, here, haunts, wilds.drift_reach)
		if state.is_tile_buildable(next):
			state.life.animals[i] = next


static func breed(state: GameState, def: LifeDef, rng: RandomNumberGenerator) -> void:
	var animals := state.life.animals
	var season := state.clock.season()
	if def.wilds != null and season != null and def.wilds.barren_seasons.has(season.id):
		return
	if not state.nature.herds_away() and animals.size() >= 2 and animals.size() < def.animal_cap and rng.randf() < def.animal_breed_chance:
		animals.append(animals[rng.randi() % animals.size()])


## Takes one animal from the building's work area. False if there is none.
static func hunt_in(state: GameState, building: PlacedBuilding) -> bool:
	for i in state.life.animals.size():
		if building.is_in_work_area(state.life.animals[i]):
			state.life.animals.remove_at(i)
			state.nature.hunted += 1.0
			return true
	return false


## Takes one animal within `radius` tiles of `from`. False if there is none.
static func hunt(state: GameState, from: Vector2i, radius: int) -> bool:
	for i in state.life.animals.size():
		if Vector2(state.life.animals[i] - from).length() <= radius:
			state.life.animals.remove_at(i)
			state.nature.hunted += 1.0
			return true
	return false


## The terrain the game is drawn to this season (empty = it just wanders).
static func _haunts(state: GameState, wilds: WildsDef) -> Array[MapData.Tile]:
	var season := state.clock.season()
	var result: Array[MapData.Tile] = []
	if wilds == null or season == null:
		return result
	if wilds.water_seasons.has(season.id):
		result.append(MapData.Tile.WATER)
	elif wilds.forest_seasons.has(season.id):
		result.append(MapData.Tile.TREE)
	return result


## One step from `from` towards the closest of those tiles in reach; `from` if it is already
## beside one or there is none.
static func _step_towards(state: GameState, from: Vector2i, haunts: Array[MapData.Tile], reach: int) -> Vector2i:
	var best := Vector2i.ZERO
	var closest := reach * 2 + 1
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			var distance := absi(x) + absi(y)
			var cell := from + Vector2i(x, y)
			if distance < closest and state.is_on_map(cell) and haunts.has(state.map.get_tile(cell.x, cell.y)):
				best = Vector2i(x, y)
				closest = distance
	if closest <= 1 or closest > reach * 2:
		return from
	return from + (Vector2i(signi(best.x), 0) if absi(best.x) >= absi(best.y) else Vector2i(0, signi(best.y)))
