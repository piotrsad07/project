class_name FireDef
extends Resource
## Fire (data/fire.tres). Which buildings burn or have an open flame is BuildingDef.burns and
## has_open_fire, wells are BuildingDef.gives_water, seasons and weather raise or lower the risk
## (SeasonDef / WeatherDef.fire_multiplier). Times are game seconds (10 = one game hour).

@export_group("How often")
## Chance per game day that one open flame starts a fire (before season and weather).
@export_range(0.0, 1.0, 0.001) var daily_chance_per_flame: float = 0.025
## No fires at all in the first days of a game.
@export_range(0, 100) var grace_days: int = 6
## Days that must pass between two fires breaking out.
@export_range(0, 100) var min_days_between: int = 4

@export_group("Burning")
## Size of a new fire (1 = the whole building is ablaze).
@export_range(0.01, 1.0) var start_flames: float = 0.2
## How much the flames grow each second.
@export_range(0.0, 1.0, 0.001) var growth_per_second: float = 0.02
## Seconds a fully ablaze building lasts before it is destroyed.
@export_range(1.0, 600.0) var seconds_to_destroy: float = 40.0

@export_group("Spreading")
## A fire this big can jump to buildings nearby.
@export_range(0.0, 1.0) var spread_flames: float = 0.6
## Most empty tiles a fire can jump (1 = leaving 2 empty tiles is safe).
@export_range(0, 5) var spread_gap: int = 1
## Chance per second to set each building in reach alight.
@export_range(0.0, 1.0, 0.001) var spread_chance_per_second: float = 0.03

@export_group("Fighting")
## Most settlers carrying water to one burning building.
@export_range(1, 30) var max_fighters: int = 8
## How much one bucket takes off the flames.
@export_range(0.01, 1.0) var bucket_power: float = 0.06
## Seconds to fill a bucket.
@export_range(0.0, 10.0) var fill_seconds: float = 1.0
## Seconds to throw it on the fire.
@export_range(0.0, 10.0) var throw_seconds: float = 0.5
## How far (tiles) from a fire settlers look for a lake to draw water from. Wells count at any distance.
@export_range(1, 60) var lake_reach: int = 25

@export_group("Aftermath")
## Share of a warehouse's goods saved from the ashes.
@export_range(0.0, 1.0) var salvage_ratio: float = 0.5
## The "Village needs" note warns when a building that burns is farther than this from water.
@export_range(1, 60) var water_warning_distance: int = 12
## Work seconds a mender needs to repair a wholly damaged building.
@export_range(1.0, 600.0) var repair_seconds: float = 60.0
