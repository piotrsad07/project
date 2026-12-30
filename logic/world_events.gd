class_name WorldEvents
extends RefCounted
## Things that happen elsewhere and reach the village late, partly or wrong: rumours, weddings,
## wars, the lord's changes and laws (brought by a messenger) and a yearly chronicle.
## Numbers: WorldEventsDef. State: GameState.region. No nodes.

## The lord's messenger walks in with this announcement.
signal messenger_came(text: String)

## The news a rumour can be about.
const TALKED_OF: Array[String] = [
	"war", "peace", "wedding", "shortage", "raid", "died", "hamlet", "lord", "disaster"]

var def: WorldEventsDef = load("res://data/world_events.tres")
## The dice. Set rng.seed in tests.
var rng := RandomNumberGenerator.new()
var _state: GameState
var _system: WorkerSystem
var _region: RegionSystem


func _init(state: GameState, system: WorkerSystem, region: RegionSystem) -> void:
	_state = state
	_system = system
	_region = region
	rng.randomize()
	# Methods, not lambdas: a lambda using `self` would keep a closed game alive.
	region.traveller_passing.connect(_on_traveller)
	state.stranger_welcomed.connect(_on_stranger_welcomed)


func _on_traveller(person: String, _from: String, _to: String) -> void:
	_maybe_rumour(person, def.traveller_rumour_chance)


func _on_stranger_welcomed(worker: Worker) -> void:
	_maybe_rumour(worker.display_name, def.stranger_rumour_chance)


func on_new_day() -> void:
	_new_year()
	_trader_talk()
	_wedding()
	_war()
	_lord()
	_deliver()


## Days a messenger needs from the lord's keep.
func keep_days() -> int:
	var map_seed: int = _state.map_settings.map_seed if _state.map_settings != null else 0
	return def.keep_days_min + posmod(hash("keep:%d" % map_seed),
			maxi(def.keep_days_max - def.keep_days_min, 0) + 1)


## Somebody passes on what they heard: it goes to the messages. "" if there is nothing to tell.
func rumour(teller: String) -> String:
	if _state.nature.travellers_closed:
		return ""
	var fresh := _state.region.news.filter(func(entry: Dictionary) -> bool:
		return TALKED_OF.has(entry["kind"]) and _state.clock.day() - int(entry["day"]) <= def.rumour_days)
	var wrong := rng.randf() < def.wrong_chance
	if fresh.is_empty() and not wrong:
		return ""
	var text := _invented() if wrong and (fresh.is_empty() or rng.randf() < 0.5) else ""
	if text.is_empty():
		if fresh.is_empty():
			return ""
		text = fresh[rng.randi_range(0, fresh.size() - 1)]["text"]
		if wrong:
			text = _swap_village(text)
	_state.messages.add(&"region", "%s says: \"%s\"" % [teller, text])
	return text


func _maybe_rumour(teller: String, chance: float) -> void:
	if rng.randf() < chance:
		rumour(teller)


func _trader_talk() -> void:
	var day := _state.clock.day()
	var trader := _region.trader_for(day)
	if trader.is_empty() or _state.region.skipped_day == day \
			or not _state.ranks.has_reached(_state.rules.market.opens_at_rank):
		return
	_maybe_rumour(trader["name"], def.trader_rumour_chance)


func _villages() -> Array:
	return _state.region.living().filter(func(item: RegionPlace) -> bool: return not item.hamlet)


func _pick(from: Array) -> Variant:
	return from.pop_at(rng.randi_range(0, from.size() - 1))


## Something that never happened.
func _invented() -> String:
	var places := _villages()
	if places.size() < 2:
		return ""
	var a: RegionPlace = _pick(places)
	var b: RegionPlace = _pick(places)
	var lines := [_war_line(a, b), _wedding_line(a, b), "%s is going hungry" % a.name,
			"Bandits robbed %s" % a.name]
	# It must not happen to be true.
	lines = lines.filter(func(line: String) -> bool:
		return not _state.region.news.any(func(entry: Dictionary) -> bool: return entry["text"] == line))
	return lines[rng.randi_range(0, lines.size() - 1)]


## The same story told of the wrong village.
func _swap_village(text: String) -> String:
	var places := _villages()
	var named := places.filter(func(item: RegionPlace) -> bool: return text.contains(item.name))
	var others := places.filter(func(item: RegionPlace) -> bool: return not text.contains(item.name))
	if named.is_empty() or others.is_empty():
		var made := _invented()
		return made if not made.is_empty() else text
	return text.replace(named[0].name, others[rng.randi_range(0, others.size() - 1)].name)


static func _war_line(a: RegionPlace, b: RegionPlace) -> String:
	return "There is war between %s and %s" % [a.name, b.name]


static func _wedding_line(a: RegionPlace, b: RegionPlace) -> String:
	return "A wedding joined the %ss of %s and the %ss of %s" % [a.surname, a.name, b.surname, b.name]


func _wedding() -> void:
	var places := _villages()
	if places.size() < 2 or rng.randf() >= def.wedding_chance:
		return
	var a: RegionPlace = _pick(places)
	var b: RegionPlace = _pick(places)
	_region.add_news("wedding", a.id, _wedding_line(a, b), false)


# --- war ---------------------------------------------------------------------

func _war() -> void:
	var region := _state.region
	var day := _state.clock.day()
	if region.war.is_empty():
		_maybe_war()
		return
	var sides: Array = region.war["sides"].map(func(id: Variant) -> RegionPlace: return region.place(int(id)))
	if day >= int(region.war["until"]) or sides.any(func(item: RegionPlace) -> bool: return item == null or not item.alive()):
		_end_war("The war between %s and %s is over" % [sides[0].name, sides[1].name])
		return
	for item: RegionPlace in sides:
		if rng.randf() < 0.2:
			item.people = maxi(item.people - 1, 1)
			item.fortune = maxf(item.fortune - 0.05, 0.0)
	var third := _villages().filter(func(item: RegionPlace) -> bool: return not sides.has(item))
	if sides.size() == 2 and not third.is_empty() and rng.randf() < def.spread_chance:
		var drawn: RegionPlace = _pick(third)
		region.war["sides"].append(drawn.id)
		_region.add_news("war", drawn.id, "%s has been drawn into the war" % drawn.name, false)
	# The lord does not care about two villages fighting, only about a war that grows.
	var grown: bool = region.war["sides"].size() > 2 or day - int(region.war["start"]) >= def.grown_days
	if grown and not region.war["judged"]:
		region.war["judged"] = true
		if rng.randf() < def.step_in_chance:
			step_in(rng.randf() < 0.5)


func _maybe_war() -> void:
	var region := _state.region
	var day := _state.clock.day()
	var places := _villages()
	if day < def.war_from_day or places.size() < 2 \
			or (region.war_ended > 0 and day - region.war_ended < def.peace_days) or rng.randf() >= def.war_chance:
		return
	var a: RegionPlace = _pick(places)
	var b: RegionPlace = _pick(places)
	start_war(a, b, rng.randi_range(def.war_min_days, def.war_max_days))


func start_war(a: RegionPlace, b: RegionPlace, days: int) -> void:
	var day := _state.clock.day()
	_state.region.war = {"sides": [a.id, b.id], "start": day, "until": day + days, "judged": false}
	_region.add_news("war", a.id, _war_line(a, b), false)


func _end_war(text: String) -> void:
	_state.region.war = {}
	_state.region.war_ended = _state.clock.day()
	_region.add_news("peace", 0, text, false)


## The lord steps into the war: an order to make peace, or a food levy.
func step_in(peace: bool) -> void:
	if peace:
		_announce("The lord has ordered the warring villages to make peace")
		_end_war("The lord has forced a peace")
		return
	var value := def.levy_food * _system.workers.size()
	while value > 0.0 and not VisitorSystem.take_food(_state, value):
		value -= 1.0
	_announce("By the lord's order, food has been taken from your stores for the war")


# --- the lord ------------------------------------------------------------------

func _lord() -> void:
	var region := _state.region
	var day := _state.clock.day()
	if def.lord_names.is_empty():
		return
	if region.lord.is_empty():
		var map_seed: int = _state.map_settings.map_seed if _state.map_settings != null else 0
		region.lord = def.lord_names[posmod(hash("lord:%d" % map_seed), def.lord_names.size())]
		region.lord_since = day
		region.law_day = day
	elif day >= def.lord_from_day and day - region.lord_since >= def.lord_min_days \
			and rng.randf() < def.new_lord_chance:
		new_lord()
	elif day >= def.lord_from_day and day - region.law_day >= def.law_gap_days and rng.randf() < def.law_chance:
		new_law()


## A new lord takes over, with a road toll of their own.
func new_lord() -> void:
	var region := _state.region
	var names := Array(def.lord_names)
	names.erase(region.lord)
	if names.is_empty():
		return
	region.lord = _pick(names)
	region.lord_since = _state.clock.day()
	region.law_day = _state.clock.day()
	_set_toll()
	_region.add_news("lord", 0, "%s now rules the region" % region.lord, false)
	_announce("%s now rules the region. %s" % [region.lord, _toll_line()])


## The lord makes a new law: another road toll, or another yearly tax.
func new_law() -> void:
	var region := _state.region
	region.law_day = _state.clock.day()
	if rng.randf() < 0.5:
		_set_toll()
		_announce("A new law of %s. %s" % [region.lord, _toll_line()])
		return
	var choices := Array(def.taxes).filter(func(tax: int) -> bool: return tax != region.tax)
	if not choices.is_empty():
		region.tax = _pick(choices)
		_announce("A new law of %s. The yearly tax is now %d silver" % [region.lord, region.tax])


func _set_toll() -> void:
	var choices := Array(def.tolls).filter(func(toll: float) -> bool: return not is_equal_approx(toll, _state.region.toll))
	if not choices.is_empty():
		_state.region.toll = _pick(choices)


func _toll_line() -> String:
	return "The road toll is %d%%" % roundi(_state.region.toll * 100.0)


## The law already works; the word of it sets out from the keep.
func _announce(text: String) -> void:
	_state.region.notices.append({"day": _state.clock.day() + keep_days(), "text": text})


func _deliver() -> void:
	var waiting := _state.region.notices
	while not waiting.is_empty() and int(waiting[0]["day"]) <= _state.clock.day():
		var text: String = "The lord's messenger: %s." % waiting.pop_front()["text"]
		_state.messages.add(&"region", text)
		_state.chronicle.add(&"lord", text)
		messenger_came.emit(text)


# --- the year --------------------------------------------------------------------

## At the turn of the year: the tax is due and last year is written down, to arrive a year later.
func _new_year() -> void:
	var region := _state.region
	var year := _state.clock.year()
	if region.year == 0:
		region.year = year
		region.year_start = _state.clock.day()
	if year == region.year:
		return
	var paid := mini(region.tax, _state.treasury.silver)
	if paid > 0:
		_state.treasury.pay(paid)
		_state.messages.add(&"region", "The lord's yearly tax took %d silver" % paid)
	region.annals.append({"year": region.year, "lines": _year_lines()})
	region.year = year
	region.year_start = _state.clock.day()
	region.changed.emit()


## The pages of elsewhere that have arrived, newest first.
static func arrived_annals(state: GameState) -> Array:
	var pages := state.region.annals.filter(func(page: Dictionary) -> bool:
		return state.clock.year() >= int(page["year"]) + 2)
	pages.reverse()
	return pages


func _year_lines() -> Array:
	var since := _state.region.year_start
	var lines: Array = []
	for kind: String in ["war", "lord", "died", "raid", "disaster", "hamlet", "peace", "wedding", "shortage"]:
		for entry in _state.region.news:
			if entry["kind"] == kind and int(entry["day"]) >= since and lines.size() < def.chronicle_lines:
				lines.append(entry["text"])
	var mine := _own_line(since)
	if not mine.is_empty():
		lines.append(mine)
	return lines


## Your village is worth one line or none.
func _own_line(since: int) -> String:
	var deaths := 0
	var grew := false
	for entry in _state.chronicle.entries:
		if entry.day >= since:
			deaths += 1 if entry.kind == &"death" else 0
			grew = grew or entry.kind == &"rank"
	if grew:
		return "A small settlement grew and took a new name for itself"
	return "A small village buried several of its own" if deaths >= def.deaths_worth_a_line else ""
