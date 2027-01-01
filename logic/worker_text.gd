class_name WorkerText
extends RefCounted
## The words the screen shows about a settler.


## Shown instead of a newcomer's traits.
const TRAITS_UNKNOWN := "Not known yet"


## Text for the debug label above the worker.
static func state_text(worker: Worker) -> String:
	if worker.hunger_status != "" and (worker.task == null or worker.state == Worker.State.AT_WORKPLACE):
		return worker.hunger_status
	if worker.is_lying():
		return "Knocked out"
	return worker.task.label() if worker.task != null else "Idle"


## "2 days left", "Worn out" or "Not needed".
static func tool_text(worker: Worker) -> String:
	if not worker.uses_tool():
		return "Not needed"
	if worker.has_worn_tool():
		return "Worn out"
	var left := "%d %s left" % [worker.tool_left, "day" if worker.tool_left == 1 else "days"]
	var tier := QualityGoods.tier(worker.tool_quality)
	return "%s, %s" % [tier.display_name, left] if tier != null else left


## "Warm, 8 days left" or "Plain".
static func clothes_text(worker: Worker) -> String:
	if not worker.has_warm_clothes():
		return "Plain"
	return "Warm, %d %s left" % [worker.clothes_left, "day" if worker.clothes_left == 1 else "days"]


## What is wrong with them, e.g. "Ill, injured, bleeding", or "".
static func health_text(worker: Worker) -> String:
	var parts: PackedStringArray = []
	if worker.is_ill():
		parts.append("Gravely ill" if worker.is_gravely_ill() else "Ill")
	if worker.injury_work_multiplier < 1.0:
		parts.append("Injured")
	for scar in worker.scars:
		var injury := (load("res://data/combat.tres") as CombatDef).injury(scar)
		if injury != null:
			parts.append(injury.display_name.to_lower())
	if worker.is_bleeding():
		parts.append("Bleeding")
	return ", ".join(parts)


## The message shown when this worker reaches a new level, e.g. "Aldric is now Woodcutting 3".
static func level_up_message(worker: Worker, skill: SkillDef, reached: int) -> String:
	return "%s is now %s %d" % [worker.display_name, skill.display_name, reached]


## Current skill for the UI, e.g. "Woodcutting 2 (40%)" ("" with no skill).
static func skill_text(worker: Worker) -> String:
	var skill := worker.current_skill()
	if skill == null:
		return ""
	var level := worker.skills.level(skill)
	if level >= worker.skills.cap(skill):
		return "%s %d (max)" % [skill.display_name, level]
	return "%s %d (%d%%)" % [skill.display_name, level, int(worker.skills.level_progress(skill) * 100.0)]


## E.g. "Berries, 2 h ago", "Bread, just now" or "Nothing yet".
static func last_meal_text(worker: Worker) -> String:
	if worker.last_meal == null or worker.hours_since_meal < 0.0:
		return "Nothing yet"
	var hours := int(worker.hours_since_meal)
	if hours < 1:
		return "%s, just now" % worker.last_meal.display_name
	return "%s, %d h ago" % [worker.last_meal.display_name, hours]


## E.g. "Woodcutter, age 21", "Farmer, elder, age 41" or "Elder, age 45".
static func job_and_age_text(worker: Worker) -> String:
	if worker.is_elder() and worker.hero == &"":
		var job_name := "Elder" if worker.workplace == null else profession_name(worker) + ", elder"
		return "%s, age %d" % [job_name, worker.age]
	return "%s, age %d" % [profession_name(worker), worker.age]


## E.g. "Carrying 10 wood".
static func carrying_text(worker: Worker) -> String:
	return "Carrying %d %s" % [worker.carried_amount, worker.carried_resource.display_name.to_lower()]


## Profession name for the UI ("Hauler" if the unit has no default profession).
static func profession_name(worker: Worker) -> String:
	var hero := HeroesDef.find(worker.hero)
	if hero != null:
		return hero.title
	if worker.is_child():
		return "Child"
	var current := worker.profession()
	return current.display_name if current != null else "Hauler"
