extends SceneTree
## Godparents, what houses remember, heirlooms, weddings and saving them.
## Run: godot --headless --path . -s res://tests/test_family_ties.gd

var _failures := 0


func _init() -> void:
	WorkerProfiles.neutral_stats = true
	_test_godparents()
	_test_houses()
	_test_heirlooms()
	_test_wedding()
	_test_save()
	print("PASS test_family_ties" if _failures == 0 else "FAIL test_family_ties: %d" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("  failed: " + what)


## A village with three houses: a couple in the first, a single grown-up in the second.
func _village() -> Dictionary:
	var map := MapData.new(40, 40)
	var state := GameState.new(map)
	state.rules = load("res://data/game_rules.tres")
	state.clock = GameClock.new(load("res://data/game_clock.tres"))
	var service := PathfindingService.new(state, load("res://data/terrain_catalog.tres"))
	var system := WorkerSystem.new(state, service)
	system.set_routine_def(load("res://data/daily_routine.tres"))
	var house: BuildingDef = load("res://data/buildings/house.tres")
	var houses: Array[PlacedBuilding] = []
	for x in [5, 12, 19]:
		houses.append(state.add_building(house, Vector2i(x, 8), 0))
	var unit: UnitDef = load("res://data/units/worker.tres")
	var mother := system.spawn_worker(unit, houses[0], Worker.Gender.FEMALE)
	var father := system.spawn_worker(unit, houses[0], Worker.Gender.MALE)
	var friend := system.spawn_worker(unit, houses[1], Worker.Gender.MALE)
	return {"state": state, "system": system, "houses": houses, "unit": unit,
			"mother": mother, "father": father, "friend": friend}


func _child(v: Dictionary) -> Worker:
	var child: Worker = v.system.spawn_worker(v.unit, v.houses[0])
	child.mother_id = v.mother.settler_id
	child.father_id = v.father.settler_id
	child.age = 0
	child.year_days = 0
	child.skills.passions.clear()
	return child


func _test_godparents() -> void:
	var v := _village()
	var child := _child(v)
	v.friend.skills.passions[&"farming"] = load("res://data/passions/interested.tres")
	v.system.ties.godparents.def = v.system.ties.def.duplicate()
	v.system.ties.godparents.def.godparent_passion_chance = 1.0
	v.system.ties.godparents.on_new_day()
	_check(child.godparent_id == v.friend.settler_id, "the grown-up who isn't family is godparent")
	_check(child.skills.passions.has(&"farming"), "the newborn picks up a passion")
	_check(v.system.family.are_related(child, v.friend), "godparent and godchild never pair up")
	_check(v.system.family.godchildren(v.friend.settler_id) == ([child.settler_id] as Array[int]), "godchildren listed")
	v.system.remove_worker(v.mother)
	v.system.remove_worker(v.father)
	v.system.ties.tick(0.1)
	_check(child.home == v.houses[1], "an orphan moves in with the godparent")


func _test_houses() -> void:
	var v := _village()
	var child := _child(v)
	v.system.ties.tick(1.0)
	var house: PlacedBuilding = v.houses[0]
	_check(house.past.size() == 3, "everyone living there is remembered")
	_check(HouseMemory.born_in(house, child.settler_id), "the newborn was born there")
	_check(not HouseMemory.born_in(house, v.mother.settler_id), "the mother was not")
	v.system.happiness.refresh()
	_check(child.happiness_reasons.any(func(r: HappinessReason) -> bool: return r.text == "Living where they were born"),
			"living where born makes happier")
	v.system.remove_worker(v.father)
	v.system.ties.tick(1.0)
	_check(HouseMemory.entry_of(house, v.father.settler_id)["end"] == HouseMemory.DIED, "a death is remembered")
	v.mother.home = v.houses[2]
	v.system.ties.tick(1.0)
	_check(HouseMemory.entry_of(house, v.mother.settler_id)["end"] == HouseMemory.MOVED, "moving out is remembered")


func _test_heirlooms() -> void:
	var v := _village()
	var smith: Worker = v.father
	var skill: SkillDef = load("res://data/skills/woodcutting.tres")
	v.system.life.masterwork_made.emit(smith, skill)
	v.system.life.masterwork_made.emit(v.mother, skill)
	_check(smith.heirloom.get("skill", "") == "woodcutting", "a masterwork becomes an heirloom")
	_check(v.mother.heirloom.is_empty() or v.mother.surname != smith.surname, "one per family name")
	var child := _child(v)
	child.age = 20
	smith.age = v.system.life.def().elder_age
	v.system.ties.heirlooms.on_new_day()
	_check(smith.heirloom.is_empty() and not child.heirloom.is_empty(), "an elder passes it to a grown child")
	v.system.fire.burning_down.emit(v.houses[0])
	_check(child.heirloom.is_empty(), "it burns with the house")
	# A death with only a small child: held until they grow up.
	var w := _village()
	var young := _child(w)
	w.father.heirloom = {"name": "Old axe", "skill": "woodcutting", "family": w.father.surname}
	w.father.partner_id = 0
	w.system.remove_worker(w.father)
	w.system.ties.tick(0.1)
	_check(w.state.ties.held.size() == 1, "held for the child")
	young.age = 16
	w.system.ties.heirlooms.on_new_day()
	_check(young.heirloom.get("name", "") == "Old axe", "the grown child gets it")


func _test_wedding() -> void:
	var v := _village()
	var state: GameState = v.state
	var system: WorkerSystem = v.system
	state.clock.total_hours = 24.0 * 3 + 12.0
	var bride := system.spawn_worker(v.unit, v.houses[2], Worker.Gender.FEMALE)
	var groom := system.spawn_worker(v.unit, v.houses[2], Worker.Gender.MALE)
	system.family.update_couples()
	_check(state.ties.weddings.has(Vector2i(bride.settler_id, groom.settler_id)), "a marriage waits for its wedding")
	state.ties.weddings.assign([Vector2i(bride.settler_id, groom.settler_id)])
	system.tick(0.1)
	_check(system.routine.early_hours == 2, "work ends early that day")
	state.clock.total_hours = 24.0 * 3 + 18.0
	system.tick(0.1)
	_check(system.ties.weddings.is_on(), "the wedding starts at 18:00")
	_check(bride.task is GatheringTask, "the bride goes")
	for i in 300:
		system.tick(0.1)
	_check(bride.happiness_reasons.any(func(r: HappinessReason) -> bool: return r.text == "Wedding"),
			"guests remember it")
	state.clock.total_hours = 24.0 * 3 + 22.5
	system.tick(0.1)
	system.tick(0.1)
	_check(not system.ties.weddings.is_on() and state.ties.weddings.is_empty(), "it is over at night")


func _test_save() -> void:
	var state := TiesState.new()
	state.weddings.append(Vector2i(3, 4))
	state.last_wedding_day = 7
	state.held.append({"owner": 2, "item": {"name": "Old axe", "skill": "woodcutting", "family": "Miller"}})
	var copy := TiesState.new()
	copy.read(JSON.parse_string(JSON.stringify(state.to_dictionary())))
	_check(copy.weddings == state.weddings and copy.last_wedding_day == 7 and copy.held == state.held,
			"ties round trip")
	TiesState.new().read({})
