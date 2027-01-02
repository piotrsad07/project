class_name RecipeText
extends RefCounted
## What a building makes, as words for its build card. "" for a building with no timed recipe.


## "2 flour makes 1 bread".
static func short(type: BuildingDef) -> String:
	var recipe := type.production
	if recipe == null or type.output == null:
		return ""
	if not type.other_recipes.is_empty():
		return "Can make %d different things" % (type.other_recipes.size() + 1)
	var made: Dictionary[ResourceDef, int] = {type.output: recipe.amount}
	for good in recipe.extra_amounts:
		made[good] = recipe.extra_amounts[good]
	if recipe.inputs.is_empty():
		return "Makes %s" % StockpileService.describe(made)
	return "%s makes %s" % [StockpileService.describe(recipe.inputs), StockpileService.describe(made)]


## The short line plus how long it takes, for the card's details.
static func full(type: BuildingDef) -> String:
	var text := short(type)
	if text == "" or not type.other_recipes.is_empty():
		return text
	var seconds := "%s, every %d seconds" % [text, roundi(type.production.interval_seconds)]
	return seconds + " with one worker" if type.worker_slots > 0 else seconds
