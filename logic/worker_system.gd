class_name WorkerSystem
extends RefCounted
## Runs the work side of the game: producing goods, posting jobs, spawning workers
## from houses and keeping them busy. Call tick() every frame with the time passed.
## Create the PathfindingService BEFORE this, so it has already updated its tiles when
## a building or road is placed and this class reacts to it.

## Sent when a settler dies.
signal worker_removed(worker: Worker)
## Sent when a house has spawned a worker.
signal worker_spawned(worker: Worker)
## Sent when a worker reaches a new level in a skill by working (not when a save loads).
signal worker_levelled_up(worker: Worker, skill: SkillDef, level: int)

## Gives workers inside their workplace work from its BuildingDef.work behaviour; its `trees` knows the trees.
var workplaces: WorkplaceSystem
## Where footsteps are counted (optional). Set it after creating both systems.
var wear: PathWearSystem = null

## Seconds between looking for goods to haul.
const PLAN_INTERVAL := 1.0
## Seconds between idle workers looking for a job.
const CLAIM_INTERVAL := 0.5
## Seconds to wait between two stuck-rescues of the same worker, so a broken state can't repeat every frame.
const RESCUE_COOLDOWN := 0.5

## Goods per haul job. Workers that can't carry this much won't claim it.
var job_size: int = 10
var board: JobBoard = JobBoard.new()
## Animals, food rot, wishes and the rest of village life.
var life: VillageLife
## Every settler's mood (does nothing without GameRulesDef.happiness).
var happiness: HappinessSystem
## Candles in the houses.
var candles: CandleSystem
## Fires and the bucket carriers.
var fire: FireSystem
## Pens and their animals.
var herds: HerdSystem
## Dog, fears, debts, lamps and watch.
var hearts: VillageHearts
## Surnames, couples and relatives.
var family: FamilySystem
## Set by LifeStories (null without one).
var stories_heroes: HeroSystem
var guards: GuardSystem
## Godparents, house memory, heirlooms and weddings.
var ties: FamilyTies
## Place names, renown, midsummer contests and the village writer.
var legacy: VillageLegacy
## Names earned by work.
var earned: EarnedNames
var workers: Array[Worker] = []
## The number the next new settler gets (see Worker.settler_id).
var next_settler_id: int = 1
## Gives every new worker a random name from its UnitDef's name list.
var names: NamePool = NamePool.new()
## The hunger rules (null = nobody gets hungry). Set with set_hunger_def().
var hunger_def: HungerDef
## Finds and claims food for hungry workers.
var food_finder: FoodFinder
## Nights, evenings and taverns (null = everyone works around the clock). Set with set_routine_def().
var routine: DailyRoutine

## Makes goods in buildings and runs research study.
var production: ProductionSystem
## Fights, health and bleeding.
var combat: CombatSystem
## Raids and the warning bell.
var raids: RaidSystem
var camps: CampSystem
var raid_story: RaidStory
## Construction sites.
var sites: SiteWork

var _hauls: HaulPlanner
var _housing: Housing
var _state: GameState
var _service: PathfindingService
## The periodic jobs (these two, the workplace searches and the village needs) start at
## different points of their interval, so they don't all land on the same step.
var _plan_timer: float = 0.13
var _claim_timer: float = CLAIM_INTERVAL / 2.0
## Which tiles were solid the last time we looked, so only a walkable tile turning solid
## makes workers re-plan (a bush emptying or regrowing stays solid and changes no route).
var _was_solid: Dictionary[Vector2i, bool] = {}


## How armour looks now (the culture studied).
func armour_look() -> Dictionary:
	return CultureDef.look(_state.research)


func _init(state: GameState, service: PathfindingService) -> void:
	food_finder = FoodFinder.new(state, service)
	_state = state
	_service = service
	production = ProductionSystem.new(state, self)
	combat = CombatSystem.new(state, self, service)
	raids = RaidSystem.new(state, self, service)
	camps = CampSystem.new(state, self, service)
	guards = GuardSystem.new(state, self, service)
	raids.camps = camps
	raid_story = RaidStory.new(state, self)
	sites = SiteWork.new(state, service, self)
	_hauls = HaulPlanner.new(state, service, self)
	_housing = Housing.new(state, service, self)
	family = FamilySystem.new(state, self)
	earned = EarnedNames.new(state, self)
	state.building_placed.connect(_on_building_placed)
	state.road_placed.connect(_on_road_placed)
	state.road_removed.connect(_on_road_removed)
	state.building_removed.connect(_on_building_removed)
	state.building_moved.connect(_on_building_moved)
	state.construction_finished.connect(_on_construction_finished)
	state.site_orders_changed.connect(_on_site_orders_changed)
	state.work_orders_changed.connect(_on_work_orders_changed)
	state.storage_filter_changed.connect(_on_storage_filter_changed)
	state.worker_assignment_changed.connect(_on_worker_assignment_changed)
	state.tile_changed.connect(_on_tile_changed)
	state.effects.changed.connect(_on_village_effects_changed)
	state.world_cell_merged.connect(func(_cell: Vector2i) -> void: _remember_solid_tiles())
	state.work_area_changed.connect(_on_work_area_changed)
	state.unit_tile_check = _has_worker_at
	state.unit_tiles = _worker_tiles
	state.door_reach_check = _can_reach_door
	state.walk_length_check = service.walk_length_around
	board.build_open = func(site: PlacedBuilding) -> bool:
		return builders_at(workers, site) < site.builder_limit()
	_remember_solid_tiles()
	workplaces = WorkplaceSystem.new(state, service)
	workplaces.board = board
	state.clock.day_changed.connect(func(_day: int) -> void: ToolSystem.wear_day(workers))
	state.clock.day_changed.connect(func(_day: int) -> void: ClothingSystem.wear_day(workers))
	state.clock.day_changed.connect(func(_day: int) -> void: state.grove.on_new_day())
	life = VillageLife.new(state, self)
	happiness = HappinessSystem.new(state, self)
	candles = CandleSystem.new(state, self)
	state.wish_granted.connect(_on_wish_granted)
	state.feast_held.connect(_on_feast_held)
	fire = FireSystem.new(state, self, service)
	herds = HerdSystem.new(state, self)
	hearts = VillageHearts.new(state, self)
	ties = FamilyTies.new(state, self)
	legacy = VillageLegacy.new(state, self)


## True if the door tile is free to walk on (and no sapling will grow there) and some worker
## could still walk to it with `cells` built over. Planned buildings count as built, though
## settlers still walk across them. With no workers yet, only the tile counts.
func _can_reach_door(cells: Array[Vector2i], entrance: Vector2i) -> bool:
	if cells.has(entrance) or not _service.is_walkable(entrance):
		return false
	if _state.map.get_tile(entrance.x, entrance.y) == MapData.Tile.SAPLING:
		return false
	var blocked := cells.duplicate()
	for building in _state.buildings:
		if building.is_planned() and building.type.solid:
			blocked.append_array(building.cells())
	for worker in workers:
		var around := blocked.duplicate()
		if not cells.has(worker.tile):
			around.erase(worker.tile)   # standing on a plan: they can still walk off it
		if _service.has_path_around(worker.tile, entrance, around):
			return true
	return workers.is_empty()


## Sets the hunger rules for every worker now and for workers added later (new ones start full).
func set_hunger_def(def: HungerDef) -> void:
	hunger_def = def
	for worker in workers:
		_apply_hunger_def(worker, false)


## Gives every worker, now and later, a daily routine. Needs GameState.clock.
func set_routine_def(def: DailyRoutineDef) -> void:
	routine = DailyRoutine.new(def, _state, _service, workers) if def != null and _state.clock != null else null
	for worker in workers:
		worker.routine = routine
	if routine != null:
		routine.guards = guards
		routine.pastime_enjoyed.connect(_on_pastime_enjoyed)
		routine.bathed.connect(func(worker: Worker, points: int) -> void: happiness.add_moment(worker, "A hot bath", points))
		routine.tavern_visited.connect(_on_tavern_visited)


func _on_pastime_enjoyed(worker: Worker) -> void:
	if happiness.def() != null:
		happiness.add_moment(worker, "Enjoyed free time", routine.def.free_time.pastime_happiness)


## A settler sat down in a tavern: a drink from the stores, if there is any.
func _on_tavern_visited(worker: Worker, _tavern: PlacedBuilding) -> void:
	var drink := _state.rules.tavern_drink if _state.rules != null else null
	if drink == null or happiness.def() == null:
		return
	var cost: Dictionary[ResourceDef, int] = {drink: 1}
	if not _state.stockpile.spend(cost):
		return
	happiness.add_moment(worker, "A mug of %s" % drink.display_name.to_lower(), _state.rules.tavern_drink_points)


## A baker reaching a dish's level invents it.
func _announce_dishes(worker: Worker, skill: SkillDef, reached: int) -> void:
	if worker.workplace == null:
		return
	for dish in worker.workplace.type.dishes:
		if dish.skill == skill and dish.invent_level == reached:
			_state.messages.add(&"village", "%s invented %s" % [worker.display_name, dish.dish.display_name.to_lower()],
					worker, worker.workplace)


## The settlers sitting in this tavern now.
func tavern_guests(tavern: PlacedBuilding) -> Array[Worker]:
	if routine == null:
		return [] as Array[Worker]
	return routine.tavern_guests(tavern)


## Adds a worker from a saved game: keeps the saved name instead of drawing a new one.
func add_restored_worker(unit_type: UnitDef, worker_name: String, tile: Vector2i, home: PlacedBuilding) -> Worker:
	var worker := Worker.new(unit_type, home, tile)
	worker.display_name = worker_name
	worker.look_name = worker_name
	names.reserve(worker_name)
	return _register_worker(worker)


## The settler with this number, or null.
func worker_by_id(settler_id: int) -> Worker:
	for worker in workers:
		if worker.settler_id == settler_id:
			return worker
	return null


func is_walkable(cell: Vector2i) -> bool:
	return _service.is_walkable(cell)


## Moves time forward: production and building work, then posting jobs, then idle workers claiming.
func tick(delta: float) -> void:
	_state.effects.expire(_state.clock.total_hours)
	life.tick(delta)
	_state.ranks.tick(delta, self)
	_apply_environment()
	ties.tick(delta)
	legacy.tick()
	if routine != null:
		routine.tick()
	production.tick(delta)
	combat.tick(delta)
	camps.tick()
	production.study(delta)
	Schooling.tick(_state, self, delta)
	herds.tick(delta)
	sites.tick(delta)
	for worker in workers:
		worker.tick_task(delta)
	workplaces.tick(delta, workers)
	fire.tick(delta)
	_plan_timer += delta
	if _plan_timer >= PLAN_INTERVAL:
		_plan_timer = 0.0
		board.prune_stale_requests()
		_hauls.remove_finished_piles()
		settle_homeless()
		plan_jobs()
	_claim_timer += delta
	if _claim_timer >= CLAIM_INTERVAL:
		_claim_timer = 0.0
		_update_hunger_status()
		ToolSystem.replace_worn(workers, _state.stockpile, _state.market)
		ClothingSystem.dress(workers, _state.stockpile, _state.market)
		GearSystem.refill(_state, workers)
		happiness.refresh()
		if stories_heroes != null:
			stories_heroes.refresh_bonuses()
		for worker in workers:
			if worker.is_lying():
				_send_help(worker)
				continue
			if worker.task is FightTask:
				continue
			if worker.ration != null and not worker.has_post():
				_return_ration(worker)
			if worker.has_post():
				_keep_post(worker)
				continue
			if raids.keep(worker) or guards.keep(worker):
				continue
			if worker.is_building() and worker.try_start_meal():
				continue   # building takes long: a hungry builder leaves the site to eat
			if routine != null and routine.is_off_duty(worker) and worker.can_stop_work():
				if not worker.try_start_meal():
					worker.try_off_duty()
				continue
			if routine != null and not routine.is_off_duty(worker):
				worker.extra_trip_done = false
			if worker.workplace != null:
				worker.retry_walk_to_work(_service)
				if worker.is_at_work():
					_try_mend(worker)   # a builder with no site
			elif worker.state == Worker.State.IDLE and worker.try_start_meal():
				continue   # hungry and food exists: eat before taking a job
			elif worker.is_child():
				Schooling.send(_state, self, worker, _service)
			elif worker.hero != &"":
				if stories_heroes != null:
					stories_heroes.send(worker, _service)
			elif worker.environment_multiplier > 0.0 and worker.is_elder():
				_send_elder_to_help(worker)
			elif worker.environment_multiplier > 0.0:
				if not worker.try_help(board, _service, workplaces.clearing):
					_try_mend(worker)


## A posted settler only leaves to eat, then walks back.
func _keep_post(worker: Worker) -> void:
	if worker.ration != null and worker.wants_to_eat():
		_eat_ration(worker)
	if worker.task is EatTask or worker.try_start_meal():
		return
	if worker.task == null:
		worker.begin(MarchTask.new(_service))


## Sends the nearest free grown-up, a friend first, to carry a knocked-out settler home.
func _send_help(patient: Worker) -> void:
	if combat.is_fighting() or raids.alarm or workers.any(func(w: Worker) -> bool:
			return w.task is CarryTask and (w.task as CarryTask).patient == patient):
		return
	var best: Worker = null
	var best_score := INF
	for worker in workers:
		if worker == patient or not worker.can_march() or worker.has_post() or worker.hero != &"" \
				or worker.is_gravely_ill() or worker.carried_amount > 0 or worker.task is CarryTask \
				or worker.task is FightTask or worker.task is EatTask or not _service.connected(worker.tile, patient.tile):
			continue
		var score := Vector2(worker.tile - patient.tile).length()
		if combat.social != null and combat.social.are_friends(worker, patient):
			score -= 1000.0
		if score < best_score:
			best = worker
			best_score = score
	var home: Variant = patient.home.entrance_cell() if patient.home != null and _state.buildings.has(patient.home) \
			else raids.village_door()
	if best == null or home == null:
		return
	best.stand_down()
	best.begin(CarryTask.new(patient, home, _service))


## A settler sent far from every store takes a meal along.
func _pack_meal(worker: Worker, spot: Vector2i) -> void:
	if worker.ration != null or hunger_def == null or _state.stockpile.warehouses().any(
			func(store: PlacedBuilding) -> bool:
				return Battle.tiles_apart(store.entrance_cell(), spot) <= combat.def.ration_tiles):
		return
	var choice := food_finder.find_nearest(worker.tile, worker.recent_meals)
	if choice.is_empty():
		return
	var food: ResourceDef = choice["resource"]
	var units := mini(hunger_def.max_units_per_meal, _state.stockpile.total(food))
	if units > 0 and _state.stockpile.spend({food: units} as Dictionary[ResourceDef, int]):
		worker.ration = food
		worker.ration_units = units


func _eat_ration(worker: Worker) -> void:
	var gained := worker.ration_units * worker.ration.food_value * hunger_def.hunger_per_food_value
	worker.hunger = minf(worker.hunger + gained, hunger_def.max_hunger)
	worker.record_meal(worker.ration)
	food_finder.count_eaten(worker.ration, worker.ration_units)
	worker.ration = null
	worker.state_changed.emit()


## Home again with the meal uneaten.
func _return_ration(worker: Worker) -> void:
	_state.store_or_pile({worker.ration: worker.ration_units} as Dictionary[ResourceDef, int], worker.tile)
	worker.ration = null


## Orders these settlers to line up at `target` (see MarchFormation). Returns how many set off.
func march(marching: Array[Worker], target: Vector2i) -> int:
	var near: Variant = _service.nearest_walkable(target)
	if near == null:
		return 0
	var spot: Vector2i = near
	var going: Array[Worker] = marching.filter(func(worker: Worker) -> bool:
		return worker.can_march() and _service.connected(worker.tile, spot))
	if going.is_empty():
		return 0
	var centre := Vector2.ZERO
	for worker in going:
		centre += worker.walker.position / going.size()
	var taken: Dictionary[Vector2i, bool] = {}
	for worker in workers:
		if worker.has_post() and not worker in going:
			taken[worker.post] = true
	var facing := MarchFormation.heading(centre, spot)
	var width := _state.rules.march_rank_width if _state.rules != null else 10
	var spacing := combat.def.formation(going[0].formation).spacing
	var places := MarchFormation.places(going, spot, facing, width, _service, taken, spacing)
	for worker in places:
		var fighting := worker.task is FightTask
		if not fighting:
			worker.stand_down()
			empty_hands(worker)
		worker.post = places[worker]
		worker.post_facing = facing
		if fighting:
			combat.order_march(worker)
		else:
			worker.begin(MarchTask.new(_service))
		_pack_meal(worker, places[worker])
	return places.size()


## Sends a free mender to a fire-damaged building, one to each.
func _try_mend(worker: Worker) -> void:
	var at_own_work := worker.is_at_work() and worker.current_skill() != null \
			and worker.current_skill().affects(Stats.REPAIR)
	if not (worker.can_help() or at_own_work) or worker.carried_amount > 0 or worker.is_child() \
			or worker.is_elder() or not worker.has_ability(Stats.REPAIR) or fire.def() == null \
			or worker.environment_multiplier <= 0.0 or (routine != null and routine.is_off_duty(worker)):
		return
	for building in _state.buildings:
		if building.needs_repair() and not workers.any(func(other: Worker) -> bool:
				return other.task is MendTask and (other.task as MendTask).target == building) \
				and worker.begin(MendTask.new(building, fire.def(), _service)):
			return


## The last haul of the day (the second trip perk). True if the settler set off.
func _take_extra_trip(worker: Worker) -> bool:
	var job := board.claim_nearest(worker, worker.tile, _service, worker.carry_capacity(), false, true)
	return job != null and worker.begin(HaulTask.new(job, board, _service))


## An idle elder walks over to the nearest working settler, unless one is already close.
func _send_elder_to_help(elder: Worker) -> void:
	if elder.hero != &"" or elder.state != Worker.State.IDLE or elder.carried_amount > 0:
		return
	var target := ElderHelpTask.nearest_working(elder, workers)
	if target != null:
		elder.begin(ElderHelpTask.new(target, self, _service))


func _on_wish_granted(settler_id: int) -> void:
	var worker := worker_by_id(settler_id)
	if worker != null and happiness.def() != null:
		happiness.add_moment(worker, "Wish granted", happiness.def().wish_points)
		happiness.refresh()   # the clock stands still behind the Village scroll


func _on_feast_held(settlers: Array[Worker]) -> void:
	for worker in settlers:
		if happiness.def() != null:
			happiness.add_moment(worker, "Feast", happiness.def().feast_points)


## A village effect started or ended: walking speeds are stored, so set them again.
func _on_village_effects_changed() -> void:
	for worker in workers:
		worker.refresh_move_speed()


## Sets every worker's work speed for the time of day and the weather. Work inside a building
## ignores the weather.
## shortcut: sleepers rest where they are; walking home to bed would need its own task.
func _apply_environment() -> void:
	var rules := _state.rules
	if rules == null:
		return
	# With a daily routine settlers go home and sleep, so the plain night rule is only for games
	# without one. The charter's long days keep them working through the night at reduced speed.
	var night := 1.0
	var bonus := life.night_bonus()
	if routine == null:
		if _state.clock.is_night():
			night = minf(rules.night_work_multiplier + bonus, 1.0)
	else:
		routine.works_late = bonus > 0.0
	var weather := WeatherService.today(rules.weather, _state.clock)
	var outdoor := weather.outdoor_work_multiplier if weather != null else 1.0
	var rest := life.is_rest_day()
	if routine != null:
		routine.rest_day = rest and routine.free_time != null
	var flood := WeatherService.is_flood_day(rules.weather, _state.clock, _state.clock.day())
	for worker in workers:
		var own_night := night
		if routine != null and routine.works_late and routine.phase(worker) != DailyRoutine.Phase.WORK:
			own_night = bonus
		var speed := own_night if worker.is_at_work() else own_night * outdoor
		if flood and WeatherService.is_near_water(_state.map, worker.tile, rules.flood_reach):
			speed = 0.0
		worker.environment_multiplier = 0.0 if rest else speed


## Walks every worker along its route for `delta` seconds (arrivals are handled here, in the
## rules, not by whatever draws the workers), with the stuck safety net. Main calls this every
## frame after tick(); tests call it to walk workers for real.
func move_workers(delta: float) -> void:
	for worker in workers:
		if worker.task is FightTask:
			continue   # the Battle moves them
		WorkerWalk.walk(worker, delta)
		worker.rescue_wait = maxf(worker.rescue_wait - delta, 0.0)
		if worker.rescue_wait <= 0.0 and WorkerWalk.check_stuck(worker, _service):
			worker.rescue_wait = RESCUE_COOLDOWN


## Tells every worker how far a drawn frame is between two simulation slices (see
## RouteWalker.shown_position).
func set_render_blend(blend: float) -> void:
	for worker in workers:
		worker.walker.blend = blend
	for enemy in combat.enemies():
		enemy.walker.blend = blend


## A workplace was paused or resumed, or a limit changed. Builders of a stopped workshop leave
## their site.
func _on_work_orders_changed() -> void:
	for worker in workers:
		if worker.task is SiteBuildTask and _state.orders.is_stopped(worker.workplace):
			worker.finish_building(board)
	plan_jobs()


## A site was started, paused, resumed or put first. Carriers already holding goods finish their trip.
func _on_site_orders_changed(site: PlacedBuilding) -> void:
	_revalidate_all()   # a started plan blocks tiles now
	sites.trim_builders(site)
	if not site.can_be_worked_on():
		_hauls.drop_deliveries(func(job: Job) -> bool: return job.target == site)
		sites.stop_builders_of(site)
		var build := site.construction.build_job
		if build != null:
			board.cancel(build)
			site.construction.build_job = null
	elif site.is_first_in_line():
		# Deliveries to other sites that haven't picked up goods this site needs make way.
		_hauls.drop_deliveries(func(job: Job) -> bool: return job.target != site \
				and job.target.is_under_construction() and site.construction.still_needed(job.resource) > 0)
	plan_jobs()


## Trips on the way to bring a switched-off good are dropped, and so are trips moving a good
## out that is accepted again. Carriers already holding goods finish their trip.
func _on_storage_filter_changed(building: PlacedBuilding, resources: Array[ResourceDef], accepted: bool) -> void:
	_hauls.drop_deliveries(func(job: Job) -> bool: return resources.has(job.resource) \
			and (job.moves_out and job.source == building if accepted else job.target == building))
	plan_jobs()


## How many workers are going to or building this site (haulers with its BUILD job and builders).
static func builders_at(all_workers: Array[Worker], site: PlacedBuilding) -> int:
	return all_workers.filter(func(worker: Worker) -> bool: return worker.building_site() == site).size()


## Posts the haul and BUILD jobs that are needed now (see HaulPlanner).
func plan_jobs() -> void:
	_hauls.plan_jobs()


## Posts haul jobs only for piles of goods (used when a new warehouse appears).
func plan_pile_jobs() -> void:
	_hauls.plan_pile_jobs()


## Homeless settlers move into free beds (see Housing).
func settle_homeless() -> void:
	_housing.settle_homeless()


func completes_couple(building: PlacedBuilding, female: bool) -> bool:
	return _housing.completes_couple(building, female)


## A finished house with a free adult (or child) bed, or null.
func house_with_free_bed(child: bool) -> PlacedBuilding:
	return _housing.house_with_free_bed(child)


func has_free_bed(building: PlacedBuilding, child: bool) -> bool:
	return _housing.has_free_bed(building, child)


## A house with a free adult bed and an open door: `preferred` if it still is one, else any.
func house_for_newcomer(preferred: PlacedBuilding) -> PlacedBuilding:
	return _housing.house_for_newcomer(preferred)


## Why a building with a recipe can't work right now (see ProductionSystem).
static func recipe_status(building: PlacedBuilding) -> String:
	return ProductionSystem.recipe_status(building)


func heroes_hall_stands() -> bool:
	return _state.buildings.any(func(b: PlacedBuilding) -> bool: return b.type.is_great_hall and not b.is_under_construction())


## Takes a settler out of the game (old age): their job, workplace and carried goods are given up.
func remove_worker(worker: Worker) -> void:
	worker.release_job(board)
	if _state.workplace_of(worker) != null:
		_state.unassign_worker(worker)
	worker.drop_task()
	if worker.carried_amount > 0:
		stash_carried(worker)
	GearSystem.return_all(_state, worker)
	if worker.ration != null:
		_return_ration(worker)
	family.record_departed(worker)
	workers.erase(worker)
	worker_removed.emit(worker)


## Adds a worker to a house, standing on its entrance tile (none if the entrance is blocked).
## Used by spawning and tests.
func spawn_worker(type: UnitDef, home: PlacedBuilding, gender: int = -1) -> Worker:
	if not _service.is_entrance_open(home):
		return null
	return _add_worker(Worker.new(type, home, home.entrance_cell()), gender)


## Adds a worker with no home, standing on this tile (the game's starting workers).
## `gender` fixes the gender (-1 = random).
func spawn_worker_at(type: UnitDef, cell: Vector2i, gender: int = -1) -> Worker:
	return _add_worker(Worker.new(type, null, cell), gender)


## A rolled settler for this house who has not joined: not in `workers`, no number yet.
func make_newcomer(type: UnitDef, house: PlacedBuilding, gender: int = -1) -> Worker:
	var person := _roll_worker(Worker.new(type, house, house.entrance_cell()), gender)
	var catalog := type.traits
	if catalog != null and not catalog.customs.is_empty() and not WorkerProfiles.neutral_stats \
			and names.rng.randf() < catalog.custom_chance:
		person.traits.append(catalog.customs[names.rng.randi_range(0, catalog.customs.size() - 1)])
	return person


## Lets a settler from make_newcomer() join, at the door of this house.
func take_in(worker: Worker, house: PlacedBuilding) -> void:
	worker.home = house
	worker.tile = house.entrance_cell()
	worker.walker.position = Worker.tile_centre(worker.tile)
	worker.walker.previous_position = worker.walker.position
	_register_worker(worker)


func _add_worker(worker: Worker, gender: int = -1) -> Worker:
	return _register_worker(_roll_worker(worker, gender))


func _roll_worker(worker: Worker, gender: int) -> Worker:
	WorkerProfiles.roll(worker, names.rng, _state.rules.passion_limit if _state.rules != null else 3)
	if gender >= 0:
		worker.gender = gender as Worker.Gender
	var list := WorkerProfiles.name_list_for(worker.type, worker.gender)
	worker.display_name = names.next(list, worker.type.display_name)
	worker.look_name = worker.first_name
	worker.surname = family.pick_surname(worker.type)
	return worker


## Brings back a settler taken out with remove_worker (or loaded as away), under the same
## number. `house` may be null (homeless).
func rejoin(worker: Worker, house: PlacedBuilding, cell: Vector2i) -> void:
	# The old listeners would be connected twice; everyone listens again on worker_spawned.
	for link: Signal in [worker.tile_entered, worker.deed_done, worker.gathered, worker.skills.level_up]:
		for connection in link.get_connections():
			link.disconnect(connection["callable"])
	worker.home = house
	worker.home_chosen = false
	worker.tile = cell
	worker.walker.position = Worker.tile_centre(cell)
	worker.walker.previous_position = worker.walker.position
	_register_worker(worker, worker.settler_id)


## `keep_id` > 0 is a returning settler's old number.
func _register_worker(worker: Worker, keep_id: int = 0) -> Worker:
	if keep_id > 0:
		worker.settler_id = keep_id
	else:
		worker.settler_id = next_settler_id
		next_settler_id += 1
	worker.use_service(_service)
	_state.village_orders.apply_to(worker)
	worker.village_effects = _state.effects
	worker.life_def = life.def()
	worker.ties_def = ties.def
	worker.refresh_move_speed()
	worker.homeless_work_multiplier = _state.rules.homeless_work_multiplier if _state.rules != null else 1.0
	_apply_hunger_def(worker, true)
	worker.routine = routine
	if happiness.def() != null:
		worker.meals_remembered = happiness.def().meals_remembered
	worker.clothing_def = _state.rules.clothing if _state.rules != null else null
	worker.tool_def = _state.rules.tools if _state.rules != null else null
	if worker.tool_def != null:
		worker.tool_left = worker.tool_def.work_days   # everyone starts with a new tool
	workers.append(worker)
	worker.tile_entered.connect(_on_worker_tile_entered.bind(worker))
	worker.deed_done.connect(func(deed: int, amount: int) -> void:
		earned.add(worker, deed as EarnedNameDef.Deed, amount))
	worker.skills.level_up.connect(func(skill: SkillDef, reached: int) -> void:
		worker.refresh_move_speed()
		_announce_dishes(worker, skill, reached)
		worker_levelled_up.emit(worker, skill, reached))
	worker.gathered.connect(func(resource: ResourceDef, amount: int) -> void:
		_state.ledger.record(DailyLedger.MADE, resource, amount)
		earned.add(worker, EarnedNameDef.Deed.GATHERED, amount, resource)
		ProducedGoods.record(_state, worker.workplace, worker, resource, amount))
	worker_spawned.emit(worker)
	return worker


## Gives a worker the hunger rules and the way to start a meal. `fresh` = start at full hunger.
## Restored workers keep the hunger the save file sets afterwards.
func _apply_hunger_def(worker: Worker, fresh: bool) -> void:
	worker.hunger_def = hunger_def
	worker.meal_planner = _make_meal.bind(worker)
	worker.extra_trip_planner = _take_extra_trip.bind(worker)
	if fresh and hunger_def != null:
		worker.hunger = hunger_def.max_hunger


## The meal task for a hungry worker, or null when there are no hunger rules or no food it can
## walk to (starting a meal that fails would drop the worker's current task).
func _make_meal(worker: Worker) -> WorkerTask:
	if hunger_def == null or food_finder.find_nearest(worker.tile).is_empty():
		return null
	return EatTask.new(_service, food_finder, hunger_def)


## Marks hungry workers "Hungry: no food" while no food exists, clears it otherwise.
func _update_hunger_status() -> void:
	if hunger_def == null:
		return
	var has_food := food_finder.has_food()
	for worker in workers:
		var status := ""
		if worker.hunger < hunger_def.eat_below and not has_food:
			status = "Hungry: no food"
		if status != worker.hunger_status:
			worker.hunger_status = status
			worker.state_changed.emit()


func workers_of(home: PlacedBuilding) -> Array[Worker]:
	return workers.filter(func(worker: Worker) -> bool: return worker.home == home)


## Assigned workers who are inside this building right now (only they make it produce).
func workers_inside(building: PlacedBuilding) -> Array[Worker]:
	return workers.filter(func(worker: Worker) -> bool: return worker.workplace == building and worker.is_at_work())


## The worker with no workplace that is cheapest to walk to this building's door, or null.
func nearest_free_worker(building: PlacedBuilding) -> Worker:
	var best: Worker = null
	var best_cost := INF
	for worker in workers:
		if _state.workplace_of(worker) != null or not worker.can_work_as(building.type.required_profession):
			continue
		var path := _service.find_path_to_building(worker.tile, building)
		if path.is_empty() and worker.tile != building.entrance_cell():
			continue
		var cost := _service.path_cost(path)
		if cost < best_cost:
			best_cost = cost
			best = worker
	return best


## The free worker best at this building's work: the highest level in the skill its profession
## trains, then passion, then work speed, then the cheapest to walk to its door. Null if no free
## worker can reach it. Used by the single "Auto-assign" buttons.
func best_free_worker(building: PlacedBuilding) -> Worker:
	var best: Worker = null
	var best_score: Array = []
	for worker in workers:
		if _state.workplace_of(worker) != null or not worker.can_work_as(building.type.required_profession):
			continue
		var path := _service.find_path_to_building(worker.tile, building)
		if path.is_empty() and worker.tile != building.entrance_cell():
			continue
		var skill := WorkerRanking.skill_for(worker, building)
		var score: Array = [worker.skills.level(skill), WorkerRanking.passion_weight(worker, skill),
				worker.stat(Stats.WORK_SPEED, skill), -_service.path_cost(path)]
		if best == null or score > best_score:
			best = worker
			best_score = score
	return best


## True if the worker can walk to the building's door (or stands at it).
func can_reach(worker: Worker, building: PlacedBuilding) -> bool:
	return worker.tile == building.entrance_cell() or not _service.find_path_to_building(worker.tile, building).is_empty()


func _on_building_placed(building: PlacedBuilding) -> void:
	_revalidate_all()
	settle_homeless()
	if building.is_warehouse():
		plan_pile_jobs()   # piles can move into the new warehouse right away


## A site became the real building: homeless settlers move into a house, a warehouse takes in piles.
func _on_construction_finished(building: PlacedBuilding, _site: ConstructionSite) -> void:
	settle_homeless()
	if building.is_warehouse():
		plan_pile_jobs()


## A worker got a workplace (walks there and stays inside) or lost it (free for jobs again).
## Demolishing a building unassigns its workers before `building_removed` (see GameState).
func _on_worker_assignment_changed(worker: Worker, building: PlacedBuilding) -> void:
	# A farmer or miner has no log pile: save what is in their hands before the job changes.
	empty_hands(worker)
	if building != null:
		worker.go_to_work(building, board, _service)
	else:
		worker.leave_work()


## Puts goods held without a haul job or log pile into storage.
func empty_hands(worker: Worker) -> void:
	if worker.job == null and worker.log_pile == null and worker.carried_amount > 0:
		if worker.workplace != null:
			worker.workplace.storage.cancel_reserved_space(worker.carried_resource, worker.carried_amount)
		stash_carried(worker)


func _on_road_placed(_cell: Vector2i, _road: RoadDef) -> void:
	_revalidate_all()


## A removed bridge leaves water behind, so routes over it re-plan. (PathfindingService was
## created first, so it already knows.)
func _on_road_removed(cell: Vector2i, _road: RoadDef) -> void:
	_was_solid[cell] = not _service.is_walkable(cell)
	_revalidate_all()


## A map tile changed. If it became solid (a sapling grew into a tree), routes over it re-plan.
## PathfindingService was created first, so it already knows the tile is solid.
func _on_tile_changed(cell: Vector2i) -> void:
	var solid := not _service.is_walkable(cell)
	var was_solid: bool = _was_solid.get(cell, false)
	var newly_solid := solid and not was_solid
	_was_solid[cell] = solid
	if newly_solid:
		_revalidate_all()


## Notes which map tiles are solid now (see `_was_solid`).
func _remember_solid_tiles() -> void:
	var area := _state.map.rect()
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if not _service.is_walkable(Vector2i(x, y)):
				_was_solid[Vector2i(x, y)] = true


## True if any worker stands on this tile (buildings can't be placed there).
func _has_worker_at(cell: Vector2i) -> bool:
	for worker in workers:
		if worker.tile == cell:
			return true
	return false


## The tiles workers stand on (one per worker).
func _worker_tiles() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for worker in workers:
		result.append(worker.tile)
	return result


## A new building or road can block or change routes. Every busy worker checks its
## route, then every job whose target can no longer be reached is cancelled.
func _revalidate_all() -> void:
	for worker in workers:
		worker.revalidate(board, _service)
	_hauls.cancel_jobs_with_unreachable_targets()


func _on_worker_tile_entered(cell: Vector2i, worker: Worker) -> void:
	if wear != null and wear.record_step(cell):
		earned.add(worker, EarnedNameDef.Deed.PATHS_WORN, 1)


## A building was demolished: its jobs are cancelled, its workers lose their home, and
## everyone busy plans again (the freed tiles may give shorter routes).
func _on_building_removed(building: PlacedBuilding) -> void:
	production.forget(building)
	_hauls.cancel_jobs_of(building)
	sites.stop_builders_of(building)
	for worker in workers_of(building):
		worker.home = null
		worker.home_chosen = false
	if building.type.is_pile and not building.type.solid:
		for worker in workers:
			if worker.destination_building() == building:
				worker.revalidate(board, _service)
		_hauls.cancel_jobs_with_unreachable_targets()
	else:
		_revalidate_all()


## A building arrived at its new spot: hauls to and from it are dropped (they are planned
## again), and whoever is inside or walking to the old door sets off for the new one.
func _on_building_moved(building: PlacedBuilding, _old_cells: Array[Vector2i]) -> void:
	_hauls.cancel_jobs_of(building)
	for worker in workers:
		if worker.task is GoToWorkTask and worker.workplace == building:
			worker.begin(GoToWorkTask.new(_service))
		elif worker.task is HomeTask and worker.destination_building() == building:
			worker.begin(HomeTask.new(routine, _service))
		elif worker.task is TavernTask and worker.destination_building() == building:
			worker.begin(TavernTask.new(building, routine, _service))
		elif worker.task is GatheringTask and worker.destination_building() == building:
			worker.begin(GatheringTask.new((worker.task as GatheringTask).gathering, routine, _service))
	workplaces.apply_work_area(building)
	_revalidate_all()
	settle_homeless()
	if building.is_warehouse():
		plan_pile_jobs()


## The player chose a new work area: workers heading for a tree or spot outside it turn back.
func _on_work_area_changed(building: PlacedBuilding) -> void:
	workplaces.apply_work_area(building)


## Goods held with no job to deliver them go to the nearest warehouse, the rest onto a ground pile.
func stash_carried(worker: Worker) -> void:
	var resource := worker.carried_resource
	var left := _state.store_or_pile({resource: worker.carried_amount}, worker.tile)
	worker.carried_amount = left.get(resource, 0)
	if worker.carried_amount == 0:
		worker.carried_resource = null
