extends SceneTree
## Not a test (no pass or fail): fights many battles without graphics and prints who wins and
## how many settlers die or get hurt. Nothing is changed. The 12 setups share the fights:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/measure_battles.gd -- 1000

const SETTLERS: Array[int] = [3, 6]
const WEAPONS: Array[String] = ["spear", "sword", "bow"]
## How many times over the test raiders (data/combat.tres) come.
const BANDS: Array[int] = [1, 2]

var _unit: UnitDef = load("res://data/units/worker.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	var args := OS.get_cmdline_user_args()
	var total := int(args[0]) if args.size() > 0 else 1000
	var runs := maxi(int(float(total) / (SETTLERS.size() * WEAPONS.size() * BANDS.size())), 1)
	print("%d fights per line" % runs)
	print("settlers  weapon  raiders  won  dead  hurt")
	for count in SETTLERS:
		for weapon in WEAPONS:
			for band in BANDS:
				_measure(count, weapon, band, runs)
	quit(0)


func _measure(count: int, weapon_id: String, band: int, runs: int) -> void:
	var state := StateFactory.with_goods(MapData.new(30, 30), {} as Dictionary[ResourceDef, int])
	state.clock = GameClock.new(load("res://data/game_clock.tres"))
	var system := WorkerSystem.new(state, PathfindingService.new(state, load("res://data/terrain_catalog.tres")))
	var weapon: ResourceDef = load("res://data/resources/%s.tres" % weapon_id)
	for i in count:
		system.spawn_worker_at(_unit, Vector2i(10 + i, 10))
		var worker: Worker = system.workers[i]
		worker.age = 25
		worker.weapon = weapon
		worker.ammo_count = weapon.quiver_size
	var raiders: Array[EnemyDef] = []
	for i in band:
		raiders.append_array(system.combat.def.test_raiders)
	system.combat.start_battle(raiders, Vector2i(10, 18))
	var result := BattleForecast.new()
	var dice := RandomNumberGenerator.new()
	for i in runs:
		dice.seed = i + 1
		result._add(BattleForecast.ready_copy(system.combat.snapshot(), dice))
	print("%8d  %6s  %7d  %3d%%  %4.1f  %4.1f" % [count, weapon_id, raiders.size(),
			result.win_percent, result.dead / runs, result.injured / runs])
