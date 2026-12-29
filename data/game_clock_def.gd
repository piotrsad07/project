class_name GameClockDef
extends Resource
## How game time works: how long a game hour lasts, how many hours a day has, where the clock
## starts and which speeds the player can pick. Used by GameClock (see Main).

## Real seconds one game hour lasts at 1x speed (10 means a 24-hour day lasts 4 minutes).
@export_range(0.1, 600.0) var seconds_per_game_hour: float = 10.0
## Hours in one day.
@export_range(1, 48) var hours_per_day: int = 24
## The hour of day 1 the game starts at (6 = 06:00).
@export_range(0, 47) var start_hour: int = 6
## The speeds the player can choose (1 = normal, 5 = five times faster, 0.5 = half).
@export var speed_steps: Array[float] = [0.5, 1.0, 2.0, 3.0, 4.0, 5.0]
## How fast the "+1h" button plays its hour while paused.
@export_range(1.0, 20.0) var forward_speed: float = 5.0
## The longest slice of game time the simulation is run in at once, in seconds. Bigger game
## time is split into slices this long, so every speed gives the same result.
@export_range(0.005, 0.5) var max_step_seconds: float = 0.05
## The hour the sun rises and sets on the clock's sundial (only a display, no game rule).
@export_range(0.0, 24.0) var sunrise_hour: float = 6.0
@export_range(0.0, 24.0) var sunset_hour: float = 20.0
## With "Faster nights" on, the chosen speed is multiplied by this while everyone sleeps.
@export_range(1, 10) var night_speed_multiplier: int = 3
## What the player can tick to pause the game: a message log kind -> the words on the tick box.
@export var pause_events: Dictionary[StringName, String] = {
	&"stranger": "A stranger waits at the gate",
	&"fire": "A fire starts",
	&"illness": "Someone falls ill",
	&"death": "Someone dies",
	&"birth": "A child is born",
	&"food_low": "Food runs low",
	&"merchant": "A merchant comes",
	&"built": "A building is finished",
	&"research": "A research is done",
	&"rank": "The village gets a new rank",
}
## The seasons in order (spring, summer...). Empty = no seasons (growth always x1).
@export var season_catalog: SeasonCatalog
