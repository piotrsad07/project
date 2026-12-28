class_name CandleSystem
extends RefCounted
## In the dark seasons every lived-in house burns candles from the storehouses and piles
## (PlacedBuilding.candle_days = days of light left). A house without one tries again every game
## hour and loses nothing meanwhile. Lamp posts burn them the same way. Numbers: CandleDef (GameRulesDef.candles). No nodes.

var _state: GameState
var _system: WorkerSystem


func _init(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system
	state.clock.day_changed.connect(func(_day: int) -> void: on_new_day())
	state.clock.hour_changed.connect(on_new_hour)


func def() -> CandleDef:
	return _state.rules.candles if _state.rules != null else null


## Burning candles are a day shorter; dark houses light a new one.
func on_new_day() -> void:
	for building in _state.buildings:
		building.candle_days = maxi(building.candle_days - 1, 0)
	light_houses()


## Hour 0 is left to on_new_day, so yesterday's candle burns down first.
func on_new_hour(hour: int) -> void:
	if hour != 0:
		light_houses()


func light_houses() -> void:
	var candles := def()
	if candles == null or not candles.is_lit_in(_state.clock.season()):
		return
	var cost: Dictionary[ResourceDef, int] = {candles.resource: 1}
	for house in _state.buildings:
		if house.candle_days > 0 or house.is_under_construction() or not (house.type.is_lamp
				or house.type.is_house() and not _system.workers_of(house).is_empty()):
			continue
		if not _state.stockpile.spend(cost):
			return   # none left
		house.candle_days = candles.days_per_candle


## True if a candle is burning in this house tonight.
func has_light(house: PlacedBuilding) -> bool:
	var candles := def()
	return candles != null and house != null and house.candle_days > 0 and candles.is_lit_in(_state.clock.season())
