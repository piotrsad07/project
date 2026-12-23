extends "res://tests/year_village.gd"
## Test helper (not a test). The scripted player of year_village.gd, but it keeps growing: more
## houses and food until the village is a Town, then the buildings a Town opens.

const TOWN_CAP := 18
const GROWTH_PLAN: Array[String] = [
	"farmhouse", "house", "forager_hut", "house", "farmhouse", "house", "house", "house",
]
const GROWTH_STAFF: Array[String] = [
	"farmhouse", "forager_hut", "farmhouse", "farmhouse", "forager_hut", "chicken_coop",
	"farmhouse", "farmhouse", "forager_hut", "woodcutter",
]
## The newest workplaces, built once the village is a Village.
const NEW_PLAN: Array[String] = ["orchard", "apiary", "chandler"]
## Not the Great Banner Hall: it needs planks, bricks, glass and cut stone, a whole industry the
## scripted player has not got. test_town.gd hands those over itself.
const TOWN_BUILDINGS: Array[String] = ["statue", "bard_stage"]

var _village_planned := false
var _town_planned := false


func start(tree: SceneTree, map_seed: int, with_bread: bool, is_careful: bool) -> void:
	await super(tree, map_seed, with_bread, is_careful)
	rotates = true   # crop changes and resting fields
	_plan.append_array(GROWTH_PLAN)
	_staff.append_array(GROWTH_STAFF)


func is_town() -> bool:
	return state.ranks.has_reached(&"town")


func _build() -> void:
	if state.ranks.has_reached(&"village") and not _village_planned:
		_village_planned = true
		for id in NEW_PLAN:
			_plan.insert(_next, id)
			_staff.insert(6, id)
	if is_town() and not _town_planned:
		_town_planned = true
		for id in TOWN_BUILDINGS:
			_plan.insert(_next, id)
			if id == "bard_stage":
				_staff.insert(6, id)
	# Past the other player's cap, and whenever somebody is homeless: a Village allows nobody to be.
	var homeless := system.workers.any(func(w: Worker) -> bool: return w.home == null)
	if state.stockpile.sites().is_empty() and (homeless or _adults() < TOWN_CAP) \
			and system.house_with_free_bed(false) == null and _finished("house") >= 2 and _place("house"):
		return
	super()


## The Great Banner Hall takes five minutes to build, so a builder standing at it is not stuck.
func _observe() -> void:
	for worker in system.workers:
		if worker.is_building() and _track.has(worker.settler_id):
			_track[worker.settler_id]["since"] = time
	super()
