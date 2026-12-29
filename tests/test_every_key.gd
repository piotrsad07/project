extends SceneTree
## Every key, plain, with Shift and with Ctrl, pressed behind every parchment scroll: nothing
## may happen. Only Esc, the banner keys (J, H, I, ...), K and M may close or switch scrolls.
## Run: ..\..\Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_every_key.gd

var _failures: int = 0
var _main: Node


func _initialize() -> void:
	_main = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await process_frame
	_main.set_process(false)
	var scrolls: Array[ParchmentScroll] = []
	_collect(_main, scrolls)
	_check(scrolls.size() >= 14, "found the scrolls (%d)" % scrolls.size())
	var keys := _keys()
	for scroll in scrolls:
		var reacted: PackedStringArray = []
		for event in keys:
			_reopen(scroll)
			root.gui_release_focus()
			var before := _snapshot()
			root.push_input(event)
			if _may_change(event):
				continue
			var after := _snapshot()
			if before != after:
				reacted.append("%s (%s)" % [event.as_text_keycode(), _difference(before, after)])
		_check(reacted.is_empty(), "%s: no key reaches behind it %s" % [scroll.name, ", ".join(reacted)])
		scroll.close()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1


func _collect(node: Node, into: Array[ParchmentScroll]) -> void:
	if node is ParchmentScroll:
		into.append(node)
	for child in node.get_children():
		_collect(child, into)


func _reopen(scroll: ParchmentScroll) -> void:
	if _main.is_menu_open():
		_main.close_menu()
	if _main.open_scroll() != scroll:
		if _main.open_scroll() != null:
			_main.open_scroll().close()
		scroll.open()


func _keys() -> Array[InputEventKey]:
	var codes: Array = range(KEY_A, KEY_Z + 1) + range(KEY_0, KEY_9 + 1) + range(KEY_F1, KEY_F12 + 1)
	codes += [KEY_QUOTELEFT, KEY_MINUS, KEY_EQUAL, KEY_BRACKETLEFT, KEY_BRACKETRIGHT, KEY_BACKSLASH,
			KEY_SEMICOLON, KEY_APOSTROPHE, KEY_COMMA, KEY_PERIOD, KEY_SLASH, KEY_SPACE, KEY_ENTER,
			KEY_KP_ENTER, KEY_KP_ADD, KEY_KP_SUBTRACT, KEY_TAB, KEY_BACKSPACE, KEY_DELETE, KEY_INSERT,
			KEY_HOME, KEY_END, KEY_PAGEUP, KEY_PAGEDOWN, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_ESCAPE]
	var events: Array[InputEventKey] = []
	for code: int in codes:
		for modifier: String in ["", "shift_pressed", "ctrl_pressed"]:
			var event := InputEventKey.new()
			event.keycode = code as Key
			event.physical_keycode = code as Key
			event.pressed = true
			if modifier != "":
				event.set(modifier, true)
			events.append(event)
	return events


## The keys a scroll is meant to answer.
func _may_change(event: InputEventKey) -> bool:
	for action: StringName in [&"scroll_close", &"pause_menu", &"toggle_world_map"]:
		if event.is_action(action):
			return true
	# The building list's key works like a banner key.
	if event.is_action(&"toggle_buildings"):
		return true
	for banner: HudBannerDef in _main.hud_banner_catalog.banners:
		if banner.input_action != &"" and event.is_action(banner.input_action):
			return true
	return false


## Everything a key could change: each node shown or pressed, the clock, the camera, the
## message line and the debug tools.
func _snapshot() -> Dictionary:
	var seen := {}
	_look(_main, seen)
	var state: GameState = _main.game_state
	var camera: CameraController = _main.get_node("CameraRig")
	seen["clock"] = [state.clock.speed, state.clock.paused]
	seen["camera"] = [camera.global_transform, camera.is_focusing(), camera.is_following()]
	seen["message"] = (_main.get("_message_label") as Label).text
	seen["buildings"] = state.buildings.size()
	seen["debug path"] = (_main.get("_debug_path") as Node).call("is_active")
	seen["wear numbers"] = _main.find_children("*", "Node3D", true, false).filter(
			func(node: Node) -> bool: return node is PathWearView and node.is_debug_on()).size()
	seen["scroll"] = _main.open_scroll().name if _main.open_scroll() != null else &""
	return seen


func _look(node: Node, seen: Dictionary) -> void:
	if node is CanvasItem or node is Node3D:
		seen[str(node.get_path())] = [node.get("visible"),
				(node as BaseButton).button_pressed if node is BaseButton else false]
	for child in node.get_children():
		_look(child, seen)


func _difference(before: Dictionary, after: Dictionary) -> String:
	for key: Variant in after:
		if not before.has(key) or before[key] != after[key]:
			return str(key)
	return "something went away"
