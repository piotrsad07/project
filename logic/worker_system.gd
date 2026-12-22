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
## Fires and the bucket carriers.
var fire: FireSystem
## Pens and their animals.
var herds: HerdSystem
## Surnames, couples and relatives.
var family: FamilySystem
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

var _state: GameState
var _service: PathfindingService
var _production_timers: Dictionary[PlacedBuilding, float] = {}
var _plan_timer: float = 0.0
var _claim_timer: float = 0.0
## Which tiles were solid the last time we looked, so only a walkable tile turning solid
## makes workers re-plan (a bush emptying or regrowing stays solid and changes no route).
var _was_solid: Dictionary[Vector2i, bool] = {}


func _init(state: GameState, service: PathfindingService) -> void:
	food_finder = FoodFinder.new(state, service)
	_state = state
	_service = service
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
	state.door_reach_check = _can_reach_door
	state.walk_length_check = service.walk_length_around
	_remember_solid_tiles()
	workplaces = WorkplaceSystem.new(state, service)
	workplaces.board = board
	state.clock.day_changed.connect(func(_day: int) -> void: ToolSystem.wear_day(workers))
	state.clock.day_changed.connect(func(_day: int) -> void: ClothingSystem.wear_day(workers))
	life = VillageLife.new(state, self)
	happiness = HappinessSystem.new(state, self)
	state.wish_granted.connect(_on_wish_granted)
	state.feast_held.connect(_on_feast_held)
	fire = FireSystem.new(state, self, service)
	herds = HerdSystem.new(state, self)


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


## Moves time forward: production and building work, then posting jobs, then idle workers claiming.
func tick(delta: float) -> void:
	_state.effects.expire(_state.clock.total_hours)
	life.tick(delta)
	_state.ranks.tick(delta, self)
	_apply_environment()
	_produce(delta)
	_study(delta)
	herds.tick(delta)
	_build(delta)
	for worker in workers:
		worker.tick_task(delta)
	workplaces.tick(delta, workers)
	fire.tick(delta)
	_plan_timer += delta
	if _plan_timer >= PLAN_INTERVAL:
		_plan_timer = 0.0
		board.prune_stale_requests()
		_remove_finished_piles()
		settle_homeless()
		plan_jobs()
	_claim_timer += delta
	if _claim_timer >= CLAIM_INTERVAL:
		_claim_timer = 0.0
		_update_hunger_status()
		ToolSystem.replace_worn(workers, _state.stockpile)
		ClothingSystem.dress(workers, _state.stockpile)
		happiness.refresh()
		for worker in workers:
			if worker.is_building() and worker.try_start_meal():
				continue   # building takes long: a hungry builder leaves the site to eat
			if routine != null and routine.is_off_duty() and worker.can_stop_work():
				if not worker.try_start_meal():
					worker.try_off_duty()
				continue
			if worker.workplace != null:
				worker.retry_walk_to_work(_service)
			elif worker.state == Worker.State.IDLE and worker.try_start_meal():
				continue   # hungry and food exists: eat before taking a job
			elif worker.environment_multiplier > 0.0 and worker.is_elder():
				_send_elder_to_help(worker)
			elif worker.environment_multiplier > 0.0:
				worker.try_help(board, _service, workplaces.clearing)


## An idle elder walks over to the nearest working settler, unless one is already close.
func _send_elder_to_help(elder: Worker) -> void:
	if elder.state != Worker.State.IDLE or elder.carried_amount > 0:
		return
	var target := ElderHelpTask.nearest_working(elder, workers)
	if target != null:
		elder.begin(ElderHelpTask.new(target, self, _service))


func _on_wish_granted(settler_id: int) -> void:
	var worker := worker_by_id(settler_id)
	if worker != null and happiness.def() != null:
		happiness.add_moment(worker, "Wish granted", happiness.def().wish_points)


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
		if routine.works_late and routine.phase() != DailyRoutine.Phase.WORK:
			night = bonus
	var weather := WeatherService.today(rules.weather, _state.clock)
	var outdoor := weather.outdoor_work_multiplier if weather != null else 1.0
	var rest := life.is_rest_day()
	var flood := WeatherService.is_flood_day(rules.weather, _state.clock, _state.clock.day())
	for worker in workers:
		var speed := night if worker.is_at_work() else night * outdoor
		if flood and WeatherService.is_near_water(_state.map, worker.tile, rules.flood_reach):
			speed = 0.0
		worker.environment_multiplier = 0.0 if rest else speed


## Walks every worker along its route for `delta` seconds (arrivals are handled here, in the
## rules, not by whatever draws the workers), with the stuck safety net. Main calls this every
## frame after tick(); tests call it to walk workers for real.
func move_workers(delta: float) -> void:
	for worker in workers:
		worker.walk(delta)
		worker.rescue_wait = maxf(worker.rescue_wait - delta, 0.0)
		if worker.rescue_wait <= 0.0 and worker.check_stuck(_service):
			worker.rescue_wait = RESCUE_COOLDOWN


## Tells every worker how far a drawn frame is between two simulation slices (see
## RouteWalker.shown_position).
func set_render_blend(blend: float) -> void:
	for worker in workers:
		worker.walker.blend = blend


## Posts haul jobs: a full load for every `job_size` of goods a producing building has waiting,
## and loads (the last one possibly smaller) for everything inside a pile on the ground.
## The goods go to the warehouse that is cheapest to WALK to (not just nearest on the map),
## skipping warehouses that can't be reached. When a warehouse is full the next one is tried.
## Construction sites ask for their missing materials, and for a builder once all are in.
func plan_jobs() -> void:
	_update_stop_reasons()
	for source in _buildings_first_in_line_first():
		if source.herd != null and not source.is_under_construction():
			_request_feed(source)
		if source.is_under_construction():
			_plan_site(source)
		elif source.is_owned_pile():
			continue   # a woodcutter's log pile: only its woodcutter takes from it
		elif source.type.is_pile:
			_post_pile_hauls(source)
		elif source.type.output != null:
			_post_hauls(source, source.type.output)
			for extra in source.type.extra_outputs:
				_post_hauls(source, extra)
			_request_inputs(source)
		elif source.is_warehouse():
			_post_move_outs(source)


## Writes "Paused" or "Limit reached" on stopped workplaces (and clears it again).
func _update_stop_reasons() -> void:
	for building in _state.buildings:
		if not building.is_under_construction():
			building.set_stop_reason(_state.orders.stop_reason(building))
			# A stopped workshop's deliveries not yet picked up are called off.
			if building.stop_reason != "" and building.type.production != null:
				_drop_deliveries(func(job: Job) -> bool: return job.target == building)


## A workplace was paused or resumed, or a limit changed. Builders of a stopped workshop leave
## their site.
func _on_work_orders_changed() -> void:
	for worker in workers:
		if worker.task is SiteBuildTask and _state.orders.is_stopped(worker.workplace):
			worker.finish_building(board)
	plan_jobs()


## All buildings, with the site the player wants first moved to the front, so it asks for
## goods before anyone else.
func _buildings_first_in_line_first() -> Array[PlacedBuilding]:
	var result := _state.buildings.duplicate()
	for i in result.size():
		if result[i].is_first_in_line():
			result.push_front(result.pop_at(i))
			break
	return result


## A site was started, paused, resumed or put first. Carriers already holding goods finish their trip.
func _on_site_orders_changed(site: PlacedBuilding) -> void:
	_revalidate_all()   # a started plan blocks tiles now
	if not site.can_be_worked_on():
		_drop_deliveries(func(job: Job) -> bool: return job.target == site)
		_stop_builders_of(site)
		var build := site.construction.build_job
		if build != null:
			board.cancel(build)
			site.construction.build_job = null
	elif site.is_first_in_line():
		# Deliveries to other sites that haven't picked up goods this site needs make way.
		_drop_deliveries(func(job: Job) -> bool: return job.target != site \
				and job.target.is_under_construction() and site.construction.still_needed(job.resource) > 0)
	plan_jobs()


## Trips on the way to bring a switched-off good are dropped, and so are trips moving a good
## out that is accepted again. Carriers already holding goods finish their trip.
func _on_storage_filter_changed(building: PlacedBuilding, resources: Array[ResourceDef], accepted: bool) -> void:
	_drop_deliveries(func(job: Job) -> bool: return resources.has(job.resource) \
			and (job.moves_out and job.source == building if accepted else job.target == building))
	plan_jobs()


## Trips that take switched-off goods from this storehouse to others that accept them,
## cheapest walk first.
func _post_move_outs(source: PlacedBuilding) -> void:
	for resource in source.storage.refused():
		if board.goods_to_move_out(source, resource) <= 0:
			continue
		for store in _stores_by_walking_cost(source, resource, 1):
			while true:
				var amount := mini(job_size, mini(board.goods_to_move_out(source, resource),
						board.room_to_move_into(store, resource)))
				if amount <= 0 or board.post_move_out(source, store, resource, amount) == null:
					break


## Cancels the matching haul jobs, unless the goods are already being carried.
func _drop_deliveries(matches: Callable) -> void:
	for job in board.open_jobs() + board.claimed_jobs():
		if job.type != Job.Type.HAUL or not matches.call(job):
			continue
		var carrier := job.claimed_by as Worker
		if carrier != null:
			if carrier.state != Worker.State.TO_PICKUP:
				continue
			if carrier.workplace != null:
				carrier.begin(GoToWorkTask.new(_service))   # a storehouse hauler walks back
			else:
				carrier.drop_task()
		board.cancel(job)


## Builders working elsewhere switch to the first site, as long as it has room for them.
## A free hauler building elsewhere only leaves if the site's BUILD job is still unclaimed
## (otherwise it would have nothing to do there and go straight back).
func _call_builders_to(site: PlacedBuilding) -> void:
	var job := site.construction.build_job
	var job_free := job != null and job.state == Job.State.OPEN
	for worker in workers:
		var other := worker.building_site()
		if other == null or other == site or builders_at(workers, site) >= site.type.max_builders:
			continue
		if _service.find_path_to_building(worker.tile, site).is_empty() and worker.tile != site.entrance_cell():
			continue
		if worker.task is SiteBuildTask:
			worker.begin(SiteBuildTask.new(site, _service))
		elif job_free:
			worker.finish_building(board)   # a free hauler claims the first site's job next
			job_free = false


## A construction site: haul jobs for each missing material (from the warehouses and piles
## cheapest to walk from, up to `job_size` per load), or one BUILD job when everything is in.
func _plan_site(site: PlacedBuilding) -> void:
	if not site.can_be_worked_on():
		return
	var construction := site.construction
	if construction.has_all_materials():
		var job := construction.build_job
		if job == null or job.state == Job.State.CANCELLED or job.state == Job.State.DONE:
			construction.build_job = board.post_build(site)
		if construction.build_first:
			_call_builders_to(site)
		return
	for resource in construction.cost():
		_request_goods(site, resource)


## A staffed building with recipe inputs (sawmill) asks for them like a site asks for materials.
## Nobody assigned = nothing is brought, so an empty workshop hoards no goods.
func _request_inputs(building: PlacedBuilding) -> void:
	var production := building.type.production
	if production == null or _state.assigned_workers(building).is_empty() \
			or _state.orders.is_stopped(building):
		return
	for resource in production.inputs:
		for accepted in [resource] + resource.substitutes:
			_request_goods(building, accepted)


## A pen with a herder asks for feed, the way a workshop asks for its inputs.
func _request_feed(pen: PlacedBuilding) -> void:
	herds.update_status(pen)
	var feed := pen.herd.type.feed
	var looked_after := pen.herd.type.product == null or not _state.assigned_workers(pen).is_empty()
	if feed != null and pen.herd.count > 0 and looked_after:
		_request_goods(pen, feed)


## Haul jobs bringing `resource` to `target` from the warehouses and piles cheapest to walk from,
## up to `job_size` per load, until its free room is asked for.
func _request_goods(target: PlacedBuilding, resource: ResourceDef) -> void:
	for source in _sources_by_walking_cost(target, resource):
		while true:
			var amount := mini(job_size, mini(board.unrequested_room(target, resource),
					board.unrequested_goods(source, resource)))
			if amount <= 0 or board.post_haul(source, target, resource, amount) == null:
				break
		if board.unrequested_room(target, resource) <= 0:
			break


## Piles and finished warehouses that have this resource unrequested, cheapest walk to the
## site first. Ones that can't reach the site are left out.
func _sources_by_walking_cost(site: PlacedBuilding, resource: ResourceDef) -> Array[PlacedBuilding]:
	var ranked: Array[Array] = []
	for candidate in _state.buildings:
		if candidate.is_owned_pile() or (not candidate.type.is_pile and not candidate.is_warehouse()):
			continue
		if board.unrequested_goods(candidate, resource) <= 0:
			continue
		var cost := _service.building_route_cost(candidate, site)
		if cost >= 0.0:
			ranked.append([cost, candidate])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as float) < (b[0] as float))
	var result: Array[PlacedBuilding] = []
	for entry in ranked:
		result.append(entry[1])
	return result


## Builders standing at their site add the time passed to its progress. When a site has had
## enough work it turns into the real building.
func _build(delta: float) -> void:
	for worker in workers:
		if not worker.is_building():
			continue
		var site := worker.building_site()
		if site == null or not site.can_be_worked_on():
			worker.finish_building(board)   # finished by another builder this frame, or paused
			continue
		site.construction.progress += worker.work_progress(delta)
		if site.construction.is_built():
			_complete_site(site)


## A site has had enough work: every worker going to or building it stops (builders go back
## to their workshop), an unclaimed BUILD job is dropped, and the real building appears.
func _complete_site(site: PlacedBuilding) -> void:
	var job := site.construction.build_job
	site.construction.build_job = null
	for worker in workers:
		if worker.is_building() and worker.building_site() == site:
			earned.add(worker, EarnedNameDef.Deed.BUILDINGS, 1)
	_stop_builders_of(site)
	if job != null and job.state == Job.State.OPEN:
		board.cancel(job)
	_state.finish_construction(site)


## Ends the build work of every worker heading to or working on this site.
func _stop_builders_of(site: PlacedBuilding) -> void:
	for worker in workers:
		if worker.building_site() == site:
			worker.finish_building(board)


## How many workers are going to or building this site (haulers with its BUILD job and builders).
static func builders_at(all_workers: Array[Worker], site: PlacedBuilding) -> int:
	return all_workers.filter(func(worker: Worker) -> bool: return worker.building_site() == site).size()


## Posts haul jobs only for piles of goods (used when a new warehouse appears).
func plan_pile_jobs() -> void:
	board.prune_stale_requests()
	for source in _state.buildings:
		if source.type.is_pile and not source.is_owned_pile():
			_post_pile_hauls(source)


func _post_pile_hauls(pile: PlacedBuilding) -> void:
	for resource in pile.storage.resources_inside():
		_post_hauls(pile, resource)


## A pile with nothing left in it disappears, but only when no job still starts or ends
## there (a worker may still be on the way with the last load).
func _remove_finished_piles() -> void:
	for building in _state.buildings.duplicate():
		if building.type.is_pile and not building.is_owned_pile() and building.storage.is_empty() and not _has_job_at(building):
			_state.remove_building(building)


func _has_job_at(building: PlacedBuilding) -> bool:
	for job in board.open_jobs() + board.claimed_jobs():
		if job.source == building or job.target == building:
			return true
	return false


func _post_hauls(source: PlacedBuilding, resource: ResourceDef) -> void:
	var first_load := _load_size(source, resource)
	if first_load <= 0:
		return
	for store in _stores_by_walking_cost(source, resource, first_load):
		while true:
			var amount := _load_size(source, resource)
			if amount <= 0 or board.unrequested_room(store, resource) < amount:
				break
			if board.post_haul(source, store, resource, amount) == null:
				break
		if _load_size(source, resource) <= 0:
			return


## How much to carry in the next job from this building: a full `job_size` from a producer
## (nothing until it has that much), or whatever is left, up to `job_size`, from a pile.
func _load_size(source: PlacedBuilding, resource: ResourceDef) -> int:
	var available := board.unrequested_goods(source, resource)
	if source.type.is_pile:
		return mini(available, job_size)
	var full := source.type.haul_load if source.type.haul_load > 0 else job_size
	return full if available >= full else 0


## Takes a settler out of the game (old age): their job, workplace and carried goods are given up.
func remove_worker(worker: Worker) -> void:
	worker.release_job(board)
	if _state.workplace_of(worker) != null:
		_state.unassign_worker(worker)
	worker.drop_task()
	if worker.carried_amount > 0:
		stash_carried(worker)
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
	return _roll_worker(Worker.new(type, house, house.entrance_cell()), gender)


## Lets a settler from make_newcomer() join, at the door of this house.
func take_in(worker: Worker, house: PlacedBuilding) -> void:
	worker.home = house
	worker.tile = house.entrance_cell()
	worker.walker.position = Worker.tile_centre(worker.tile)
	worker.walker.previous_position = worker.walker.position
	_register_worker(worker)


## A house with a free adult bed and an open door: `preferred` if it still is one, else any.
func house_for_newcomer(preferred: PlacedBuilding) -> PlacedBuilding:
	var options: Array[PlacedBuilding] = [preferred]
	options.append_array(_state.buildings)
	for house in options:
		if house != null and _has_free_bed(house, false) and _service.is_entrance_open(house):
			return house
	return null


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


func _register_worker(worker: Worker) -> Worker:
	worker.settler_id = next_settler_id
	next_settler_id += 1
	worker.use_service(_service)
	worker.village_effects = _state.effects
	worker.life_def = life.def()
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
		worker_levelled_up.emit(worker, skill, reached))
	worker.gathered.connect(func(resource: ResourceDef, amount: int) -> void:
		_state.ledger.record(DailyLedger.MADE, resource, amount)
		earned.add(worker, EarnedNameDef.Deed.GATHERED, amount, resource))
	worker_spawned.emit(worker)
	return worker


## Gives a worker the hunger rules and the way to start a meal. `fresh` = start at full hunger.
## Restored workers keep the hunger the save file sets afterwards.
func _apply_hunger_def(worker: Worker, fresh: bool) -> void:
	worker.hunger_def = hunger_def
	worker.meal_planner = _make_meal.bind(worker)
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
## trains (see Worker.skills), and of those the cheapest to walk to its door. Null if no free
## worker can reach it. Used by the Jobs tab's auto-assign.
func best_free_worker(building: PlacedBuilding) -> Worker:
	var best: Worker = null
	var best_level := -1
	var best_cost := INF
	for worker in workers:
		if _state.workplace_of(worker) != null or not worker.can_work_as(building.type.required_profession):
			continue
		var path := _service.find_path_to_building(worker.tile, building)
		if path.is_empty() and worker.tile != building.entrance_cell():
			continue
		var level := worker.skills.level(WorkerRanking.skill_for(worker, building))
		var cost := _service.path_cost(path)
		if level > best_level or (level == best_level and cost < best_cost):
			best_level = level
			best_cost = cost
			best = worker
	return best


## Buildings with a `production` make `amount` of their `output` every `interval_seconds`.
## A building with worker slots only produces while assigned workers are inside; each one adds
## its own work speed (skill, traits, hunger) and trains its skill. A building with recipe
## `inputs` (sawmill) only works while all of them are inside and its output has room, and uses
## them up each cycle; otherwise its status says why and the timer waits.
func _produce(delta: float) -> void:
	for building in _state.buildings:
		var def := building.type
		var production := def.production
		if building.is_under_construction() or def.output == null or production == null or production.interval_seconds <= 0.0:
			continue
		if _state.orders.is_stopped(building):
			building.set_stop_reason(_state.orders.stop_reason(building))
			continue   # the timer waits
		building.set_stop_reason("")
		var has_recipe := not production.inputs.is_empty()
		if has_recipe:
			var blocked := recipe_status(building)
			building.set_status(blocked if not _state.assigned_workers(building).is_empty() else "")
			if blocked != "":
				continue   # missing inputs or output full: the timer waits
		if def.hunts and life.def() != null:
			var near := _state.life.animals.any(func(cell: Vector2i) -> bool:
				return Vector2(cell - building.grid_position).length() <= def.work_radius)
			building.set_status("" if near else "No game nearby")
			if not near:
				continue
		var progress := delta
		if def.worker_slots > 0:
			progress = 0.0
			for worker in workers_inside(building):
				progress += worker.work_progress(delta)
			if progress <= 0.0:
				continue   # nobody inside: the timer waits
		var timer: float = _production_timers.get(building, 0.0) + progress
		while timer >= production.interval_seconds:
			if has_recipe and not _use_inputs(building):
				break
			timer -= production.interval_seconds
			var amount := production.amount
			if def.hunts and life.def() != null:
				if not Wildlife.hunt(_state, building.grid_position, def.work_radius):
					break
				amount += life.def().dog_hunt_bonus if _state.life.dogs > 0 else 0
			if def.requires_deposit != null:
				amount = _state.underground.draw(building.cells(), def.requires_deposit, mini(amount, building.storage.free_space(def.output)))
				building.set_status("" if amount > 0 else "Deposit empty")
			_state.ledger.record(DailyLedger.MADE, def.output, building.storage.add_produced(def.output, amount))
		# If the store is full or the inputs ran out, don't save up time for a burst later.
		if building.storage.free_space(def.output) == 0 or (has_recipe and recipe_status(building) != ""):
			timer = minf(timer, production.interval_seconds)
		_production_timers[building] = timer


## Scholars inside add research points to the active research and train their skill.
## With nothing picked they just wait.
func _study(delta: float) -> void:
	for building in _state.buildings:
		var rate := building.type.research_per_second
		if rate <= 0.0 or building.is_under_construction():
			continue
		if _state.orders.is_stopped(building):
			continue
		var staffed := not _state.assigned_workers(building).is_empty()
		building.set_status("No research picked" if staffed and _state.research.active == null else "")
		for worker in workers_inside(building):
			if _state.research.active == null:
				break
			_state.research.add_points(worker.work_progress(delta) * rate)


## Why a building with a recipe can't work right now: "Needs wood" (the first missing input),
## "Output full", or "" when it can.
static func recipe_status(building: PlacedBuilding) -> String:
	var production := building.type.production
	for resource in production.inputs:
		if _inputs_inside(building, resource) < production.inputs[resource]:
			return "Needs " + resource.display_name.to_lower()
	if building.storage.free_space(building.type.output) < production.amount:
		return "Output full"
	return ""


## Uses up one cycle's inputs. False (and nothing used) if the recipe can't run.
func _use_inputs(building: PlacedBuilding) -> bool:
	if recipe_status(building) != "":
		return false
	var inputs := building.type.production.inputs
	for resource in inputs:
		var left := inputs[resource]
		for accepted in [resource] + resource.substitutes:   # the real input first, then stand-ins
			var taken := building.storage.remove_available(accepted, left)
			_state.ledger.record(DailyLedger.USED, accepted, taken)
			left -= taken
	return true


## How much of an input is inside, counting its substitutes (coal + charcoal).
static func _inputs_inside(building: PlacedBuilding, resource: ResourceDef) -> int:
	var total := building.storage.available_to_take(resource)
	for accepted in resource.substitutes:
		total += building.storage.available_to_take(accepted)
	return total


## Warehouses that can take `amount` of the resource, cheapest walk from the source first.
## Warehouses nobody can walk to are left out. Only warehouses take deliveries: piles and
## producers never do.
func _stores_by_walking_cost(source: PlacedBuilding, resource: ResourceDef, amount: int) -> Array[PlacedBuilding]:
	var ranked: Array[Array] = []
	for candidate in _state.buildings:
		if candidate == source or not candidate.is_warehouse():
			continue
		if board.unrequested_room(candidate, resource) < amount:
			continue
		var cost := _service.building_route_cost(source, candidate)
		if cost >= 0.0:
			ranked.append([cost, candidate])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as float) < (b[0] as float))
	var result: Array[PlacedBuilding] = []
	for entry in ranked:
		result.append(entry[1])
	return result


## Homeless settlers move into free beds of finished houses (adults into adult beds, children
## into child beds). Nobody spawns: the population only changes through other rules.
func settle_homeless() -> void:
	var penalty := _state.rules.homeless_work_multiplier if _state.rules != null else 1.0
	for worker in workers:
		worker.homeless_work_multiplier = penalty
		if worker.home != null:
			continue
		var home := _best_house_for(worker)
		if home != null:
			worker.home = home
			worker.state_changed.emit()
	family.update_couples()


## The house with a free bed for this settler. An adult prefers a house where it makes a couple
## (the one adult living there is of the other gender); otherwise any free bed, same gender allowed.
func _best_house_for(worker: Worker) -> PlacedBuilding:
	var fallback: PlacedBuilding = null
	for building in _state.buildings:
		if not _has_free_bed(building, worker.is_child()):
			continue
		if not worker.is_child() and completes_couple(building, worker.is_female()):
			return building
		if fallback == null:
			fallback = building
	return fallback


## True if exactly one adult lives here and its gender differs from `female` (a free adult bed
## is needed for the second one, checked by the caller).
func completes_couple(building: PlacedBuilding, female: bool) -> bool:
	var adults := workers_of(building).filter(func(worker: Worker) -> bool: return not worker.is_child())
	return adults.size() == 1 and adults[0].is_female() != female


## A finished house with a free adult (or child) bed, or null.
func house_with_free_bed(child: bool) -> PlacedBuilding:
	for building in _state.buildings:
		if _has_free_bed(building, child):
			return building
	return null


func has_free_bed(building: PlacedBuilding, child: bool) -> bool:
	return _has_free_bed(building, child)


func _has_free_bed(building: PlacedBuilding, child: bool) -> bool:
	if not building.type.is_house() or building.is_under_construction():
		return false
	var beds := building.type.child_beds if child else building.type.adult_beds
	var used := workers_of(building).filter(func(worker: Worker) -> bool: return worker.is_child() == child)
	return used.size() < beds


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
	if worker.job == null and worker.log_pile == null and worker.carried_amount > 0:
		if worker.workplace != null:
			worker.workplace.storage.cancel_reserved_space(worker.carried_resource, worker.carried_amount)
		stash_carried(worker)
	if building != null:
		worker.go_to_work(building, board, _service)
	else:
		worker.leave_work()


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


## A new building or road can block or change routes. Every busy worker checks its
## route, then every job whose target can no longer be reached is cancelled.
func _revalidate_all() -> void:
	for worker in workers:
		worker.revalidate(board, _service)
	_cancel_jobs_with_unreachable_targets()


func _cancel_jobs_with_unreachable_targets() -> void:
	var jobs: Array[Job] = board.open_jobs() + board.claimed_jobs()
	for job in jobs:
		if job.type == Job.Type.BUILD:
			continue   # a builder's walk is checked by Worker.revalidate; the site just waits
		# A pickup whose entrance is blocked or boxed in is not the target's fault: that job just waits (it stays open).
		if not _service.is_entrance_open(job.source) or _service.is_boxed_in(job.source.entrance_cell()):
			continue
		if _service.building_route_cost(job.source, job.target) >= 0.0:
			continue
		var worker := job.claimed_by as Worker
		if worker != null:
			worker.release_job(board)
		board.cancel(job)


func _on_worker_tile_entered(cell: Vector2i, worker: Worker) -> void:
	if wear != null and wear.record_step(cell):
		earned.add(worker, EarnedNameDef.Deed.PATHS_WORN, 1)


## A building was demolished: its jobs are cancelled, its workers lose their home, and
## everyone busy plans again (the freed tiles may give shorter routes).
func _on_building_removed(building: PlacedBuilding) -> void:
	_production_timers.erase(building)
	_cancel_jobs_of(building)
	_stop_builders_of(building)
	for worker in workers_of(building):
		worker.home = null
		worker.home_chosen = false
	_revalidate_all()


## A building arrived at its new spot: hauls to and from it are dropped (they are planned
## again), and whoever is inside or walking to the old door sets off for the new one.
func _on_building_moved(building: PlacedBuilding, _old_cells: Array[Vector2i]) -> void:
	_cancel_jobs_of(building)
	for worker in workers:
		if worker.task is GoToWorkTask and worker.workplace == building:
			worker.begin(GoToWorkTask.new(_service))
		elif worker.task is HomeTask and worker.destination_building() == building:
			worker.begin(HomeTask.new(routine, _service))
		elif worker.task is TavernTask and worker.destination_building() == building:
			worker.begin(TavernTask.new(building, routine, _service))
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
	var left := _state.stockpile.add_near({resource: worker.carried_amount}, worker.tile)
	var pile_type := _state.rules.pile_type if _state.rules != null else null
	if not left.is_empty() and pile_type != null:
		var spot: Variant = _state.find_building_spot(pile_type, worker.tile)
		if spot != null:
			_state.add_pile(pile_type, spot, 0, left)
			left = {}
	worker.carried_amount = left.get(resource, 0)
	if worker.carried_amount == 0:
		worker.carried_resource = null


## Cancels every job that picks up from or delivers to this building. A worker on such a
## job lets go of it first (goods being carried go back to the pickup building), and the
## promises made on the other building are given back.
func _cancel_jobs_of(building: PlacedBuilding) -> void:
	var jobs: Array[Job] = board.open_jobs() + board.claimed_jobs()
	for job in jobs:
		if job.source != building and job.target != building:
			continue
		var worker := job.claimed_by as Worker
		if worker != null:
			worker.release_job(board)
		board.cancel(job)
