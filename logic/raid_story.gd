class_name RaidStory
extends RefCounted
## What a raid leaves behind: scorched ground and graves, the bard's song, a captive, revenge
## oaths and trophies. Also what it costs to talk raiders round. No nodes.

var def: RaidStoryDef = load("res://data/raid_story.tres")
var _state: GameState
var _system: WorkerSystem


func _init(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system
	system.combat.falling.connect(_on_falling)
	system.combat.battle_ended.connect(_on_battle_ended)
	system.raids.raid_ended.connect(_on_raid_ended)
	system.camps.camp_burnt.connect(_on_camp_burnt)
	state.clock.day_changed.connect(func(_day: int) -> void: on_new_day())


func game() -> GameState:
	return _state


func saga() -> Saga:
	return _state.saga


func on_new_day() -> void:
	var day := _state.clock.day()
	saga().marks = saga().marks.filter(func(m: Vector4i) -> bool: return day - m.z < def.mark_days)
	if saga().captive != null and day >= saga().captive_until:
		bring_home("%s limped home from captivity")
	saga().changed.emit()


## Who is being fought right now ("" = nobody with a name).
func current_foe() -> String:
	var raid := _system.raids.raid
	if raid != null and raid.stage == Raid.Stage.ATTACKING:
		return raid.foe()
	return _state.bandits.leader if _state.bandits.fighting else ""


# --- Talking ---

## Silver that would turn the sighted raid round (0 = nothing to pay for).
func parley_price() -> int:
	var raid := _system.raids.raid
	if raid == null or raid.stage != Raid.Stage.SIGHTED:
		return 0
	var place := _state.region.place(raid.place)
	if place != null:
		return _system.raids.region_def.peace_price(place.opinion)
	return roundi(def.price_per_raider * raid.kinds.size() * (1.0 + def.price_growth * saga().parleys))


## Call only with a price above 0 that the village can pay.
func pay_off() -> void:
	var raid := _system.raids.raid
	var place := _state.region.place(raid.place)
	_state.treasury.pay(parley_price())
	var line := "The raiders from %s took silver and turned back" % raid.origin
	_system.raids.call_off()
	if place != null:
		RegionSystem.change_opinion(_state, place, _system.raids.region_def.peace_opinion - place.opinion)
	else:
		saga().parleys += 1
	_state.chronicle.add(&"hardship", line)
	_state.messages.add(&"region", line)


# --- Captives ---

## The captive steps back into the village. `line` has one %s for the name.
func bring_home(line: String) -> void:
	var worker := saga().captive
	saga().captive = null
	var door: Variant = _system.raids.village_door()
	_system.rejoin(worker, _system.house_for_newcomer(null), door if door != null else _state.map.rect().get_center())
	_system.family.forget_departed(worker.settler_id)
	worker.get_up()
	worker.health = def.return_health
	worker.bleed_hours = -1
	_system.combat.apply()
	var text := line % worker.display_name
	_state.chronicle.add(&"hardship", text, [worker])
	_state.messages.add(&"people", text, worker)
	saga().changed.emit()


## Raiders who got away with goods take one knocked-out grown-up too.
func _capture(downed: Array, foe: String) -> void:
	if saga().captive != null or _adults().size() <= _system.combat.def.spared_adults:
		return
	for worker in _adults():
		if not downed.has(worker.settler_id) or worker.hero != &"":
			continue
		_system.remove_worker(worker)
		_system.family.mark_away(worker.settler_id)
		worker.home = null
		worker.mount = null
		saga().captive = worker
		saga().captive_until = _state.clock.day() + def.captive_days
		var line := "Raiders from %s carried %s off. A ransom of %d silver brings them back" % [foe, worker.display_name, def.ransom]
		_state.chronicle.add(&"hardship", line, [worker])
		_state.messages.add(&"people", line)
		return


# --- Fights ---

## A settler is about to die: a grave, and their family and friends swear revenge.
func _on_falling(worker: Worker) -> void:
	saga().marks.append(Vector4i(worker.tile.x, worker.tile.y, _state.clock.day(), 1))
	var foe := current_foe()
	if foe != "":
		for other in _adults():
			if other != worker and _mourns(other, worker):
				saga().oaths[other.settler_id] = foe
				_state.chronicle.add(&"bond", "%s swore revenge on %s for %s" % [other.display_name, foe, worker.display_name], [other])
	saga().changed.emit()


func _mourns(other: Worker, dead: Worker) -> bool:
	var id := dead.settler_id
	return other.mother_id == id or other.father_id == id or dead.mother_id == other.settler_id \
			or dead.father_id == other.settler_id or _system.family.partner(id) == other.settler_id \
			or (_system.combat.social != null and _system.combat.social.are_friends(other, dead))


func _on_battle_ended(report: Dictionary) -> void:
	var day := _state.clock.day()
	for cell: Vector2i in report.get("ground", []):
		saga().marks = saga().marks.filter(func(m: Vector4i) -> bool: return m.w == 1 or Vector2i(m.x, m.y) != cell)
		saga().marks.append(Vector4i(cell.x, cell.y, day, 0))
	saga().changed.emit()


func _on_raid_ended(raid: Raid, report: Dictionary) -> void:
	if report.get("called_off", false):
		return
	var won := int(report.get("loaded", 0)) == 0 and int(report.get("animals", 0)) == 0
	_sing(raid.foe(), won)
	if won:
		_honour("Banner taken from the raiders of %s, day %d" % [raid.foe(), _state.clock.day()], raid.foe())
	else:
		_capture(report.get("downed", []), raid.foe())
	_system.happiness.refresh()
	saga().changed.emit()


func _on_camp_burnt(leader: String) -> void:
	_honour("%s's war horn, day %d" % [leader, _state.clock.day()], leader)
	saga().changed.emit()


func _honour(trophy: String, foe: String) -> void:
	saga().trophies.append(trophy)
	for id: int in saga().oaths.keys():
		if saga().oaths[id] != foe:
			continue
		saga().oaths.erase(id)
		var worker := _system.worker_by_id(id)
		if worker != null:
			_state.chronicle.add(&"bond", "%s's oath against %s is kept" % [worker.display_name, foe], [worker])


## A bard at their stage makes a song of the raid.
func _sing(foe: String, won: bool) -> void:
	var songs := def.win_songs if won else def.loss_songs
	for building in _state.buildings:
		var singers := _state.assigned_workers(building) if building.type.has_bard else ([] as Array[Worker])
		if singers.is_empty() or songs.is_empty():
			continue
		var line := songs[_state.clock.day() % songs.size()].format({"bard": singers[0].display_name, "foe": foe})
		_state.chronicle.add(&"story", line, [singers[0]])
		_state.messages.add(&"village", line)
		if won:
			saga().song_until = _state.clock.day() + def.song_days
		return


## Happiness from the latest victory song and from the trophies in a standing Great Banner Hall.
func add_reasons(reasons: Array[HappinessReason]) -> void:
	if _state.clock.day() < saga().song_until:
		reasons.append(HappinessReason.new("The song of a victory", def.song_points))
	if not saga().trophies.is_empty() and _system.heroes_hall_stands():
		reasons.append(HappinessReason.new("Trophies in the Hall",
				mini(saga().trophies.size() * def.trophy_points, def.trophy_max_points)))


func _adults() -> Array[Worker]:
	return _system.workers.filter(func(w: Worker) -> bool: return not w.is_child())
