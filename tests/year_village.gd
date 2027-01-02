extends RefCounted
## Test helper (not a test). The real Main scene, so every feature is wired exactly as in the
## game, played by a scripted player through the same commands a person uses. Used by
## test_full_year.gd and measure_year_balance.gd. Main's own _process is switched off and the
## clock is stepped here, so a year takes minutes and no scroll ever pauses it.

const REAL_DT := 0.05
const SEASONS: Array[String] = ["spring", "summer", "autumn", "winter"]
const BIG_FIELD := Vector2i(6, 4)
const SMALL_FIELD := Vector2i(4, 3)
const MAX_SPOT_RADIUS := 40
const STUCK_LIMIT := 60.0       ## seconds on one unchanged task before it counts as stuck
const HUNGRY_LIMIT := 60.0      ## seconds hungry while food is stored
const POPULATION_CAP := 14
const PLENTY_OF_WOOD := 100

## Buildings in the order the scripted player wants them.
const BASE_PLAN: Array[String] = [
	"storehouse", "forager_hut", "woodcutter", "healers_hut", "house", "forester", "farmhouse", "quarry", "house",
	"hunter_lodge", "well", "farmhouse", "forager_hut", "chicken_coop", "house",
	"smithy", "tavern", "woodcutter", "well", "house",
]
## Who to staff first. Each entry is one worker. The healer comes early: without one, many die.
const BASE_STAFF: Array[String] = [
	"woodcutter", "forager_hut", "healers_hut", "farmhouse", "forester", "hunter_lodge", "farmhouse",
	"forager_hut", "quarry", "farmhouse", "chicken_coop", "storehouse", "farmhouse",
	"forager_hut", "woodcutter", "smithy", "woodcutter", "quarry",
]

var main: Node
var state: GameState
var system: WorkerSystem
var bread := false          ## research milling and baking, build a mill and a bakery
var careful := true         ## build wells and a healer
var rotates := false        ## change crops and rest fields when the soil tires
var time := 0.0

var stuck_reports: Array[String] = []
var hungry_reports: Array[String] = []
## One dictionary per season, in order.
var seasons: Array[Dictionary] = []
var feast_report := ""

var _plan: Array[String] = []
var _staff: Array[String] = []
var _next := 0
var _hour := -1
var _day := -1
var _track: Dictionary = {}
var _feast: FeastService
var _resources: ResourceCatalog = load("res://data/resource_catalog.tres")
var _hunger: HungerDef = load("res://data/hunger.tres")
var _seed := 0
var _saves: Dictionary = {}


func start(tree: SceneTree, map_seed: int, with_bread: bool, is_careful: bool) -> void:
	_seed = map_seed
	_keep_saves()
	seed(map_seed)
	WorkerProfiles.neutral_stats = true   # random traits would make runs differ
	bread = with_bread
	careful = is_careful
	main = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	main.process_mode = Node.PROCESS_MODE_DISABLED
	var view: MapView = main.get_node("MapView")
	var settings := view.settings.duplicate() as MapSettings
	settings.map_seed = map_seed
	view.settings = settings
	tree.root.add_child(main)
	await tree.process_frame
	state = main.game_state
	system = main.worker_system
	_feast = FeastService.new(main.feast_def, main.hunger_def, _resources, system)
	_seed_dice()
	_plan.assign(BASE_PLAN)
	_staff.assign(BASE_STAFF)
	if bread:
		# Study counts as done: a scholar would need a season or more before the mill opens.
		state.research.done.append_array([&"milling", &"baking"])
		# After the quarry and the next house: the starting stone only covers the storehouse, and
		# a bigger village has a settler to spare for the quarry.
		var after_house := _plan.find("house", _plan.find("quarry")) + 1
		_plan.insert(after_house, "bakery")
		_plan.insert(after_house, "mill")
		# The quarry is staffed right after the first farmer, or the mill would wait for stone.
		var after_first_farmer := _staff.find("farmhouse") + 1
		_staff.insert(after_first_farmer, "bakery")
		_staff.insert(after_first_farmer, "mill")
		_staff.erase("quarry")
		_staff.insert(after_first_farmer, "quarry")
	if not careful:
		_plan = _plan.filter(func(id: String) -> bool: return id != "well" and id != "healers_hut")
	system.fire.building_burned.connect(func(where: PlacedBuilding) -> void: _count("burned", where.display_name))
	system.fire.fire_started.connect(func(_where: PlacedBuilding, _spread: bool) -> void: _add("fires", 1))
	main.illness.died.connect(func(_who: Worker, _line: String) -> void: _add("deaths", 1))
	main.illness.fell_ill.connect(func(_who: Worker, _first: bool) -> void: _add("ill", 1))
	main.population.newcomer_arrived.connect(func(_who: Worker) -> void: _add("arrived", 1))
	main.population.child_born.connect(func(_who: Worker, _m: Worker, _f: Worker) -> void: _add("born", 1))
	_open_season()


func close() -> void:
	main.free()
	_restore_saves()


## A year of play must leave the real saved games as they were, even if the game saves by itself.
func _keep_saves() -> void:
	DirAccess.make_dir_recursive_absolute(SaveSlots.DIR)
	for file_name in DirAccess.get_files_at(SaveSlots.DIR):
		_saves[file_name] = FileAccess.get_file_as_bytes(SaveSlots.DIR.path_join(file_name))


func _restore_saves() -> void:
	for file_name in DirAccess.get_files_at(SaveSlots.DIR):
		if not _saves.has(file_name):
			DirAccess.remove_absolute(SaveSlots.DIR.path_join(file_name))
	for file_name: String in _saves:
		var file := FileAccess.open(SaveSlots.DIR.path_join(file_name), FileAccess.WRITE)
		file.store_buffer(_saves[file_name])


func _seed_dice() -> void:
	var holders: Array = [main.population, main.illness, main.social, system.life, system.fire,
			system.herds, state.letters,
			system.routine, system.names, system.production]
	for i in holders.size():
		if "rng" in holders[i]:
			holders[i].rng.seed = _seed * 31 + i


## Plays until the clock has run `hours` more game hours.
func play(hours: float) -> void:
	var clock := state.clock
	clock.set_speed(1)
	var target := clock.total_hours + hours
	while clock.total_hours < target - 0.0001:
		for step in clock.sim_steps(clock.advance(REAL_DT)):
			main.simulate(step)
			time += step
			_observe()
		if int(clock.total_hours) != _hour:
			_hour = int(clock.total_hours)
			_every_hour()


# --- the scripted player ---------------------------------------------------

func _every_hour() -> void:
	_answer_letter()
	_welcome_stranger()
	_hold_feast()
	_build()
	_fields()
	if rotates:
		_rotate_crops()
	_move_work_areas()
	_assign()
	_record_hour()


func _answer_letter() -> void:
	state.letters.update(state.clock)
	var letter := state.letters.waiting()
	if letter == null:
		return
	# The last answer is usually the free one; try from the first and take what is allowed.
	# Neighbours asking for goods get nothing while the village still needs them to build.
	var first := letter.choices.size() - 1 if letter.id == NeighbourAid.LETTER and _next < _plan.size() else 0
	for i in range(first, letter.choices.size()):
		if state.execute(main.popups.answer_command(i)):
			_add("letters", 1)
			return


func _welcome_stranger() -> void:
	if state.stranger != null:
		state.execute(WelcomeStrangerCommand.new(system))


func _hold_feast() -> void:
	if not _feast.can_hold(state):
		return
	var before := _meals()
	var needed := _feast.meals_needed()
	if state.execute(HoldFeastCommand.new(_feast)):
		feast_report = "day %d: %.0f meals for %d settlers, %.0f meals stored before" % [
				state.clock.day(), needed, system.workers.size(), before]


func _build() -> void:
	if not state.stockpile.sites().is_empty():
		return
	var needs_house := _adults() < POPULATION_CAP and system.house_with_free_bed(false) == null \
			and _finished("house") >= 2
	if needs_house and _place("house"):
		return
	if _next >= _plan.size():
		return
	var type := _type(_plan[_next])
	if state.research.lock_for(type) != null or state.ranks.lock_for(type) != null:
		_plan.append(_plan.pop_at(_next))   # come back to it when it is researched
		return
	if _place(_plan[_next]):
		_next += 1


## A woodcutter that has felled everything around it gets its work area moved to the nearest
## trees it can still reach.
func _move_work_areas() -> void:
	for building in state.buildings:
		if String(building.type.id) != "woodcutter" or building.status != "No trees":
			continue
		var tree := _nearest_tile(MapData.Tile.TREE, building.grid_position)
		for size: int in [9, 5, 3]:
			var rect := Rect2i(tree - Vector2i(int(size / 2.0), int(size / 2.0)), Vector2i(size, size))
			if state.execute(SetWorkAreaCommand.new(building, rect)):
				_add("work_area_moved", 1)
				break


## Once a quarter of a farm's tiles are tired: wheat and turnips swap, and tired turnip
## fields rest through autumn, when no wheat could be sown anyway.
func _rotate_crops() -> void:
	var wheat: CropDef = load("res://data/crops/wheat.tres")
	var turnip: CropDef = load("res://data/crops/turnip.tres")
	for building in state.buildings:
		var work := building.type.work as FarmWork
		if work == null or building.is_under_construction():
			continue
		var autumn := state.clock.season().id == &"autumn"
		if building.fields_resting:
			if not autumn:
				state.execute(SetCropCommand.new(building, wheat))
			continue
		var cells := state.fields.cells_of(building)
		var tired := cells.filter(func(cell: Vector2i) -> bool:
			return state.fields.is_tired(cell) and state.fields.tired_crop(cell) == work.crop_for(building).id)
		if cells.is_empty() or tired.size() * 4 < cells.size():
			continue
		var next: CropDef = turnip if work.crop_for(building) == wheat else wheat
		if autumn and work.crop_for(building) == turnip:
			next = null
		if state.execute(SetCropCommand.new(building, next)):
			_add("crop_changes", 1)


func _fields() -> void:
	for building in state.buildings:
		if building.type.max_field_distance <= 0 or building.is_under_construction() \
				or not state.fields.cells_of(building).is_empty():
			continue
		for size: Vector2i in [BIG_FIELD, SMALL_FIELD]:
			if _plow(building, size):
				break


func _plow(building: PlacedBuilding, size: Vector2i) -> bool:
	for radius in range(1, 10):
		for dy in range(-radius - 3, radius + 4):
			for dx in range(-radius - 3, radius + 4):
				var rect := Rect2i(building.grid_position + Vector2i(dx, dy), size)
				if state.fields.is_rect_in_reach(building, rect) \
						and state.fields.cells_to_add(building, rect).size() == size.x * size.y \
						and state.execute(PlaceFieldCommand.new(building, rect)):
					return true
	return false


## The first jobs on the list that have a finished building get the settlers, all but one (two
## in a bigger village), who haul and build. A newly built, more important workplace takes a
## settler from a less important one.
func _assign() -> void:
	var adults := _adults()
	var jobs := adults - (1 if adults <= 5 else 2)
	var wanted: Dictionary = {}
	var enough_wood := total("wood") >= PLENTY_OF_WOOD
	for id in _staff:
		if enough_wood and (id == "woodcutter" or id == "forester"):
			continue   # the hands are better used on food
		if jobs <= 0:
			break
		var slots := 0
		for building in state.buildings:
			if String(building.type.id) == id and not building.is_under_construction():
				slots += building.type.worker_slots
		if int(wanted.get(id, 0)) < slots:
			wanted[id] = int(wanted.get(id, 0)) + 1
			jobs -= 1
	var have: Dictionary = {}
	for worker in system.workers:
		var at := state.workplace_of(worker)
		if at == null:
			continue
		var id := String(at.type.id)
		if int(have.get(id, 0)) < int(wanted.get(id, 0)):
			have[id] = int(have.get(id, 0)) + 1
		else:
			state.execute(UnassignWorkerCommand.new(worker))
	for id: String in wanted:
		for i in int(wanted[id]) - int(have.get(id, 0)):
			_assign_one(id)


func _assign_one(id: String) -> void:
	for worker in system.workers:
		if worker.is_child() or worker.workplace != null:
			continue
		for building in state.buildings:
			if String(building.type.id) == id and state.execute(AssignWorkerCommand.new(worker, building)):
				return


func _place(id: String) -> bool:
	var type := _type(id)
	if not state.can_afford(type) or state.research.lock_for(type) != null or _would_burn_the_winter(type):
		return false
	var anchor := _anchor_for(id)
	for radius in range(0, MAX_SPOT_RADIUS):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius:
					continue
				var corner := anchor + Vector2i(dx, dy)
				if not state.can_place(type, corner) or not _has_room(type, corner):
					continue
				var command := PlaceBuildingCommand.new(type, corner)
				if not state.execute(command):
					continue
				if _all_doors_reachable():
					return true
				state.execute(DemolishBuildingCommand.new(command.site.grid_position))
	return false


## A sensible player in autumn and winter keeps one winter of firewood back.
func _would_burn_the_winter(type: BuildingDef) -> bool:
	var season := String(state.clock.season().id)
	if season != "autumn" and season != "winter":
		return false
	var wood: ResourceDef = load("res://data/resources/wood.tres")
	var fuel := 0
	for building in state.buildings:
		if building.type.is_house():
			fuel += building.type.heat_per_day * state.clock.season().length_days
	return type.cost.get(wood, 0) > 0 and total("wood") - type.cost[wood] < fuel


## The new footprint can itself cut a route (between bushes or along water), so look afterwards.
func _all_doors_reachable() -> bool:
	for building in state.buildings:
		if not building.type.is_pile and main.pathfinding.find_path(_pile_door(), building.entrance_cell()).is_empty():
			return false
	return true


## One free tile around every building, and nothing on the doorstep.
func _has_room(type: BuildingDef, corner: Vector2i) -> bool:
	for y in range(-1, type.footprint.y + 1):
		for x in range(-1, type.footprint.x + 1):
			if state.building_at(corner + Vector2i(x, y)) != null:
				return false
	return state.building_at(corner + type.entrance_offset) == null \
			and main.pathfinding.is_walkable(corner + type.entrance_offset)


func _anchor_for(id: String) -> Vector2i:
	var middle := _pile_door()
	match id:
		"woodcutter", "forester":
			return _nearest_tile(MapData.Tile.TREE, middle)
		"forager_hut":
			return _nearest_tile(MapData.Tile.BERRY_BUSH, middle)
		"farmhouse", "chicken_coop":
			return middle + Vector2i(8, 4)
	return middle


func _nearest_tile(tile: MapData.Tile, from: Vector2i) -> Vector2i:
	var best := from
	var best_distance := 1 << 30
	var area := state.map.rect()
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if state.map.get_tile(x, y) != tile:
				continue
			var distance := absi(x - from.x) + absi(y - from.y)
			if distance < best_distance:
				best_distance = distance
				best = Vector2i(x, y)
	return best


func _pile_door() -> Vector2i:
	for building in state.buildings:
		if building.type.is_warehouse and not building.is_under_construction():
			return building.entrance_cell()
	return state.buildings[0].entrance_cell()


func _type(id: String) -> BuildingDef:
	return load("res://data/buildings/%s.tres" % id)




func _finished(id: String) -> int:
	return state.buildings.filter(func(b: PlacedBuilding) -> bool:
		return String(b.type.id) == id and not b.is_under_construction()).size()


func _adults() -> int:
	return system.workers.filter(func(w: Worker) -> bool: return not w.is_child()).size()


# --- watching ---------------------------------------------------------------

func total(id: String) -> int:
	return state.stockpile.total(load("res://data/resources/%s.tres" % id))


func _meals() -> float:
	return main.settlement_summary.food_meals()


func _food_stored() -> bool:
	for resource in _resources.resources:
		if resource.food_value > 0.0 and state.stockpile.total(resource) > 0:
			return true
	return false


## Evenings and nights: settlers at home neither work nor get up to eat.
func _off_duty() -> bool:
	return system.routine != null and system.routine.is_off_duty()


func _observe() -> void:
	var food := _food_stored()
	for worker in system.workers:
		var id := worker.settler_id
		var entry: Dictionary = _track.get(id, {"sig": "", "since": time, "hungry": -1.0})
		var signature := "%d|%s|%.2f|%d|%s" % [worker.state, str(worker.tile), worker.chop_progress,
				worker.carried_amount, str(worker.task.get_instance_id()) if worker.task != null else ""]
		var waiting: bool = worker.state == Worker.State.IDLE or worker.state == Worker.State.AT_WORKPLACE \
				or worker.environment_multiplier <= 0.0 or _off_duty()
		if waiting or signature != entry["sig"]:
			entry["sig"] = signature
			entry["since"] = time
		elif time - float(entry["since"]) > STUCK_LIMIT:
			stuck_reports.append("%s, state %d at %s, day %d" % [worker.display_name, worker.state, str(worker.tile), state.clock.day()])
			entry["since"] = INF
		if worker.hunger >= _hunger.eat_below or not food or _off_duty():
			entry["hungry"] = -1.0
		elif float(entry["hungry"]) < 0.0:
			entry["hungry"] = time
		elif time - float(entry["hungry"]) > HUNGRY_LIMIT:
			hungry_reports.append("%s, hunger %.0f, day %d" % [worker.display_name, worker.hunger, state.clock.day()])
			entry["hungry"] = INF
		_track[id] = entry


func _open_season() -> void:
	seasons.append({"name": String(state.clock.season().id), "meals_start": _meals(),
			"wood_start": total("wood"), "settlers": system.workers.size(), "min_meals": _meals(),
			"starving_hours": 0, "cold_house_days": 0, "fuel_need": 0, "cold_settler_hours": 0})


func _record_hour() -> void:
	var season := seasons.back() as Dictionary
	season["min_meals"] = minf(season["min_meals"], _meals())
	season["meals_end"] = _meals()
	season["wood_end"] = total("wood")
	season["settlers_end"] = system.workers.size()
	for worker in system.workers:
		if worker.hunger <= 0.0:
			season["starving_hours"] += 1
		if worker.is_cold:
			season["cold_settler_hours"] += 1
	if state.clock.day() != _day:
		_day = state.clock.day()
		if state.clock.season().needs_heating:
			for building in state.buildings:
				if building.type.is_house() and not building.is_under_construction() \
						and not system.workers_of(building).is_empty():
					season["fuel_need"] += building.type.heat_per_day
					if building.is_cold:
						season["cold_house_days"] += 1
	if String(state.clock.season().id) != season["name"]:
		_open_season()


func _add(key: String, amount: int) -> void:
	var season := seasons.back() as Dictionary
	season[key] = int(season.get(key, 0)) + amount


func _count(key: String, what: String) -> void:
	var season := seasons.back() as Dictionary
	season[key] = str(season.get(key, "")) + what + "; "


func summary() -> String:
	var lines: PackedStringArray = []
	for season in seasons:
		lines.append("  %-6s settlers %d>%d, meals %.0f>%.0f (low %.0f), wood %d>%d, fuel need %d, cold house-days %d, starving settler-hours %d, ill %d, died %d, fires %d, born %d, arrived %d%s" % [
				season["name"], season["settlers"], season.get("settlers_end", 0), season["meals_start"],
				season.get("meals_end", 0.0), season["min_meals"], season["wood_start"], season.get("wood_end", 0),
				season["fuel_need"], season["cold_house_days"], season["starving_hours"],
				season.get("ill", 0), season.get("deaths", 0), season.get("fires", 0), season.get("born", 0),
				season.get("arrived", 0), ", burned " + str(season["burned"]) if season.has("burned") else ""])
	var goods: PackedStringArray = []
	for resource in _resources.resources:
		if state.stockpile.total(resource) > 0:
			goods.append("%s %d" % [resource.id, state.stockpile.total(resource)])
	lines.append("  stored at end: %s" % ", ".join(goods))
	var buildings: Dictionary = {}
	for building in state.buildings:
		buildings[String(building.type.id)] = int(buildings.get(String(building.type.id), 0)) + 1
	lines.append("  buildings: %s" % str(buildings))
	lines.append("  feast: %s" % (feast_report if feast_report != "" else "not held"))
	return "\n".join(lines)
