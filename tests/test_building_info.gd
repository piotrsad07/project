extends SceneTree
## Checks the recipe lines on build cards and the tooltip over a building.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_building_info.gd

var _failures: int = 0


func _initialize() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var bakery: BuildingDef = load("res://data/buildings/bakery.tres")
	var house: BuildingDef = load("res://data/buildings/house.tres")
	var smithy: BuildingDef = load("res://data/buildings/smithy.tres")

	_check(RecipeText.short(bakery) == "2 flour makes 1 bread", "bakery recipe: %s" % RecipeText.short(bakery))
	_check(RecipeText.full(bakery).ends_with("seconds with one worker"), "full line: %s" % RecipeText.full(bakery))
	_check(RecipeText.short(smithy).begins_with("Can make"), "smithy has a choice: %s" % RecipeText.short(smithy))
	_check(RecipeText.short(house) == "", "a house makes nothing")

	var panel: BuildPanel = main.get_node("UI/BuildPanel")
	panel.visible = true
	var card := panel.card_for(&"bakery")
	await process_frame
	_check(_texts(card).contains("2 flour makes 1 bread"), "the card shows it: %s" % _texts(card))
	card.pressed.emit()
	_check(panel.details_text().contains("seconds"), "details show the time: %s" % panel.details_text())

	var spot := TestHelpers.find_grass_area(state.map, 6, 3)
	var placed := state.add_building(bakery, spot)
	var tip: BuildingTooltip = main.get_node("UI/BuildingTooltip")
	tip.set_process(false)
	tip.rest_on(placed, 0.1)
	_check(tip.shown_text() == "", "not before the mouse has rested")
	tip.rest_on(placed, 1.0)
	var shown := tip.shown_text()
	_check(shown.contains(placed.display_name) and shown.contains("Workers 0 of")
			and shown.contains("flour"), "the tooltip: %s" % shown)
	tip.rest_on(null, 0.1)
	_check(tip.shown_text() == "", "moving off hides it")

	print("PASS" if _failures == 0 else "FAILED %d" % _failures)
	quit(1 if _failures > 0 else 0)


func _texts(node: Node) -> String:
	var result := (node as Label).text + "\n" if node is Label else ""
	for child in node.get_children():
		result += _texts(child)
	return result


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
