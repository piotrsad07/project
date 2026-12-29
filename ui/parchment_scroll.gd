class_name ParchmentScroll
extends Control
## The unrolling parchment sheet used by the Jobs and Stores scrolls. It is as long as its
## content (add rows to content()); the mouse wheel moves the whole sheet up, so the bottom rod
## comes into view after the last line. There is no ScrollContainer.
## JobsPanel and ResourcesPanel are inherited scenes; if they override _ready they call super().

signal opened
signal closed

const WHEEL_STEP := 60.0
const START_SCALE := 0.06
const START_ALPHA := 0.4

@export var title: String = "":
	set(value):
		title = value
		if is_node_ready():
			%TitleLabel.text = value
@export var subtitle: String = "":
	set(value):
		subtitle = value
		if is_node_ready():
			%SubtitleLabel.text = value
@export var unroll_seconds: float = 0.25
## False hides the close buttons and ignores Esc: the scroll closes only when its own code says so.
@export var dismissable: bool = true
## False: the scroll opens at the top every time (one-off news and questions).
@export var remember_scroll: bool = true

var _offset: float = 0.0
var _tween: Tween


func _ready() -> void:
	visible = false
	%TitleLabel.text = title
	%SubtitleLabel.text = subtitle
	%SubtitleRule.color = UiPalette.PARCHMENT_RULE
	%SubtitleDiamond.color = UiPalette.PARCHMENT_RULE
	%SealButton.pressed.connect(close)
	%SealButton.visible = dismissable
	%RollUpButton.visible = dismissable
	%CloseHint.visible = dismissable
	%RollUpButton.pressed.connect(close)
	%Sheet.resized.connect(_clamp_offset)
	%Sheet.minimum_size_changed.connect(_fit_sheet, CONNECT_DEFERRED)
	resized.connect(_clamp_offset)


func open() -> void:
	if visible:
		return
	visible = true
	if not remember_scroll:
		_offset = 0.0
	_apply_offset()
	_start_unroll()
	opened.emit()


func close() -> void:
	if not visible:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	visible = false
	closed.emit()


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func is_open() -> bool:
	return visible


func content() -> VBoxContainer:
	return %Content


func seal_button() -> Button:
	return %SealButton


func roll_up_button() -> Button:
	return %RollUpButton


func scroll_by(pixels: float) -> void:
	scroll_to(scroll_offset() + pixels)


func scroll_to(offset: float) -> void:
	_offset = clampf(offset, 0.0, max_scroll())
	_apply_offset()


## Where the sheet is now. `_offset` itself keeps the place asked for, so a sheet that is short
## for a moment while its rows are rebuilt does not lose it.
func scroll_offset() -> float:
	return clampf(_offset, 0.0, max_scroll())


func wanted_scroll() -> float:
	return _offset


## Sets the place to return to, even before the rows are laid out.
func restore_scroll(offset: float) -> void:
	_offset = maxf(offset, 0.0)
	_apply_offset()


func max_scroll() -> float:
	return maxf(0.0, %Sheet.size.y - size.y)


## Jumps the unroll animation to its end (tests).
func finish_animation() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	%Sheet.scale = Vector2.ONE
	%Sheet.modulate.a = 1.0


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"scroll_sheet_down"):
		scroll_by(WHEEL_STEP)
		accept_event()
	elif event.is_action_pressed(&"scroll_sheet_up"):
		scroll_by(-WHEEL_STEP)
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if dismissable and is_open() and event.is_action_pressed(&"scroll_close"):
		close()
		get_viewport().set_input_as_handled()


## A plain Control grows with its content but never shrinks by itself (wrapped labels are very
## tall for one frame, and rows get removed).
func _fit_sheet() -> void:
	%Sheet.size.y = 0.0  # Clamped up to the content's minimum height.


func _clamp_offset() -> void:
	_apply_offset()


func _apply_offset() -> void:
	%Sheet.position.y = _centre_gap() - scroll_offset()


## A sheet shorter than the scroll area sits in its middle; a longer one starts at the top.
func _centre_gap() -> float:
	return maxf(0.0, (size.y - %Sheet.size.y) / 2.0)


func _start_unroll() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	%Sheet.pivot_offset = Vector2.ZERO
	%Sheet.scale = Vector2(1.0, START_SCALE)
	%Sheet.modulate.a = START_ALPHA
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(%Sheet, "scale:y", 1.0, unroll_seconds)
	_tween.tween_property(%Sheet, "modulate:a", 1.0, unroll_seconds)
