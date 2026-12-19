extends SceneTree
## FieldsView: draws every field tile and changes with the crop state, and removes the drawing
## when the field goes. Also draws fields that already exist when it is set up (a loaded game).
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_fields_view.gd

var _failures: int = 0


func _initialize() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var map_view: MapView = main.get_node("MapView")
	var view: FieldsView = main.get("fields_view")
	var wheat: CropDef = load("res://data/crops/wheat.tres")
	var spot := _find_grass_area(state.map, 10, 6)
	var farm := state.add_building(load("res://data/buildings/farmhouse.tres"), spot)
	var a := spot + Vector2i(3, 0)
	var b := spot + Vector2i(4, 0)
	var cells: Array[Vector2i] = [a, b]
	state.fields.add_cells(farm, cells)
	_check(view.shows_field(a) and view.shows_field(b) and view.field_count() == 2, "new field tiles are drawn")
	_check(view.stage_shown(a) == FieldService.CropState.UNPLOWED, "a new tile is drawn unplowed")
	_check(view.stage_shown(spot) == -1, "a tile that is no field is not drawn")

	state.fields.plow(a)
	_check(view.stage_shown(a) == FieldService.CropState.PLOWED, "plowing changes the drawing")
	state.fields.plant(a, wheat)
	_check(view.stage_shown(a) == FieldService.CropState.GROWING, "planting shows growing plants")
	var young := view.plant_height(a)
	_check(young > 0.0 and young < 1.0, "a fresh sprout is short")
	_set_growth(state, a, 0.5)
	view.refresh_growth()
	_check(view.plant_height(a) > young, "plants grow taller with growth")
	_set_growth(state, a, 1.0)
	state.fields.tick(0.0)
	_check(view.plant_height(a) >= 0.0, "ticking keeps the view consistent")
	# Ripen it through the service itself.
	var hours := wheat.grow_game_hours * state.clock.def.seconds_per_game_hour
	var ticks := 0
	while state.fields.crop_state(a) == FieldService.CropState.GROWING and ticks < 100:
		state.fields.tick(hours)
		ticks += 1
	if state.fields.crop_state(a) == FieldService.CropState.RIPE:
		_check(view.stage_shown(a) == FieldService.CropState.RIPE, "a ripe crop is drawn ripe")
		state.fields.harvest(a)
		_check(view.stage_shown(a) == FieldService.CropState.UNPLOWED, "harvesting puts it back to unplowed")
	else:
		_check(state.fields.crop_state(a) == FieldService.CropState.UNPLOWED, "the crop died out of season: back to unplowed")
		_check(view.stage_shown(a) == FieldService.CropState.UNPLOWED, "the view follows a dead crop")

	state.execute(RemoveFieldCommand.new(farm, Rect2i(b, Vector2i.ONE)))
	_check(not view.shows_field(b) and view.shows_field(a), "removing a field removes its drawing")

	# A view set up later draws what already exists.
	var late := FieldsView.new()
	root.add_child(late)
	late.setup(state, map_view)
	_check(late.shows_field(a) and late.field_count() == 1, "a new view draws existing fields")

	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## Moves the clock so the crop on the tile is partly grown, using only the public tick.
func _set_growth(state: GameState, cell: Vector2i, target: float) -> void:
	var crop := state.fields.crop_of(cell)
	if crop == null:
		return
	var total := crop.grow_game_hours * state.clock.def.seconds_per_game_hour
	var missing := target - state.fields.growth(cell)
	if missing > 0.0:
		state.fields.tick(missing * total / maxf(state.clock.growth_multiplier(), 0.0001))


func _find_grass_area(map: MapData, width: int, height: int) -> Vector2i:
	for y in range(8, map.height - height - 8):
		for x in range(8, map.width - width - 8):
			var clear := true
			for dy in height:
				for dx in width:
					if map.get_tile(x + dx, y + dy) != MapData.Tile.GRASS:
						clear = false
			if clear:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
