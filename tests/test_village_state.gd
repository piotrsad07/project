extends SceneTree
## Showing the village's state, in the real Main scene: "N more needs" and the full list, who has
## a happiness reason, days of food, days of firewood, the season report, the year chart and
## their place in the save.
## Run: bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_village_state.gd

var _failures: int = 0
var _main: Node
var _state: GameState
var _system: WorkerSystem


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_main = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await process_frame
	_main.set_process(false)
	_state = _main.game_state
	_system = _main.worker_system
	_test_every_need()
	_test_who_has_a_reason()
	_test_days_of_food()
	_test_season_log()
	_test_report_and_chart()
	_test_history_in_save()
	_test_firewood()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1


func _note() -> VillageNeedsNote:
	return _main.get_node("UI/VillageNeedsNote")


func _village() -> VillagePanel:
	return _main.get_node("UI/VillagePanel")


func _test_every_need() -> void:
	var needs: VillageNeeds = _main.village_needs
	for worker in _system.workers:
		worker.home = null
		worker.hunger_status = "Hungry"
		worker.happiness = 0
	for i in _state.buildings.size():
		_state.buildings[i].set_status("Broken %d" % i)
	needs.tick(10.0)
	var problems := needs.all_lines().filter(func(line: VillageNeeds.Line) -> bool:
		return line.severity != VillageNeeds.Severity.GREEN).size()
	_check(needs.lines().size() <= 3, "the note still shows at most three lines")
	_check(needs.all_lines().size() >= needs.lines().size() - 1, "the full list is kept")
	if problems > 3:
		_check(_note().more_text().begins_with("%d more" % (problems - 3)), "the note says how many more needs there are")
		_note().click_more()
		_check(_village().is_open(), "clicking it opens the Village scroll")
		var shown: Array[String] = []
		for label: Label in _village().content().find_children("*", "Label", true, false):
			shown.append(label.text)
		_check(needs.all_lines().all(func(line: VillageNeeds.Line) -> bool: return shown.has(line.text)),
				"the scroll lists every need")
		_village().close()
	else:
		_check(false, "the test village has more than three problems (has %d)" % problems)


func _test_who_has_a_reason() -> void:
	_system.happiness.refresh()
	var found := _village().settlers_with("Homeless")
	_check(found.size() == _system.workers.size(), "every homeless settler is listed under Homeless")
	_village().open()
	var row := _label_starting("Homeless ")
	_check(row != null, "the reason is a line of the scroll")
	if row == null:
		return
	_click(row)
	_village().refresh()   # the click asks for this at the end of the frame
	var name_line := _label_starting("    %s" % found[0].display_name)
	_check(name_line != null, "clicking the reason lists the names")
	if name_line != null:
		_click(name_line)
		_check(not _village().is_open(), "clicking a name rolls the scroll up and jumps")
	_village().close()


func _label_starting(start: String) -> Label:
	for label: Label in _village().content().find_children("*", "Label", true, false):
		if label.text.begins_with(start):
			return label
	return null


func _click(control: Control) -> void:
	var event := InputEventAction.new()
	event.action = "select_building"
	event.pressed = true
	control.gui_input.emit(event)


func _test_days_of_food() -> void:
	var summary: SettlementSummary = _main.settlement_summary
	var eaten := summary.meals_eaten_per_day()
	_check(eaten > 0.0 and eaten <= _system.workers.size() * 1.2 + 0.001, "a day's eating is worked out (%.2f)" % eaten)
	var days := summary.food_days()
	var meals := summary.food_meals()
	_check(days <= meals / eaten + 0.001 and days >= 0.0, "rot never makes food last longer")
	var tags: HudTags = _main.hud_tags
	tags.refresh()
	_check(tags.tag_caption(&"meals").contains("day"), "the meals tag says the days")
	_check(tags.tooltip_of(&"meals").contains("if only settlers eat"), "and the tooltip says what it assumes")


func _test_season_log() -> void:
	var state := GameState.new(MapData.new(10, 10))
	state.clock = GameClock.new(load("res://data/game_clock.tres"))
	var wood: ResourceDef = load("res://data/resources/wood.tres")
	state.ledger.record(DailyLedger.MADE, wood, 5)
	state.ledger.take_back(DailyLedger.MADE, wood, 2)
	_check(state.season_log.total(DailyLedger.MADE, 1, 1).get(&"wood", 0) == 3, "the log counts and takes back")
	_check(SeasonReport.last_finished(state) == null, "no report before a season ends")
	state.chronicle.add(&"birth", "A child was born")
	var length := state.clock.season().length_days
	state.clock.total_hours = length * state.clock.def.hours_per_day + 1.0
	var report := SeasonReport.last_finished(state)
	_check(report != null and report.born == 1 and report.made.get(&"wood", 0) == 3, "the next day the report is there")
	_check(report != null and report.counted_from == 0 and report.year == 1, "and it covers the whole first season")
	var old := GameState.new(MapData.new(10, 10))
	old.clock = GameClock.new(load("res://data/game_clock.tres"))
	old.clock.total_hours = (length + 1) * old.clock.def.hours_per_day + 1.0
	old.season_log.read({})
	_check(SeasonReport.last_finished(old) == null and SeasonReport.current(old).counted_from == length + 2,
			"an older save starts counting from the day it is loaded")


func _test_report_and_chart() -> void:
	_main.simulate(0.1)
	_check(_state.season_log.samples.size() >= 1, "the game notes a sample for the chart")
	var count := _state.season_log.samples.size()
	_main.simulate(0.1)
	_check(_state.season_log.samples.size() == count, "only one a quarter day")
	var length := _state.clock.season().length_days
	_state.clock.total_hours = length * _state.clock.def.hours_per_day + 7.0
	_main.village_needs.tick(10.0)
	_state.season_log.record(DailyLedger.MADE, &"wood", 1)
	_state.season_log._days[1] = {DailyLedger.MADE: {&"wood": 4}}
	var button: ReportButton = _note().find_child("ReportButton", true, false)
	_check(button != null and button.visible and button.text.ends_with("report is ready"), "the note says the report is ready")
	button.pressed.emit()
	var scroll: SeasonReportPanel = _main.season_report
	_check(scroll.is_open(), "the button opens the report")
	_check(scroll.texts().has("Used or traded") and scroll.texts().has("The year so far"), "with the table and the chart")
	_check(not button.visible, "and the button goes away")
	scroll.close()
	_village().open()
	_village().report_requested.emit()
	_check(scroll.is_open() and not _village().is_open(), "the Village scroll opens it too")
	scroll.close()
	var chart := scroll.chart
	chart.show_samples([[1, 10, 0, 4], [2, 5, 0, 4]] as Array[Array])
	var points := chart.points(1, Vector2(100.0, 50.0))
	_check(points[0] == Vector2(0.0, 0.0) and points[1] == Vector2(100.0, 25.0), "a line is drawn against its own highest value")


func _test_history_in_save() -> void:
	var data := _state.season_log.to_dictionary()
	var copy := SeasonLog.new(_state)
	copy.read(JSON.parse_string(JSON.stringify(data)))
	_check(copy.to_dictionary() == data, "the history comes back from a save unchanged")
	_check(SaveValidator.is_well_formed({"history": data}), "and passes the check")
	_check(not SaveValidator.is_well_formed({"history": {"samples": [[1]]}}), "a damaged one is refused")


func _test_firewood() -> void:
	var wood: ResourceDef = load("res://data/resources/wood.tres")
	var house_def := load("res://data/buildings/house.tres").duplicate() as BuildingDef
	house_def.heat_per_day = 3
	var state := StateFactory.with_goods(MapData.new(20, 20), {wood: 5} as Dictionary[ResourceDef, int])
	state.clock = GameClock.new(load("res://data/game_clock.tres"))
	state.clock.total_hours = 9 * 24.0 + 7.0   # the first day of winter
	var system := WorkerSystem.new(state, PathfindingService.new(state, load("res://data/terrain_catalog.tres")))
	var warmth := WarmthSystem.new(load("res://data/warmth.tres"), state, system, load("res://data/resource_catalog.tres"))
	_check(warmth.forecast().is_empty(), "no lived-in house, no firewood line")
	state.add_building(house_def, Vector2i(4, 4))
	system.spawn_worker_at(load("res://data/units/worker.tres"), Vector2i(10, 10))
	system.settle_homeless()
	var forecast := warmth.forecast()
	_check(forecast == {"burns_left": 2, "covered": 1, "cold": 0}, "5 wood heats one more of 2 mornings: %s" % forecast)
	_check(state.stockpile.total(wood) == 5, "looking ahead burns nothing")
	_check(FirewoodLine.text_for(forecast) == "Firewood: 1 more day of the 2 left", "a short store says how far it goes")
	forecast["covered"] = 2
	_check(FirewoodLine.text_for(forecast) == "Firewood: enough for the rest of winter", "a full one says so")
	forecast["cold"] = 1
	_check(FirewoodLine.text_for(forecast) == "Firewood: some homes are cold now", "cold homes come first")
