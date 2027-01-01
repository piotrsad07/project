class_name KeyBindings
extends RefCounted
## The player's own keys: changes the Input Map and remembers the changes in the settings file.
## A key is one number: the keycode plus the Ctrl, Shift and Alt flags.

const SECTION := "keys"
const LIST: KeyListDef = preload("res://data/key_list.tres")


## Every action the player may change -> the name it is shown by.
static func names() -> Dictionary[StringName, String]:
	var result: Dictionary[StringName, String] = {}
	for group in LIST.groups:
		result.merge(group.actions)
	return result


static func code_of(event: InputEventKey) -> int:
	var code: int = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	if event.ctrl_pressed:
		code |= KEY_MASK_CTRL
	if event.shift_pressed:
		code |= KEY_MASK_SHIFT
	if event.alt_pressed:
		code |= KEY_MASK_ALT
	return code


## The first key of the action, or 0.
static func key_of(action: StringName) -> int:
	if action == &"" or not InputMap.has_action(action):
		return 0
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			return code_of(event)
	return 0


## What to call the action's key, such as "Ctrl+Z" or ",", or "" if it has none.
static func label(action: StringName) -> String:
	var code := key_of(action)
	if code == 0:
		return ""
	var base := code & KEY_CODE_MASK
	if base > KEY_SPACE and base < 127:
		return OS.get_keycode_string(code & ~KEY_CODE_MASK).trim_suffix("+") \
				+ ("+" if code != base else "") + String.chr(base)
	return OS.get_keycode_string(code)


## Replaces {action} in a text with that action's key.
static func fill(text: String) -> String:
	var keys := {}
	for action in names():
		keys[String(action)] = label(action)
	return text.format(keys)


## Gives the action a new key. An action that had it takes the old one. Returns false, and
## changes nothing, if the key belongs to something that can't be changed.
static func assign(action: StringName, code: int, path: String = ResourcePins.DEFAULT_PATH) -> bool:
	var changeable := names()
	var others: Array[StringName] = []
	for other in InputMap.get_actions():
		if other == action or String(other).begins_with("ui_"):
			continue
		for event in InputMap.action_get_events(other):
			if event is InputEventKey and code_of(event) == code:
				if not changeable.has(other):
					return false
				others.append(other)
				break
	var old := key_of(action)
	var file := ConfigFile.new()
	file.load(path)
	for other in others:
		_set_key(other, old)
		file.set_value(SECTION, other, old)
	_set_key(action, code)
	file.set_value(SECTION, action, code)
	file.save(path)
	return true


## Puts the saved changes into the Input Map (at the start of the game).
static func apply_saved(path: String = ResourcePins.DEFAULT_PATH) -> void:
	var file := ConfigFile.new()
	if file.load(path) != OK or not file.has_section(SECTION):
		return
	var changeable := names()
	for key in file.get_section_keys(SECTION):
		if changeable.has(StringName(key)):
			_set_key(StringName(key), int(file.get_value(SECTION, key)))


## Back to the usual keys.
static func reset(path: String = ResourcePins.DEFAULT_PATH) -> void:
	InputMap.load_from_project_settings()
	var file := ConfigFile.new()
	if file.load(path) == OK and file.has_section(SECTION):
		file.erase_section(SECTION)
		file.save(path)


static func _set_key(action: StringName, code: int) -> void:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			InputMap.action_erase_event(action, event)
	if code == 0:
		return
	var event := InputEventKey.new()
	event.physical_keycode = (code & KEY_CODE_MASK) as Key
	event.ctrl_pressed = code & KEY_MASK_CTRL != 0
	event.shift_pressed = code & KEY_MASK_SHIFT != 0
	event.alt_pressed = code & KEY_MASK_ALT != 0
	InputMap.action_add_event(action, event)
