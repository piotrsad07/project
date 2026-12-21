extends SceneTree
## The Village needs note: hidden with no lines, shows the lines in order with the severity
## colours, refreshes when VillageNeeds changes, and a click on a line with a target sends
## line_clicked while a line without a target does nothing.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_village_needs_note.gd

var _failures: int = 0
var _woodcutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	var state := GameState.new(MapData.new(30, 20))
	var system := WorkerSystem.new(state, PathfindingService.new(state, _terrain))
	var needs := VillageNeeds.new()
	needs.setup(state, system, load("res://data/village_needs.tres"), load("res://data/hunger.tres"), load("res://data/resource_catalog.tres"))
	var note := (load("res://ui/VillageNeedsNote.tscn") as PackedScene).instantiate() as VillageNeedsNote
	root.add_child(note)
	note.setup(needs)
	var clicked: Array[VillageNeeds.Line] = []
	note.line_clicked.connect(func(line: VillageNeeds.Line) -> void: clicked.append(line))

	_check(not note.visible and note.line_count() == 0, "with no needs the note is hidden")
	_check(note.mouse_filter == Control.MOUSE_FILTER_STOP, "the note itself takes the mouse")

	var worker := system.spawn_worker_at(_unit, Vector2i(5, 5))
	var cutter := state.add_building(_woodcutter, Vector2i(10, 10))
	# Working there, so the settler is not idle and the idle line does not crowd out the status line.
	state.execute(AssignWorkerCommand.new(worker, cutter))
	cutter.status = "No trees"
	needs.tick(10.0)
	_check(note.visible and note.line_count() == 3, "needs.changed shows the note with 3 lines")
	_check(note.line_texts() == needs.lines().map(func(l: VillageNeeds.Line) -> String: return l.text), "the texts follow VillageNeeds.lines() in order")
	_check(needs.lines()[0].severity == VillageNeeds.Severity.RED and needs.lines()[2].severity == VillageNeeds.Severity.AMBER, "red lines come before the amber one")
	_check(VillageNeedsNote.severity_color(VillageNeeds.Severity.RED) == UiPalette.NEED_RED, "red diamond colour")
	_check(VillageNeedsNote.severity_color(VillageNeeds.Severity.AMBER) == UiPalette.NEED_AMBER, "amber diamond colour")
	_check(VillageNeedsNote.severity_color(VillageNeeds.Severity.GREEN) == UiPalette.NEED_GREEN, "green diamond colour")

	_check(needs.lines()[2].building == cutter, "(setup) the amber line points at the woodcutter")
	_check(not note.row_is_clickable(0) and not note.row_is_clickable(1), "lines without a target are not clickable")
	_check(note.row_is_clickable(2), "the line with a target shows a hand cursor")
	note.click_line(0)
	_check(clicked.is_empty(), "clicking a line without a target sends nothing")
	note.click_line(2)
	_check(clicked == [needs.lines()[2]], "clicking a line with a target sends line_clicked with that line")

	# Calling setup again moves the note to the new source and leaves the old one.
	var other := VillageNeeds.new()
	var other_state := GameState.new(MapData.new(30, 20))
	other.setup(other_state, WorkerSystem.new(other_state, PathfindingService.new(other_state, _terrain)), load("res://data/village_needs.tres"), load("res://data/hunger.tres"), load("res://data/resource_catalog.tres"))
	note.setup(other)
	_check(not note.visible, "a second setup shows the new (empty) needs")
	cutter.status = ""
	needs.tick(10.0)
	_check(not note.visible, "the old needs no longer refresh the note")

	note.queue_free()
	await process_frame
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		_failures += 1
		print("FAIL: ", message)
