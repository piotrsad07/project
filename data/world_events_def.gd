class_name WorldEventsDef
extends Resource
## Rumours, wars, the lord and the yearly chronicle of elsewhere (see WorldEvents).
## data/world_events.tres.

@export_group("Rumours")
## Chance that a rumour is wrong. Nothing tells the player which.
@export_range(0.0, 1.0) var wrong_chance: float = 0.25
## Chance that a trader, a passing traveller or a welcomed stranger has something to tell.
@export_range(0.0, 1.0) var trader_rumour_chance: float = 0.7
@export_range(0.0, 1.0) var traveller_rumour_chance: float = 0.25
@export_range(0.0, 1.0) var stranger_rumour_chance: float = 0.6
## Only news this fresh is still talked about, in days.
@export_range(1, 60) var rumour_days: int = 12
## Chance per day of a wedding between two neighbours.
@export_range(0.0, 1.0) var wedding_chance: float = 0.06

@export_group("War")
@export_range(1, 500) var war_from_day: int = 9
## Chance per day that two neighbours go to war.
@export_range(0.0, 1.0) var war_chance: float = 0.04
@export_range(1, 60) var war_min_days: int = 6
@export_range(1, 60) var war_max_days: int = 12
## Days of peace before the next war can start.
@export_range(0, 200) var peace_days: int = 9
## Chance per day that a third village is drawn in.
@export_range(0.0, 1.0) var spread_chance: float = 0.05
## A war this old counts as grown (so does one with a third village).
@export_range(1, 60) var grown_days: int = 9
## Chance that the lord steps in once a war has grown.
@export_range(0.0, 1.0) var step_in_chance: float = 0.6
## Goods that cost more during a war (resource ids), and by how much.
@export var war_goods: Array[StringName] = []
@export_range(1.0, 3.0) var war_price: float = 1.5
## All price changes on a good, multiplied together, stay between these.
@export_range(0.1, 1.0) var price_min: float = 0.5
@export_range(1.0, 5.0) var price_max: float = 2.0
## Strangers come this many times as often during a war (the extra ones are refugees).
@export_range(1.0, 5.0) var refugee_factor: float = 2.0

@export_group("The lord")
@export var lord_names: PackedStringArray
## How many days from the lord's keep the village can be (fixed by the map seed).
@export_range(1, 30) var keep_days_min: int = 2
@export_range(1, 30) var keep_days_max: int = 6
@export_range(1, 500) var lord_from_day: int = 15
## A lord rules at least this many days, then may be replaced any day.
@export_range(1, 500) var lord_min_days: int = 24
@export_range(0.0, 1.0) var new_lord_chance: float = 0.04
## Chance per day of a new law, at least law_gap_days after the last one.
@export_range(0.0, 1.0) var law_chance: float = 0.05
@export_range(1, 200) var law_gap_days: int = 9
## The road tolls and yearly silver taxes a law can set.
@export var tolls: PackedFloat32Array
@export var taxes: PackedInt32Array
## Food value per settler the wartime levy takes.
@export_range(0.0, 10.0) var levy_food: float = 1.5

@export_group("Chronicle of elsewhere")
@export_range(1, 20) var chronicle_lines: int = 5
## This many deaths in a year make your village worth a line.
@export_range(1, 20) var deaths_worth_a_line: int = 3
