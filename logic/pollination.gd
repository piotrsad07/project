class_name Pollination
extends RefCounted
## Bees help nearby plants: anything growing within BuildingDef.field_help_radius of a working
## apiary grows faster. Ask `growth_factor(state, cell)` for one tile; for many tiles at once take
## `helpers(state)` once and ask `factor_from` per tile (fields do; orchards can too). No nodes.


## The helpers that work right now: finished, a worker assigned, not paused, not burning and
## not resting for the season.
static func helpers(state: GameState) -> Array[PlacedBuilding]:
	return helpers_in(state, state.clock.season() if state.clock != null else null)


## As helpers, but for another season (null = no building rests), for looking ahead.
static func helpers_in(state: GameState, season: SeasonDef) -> Array[PlacedBuilding]:
	var result: Array[PlacedBuilding] = []
	for building in state.buildings:
		if building.type.field_help_radius <= 0 or building.is_under_construction():
			continue
		if building.work_paused or building.is_burning() or building.type.rests_in_season(season):
			continue
		if not state.assigned_workers(building).is_empty():
			result.append(building)
	return result


## How much faster this tile grows thanks to `working` helpers: 1.0 = no help. The best one
## counts; they don't add up.
static func factor_from(working: Array[PlacedBuilding], cell: Vector2i) -> float:
	var bonus := 0.0
	var middle := Vector2(cell) + Vector2(0.5, 0.5)
	for building in working:
		if building.footprint_centre().distance_to(middle) <= building.type.field_help_radius:
			bonus = maxf(bonus, building.type.field_growth_bonus)
	return 1.0 + bonus


## How much more fruit a tree on this tile gives: trees don't grow by the hour, so bees add to the
## harvest instead. 1.0 = no help; the best helper counts.
static func fruit_factor(state: GameState, cell: Vector2i) -> float:
	var bonus := 0.0
	var middle := Vector2(cell) + Vector2(0.5, 0.5)
	for building in helpers(state):
		if building.footprint_centre().distance_to(middle) <= building.type.field_help_radius:
			bonus = maxf(bonus, building.type.field_fruit_bonus)
	return 1.0 + bonus


static func growth_factor(state: GameState, cell: Vector2i) -> float:
	return factor_from(helpers(state), cell)


## Every tile a helper of this type would reach from here (for drawing it).
static func reach_cells(type: BuildingDef, grid_position: Vector2i, turn_degrees: int) -> Array[Vector2i]:
	var centre := Vector2(grid_position) + Vector2(Footprint.rotated_size(type.footprint, turn_degrees)) / 2.0
	var reach := type.field_help_radius + 1
	var result: Array[Vector2i] = []
	for y in range(floori(centre.y) - reach, floori(centre.y) + reach + 1):
		for x in range(floori(centre.x) - reach, floori(centre.x) + reach + 1):
			if centre.distance_to(Vector2(x, y) + Vector2(0.5, 0.5)) <= type.field_help_radius:
				result.append(Vector2i(x, y))
	return result
