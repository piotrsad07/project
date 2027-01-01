class_name CampSystem
extends RefCounted
## The bandit camp and its leader, the fight there, the loot, and the prisoners in the Lockup.
## RaidSystem asks it who is raiding; CombatSystem does the fighting. No nodes.

const TRIES := 200

signal camp_burnt(leader: String)
var def: CampDef = load("res://data/camps.tres")
## The dice. Set rng.seed in tests.
var rng := RandomNumberGenerator.new()
var _state: GameState
var _system: WorkerSystem
var _service: PathfindingService
var _catalog: ResourceCatalog = load("res://data/resource_catalog.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")


func _init(state: GameState, system: WorkerSystem, service: PathfindingService) -> void:
	_state = state
	_system = system
	_service = service
	rng.randomize()
	state.clock.day_changed.connect(func(_day: int) -> void: on_new_day())
	system.combat.battle_ended.connect(_on_battle_ended)
	system.combat.enemy_beaten.connect(_on_enemy_beaten)
	system.raids.raid_ended.connect(_on_raid_ended)


func bandits() -> BanditState:
	return _state.bandits


# --- The camp ---

func on_new_day() -> void:
	_keep_prisoners()
	var record := _state.bandits
	if record.has_camp() or _system.raids.raid != null or _system.combat.is_fighting():
		return
	var day := _state.clock.day()
	var adults := _system.workers.filter(func(worker: Worker) -> bool: return not worker.is_child()).size()
	if day >= maxi(def.from_day, record.next_camp_day) and adults >= _system.raids.def.min_adults:
		found_camp()


## True while the village has peace after burning a camp: no raids.
func is_quiet() -> bool:
	return not _state.bandits.has_camp() and _state.clock.day() < _state.bandits.next_camp_day


## Sets up the leader's camp far from the village. False if there is no ground for one.
func found_camp() -> bool:
	var home: Variant = _system.raids.village_door()
	if home == null:
		return false
	var spot: Variant = _camp_tile(home)
	if spot == null:
		return false
	var record := _state.bandits
	var back := record.leader != ""
	if not back:
		record.leader = def.leader_names[rng.randi() % def.leader_names.size()]
	record.camp = spot
	record.found = false
	record.trail_until = 0
	record.garrison.assign([String(def.leader_kind.id)])
	var size := clampi(def.size_min + def.per_burned * record.burned + record.beaten, def.size_min, def.size_max)
	var kinds := _system.raids.def.kinds
	for i in size - 1:
		record.garrison.append(String(kinds[rng.randi() % kinds.size()].id))
	var line := "%s has made a bandit camp somewhere out there" % record.leader
	var memory := _memory()
	_tell(line + ("" if memory == "" else ". %s" % memory))
	record.changed.emit()
	return true


## What the returning leader says about the past ("" the first time).
func _memory() -> String:
	var record := _state.bandits
	if record.jailed > 0:
		return "\"You locked up my people.\""
	if record.burned > 0:
		return "\"You burnt my camp. I have more friends now.\""
	if record.released > 0:
		return "\"You let mine go. It won't save you.\""
	return ""


## A walkable, empty tile at least min_distance from the village, with a way there.
func _camp_tile(home: Vector2i) -> Variant:
	var area := _state.map.rect().grow(-3)
	var best: Variant = null
	var far := 0.0
	for i in TRIES:
		var cell := Vector2i(rng.randi_range(area.position.x, area.end.x - 1), rng.randi_range(area.position.y, area.end.y - 1))
		if not _service.is_walkable(cell) or _state.building_at(cell) != null or not _service.connected(home, cell):
			continue
		var away := Vector2(cell - home).length()
		if away >= def.min_distance:
			return cell
		if away > far:
			far = away
			best = cell
	return best if far >= def.min_distance / 2.0 else null


static func _direction(from: Vector2i, to: Vector2i) -> String:
	var away := to - from
	if absi(away.x) > absi(away.y):
		return "east" if away.x > 0 else "west"
	return "south" if away.y > 0 else "north"


# --- Finding the camp ---

func _find(line: String) -> void:
	_state.bandits.found = true
	_state.bandits.trail_until = 0
	_tell(line)
	_state.bandits.changed.emit()


## What a scout who reaches the camp brings home; the camp is known from then on.
func scout() -> String:
	var record := _state.bandits
	var archers := record.garrison.filter(func(id: String) -> bool:
		var kind := EnemyDef.find(StringName(id))
		return kind != null and kind.ammo > 0).size()
	var loot := _loot()
	var line := "%s's camp is to the %s: %d bandits, %d of them archers. In the chest: %s and %d silver" % [
			record.leader, _direction(_system.raids.village_door(), record.camp), record.garrison.size(), archers,
			StockpileService.describe(loot["goods"]), loot["silver"]]
	_find(line)
	return line


## Footprints from the village towards a camp nobody has found, after its raid.
func trail_cells() -> Array[Vector2i]:
	var record := _state.bandits
	var cells: Array[Vector2i] = []
	var home: Variant = _system.raids.village_door()
	if record.found or not record.has_camp() or _state.clock.day() >= record.trail_until or home == null:
		return cells
	var from := Vector2(home as Vector2i)
	var way := Vector2(record.camp) - from
	# The last print is close enough to the camp to see it.
	var end := way.length() - def.approach_tiles / 2.0
	var along := float(def.trail_step)
	while along < end:
		cells.append(Vector2i((from + way.normalized() * along).round()))
		along += def.trail_step
	if end > 0.0:
		cells.append(Vector2i((from + way.normalized() * end).round()))
	return cells


func _loot() -> Dictionary:
	var goods: Dictionary[ResourceDef, int] = def.chest_goods.duplicate()
	var silver := def.chest_silver
	for id in _state.bandits.chest:
		if id == "silver":
			silver += _state.bandits.chest[id]
			continue
		var good := _catalog.find(StringName(id))
		if good != null:
			goods[good] = goods.get(good, 0) + _state.bandits.chest[id]
	return {"goods": goods, "silver": silver}


# --- The fight at the camp ---

## Starts the fight once an armed settler sent this way comes close.
func tick() -> void:
	var record := _state.bandits
	if record.has_camp() and not record.found:
		for worker in _system.workers:
			if not worker.is_indoors() and Battle.tiles_apart(worker.tile, record.camp) <= def.approach_tiles:
				_find("%s stumbled on %s's camp" % [worker.display_name, record.leader])
				break
	if not record.has_camp() or _system.combat.is_fighting() or _system.raids.raid != null \
			and _system.raids.raid.stage == Raid.Stage.ATTACKING:
		return
	for worker in _system.workers:
		if worker.has_post() and worker.weapon != null and not worker.is_indoors() \
				and Battle.tiles_apart(worker.tile, record.camp) <= def.approach_tiles:
			_start_fight()
			return


func _start_fight() -> void:
	var kinds: Array[EnemyDef] = []
	for id in _state.bandits.garrison:
		var kind := EnemyDef.find(StringName(id))
		if kind != null:
			kinds.append(kind)
	_state.bandits.fighting = true
	_tell("The fight at %s's camp begins" % _state.bandits.leader)
	_system.combat.start_camp(kinds, _state.bandits.camp)


## After the enemies are back on the map (a loaded save).
func restore() -> void:
	if _state.bandits.fighting and _system.combat.battle != null:
		_system.combat.battle.guard_tile = _state.bandits.camp
	else:
		_state.bandits.fighting = false


func _on_battle_ended(report: Dictionary) -> void:
	var record := _state.bandits
	if not record.fighting:
		return
	record.fighting = false
	record.garrison.assign(report.get("survivors", []))
	if record.garrison.is_empty():
		_camp_falls()
	else:
		_tell("%s's camp still stands: %d bandits left" % [record.leader, record.garrison.size()])
	record.changed.emit()


func _camp_falls() -> void:
	var record := _state.bandits
	camp_burnt.emit(record.leader)
	var home: Variant = _system.raids.village_door()
	var loot := _loot()
	var goods: Dictionary[ResourceDef, int] = loot["goods"]
	var silver: int = loot["silver"]
	_state.treasury.add(silver)
	_store(goods, home if home != null else record.camp)
	var line := "%s's camp is burnt. Taken home: %s and %d silver" % [record.leader, StockpileService.describe(goods), silver]
	_state.chronicle.add(&"hardship", line)
	_tell(line)
	record.chest.clear()
	record.camp = BanditState.NO_CAMP
	record.trail_until = 0
	record.burned += 1
	record.next_camp_day = _state.clock.day() + def.respawn_days
	if record.prisoners.any(func(p: Dictionary) -> bool: return p["kind"] == String(def.leader_kind.id)):
		_forget_leader()
	else:
		_tell("%s slipped away. \"You'll pay for this.\"" % record.leader)


## The leader is caught: the next camp will be someone else's.
func _forget_leader() -> void:
	var record := _state.bandits
	record.leader = ""
	record.beaten = 0
	record.burned = 0
	record.released = 0
	record.jailed = 0
	record.next_camp_day = _state.clock.day() + def.respawn_days * 2


func _store(goods: Dictionary[ResourceDef, int], near: Vector2i) -> void:
	_state.store_or_pile(goods, near)


## A raid from the camp: the leader remembers how it went.
func _on_raid_ended(raid: Raid, report: Dictionary) -> void:
	var record := _state.bandits
	if record.leader == "" or raid.leader != record.leader:
		return
	if record.has_camp() and not record.found:
		record.trail_until = _state.clock.day() + def.trail_days
		_tell("The raiders left footprints behind them")
	var taken: Dictionary = report.get("taken", {})
	if taken.is_empty() and int(report.get("animals", 0)) == 0:
		record.beaten += 1
		_tell("%s: \"Next time I bring more.\"" % record.leader)
		return
	for id in taken:
		record.chest[String(id)] = record.chest.get(String(id), 0) + int(taken[id])


func _tell(line: String) -> void:
	_state.messages.add(&"region", line)


# --- Prisoners ---

## Places in all finished Lockups.
func capacity() -> int:
	var places := 0
	for building in _state.buildings:
		if not building.is_under_construction():
			places += building.type.holds_prisoners
	return places


func has_guard() -> bool:
	return _state.buildings.any(func(building: PlacedBuilding) -> bool:
		return building.type.holds_prisoners > 0 and not building.work_paused \
				and not building.is_under_construction() and not _state.assigned_workers(building).is_empty())


## Some beaten enemies give up, if there is a cell for them.
func _on_enemy_beaten(enemy: Combatant) -> void:
	var raid := _system.raids.raid
	if raid != null and raid.place != 0 and raid.stage == Raid.Stage.ATTACKING:
		return   # a neighbour's people are not bandits to be locked up
	var record := _state.bandits
	if record.prisoners.size() >= capacity():
		return
	var leads := enemy.enemy.id == def.leader_kind.id
	var chance := def.leader_surrender_chance + def.leader_surrender_per_burned * record.burned \
			if leads else def.surrender_chance
	if rng.randf() >= chance:
		return
	var called := record.leader if leads else def.bandit_names[rng.randi() % def.bandit_names.size()]
	record.prisoners.append({"name": called, "kind": String(enemy.enemy.id), "willing": 0.0})
	record.jailed += 1
	_tell("%s gives up and is taken to the Lockup" % called)
	record.changed.emit()


## Each day prisoners eat; a guard talks them round, and without one they may slip out.
func _keep_prisoners() -> void:
	var record := _state.bandits
	if record.prisoners.is_empty():
		return
	var guarded := has_guard()
	for i in range(record.prisoners.size() - 1, -1, -1):
		var prisoner := record.prisoners[i]
		var fed := VisitorSystem.take_food(_state, def.prisoner_food)
		if i >= capacity() or (not guarded and rng.randf() < def.escape_chance):
			record.prisoners.remove_at(i)
			_tell("%s has escaped" % prisoner["name"])
		elif guarded and fed:
			prisoner["willing"] = minf(prisoner["willing"] + def.talk_per_day, 1.0)
			if prisoner["willing"] >= 1.0:
				_tell("%s is ready to join you (see the Lockup)" % prisoner["name"])
	record.changed.emit()


func can_recruit(index: int) -> bool:
	return index >= 0 and index < _state.bandits.prisoners.size() \
			and _state.bandits.prisoners[index]["willing"] >= 1.0 and _system.house_for_newcomer(null) != null


func recruit(index: int) -> void:
	var prisoner: Dictionary = _state.bandits.prisoners.pop_at(index)
	var house := _system.house_for_newcomer(null)
	var person := _system.make_newcomer(_unit, house)
	person.display_name = prisoner["name"]
	_system.take_in(person, house)
	_tell("%s joins the village" % person.display_name)
	_state.bandits.changed.emit()


func release(index: int) -> void:
	var prisoner: Dictionary = _state.bandits.prisoners.pop_at(index)
	_state.bandits.released += 1
	_state.bandits.jailed = maxi(_state.bandits.jailed - 1, 0)
	_tell("%s is let go" % prisoner["name"])
	_state.bandits.changed.emit()
