class_name SkillGainsText
extends RefCounted
## What a skill level gives, and what the next step gives, in words (the settler's Skills tab).

## Levels between the steps shown (a perk in between is shown first).
const STEP := 25
const NAMES: Dictionary[StringName, String] = {
	Stats.WORK_SPEED: "work speed", Stats.YIELD: "yield", Stats.CARRY_CAPACITY: "carry",
	Stats.MOVE_SPEED: "walking speed", Stats.RIDE_SPEED: "riding speed",
	Stats.HUNGER_DRAIN: "hunger", Stats.XP_RATE: "learning",
}


## "Now: +32% work speed. Level 75: +60% work speed" ("" if the skill gives nothing).
static func describe(skill: SkillDef, level: int, cap: int) -> String:
	var parts: PackedStringArray = []
	var now := gains(skill, level)
	if not now.is_empty():
		parts.append("Now: " + now)
	var next := next_level(skill, level)
	if level < cap:
		next = mini(next, cap)
		var later := gains(skill, next)
		if not later.is_empty():
			parts.append("Level %d: %s" % [next, later])
	return ". ".join(parts)


static func next_level(skill: SkillDef, level: int) -> int:
	var next := (int(float(level) / STEP) + 1) * STEP
	for perk in skill.perks:
		if perk.level > level:
			next = mini(next, perk.level)
	return next


static func gains(skill: SkillDef, level: int) -> String:
	var parts: PackedStringArray = []
	for stat_id in NAMES:
		var percent := roundi(skill.bonus_for(stat_id, level) * 100.0)
		if percent != 0:
			parts.append("%+d%% %s" % [percent, NAMES[stat_id]])
	for perk in skill.perks:
		if level >= perk.level and not NAMES.has(perk.stat):
			parts.append(perk.description)
	return ", ".join(parts)
