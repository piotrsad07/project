class_name DishDef
extends Resource
## Something a baker invents (data/dishes/*.tres): once a baker assigned to the bakery reaches
## `invent_level` in `skill`, the bakery bakes this instead of its plain loaf whenever the
## ingredient has been brought in. Listed in BuildingDef.dishes.

@export var dish: ResourceDef
## Used up per batch, on top of the building's own inputs.
@export var ingredient: ResourceDef
@export_range(1, 20) var ingredient_amount: int = 1
@export var skill: SkillDef
@export_range(1, 150) var invent_level: int = 5
