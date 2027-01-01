class_name SetGearCommand
extends Command
## Give a grown settler a weapon, shield or armour from the stores, or take it back (good = null).

var worker: Worker
var slot: StringName
var good: ResourceDef


func _init(who: Worker, where: StringName, what: ResourceDef) -> void:
	worker = who
	slot = where
	good = what


func is_valid(state: GameState) -> bool:
	return GearSystem.can_set(state, worker, slot, good)


func apply(state: GameState) -> void:
	GearSystem.set_gear(state, worker, slot, good)
