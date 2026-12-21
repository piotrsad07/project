class_name IllnessDef
extends Resource
## Illness and healing (data/illness.tres), used by IllnessSystem.

@export_group("Falling ill")
## Chance per day that a warm, fed settler with a home falls ill.
@export_range(0.0, 1.0) var daily_chance: float = 0.04
## The chance is multiplied by these while the settler is cold, hungry with no food, or homeless.
@export_range(1.0, 10.0) var cold_chance_multiplier: float = 2.5
@export_range(1.0, 10.0) var hungry_chance_multiplier: float = 2.0
@export_range(1.0, 10.0) var homeless_chance_multiplier: float = 1.5
## Nobody falls ill before this game day.
@export_range(1, 100) var first_day: int = 4
## At most this share of the village is ill at once (always at least one settler).
@export_range(0.0, 1.0) var max_ill_share: float = 0.5

@export_group("Getting better or worse")
## Days an illness lasts without care.
@export_range(1, 30) var ill_days: int = 4
## Days of illness one day of care takes away.
@export_range(1, 10) var days_healed_with_care: int = 2
## Days without care after which the illness is grave.
@export_range(1, 30) var grave_after_days: int = 2
## Chance per day that a gravely ill adult dies.
@export_range(0.0, 1.0) var grave_death_chance: float = 0.2
## Nobody dies of illness while the village has this many adults or fewer.
@export_range(0, 100) var min_adults: int = 3
## Work and walking speed while ill, and while gravely ill.
@export_range(0.1, 1.0) var ill_work_multiplier: float = 0.7
@export_range(0.1, 1.0) var ill_walk_multiplier: float = 0.85
@export_range(0.1, 1.0) var grave_work_multiplier: float = 0.4
@export_range(0.1, 1.0) var grave_walk_multiplier: float = 0.7

@export_group("Care")
## What the healer's care uses up.
@export var remedy: ResourceDef
@export_range(1, 20) var remedy_per_patient: int = 1
## How many settlers one healer can care for in a day.
@export_range(1, 50) var patients_per_healer: int = 4
## The profession whose assigned settlers give care.
@export var healer_profession: ProfessionDef

@export_group("Sentences")
## Words in {braces} are filled in by the game.
@export var fell_ill_text: String = "{name} fell ill."
@export var outbreak_text: String = "Sickness came to the village. {name} was the first to fall ill."
@export var death_text: String = "{name}, {age}, died of a fever on day {day}"
