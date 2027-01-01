class_name ParchmentScroll
extends Control
## The unrolling parchment sheet used by the Jobs and Stores scrolls. It is as long as its
## content (add rows to content()); the mouse wheel moves the whole sheet up, so the bottom rod
## comes into view after the last line. There is no ScrollContainer.
## JobsPanel and ResourcesPanel are inherited scenes; if they override _ready they call super().

signal opened
signal closed

const WHEEL_STEP := 60.0
## Space left under the bottom rod when a long sheet is scrolled to its end.
const BOTTOM_PAD := 40.0
## The clear strip above the roll in the roller art. The pinned rod sits this much higher, so
## no paper shows above it.
const ROD_LIFT := 6.0
## The scroll art has this many pixels per screen unit (make_scroll_textures.gd).
const ART_DENSITY := 2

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
## The scroll art shrunk to its screen size, shared by every scroll.
static var _sharp_art: Dictionary[Texture2D, Texture2D] = {}

var _tween: Tween
## The blank copy of the sheet that rolls up after close().
var _ghost: Control


func _ready() -> void:
	visible = false
	_use_sharp_art()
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


## Keeps every pixel of the art but gives it its screen size: the 9-slice margins stay in
## screen units, and a bigger window or UI size has real detail to show.
func _use_sharp_art() -> void:
	for roller: NinePatchRect in [%Sheet.get_node("TopRod"), %Sheet.get_node("BottomRod"), %PinnedRod]:
		roller.texture = _sharp(roller.texture)
	var paper: PanelContainer = %Sheet.get_node("Unroll/Margin/Parchment")
	var style := paper.get_theme_stylebox(&"panel") as StyleBoxTexture
	style.texture = _sharp(style.texture)


static func _sharp(art: Texture2D) -> Texture2D:
	if art is ImageTexture:
		return art   # done already (the body style is shared between scrolls)
	if not _sharp_art.has(art):
		var image := art.get_image()
		image.generate_mipmaps()
		var texture := ImageTexture.create_from_image(image)
		texture.set_size_override(Vector2i(Vector2(art.get_size()) / ART_DENSITY))
		_sharp_art[art] = texture
	return _sharp_art[art]


func open() -> void:
	if visible:
		return
	drop_roll_up()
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
	_start_roll_up()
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
	if %Sheet.size.y <= size.y:
		return 0.0
	return %Sheet.size.y - size.y + BOTTOM_PAD


## Jumps the unroll animation to its end (tests).
func finish_animation() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	%Unroll.share = 1.0
	drop_roll_up()


## Removes the rolling-up copy at once (another scroll takes this one's place).
func drop_roll_up() -> void:
	if is_instance_valid(_ghost):
		_ghost.queue_free()
	_ghost = null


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
	_pin_top_rod()


## Once the sheet moves up, a copy of the top rod stays at the top edge with its shadow, so the
## paper seems to wind onto it. It stops clicks on whatever is under it (the wheel passes).
func _pin_top_rod() -> void:
	var sheet: Control = %Sheet
	var top := sheet.position.y
	%PinnedRod.visible = top < 0.0
	%RollShadow.visible = top < 0.0
	if top >= 0.0:
		return
	var paper: Control = sheet.get_node("Unroll/Margin/Parchment")
	%PinnedRod.position = Vector2(sheet.position.x, maxf(top, -ROD_LIFT))
	%PinnedRod.size.x = sheet.size.x
	%RollShadow.position = Vector2(sheet.position.x + paper.position.x, %PinnedRod.position.y + %PinnedRod.size.y - ROD_LIFT)
	%RollShadow.size.x = paper.size.x
	%RollShadow.modulate.a = minf(-top / WHEEL_STEP, 1.0)


## A sheet shorter than the scroll area sits in its middle; a longer one starts at the top.
func _centre_gap() -> float:
	return maxf(0.0, (size.y - %Sheet.size.y) / 2.0)


func _start_unroll() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	%Unroll.share = 0.0
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(%Unroll, "share", 1.0, unroll_seconds)


## close() hides the scroll at once (the game carries on), so a blank copy of it rolls up:
## the two rollers with the paper shrinking between them.
func _start_roll_up() -> void:
	drop_roll_up()
	if not is_inside_tree() or get_parent() == null or unroll_seconds <= 0.0:
		return
	var sheet: Control = %Sheet
	var top: Control = sheet.get_node("TopRod")
	var bottom: Control = sheet.get_node("BottomRod")
	var paper: PanelContainer = sheet.get_node("Unroll/Margin/Parchment")
	_ghost = VBoxContainer.new()
	_ghost.add_theme_constant_override(&"separation", sheet.get_theme_constant(&"separation"))
	_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var middle := Panel.new()
	middle.add_theme_stylebox_override(&"panel", paper.get_theme_stylebox(&"panel"))
	var holder := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_right"]:
		holder.add_theme_constant_override(side, int(paper.position.x))
	holder.add_child(middle)
	for part: Control in [top.duplicate(), holder, bottom.duplicate()]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ghost.add_child(part)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Only what is on screen rolls up, however long the sheet was.
	var shown := clampf(size.y - top.size.y - bottom.size.y, 0.0, paper.size.y)
	middle.custom_minimum_size.y = shown
	get_parent().add_child(_ghost)
	_ghost.global_position = global_position + Vector2(sheet.position.x, maxf(sheet.position.y, -ROD_LIFT))
	_ghost.size.x = sheet.size.x
	var roll := _ghost.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	roll.set_parallel(true)
	roll.tween_property(middle, "custom_minimum_size:y", 0.0, unroll_seconds)
	var ghost := _ghost
	roll.tween_method(func(_v: float) -> void: ghost.size.y = 0.0, 0.0, 1.0, unroll_seconds)
	roll.tween_property(_ghost, "global_position:y", _ghost.global_position.y + shown * 0.5, unroll_seconds)
	roll.chain().tween_callback(_ghost.queue_free)
