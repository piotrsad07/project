class_name FirstStepDef
extends Resource
## One line of the First steps scroll. It is done when one of `building_ids` stands finished,
## and, with `needs_worker`, somebody works there.

@export var text: String = ""
## A short line under it saying how.
@export_multiline var hint: String = ""
@export var building_ids: Array[StringName] = []
@export var needs_worker: bool = false
