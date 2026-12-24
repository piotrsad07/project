class_name JourneyDef
extends Resource
## Young settlers who seek their fortune and return (see JourneySystem).

## Chance each day, for each young single settler, to ask to leave.
@export_range(0.0, 1.0) var chance_per_day: float = 0.01
@export_range(1, 100) var min_age: int = 16
@export_range(1, 100) var max_age: int = 22
## The village needs this many settlers before anyone asks to leave.
@export_range(1, 200) var min_settlers: int = 8
## Years away.
@export_range(1, 20) var min_years: int = 2
@export_range(1, 20) var max_years: int = 4
@export_range(1, 100) var days_per_year: int = 12
## Game days the question waits; with no answer they stay.
@export_range(1, 10) var ask_days: int = 2
## Happiness lost (for a few days) when asked to stay.
@export_range(-50, 0) var stay_penalty: int = -5
## What they may bring home: skill levels, silver, or a partner (needs a house with two free beds).
@export_range(0, 100) var skill_levels: int = 20
@export_range(0, 500) var silver: int = 20
@export var left_text: String = "{name} left to seek their fortune."
@export var skill_text: String = "{name} came home, better at {skill}."
@export var silver_text: String = "{name} came home with {silver} silver."
@export var partner_text: String = "{name} came home with {partner}."
@export var stay_reason: String = "Wanted to see the world"
