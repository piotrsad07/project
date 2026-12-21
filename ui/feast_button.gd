class_name FeastButton
extends Button
## "Hold harvest feast", shown at the foot of the Village needs note while the feast is on
## offer. Greyed out without enough food; the tooltip says what it costs and gives.

## The feast was held (Main shows the text).
signal held(message: String)

## Real seconds between two checks.
const CHECK_SECONDS := 0.25

var _state: GameState
var _feast: FeastService
var _wait := 0.0


func _init() -> void:
	name = "FeastButton"
	text = "Hold harvest feast"
	focus_mode = Control.FOCUS_NONE   # keys such as Space must never hold a feast
	visible = false
	pressed.connect(_on_pressed)


func setup(state: GameState, feast: FeastService) -> void:
	_state = state
	_feast = feast
	refresh()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		refresh()


func refresh() -> void:
	_wait = CHECK_SECONDS
	if _feast == null:
		return
	visible = _feast.is_offered(_state)
	if not visible:
		return
	var cost := _feast.food_cost(_state.stockpile)
	disabled = cost.is_empty()
	var price := "%d meals" % int(ceil(_feast.meals_needed()))
	if disabled:
		tooltip_text = "Needs %s in the storehouses" % price
	else:
		tooltip_text = "Costs %s (%s). Everyone is fed and works %d%% faster for %d days. Once a year." % [
				price, StockpileService.describe(cost), int(roundf(_feast.def.work_speed_bonus * 100.0)), _feast.def.bonus_days]


func _on_pressed() -> void:
	if _state.execute(HoldFeastCommand.new(_feast)):
		held.emit("The harvest feast is held. Everyone works faster!")
	refresh()
