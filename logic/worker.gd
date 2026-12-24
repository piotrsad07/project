class_name Worker
extends RefCounted
## One worker. What it is doing right now is its `task` (a WorkerTask: HaulTask, BuildTask,
## GoToWorkTask, ChopTreeTask, FetchLogsTask); this class passes events to the task and holds
## what the tasks share (route, carried goods, state). A new kind of work is a new task file.
## An idle hauler helps out by their priorities (try_help). An assigned worker (see
## AssignWorkerCommand) never claims jobs: its base task is GoToWorkTask (walk to the door,
## then work inside); a woodcutter's building also gives it ChopTreeTask and FetchLogsTask
## (see WorkplaceSystem and ChopTreesWork).
## This class never moves anything: it only says where to walk (`route`, in tiles).
## Whatever draws the worker walks the route, keeps `tile` up to date, and calls
## on_route_finished() when it arrives.

## What the worker is doing, for the UI and tests. Tasks set it.
## HaulTask: TO_PICKUP -> TO_TARGET. BuildTask: TO_PICKUP -> WORKING. GoToWorkTask:
## TO_WORKPLACE -> AT_WORKPLACE. ChopTreeTask: TO_TREE -> CHOPPING. FetchLogsTask: TO_LOGS -> AT_LOGS.
## PlantTreeTask: TO_SPOT -> PLANTING. PickBerriesTask: TO_BUSH -> PICKING.
## ClearTileTask: TO_CLEAR -> CLEARING. ElderHelpTask: TO_HELP -> HELPING. GatherHerbsTask: TO_HERBS -> GATHERING_HERBS. HomeTask: TO_HOME -> AT_HOME. TavernTask: TO_TAVERN -> AT_TAVERN.
## PastimeTask and GatheringTask: TO_PASTIME -> PASTIME.
enum Gender { MALE, FEMALE }
enum State { IDLE, TO_PICKUP, TO_TARGET, WORKING, TO_WORKPLACE, AT_WORKPLACE, TO_TREE, CHOPPING, TO_LOGS, AT_LOGS, TO_SPOT, PLANTING, TO_BUSH, PICKING, TO_EAT, EATING, TO_FIELD, PLOWING, SOWING, HARVESTING, TO_ROCK, MINING, TO_HOME, AT_HOME, TO_TAVERN, AT_TAVERN, TO_WATER, FILLING_BUCKET, TO_FIRE, DOUSING, TO_HERBS, GATHERING_HERBS, TO_CLEAR, CLEARING, TO_HELP, HELPING, TO_PASTIME, PASTIME }

## Sent when there is a new route to walk (after claiming, after pickup, or after re-planning).
signal route_changed
## Sent when the worker steps onto a different tile (path wear counts these).
signal tile_entered(cell: Vector2i)
## Sent when the state changes (the debug label listens to this).
signal state_changed
## Sent after the worker walked its whole route and its task has dealt with the arrival.
signal arrived
## The worker picked, mined or cut goods (not goods fetched from a store or pile).
@warning_ignore("unused_signal")
signal gathered(resource: ResourceDef, amount: int)
## The worker did something that counts towards an earned name (see EarnedNameDef.Deed).
@warning_ignore("unused_signal")
signal deed_done(deed: int, amount: int)

var type: UnitDef
## What this settler does first when helping out (see try_help).
var priorities: WorkPriorities = WorkPriorities.new()
## Permanent number of this settler, never reused (the WorkerSystem gives it; 0 = none yet).
## Saves, the chronicle and relationships point at settlers with it, not with names.
var settler_id: int = 0
## settler_id of the parents, for settlers born in the village (0 = came from elsewhere).
var mother_id: int = 0
var father_id: int = 0
## The first name, e.g. "Anna" (given by the WorkerSystem). Short labels use this.
var first_name: String = ""
## The family name, e.g. "Miller" ("" = none yet).
var surname: String = ""
## A name earned by work, e.g. "the Roadmaker" ("" = none yet). See EarnedNames.
var epithet: String = ""
## The name to show in lists and messages: "Anna the Roadmaker" once earned, else
## "Anna Miller". Setting it gives a plain first name and drops the other two parts.
var display_name: String:
	get:
		var last := epithet if not epithet.is_empty() else surname
		return first_name if last.is_empty() else "%s %s" % [first_name, last]
	set(value):
		first_name = value
		surname = ""
		epithet = ""
## settler_id of the husband or wife (0 = none). FamilySystem sets it.
var partner_id: int = 0
## The first name the settler arrived with: the portrait is drawn from it, so renaming
## doesn't change their face.
var look_name: String = ""
## Progress towards earned names: EarnedNameDef id -> amount.
var deeds: Dictionary[StringName, int] = {}
## The house this worker lives in.
var home: PlacedBuilding:
	set(value):
		if home == value:
			return
		home = value
		if value != null and task is HomeTask:
			task.revalidate()   # already off duty: walk to the new home
## True when the player picked this home (SetHomeCommand): the game doesn't move them.
var home_chosen: bool = false
## The player pinned them to the top of the settler list (SetPinnedCommand).
var pinned: bool = false
## The building this worker is assigned to (null = hauler/builder). GameState decides it;
## the WorkerSystem passes it on through go_to_work() and leave_work().
var workplace: PlacedBuilding
## The tile the worker is standing on now.
var tile: Vector2i:
	set(value):
		if value == tile:
			return
		tile = value
		tile_entered.emit(value)
var state: State = State.IDLE
## The current task (null when idle).
var task: WorkerTask
## The claimed HAUL or BUILD job (set by HaulTask and BuildTask), or null.
var job: Job
## What the worker is carrying (a hauler's load, or a woodcutter bringing logs home).
var carried_resource: ResourceDef
var carried_amount: int = 0
## A woodcutter's tree: the one it walks to or chops (only meaningful in TO_TREE and CHOPPING).
var tree_cell: Vector2i
## The healer's tree: the one it gathers herbs beside (only in TO_HERBS and GATHERING_HERBS).
var herb_cell: Vector2i
## A forager's bush: the one it walks to or picks (only meaningful in TO_BUSH and PICKING).
var bush_cell: Vector2i
## A quarry worker's stone tile: the one it walks to or mines (only meaningful in TO_ROCK and MINING).
var rock_cell: Vector2i
## How full the worker is (max_hunger = just ate). WorkerSystem sets the def and the value.
var hunger: float = 100.0
var hunger_def: HungerDef
## "Hungry: no food" while hungry and no food exists, else "" (WorkerSystem keeps it up to date).
var hunger_status: String = ""
## Experience in each skill; work of the current profession trains its skill (see work_progress).
var skills: WorkerSkills = WorkerSkills.new()
## Man or woman (chooses the name list and the portrait). WorkerProfiles rolls it.
var gender: Gender = Gender.MALE
## Work speed while homeless (GameRulesDef.homeless_work_multiplier, set by WorkerSystem).
var homeless_work_multiplier: float = 1.0
## How content the settler is, 0 to 100, and why (HappinessSystem works them out).
var happiness: int = 50
var happiness_reasons: Array[HappinessReason] = []
## Work speed from happiness (1.0 without happiness rules).
var happiness_work_multiplier: float = 1.0
## Good moments still remembered: {"text", "points", "until_hours"}.
var moments: Array[Dictionary] = []
## The last few foods eaten, newest last (see record_meal).
var recent_meals: Array[ResourceDef] = []
## How many of them are kept (HappinessDef.meals_remembered).
var meals_remembered: int = 4
## A friend anywhere, a rival at the same workplace (SocialSystem sets them).
var has_friend: bool = false
var has_rival_at_work: bool = false
## Nights, evenings and taverns (null = works around the clock). WorkerSystem sets it.
var routine: DailyRoutine
## The village-wide temporary bonuses (WorkerSystem sets it; null = none).
var village_effects: VillageEffects
## The stable this settler rides a horse from (null = walks). Herd keeps it up to date.
var mount: PlacedBuilding
## Work speed from friends and rivals at the workplace (SocialSystem sets it).
var social_work_factor: float = 1.0
## Village life numbers, for the elder age (WorkerSystem sets it; null = no elders).
var life_def: LifeDef
## Work speed from an elder nearby (VillageLife sets it).
var elder_help_factor: float = 1.0
## True while this settler is cold in winter (WarmthSystem sets it and the two factors below).
var is_cold: bool = false
var cold_work_multiplier: float = 1.0
var cold_walk_multiplier: float = 1.0
## The dream for life (an AmbitionDef id, "" for none), its craft skill, and if it came true.
var ambition: StringName = &""
var ambition_skill: StringName = &""
var ambition_done: bool = false
## settler_id of the craft rival (0 = none), the day it began, and the work speed it gives.
var rival_id: int = 0
var rival_since: int = 0
var rivalry_work_factor: float = 1.0
## The skill a wandering master teaches and how much faster it grows (MasterSystem sets both).
var lesson_skill: StringName = &""
var lesson_multiplier: float = 1.0
## Days of illness left (0 = healthy) and days in a row without care (IllnessSystem).
var ill_days: int = 0
var untreated_days: int = 0
## IllnessDef.grave_after_days (IllnessSystem sets it).
var grave_after_days: int = 2
## Work and walking speed while ill (1.0 = healthy).
var sick_work_multiplier: float = 1.0
var sick_walk_multiplier: float = 1.0
## Work speed from night, weather and floods (WorkerSystem sets it). 0 = resting.
var environment_multiplier: float = 1.0
## The settler id of the godparent (0 = none).
var godparent_id: int = 0
## The heirloom held: {"name", "skill", "family"}, or empty.
var heirloom: Dictionary = {}
## Family tie numbers (null = none). WorkerSystem sets it.
var ties_def: TiesDef
## The tool rules (null = no tools). WorkerSystem sets it.
var tool_def: ToolDef
## Days of work left in the settler's tool (0 = worn out).
var tool_left: int = 0
## The clothing rules (null = no warm clothes). WorkerSystem sets it.
var clothing_def: ClothingDef
## Days the settler's warm clothes still last (0 = only plain clothes).
var clothes_left: int = 0
## Learning speed for an apprentice beside a teacher (VillageLife sets it).
var xp_multiplier: float = 1.0
## Game days lived since the last birthday (PopulationSystem counts it up).
var year_days: int = 0
## Age in years (WorkerProfiles rolls it from the unit's min_age..max_age).
var age: int = 20
## Personality traits shown in the settler panel (labels only for now).
var traits: Array[TraitDef] = []
## What the worker ate last (null = nothing yet). EatTask sets it.
var last_meal: ResourceDef
## Game hours since the last meal (-1 = never ate). HungerSystem counts it up.
var hours_since_meal: float = -1.0
## Makes the meal task for this worker (WorkerSystem sets it; returns null when there is no
## food or no hunger rules). Empty = this worker never eats.
var meal_planner: Callable = Callable()
## Seconds spent chopping the current tree.
var chop_progress: float = 0.0
## A woodcutter's log pile (the chopped tree), until it is empty. Only it takes from it.
var log_pile: PlacedBuilding
## Tiles to walk, already smoothed. Empty when idle.
var route: Array[Vector2i] = []
## Walks the route in tile units (tile (3, 5) covers x 3 to 4 and y 5 to 6; its middle is
## (3.5, 5.5)), at the unit's move_speed times the tile's speed, rounding corners. `walk()`
## moves it; WorkerSystem.move_workers() calls that every frame.
var walker: RouteWalker = RouteWalker.new()
## Seconds before the stuck check may rescue this worker again (see WorkerSystem).
var rescue_wait: float = 0.0
## The last tile of the route being walked (where the worker counts as standing on arrival).
var _route_end: Vector2i


func _init(unit_type: UnitDef, home_building: PlacedBuilding, start_tile: Vector2i) -> void:
	type = unit_type
	home = home_building
	tile = start_tile
	walker.position = tile_centre(start_tile)
	walker.previous_position = walker.position
	walker.speed = unit_type.move_speed
	if unit_type.passions != null:
		skills.base_passion = unit_type.passions.none
	walker.corner_radius = unit_type.corner_radius
	route_changed.connect(_follow_route)


## The middle of a tile, in tile units.
static func tile_centre(cell: Vector2i) -> Vector2:
	return Vector2(cell) + Vector2(0.5, 0.5)


## Lets the walker read tile speeds and round only safe corners (WorkerSystem calls this).
func use_service(service: PathfindingService) -> void:
	walker.speed_factor = func(at: Vector2) -> float:
		return service.speed_factor(Vector2i(floori(at.x), floori(at.y)))
	walker.corner_check = func(from: Vector2, to: Vector2) -> bool:
		return PathSmoother.is_line_clear(from, to, service)


## Walks for `delta` seconds along the route. On arrival the worker faces the door it came to
## use (or the tree it will chop) and its task deals with the arrival.
func walk(delta: float) -> void:
	if not walker.is_moving():
		return
	var arrived_now := walker.advance(delta)
	if is_riding():
		_train_general(SkillDef.Training.RIDING, delta)
	else:
		_train_general(SkillDef.Training.WALKING, delta)
	if carried_amount > 0:
		_train_general(SkillDef.Training.CARRYING, delta)
	tile = Vector2i(floori(walker.position.x), floori(walker.position.y))
	if arrived_now:
		_arrive()


## True while walking a route.
func is_walking() -> bool:
	return walker.is_moving()


## Safety net: if the worker is on a solid tile, or should be walking but has speed 0, it is
## put in the middle of the nearest walkable tile and plans again (or gives up its job if there
## is no way). Does nothing in normal play. True if it was rescued.
func check_stuck(service: PathfindingService) -> bool:
	var on_solid_tile := not service.is_walkable(tile)
	var cannot_move := walker.is_moving() and walker.current_speed() <= 0.0
	if not on_solid_tile and not cannot_move:
		return false
	var rescue_tile: Variant = service.nearest_walkable(tile)
	if rescue_tile == null:
		return false
	tile = rescue_tile
	walker.position = tile_centre(tile)
	walker.stop()
	revalidate()
	return true


## Re-plans start from the tile the worker stands on (route[0]), so a worker that is
## off-centre mid-walk first returns to the middle of its own tile, which is known to be
## walkable, instead of cutting straight towards the second tile. An empty route stops it.
func _follow_route() -> void:
	var waypoints: Array[Vector2] = []
	for cell in route:
		waypoints.append(tile_centre(cell))
	if not route.is_empty():
		_route_end = route[-1]
	walker.follow(waypoints)


func _arrive() -> void:
	tile = _route_end
	var building := destination_building()
	if building != null:
		var door := building.door_direction()
		walker.face(Vector2(-door.x, -door.y))   # door_direction points out of the building
	on_route_finished()
	if state == State.CHOPPING:
		walker.face(Vector2(tree_cell - tile))
	elif state == State.GATHERING_HERBS:
		walker.face(Vector2(herb_cell - tile))
	elif state == State.PICKING:
		walker.face(Vector2(bush_cell - tile))
	elif state == State.MINING:
		walker.face(Vector2(rock_cell - tile))
	elif state == State.CLEARING:
		walker.face(Vector2((task as ClearTileTask).cell - tile))
	arrived.emit()


## Text for the debug label above the worker.
func state_text() -> String:
	if hunger_status != "" and (task == null or state == State.AT_WORKPLACE):
		return hunger_status
	return task.label() if task != null else "Idle"


## Work speed: the profession's work_speed (builders 1.5), times the skill bonus of the current
## profession, times hungry_work_multiplier while hungry. Applies to work progress, not walking.
func work_speed_multiplier() -> float:
	var speed := stat(Stats.WORK_SPEED) * environment_multiplier
	speed *= village_factor(Stats.WORK_SPEED)
	if home == null:
		speed *= homeless_work_multiplier
	speed *= day_work_multiplier()
	speed *= cold_work_multiplier
	speed *= sick_work_multiplier
	var current := profession()
	if current != null:
		speed *= current.work_speed
	if hunger_def != null and hunger < hunger_def.eat_below:
		speed *= hunger_def.hungry_work_multiplier
	speed *= social_work_factor
	speed *= rivalry_work_factor
	speed *= elder_help_factor
	speed *= happiness_work_multiplier
	speed *= tool_work_multiplier()
	speed *= heirloom_work_multiplier()
	return speed


## Faster at the skill the heirloom was made for (1.0 otherwise).
func heirloom_work_multiplier() -> float:
	var skill := current_skill()
	if ties_def == null or skill == null or heirloom.get("skill", "") != String(skill.id):
		return 1.0
	return 1.0 + ties_def.heirloom_work_bonus


## True if the current profession works with a tool.
func uses_tool() -> bool:
	var current := profession()
	return tool_def != null and current != null and not current.needs_no_tool


## True if the settler needs a tool and theirs is worn out.
func has_worn_tool() -> bool:
	return uses_tool() and tool_left <= 0


## Slower work with a worn-out tool (1.0 otherwise).
func tool_work_multiplier() -> float:
	return tool_def.worn_work_multiplier if has_worn_tool() else 1.0


func take_new_tool() -> void:
	tool_left = tool_def.work_days
	state_changed.emit()


## "2 days left", "Worn out" or "Not needed".
func tool_text() -> String:
	if not uses_tool():
		return "Not needed"
	if has_worn_tool():
		return "Worn out"
	return "%d %s left" % [tool_left, "day" if tool_left == 1 else "days"]


func has_warm_clothes() -> bool:
	return clothes_left > 0


## True for an adult in plain clothes. Children stay in what their family gives them.
func needs_clothes() -> bool:
	return clothing_def != null and not has_warm_clothes() and not is_child()


func put_on_clothes() -> void:
	clothes_left = clothing_def.wear_days
	state_changed.emit()


## "Warm, 8 days left" or "Plain".
func clothes_text() -> String:
	if not has_warm_clothes():
		return "Plain"
	return "Warm, %d %s left" % [clothes_left, "day" if clothes_left == 1 else "days"]


## The boost that makes up for nights off (1.0 without a daily routine).
func day_work_multiplier() -> float:
	return routine.def.day_work_multiplier if routine != null else 1.0


## Stops work for the evening or night, if it is that time and the hands are empty (call only
## between tasks). True if the worker is now off duty.
func try_off_duty() -> bool:
	if routine == null or not routine.is_off_duty() or carried_amount > 0:
		return false
	return begin(routine.off_duty_task(self))


## True if the worker can stop right now: between tasks, at or walking to work, or building.
## Other work is finished first.
func can_stop_work() -> bool:
	return carried_amount == 0 and (task == null or task is GoToWorkTask or task is ElderHelpTask or is_building())


## True at home during the night.
func is_asleep() -> bool:
	return state == State.AT_HOME and routine != null and routine.phase() == DailyRoutine.Phase.NIGHT


## True while out of sight inside a building (workplace, house or tavern).
func is_indoors() -> bool:
	return is_at_work() or (task != null and task.is_indoors())


## The building the worker is out of sight in (null while outdoors).
func indoor_building() -> PlacedBuilding:
	if is_at_work():
		return workplace
	return destination_building() if is_indoors() else null


## The multiplier from village-wide effects for a stat (1.0 = none). Never below 0.1.
func village_factor(stat_id: StringName) -> float:
	if village_effects == null:
		return 1.0
	return maxf(1.0 + village_effects.bonus(stat_id), 0.1)


## Does `delta` seconds of timed work (chopping, planting, picking, field work, building):
## trains the current profession's skill and returns how much progress that work makes.
func work_progress(delta: float) -> float:
	if environment_multiplier <= 0.0:
		return 0.0   # resting: no work and no experience
	var progress := delta * work_speed_multiplier()
	if not _is_helping_out():
		var skill := current_skill()
		var lesson := lesson_multiplier if skill != null and skill.id == lesson_skill else 1.0
		skills.add_xp(skill, delta * xp_multiplier * lesson, stat(Stats.XP_RATE, skill))
	_train_general(SkillDef.Training.ANY_WORK, delta)
	return progress


## A worker with a job who is building or clearing is lending a hand: no job experience.
func _is_helping_out() -> bool:
	return workplace != null and (task is BuildTask or task is ClearTileTask)


## The multiplier for a stat (see Stats): 1.0 plus the bonuses of the skill levels, perks and
## traits. Job skill bonuses only count while that skill is the one in use (`for_skill`, default:
## the current profession's skill); general skills always count. Never below 0.1.
func stat(stat_id: StringName, for_skill: SkillDef = null) -> float:
	if for_skill == null:
		for_skill = current_skill()
	var total := 1.0
	if type != null and type.skills != null:
		for skill in type.skills.skills:
			if (skill.category != SkillDef.Category.JOB or skill == for_skill) and skill.affects(stat_id):
				total += skill.bonus_for(stat_id, skills.level(skill))
	for item in traits:
		for change in item.changes:
			if change.stat == stat_id and (change.skill == &"" or (for_skill != null and change.skill == for_skill.id)):
				total += change.amount
	return maxf(total, 0.1)


## Sets the walking speed from the unit's move_speed and the stats (call after levels or traits change).
func refresh_move_speed() -> void:
	walker.speed = type.move_speed * stat(Stats.MOVE_SPEED) * village_factor(Stats.MOVE_SPEED) * cold_walk_multiplier * sick_walk_multiplier * ride_factor()


## True on a horse that was fed.
func is_riding() -> bool:
	return mount != null and mount.herd.can_be_ridden()


## How much faster the horse makes this settler (1.0 on foot), better with the Riding skill.
func ride_factor() -> float:
	return mount.herd.type.mount_speed * stat(Stats.RIDE_SPEED) if is_riding() else 1.0


## Makes the settler cold or warm again (factors are 1.0 when warm).
func set_cold(cold: bool, work_factor: float, walk_factor: float) -> void:
	if cold == is_cold and work_factor == cold_work_multiplier and walk_factor == cold_walk_multiplier:
		return
	is_cold = cold
	cold_work_multiplier = work_factor
	cold_walk_multiplier = walk_factor
	refresh_move_speed()
	state_changed.emit()


## True while ill.
func is_ill() -> bool:
	return ill_days > 0


## True once an illness has gone without care for too long (other systems may leave these be).
func is_gravely_ill() -> bool:
	return is_ill() and untreated_days >= grave_after_days


## "Ill", "Gravely ill" or "".
func health_text() -> String:
	if not is_ill():
		return ""
	return "Gravely ill" if is_gravely_ill() else "Ill"


## The speeds that go with the settler's health (IllnessSystem works them out).
func set_sick_factors(work_factor: float, walk_factor: float) -> void:
	if work_factor == sick_work_multiplier and walk_factor == sick_walk_multiplier:
		return
	sick_work_multiplier = work_factor
	sick_walk_multiplier = walk_factor
	refresh_move_speed()
	state_changed.emit()


## True unless the worker is a child, an elder (for heavy work) or one of their traits refuses it.
func can_work_as(profession_def: ProfessionDef) -> bool:
	if is_child() or (is_elder() and profession_def != null and profession_def.heavy_work):
		return false
	for item in traits:
		if profession_def in item.blocked_professions:
			return false
	return true


## Trains every general skill that grows from this kind of activity.
func _train_general(training: SkillDef.Training, delta: float) -> void:
	if type == null or type.skills == null:
		return
	for skill in type.skills.skills:
		if skill.training == training and skill.category == SkillDef.Category.GENERAL:
			skills.add_xp(skill, delta, stat(Stats.XP_RATE, skill))


## The skill the current profession trains (null if the unit has no skills or none matches).
func current_skill() -> SkillDef:
	if type == null or type.skills == null:
		return null
	return type.skills.for_profession(profession())


## How much this worker can carry at once: the unit's carry_capacity times its workplace's
## carry_multiplier (3x for storehouse haulers with a cart).
func carry_capacity() -> int:
	var multiplier := workplace.type.carry_multiplier if workplace != null else 1.0
	return maxi(1, int(type.carry_capacity * multiplier * stat(Stats.CARRY_CAPACITY)))


## The message shown when this worker reaches a new level, e.g. "Aldric is now Woodcutting 3".
func level_up_message(skill: SkillDef, reached: int) -> String:
	return "%s is now %s %d" % [display_name, skill.display_name, reached]


## Current skill for the UI, e.g. "Woodcutting 2 (40%)" ("" with no skill).
func skill_text() -> String:
	var skill := current_skill()
	if skill == null:
		return ""
	var level := skills.level(skill)
	if level >= skills.cap(skill):
		return "%s %d (max)" % [skill.display_name, level]
	return "%s %d (%d%%)" % [skill.display_name, level, int(skills.level_progress(skill) * 100.0)]


## True if the worker is hungry enough to eat and carries nothing (never mid-carry).
func wants_to_eat() -> bool:
	return hunger_def != null and hunger < hunger_def.eat_below and carried_amount == 0


## If hungry, starts an EatTask (call only between tasks). True if the worker is now on its way
## to eat.
func try_start_meal() -> bool:
	if not wants_to_eat() or not meal_planner.is_valid():
		return false
	var meal: WorkerTask = meal_planner.call()
	return meal != null and begin(meal)


## Remembers a meal (EatTask calls this when the worker finishes eating).
func record_meal(food: ResourceDef) -> void:
	last_meal = food
	hours_since_meal = 0.0
	recent_meals.append(food)
	while recent_meals.size() > meals_remembered:
		recent_meals.pop_front()


## E.g. "Berries, 2 h ago", "Bread, just now" or "Nothing yet".
func last_meal_text() -> String:
	if last_meal == null or hours_since_meal < 0.0:
		return "Nothing yet"
	var hours := int(hours_since_meal)
	if hours < 1:
		return "%s, just now" % last_meal.display_name
	return "%s, %d h ago" % [last_meal.display_name, hours]


## True while younger than the unit's adult age: children take a child bed and do no jobs.
func is_child() -> bool:
	return age < type.adult_age


## Old enough to leave heavy work (LifeDef.elder_age).
func is_elder() -> bool:
	return life_def != null and life_def.elder_age > 0 and age >= life_def.elder_age


## True while doing a job on the spot (not walking there).
func is_working() -> bool:
	return state in [State.WORKING, State.AT_WORKPLACE, State.CHOPPING, State.PLANTING, State.PICKING,
			State.PLOWING, State.SOWING, State.HARVESTING, State.MINING, State.CLEARING, State.GATHERING_HERBS]


## E.g. "Woodcutter, age 21", "Farmer, elder, age 41" or "Elder, age 45".
func job_and_age_text() -> String:
	if is_elder():
		var job_name := "Elder" if workplace == null else profession_name() + ", elder"
		return "%s, age %d" % [job_name, age]
	return "%s, age %d" % [profession_name(), age]


## True for a woman (the female portrait and marker).
func is_female() -> bool:
	return gender == Gender.FEMALE


## E.g. "Carrying 10 wood".
func carrying_text() -> String:
	return "Carrying %d %s" % [carried_amount, carried_resource.display_name.to_lower()]


## The worker's profession: its workplace's (e.g. woodcutter), or its unit's default (hauler).
func profession() -> ProfessionDef:
	if workplace != null and workplace.type.required_profession != null:
		return workplace.type.required_profession
	return type.default_profession


## Profession name for the UI ("Hauler" if the unit has no default profession).
func profession_name() -> String:
	if is_child():
		return "Child"
	var current := profession()
	return current.display_name if current != null else "Hauler"


## True while inside its workplace (only then does it count for production).
func is_at_work() -> bool:
	return state == State.AT_WORKPLACE


## True while working at a construction site (a BuildTask; another task may use WORKING too).
func is_building() -> bool:
	return state == State.WORKING and (task is BuildTask or task is SiteBuildTask)


## The construction site this worker is going to build or building (null if none): a hauler's
## BUILD job (BuildTask) or a builder's site (SiteBuildTask).
func building_site() -> PlacedBuilding:
	var build := task as BuildTask
	if build != null:
		return build.job.target
	var site_task := task as SiteBuildTask
	return site_task.site if site_task != null else null


## Starts a task, dropping the current one first. False if it couldn't start.
func begin(new_task: WorkerTask) -> bool:
	_cancel_task()
	task = new_task
	new_task.worker = self
	if new_task.start():
		return true
	if task == new_task:   # (a task may already have handed over to another one)
		task = null
		_go_idle()
	return false


## The current task is done. Goes on with `next`, or back to the workplace if it has one,
## or idles.
func finish_task(next: WorkerTask = null) -> void:
	var service := task.service if task != null else null
	task = null
	if next == null and (try_start_meal() or try_off_duty()):
		return
	if next == null and workplace != null:
		next = GoToWorkTask.new(service)
	if next != null:
		begin(next)
	else:
		route = []
		_set_idle_state()


## Drops the current task early (its promises are given back) and goes idle.
func drop_task() -> void:
	_cancel_task()
	_go_idle()


## Passes time to the task (chopping and other timed work).
func tick_task(delta: float) -> void:
	if task != null:
		task.tick(delta)


## Starts the permanent job: drops any haul or build job and walks to the building's door.
## If there is no way there yet, it waits (call retry_walk_to_work later).
func go_to_work(building: PlacedBuilding, board: JobBoard, service: PathfindingService) -> void:
	release_job(board)
	_drop_woodcutting()
	_cancel_task()
	workplace = building
	begin(GoToWorkTask.new(service))


## Ends the permanent job: the worker steps out of the door and is idle (free for jobs).
## A woodcutter puts the logs it carries back on its log pile and lets everyone take from it.
func leave_work() -> void:
	_drop_woodcutting()
	_cancel_task()
	workplace = null
	_go_idle()


## An assigned worker that found no way to its workplace tries again. True if walking, there,
## or busy with other work for it.
func retry_walk_to_work(_service: PathfindingService) -> bool:
	if task is GoToWorkTask:
		return (task as GoToWorkTask).retry()
	if task == null and workplace != null:
		return begin(GoToWorkTask.new(_service))   # back from helping out
	return workplace != null and task != null


## True while the settler has a job of their own to do. Everyone else helps out by their
## priorities, also those whose workplace is paused or at its limit (elders don't: see ElderHelpTask).
func has_own_work() -> bool:
	return workplace != null and workplace.stop_reason == ""


## True if the settler can take on helping work right now: a grown-up with no work of their own
## who is idle (or only waiting at a workplace that has nothing for them).
func can_help() -> bool:
	if is_child() or is_elder() or has_own_work():
		return false
	return state == State.IDLE or task is GoToWorkTask


## Looks for helping work in the order of the priorities. Among equal priorities a job from the
## board (hauling, building) comes before clearing. True if the settler got something to do.
func try_help(board: JobBoard, service: PathfindingService, clearing: ClearingService) -> bool:
	for group in priorities.groups():
		if try_claim(board, service, group):
			return true
		if group.has(WorkPriorities.Kind.CLEAR) and clearing.try_give(self):
			return true
	return false


## If free to help, claims the nearest open job of these kinds (WorkPriorities.Kind) and starts
## walking to its pickup. True if it got one.
func try_claim(board: JobBoard, service: PathfindingService,
		kinds: Array = [WorkPriorities.Kind.BUILD, WorkPriorities.Kind.HAUL]) -> bool:
	var build := kinds.has(WorkPriorities.Kind.BUILD)
	var haul := kinds.has(WorkPriorities.Kind.HAUL)
	if not (build or haul) or not can_help():
		return false
	if routine != null and routine.is_off_duty():
		return false
	var claimed := board.claim_nearest(self, tile, service, carry_capacity(), build, haul)
	if claimed == null:
		return false
	if claimed.type == Job.Type.BUILD:
		return begin(BuildTask.new(claimed, board, service))
	return begin(HaulTask.new(claimed, board, service))


func set_priority(kind: WorkPriorities.Kind, level: int) -> void:
	priorities.set_level(kind, level)
	state_changed.emit()


## Call when the worker has walked its whole route.
func on_route_finished(_board: JobBoard = null, _service: PathfindingService = null) -> void:
	if task != null:
		task.on_arrived()


## The site is finished or gone (WorkerSystem calls this): a BUILD job ends, a builder goes
## back to its workshop. Works whether the worker is building or still on its way.
func finish_building(_board: JobBoard = null) -> void:
	if task is BuildTask:
		(task as BuildTask).finish()
	elif task is SiteBuildTask:
		(task as SiteBuildTask).finish()


## Call when a building, road or tile has changed. Re-plans the route from where the worker is
## now. If there is no way to the destination any more, the task stops (a job goes back to the
## board, goods already picked up go back to the source). True if still working on it.
func revalidate(_board: JobBoard = null, _service: PathfindingService = null) -> bool:
	return task.revalidate() if task != null else true


## Gives the current job back to the board and goes idle (nothing happens without a job).
func release_job(_board: JobBoard = null) -> void:
	if job == null:
		return
	drop_task()


## The building the worker is walking to right now (null when idle).
func destination_building() -> PlacedBuilding:
	return task.destination() if task != null else null


## Works out the smoothed route from the worker's tile to the building's entrance tile.
func plan_route_to(building: PlacedBuilding, service: PathfindingService) -> bool:
	var path := service.find_path_to_building(tile, building)
	if path.is_empty():
		return false
	route = PathSmoother.smooth(path, service)
	route_changed.emit()
	return true


## Works out the smoothed route from the worker's tile to a tile beside `cell`.
func plan_route_next_to(cell: Vector2i, service: PathfindingService) -> bool:
	var path := service.find_path_next_to(tile, cell)
	if path.is_empty():
		return false
	route = PathSmoother.smooth(path, service)
	route_changed.emit()
	return true


## Works out the smoothed route from the worker's tile to `cell` itself.
func plan_route_to_tile(cell: Vector2i, service: PathfindingService) -> bool:
	var path := service.find_path(tile, cell)
	if path.is_empty():
		return false
	route = PathSmoother.smooth(path, service)
	route_changed.emit()
	return true


## Sets the state (tasks call this) and tells the label.
func enter_state(new_state: State) -> void:
	state = new_state
	state_changed.emit()


func _cancel_task() -> void:
	if task == null:
		return
	var old := task
	task = null
	old.cancel()


func _go_idle() -> void:
	route = []
	# Tell whatever draws the worker that the old route no longer applies.
	route_changed.emit()
	_set_idle_state()


func _set_idle_state() -> void:
	enter_state(State.IDLE)


## A woodcutter stops: logs it carries go back on its pile (and the room promised at its
## workplace is freed), and the pile becomes an ordinary pile that haulers empty.
func _drop_woodcutting() -> void:
	if carried_amount > 0 and job == null:
		if log_pile != null:
			log_pile.storage.put_back(carried_resource, carried_amount)
		if workplace != null:
			workplace.storage.cancel_reserved_space(carried_resource, carried_amount)
		carried_amount = 0
		carried_resource = null
	if log_pile != null:
		log_pile.release_owner()
		log_pile = null
	chop_progress = 0.0
