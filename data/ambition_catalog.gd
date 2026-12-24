class_name AmbitionCatalog
extends Resource
## The ambitions settlers can have (data/ambitions.tres).

@export var ambitions: Array[AmbitionDef] = []
## The passion a mastered craft steps up, and what it becomes.
@export var passion_before: StringName = &"interested"
@export var passion_after: StringName = &"burning"


func find(ambition_id: StringName) -> AmbitionDef:
	for item in ambitions:
		if item.id == ambition_id:
			return item
	return null
