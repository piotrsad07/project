class_name NeighbourAid
extends RefCounted
## Neighbours write asking for goods. Those you gave to think well of you, and may send food
## (and planks after a fire) when your village is in trouble. Nobody else helps. No nodes.

const LETTER := &"neighbour_help"

var def: RegionDef = load("res://data/region.tres")
## The dice. Set rng.seed in tests.
var rng := RandomNumberGenerator.new()
var _state: GameState
var _system: WorkerSystem
var _catalog: ResourceCatalog = load("res://data/resource_catalog.tres")


func _init(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system
	rng.randomize()
	state.letters.request_letter = letter
	state.letter_answered.connect(_on_letter_answered)


func on_new_day() -> void:
	if _system.workers.is_empty():
		return
	if _state.clock.day() % def.step_days == 0:
		_maybe_ask()
	_maybe_send()


## The letter for the open request, or null.
func letter() -> LetterDef:
	var request := _state.region.request
	var place := _state.region.place(int(request.get("place", 0)))
	var resource := _catalog.find(StringName(str(request.get("good", ""))))
	if place == null or not place.alive() or resource == null:
		return null
	var wanted := resource.display_name.to_lower()
	var give := LetterChoiceDef.new()
	give.label = "Send %d %s" % [int(request["amount"]), wanted]
	give.cost = {resource: int(request["amount"])} as Dictionary[ResourceDef, int]
	give.story = "You sent %s to %s. They will remember it." % [wanted, place.name]
	var refuse := LetterChoiceDef.new()
	refuse.label = "We can spare nothing"
	refuse.story = "%s got nothing from you." % place.name
	var result := LetterDef.new()
	result.id = LETTER
	result.title = "%s asks for help" % place.name
	result.subtitle = "From the %s family" % place.surname
	result.body = "We are short of %s. If you can spare %d, we will not forget it." % [wanted, int(request["amount"])]
	result.choices = [give, refuse] as Array[LetterChoiceDef]
	return result


## A neighbour asks for something it wants and you actually hold.
func _maybe_ask() -> void:
	if not _state.region.request.is_empty() or rng.randf() >= def.help_chance:
		return
	var asks: Array[Dictionary] = []
	for place: RegionPlace in _state.region.living():
		if place.hamlet or def.at_war(place.opinion):
			continue
		for good in place.wants:
			var resource := _catalog.find(good)
			if resource != null and _state.stockpile.total(resource) >= def.help_amount:
				asks.append({"place": place.id, "good": String(good), "amount": def.help_amount})
				break
	if not asks.is_empty():
		_state.region.request = asks[rng.randi_range(0, asks.size() - 1)]


func _maybe_send() -> void:
	var region := _state.region
	var day := _state.clock.day()
	var burnt := not _state.burnt.is_empty()
	if (region.aid_day > 0 and day - region.aid_day < def.aid_wait_days) or not (burnt or _starving()):
		return
	var friend: RegionPlace = null
	for place: RegionPlace in region.living():
		if place.opinion > 0 and (friend == null or place.opinion > friend.opinion):
			friend = place
	if friend == null:
		return
	var goods: Dictionary[ResourceDef, int] = {_catalog.find(&"bread"): def.aid_bread}
	if burnt:
		goods[_catalog.find(&"plank")] = def.aid_planks
	var left := _state.stockpile.add(goods)
	var type := _state.letters.catalog.overflow_pile if _state.letters.catalog != null else null
	if not left.is_empty() and type != null:
		var spot: Variant = _state.find_building_spot(type, _system.workers[0].tile)
		if spot != null:
			_state.add_pile(type, spot as Vector2i, 0, left)
	RegionSystem.change_opinion(_state, friend, -1)
	region.aid_day = day
	var line := "%s heard of your trouble and sent %s" % [friend.name, StockpileService.describe(goods)]
	_state.chronicle.add(&"journey", line)
	_state.messages.add(&"region", line)
	region.changed.emit()


## Less than one piece of food for each settler.
func _starving() -> bool:
	var food := 0
	for resource in _catalog.resources:
		if resource.food_value > 0.0:
			food += _state.stockpile.total(resource)
	return food < _system.workers.size()


func _on_letter_answered(answered: LetterDef, choice: LetterChoiceDef, _arrived: Array[Worker]) -> void:
	if answered.id != LETTER:
		return
	var place := _state.region.place(int(_state.region.request.get("place", 0)))
	if place != null and not choice.cost.is_empty():
		RegionSystem.change_opinion(_state, place, def.help_opinion)
		place.fortune = minf(place.fortune + 0.05, 1.0)
	_state.region.request = {}
