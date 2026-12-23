class_name SkillDef
extends Resource
## One skill a worker gets better at by doing something, e.g. woodcutting. Job skills belong to a
## profession and grow with its timed work; general skills (strength, agility, endurance) grow
## with how the worker moves and works. Every second of training adds experience; the highest
## level comes from the worker's passion for the skill (see PassionDef). What a level gives is
## data: `bonuses` (curves) and `perks` (one-offs at set levels).

enum Category { JOB, GENERAL, COMBAT }
## What trains it. PROFESSION_WORK: the work of `profession`. ANY_WORK: every timed work.
## WALKING: walking. CARRYING: walking with a load.
## RIDING: moving on a horse.
enum Training { PROFESSION_WORK, ANY_WORK, WALKING, CARRYING, RIDING }

## Short unique name used in code and saves, e.g. "woodcutting".
@export var id: StringName = &""
## Name shown to the player.
@export var display_name: String = ""
@export var category: Category = Category.JOB
@export var training: Training = Training.PROFESSION_WORK
## The profession whose work trains this skill (job skills only).
@export var profession: ProfessionDef
## More professions whose work trains the same skill (Mining: the digger as well as the stonecutter).
@export var also_trained_by: Array[ProfessionDef] = []
## Seconds of training needed for each level (before passion and trait multipliers).
@export_range(0.1, 3600.0) var xp_per_level: float = 20.0
## Experience lost per game hour while the skill is not trained (0 = never fades).
@export_range(0.0, 100.0) var fade_per_hour: float = 0.5
## What each level improves.
@export var bonuses: Array[SkillBonus] = []
## One-off rewards at set levels.
@export var perks: Array[SkillPerk] = []


## True if the work of this profession trains this skill.
func is_trained_by(trainee: ProfessionDef) -> bool:
	return trainee != null and (trainee == profession or trainee in also_trained_by)


## The level reached with this much experience, at most `cap`.
func level_for(xp: float, cap: int) -> int:
	return clampi(floori(xp / xp_per_level), 0, cap)


## True if any curve bonus or perk of this skill changes the stat.
func affects(stat: StringName) -> bool:
	for bonus in bonuses:
		if bonus.stat == stat:
			return true
	for perk in perks:
		if perk.stat == stat:
			return true
	return false


## The summed curve bonus for one stat at this level.
func bonus_for(stat: StringName, level: int) -> float:
	var total := 0.0
	for bonus in bonuses:
		if bonus.stat == stat:
			total += bonus.at_level(level)
	for perk in perks:
		if perk.stat == stat and level >= perk.level:
			total += perk.amount
	return total
