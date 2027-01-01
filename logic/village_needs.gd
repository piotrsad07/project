class_name VillageNeeds
extends RefCounted
## What the settlement needs right now, for the "Village needs" note: red (people suffer),
## amber (something is stuck) and green (good news). Worked out live from the game state; a
## line keeps the time it first appeared while the problem lasts. Nothing is saved: after a
## load the lines are simply worked out again and green news is gone.

enum Severity { RED, AMBER, GREEN }

const MAX_TEXT := 40
## The "idle settlers, jobs open" line (clicking it goes to one).
const IDLE_KEY := "idle"
const STRANGER_KEY := "stranger"
const CAMP_KEY := "camp"
const ESCORT_KEY := "escort"
## The "a wish can be granted" line (clicking it opens the Village scroll).
const WISH_KEY := "wish"
const JOURNEY_KEY := "journey"
const MASTER_KEY := "master"
const QUARREL_KEY := "quarrel"
## The start of a burning building's key; these can't be hidden.
const FIRE_KEY := "fire:"

signal changed
## Food became short or someone is hungry. Sent again only after a whole day without either.
signal food_ran_low(text: String)
## Sent after every recheck, changed or not.
signal rechecked


class Line extends RefCounted:
	var severity: VillageNeeds.Severity = VillageNeeds.Severity.AMBER
	var text: String = ""
	var key: String = ""
	var since_hours: float = 0.0
	var building: PlacedBuilding = null
	var cell: Vector2i = Vector2i.ZERO
	var has_cell: bool = false
	## Hidden from the note by the player; the Village scroll still lists it.
	var hidden: bool = false

	## True if a click on the line goes somewhere.
	func is_clickable() -> bool:
		return building != null or has_cell or key == VillageNeeds.IDLE_KEY or key == VillageNeeds.CAMP_KEY or key == VillageNeeds.ESCORT_KEY or key == VillageNeeds.WISH_KEY


var _state: GameState
var _system: WorkerSystem
var _def: VillageNeedsDef
var _hunger: HungerDef
var _foods: Array[ResourceDef] = []
var _resources: Array[ResourceDef] = []
var _warmth: WarmthSystem
var _links: WeakestLink
var _illness: IllnessSystem
var _population: PopulationSystem
var _stories: LifeStories
## key -> game hours when the problem was first seen.
var _since: Dictionary[String, float] = {}
## key -> Line of a green "finished" note, kept for green_hold_hours.
var _greens: Dictionary[String, Line] = {}
var _lines: Array[Line] = []
## Every line, also those the note has no room for.
var _all: Array[Line] = []
var _signature: String = ""
var _accumulated: float = 0.0

var _food_looked := false
var _food_last_low := -INF


func setup(state: GameState, system: WorkerSystem, def: VillageNeedsDef, hunger_def: HungerDef, catalog: ResourceCatalog) -> void:
	_state = state
	_system = system
	_def = def
	_hunger = hunger_def
	_resources = catalog.resources
	state.stranger_changed.connect(_recompute)
	state.welcome_rule_changed.connect(_recompute)
	state.wish_granted.connect(_recompute.unbind(1))
	for resource in catalog.resources:
		if resource.food_value > 0.0:
			_foods.append(resource)
	state.construction_finished.connect(_on_construction_finished)
	state.need_dismissed.connect(_recompute)
	state.bandits.changed.connect(_recompute)
	_recompute()


## Turns on the warning to store fuel before winter.
func set_warmth(warmth: WarmthSystem) -> void:
	_warmth = warmth
	_recompute()


## Turns on naming the weakest link: why goods run short (see WeakestLink).
func set_weakest_link(links: WeakestLink) -> void:
	_links = links
	_recompute()


## Turns on the lines about ill settlers.
func set_illness(illness: IllnessSystem) -> void:
	_illness = illness
	_recompute()


## Lets the stranger's line say why the automatic welcome holds back.
func set_population(population: PopulationSystem) -> void:
	_population = population
	_recompute()


## Counts this much time as already passed, so the recheck doesn't land on the same step as the
## other periodic jobs (see WorkerSystem._plan_timer).
func start_part_way(seconds: float) -> void:
	_accumulated = seconds


## Call with the game seconds that passed; the lines are rechecked every recompute_seconds.
func tick(game_seconds: float) -> void:
	_accumulated += game_seconds
	if _accumulated >= _def.recompute_seconds:
		_accumulated = 0.0
		_recompute()


## The lines to show: red first, then amber, then green; newest first; at most max_lines.
func lines() -> Array[Line]:
	return _lines


## Every need, not only the ones the note has room for (same order).
func all_lines() -> Array[Line]:
	return _all


## Problems (red and amber), and the wish reminder, that did not fit on the note.
func more_count() -> int:
	return _shown_lines().slice(_lines.size()).filter(func(line: Line) -> bool: return line.severity != Severity.GREEN or line.key == WISH_KEY).size()


## A finished watchtower sees tomorrow's storm or flood coming.
func _collect_warnings(found: Array[Line]) -> void:
	var tower: PlacedBuilding = null
	for building in _state.buildings:
		if building.type.warns_weather and not building.is_under_construction():
			tower = building
			break
	if tower == null:
		return
	var tomorrow := _state.clock.day() + 1
	var weather := WeatherService.on_day(_state.rules.weather, _state.clock, tomorrow)
	var text := ""
	if WeatherService.is_flood_day(_state.rules.weather, _state.clock, tomorrow):
		text = "Flood expected tomorrow"
	elif weather != null and weather.is_severe:
		text = "%s expected tomorrow" % weather.display_name
	if text != "":
		found.append(_make_line(Severity.AMBER, text, "weather", tower))


func _on_construction_finished(building: PlacedBuilding, _site: ConstructionSite) -> void:
	var key := "done:%d" % building.get_instance_id()
	var line := _make_line(Severity.GREEN, "%s finished" % building.display_name, key, building)
	line.since_hours = _state.clock.total_hours
	_greens[key] = line
	_recompute()


func _recompute() -> void:
	var now := _state.clock.total_hours
	var found: Array[Line] = []
	_collect_red(found)
	_collect_amber(found)
	_collect_warnings(found)
	_collect_green(found, now)
	var seen: Dictionary[String, float] = {}
	for line in found:
		if line.severity != Severity.GREEN:
			line.since_hours = _since.get(line.key, now)
			seen[line.key] = line.since_hours
	_since = seen
	_watch_food(found, now)
	found.sort_custom(_is_before)
	_all = found
	for key in _state.dismissed_needs.keys():
		if _state.dismissed_needs[key] <= now:
			_state.dismissed_needs.erase(key)
	for line in found:
		line.hidden = _state.dismissed_needs.has(line.key)
	_lines = _shown_lines().slice(0, _def.max_lines)
	_emit_if_visible_changed()
	rechecked.emit()


func _watch_food(found: Array[Line], now: float) -> void:
	for line in found:
		if line.key == "low_food" or line.key == "hungry":
			# The first look (a new or loaded village) only takes note.
			if _food_looked and now - _food_last_low >= _state.clock.def.hours_per_day:
				food_ran_low.emit(line.text)
			_food_last_low = now
			break
	_food_looked = true


func _shown_lines() -> Array[Line]:
	return _all.filter(func(line: Line) -> bool: return not line.hidden)


## The next thing to work towards, when the note has room for it.
func _collect_red(found: Array[Line]) -> void:
	var settlers := _system.workers.size()
	var hungry := _system.workers.filter(func(worker: Worker) -> bool: return worker.hunger_status != "").size()
	if hungry > 0:
		found.append(_make_line(Severity.RED, "%d %s hungry, no food" % [hungry, _settlers_word(hungry)], "hungry"))
	var homeless := _system.workers.filter(func(worker: Worker) -> bool: return worker.home == null).size()
	if homeless > 0:
		found.append(_make_line(Severity.RED, "%d %s no home" % [homeless, "settler has" if homeless == 1 else "settlers have"], "homeless"))
	_collect_illness(found)
	var cold := _state.buildings.filter(func(building: PlacedBuilding) -> bool: return building.is_cold)
	if not cold.is_empty():
		var text := "%d %s no firewood" % [cold.size(), "home has" if cold.size() == 1 else "homes have"]
		found.append(_make_line(Severity.RED, text, "cold", cold[0]))
	for building in _system.fire.burning():
		var alarm := "%s is on fire!" % building.display_name
		if _system.fire.water_spot(building) == null:
			alarm = "%s burns: no water!" % building.display_name
		found.append(_make_line(Severity.RED, alarm, FIRE_KEY + str(building.get_instance_id()), building))
	if settlers > 0 and _state.stockpile.warehouses().is_empty():
		found.append(_make_line(Severity.RED, "No storehouse", "nostorehouse"))


## Red while the ill get no care, amber while they do.
func _collect_illness(found: Array[Line]) -> void:
	var ill := _illness.ill_workers().size() if _illness != null else 0
	if ill == 0:
		return
	if not _illness.has_healer():
		found.append(_make_line(Severity.RED, "%d ill, no healer" % ill, "ill"))
	elif _illness.remedy_stock() < _illness.def.remedy_per_patient:
		found.append(_make_line(Severity.RED, "%d ill, no herbs" % ill, "ill"))
	else:
		found.append(_make_line(Severity.AMBER, "%d %s ill, in care" % [ill, _settlers_word(ill)], "ill"))


## Gives the note the questions of fortune seekers, the wandering master and quarrels.
func set_stories(stories: LifeStories) -> void:
	_stories = stories


func _collect_amber(found: Array[Line]) -> void:
	if _state.bandits.has_camp() and not _state.bandits.found:
		found.append(_make_line(Severity.AMBER, "Bandits are camped somewhere: send a scout", CAMP_KEY, null))
	if _state.stranger != null:
		var blocker := _population.welcome_blocker() if _population != null else ""
		var waiting := "A stranger waits at the gate" if blocker == "" else "Stranger waits: %s" % blocker
		found.append(_make_line(Severity.AMBER, waiting, STRANGER_KEY, _state.stranger.person.home))
	if _stories != null and _stories.caravans.plea_place() != null:
		found.append(_make_line(Severity.AMBER, "A family in %s asks for an escort" % _stories.caravans.plea_place().name,
				ESCORT_KEY, null))
	if _stories != null and _stories.journey.asker() != null:
		var who := _stories.journey.asker()
		found.append(_make_line(Severity.AMBER, "%s asks to leave" % who.first_name, JOURNEY_KEY, null))
	if _stories != null and _stories.master.phase == MasterSystem.Phase.ASKING:
		found.append(_make_line(Severity.AMBER, "A master asks to stay", MASTER_KEY, null))
	var feuding: Array[Worker] = []
	if _stories != null:
		feuding = _stories.quarrels.pair()
	if not feuding.is_empty():
		var words := "%s and %s want your judgement" % [feuding[0].first_name, feuding[1].first_name]
		found.append(_make_line(Severity.AMBER, words, QUARREL_KEY, null))
	var food_low := _system.workers.size() > 0 and not _state.stockpile.warehouses().is_empty() \
			and _food_meals() < _def.low_food_meals
	var why: WeakestLink.Finding = _links.for_food(_foods) if food_low and _links != null else null
	_collect_buildings(found, why.cause if why != null else "")
	if food_low:
		var food_text := why.text() if why != null else "Food is running low"
		found.append(_make_line(Severity.AMBER, food_text, "low_food", why.building if why != null else null))
	var worn := _system.workers.filter(func(worker: Worker) -> bool: return worker.has_worn_tool()).size()
	if worn > 0:
		var tool_text := "%d %s a worn-out tool" % [worn, "settler has" if worn == 1 else "settlers have"]
		found.append(_make_line(Severity.AMBER, tool_text, "worn_tools"))
	var short := _warmth.shortfall_for_next_season() if _warmth != null else 0
	if short > 0:
		found.append(_make_line(Severity.AMBER, "Winter is near: %d more wood needed" % short, "winter_fuel"))
	var unhappy := _system.happiness.unhappy_count()
	if unhappy > 0:
		found.append(_make_line(Severity.AMBER, "%d unhappy %s" % [unhappy, _settlers_word(unhappy)], "unhappy"))
	_collect_dry(found)
	_collect_refused(found)
	_collect_unused(found)
	var idle := _idle_free_workers()
	if idle > 0 and _has_free_job_slot():
		found.append(_make_line(Severity.AMBER, "%d idle %s, jobs open" % [idle, "settler" if idle == 1 else "settlers"], IDLE_KEY))


## Stuck buildings and sites. One that waits for goods names the weakest link instead of
## itself, and points at it; the same cause is listed only once (`food_cause` is already told
## by the food line).
func _collect_buildings(found: Array[Line], food_cause: String) -> void:
	var told: Dictionary[String, bool] = {food_cause: true}
	for building in _state.buildings:
		var listed := building.status != "" and not _def.ignored_statuses.has(building.status)
		if not listed and not building.is_under_construction():
			continue
		var why: WeakestLink.Finding = null
		if _links != null and (building.is_under_construction() or building.status.begins_with("Needs ")):
			why = _links.for_building(building)
		# By cell, not instance, so a hidden line stays hidden after loading.
		var key := "status:%d,%d" % [building.grid_position.x, building.grid_position.y]
		if why != null:
			# "No storehouse takes flour" has a line of its own (see _collect_refused).
			if not told.has(why.cause) and not why.cause.begins_with(WeakestLink.NO_STORE_TAKES.trim_suffix("%s")):
				told[why.cause] = true
				# keyed by the cause, so the line stays when another building takes it over
				found.append(_make_line(Severity.AMBER, why.text(), "status:" + why.cause, why.building if why.building != null else building))
		elif listed:
			var text := "%s: %s" % [building.display_name, building.status.left(1).to_lower() + building.status.substr(1)]
			found.append(_make_line(Severity.AMBER, text, key, building))


## A good is being made but nobody works where it is used up.
func _collect_unused(found: Array[Line]) -> void:
	for resource in _def.unused_goods_text:
		var maker: PlacedBuilding = null
		var used := false
		for building in _state.buildings:
			if _state.assigned_workers(building).is_empty():
				continue
			if building.output() == resource and not building.work_paused:
				maker = building
			if building.recipe() != null and building.recipe().inputs.has(resource):
				used = true
		if maker != null and not used:
			found.append(_make_line(Severity.AMBER, _def.unused_goods_text[resource], "unused:%s" % resource.id, maker))


## Goods waiting in a pile or a workshop that no storehouse accepts any more.
func _collect_refused(found: Array[Line]) -> void:
	for resource in _resources:
		if not _refused_everywhere(resource):
			continue
		for building in _state.buildings:
			if _waits_in(building, resource):
				var text := _def.no_store_text % resource.display_name.to_lower()
				found.append(_make_line(Severity.AMBER, text, "nostore:%s" % resource.id, building))
				break


## True if a storehouse has switched the good off and none accepts it.
func _refused_everywhere(resource: ResourceDef) -> bool:
	var switched_off := false
	for warehouse in _state.stockpile.warehouses():
		if warehouse.storage.can_hold(resource):
			if warehouse.storage.accepts(resource):
				return false
			switched_off = true
	return switched_off


## True if this pile, or this workshop as its product, holds the good for hauling.
func _waits_in(building: PlacedBuilding, resource: ResourceDef) -> bool:
	if building.is_under_construction() or building.is_warehouse() or building.is_owned_pile():
		return false
	var hauled := building.type.is_pile or QualityGoods.base_of(resource) in building.type.outputs() or building.type.extra_outputs.has(resource) \
			or building.type.side_goods.has(resource)
	return hauled and building.storage.get_amount(resource) > 0


## Buildings that burn and have no well or lake close by (from shortly before fires can start).
func _collect_dry(found: Array[Line]) -> void:
	var fire := _system.fire.def()
	if fire == null or _state.clock.day() < fire.grace_days - 1:
		return
	var dry: Array[PlacedBuilding] = []
	for building in _state.buildings:
		if _system.fire.can_catch_fire(building):
			var distance := _system.fire.water_distance(building)
			if distance < 0.0 or distance > fire.water_warning_distance:
				dry.append(building)
	if dry.is_empty():
		return
	var text := "%d %s far from water: add a well" % [dry.size(), "building" if dry.size() == 1 else "buildings"]
	found.append(_make_line(Severity.AMBER, text, "dry", dry[0]))


## Greens that are still fresh stay; old ones are forgotten. The feast's line lasts as long as
## its bonus does.
func _collect_green(found: Array[Line], now: float) -> void:
	_collect_wishes(found)
	if _state.effects.has(FeastService.EFFECT_ID):
		found.append(_make_line(Severity.GREEN, "Feast cheer: faster work", "feast"))
	for key in _greens.keys():
		var line := _greens[key]
		if now - line.since_hours > _def.green_hold_hours or not _state.buildings.has(line.building):
			_greens.erase(key)
		else:
			found.append(line)


## Wishes the stores can pay for now. Nothing is given automatically.
func _collect_wishes(found: Array[Line]) -> void:
	if _state.rules == null or _state.rules.life == null:
		return
	var ready: Array[String] = []
	for i in _state.life.wishes.size():
		if GrantWishCommand.new(i).is_valid(_state):
			ready.append(_state.life.wishes[i]["who"])
	if ready.is_empty():
		return
	var text := "%s's wish can be granted" % ready[0] if ready.size() == 1 else "%d wishes can be granted" % ready.size()
	found.append(_make_line(Severity.GREEN, text, WISH_KEY))


## Settlers with no workplace that stand idle (haulers busy hauling or building are not idle).
func _idle_free_workers() -> int:
	var count := 0
	for worker in _system.workers:
		if BrowseOrder.is_idle(worker):
			count += 1
	return count


func _has_free_job_slot() -> bool:
	for building in _state.buildings:
		# An empty school seat is not a job going begging.
		if building.type.lesson_skills == null and _state.free_slots(building) > 0:
			return true
	return false


func _food_meals() -> float:
	var total := 0.0
	for resource in _foods:
		total += SettlementSummary.meals_from(_state.stockpile, resource, _hunger)
	return total


func _make_line(severity: Severity, text: String, key: String, building: PlacedBuilding = null) -> Line:
	var line := Line.new()
	line.severity = severity
	line.text = text.left(MAX_TEXT) if not key.begins_with("status:") and key != "low_food" else text
	line.key = key
	line.building = building
	return line


func _settlers_word(count: int) -> String:
	return "settler" if count == 1 else "settlers"


## Red before amber before green; inside a colour the newest first (key keeps ties steady).
func _is_before(a: Line, b: Line) -> bool:
	if a.severity != b.severity:
		return a.severity < b.severity
	if a.since_hours != b.since_hours:
		return a.since_hours > b.since_hours
	return a.key < b.key


func _emit_if_visible_changed() -> void:
	var parts: Array[String] = []
	for line in _lines:
		parts.append("%s|%s" % [line.key, line.text])
	parts.append("+")
	for line in _all:
		parts.append("%s|%s|%s" % [line.key, line.text, line.hidden])
	var signature := "\n".join(parts)
	if signature != _signature:
		_signature = signature
		changed.emit()
