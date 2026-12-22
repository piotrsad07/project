class_name StartSettings
extends Resource
## One way a new game can start: goods, settlers, season and what already stands.
## The default is data/start_settings.tres; the others are in data/starts/ and every one of
## them is listed in data/start_catalog.tres.

@export var id: StringName = &"settlers"
## Shown on the button in the New game menu.
@export var display_name: String = "Settlers"
## Shown under the buttons.
@export_multiline var description: String = ""
## The chronicle's first line ({names} = the settlers). Empty = the usual line.
@export var founding_text: String = ""

## The id of the season the game begins in (data/seasons). Empty = the first one (spring).
@export var start_season: StringName = &""

## What the player has when the game starts: resource -> amount.
@export var starting_amounts: Dictionary[ResourceDef, int] = {}

## The pile of goods the game starts with (placed near the middle of the map, free of charge).
## The starting amounts are put inside it. Piles count as resources, and workers carry
## its goods into the first warehouse you build.
@export var starting_pile: BuildingDef

## Workers the game starts with. They have no home and stand at the starting pile, so the
## first buildings (a house, a storehouse) can be built at all.
@export var starting_workers: int = 4
## The unit type of the starting workers.
@export var starting_worker_unit: UnitDef

@export_group("Already there")
## The house type used for the two numbers below.
@export var house: BuildingDef
## Finished houses near the pile. Homeless settlers move in.
@export var standing_houses: int = 0
## Broken houses: building sites with part of their materials already there.
@export var broken_houses: int = 0
## The share of a broken house's materials that is already there (0.5 = half price to repair).
@export_range(0.0, 1.0) var broken_share: float = 0.5
## Ruins near the start that can be searched for goods.
@export var ruins: int = 0
