class_name Stats
extends RefCounted
## The names of the numbers skills, perks and traits can change (see SkillBonus, SkillPerk,
## StatChange). Each stat is a multiplier: 1.0 + the sum of all bonuses, see Worker.stat().

## How fast timed work makes progress.
const WORK_SPEED := &"work_speed"
## How much a finished job gives (logs per tree).
const YIELD := &"yield"
## How much the worker can carry.
const CARRY_CAPACITY := &"carry_capacity"
## How fast the worker walks.
const MOVE_SPEED := &"move_speed"
## How fast the worker rides (on top of the horse).
const RIDE_SPEED := &"ride_speed"
## How fast hunger drains (below 1.0 = slower, i.e. better).
const HUNGER_DRAIN := &"hunger_drain"
## How fast the skill being trained gains experience.
const XP_RATE := &"xp_rate"
## Abilities, not multipliers (see Worker.has_ability): repairs fire damage when free.
const REPAIR := &"repair"
## Nerve in a fight (a settler's starting morale).
const NERVE := &"nerve"
## One more haul after work, before going home.
const EXTRA_TRIP := &"extra_trip"
