class_name GameRulesDef
extends Resource
## Rules that can differ between games, such as by difficulty. Make a new .tres file to add a
## set; the game uses the one given to GameState.rules (see Main).

## Share of a building's cost paid back when it is demolished (0.5 = half, rounded down).
@export_range(0.0, 1.0) var refund_ratio: float = 0.5

## Share of a building's cost needed to move it (0.3 = 30%, rounded up).
@export_range(0.0, 1.0) var move_cost_ratio: float = 0.3

## Share of a building's build time needed to move it (0.5 = half).
@export_range(0.0, 1.0) var move_time_ratio: float = 0.5

## Real seconds the "Undo (Ctrl+Z)" button shows after placing something (0 = no undo).
@export_range(0.0, 60.0) var undo_seconds: float = 10.0
## Goods short of a full load are fetched anyway after lying this many game hours unchanged.
@export_range(1.0, 240.0) var part_load_after_hours: float = 24.0

## What is left on the ground when a warehouse is demolished: a small pile holding its goods.
## Workers carry the goods back to warehouses.
@export var pile_type: BuildingDef

## How a finished building is named: type name, then its number (Woodcutter 1, Woodcutter 2).
@export var building_name_format: String = "%s %d"

## Most skills one settler can have a passion for.
@export_range(0, 10) var passion_limit: int = 3

## Work speed of a settler with no home (0.8 = 20% slower). 1.0 = no penalty: being homeless lowers happiness instead.
@export_range(0.1, 1.0) var homeless_work_multiplier: float = 1.0

@export_group("Day and weather")
## Work speed between sunset and sunrise. 0 = settlers sleep (1.0 here so tests stay exact).
@export_range(0.0, 1.0) var night_work_multiplier: float = 1.0
## The weather that can happen (empty = always fine).
@export var weather: WeatherCatalog
## What a settler drinks on an evening at the tavern, one unit from the stores (null = nothing).
@export var tavern_drink: ResourceDef
## Happiness that drink gives (only with HappinessDef).
@export_range(0, 30) var tavern_drink_points: int = 5
## Mushrooms foragers find under trees after rain (null = none).
@export var mushrooms: BushDef

## How close (tiles) to water a spring flood stops work.
@export_range(0, 6) var flood_reach: int = 2
## Inn guests, travelling players, map pieces, the old road and dyes (none = nothing comes).
@export var visitors: VisitorsDef
## Place names, renown, contests, the writer and the timelapse (none = none of it).
@export var legacy: LegacyDef
## Tools that wear out (empty = nobody needs tools).
@export var tools: ToolDef
## Warm clothes (empty = nobody wears any).
@export var clothing: ClothingDef

## Candles in houses (empty = nobody lights any).
@export var candles: CandleDef

## Food rot, animals, people and the charter (empty = none of it happens).
@export var life: LifeDef

## Settler happiness (empty = nobody has moods; tests stay exact).
@export var happiness: HappinessDef

## Market day and silver (empty = no merchant ever comes).
@export var market: MarketDef

## The sacred grove (empty = a new game gets none).
@export var grove: GroveDef

## Fire and wells (empty = nothing ever burns).
@export var fire: FireDef

@export_group("World cells")
## Settlers needed for each merge of a neighbouring world cell: the first number unlocks the
## first merge, the second the second merge, and so on. Later merges need the last number.
@export var merge_population_milestones: PackedInt32Array = PackedInt32Array([10, 25, 45, 70, 100])
## The food that every merge costs (see merge_food_cost).
@export var merge_food: ResourceDef
## How much of `merge_food` one merge costs.
@export_range(0, 1000) var merge_food_cost: int = 40


## Settlers needed for the next merge, when `merges_done` cells were merged already.
func merge_population_needed(merges_done: int) -> int:
	if merge_population_milestones.is_empty():
		return 0
	return merge_population_milestones[mini(merges_done, merge_population_milestones.size() - 1)]


## What one merge costs (empty if no food is set).
func merge_cost() -> Dictionary[ResourceDef, int]:
	var cost: Dictionary[ResourceDef, int] = {}
	if merge_food != null and merge_food_cost > 0:
		cost[merge_food] = merge_food_cost
	return cost
## Seconds of work to dig out a stump (clearing marked land; a tree is chopped first).
@export_range(0.0, 600.0) var stump_clear_seconds: float = 4.0

@export_group("Builders")
## The most builders the player can send to one site. A building type whose `max_builders` is
## higher keeps its own number.
@export_range(1, 20) var max_builders_per_site: int = 6

@export_group("Production limits")
## How much one press of − or + changes a "stop at" limit.
@export_range(1, 100) var production_limit_step: int = 10

@export_group("Offered road")
## The road offered from a new building's door to the nearest road (empty = never offered).
@export var offered_road: RoadDef
## Settlers in one row when a group marches somewhere.
@export var march_rank_width: int = 10
## The longest road (tiles) that is offered.
@export_range(1, 60) var offered_road_max_tiles: int = 15
## Real seconds the offer stays on screen.
@export_range(1.0, 120.0) var offered_road_seconds: float = 20.0
