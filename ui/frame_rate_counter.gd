class_name FrameRateCounter
extends CanvasLayer
## Shows the frames per second and the slowest frame of the last moment at the bottom of the
## screen. A stutter shows up in the slowest frame even when the frame rate looks fine. It is its
## own layer, so it stays on screen while the node that holds it is hidden.

## Seconds between two updates of the text.
const PERIOD := 1.0
const ABOVE_OTHER_UI := 10
const BOTTOM_MARGIN := 6.0

var _label := Label.new()
var _frames := 0
var _slowest := 0.0
var _since := 0.0
var _last_usec := 0


func _init() -> void:
	layer = ABOVE_OTHER_UI
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label.name = "FrameRateLabel"
	_label.theme_type_variation = &"MutedLabel"
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_label.offset_bottom = -BOTTOM_MARGIN
	_label.add_theme_constant_override("outline_size", 6)
	add_child(_label)


func set_shown(on: bool) -> void:
	visible = on
	set_process(on)
	_frames = 0
	_slowest = 0.0
	_since = 0.0
	_last_usec = 0
	_label.text = "Measuring..."


func text() -> String:
	return _label.text


func _process(_delta: float) -> void:
	# Real time between frames: the delta given here is capped after a long stall.
	var now := Time.get_ticks_usec()
	if _last_usec > 0:
		add_frame((now - _last_usec) / 1000000.0)
	_last_usec = now


## Counts one frame that took this many seconds.
func add_frame(seconds: float) -> void:
	_frames += 1
	_since += seconds
	_slowest = maxf(_slowest, seconds)
	if _since < PERIOD:
		return
	_label.text = "%d frames per second, slowest %d ms" % [roundi(_frames / _since), roundi(_slowest * 1000.0)]
	_frames = 0
	_slowest = 0.0
	_since = 0.0
