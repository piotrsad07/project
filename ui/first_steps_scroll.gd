class_name FirstStepsScroll
extends ParchmentScroll
## The First steps: what a new village should do first, ticked off as it happens.

## "Don't show this again" was pressed.
signal hide_pressed

var _marks: Array[String] = []
var _hide_button: Button


## `done` says, for each step, whether the village has taken it. `can_hide` shows the button
## that removes the reminder.
func show_steps(steps: Array[FirstStepDef], done: Array[bool], can_hide: bool) -> void:
	_clear()
	for i in steps.size():
		var mark := "Done" if done[i] else "To do"
		_marks.append(mark)
		content().add_child(_label("%s:  %s" % [mark, steps[i].text],
				&"ParchmentMutedLabel" if done[i] else &"ParchmentHeadingLabel"))
		if not done[i]:
			content().add_child(_label(steps[i].hint, &"ParchmentLabel"))
	if can_hide:
		_add_hide_button()
	open()


## "Done" or "To do" for each step shown (tests).
func marks() -> Array[String]:
	return _marks


func hide_button() -> Button:
	return _hide_button


func _add_hide_button() -> void:
	_hide_button = Button.new()
	_hide_button.text = "Don't remind me again"
	_hide_button.theme_type_variation = &"ParchmentButton"
	_hide_button.focus_mode = Control.FOCUS_NONE
	_hide_button.pressed.connect(func() -> void: hide_pressed.emit())
	content().add_child(_hide_button)


func _label(text: String, style: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = style
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _clear() -> void:
	_marks.clear()
	_hide_button = null
	for child in content().get_children():
		content().remove_child(child)
		child.queue_free()
