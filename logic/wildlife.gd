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


static func wander(state: GameState, rng: RandomNumberGenerator) -> void:
	for i in state.life.animals.size():
		var next := state.life.animals[i] + STEPS[rng.randi() % STEPS.size()]
		if state.is_tile_buildable(next):
			state.life.animals[i] = next


static func breed(state: GameState, def: LifeDef, rng: RandomNumberGenerator) -> void:
	var animals := state.life.animals
	if animals.size() >= 2 and animals.size() < def.animal_cap and rng.randf() < def.animal_breed_chance:
		animals.append(animals[rng.randi() % animals.size()])


## Takes one animal from the building's work area. False if there is none.
static func hunt_in(state: GameState, building: PlacedBuilding) -> bool:
	for i in state.life.animals.size():
		if building.is_in_work_area(state.life.animals[i]):
			state.life.animals.remove_at(i)
			return true
	return false


## Takes one animal within `radius` tiles of `from`. False if there is none.
static func hunt(state: GameState, from: Vector2i, radius: int) -> bool:
	for i in state.life.animals.size():
		if Vector2(state.life.animals[i] - from).length() <= radius:
			state.life.animals.remove_at(i)
			return true
	return false
