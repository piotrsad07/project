class_name UnitDef
extends Resource
## Describes one kind of unit (worker, soldier...). Data only for now: no rule uses it yet.

## Short unique name used in code and saves, e.g. "worker".
@export var id: StringName = &""
## Name shown to the player.
@export var display_name: String = ""
## How many tiles the unit occupies.
@export var footprint: Vector2i = Vector2i(1, 1)
## Colour of the placeholder shape.
@export var color: Color = Color(0.9, 0.8, 0.2)

@export_group("Cost")
## What it costs to train, e.g. food -> 20.
@export var cost: Dictionary[ResourceDef, int] = {}
## Seconds to train.
@export var train_time_seconds: float = 0.0

@export_group("Movement")
## Tiles per second.
@export var move_speed: float = 2.0
## Radius of the unit's soft body, in tiles. Two units closer than twice this are gently
## pushed apart on screen (only the model moves; tiles and routes stay the same).
@export_range(0.0, 0.5) var body_radius: float = 0.3

@export_group("Work")
## How much of one resource this unit can carry at a time.
@export var carry_capacity: int = 10
## The profession of a unit with no workplace (hauler/builder: carries goods and builds).
@export var default_profession: ProfessionDef
## Names given to new male units of this kind, at random (empty = "Worker 1", "Worker 2"...).
## Also used for women when `female_name_list` is empty.
@export var name_list: NameListDef
## Names given to new female units of this kind (empty = they use `name_list`).
@export var female_name_list: NameListDef
## Family names given to new units of this kind (empty = no surnames).
@export var surname_list: NameListDef
## The skills units of this kind can learn by working (empty = no skills, work speed stays 1.0).
@export var skills: SkillCatalog

@export_group("Profile")
## From this age on a unit is an adult: it works and takes an adult bed. Younger = child.
@export_range(1, 100) var adult_age: int = 16
## Youngest age a new unit of this kind can have, in years.
@export_range(1, 100) var min_age: int = 19
## Oldest age a new unit of this kind can have, in years.
@export_range(1, 100) var max_age: int = 24
## Chance that a new unit is a woman (0 = never, 1 = always).
@export_range(0.0, 1.0) var female_chance: float = 0.5
## The traits new units can get (empty = no traits).
@export var traits: TraitCatalog
## Fewest traits a new unit gets.
@export_range(0, 5) var min_traits: int = 1
## Most traits a new unit gets.
@export_range(0, 5) var max_traits: int = 2

@export_group("Turning")
## How quickly the model turns toward where it walks, in 1/seconds. 8 closes most of a
## quarter turn in about a third of a second. Higher = snappier.
@export var turn_speed: float = 8.0
## How far before a corner (in tiles) the unit starts curving round it. 0 = no rounding.
@export_range(0.0, 1.0) var corner_radius: float = 0.35
## The passions new units can get (null = none).
@export var passions: PassionCatalog
