extends SceneTree
## The Blacksmith's choice of things to make: tools by default, a weapon when told, the input
## it asks for, quality tiers, haulable and storable, the building panel's icons and the save.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_weapons.gd

var _failures: int = 0
var _smithy: BuildingDef = load("res://data/buildings/smithy.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _catalog: ResourceCatalog = load("res://data/resource_catalog.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_data()
	await _in_main()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_data() -> void:
	_check(_smithy.outputs().size() == 12, "tools, nine weapons, arrows and bolts")
	for good in _smithy.outputs():
		_check(good in _catalog.resources and (good.has_quality or good.id in [&"arrows", &"bolts"]) and good.icon != null, "%s is a good with tiers" % good.id)
		_check(_storehouse.storage.has(good) and _smithy.storage.has(good), "%s can be stored" % good.id)
	for recipe in _smithy.other_recipes:
		for input in recipe.inputs:
			_check(_smithy.storage.has(input) and input.substitutes.all(func(s: ResourceDef) -> bool: return _smithy.storage.has(s)),
					"the smithy holds %s for %s" % [input.id, recipe.output.id])


func _in_main() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var system: WorkerSystem = main.worker_system
	var spot := TestHelpers.find_grass_area(state.map, 8, 8)
	var smithy := state.add_building(_smithy, spot + Vector2i(2, 2))
	var smith: Worker = system.spawn_worker_at(load("res://data/units/worker.tres"), smithy.entrance_cell())
	state.assign_worker(smith, smithy)
	var sword: ResourceDef = load("res://data/resources/sword.tres")
	var tools: ResourceDef = load("res://data/resources/tools.tres")
	var charcoal: ResourceDef = load("res://data/resources/charcoal.tres")
	var wood: ResourceDef = load("res://data/resources/wood.tres")
	var stone: ResourceDef = load("res://data/resources/stone.tres")
	_check(smithy.output() == tools and smithy.recipe() == _smithy.production, "tools by default")

	var panel: Node = main.get_node("UI/BuildingPanel")
	main.get("_building_panel").show_building(smithy)
	await process_frame
	var button: Button = panel.find_child("Make_sword", true, false)
	_check(button != null, "the panel offers a sword")
	button.pressed.emit()
	_check(smithy.output() == sword and WorkOrders.goods_made(smithy)[0] == sword, "now it makes swords")
	_check(ResourceUses.makers(sword).has("Blacksmith"), "the game knows who makes swords")

	for input: ResourceDef in [wood, stone, charcoal]:
		smithy.storage.add_produced(input, 3)
	_check(ProductionSystem.recipe_status(smithy) == "", "charcoal stands in for coal")
	for i in 80:
		smith.enter_state(Worker.State.AT_WORKPLACE) if not smith.is_indoors() else null
		system.production.tick(1.0)
	var made := 0
	for good: ResourceDef in [sword] + QualityGoods.variants(sword):
		made += smithy.storage.get_amount(good)
	_check(made == 1, "one sword from one set of goods")
	_check(smithy.offers(sword), "and haulers can fetch it")

	var path := "user://test_weapons.json"
	var ctx: SaveContext = main.saves.make_save_context()
	_check(main.saves.save_paused_free(func(session: GameSession) -> bool:
		return SaveLoadService.save_game(session, ctx, path)), "saved")
	var loaded := SaveLoadService.load_game(ctx, path)
	_check(loaded != null and loaded.state.building_at(smithy.grid_position).making == sword, "the choice is saved")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(state.execute(SetMakingCommand.new(smithy.grid_position, tools)) and smithy.making == null, "back to tools")
	main.queue_free()


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: " + label)
