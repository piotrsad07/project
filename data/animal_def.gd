class_name AnimalDef
extends Resource
## One kind of farm animal. A building with this in `herd` is its pen (data/animals/*.tres).

## Short unique name, e.g. "chicken".
@export var id: StringName = &""
## Name of many of them, shown to the player, e.g. "Chickens".
@export var display_name: String = ""

@export_group("Herd")
## Animals a finished pen comes with, and the most it holds.
@export_range(0, 20) var start_count: int = 2
@export_range(1, 20) var max_count: int = 6
## Chance per day that a fully fed herd of two or more has one young.
@export_range(0.0, 1.0) var breed_chance: float = 0.25

@export_group("Food")
## What they eat, and how much each animal needs a day.
@export var feed: ResourceDef
@export_range(0, 20) var feed_per_day: int = 1
## Days in a row without enough feed before one animal dies.
@export_range(1, 30) var starve_days: int = 3

@export_group("Product")
## What a looked-after, fed animal gives (empty = nothing, like a horse).
@export var product: ResourceDef
@export_range(0.0, 20.0) var product_per_day: float = 1.0
## Seconds of herder work a day for the full product (less work gives less).
@export_range(0.0, 600.0) var care_seconds: float = 60.0

## Manure each fed animal leaves a day (needs no herder work).
@export_range(0.0, 5.0) var manure_per_day: float = 0.0

## How much faster a rider walks (0 = cannot be ridden).
@export_range(0.0, 4.0) var mount_speed: float = 0.0

@export_group("Looks")
@export var color: Color = Color(0.9, 0.9, 0.85)
@export var size: Vector3 = Vector3(0.35, 0.3, 0.25)
