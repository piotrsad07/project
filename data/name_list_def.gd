class_name NameListDef
extends Resource
## A pool of names to give units, e.g. medieval first names for workers.
## Add or remove names in the Inspector. Each new unit gets a random unused one.

@export var names: PackedStringArray = PackedStringArray()
