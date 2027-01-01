class_name ResourceDef
extends Resource
## One kind of resource (wood, stone, food...). Make a new .tres file to add one,
## then add it to data/resource_catalog.tres so the game knows about it.

## Short unique name used in code and saves, e.g. "wood".
@export var id: StringName = &""
## Name shown to the player.
@export var display_name: String = ""
## Colour for UI.
@export var color: Color = Color.WHITE
## Hunger restored by one unit when eaten. 0 = not food (wood, stone).
@export_range(0.0, 100.0) var food_value: float = 0.0
## Where this food starts in the eating order: the lowest is eaten first. Only used for food.
## The player can reorder it in the Stores scroll.
@export var eat_order: int = 80
## False = eating it never counts as a varied meal (raw wheat: the mill needs it).
@export var adds_variety: bool = true
## Warmth one unit gives when a house burns it. 0 = not a fuel.
@export_range(0, 20) var heat_value: int = 0
## True = salt keeps it from rotting (see LifeDef.food_per_salt).
@export var can_be_salted: bool = false
## Small picture shown in the Resources panel and the pinned stack.
@export var icon: Texture2D
## True = crafters make it in the qualities of data/quality.tres.
@export var has_quality: bool = false
## True = pinned to the screen corner until the player changes it.
@export var pinned_by_default: bool = false
## Resources a recipe may use instead of this one, 1 for 1, after this one runs out (coal:
## charcoal). The building needs storage room for them too, or haulers can't bring them.
@export var substitutes: Array[ResourceDef] = []
@export_group("Gear")
## Where a settler carries it: "weapon", "shield" or "armour" ("" = not something they can be given).
@export var gear_slot: StringName = &""
## A weapon that needs both hands: no shield with it.
@export var two_handed: bool = false
## What this weapon shoots (bow: arrows). Empty = it needs no ammunition.
@export var ammo: ResourceDef
## How many of those a settler carries at most.
@export_range(0, 100) var quiver_size: int = 20
@export_group("Market")
## What one unit is worth in silver. 0 = can't be traded on market day.
@export_range(0.0, 100.0) var silver_value: float = 0.0
## Never sold below this many, until the player changes it in the Market scroll.
@export_range(0, 1000) var keep_default: int = 10
## How many units one press of − or + offers or asks for.
@export_range(1, 100) var trade_lot: int = 5
@export_group("Stores")
## How many units one press of − or + keeps back in the Stores scroll.
@export_range(1, 100) var reserve_step: int = 10

@export_group("In a fight")
@export var damage_min: int = 0
@export var damage_max: int = 0
## Seconds of game time between two attacks.
@export var attack_seconds: float = 1.5
## Tiles a melee weapon reaches (diagonals count as one).
@export var reach: int = 1
## Above 0 it shoots this many tiles far and uses ammunition.
@export var shot_range: int = 0
## Shields: chance to stop an attack.
@export_range(0.0, 1.0) var block_chance: float = 0.0
## Armour: share of every hit it takes away.
@export_range(0.0, 0.9) var damage_reduction: float = 0.0
@export_group("")

## Set by QualityGoods on a better version of a good: the plain good and the quality.
var base: ResourceDef
var tier: QualityTierDef
