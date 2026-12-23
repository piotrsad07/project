extends RefCounted
## Test helper (not a test). Fills a freshly started Main scene with a big village: finished
## buildings around the middle, goods in the storehouses and settlers with jobs. Used by
## test_speed.gd and test_panels_crowded.gd.

const SETTLERS := 100
const WORKING := 70
const NEAR := 3.0
const FAR := 18.0
const STOCK := 60
const STOCKED: Array[String] = ["wood", "stone", "berries", "bread", "meat"]
const PLAN: Dictionary[String, int] = {
	"storehouse": 3, "house": 34, "farmhouse": 6, "forager_hut": 6, "woodcutter": 5,
	"forester": 3, "hunter_lodge": 3, "quarry": 3, "well": 4, "chicken_coop": 3, "tavern": 1,
	"healers_hut": 1, "smithy": 2, "sawmill": 2,
}


static func fill(main: Node) -> void:
	var state: GameState = main.game_state
	var system: WorkerSystem = main.worker_system
	var rng := RandomNumberGenerator.new()
	rng.seed = 100
	var placed := _place_buildings(state, rng)
	_stock(main, placed)
	_settle(system)
	_give_jobs(state, system, placed)


static func _place_buildings(state: GameState, rng: RandomNumberGenerator) -> Array[PlacedBuilding]:
	var middle := Vector2i(int(state.map.width / 2.0), int(state.map.height / 2.0))
	var placed: Array[PlacedBuilding] = []
	for id in PLAN:
		var type: BuildingDef = load("res://data/buildings/%s.tres" % id)
		for i in PLAN[id]:
			var angle := rng.randf() * TAU
			var away := rng.randf_range(NEAR, FAR)
			var spot: Variant = state.find_building_spot(type, middle + Vector2i(Vector2.from_angle(angle) * away))
			if spot != null:
				placed.append(state.add_building(type, spot as Vector2i))
	return placed


static func _stock(main: Node, placed: Array[PlacedBuilding]) -> void:
	var catalog: ResourceCatalog = main.resource_catalog
	for building in placed:
		if String(building.type.id) != "storehouse":
			continue
		for resource in catalog.resources:
			if String(resource.id) in STOCKED:
				building.storage.deposit(resource, STOCK)


static func _settle(system: WorkerSystem) -> void:
	var unit: UnitDef = system.workers[0].type
	var door: Vector2i = system.workers[0].tile
	while system.workers.size() < SETTLERS:
		var home := system.house_with_free_bed(false)
		if home == null or system.spawn_worker(unit, home) == null:
			system.spawn_worker_at(unit, door)
	system.settle_homeless()


static func _give_jobs(state: GameState, system: WorkerSystem, placed: Array[PlacedBuilding]) -> void:
	var grown := system.workers.filter(func(worker: Worker) -> bool: return not worker.is_child())
	var next := 0
	for building in placed:
		for slot in building.type.worker_slots:
			if next < mini(WORKING, grown.size()) and state.execute(AssignWorkerCommand.new(grown[next], building)):
				next += 1
