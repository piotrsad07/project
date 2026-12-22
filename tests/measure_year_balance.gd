extends SceneTree
## Not a test (no pass or fail): plays whole years with the scripted village on several maps and
## prints season by season what was eaten, burned and lost. Run one setup or all of them:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/measure_year_balance.gd -- 12345 plain 1 [rotate]

const YearVillage = preload("res://tests/year_village.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var map_seed := int(args[0]) if args.size() > 0 else 12345
	var style := args[1] if args.size() > 1 else "plain"   # plain, bread or careless
	var years := int(args[2]) if args.size() > 2 else 1
	var village := YearVillage.new()
	village.rotates = args.size() > 3 and args[3] == "rotate"
	await village.start(self, map_seed, style == "bread", style != "careless")
	var clock := village.state.clock
	var started := Time.get_ticks_msec()
	for year in years:
		village.play(float(clock.def.hours_per_day * clock.def.season_catalog.days_per_year()))
		print("seed %d, %s, after year %d:" % [map_seed, style, year + 1])
		print(village.summary())
	print("  stuck: %s" % str(village.stuck_reports.slice(0, 5)))
	print("  hungry with food stored: %d %s" % [village.hungry_reports.size(), str(village.hungry_reports.slice(0, 5))])
	print("  took %d s" % (int((Time.get_ticks_msec() - started) / 1000.0)))
	village.close()
	quit(0)
