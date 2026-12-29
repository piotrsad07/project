class_name HappinessDef
extends Resource
## Numbers for settler happiness (data/happiness.tres). A score starts at `base_score`, every
## reason adds or takes points, and the result (0 to 100) sets how fast the settler works.

@export_range(0, 100) var base_score: int = 50

@export_group("Work speed")
## Work speed at happiness 0, 50 and 100. In between it changes smoothly.
@export_range(0.1, 2.0) var work_multiplier_at_0: float = 0.85
@export_range(0.1, 2.0) var work_multiplier_at_50: float = 1.0
@export_range(0.1, 2.0) var work_multiplier_at_100: float = 1.15
## Below this a settler counts as unhappy.
@export_range(0, 100) var unhappy_below: int = 35
## From this a settler counts as happy.
@export_range(0, 100) var happy_from: int = 70

@export_group("Home and health")
@export var home_points: int = 10
@export var homeless_points: int = -20
@export var hungry_points: int = -20
@export var cold_points: int = -15
@export var ill_points: int = -10
## Wearing warm clothes. Having none costs nothing.
@export var clothes_points: int = 10

## A candle burning at home. Going without costs nothing.
@export var candle_points: int = 5

@export_group("Meals")
## How many of the last meals are remembered.
@export_range(1, 10) var meals_remembered: int = 4
## Only one kind of food in the last meals (counted from the second meal on).
@export var one_food_points: int = -5
@export var two_foods_points: int = 5
@export var three_foods_points: int = 15

@export_group("Company")
@export var friend_points: int = 5
@export var rival_points: int = -5
## For good, once a settler's ambition has come true.
@export var ambition_points: int = 5

@export_group("Village")
## Each point of beauty (gardens, statues) adds one, up to this.
@export var beauty_cap: int = 10
@export var bard_points: int = 5
@export var wish_points: int = 10
@export var feast_points: int = 10
## How long a granted wish or a feast is remembered, in game hours.
@export var moment_hours: float = 72.0


func work_multiplier(score: int) -> float:
	if score <= 50:
		return lerpf(work_multiplier_at_0, work_multiplier_at_50, score / 50.0)
	return lerpf(work_multiplier_at_50, work_multiplier_at_100, (score - 50) / 50.0)

## A settler whose workplace keeps long or short hours.
@export var long_hours_points: int = -5
@export var short_hours_points: int = 5
