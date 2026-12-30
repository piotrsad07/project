class_name MarketDef
extends Resource
## The numbers of market day. The game uses the one in GameRulesDef.market (none = no market).

## The village rank from which merchants come ("" = from the start). See data/ranks.
@export var opens_at_rank: StringName = &"village"
## A merchant comes on every day that divides by this (3 = days 3, 6, 9...).
@export_range(1, 60) var every_days: int = 3
## The merchant arrives at this hour and leaves at `leave_hour`.
@export_range(0, 23) var arrive_hour: int = 6
@export_range(1, 24) var leave_hour: int = 20
## The merchant pays this share of a good's silver value...
@export_range(0.0, 1.0) var sell_share: float = 0.75
## ...and charges this share of it.
@export_range(1.0, 5.0) var buy_share: float = 1.25
## Before the village has a name the merchant pays and charges these shares instead...
@export_range(0.0, 1.0) var stranger_sell_share: float = 0.6
@export_range(1.0, 5.0) var stranger_buy_share: float = 1.4
## ...until it has traded on this many market days, or is known for something it makes.
@export_range(0, 100) var known_after_trades: int = 3
## Chance that haggling works; a try moves the price by between these two shares.
@export_range(0.0, 1.0) var haggle_chance: float = 0.5
@export_range(0.0, 0.5) var haggle_step_min: float = 0.05
@export_range(0.0, 0.5) var haggle_step_max: float = 0.1
## The merchant stops after this many failures in a day; prices can't get better than this.
@export_range(1, 20) var haggle_fails: int = 2
@export_range(0.0, 0.5) var haggle_best: float = 0.25
## The silver the merchant brings on each visit.
@export_range(0, 10000) var visitor_silver: int = 60
## The goods the merchant brings to sell on each visit.
@export var visitor_goods: Dictionary[ResourceDef, int] = {}
## Food is never sold below this many days of meals for the whole village.
@export_range(0.0, 30.0) var food_reserve_days: float = 3.0
## How much one press of − or + changes a "keep at least" amount.
@export_range(1, 100) var keep_step: int = 10
