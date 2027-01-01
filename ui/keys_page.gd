class_name KeysPage
extends VBoxContainer
## The Keys page of the menu: every key the player may change, by group. Click one, then press
## the new key. Esc cancels.

## A key changed, so hints that name keys should be drawn again.
signal keys_changed

var _path: String
var _buttons: Dictionary[StringName, Button] = {}
var _waiting_for: StringName = &""
var _note: Label


func _init(settings_path: String = ResourcePins.DEFAULT_PATH) -> void:
	_path = settings_path
	name = "Keys"
	add_theme_constant_override("separation", 8)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 420)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for group in KeyBindings.LIST.groups:
		var heading := Label.new()
		heading.text = group.title
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(heading)
		for action in group.actions:
			list.add_child(_make_row(action, group.actions[action]))
	_note = Label.new()
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_note)
	var reset := Button.new()
	reset.text = "Back to the usual keys"
	reset.pressed.connect(reset_keys)
	add_child(reset)
	visibility_changed.connect(_stop_waiting)


func button(action: StringName) -> Button:
	return _buttons.get(action)


func wait_for(action: StringName) -> void:
	_stop_waiting()
	_waiting_for = action
	_buttons[action].text = "Press a key..."


func reset_keys() -> void:
	KeyBindings.reset(_path)
	_stop_waiting()
	keys_changed.emit()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if _waiting_for == &"" or key == null or not key.pressed or key.echo or not is_visible_in_tree():
		return
	get_viewport().set_input_as_handled()
	if key.physical_keycode in [KEY_CTRL, KEY_SHIFT, KEY_ALT, KEY_META]:
		return   # wait for the key it goes with
	if key.physical_keycode != KEY_ESCAPE:
		var action := _waiting_for
		if not KeyBindings.assign(action, KeyBindings.code_of(key), _path):
			_note.text = "That key is taken and can't be changed."
		else:
			_note.text = ""
			keys_changed.emit()
	_stop_waiting()


func _stop_waiting() -> void:
	_waiting_for = &""
	for action in _buttons:
		_buttons[action].text = KeyBindings.label(action)


func _make_row(action: StringName, title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	var name_label := Label.new()
	name_label.text = title
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var key_button := Button.new()
	key_button.custom_minimum_size = Vector2(160, 0)
	key_button.text = KeyBindings.label(action)
	key_button.pressed.connect(wait_for.bind(action))
	row.add_child(key_button)
	_buttons[action] = key_button
	return row
