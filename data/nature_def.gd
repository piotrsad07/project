class_name NatureDef
extends Resource
## The numbers of the living world: herds, returning forest, regional disasters, plague, ruins
## and expeditions (see NatureSystem and ExpeditionSystem). data/nature.tres.

@export_group("Herds")
## Animals taken lately that make the herds leave.
@export_range(1, 100) var hunted_too_many: float = 10.0
## How much of that is forgotten each day.
@export_range(0.0, 20.0) var hunted_forgotten_per_day: float = 1.5
@export_range(1, 60) var herds_away_days: int = 3
## Share of the game that moves off on the first day of autumn.
@export_range(0.0, 1.0) var autumn_leaving_share: float = 0.3

@export_group("Returning forest")
@export var forest_tree: TreeDef
## Days an old field lies untouched before trees take it.
@export_range(0, 60) var fallow_days: int = 3
## A tree must stand within this many tiles.
@export_range(1, 6) var seed_reach: int = 2
@export_range(1, 10) var saplings_per_day: int = 2

@export_group("Regional disasters")
@export_range(0.0, 1.0) var fortune_lost: float = 0.2
@export_range(0, 30) var trader_delay_days: int = 3

@export_group("Plague")
@export_range(1, 50) var plague_first_year: int = 3
## Chance per season, from that year, that a plague starts.
@export_range(0.0, 1.0) var plague_chance: float = 0.06
## Days between one village and the next.
@export_range(1, 30) var plague_step_days: int = 3
@export_range(0.0, 1.0) var plague_death_share: float = 0.3
## Days it waits at your gates.
@export_range(1, 30) var plague_gate_days: int = 6
## Chance per such day that a traveller brings it in.
@export_range(0.0, 1.0) var plague_entry_chance: float = 0.35
## Days it stays once inside.
@export_range(1, 30) var plague_days: int = 6
@export_range(1.0, 10.0) var plague_illness_multiplier: float = 4.0
@export_range(1.0, 5.0) var plague_death_multiplier: float = 2.0

@export_group("Ruins")
@export var fates: Array[RuinFateDef] = []
## Days a burnt building waits to be rebuilt before it is only a ruin.
@export_range(1, 200) var ruin_after_days: int = 12
## Share of the building's cost still lying in your own ruin.
@export_range(0.0, 1.0) var own_ruin_share: float = 0.5
## Days a dead village stands empty before others may move in.
@export_range(1, 200) var resettle_after_days: int = 12
## Chance per season after that.
@export_range(0.0, 1.0) var resettle_chance: float = 0.25

@export_group("Expeditions")
@export_range(1, 8) var party_max: int = 3
## Hours to search a ruin on your own land, before the walk.
@export_range(1, 48) var search_hours: int = 4
## Days a scouting party is away for each cell of distance from your land.
@export_range(1, 10) var scout_days_per_cell: int = 1
@export_range(1, 100) var tiles_per_hour: int = 10
## Food value each member takes for every day away (at least one day).
@export_range(0.0, 20.0) var food_per_head_day: float = 2.0
## Chance something goes wrong: this, plus the next for each day away.
@export_range(0.0, 1.0) var risk_base: float = 0.05
@export_range(0.0, 1.0) var risk_per_day: float = 0.05
@export_range(0.0, 1.0) var risk_max: float = 0.5
## Of what goes wrong, how often someone comes back ill (else they find nothing).
@export_range(0.0, 1.0) var hurt_share: float = 0.5
@export_range(1, 30) var hurt_days: int = 3
## A dead village holds this many times a ruin's finds.
@export_range(1, 10) var village_loot_times: int = 3
