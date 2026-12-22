class_name PassionIcon
extends TextureRect
## The flame beside a skill someone has a passion for (PassionDef.icon). Hovering over it says
## what the passion does.


func _init(passion: PassionDef) -> void:
	texture = passion.icon
	tooltip_text = describe(passion)
	stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	mouse_filter = Control.MOUSE_FILTER_PASS


## E.g. "learns 2x as fast, up to level 150".
static func effect(passion: PassionDef) -> String:
	return "learns %sx as fast, up to level %d" % [String.num(passion.xp_multiplier).trim_suffix(".0"), passion.level_cap]


## E.g. "Burning: learns 2x as fast, up to level 150".
static func describe(passion: PassionDef) -> String:
	return "%s: %s" % [passion.display_name, effect(passion)]
