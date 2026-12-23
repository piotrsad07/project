extends SceneTree
## Not a test (no pass or fail): plays several years with the scripted village and prints, for
## each year, what was made, used and rotted and how the settlers fared. Numbers can be tried
## out in memory only (no .tres file is changed). Usage:
##   godot --headless --path . -s res://tests/measure_long.gd -- SEED STYLE YEARS [rotate] [goods] [tweak=path:property:value ...]
## STYLE is plain, bread or careless. Set XDG_DATA_HOME to an empty folder so no save is touched.

const YearVillage = preload("res://tests/year_village.gd")
const GOODS_PLAN: Array[String] = ["sheep_pen", "weaver", "tailor", "apiary", "chandler", "orchard", "fisher_hut"]
const GOODS_STAFF: Array[String] = ["sheep_pen", "weaver", "tailor", "apiary", "chandler", "orchard", "fisher_hut"]

var _village: RefCounted
var _sum: Dictionary = {}
var _tweaked: Array[Resource] = []   ## held so the game loads these changed copies


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var map_seed := int(args[0])
	var style := args[1]
	var years := int(args[2])
	for arg in args.slice(3):
		if arg.begins_with("tweak="):
			var parts := arg.trim_prefix("tweak=").split(":")
			var resource: Resource = load("res://data/%s.tres" % parts[0])
			_tweaked.append(resource)
			var target: Object = resource
			var path := parts[1].split(".")
			for i in path.size() - 1:
				target = target.get(path[i])
			target.set(path[path.size() - 1], str_to_var(parts[2]))
			print("tweak %s %s = %s" % [parts[0], parts[1], str(target.get(path[path.size() - 1]))])
	_village = YearVillage.new()
	_village.rotates = "rotate" in args
	await _village.start(self, map_seed, style == "bread", style != "careless")
	if "goods" in args:
		# After the first farm and house, so the village can still eat.
		var at: int = _village._plan.find("house", _village._plan.find("quarry")) + 1
		for id in GOODS_PLAN:
			_village._plan.insert(at, id)
			at += 1
		_village._staff.assign(GOODS_STAFF)
	var state: GameState = _village.state
	var clock := state.clock
	var day_hours := float(clock.def.hours_per_day)
	for year in years:
		_sum = {}
		for day in clock.def.season_catalog.days_per_year():
			if "fed" in args:
				_top_up()
			for hour in int(day_hours):
				_village.play(1.0)
				_move_areas()
			_add_day()
		_report(year + 1)
	print("hungry with food stored: %d, stuck: %d %s" % [_village.hungry_reports.size(),
			_village.stuck_reports.size(), str(_village.stuck_reports.slice(0, 3))])
	_village.close()
	quit(0)


## A person would point a quarry or forager hut at the next patch; the scripted player only
## does that for woodcutters, so it is done here.
func _move_areas() -> void:
	var state: GameState = _village.state
	var wanted := {"quarry": [MapData.Tile.STONE, "No stone"], "forager_hut": [MapData.Tile.BERRY_BUSH, "No berries"]}
	for building: PlacedBuilding in state.buildings:
		var entry: Array = wanted.get(String(building.type.id), [])
		if entry.is_empty() or building.status != entry[1]:
			continue
		var tile: Vector2i = _village._nearest_tile(entry[0], building.grid_position)
		for size: int in [9, 5, 3]:
			var rect := Rect2i(tile - Vector2i(int(size / 2.0), int(size / 2.0)), Vector2i(size, size))
			if state.execute(SetWorkAreaCommand.new(building, rect)):
				break


## "fed" (used to measure the late goods on their own): free food and materials every day.
func _top_up() -> void:
	var state: GameState = _village.state
	for id in ["meat", "stone", "wood", "wheat"]:
		var resource: ResourceDef = load("res://data/resources/%s.tres" % id)
		var missing := 60 - state.stockpile.total(resource)
		var gift: Dictionary[ResourceDef, int] = {resource: missing}
		if missing > 0 and state.stockpile.can_store(gift):
			state.stockpile.add(gift)


func _add_day() -> void:
	var state: GameState = _village.state
	var data: Dictionary = state.ledger.to_dictionary()
	for kind: String in data["yesterday"]:
		for id: String in data["yesterday"][kind]:
			var key := "%s %s" % [kind, id]
			_sum[key] = int(_sum.get(key, 0)) + int(data["yesterday"][kind][id])


func _report(year: int) -> void:
	var state: GameState = _village.state
	var seasons: Array = _village.seasons
	var starving := 0
	var cold := 0
	var died := 0
	var ill := 0
	var low := INF
	var count: int = seasons.size()
	# The season opened at the turn of the year is still empty, so it isn't counted.
	for season: Dictionary in seasons.slice(maxi(count - 5, 0), count - 1):
		starving += int(season["starving_hours"])
		cold += int(season["cold_house_days"])
		died += int(season.get("deaths", 0))
		ill += int(season.get("ill", 0))
		low = minf(low, season["min_meals"])
	var line := "YEAR %d settlers=%d starving=%d died=%d ill=%d cold_house_days=%d low_meals=%.0f meals=%.0f buildings=%d" % [
			year, _village.system.workers.size(), starving, died, ill, cold, low, _village._meals(), state.buildings.size()]
	print(line)
	var stored: PackedStringArray = []
	for resource: ResourceDef in _village._resources.resources:
		if state.stockpile.total(resource) > 0:
			stored.append("%s %d" % [resource.id, state.stockpile.total(resource)])
	print("  stored: " + ", ".join(stored))
	var keys := _sum.keys()
	keys.sort()
	var built: PackedStringArray = []
	for b: PlacedBuilding in state.buildings:
		built.append("%s%s(%d)%s" % [b.type.id, "*" if b.is_under_construction() else "",
				state.assigned_workers(b).size(), " [%s]" % b.status if b.status != "" else ""])
	var plan: Array = _village._plan
	print("  next: %s; built: %s" % [plan[_village._next] if _village._next < plan.size() else "-", ", ".join(built)])
	print("  flow: " + ", ".join(PackedStringArray(keys.map(func(k: String) -> String: return "%s %d" % [k, _sum[k]]))))
