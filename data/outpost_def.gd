class_name OutpostDef
extends Resource
## One kind of outpost: what it digs and what setting it up costs. data/outposts/*.tres.

@export var id: StringName
@export var display_name: String = ""
## What comes home (none = silver coins).
@export var good: ResourceDef
@export_range(0.1, 50.0) var per_worker_day: float = 2.0
@export var cost: Dictionary[ResourceDef, int] = {}


func yield_name() -> String:
	return good.display_name.to_lower() if good != null else "silver"
