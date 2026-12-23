extends SceneTree
## Checks the "You have" count and the lock progress on the build cards.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_build_cards.gd

var _failures: int = 0


func _initialize() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var panel: BuildPanel = main.get_node("UI/BuildPanel")
	panel.visible = true
	var house: BuildingDef = load("res://data/buildings/house.tres")

	var before := BuildingCount.of(state, house)
	var spot := TestHelpers.find_grass_area(state.map, 6, 2)
	state.add_building(house, spot)
	state.add_building(house.upgrade_to, spot + Vector2i(2, 0))
	_check(BuildingCount.of(state, house) == before + Vector2i(2, 0), "an upgraded house counts as a house")
	var card := panel.card_for(&"house")
	await process_frame
	_check(_texts(card).contains("You have %d" % (before.x + 2)), "the card says how many: %s" % _texts(card))

	var tavern := panel.card_for(&"tavern")
	await process_frame
	_check(_texts(tavern).contains("Village:"), "a rank-locked card says what is missing: %s" % _texts(tavern))
	tavern.pressed.emit()
	_check(panel.details_text().contains("Needs a Village") and panel.details_text().contains("settlers"),
			"its details list the requirements: %s" % panel.details_text())

	var baking: ResearchDef = state.research.catalog.find(&"baking")
	var milling: ResearchDef = state.research.catalog.find(&"milling")
	_check(UnlockProgress.research_short(state.research, baking) == "Research: Milling, then Baking", "earlier studies are named")
	state.research.progress[&"milling"] = milling.points / 4.0
	_check(UnlockProgress.research_short(state.research, milling) == "Research: Milling (25% studied)", "progress is a percentage")
	_check(UnlockProgress.research_lines(state.research, baking).size() == 2, "details list both studies")

	main.queue_free()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _texts(card: Button) -> String:
	var lines: PackedStringArray = []
	for label in card.find_children("*", "Label", true, false):
		lines.append((label as Label).text)
	return " | ".join(lines)


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
