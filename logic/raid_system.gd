class_name RaidSystem
extends RefCounted
## Raids on the village and the warning bell: when raiders are sighted, when they reach the map,
## what they carry off, and who goes to arms or indoors while the bell rings. CombatSystem does
## the fighting. No nodes.

signal raid_sighted(raid: Raid)
## The raiders are on the map and a battle can be copied (a fight-or-simulate scroll opens here).
signal raid_arrived(raid: Raid)
## CombatSystem's report, plus "taken": {resource id: amount, &"silver": amount}.
signal raid_ended(raid: Raid, report: Dictionary)
signal alarm_changed

const EDGE_TRIES := 40

## Who a friend's practice raid is from (VillageVisit).
const FRIEND_ORIGIN := "a friend"

var def: RaidDef = load("res://data/raids.tres")
var region_def: RegionDef = load("res://data/region.tres")
## The dice. Set rng.seed in tests.
var rng := RandomNumberGenerator.new()
## The raid on its way or under way (null = none).
var raid: Raid
## Set by WorkerSystem: raids come from the bandit camp while one stands.
var camps: CampSystem
var alarm := false
## Settler ids the bell sent to arms (the all clear lets them go).
var mustered: Array[int] = []
var last_raid_day := 0
var _state: GameState
var _system: WorkerSystem
var _service: PathfindingService
var _catalog: ResourceCatalog = load("res://data/resource_catalog.tres")


func _init(state: GameState, system: WorkerSystem, service: PathfindingService) -> void:
	_state = state
	_system = system
	_service = service
	rng.randomize()
	state.clock.hour_changed.connect(func(_hour: int) -> void: on_new_hour())
	state.clock.day_changed.connect(func(_day: int) -> void: on_new_day())
	system.combat.battle_ended.connect(_on_battle_ended)
	state.region.changed.connect(_on_region_changed)


func on_new_day() -> void:
	if raid != null or _system.combat.is_fighting():
		return
	var day := _state.clock.day()
	if day < def.from_day or _state.difficulty.raid_chance <= 0.0 or _village_raid(day):
		return
	if (last_raid_day > 0 and day - last_raid_day < def.gap_days) \
			or (camps != null and camps.is_quiet()):
		return
	if rng.randf() < chance():
		var size := rng.randi_range(def.size_min, def.size_max)
		if _state.bandits.has_camp():
			start_raid("the bandit camp", size + _state.bandits.beaten, _state.bandits.leader)
		else:
			start_raid(def.origin, size)


## The angriest hostile neighbour may send raiders. True if they set off.
func _village_raid(day: int) -> bool:
	var foe: RegionPlace = null
	for place in _state.region.living():
		if not place.hamlet and region_def.sends_raiders(place.opinion) and (foe == null or place.opinion < foe.opinion):
			foe = place
	if foe == null or _system.workers.filter(func(w: Worker) -> bool: return not w.is_child()).size() < def.min_adults:
		return false
	var war := region_def.at_war(foe.opinion)
	var gap := region_def.war_raid_gap_days if war else def.gap_days
	if (last_raid_day > 0 and day - last_raid_day < gap) \
			or rng.randf() >= (region_def.war_raid_chance if war else region_def.hostile_raid_chance) \
			* _state.difficulty.raid_chance:
		return false
	var size := rng.randi_range(region_def.war_raid_size_min, region_def.war_raid_size_max) if war \
			else rng.randi_range(def.size_min, def.size_max)
	return start_raid(foe.name, size, "", foe.id) != null


## How likely a raid is today: the richer the village, the likelier.
func chance() -> float:
	var adults := _system.workers.filter(func(worker: Worker) -> bool: return not worker.is_child()).size()
	var worth := Thieves.new(_state, _system).wealth()
	if adults < def.min_adults or worth < def.min_wealth:
		return 0.0
	return def.chance * _state.difficulty.raid_chance \
			* RegionSystem.temptation(1, clampf(worth / def.rich_wealth, 0.0, 1.0))


## Sends a raid on its way: it is sighted now and arrives after the warning hours. Null if one
## is already coming.
func start_raid(origin: String, size: int, leader: String = "", place: int = 0) -> Raid:
	if raid != null or def.kinds.is_empty():
		return null
	var coming := Raid.new()
	coming.origin = origin
	coming.leader = leader
	coming.place = place
	if origin != FRIEND_ORIGIN:   # a friend's squad is as big as it is
		size += _state.difficulty.extra_raiders
	for i in size:
		coming.kinds.append(def.kinds[rng.randi() % def.kinds.size()])
	var watched := _state.buildings.any(func(building: PlacedBuilding) -> bool:
		return building.type.keeps_watch and not building.is_under_construction())
	coming.hours_left = def.warning_hours + (def.watch_hours if watched else 0) \
			+ (def.guard_watch_hours if _system.guards.tower_manned() else 0)
	raid = coming
	last_raid_day = _state.clock.day()
	var who := "%s's raiders" % leader if leader != "" else "Raiders"
	var line := "%s from %s have been sighted: %d of them" % [who, origin, size]
	_state.chronicle.add(&"hardship", line)
	_state.messages.add(&"region", line)
	if not ring():
		gather_guards()
	raid_sighted.emit(coming)
	if coming.hours_left == 0:
		arrive()
	return coming


func on_new_hour() -> void:
	if raid == null or raid.stage != Raid.Stage.SIGHTED:
		return
	raid.hours_left -= 1
	# While the camp is under attack the raiders hold back, or its guards would join them.
	if raid.hours_left <= 0 and not _state.bandits.fighting:
		arrive()


## Puts the raiders on the edge of the map.
func arrive() -> void:
	var sender := _state.region.place(raid.place)
	if _called_off(sender):
		_state.messages.add(&"region", "The raiders from %s turn back" % sender.name)
		raid = null
		all_clear()
		return
	var loot: Variant = village_door()
	var entry: Variant = _entry_tile(loot) if loot != null else null
	if entry == null:
		raid = null   # nothing to come for, or nowhere to come in
		all_clear()
		return
	raid.stage = Raid.Stage.ATTACKING
	raid.loot_tile = loot
	_state.messages.add(&"region", "The raiders are here!")
	_system.combat.start_raid(raid.kinds, entry, raid.loot_tile)
	var pen := _pen(entry)
	if pen != null and rng.randf() < def.pen_raid_chance:
		raid.stock_tile = pen.entrance_cell()
		_system.combat.set_stock(raid.stock_tile)
	raid_arrived.emit(raid)


## Sends a sighted raid home before it arrives.
func call_off() -> void:
	raid = null
	all_clear()


## Whether the village behind a raid has made peace or died (bandits never do).
func _called_off(sender: RegionPlace) -> bool:
	return sender != null and (not sender.alive() or not region_def.sends_raiders(sender.opinion))


## Peace bought while the raiders are on the map sends them off.
func _on_region_changed() -> void:
	if raid == null or raid.stage != Raid.Stage.ATTACKING or not _system.combat.is_fighting():
		return
	var sender := _state.region.place(raid.place)
	if _called_off(sender) and _system.combat.enemies().any(func(e: Combatant) -> bool: return not e.fleeing):
		_state.messages.add(&"region", "The raiders from %s turn back" % sender.name)
		_system.combat.battle.enemies_flee()


## A storehouse door, else any door.
func village_door() -> Variant:
	for places: Array in [_state.stockpile.warehouses(), _state.buildings]:
		for building: PlacedBuilding in places:
			if not building.type.drag_line and _service.is_walkable(building.entrance_cell()):
				return building.entrance_cell()
	return null


## A pen with animals (not horses) that raiders coming in at `from` can walk to.
func _pen(from: Vector2i) -> PlacedBuilding:
	for building in _state.buildings:
		if building.herd != null and not building.herd.is_mount() and building.herd.count > 0 \
				and not building.is_under_construction() and _service.connected(from, building.entrance_cell()):
			return building
	return null


## Takes up to `count` animals from the pen at `door`. Returns how many.
func take_animals(count: int, door: Vector2i) -> int:
	for building in _state.buildings:
		if building.herd != null and building.entrance_cell() == door:
			var gone := mini(count, building.herd.count)
			if gone > 0:
				building.herd.count -= gone
				var line := "Raiders drove off %d %s" % [gone, building.herd.type.display_name.to_lower()]
				_state.chronicle.add(&"hardship", line)
				_state.messages.add(&"region", line)
			return gone
	return 0


## A tile on the map edge with a way to the loot; walled or cut off, any open edge tile.
func _entry_tile(loot: Vector2i) -> Variant:
	var area := _state.map.rect()
	var fallback: Variant = null
	var enemy_paths := _system.combat.enemy_service()
	for i in EDGE_TRIES:
		var along := rng.randf()
		var x := area.position.x + int(along * (area.size.x - 1))
		var y := area.position.y + int(along * (area.size.y - 1))
		var cell: Vector2i = [Vector2i(x, area.position.y), Vector2i(x, area.end.y - 1),
				Vector2i(area.position.x, y), Vector2i(area.end.x - 1, y)][rng.randi() % 4]
		if not _service.is_walkable(cell):
			continue
		if enemy_paths.connected(cell, loot):
			return cell
		if fallback == null and _service.connected(cell, loot):
			fallback = cell
	if fallback == null:
		fallback = _service.nearest_walkable(Vector2i(area.position.x, loot.y))
	return fallback


func _on_battle_ended(report: Dictionary) -> void:
	if raid == null or raid.stage != Raid.Stage.ATTACKING:
		return
	var ended := raid
	raid = null
	var sender := _state.region.place(ended.place)
	var called_off := _called_off(sender)
	report["called_off"] = called_off
	if called_off:
		report["loaded"] = 0   # raiders sent home take nothing, however the fight ended
		report["stolen"] = 0
	report["taken"] = take(int(report.get("loaded", 0)))
	report["animals"] = take_animals(int(report.get("stolen", 0)), ended.stock_tile)
	if sender != null and not called_off and int(report.get("loaded", 0)) == 0 and report["animals"] == 0:
		RegionSystem.change_opinion(_state, sender, region_def.beaten_raid_opinion)
	all_clear()
	raid_ended.emit(ended, report)


## The one rule for what raiders take: each one that got away loaded carries off
## `loot_per_raider` silver's worth, the most valuable goods first, then coin.
func take(raiders: int) -> Dictionary:
	var taken := {}
	var goods: Dictionary[ResourceDef, int] = {}
	var worth_left := float(raiders * def.loot_per_raider)
	var stored := _catalog.resources.filter(func(resource: ResourceDef) -> bool:
		return resource.silver_value > 0 and _state.stockpile.total(resource) > 0)
	stored.sort_custom(func(a: ResourceDef, b: ResourceDef) -> bool:
		return a.silver_value * _state.stockpile.total(a) > b.silver_value * _state.stockpile.total(b))
	for resource: ResourceDef in stored:
		var amount := mini(int(worth_left / resource.silver_value), _state.stockpile.total(resource))
		if amount <= 0:
			continue
		goods[resource] = amount
		taken[resource.id] = amount
		worth_left -= amount * resource.silver_value
	if not goods.is_empty() and not _state.stockpile.spend(goods):
		goods.clear()
		taken.clear()
	var silver := mini(int(worth_left), _state.treasury.silver)
	var parts: PackedStringArray = []
	if not goods.is_empty():
		parts.append(StockpileService.describe(goods))
	if silver > 0 and _state.treasury.pay(silver):
		taken[&"silver"] = silver
		parts.append("%d silver" % silver)
	if not parts.is_empty():
		var line := "Raiders carried off %s" % " and ".join(parts)
		_state.chronicle.add(&"hardship", line)
		_state.messages.add(&"region", line)
	return taken


## For the save. Damage to walls isn't kept.
func to_dictionary() -> Dictionary:
	return {"raid": raid.to_dictionary() if raid != null else {}, "alarm": alarm,
			"mustered": mustered.duplicate(), "last_day": last_raid_day}


## After the enemies are back on the map.
func restore(data: Dictionary) -> void:
	raid = Raid.from_dictionary(data.get("raid", {}))
	alarm = bool(data.get("alarm", false))
	mustered.assign(data.get("mustered", []).map(func(id: Variant) -> int: return int(id)))
	last_raid_day = int(data.get("last_day", 0))
	if raid != null and raid.stage == Raid.Stage.ATTACKING:
		if _system.combat.is_fighting():
			_system.combat.set_raid(raid.loot_tile)
			_system.combat.battle.stock_tile = raid.stock_tile
		else:
			raid = null


# --- The warning bell ---

## The first finished bell, or null.
func bell() -> PlacedBuilding:
	for building in _state.buildings:
		if building.type.rings_alarm and not building.is_under_construction():
			return building
	return null


## Armed grown-ups go to the bell, everyone else indoors. False without a bell.
func ring() -> bool:
	if bell() == null:
		return false
	if alarm:
		return true
	alarm = true
	_state.messages.add(&"region", "The warning bell rings!")
	muster(_system.workers.filter(_can_bear_arms))
	for worker in _system.workers:
		if not worker.has_post():
			shelter(worker)
	alarm_changed.emit()
	return true


## Without a bell, armed guards and leaders gather at a barracks by themselves.
func gather_guards() -> void:
	var guards := _system.guards.guards()
	var ready: Array[Worker] = _system.workers.filter(func(w: Worker) -> bool:
		var kind := HeroesDef.find(w.hero)
		return (guards.has(w) or kind != null and kind.lead_radius > 0) and _can_bear_arms(w))
	for building in _state.buildings:
		if building.type.is_barracks and not building.is_under_construction():
			_march_and_note(ready, building.entrance_cell())
			return


func all_clear() -> void:
	if not alarm and mustered.is_empty():
		return
	var rang := alarm
	alarm = false
	for worker in _system.workers:
		if mustered.has(worker.settler_id):
			worker.release_post()
			if not worker.task is FightTask:
				worker.stand_down()
	mustered.clear()
	if rang:
		_state.messages.add(&"region", "All clear")
	alarm_changed.emit()


## While the bell rings: what a settler does instead of work. False if the bell is quiet or
## they already have their orders.
func keep(worker: Worker) -> bool:
	if not alarm or worker.has_post() or worker.task is FightTask:
		return false
	if _can_bear_arms(worker) and not mustered.has(worker.settler_id) and not _system.combat.has_fled(worker):
		muster([worker])
		if worker.has_post():
			return true
	shelter(worker)
	return true


func muster(armed: Array) -> void:
	var list: Array[Worker] = []
	list.assign(armed)
	var tower := bell()
	if tower != null:
		_march_and_note(list, tower.entrance_cell())


func _march_and_note(list: Array[Worker], cell: Vector2i) -> void:
	if list.is_empty():
		return
	_system.march(list, cell)
	for worker in list:
		if worker.has_post() and not mustered.has(worker.settler_id):
			mustered.append(worker.settler_id)


func shelter(worker: Worker) -> void:
	if worker.task is ShelterTask or worker.task is FightTask or worker.task is EatTask:
		return
	worker.stand_down()
	_system.empty_hands(worker)
	worker.begin(ShelterTask.new(self, _service))


## Where a settler hides: home, else the nearest house or storehouse they can reach.
func shelter_for(worker: Worker) -> PlacedBuilding:
	if worker.home != null and is_standing(worker.home):
		return worker.home
	var best: PlacedBuilding = null
	for building in _state.buildings:
		if building.is_under_construction() or not (building.type.is_house() or building.is_warehouse()) \
				or not _service.connected(worker.tile, building.entrance_cell()):
			continue
		if best == null or worker.tile.distance_squared_to(building.entrance_cell()) \
				< worker.tile.distance_squared_to(best.entrance_cell()):
			best = building
	return best


func is_standing(building: PlacedBuilding) -> bool:
	return _state.buildings.has(building)


func _can_bear_arms(worker: Worker) -> bool:
	return (worker.weapon != null or worker.carries_banner) and worker.can_march() and not worker.is_gravely_ill()
