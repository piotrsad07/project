class_name KeyGroupDef
extends Resource
## One group of the Keys page: a heading and the actions the player may change under it.

@export var title: String = ""
## Input Map action -> the name the Keys page shows for it, in this order.
@export var actions: Dictionary[StringName, String] = {}
