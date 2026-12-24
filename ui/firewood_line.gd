class_name FirewoodLine
extends Label
## In winter, a line at the foot of the Village needs note: how long the firewood lasts.

var _warmth: WarmthSystem


func _init() -> void:
	name = "FirewoodLine"
	visible = false
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	theme_type_variation = &"ParchmentLabel"


## `needs` rechecks every so often; the line follows it.
func setup(warmth: WarmthSystem, needs: VillageNeeds) -> void:
	_warmth = warmth
	needs.rechecked.connect(refresh)
	refresh()


func refresh() -> void:
	var forecast := _warmth.forecast()
	visible = not forecast.is_empty()
	if not visible:
		return
	var short: bool = forecast["cold"] > 0 or forecast["covered"] < forecast["burns_left"]
	theme_type_variation = &"ParchmentLinkLabel" if short else &"ParchmentLabel"
	text = text_for(forecast)


static func text_for(forecast: Dictionary) -> String:
	if forecast["cold"] > 0:
		return "Firewood: some homes are cold now"
	var left: int = forecast["burns_left"]
	var covered: int = forecast["covered"]
	if left == 0:
		return "Firewood: enough for this winter"
	if covered >= left:
		return "Firewood: enough for the rest of winter"
	return "Firewood: %d more %s of the %d left" % [covered, "day" if covered == 1 else "days", left]
