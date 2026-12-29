class_name HudTags
extends Control
## The wooden tags hanging from the pole: settlers, buildings, homes, happiness, meals, coins.
## Shows numbers from a SettlementSummary and refreshes when it says `changed`.
## Hovering a tag shows a breakdown (the tag's tooltip_text).

## A tag was clicked.
signal tag_pressed(tag_id: StringName)

const SETTLERS_HINT := "Click to see the settler list"
const BUILDINGS_HINT := "Click to see the building list"
const TAG_IDS: Array[StringName] = [&"settlers", &"buildings", &"homes", &"happiness", &"meals", &"coins"]
const TAG_GAP := 2.0
const COMING_LATER := "Coming later"
const DASH := "—"

var _summary: SettlementSummary
var _tags: Dictionary[StringName, RopeTag] = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_tags()
	custom_minimum_size = Vector2(TAG_IDS.size() * (RopeTag.TAG_WIDTH + TAG_GAP) - TAG_GAP, RopeTag.STRING_HEIGHT + RopeTag.PLANK_HEIGHT)
	refresh()


func setup(summary: SettlementSummary) -> void:
	_summary = summary
	summary.changed.connect(refresh)
	if is_node_ready():
		refresh()


func refresh() -> void:
	if _summary == null or _tags.is_empty():
		return
	_show_settlers()
	_show_buildings()
	_show_homes()
	_show_happiness()
	_show_meals()
	_show_silver()


func tag_number(tag_id: StringName) -> String:
	return _tags[tag_id].number_text()


func tag_caption(tag_id: StringName) -> String:
	return _tags[tag_id].caption_text()


func tooltip_of(tag_id: StringName) -> String:
	return _tags[tag_id].tooltip_text


func _build_tags() -> void:
	var x := 0.0
	for tag_id in TAG_IDS:
		var tag := RopeTag.new()
		tag.name = String(tag_id).capitalize() + "Tag"
		tag.position = Vector2(x, 0.0)
		add_child(tag)
		# Worker states (working / idle) change without a summary signal, so refresh on hover:
		# the tooltip appears after a short delay and then shows the latest numbers.
		tag.mouse_entered.connect(refresh)
		tag.pressed.connect(tag_pressed.emit.bind(tag_id))
		_tags[tag_id] = tag
		x += RopeTag.TAG_WIDTH + TAG_GAP


func _show_settlers() -> void:
	var tag := _tags[&"settlers"]
	var kids := _summary.children()
	tag.set_texts(str(_summary.settlers()), "%d kids" % kids if kids > 0 else "settlers")
	tag.tooltip_text = "%d adults, %d children, %d homeless\n%d working, %d idle" % [_summary.adults(), kids, _summary.homeless(), _summary.working(), _summary.idle()] + "\n" + SETTLERS_HINT


func _show_buildings() -> void:
	var tag := _tags[&"buildings"]
	tag.set_texts(str(_summary.building_count()), "buildings")
	tag.tooltip_text = BUILDINGS_HINT


func _show_homes() -> void:
	var tag := _tags[&"homes"]
	var homeless := _summary.homeless()
	var number := "%d/%d" % [_summary.beds_used(), _summary.beds()]
	if homeless > 0:
		tag.set_texts(number, "%d homeless" % homeless, UiPalette.HOMELESS_TEXT)
	else:
		tag.set_texts(number, "homes")
	var text := _beds_text()
	if homeless > 0:
		text += "\nBuild a house to give every settler a bed"
	tag.tooltip_text = text


func _beds_text() -> String:
	var houses := _summary.house_count()
	var house_word := "house" if houses == 1 else "houses"
	var per_house := _summary.beds_per_house()
	if houses == 0:
		return "No houses yet"
	if per_house > 0:
		return "%d %s, %d %s each" % [houses, house_word, per_house, "bed" if per_house == 1 else "beds"]
	var beds := _summary.beds()
	return "%d %s in %d %s" % [beds, "bed" if beds == 1 else "beds", houses, house_word]


## The village average, with the most common reasons in the tooltip.
func _show_happiness() -> void:
	if not _summary.has_happiness():
		_show_dash(&"happiness", "happiness")
		return
	var tag := _tags[&"happiness"]
	var unhappy := _summary.unhappy()
	var number := str(_summary.average_happiness())
	if unhappy > 0:
		tag.set_texts(number, "%d unhappy" % unhappy, UiPalette.HOMELESS_TEXT)
	else:
		tag.set_texts(number, "happiness")
	var lines: PackedStringArray = ["Average happiness %s of 100" % number]
	for reason in _summary.happiness_reasons():
		lines.append("%s: %d" % [reason["text"], reason["count"]])
	tag.tooltip_text = "\n".join(lines)


func _show_dash(tag_id: StringName, caption: String) -> void:
	var tag := _tags[tag_id]
	tag.set_texts(DASH, caption)
	tag.tooltip_text = COMING_LATER


func _show_silver() -> void:
	var tag := _tags[&"coins"]
	tag.set_texts(str(_summary.silver()), "silver")
	tag.tooltip_text = "The village treasury. Sell spare goods on market day to earn silver."


func _show_meals() -> void:
	var tag := _tags[&"meals"]
	var days := _summary.food_days()
	tag.set_texts(str(int(floor(_summary.food_meals()))), "meals" if days < 0.0 else _days_caption(days))
	var lines: PackedStringArray = []
	for resource in _summary.food_types():
		lines.append("%s %d" % [resource.display_name, int(floor(_summary.meals_of(resource)))])
	lines.append("Settlers eat about %s meals a day" % _format_per_day(_summary.meals_eaten_per_day()))
	if days >= 0.0:
		lines.append("About %s of food, if only settlers eat and nothing new comes in" % _days_caption(days))
	tag.tooltip_text = "\n".join(lines)


func _days_caption(days: float) -> String:
	if days < 1.0:
		return "<1 day"
	return "1 day" if days < 2.0 else "%d days" % int(days)


func _format_per_day(value: float) -> String:
	if is_equal_approx(value, roundf(value)):
		return str(int(roundf(value)))
	return "%.1f" % value
