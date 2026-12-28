class_name TimelapsePage
extends RefCounted
## The Years tab of the Chronicle scroll: one button a year that plays its daily map pictures.
## Only reads.

const SIZE := Vector2(360.0, 360.0)
const FRAME_SECONDS := 0.5
const EMPTY_TEXT := "The first picture is taken at the next day's dawn."


static func fill(into: Control, state: GameState) -> void:
	if state == null or state.legacy.frames.is_empty():
		into.add_child(_label(EMPTY_TEXT))
		return
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var picture := TextureRect.new()
	picture.custom_minimum_size = SIZE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var caption := _label("")
	var timer := Timer.new()
	timer.wait_time = FRAME_SECONDS
	timer.autostart = true
	# The frames of the year being played, and the one on screen.
	var shown: Dictionary = {"frames": [], "index": 0}
	var show_frame := func() -> void:
		var frame: Dictionary = shown["frames"][shown["index"]]
		var image := Timelapse.decode(frame["png"])
		picture.texture = null if image == null else ImageTexture.create_from_image(image)
		caption.text = "Year %d, day %d" % [frame["year"], frame["day"]]
	var play := func(year: int) -> void:
		shown["frames"] = state.legacy.frames.filter(func(frame: Dictionary) -> bool: return frame["year"] == year)
		shown["index"] = 0
		show_frame.call()
	timer.timeout.connect(func() -> void:
		shown["index"] = (shown["index"] + 1) % shown["frames"].size()
		show_frame.call())
	var years: Array[int] = []
	for frame in state.legacy.frames:
		if not years.has(frame["year"]):
			years.append(frame["year"])
	for year in years:
		var button := Button.new()
		button.text = "Year %d" % year
		button.focus_mode = Control.FOCUS_NONE
		button.theme_type_variation = &"ParchmentButton"
		button.pressed.connect(play.bind(year))
		row.add_child(button)
	for node: Node in [row, picture, caption, timer]:
		into.add_child(node)
	play.call(years.back())


static func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"ParchmentMutedLabel"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
