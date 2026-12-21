class_name RevealDepositsCommand
extends Command
## "Show the deep deposits of this material" (coal). Used by the Y debug key until the
## prospecting research exists; the research will send the same command.

var material_id: StringName


func _init(id: StringName) -> void:
	material_id = id


func is_valid(state: GameState) -> bool:
	return not state.underground.revealed_materials.has(material_id)


func apply(state: GameState) -> void:
	state.underground.reveal(material_id)
