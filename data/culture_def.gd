class_name CultureDef
extends ResearchDef
## A research that changes how armour looks. Looks only: the numbers of a fight stay the same.

@export_group("Armour look")
## Colour of the vest and the head piece (fully clear = leave as it is).
@export var armour_color: Color = Color(0, 0, 0, 0)
## "cap" or "helm" ("" = leave as it is).
@export var head: StringName = &""
@export var shoulders: bool = false
@export var sash: bool = false


## What armour looks like with the cultures studied so far.
static func look(research: ResearchService) -> Dictionary:
	var result := {"color": Color(0.45, 0.38, 0.3), "head": &"", "shoulders": false, "sash": false}
	if research.catalog == null:
		return result
	for id in research.done:
		var culture := research.catalog.find(id) as CultureDef
		if culture == null:
			continue
		if culture.armour_color.a > 0.0:
			result["color"] = culture.armour_color
		if culture.head != &"":
			result["head"] = culture.head
		result["shoulders"] = result["shoulders"] or culture.shoulders
		result["sash"] = result["sash"] or culture.sash
	return result
