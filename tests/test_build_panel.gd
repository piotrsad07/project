extends SceneTree
## Checks the build menu: tabs, cards per tab, affordable/unaffordable styles, details, signals.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_build_panel.gd

var _failures: int = 0
var _building_signals: Array[BuildingDef] = []
var _road_signals: Array[RoadDef] = []
var _demolish_count: int = 0


func _initialize() -> void:
	var wood: ResourceDef = load("res://data/resources/wood.tres")
	var stone: ResourceDef = load("res://data/resources/stone.tres")
	var buildings: BuildingCatalog = load("res://data/building_catalog.tres")
	var roads: RoadCatalog = load("res://data/road_catalog.tres")
	var categories: BuildCategoryCatalog = load("res://data/build_category_catalog.tres")
	var state := StateFactory.with_goods(MapData.new(10, 10), {wood: 500})
	var panel: BuildPanel = (load("res://ui/BuildPanel.tscn") as PackedScene).instantiate()
	root.add_child(panel)
	await process_frame
	_check(panel.tab_ids().is_empty() and panel.details_text() == "", "without setup the panel shows only the title")
	panel.setup(state.stockpile, buildings, roads, categories)
	panel.building_selected.connect(func(type: BuildingDef) -> void: _building_signals.append(type))
	panel.road_selected.connect(func(road: RoadDef) -> void: _road_signals.append(road))
	panel.demolish_selected.connect(func() -> void: _demolish_count += 1)
	await process_frame

	_test_tabs(panel, categories)
	_test_tab_contents(panel, buildings, categories)
	await _test_affordable_and_not(panel, state, buildings, stone)
	_test_road_and_demolish(panel, roads)
	await _test_stays_above_note(panel)
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_tabs(panel: BuildPanel, categories: BuildCategoryCatalog) -> void:
	var ids := panel.tab_ids()
	_check(ids == [&"housing", &"production", &"food", &"storage", &"roads", &"defence", &"layouts", &"upgrade", &"clear_land", &"demolish"], "tabs are in catalog order: %s" % [ids])
	for category in categories.categories:
		_check(panel.tab_button(category.id).text == category.display_name, "tab '%s' shows its name" % category.id)
		_check(panel.tab_button(category.id).theme_type_variation == &"BuildTabButton", "tab '%s' uses BuildTabButton" % category.id)
	_check(panel.current_tab() == &"housing", "the first tab is open at the start")


func _test_tab_contents(panel: BuildPanel, buildings: BuildingCatalog, categories: BuildCategoryCatalog) -> void:
	for category in categories.categories:
		if category.kind != BuildCategoryDef.Kind.BUILDINGS:
			continue
		panel.select_tab(category.id)
		var expected: Array[StringName] = []
		for type in buildings.buildings:
			if type.build_category == category:
				expected.append(type.id)
		var shown: Array[StringName] = []
		for type in buildings.buildings:
			if panel.is_card_affordable(type.id) or panel.get_node("Margin/Content/Scroll/Cards").has_node("Card_%s" % type.id):
				shown.append(type.id)
		_check(shown == expected and not expected.is_empty(), "tab '%s' shows exactly its buildings %s" % [category.id, expected])
	for hidden in [&"pile", &"log_pile"]:
		_check(panel.card_for(hidden) == null, "'%s' is in no tab" % hidden)
	_check(panel.card_for(&"woodcutter") != null and panel.current_tab() == &"production", "card_for opens the tab that holds the card")


func _test_affordable_and_not(panel: BuildPanel, state: GameState, buildings: BuildingCatalog, stone: ResourceDef) -> void:
	var house := buildings.find(&"house")
	var card := panel.card_for(&"house")
	_check(card.name == "Card_house", "cards are named Card_<id>")
	_check(card.theme_type_variation == &"BuildCard", "an affordable card is BuildCard")
	_check(_label_variations(card) == [&"CardNameLabel", &"CardCostLabel"], "its labels are the normal ones")
	card.pressed.emit()
	_check(_building_signals == [house], "pressing it emits building_selected(house)")
	_check(panel.selected_card_id() == &"house", "it is the selected card")
	var details := panel.details_text()
	_check(details.contains("1 x 1, 0 workers"), "details show size and workers: %s" % details)
	_check(details.contains(house.description), "details show the description")
	_check(details.contains("You can afford it. Click on the map to place it."), "details show the good note")
	var cutter := panel.card_for(&"woodcutter")
	cutter.pressed.emit()
	_check(panel.details_text().contains("2 x 2, 2 workers"), "woodcutter details: 2 x 2, 2 workers")

	var store := panel.card_for(&"storehouse")
	_check(store.theme_type_variation == &"BuildCardUnaffordable", "no stone: the storehouse card is unaffordable")
	_check(_label_variations(store) == [&"CardNameBadLabel", &"CardCostBadLabel"], "its labels are the red ones")
	var before := _building_signals.size()
	store.pressed.emit()
	_check(_building_signals.size() == before, "pressing it emits nothing")
	_check(panel.selected_card_id() == &"storehouse", "it is still the selected card")
	_check(panel.details_text().contains("Needs %d stone more" % buildings.find(&"storehouse").cost[stone]), "details show the bad note: %s" % panel.details_text())
	var cost_text := StockpileService.describe(buildings.find(&"storehouse").cost)
	_check(_label_texts(store)[1] == cost_text, "the card shows the cost '%s'" % cost_text)

	var extra: Dictionary[ResourceDef, int] = {stone: 100}
	state.execute(AddResourcesCommand.new(extra))
	await process_frame
	_check(panel.is_card_affordable(&"storehouse") and store.theme_type_variation == &"BuildCard", "with stone the card flips to affordable")
	_check(panel.details_text().contains("You can afford it."), "and the note turns good")
	store.pressed.emit()
	_check(_building_signals.back().id == &"storehouse", "now pressing it emits building_selected")
	panel.select_tab(&"housing")
	_check(panel.selected_card_id() == &"" and panel.details_text() == "", "switching tab clears the details")


func _test_road_and_demolish(panel: BuildPanel, roads: RoadCatalog) -> void:
	var road := roads.find(&"dirt_road")
	var card := panel.card_for(&"dirt_road")
	_check(panel.current_tab() == &"roads" and card != null, "the road card is on the Roads tab")
	_check(_label_texts(card)[1] == "%s a tile" % StockpileService.describe(road.cost), "road cost reads 'N wood a tile'")
	card.pressed.emit()
	_check(_road_signals == [road], "pressing it emits road_selected")
	_check(panel.details_text().contains("1 x 1, 0 workers") and panel.details_text().contains("drag"), "road details")
	var demolish := panel.card_for(&"demolish")
	_check(demolish != null and panel.current_tab() == &"demolish", "the demolish card is on the Demolish tab")
	demolish.pressed.emit()
	_check(_demolish_count == 1, "pressing it emits demolish_selected")
	_check(panel.details_text().contains("Any size") and panel.details_text().contains("Click a building, or drag a box over several."), "demolish details")


func _label_texts(card: Button) -> Array[String]:
	var result: Array[String] = []
	for label in card.find_children("*", "Label", true, false):
		result.append((label as Label).text)
	return result


## The menu ends just above the Village needs note; a long tab scrolls instead of reaching it.
func _test_stays_above_note(panel: BuildPanel) -> void:
	root.size = Vector2i(1280, 900)
	var note := Control.new()
	note.position = Vector2(18.0, 750.0)
	note.size = Vector2(320.0, 130.0)
	root.add_child(note)
	panel.set_note_below(note)
	panel.select_tab(&"production")
	await process_frame
	await process_frame
	_check_bottom(panel, note.position.y - BuildPanel.NOTE_GAP, "a long tab")
	var scroll: ScrollContainer = panel.get_node("Margin/Content/Scroll")
	var cards: Control = panel.get_node("Margin/Content/Scroll/Cards")
	_check(scroll.size.y < cards.size.y, "the card list scrolls when the window is short")
	panel.select_tab(&"demolish")
	await process_frame
	await process_frame
	_check_bottom(panel, note.position.y - BuildPanel.NOTE_GAP, "a short tab")
	note.position.y = 700.0
	await process_frame
	await process_frame
	_check_bottom(panel, 700.0 - BuildPanel.NOTE_GAP, "after the note grows")
	note.visible = false
	await process_frame
	await process_frame
	_check_bottom(panel, panel.get_viewport_rect().size.y - BuildPanel.BOTTOM_MARGIN, "with the note hidden")


func _check_bottom(panel: BuildPanel, wanted: float, label: String) -> void:
	var bottom := panel.position.y + panel.size.y
	_check(absf(bottom - wanted) <= 1.0, "%s: menu ends at %s (bottom %s)" % [label, wanted, bottom])


func _label_variations(card: Button) -> Array[StringName]:
	var result: Array[StringName] = []
	for label in card.find_children("*", "Label", true, false):
		if (label as Label).visible:   # the status line is hidden when there is nothing to say
			result.append((label as Label).theme_type_variation)
	return result


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		_failures += 1
		print("FAIL: ", label)
