class_name BuildingDef
extends Resource
## Describes one kind of building. Make a new .tres file to add a building.
## Costs, produced and stored amounts are lists of "resource -> amount".

## Which placeholder model BuildingModel draws.
enum ModelShape { BOX, LOGS, WELL, LAMP, PALISADE, GATE }

## Short unique name used in code and saves, e.g. "house".
@export var id: StringName = &""
## Name shown to the player.
@export var display_name: String = ""
## How many tiles the building covers (x = across, y = down the map).
@export var footprint: Vector2i = Vector2i(1, 1)
## The entrance: the walkable tile just outside the door, relative to the top-left tile of the
## unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building
## with its door on the south side, left column. Turns with the building when it is rotated.
@export var entrance_offset: Vector2i = Vector2i(0, 1)
## The 3D model (a .glb from assets/models/buildings). Empty = the coloured placeholder box.
@export var model: PackedScene
## Height of the building in metres (the placeholder box, and where labels and bars float).
@export var height: float = 1.5
## Colour of the placeholder box.
@export var color: Color = Color(0.8, 0.7, 0.5)
## Shape of the placeholder model: a box, or logs lying on the ground (log piles).
@export var model_shape: ModelShape = ModelShape.BOX
## False for things units can walk over (a log pile on a stump). Buildings are solid.
@export var solid: bool = true
## The tab of the build menu this building is on. Empty = not in the build menu (piles).
@export var build_category: BuildCategoryDef
## Short text shown in the build menu details.
@export_multiline var description: String = ""
## The next tier this building can be upgraded to (null = none). The next tier's `cost` is the
## price; it must have the same footprint and entrance.
@export var upgrade_to: BuildingDef

## True for a watchtower: it warns of storms and floods a day ahead.
@export var warns_weather: bool = false

## It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
@export_range(0, 10) var needs_water_within: int = 0
## It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
@export_range(0, 10) var needs_mountain_within: int = 0
## Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
@export_range(0, 50) var ice_amount: int = 0
## Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
@export var wind_driven: bool = false
## It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
@export var upgrade_when_dug_out: bool = false
## Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
@export var hunts: bool = false
## A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
@export_range(0.0, 1.0) var food_rot_multiplier: float = 1.0
## How much it adds to the village's beauty (gardens, statues).
@export_range(0, 100) var beauty: int = 0
## True for the bard's stage: its bard lifts the village's mood.
@export var has_bard: bool = false
## True for a graveyard: the dead are buried and remembered here.
@export var is_graveyard: bool = false
## True for the Great Banner Hall, where advisors work.
@export var is_great_hall: bool = false
## Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
@export_range(0, 20) var guest_beds: int = 0

@export_group("Village life")
## Settlers who can bathe here at once in the evening (0 = not a bathhouse).
@export_range(0, 20) var bath_seats: int = 0
## A street lamp: burns candles in the dark seasons and cheers the homes near it.
@export var is_lamp: bool = false
## One settler stands the night watch here.
@export var keeps_watch: bool = false

@export_group("Defence")
## Placed by dragging a line, one piece per tile; no door once built (the palisade).
@export var drag_line: bool = false
## Settlers walk through, raiders can't (give it `solid` false).
@export var is_gate: bool = false
## Raiders with no way in can hack it down; this much damage does it (0 = they can't).
@export_range(0, 10000) var wall_health: int = 0
## Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap;
## give it `solid` false).
@export_range(0, 500) var trap_damage: int = 0
## The warning bell: rings when raiders are sighted.
## Captured bandits this building can hold (the Lockup).
@export var holds_prisoners: int = 0
@export var rings_alarm: bool = false
## Its workers are guards (see GuardSystem), and one Captain can be stationed here.
@export var is_barracks: bool = false
## At most this many may stand in the village (0 = as many as you like).
@export_range(0, 100) var max_count: int = 0

@export_group("Fire")
## Wooden enough to catch fire (stone and brick don't).
@export var burns: bool = false
## Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
@export var has_open_fire: bool = false
## A well: buckets are filled here.
@export var gives_water: bool = false

@export_group("Cost")
## What it costs to build, e.g. wood -> 30.
@export var cost: Dictionary[ResourceDef, int] = {}
## Seconds to construct. Not used by the rules yet (buildings appear instantly).
@export var build_time_seconds: float = 0.0

@export_group("Production")
## The resource this building gives out (leave empty if none): what it has of it is hauled to
## warehouses. It may be made on a timer (`production`) or brought in by its workers (trees).
@export var output: ResourceDef
## Also gives out these (the pit: clay is `output`, sand is here). Hauled like `output`.
@export var extra_outputs: Array[ResourceDef] = []
## Made now and then (mushrooms, baked dishes): haulers fetch them, but they don't count
## towards "Limit reached" for the workplace.
@export var side_goods: Array[ResourceDef] = []
@export_group("School and library")
## The skills a school can teach; empty = not a school. Its worker places are the seats.
@export var lesson_skills: SkillCatalog
## Experience a pupil gains each second (1.0 = as fast as real work).
@export_range(0.0, 5.0) var teaching_rate: float = 0.8
## Children learn this many times faster than adults.
@export_range(1.0, 5.0) var child_teaching_multiplier: float = 1.5
## Youngest age a child comes to school by themself.
@export_range(1, 100) var school_age: int = 6
## The school teaches no higher than this level.
@export_range(1, 150) var teaches_up_to: int = 50
## A library: skills without a passion can reach this level while it stands (0 = none).
@export_range(0, 150) var open_skill_cap: int = 0
## Dishes a skilled worker here invents (the bakery).
@export var dishes: Array[DishDef] = []
## Makes `output` on a timer (leave empty if it doesn't, e.g. the woodcutter, whose workers
## chop trees instead).
@export var production: ProductionDef
## Other things it can be told to make instead of `output`, one at a time (the Blacksmith's
## weapons). Each names its own `output`.
@export var other_recipes: Array[ProductionDef] = []
## A deep deposit the building must stand on (mine shaft): it can only be placed on a revealed
## one and makes its goods from it until it is used up. Empty = no deposit needed.
@export var requires_deposit: DepositDef

## Seasons in which it makes nothing and helps no fields (compared by id): bees in winter.
@export var rests_in: Array[SeasonDef] = []
## Shown above the building while it rests.
@export var rest_status: String = ""

@export_group("Field help")
## Field tiles within this many tiles (from the middle of the footprint) grow faster while a
## worker is assigned here (the apiary). 0 = helps nothing.
@export_range(0, 50) var field_help_radius: int = 0
## How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
@export_range(0.0, 2.0) var field_growth_bonus: float = 0.0
## How much more fruit a tree in reach gives: 0.25 = a quarter more.
@export_range(0.0, 2.0) var field_fruit_bonus: float = 0.0

## A meadow: animals of pens in reach graze here instead of eating stored feed, outside the
## `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
@export_range(0, 50) var grazing_capacity: int = 0
## How far (in tiles, centre to centre) a pen may be.
@export_range(0, 50) var graze_radius: int = 0

@export_group("Workers")
## How many workers can be assigned to work here (0 = nobody works here).
@export_range(0, 10) var worker_slots: int = 0
## The profession a worker takes on while assigned here (e.g. woodcutter).
@export var required_profession: ProfessionDef
## How many workers may build a construction site of this building at once (builders from a
## Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
@export_range(1, 10) var max_builders: int = 3
## How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
@export_range(1.0, 10.0) var carry_multiplier: float = 1.0
## Haulers fetch this building's output in loads of this size (0 = the usual full load). The
## Blacksmith makes few tools, so they are fetched 2 at a time.
@export_range(0, 50) var haul_load: int = 0
## What its assigned workers do when they are inside and free (e.g. data/work/chop_trees.tres:
## leave to chop trees). Empty = they stay inside (and produce, if it has a `production`).
@export var work: WorkBehaviour
## How far from the building (tiles, from the middle of its footprint) its workers look for trees.
@export_range(0, 50) var work_radius: int = 0
## How far (tiles, from the middle of its footprint) the player may move its work area. Every tile
## of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
@export_range(0, 100) var max_work_distance: int = 0
## Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
@export_range(0, 100) var max_field_distance: int = 0
## Farms only: the most field tiles this building may own.
@export_range(0, 400) var max_field_tiles: int = 0

## Research points each worker inside adds per second to the active research (the Scholar's hut).
@export_range(0.0, 100.0) var research_per_second: float = 0.0

@export_group("Storage")
## How much of each resource this building can store.
@export var storage: Dictionary[ResourceDef, int] = {}
## True for a warehouse: its stored goods are the player's resource total, building costs are paid
## from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
@export var is_warehouse: bool = false
## True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be
## taken out of a pile, never delivered into it, and it can't be demolished.
@export var is_pile: bool = false

@export_group("Housing")
## Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
@export var adult_beds: int = 0
## Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
@export var child_beds: int = 0
## Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or
## 1 charcoal). 0 = never needs fuel.
@export_range(0, 50) var heat_per_day: int = 0

@export_group("Herd")
## The animals kept here. Empty = not a pen.
@export var herd: AnimalDef

@export_group("Leisure")
## Seats for settlers spending the evening here. A building with any seat is a tavern.
@export_range(0, 100) var seats: int = 0


## True if settlers can live here.
func is_house() -> bool:
	return adult_beds + child_beds > 0


## All beds, adult and child.
func beds() -> int:
	return adult_beds + child_beds


## True if the entrance is a tile directly outside one edge of the (unrotated) footprint.
func is_entrance_valid() -> bool:
	var e := entrance_offset
	var beside_column := e.y >= 0 and e.y < footprint.y and (e.x == -1 or e.x == footprint.x)
	var beside_row := e.x >= 0 and e.x < footprint.x and (e.y == -1 or e.y == footprint.y)
	return beside_column or beside_row


## The footprint tile the door is in (unrotated): the one next to the entrance tile.
func door_cell() -> Vector2i:
	return Vector2i(clampi(entrance_offset.x, 0, footprint.x - 1), clampi(entrance_offset.y, 0, footprint.y - 1))


## Which way the door faces (unrotated), pointing from the building out to the entrance tile:
## (0, 1) = south, (0, -1) = north, (1, 0) = east, (-1, 0) = west.
func door_direction() -> Vector2i:
	return entrance_offset - door_cell()


## True if it does nothing in this season (null = no seasons = never).
func rests_in_season(season: SeasonDef) -> bool:
	return season != null and rests_in.any(func(entry: SeasonDef) -> bool: return entry.id == season.id)


## True if the building has room for its own output (needed to make or bring it in).
func can_hold_output() -> bool:
	return output == null or storage.get(output, 0) > 0


## What it gives out besides `output`: `extra_outputs` and the output's better qualities.
func other_outputs() -> Array[ResourceDef]:
	var result: Array[ResourceDef] = extra_outputs + QualityGoods.variants(output)
	for other in other_recipes:
		result.append(other.output)
		result.append_array(QualityGoods.variants(other.output))
	return result


## The plain goods it can make as its main output (the Blacksmith: tools and every weapon).
func outputs() -> Array[ResourceDef]:
	var result: Array[ResourceDef] = []
	if output != null:
		result.append(output)
	for other in other_recipes:
		result.append(other.output)
	return result
