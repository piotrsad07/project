class_name RenownDef
extends Resource
## One thing a village can become known for: enough of these goods made, all added up.

@export var id: StringName = &""
## Finishes "Known for ...".
@export var title: String = ""
## Resource ids whose production counts.
@export var goods: Array[StringName] = []
@export_range(1, 100000) var needed: int = 100
