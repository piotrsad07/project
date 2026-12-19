class_name HungerDef
extends Resource
## Hunger settings, edited in the Inspector (data/hunger.tres).

## The value a full worker starts with.
@export var max_hunger: float = 100.0
## Hunger lost per GAME hour (does not drop while paused).
@export var loss_per_game_hour: float = 5.0
## Below this a worker goes to eat after its current small task.
@export var eat_below: float = 30.0
## How long one meal takes, in real seconds at 1x.
@export var eat_time_seconds: float = 3.0
## Work speed while hungry (hunger below eat_below).
@export var hungry_work_multiplier: float = 0.5
## Hunger restored per unit of food = ResourceDef.food_value * this.
@export var hunger_per_food_value: float = 25.0
## A worker eats at most this many units in one meal.
@export var max_units_per_meal: int = 4
