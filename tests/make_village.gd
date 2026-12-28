extends SceneTree
## A tool, not a test: the scripted player builds a village and saves it. Without arguments it
## puts "Test village" into the Load screen, grown for six seasons (about three minutes).
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/make_village.gd
## Options after "--": seasons=21 (about a Town), settlers=100 (extra people are added at the
## end, without homes), seed=3, out=res://tests/saves/name.json (a file instead of the Load screen).

const Village = preload("res://tests/town_village.gd")


func _initialize() -> void:
	var options := {"seasons": "6", "settlers": "0", "seed": "3", "out": ""}
	for arg in OS.get_cmdline_user_args():
		var parts := arg.split("=")
		if parts.size() == 2 and options.has(parts[0]):
			options[parts[0]] = parts[1]
		else:
			printerr("Unknown option: %s" % arg)
			quit(1)
			return
	var village := Village.new()
	await village.start(self, int(options["seed"]), false, true)
	var state := village.state
	var season_hours := float(state.clock.def.hours_per_day * state.clock.def.season_catalog.days_per_year()) / 4.0
	for season in int(options["seasons"]):
		village.play(season_hours)
		print("season %d: %s, %d settlers" % [season + 1, state.ranks.current_id, village.system.workers.size()])
	_add_settlers(village, int(options["settlers"]))

	var path: String = options["out"]
	if path.is_empty():
		path = "user://test_village.json"
	var main: Node = village.main
	var saved: bool = main.saves.save_paused_free(func(session: GameSession) -> bool:
		return SaveLoadService.save_game(session, main.saves.make_save_context(), path, "Test village"))
	village.close()   # puts the saves folder back as it was, so the village goes in afterwards
	if saved and options["out"] == "":
		var slot := SaveSlots.slot_path("test_village")
		saved = DirAccess.rename_absolute(path, slot) == OK
		path = slot
	print("%s %s" % ["Saved" if saved else "Could not save", ProjectSettings.globalize_path(path)])
	quit(0 if saved else 1)


## Extra settlers for speed tests, standing around the first storehouse.
func _add_settlers(village: Village, wanted: int) -> void:
	var main: Node = village.main
	var middle: Vector2i = village.state.buildings[0].entrance_cell()
	var radius := 1
	while village.system.workers.size() < wanted and radius < 30:
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				var cell := middle + Vector2i(dx, dy)
				if village.system.workers.size() < wanted and maxi(absi(dx), absi(dy)) == radius \
						and main.pathfinding.is_walkable(cell):
					village.system.spawn_worker_at(main.start_settings.starting_worker_unit, cell)
		radius += 1
