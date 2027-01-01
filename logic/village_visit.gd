class_name VillageVisit
extends RefCounted
## A practice raid on a friend's village, read from their save file. It all happens in a
## session of its own that is thrown away: neither village changes. No nodes.

## Who a friend's raid is from.
const RAIDER_ORIGIN := "a friend"
const FOLDER := "user://friends"
## The player's own copy to send.
const MY_COPY := "my_village.json"
## A friend's file is untrusted: far more than a real village needs, far less than hurts.
const MAX_FILE_BYTES := 16 * 1024 * 1024
const MAX_MAP_SIDE := 256
const MAX_CELLS := 64
const MAX_PEOPLE := 500
const MAX_BUILDINGS := 3000
const NAME_LENGTH := 40

## Why load_village returned null.
static var last_error: String = ""

var session: GameSession
## The names of the raiding settlers who died.
var fallen: Array[String] = []
## CombatSystem's report, empty while the fight goes on.
var report: Dictionary = {}


func _init(friend: GameSession) -> void:
	session = friend
	var combat := session.worker_system.combat
	combat.enemy_beaten.connect(func(enemy: Combatant) -> void:
		if enemy.dead:
			fallen.append(short_name(enemy.enemy.display_name)))


## The village files in the folder.
static func files(folder: String = FOLDER) -> PackedStringArray:
	var found: PackedStringArray = []
	var dir := DirAccess.open(folder)
	if dir == null:
		return found
	for file in dir.get_files():
		if file.ends_with(".json"):
			found.append(file)
	return found


## Settlers who can go on a raid or stand against one.
static func armed(workers: Array[Worker]) -> Array[Worker]:
	return workers.filter(func(w: Worker) -> bool:
		return w.weapon != null and not w.is_child() and w.can_march() and not w.is_gravely_ill())


static func short_name(text: String) -> String:
	return text.replace("\n", " ").left(NAME_LENGTH)


## The friend's village, or null (see last_error). Nothing of it is written anywhere.
static func load_village(ctx: SaveContext, path: String) -> GameSession:
	last_error = ""
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		last_error = "The village file could not be opened."
		return null
	if file.get_length() > MAX_FILE_BYTES:
		last_error = "This village file is too big."
		return null
	var data: Variant = JSON.parse_string(file.get_as_text())
	if not data is Dictionary:
		last_error = "This village file is damaged."
		return null
	var problem := _problem(ctx, data)
	if not problem.is_empty():
		last_error = problem
		return null
	var loaded := SaveLoadService.from_dictionary(data, ctx)
	if loaded == null:
		last_error = SaveLoadService.last_error if not SaveLoadService.last_error.is_empty() \
				else "This village file is damaged."
	return loaded


## The limits the ordinary load does not have; "" if the file is within them.
static func _problem(ctx: SaveContext, data: Dictionary) -> String:
	var world: Variant = data.get("world")
	if not world is Dictionary or not world.get("settings") is Dictionary:
		return "This village file is damaged."
	for side: String in ["width", "height"]:
		var size: Variant = world["settings"].get(side, 0)
		if not (size is float or size is int) or size > MAX_MAP_SIDE:
			return "This village's map is too big."
	if _count(world.get("cells")) > MAX_CELLS:
		return "This village's map is too big."
	if _count(data.get("workers")) > MAX_PEOPLE or _count(data.get("enemies")) > MAX_PEOPLE:
		return "This village has too many people."
	var buildings: Variant = data.get("buildings")
	if not buildings is Array or buildings.size() > MAX_BUILDINGS:
		return "This village has too many buildings."
	for entry: Variant in buildings:
		if not entry is Dictionary or ctx.find_building(StringName(str(entry.get("type", "")))) == null:
			return "This village has a building your game does not know."
	return ""


static func _count(value: Variant) -> int:
	return value.size() if value is Array else 0


## Puts these settlers of yours at the edge of their map as raiders. False if there is no way in.
## Your settlers are only read.
func start(squad: Array[Worker]) -> bool:
	var system := session.worker_system
	var combat := system.combat
	combat.clear_enemies()   # a fight that was going on when they saved
	system.raids.raid = null
	system.raids.all_clear()
	if squad.is_empty() or system.raids.start_raid(RAIDER_ORIGIN, squad.size()) == null:
		return false
	var kinds: Array[EnemyDef] = []
	for settler in squad:
		var kind := EnemyDef.new()
		kind.display_name = settler.display_name
		kind.color = Color(0.75, 0.12, 0.1)
		kind.health = combat.def.max_health
		kinds.append(kind)
	system.raids.raid.kinds = kinds
	for defender in armed(system.workers):
		defender.release_post()
		defender.charge = true
	system.raids.arrive()
	if not combat.is_fighting():
		return false
	var raiders := combat.enemies()
	for i in raiders.size():
		var raider := raiders[i]
		var settler: Worker = squad[kinds.find(raider.enemy)]
		raider.read(settler, combat.def)   # their own health, gear, skills and scars
		raider.bleeding = false
		raider.banner = false
		raider.lead = null
		raider.charge = true
		raider.post = Worker.NO_POST
		raider.refuge = Worker.NO_POST
		raider.walker.speed = settler.walker.speed
	BattleForecast.order_charge(combat.snapshot())
	combat.battle_ended.connect(func(ended: Dictionary) -> void: report = ended, CONNECT_ONE_SHOT)
	return true


func is_over() -> bool:
	return not report.is_empty()


## A slice of the fight, for watching it.
func step(delta: float) -> void:
	var combat := session.worker_system.combat
	if is_over() or not combat.is_fighting():
		return
	combat.tick(delta)
	if combat.is_fighting() and combat.battle.seconds > combat.def.max_raid_seconds:
		skip()


## Settles the rest of the fight at once.
func skip() -> void:
	if not is_over():
		session.worker_system.combat.simulate_now()


func result_text() -> String:
	var held := int(report.get("loaded", 0)) == 0
	var lines: PackedStringArray = ["Their village held!" if held else "Your squad got away with goods."]
	var theirs: Array = report.get("dead", []).map(func(text: String) -> String: return short_name(text))
	lines.append("Your fallen: %s" % (", ".join(PackedStringArray(fallen)) if not fallen.is_empty() else "nobody"))
	lines.append("Their fallen: %s" % (", ".join(PackedStringArray(theirs)) if not theirs.is_empty() else "nobody"))
	var taken: PackedStringArray = []
	var loot: Dictionary = report.get("taken", {})
	for good: StringName in loot:
		taken.append("%d %s" % [loot[good], String(good).replace("_", " ")])
	if not taken.is_empty():
		lines.append("You would have carried off %s." % ", ".join(taken))
	lines.append("Practice only: neither village has changed.")
	return "\n".join(lines)
