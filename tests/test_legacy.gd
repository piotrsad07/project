extends SceneTree
## The village's living history: place names, renown, midsummer contests, tapestry, writer,
## timelapse and their saving. Run:
## bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_legacy.gd

var _failures: int = 0


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_place_names()
	_test_renown()
	_test_midsummer_and_writer()
	_test_tapestry_and_timelapse()
	_test_saved()
	await _test_pages()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _village() -> Array:
	var state := GameState.new(MapData.new(20, 20))
	state.rules = load("res://data/game_rules.tres").duplicate()
	state.clock = GameClock.new(load("res://data/game_clock.tres"))
	var system := WorkerSystem.new(state, PathfindingService.new(state, load("res://data/terrain_catalog.tres")))
	var unit: UnitDef = load("res://data/units/worker.tres")
	for i in 3:
		system.spawn_worker_at(unit, Vector2i(2 + i * 6, 2))
	return [state, system]


func _test_place_names() -> void:
	var village := _village()
	var state: GameState = village[0]
	var system: WorkerSystem = village[1]
	var who := system.workers[0]
	system.life.died.emit(who, "line")
	_check(state.life.places.get(who.tile, "").ends_with("'s Rest"), "a death names its spot")
	system.life.masterwork_made.emit(who, who.type.skills.skills[0])
	_check(state.life.places.size() == 1, "no second name on top of the first")
	system.life.died.emit(system.workers[1], "line")
	_check(state.life.places.size() == 1, "each kind of event names a spot only once")


func _test_renown() -> void:
	var village := _village()
	var state: GameState = village[0]
	var system: WorkerSystem = village[1]
	var def := system.legacy.def()
	var bread: ResourceDef = load("res://data/resources/bread.tres")
	state.ledger.record(DailyLedger.MADE, bread, 200)
	state.clock.pass_time(state.clock.def.seconds_per_game_hour * state.clock.def.hours_per_day)
	var known := system.legacy.renown.current(def)
	_check(known != null and known.id == &"bread", "much bread makes the village known for it")
	_check(system.workers[0].moments.any(func(m: Dictionary) -> bool: return m["text"] == "Known for its bread"),
			"its people are glad of it")
	_check(state.legacy.frames.size() == 1, "a picture is taken each day")


func _test_midsummer_and_writer() -> void:
	var village := _village()
	var state: GameState = village[0]
	var system: WorkerSystem = village[1]
	var day_seconds := state.clock.def.seconds_per_game_hour * state.clock.def.hours_per_day
	for i in 24:
		state.clock.pass_time(day_seconds)
		system.legacy.tick()
	var contests := state.chronicle.entries.filter(func(e: ChronicleEntry) -> bool: return e.kind == &"contest")
	_check(contests.size() == 6, "three contests each midsummer, two summers: %d" % contests.size())
	var written := state.chronicle.entries.filter(func(e: ChronicleEntry) -> bool: return e.kind == &"writer")
	_check(written.size() >= 4 and "3 souls" in written[0].text, "the writer writes each season")
	_check(state.legacy.writer_id != 0, "the writer keeps the post")


func _test_tapestry_and_timelapse() -> void:
	var village := _village()
	var state: GameState = village[0]
	var def: LegacyDef = state.rules.legacy
	state.chronicle.add(&"feast", "first feast")
	state.chronicle.add(&"feast", "second feast")
	state.chronicle.add(&"skill", "not woven")
	var panels := Tapestry.panels(state, def)
	_check(panels.size() == 1 and panels[0]["text"] == "first feast", "one panel per kind per year")
	Timelapse.record(state, 2)
	Timelapse.record(state, 2)
	Timelapse.record(state, 2)
	var image := Timelapse.decode(state.legacy.frames[0]["png"])
	_check(state.legacy.frames.size() == 2 and image.get_width() == 20, "only the newest pictures are kept")


func _test_saved() -> void:
	var state := LegacyState.new()
	state.named = ["death"]
	state.made = {"bread": 7}
	state.known_for = "bread"
	state.contest_year = 2
	state.writer_id = 3
	state.frames = [{"day": 1, "year": 1, "png": "abc"}]
	var data: Dictionary = JSON.parse_string(JSON.stringify(state.to_dictionary()))
	var copy := LegacyState.new()
	copy.read(data)
	_check(copy.to_dictionary() == state.to_dictionary(), "history survives a save")
	_check(SaveValidator._matches({"legacy": data}, SaveValidator.SHAPE), "the save check accepts it")


func _test_pages() -> void:
	var village := _village()
	var state: GameState = village[0]
	state.chronicle.add(&"feast", "a feast")
	Timelapse.record(state, 4)
	var box := VBoxContainer.new()
	root.add_child(box)
	TapestryPage.fill(box, state)
	TimelapsePage.fill(box, state)
	await create_timer(1.2).timeout
	var pictures := box.find_children("*", "TextureRect", true, false)
	_check(box.find_children("*", "GridContainer", true, false).size() == 1, "the tapestry page is drawn")
	_check(pictures.size() == 1 and (pictures[0] as TextureRect).texture != null, "the timelapse plays")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
