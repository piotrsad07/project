class_name ToggleCharterCommand
extends Command
## "Switch this charter rule on or off."

var rule_id: StringName


func _init(id: StringName) -> void:
	rule_id = id


func is_valid(state: GameState) -> bool:
	return state.rules.life != null and state.ranks.has_reached(state.rules.life.charter_rank) \
			and state.rules.life.charter.any(
			func(rule: CharterRuleDef) -> bool: return rule.id == rule_id)


func apply(state: GameState) -> void:
	if state.life.charter.has(rule_id):
		state.life.charter.erase(rule_id)
	else:
		state.life.charter.append(rule_id)
