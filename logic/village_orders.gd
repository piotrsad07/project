class_name VillageOrders
extends RefCounted
## Standing orders for the whole village: the helping priorities everyone gets and which
## strangers are welcomed without asking. Changed by commands, saved with the village.

## Which waiting strangers are let in automatically.
enum Welcome { OFF, ANYONE, PASSION, BURNING }

## Names used in saves and in the UI, in Welcome order.
const WELCOME_KEYS: Array[String] = ["off", "anyone", "passion", "burning"]
const WELCOME_NAMES: Array[String] = ["Off", "Anyone", "Has a passion", "Has a burning passion"]
const BURNING_ID := &"burning"

## WorkPriorities.Kind -> level. Only the kinds the player has set for everyone.
var priorities: Dictionary[int, int] = {}
var welcome: Welcome = Welcome.OFF


## The level shown for everyone: what the player set, else what a new settler starts with.
func level_of(kind: WorkPriorities.Kind) -> int:
	return priorities.get(kind, WorkPriorities.new().level_of(kind))


## Gives a settler the priorities set for everyone.
func apply_to(worker: Worker) -> void:
	for kind: int in priorities:
		worker.set_priority(kind as WorkPriorities.Kind, priorities[kind])


## True if this stranger is promising enough to be let in without asking. The one place
## that decides it: a new rule goes here.
func is_promising(person: Worker) -> bool:
	if person.hero != &"":
		return false   # the player answers a hero themself
	match welcome:
		Welcome.ANYONE:
			return true
		Welcome.PASSION:
			return not _passions(person).is_empty()
		Welcome.BURNING:
			return _passions(person).any(func(passion: PassionDef) -> bool: return passion.id == BURNING_ID)
	return false


func to_dictionary() -> Dictionary:
	var levels := {}
	for kind: int in priorities:
		levels[WorkPriorities.KEYS[kind]] = priorities[kind]
	return {"priorities": levels, "welcome": WELCOME_KEYS[welcome]}


## Older saves have none: nothing set for everyone and the welcome off.
func read(data: Dictionary) -> void:
	var levels: Dictionary = data.get("priorities", {})
	for kind: int in WorkPriorities.Kind.values():
		if levels.has(WorkPriorities.KEYS[kind]):
			priorities[kind] = clampi(int(levels[WorkPriorities.KEYS[kind]]), WorkPriorities.OFF, WorkPriorities.DEF.levels)
	welcome = maxi(WELCOME_KEYS.find(str(data.get("welcome", ""))), 0) as Welcome


func _passions(person: Worker) -> Array[PassionDef]:
	var result: Array[PassionDef] = []
	if person.type.skills == null:
		return result
	for skill in person.type.skills.skills:
		var passion := person.skills.special_passion(skill)
		if passion != null:
			result.append(passion)
	return result
