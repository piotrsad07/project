class_name RegionDef
extends Resource
## The numbers of the world around the village (see RegionSystem). data/region.tres.

@export_group("Neighbours")
@export var village_names: PackedStringArray
@export var family_names: PackedStringArray
@export_range(0, 8) var village_count: int = 4
## How many world cells away a neighbour may be.
@export_range(1, 4) var min_distance: int = 2
@export_range(1, 4) var max_distance: int = 3
@export_range(1, 200) var people_min: int = 10
@export_range(1, 200) var people_max: int = 30
## The villages move on every this many days (a season).
@export_range(1, 24) var step_days: int = 3
## Goods villages want, sell and run short of (resource ids).
@export var goods: Array[StringName] = []
@export_range(0.0, 1.0) var shortage_chance: float = 0.25
## How many steps a shortage lasts.
@export_range(1, 12) var shortage_steps: int = 2
@export_range(1, 500) var news_kept: int = 100

## Traders pay and charge this much more for a good a village has run short of.
@export_range(1.0, 3.0) var shortage_price: float = 1.6
@export_group("Neighbours who get there first")
## Chance per season that a neighbour starts making one of `rival_goods` (good id -> building).
@export_range(0.0, 1.0) var rival_chance: float = 0.15
@export var rival_goods: Dictionary[StringName, String] = {&"flour": "mill", &"planks": "sawmill", &"cloth": "loom"}
## The renown (see LegacyDef) that keeps a good safe, where it isn't named like the good.
@export var rival_renown: Dictionary[StringName, String] = {&"flour": "bread"}
## Traders then pay only this share for that good.
@export_range(0.1, 1.0) var rival_price: float = 0.6
@export_group("Neighbours who ask and help")
## Chance per season that a neighbour writes asking for goods.
@export_range(0.0, 1.0) var help_chance: float = 0.35
@export_range(1, 200) var help_amount: int = 15
## Food a friendly neighbour sends a starving or burnt-out village, and planks after a fire.
@export_range(0, 200) var aid_bread: int = 20
@export_range(0, 200) var aid_planks: int = 20
## Days before help can come again.
@export_range(1, 60) var aid_wait_days: int = 6
@export_group("Opinion")
@export_range(-20, 0) var opinion_min: int = -6
@export_range(0, 20) var opinion_max: int = 3
## At or below this a village sends raiders, and at or below the lower one it is at war.
@export_range(-20, 0) var raid_opinion: int = -3
@export_range(-20, 0) var war_opinion: int = -5
## Sending what a village asked for.
@export_range(0, 10) var help_opinion: int = 1
## A deal with the market merchant counts for the village they go to next, once per market day.
@export_range(0, 10) var trade_opinion: int = 1
@export_range(0, 10000) var trade_min_silver: int = 30
## Every `step_days` the road stays closed to travellers (not during a plague).
@export_range(-10, 0) var closed_road_opinion: int = -1
## For part 3 (raiding a village's caravan).
@export_range(-10, 0) var caravan_raid_opinion: int = -2
## Driving its raiders off with nothing.
@export_range(0, 10) var beaten_raid_opinion: int = 1
## Where paying for peace leaves things, and what it costs in silver.
@export_range(-20, 0) var peace_opinion: int = -1

@export_group("Matches")
## Silver sent when asking a neighbour for a match.
@export var match_gift: int = 20
## Days until the partner arrives.
@export var match_days: int = 3
## The opinion a neighbour needs before they will send one (1 = friendly).
@export var match_opinion_needed: int = 1
## What the wedding adds to their opinion.
@export_range(0, 10) var match_opinion: int = 1
@export_range(0, 10000) var peace_price_hostile: int = 100
@export_range(0, 10000) var peace_price_war: int = 200
## Each village that likes you betters the merchant's prices by this share; disliking worsens them.
@export_range(0.0, 0.2) var price_per_village: float = 0.03

@export_group("Village raids")
## Chance per day that a hostile village sends raiders (sizes and gap as in data/raids.tres).
@export_range(0.0, 1.0) var hostile_raid_chance: float = 0.15
@export_range(0.0, 1.0) var war_raid_chance: float = 0.4
@export_range(1, 200) var war_raid_gap_days: int = 3
@export_range(1, 50) var war_raid_size_min: int = 5
@export_range(1, 50) var war_raid_size_max: int = 7

@export_group("Thieves")
@export_range(1, 500) var theft_from_day: int = 12
## Chance per night for a fairly rich village with nobody to guard it (0 = no thieves).
@export_range(0.0, 1.0) var theft_chance: float = 0.08
## Silver worth of goods and coin: below the first nobody bothers, the second counts as rich.
@export_range(0, 100000) var theft_min_wealth: int = 150
@export_range(1, 100000) var theft_rich_wealth: int = 600
## Each adult makes a theft this much less likely, down to this share; so does a watchtower.
@export_range(0.0, 1.0) var theft_guard_per_adult: float = 0.04
@export_range(0.0, 1.0) var theft_min_guard: float = 0.3
@export_range(0.0, 1.0) var theft_watchtower: float = 0.4
## Night theft is this much as likely while a guard watches or patrols.
@export_range(0.0, 1.0) var theft_guards: float = 0.5
## The share of a pile of goods (and of the silver) that goes.
@export_range(0.0, 1.0) var theft_share: float = 0.2
@export_group("Traders and travellers")
@export var trader_names: PackedStringArray
@export_range(1, 6) var trader_count: int = 3
## A trader stops for this much silver even if you have no spare goods they want.
@export_range(0, 1000) var trader_min_silver: int = 10
## Chance per day that somebody walks across the map.
@export_range(0.0, 1.0) var traveller_chance: float = 0.35

@export_group("Newcomers and leaving")
## Chance that a welcomed stranger came from a neighbour (and may one day go home).
@export_range(0.0, 1.0) var from_neighbour_chance: float = 0.35
## Below this happiness a day counts as miserable.
@export_range(0, 100) var leave_happiness: int = 35
## Miserable days in a row before a settler leaves.
@export_range(1, 60) var leave_days: int = 8
## Nobody leaves before this day.
@export_range(0, 200) var leave_from_day: int = 12
## Chance per day that someone whose dream is to leave goes, once it is ready.
@export_range(0.0, 1.0) var dream_leave_chance: float = 0.2

@export_group("Rival hamlet")
@export_range(1, 500) var hamlet_from_day: int = 13
## Chance per season, from that day, that the family arrives.
@export_range(0.0, 1.0) var hamlet_chance: float = 0.3
@export_range(2, 20) var claim_radius: int = 6
## The claim is at least this far from the middle of the start cell, in tiles.
@export_range(0, 200) var claim_keep_clear: int = 20

@export_group("Bandits")
## Chance per season that bandits rob a neighbour.
@export_range(0.0, 1.0) var raid_chance: float = 0.25
## Days a trader stays away from a robbed road.
@export_range(0, 60) var raid_delay_days: int = 6


func sends_raiders(opinion: int) -> bool:
	return opinion <= raid_opinion


func at_war(opinion: int) -> bool:
	return opinion <= war_opinion


func peace_price(opinion: int) -> int:
	return peace_price_war if at_war(opinion) else peace_price_hostile


func opinion_word(opinion: int) -> String:
	if at_war(opinion):
		return "At war with you"
	if sends_raiders(opinion):
		return "Hostile"
	if opinion < 0:
		return "Cold"
	if opinion == 0:
		return "No opinion yet"
	return "Friendly" if opinion == 1 else "Friends"
