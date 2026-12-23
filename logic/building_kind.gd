class_name BuildingKind
extends RefCounted
## Whether two building types are "the same kind": the same definition, or one is a later
## upgrade tier of the other (BuildingDef.upgrade_to).


static func same(a: BuildingDef, b: BuildingDef) -> bool:
	return _leads_to(a, b) or _leads_to(b, a)


static func _leads_to(from: BuildingDef, to: BuildingDef) -> bool:
	var step := from
	while step != null:
		if step == to:
			return true
		step = step.upgrade_to
	return false
