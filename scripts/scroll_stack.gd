class_name ScrollStack
extends RefCounted
## The parchment scrolls (Jobs, Resources, ...). Only one is open at a time: opening one pauses
## the game, dims the world and locks the sundial; closing it gives back the player's own pause
## and speed.

## Sent when a scroll is about to take the screen (Main drops its tools and the Build panel).
signal opening

## The open scroll, or null.
var current: ParchmentScroll = null
## Pauses the game while a scroll is open and gives the player's pause and speed back.
var clock_hold := ClockHold.new()
## Dims the world (and blocks clicks on it) while a scroll is open; the HUD stays on top.
var dim: ColorRect
## The scroll nothing may replace while it is open (the letter).
var _must_answer: ParchmentScroll
var _state: GameState
var _ui: Node
var _clock_panel: ClockPanel
var _camera_rig: CameraController


func _init(state: GameState, ui: Node, clock_panel: ClockPanel, camera_rig: CameraController) -> void:
	_state = state
	_ui = ui
	_clock_panel = clock_panel
	_camera_rig = camera_rig


## Puts the dim layer under the HUD and starts listening to `scrolls`.
func setup(scrolls: Array, must_answer: ParchmentScroll) -> void:
	_must_answer = must_answer
	dim = ColorRect.new()
	dim.name = "WorldDim"
	dim.color = UiPalette.WORLD_DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.visible = false
	dim.gui_input.connect(_on_dim_input)
	_ui.add_child(dim)
	_ui.move_child(dim, 0)
	for scroll: ParchmentScroll in scrolls:
		scroll.opened.connect(_on_opened.bind(scroll))
		scroll.closed.connect(_on_closed.bind(scroll))


func is_open() -> bool:
	return current != null


## True if another scroll or panel may take the place of what is open now.
func can_replace() -> bool:
	return current == null or current.dismissable


## Rolls up the open scroll, if there is one.
func close() -> void:
	if current != null:
		current.close()


func _on_opened(scroll: ParchmentScroll) -> void:
	# Nothing may replace an unanswered letter.
	if current == _must_answer and current != null and scroll != _must_answer:
		scroll.close()
		return
	var previous := current
	current = scroll
	if previous != null and previous != scroll:
		previous.close()
		previous.drop_roll_up()
	opening.emit()
	clock_hold.hold(_state)
	dim.visible = true
	_camera_rig.set_process(false)
	_clock_panel.set_locked(true)


func _on_closed(scroll: ParchmentScroll) -> void:
	if scroll != current:
		return
	current = null
	dim.visible = false
	_clock_panel.set_locked(false)
	_camera_rig.set_process(true)
	clock_hold.release(_state)


## The mouse wheel over the dimmed world still moves the open scroll.
func _on_dim_input(event: InputEvent) -> void:
	if current == null:
		return
	if event.is_action_pressed("scroll_sheet_down"):
		current.scroll_by(ParchmentScroll.WHEEL_STEP)
	elif event.is_action_pressed("scroll_sheet_up"):
		current.scroll_by(-ParchmentScroll.WHEEL_STEP)
