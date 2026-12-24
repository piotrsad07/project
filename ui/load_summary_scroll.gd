class_name LoadSummaryScroll
extends ParchmentScroll
## The scroll shown after loading a save. It only draws.

signal turn_off_pressed

var _off_button: Button


func show_summary(village: PackedStringArray, needs: PackedStringArray, lately: PackedStringArray) -> void:
	for child in content().get_children():
		content().remove_child(child)
		child.queue_free()
	for line in village:
		_add_label(line, &"ParchmentLabel")
	_add_section("Needs", needs)
	_add_section("Lately", lately)
	_off_button = Button.new()
	_off_button.theme_type_variation = &"ParchmentButton"
	_off_button.focus_mode = Control.FOCUS_NONE
	_off_button.text = "Don't show this after loading"
	_off_button.pressed.connect(func() -> void: turn_off_pressed.emit())
	content().add_child(_off_button)
	open()


func turn_off_button() -> Button:
	return _off_button


## The shown texts, headings included. Used by tests.
func line_texts() -> Array[String]:
	var texts: Array[String] = []
	for child in content().get_children():
		if child is Label:
			texts.append((child as Label).text)
	return texts


func _add_section(heading: String, lines: PackedStringArray) -> void:
	if lines.is_empty():
		return
	_add_label(heading, &"ParchmentHeadingLabel")
	for line in lines:
		_add_label(line, &"ParchmentLabel")


func _add_label(text: String, style: StringName) -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = style
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content().add_child(label)
