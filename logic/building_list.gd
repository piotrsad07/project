class_name BuildingList
extends RefCounted
## The building list's columns, sorting and filters. No nodes.

enum Column { NAME, TYPE, WORKERS, STATUS, MADE }

const TITLES: Array[String] = ["Name", "Type", "Workers", "Status", "Made this season"]
const NO_VALUE_TEXT := "-"
const SITE_TEXT := "Construction site"
const FIRE_TEXT := "On fire"

static var _needs: VillageNeedsDef = load("res://data/village_needs.tres")


## Every building and site worth a row: no piles, and no upgrade or move sites (their building
## has the row).
static func listed(state: GameState) -> Array[PlacedBuilding]:
	var result: Array[PlacedBuilding] = []
	for building in state.buildings:
		if not building.type.is_pile and building.upgrade_of == null and building.move_of == null:
			result.append(building)
	return result


## Ascending means A to Z, the most open places first, problems first and the most made first.
static func sorted(state: GameState, column: Column, reversed: bool = false) -> Array[PlacedBuilding]:
	var result := listed(state)
	result.sort_custom(func(a: PlacedBuilding, b: PlacedBuilding) -> bool:
		var order := _compare(state, a, b, column)
		if order == 0:
			return a.display_name.naturalnocasecmp_to(b.display_name) < 0
		return order > 0 if reversed else order < 0)
	return result


## `search` is part of the name or type (capitals don't matter).
static func matches(building: PlacedBuilding, search: String, problems_only: bool = false) -> bool:
	if problems_only and not has_problem(building):
		return false
	var wanted := search.strip_edges()
	return wanted == "" or building.display_name.containsn(wanted) or building.type.display_name.containsn(wanted)


## The same statuses the Village needs list leaves out are no problem here either.
static func has_problem(building: PlacedBuilding) -> bool:
	if building.is_burning():
		return true
	return building.status != "" and not _needs.ignored_statuses.has(building.status)


static func cell(state: GameState, building: PlacedBuilding, column: Column) -> String:
	match column:
		Column.NAME:
			return building.display_name
		Column.TYPE:
			return building.type.display_name
		Column.WORKERS:
			if building.is_under_construction() or building.type.worker_slots <= 0:
				return NO_VALUE_TEXT
			return "%d/%d" % [state.assigned_workers(building).size(), building.worker_places()]
		Column.STATUS:
			return _status_text(building)
	var made := ProducedGoods.this_season(building, state.clock)
	return NO_VALUE_TEXT if made.is_empty() else ProducedGoods.text(made)


static func _status_text(building: PlacedBuilding) -> String:
	if building.is_burning():
		return FIRE_TEXT
	if building.is_under_construction():
		return SITE_TEXT
	if building.status != "":
		return building.status
	if building.upgrade_site != null:
		return "Upgrading"
	return "Moving" if building.move_site != null else NO_VALUE_TEXT


static func _compare(state: GameState, a: PlacedBuilding, b: PlacedBuilding, column: Column) -> int:
	match column:
		Column.WORKERS:
			return _open_places(state, b) - _open_places(state, a)
		Column.STATUS:
			var order := int(has_problem(b)) - int(has_problem(a))
			return order if order != 0 else _status_text(a).naturalnocasecmp_to(_status_text(b))
		Column.MADE:
			return ProducedGoods.total(ProducedGoods.this_season(b, state.clock)) \
					- ProducedGoods.total(ProducedGoods.this_season(a, state.clock))
	return cell(state, a, column).naturalnocasecmp_to(cell(state, b, column))


## -1 for buildings nobody can work in, so they sort after full ones.
static func _open_places(state: GameState, building: PlacedBuilding) -> int:
	if building.is_under_construction() or building.type.worker_slots <= 0:
		return -1
	return maxi(building.worker_places() - state.assigned_workers(building).size(), 0)
