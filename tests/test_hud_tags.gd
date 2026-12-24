extends SceneTree
## The HUD tags: numbers, captions and tooltips from a real SettlementSummary.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_hud_tags.gd

var _failures: int = 0
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _store: BuildingDef = load("res://data/buildings/storehouse.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _resources: ResourceCatalog = load("res://data/resource_catalog.tres")
var _hunger: HungerDef = load("res://data/hunger.tres")
var _berries: ResourceDef = load("res://data/resources/berries.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	await _test_tags()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_tags() -> void:
	var state := GameState.new(MapData.new(30, 20))
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	system.set_hunger_def(_hunger)
	var summary := SettlementSummary.new()
	summary.setup(state, system, _resources, _hunger, 24)
	var tags: HudTags = (load("res://ui/HudTags.tscn") as PackedScene).instantiate()
	root.add_child(tags)
	await process_frame
	tags.setup(summary)
	_check(tags.tag_number(&"settlers") == "0" and tags.tag_caption(&"settlers") == "settlers", "no settlers yet")
	_check(tags.tag_caption(&"homes") == "homes", "no one homeless: caption 'homes'")
	# Four homeless starters, one house (2 adult beds): two move in, two stay homeless.
	for x in [10, 12, 14, 16]:
		system.spawn_worker_at(_unit, Vector2i(x, 10))
	state.add_building(_house, Vector2i(2, 2))
	var store := state.add_building(_store, Vector2i(8, 2))
	store.storage.put_back(_berries, 12)
	await process_frame
	var beds := _house.beds()
	_check(tags.tag_number(&"settlers") == "4", "settlers number: %s" % tags.tag_number(&"settlers"))
	_check(tags.tooltip_of(&"settlers") == "4 adults, 0 children, 2 homeless\n0 working, 4 idle\nClick to see the settler list", "settlers tooltip: %s" % tags.tooltip_of(&"settlers"))
	_check(tags.tag_number(&"homes") == "%d/%d" % [_house.adult_beds, beds], "homes number: %s" % tags.tag_number(&"homes"))
	_check(tags.tag_caption(&"homes") == "2 homeless", "homes caption: %s" % tags.tag_caption(&"homes"))
	var bed_word := "bed" if beds == 1 else "beds"
	_check(tags.tooltip_of(&"homes") == "1 house, %d %s each\nBuild a house to give every settler a bed" % [beds, bed_word], "homes tooltip: %s" % tags.tooltip_of(&"homes"))
	_check(tags.tag_number(&"happiness") == "—" and tags.tooltip_of(&"happiness") == "Coming later", "without happiness rules, happiness is a dash")
	_check(tags.tag_number(&"coins") == "0", "a new village has 0 silver")
	_check(tags.tag_caption(&"happiness") == "happiness" and tags.tag_caption(&"coins") == "silver", "captions")
	var meals := summary.food_meals()
	_check(tags.tag_number(&"meals") == str(int(floor(meals))) and tags.tag_caption(&"meals").ends_with("day"), "meals number: %s" % tags.tag_number(&"meals"))
	var berry_line := "Berries %d" % int(floor(summary.meals_of(_berries)))
	_check(tags.tooltip_of(&"meals").contains(berry_line), "meals tooltip has '%s': %s" % [berry_line, tags.tooltip_of(&"meals")])
	_check(tags.tooltip_of(&"meals").contains("Settlers eat about"), "meals tooltip has the per-day line")
	# More food: the tag refreshes by itself on the summary's signal.
	store.storage.put_back(_berries, 200)
	await process_frame
	_check(tags.tag_number(&"meals") == str(int(floor(summary.food_meals()))), "meals refresh after a stock change")
	# A second house: the other two settlers move in, and beds grow.
	state.add_building(_house, Vector2i(2, 6))
	await process_frame
	_check(tags.tag_number(&"homes") == "4/%d" % (2 * beds), "homes number after a second house: %s" % tags.tag_number(&"homes"))
	var tag: Control = tags.get_child(0)
	_check(tag.mouse_filter == Control.MOUSE_FILTER_STOP, "the tag takes the mouse for its tooltip")
	for child in tag.get_children():
		for inner in child.get_children():
			_check((inner as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE, "label ignores the mouse")
	state.rules = load("res://data/game_rules.tres") as GameRulesDef
	system.happiness.refresh()
	var with_rules: HudTags = (load("res://ui/HudTags.tscn") as PackedScene).instantiate()
	root.add_child(with_rules)
	await process_frame
	with_rules.setup(summary)
	_check(with_rules.tag_number(&"happiness") == str(summary.average_happiness()), "with happiness rules the tag shows the average (%s)" % with_rules.tag_number(&"happiness"))
	with_rules.free()
	tags.queue_free()
	await process_frame


func _check(condition: bool, label: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", label])
	if not condition:
		_failures += 1
