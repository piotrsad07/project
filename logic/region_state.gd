class_name RegionState
extends RefCounted
## The shared record of the world around the village, saved with the game: places, traders,
## people who went elsewhere and news. Rules: RegionSystem. No nodes.

## Something the world map or a view shows changed.
signal changed

var places: Array[RegionPlace] = []
## {"name": String, "stops": [place ids], "stop": int, "wants": [good ids], "delayed_until": int}
var traders: Array[Dictionary] = []
## People who went elsewhere: {"name", "place": id, "kind": "turned_away"/"left", "day": int, "heard": bool}
var people: Array[Dictionary] = []
## {"day": int, "kind": String, "place": id, "text": String}
var news: Array[Dictionary] = []
## settler_id -> miserable days in a row, good days so far, and the village they came from.
var miserable: Dictionary[int, int] = {}
var good_days: Dictionary[int, int] = {}
var origin: Dictionary[int, int] = {}
## The day whose market trader passed by (0 = none).
var skipped_day: int = 0
## Good id -> the place that started making it too (see RegionSystem).
var built: Dictionary = {}
## The day the village's last settler was gone (0 = somebody lives here). See VillageFall.
var fallen: int = 0
## The world cell your village lives in (it moves when a new one is founded).
var home: Vector2i = WorldMap.START_CELL
## A neighbour's open request ({} = none): {"place": id, "good": id, "amount": int}.
var request: Dictionary = {}
## A partner on the way ({} = none): {"place": id, "settler": id, "day": arrival, "told": bool}.
var match_pending: Dictionary = {}
## The day a neighbour last sent help.
var aid_day: int = 0
## The last market day a deal pleased a neighbour.
var trade_day: int = 0
## The rival hamlet's claimed forest (radius 0 = none).
var claim_centre: Vector2i
var claim_radius: int = 0
## The war going on elsewhere ({} = peace): {"sides": [place ids], "start": day, "until": day,
## "judged": the lord has made up their mind}, and the day the last one ended. See WorldEvents.
var war: Dictionary = {}
var war_ended: int = 0
## The lord ("" = not named yet), since when, the day of the last law and the laws in force.
var lord: String = ""
var lord_since: int = 0
var law_day: int = 0
var toll: float = 0.0
var tax: int = 0
## Messengers on their way: {"day": arrival, "text": String}, oldest first.
var notices: Array[Dictionary] = []
## The chronicle of elsewhere: {"year": int, "lines": [String]}; `year` and the day it began.
var annals: Array[Dictionary] = []
var year: int = 0
var year_start: int = 0


func place(id: int) -> RegionPlace:
	for item in places:
		if item.id == id:
			return item
	return null


func living() -> Array[RegionPlace]:
	return places.filter(func(item: RegionPlace) -> bool: return item.alive())


## The village (not the hamlet) lying in this world cell, or null.
func place_in_cell(cell: Vector2i) -> RegionPlace:
	for item in places:
		if item.cell == cell and not item.hamlet:
			return item
	return null


## True if the rival hamlet holds this tile.
func claims(cell: Vector2i) -> bool:
	return claim_radius > 0 and Vector2(cell - claim_centre).length() <= claim_radius


func to_dictionary() -> Dictionary:
	return {
		"places": places.map(func(item: RegionPlace) -> Dictionary: return item.to_dictionary()),
		"traders": traders.duplicate(true), "people": people.duplicate(true), "news": news.duplicate(true),
		"miserable": _keyed(miserable), "good_days": _keyed(good_days), "origin": _keyed(origin),
		"skipped_day": skipped_day, "claim": [claim_centre.x, claim_centre.y, claim_radius],
		"war": war.duplicate(true), "war_ended": war_ended, "lord": lord, "lord_since": lord_since,
		"law_day": law_day, "toll": toll, "tax": tax, "notices": notices.duplicate(true),
		"annals": annals.duplicate(true), "year": year, "year_start": year_start,
		"built": built.duplicate(), "fallen": fallen, "home": [home.x, home.y], "request": request.duplicate(), "aid_day": aid_day, "trade_day": trade_day,
		"match_pending": match_pending.duplicate(),
	}


func read(data: Dictionary) -> void:
	places.clear()
	for entry: Variant in data.get("places", []):
		if entry is Dictionary:
			places.append(RegionPlace.from_dictionary(entry))
	traders.assign(data.get("traders", []))
	people.assign(data.get("people", []))
	news.assign(data.get("news", []))
	war = data.get("war", {}).duplicate(true)
	war_ended = int(data.get("war_ended", 0))
	lord = str(data.get("lord", ""))
	lord_since = int(data.get("lord_since", 0))
	law_day = int(data.get("law_day", 0))
	toll = float(data.get("toll", 0.0))
	tax = int(data.get("tax", 0))
	notices.assign(data.get("notices", []))
	annals.assign(data.get("annals", []))
	year = int(data.get("year", 0))
	year_start = int(data.get("year_start", 0))
	built.clear()
	for good: String in data.get("built", {}):
		built[good] = int(data["built"][good])
	fallen = int(data.get("fallen", 0))
	var cell: Array = data.get("home", [])
	home = Vector2i(int(cell[0]), int(cell[1])) if cell.size() == 2 else WorldMap.START_CELL
	request = data.get("request", {}).duplicate()
	match_pending = data.get("match_pending", {}).duplicate()
	aid_day = int(data.get("aid_day", 0))
	trade_day = int(data.get("trade_day", 0))
	_read_ints(data.get("miserable", {}), miserable)
	_read_ints(data.get("good_days", {}), good_days)
	_read_ints(data.get("origin", {}), origin)
	skipped_day = int(data.get("skipped_day", 0))
	var claim: Array = data.get("claim", [])
	claim_centre = Vector2i(int(claim[0]), int(claim[1])) if claim.size() == 3 else Vector2i.ZERO
	claim_radius = int(claim[2]) if claim.size() == 3 else 0
	changed.emit()


static func _keyed(numbers: Dictionary[int, int]) -> Dictionary:
	var result := {}
	for key in numbers:
		result[str(key)] = numbers[key]
	return result


static func _read_ints(data: Variant, into: Dictionary[int, int]) -> void:
	into.clear()
	if data is Dictionary:
		for key: Variant in data:
			into[int(str(key))] = int(data[key])
