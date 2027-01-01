class_name RansomButton
extends Button
## "Ransom NAME", at the foot of the Village needs note while raiders hold a settler.

## Real seconds between two checks.
const CHECK_SECONDS := 0.25

var _state: GameState
var _system: WorkerSystem
var _wait := 0.0


func _init() -> void:
	name = "RansomButton"
	focus_mode = Control.FOCUS_NONE
	visible = false
	pressed.connect(func() -> void:
		_state.execute(RansomCommand.new(_system))
		refresh())


func setup(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system
	refresh()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		refresh()


func refresh() -> void:
	_wait = CHECK_SECONDS
	if _state == null:
		return
	var captive := _state.saga.captive
	visible = captive != null
	if not visible:
		return
	var price := _system.raid_story.def.ransom
	text = "Ransom %s (%d silver)" % [captive.first_name, price]
	disabled = not _state.treasury.can_pay(price)
	tooltip_text = "Unpaid, they come home by themselves in %d days." % maxi(_state.saga.captive_until - _state.clock.day(), 0)
