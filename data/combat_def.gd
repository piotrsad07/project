class_name CombatDef
extends Resource
## Fights, health, injuries and bleeding (data/combat.tres). Weapon numbers are on the weapon's
## ResourceDef, enemy numbers in data/enemies/.

@export var max_health: int = 100
## Below this a settler is injured: slower at work and on foot.
@export var injured_below: int = 60
@export_range(0.1, 1.0) var injured_work_multiplier: float = 0.75
@export_range(0.1, 1.0) var injured_walk_multiplier: float = 0.8
## A village down to this many adults has them knocked out, never killed.
@export var spared_adults: int = 3
## A rider's first hit does this many times the damage.
@export_range(1.0, 5.0) var charge_multiplier: float = 2.0
## Camp guards fight whoever is this near their camp.
@export_range(2, 60) var camp_reach_tiles: int = 14
@export_multiline var death_text: String = "{name} fell in battle, aged {age}, on day {day}."
## Healed per game day, and the extra a healer's care (one remedy) adds.
@export var heal_per_day: int = 10
@export var healer_heal_per_day: int = 20

@export_group("Bleeding")
@export_range(0.0, 1.0) var bleed_chance: float = 0.3
@export var bleed_per_hour: int = 3
## Game hours until a wound closes by itself (0 = only a healer can stop it).
@export var bleed_stops_after_hours: int = 0

@export_group("Fighting")
## An enemy this close (in tiles) makes a grown settler drop their work and fight.
@export var notice_tiles: int = 3
@export var fist_damage_min: int = 2
@export var fist_damage_max: int = 5
@export var fist_seconds: float = 1.5
@export_range(0.0, 1.0) var melee_hit_chance: float = 0.65
@export_range(0.0, 1.0) var ranged_hit_chance: float = 0.5
## A simulated fight that runs this long (game seconds) ends with the enemies leaving.
@export var max_fight_seconds: float = 600.0
## Sent farther than this from every store, a settler packs a meal.
@export_range(1, 200) var ration_tiles: int = 25
## Game hours a knocked-out settler lies before getting up alone.
@export_range(1, 72) var lie_hours: int = 12

@export_group("Morale and the banner")
## A settler's nerve at the start of a fight. At 0 they run home.
@export var morale_start: int = 60
## Lost for each comrade who falls.
@export var morale_ally_lost: int = 20
## Added to everyone while the banner stands.
@export var banner_morale: int = 30
## Lost by everyone when the banner bearer falls, on top of losing the banner's lift.
@export var banner_fall: int = 30
## Practice fights behind a battle forecast. A big fight stops early, once it has run the
## minimum and used up the time.
@export var forecast_runs: int = 50
@export var forecast_min_runs: int = 10
@export var forecast_budget_ms: int = 2500

@export_group("Night and cover")
## Taken off every shot's chance to hit after dark, on top of the weather's arrow_penalty.
@export_range(0.0, 0.5) var night_arrow_penalty: float = 0.15
## Taken off a shot at a settler standing beside a palisade or gate, or beside a tree.
@export_range(0.0, 0.5) var wall_cover: float = 0.2
@export_range(0.0, 0.5) var tree_cover: float = 0.15

@export_group("Friends and drill")
## A settler with a friend fighting this close hits this much more often.
@export_range(1, 10) var friend_tiles: int = 2
@export_range(0.0, 0.5) var friend_hit_bonus: float = 0.1
## Nerve lost when a friend falls, on top of morale_ally_lost.
@export var friend_lost_morale: int = 15
## Practice every armed settler gets on a day of rest, in each fighting skill.
@export var drill_xp: float = 20.0

@export_group("Raids")
## Raiders on a raid only turn on settlers this close; the rest of the time they go for the goods.
@export var raid_notice_tiles: int = 4
## Seconds a raider spends loading at the storehouse door.
@export var loot_seconds: float = 4.0
## Taken off a wall or gate by one raider's blow.
@export var wall_damage: int = 10
## With this share of them beaten, the rest of a raid flees.
@export_range(0.1, 1.0) var raid_flee_losses: float = 0.5
## A simulated raid stops here (the walk in from the map edge is long).
@export var max_raid_seconds: float = 1200.0

## How fast a guard on duty learns fighting (1 = as fast as a job).
@export_range(0.0, 2.0) var guard_training_rate: float = 0.5

@export_group("Per skill level")
@export var melee_hit_per_level: float = 0.002
@export var melee_damage_per_level: float = 0.003
@export var ranged_hit_per_level: float = 0.003
@export var hunting_hit_per_level: float = 0.001
## Taken off the chance of being hit hand to hand.
@export var defence_per_level: float = 0.002
@export var strength_damage_per_level: float = 0.003
## Faster attacks.
@export var agility_speed_per_level: float = 0.002
## Seconds of skill training for one swing or shot (and, for Defence, one attack taken).
@export var xp_per_swing: float = 2.0
## Leadership training for every fight survived.
@export var xp_per_fight: float = 20.0

@export_group("After a fight")
## Chance that a settler who was badly hurt keeps a lasting injury.
@export_range(0.0, 1.0) var scar_chance: float = 0.5
@export var injuries: Array[InjuryDef] = []

@export_group("Orders")
## The first one is the usual one.
@export var formations: Array[FormationDef] = []

@export_group("Test raiders")
## Who the apostrophe key puts on the map (debug builds).
@export var test_raiders: Array[EnemyDef] = []
## Debug raider key: this many unarmed grown settlers are handed the test weapon.
@export var test_armed: int = 4
@export var test_weapon: ResourceDef


func formation(id: StringName) -> FormationDef:
	for entry in formations:
		if entry.id == id:
			return entry
	return formations[0]


func injury(id: StringName) -> InjuryDef:
	for entry in injuries:
		if entry.id == id:
			return entry
	return null

## A settler fighting the foe they swore revenge on: added chance to hit, and damage multiplier.
@export var oath_hit: float = 0.1
@export var oath_damage: float = 1.2
