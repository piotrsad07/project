extends SceneTree
## Every key name written on screen matches the key set in the Input Map. Keys the player can
## change are never written out: the code asks KeyBindings, and texts in data say {action}. Keys
## that stay fixed are written out and listed in HINTS; a hint like "(G)" with no line fails.
## Run: ..\..\Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_key_names.gd

## file, action, text as it must appear ({k} is the key of an action that can't be changed).
const HINTS: Array = [
	["ui/settler_panel.gd", &"pause_menu", "Close ({k})"],
	["ui/building_panel.gd", &"pause_menu", "Close ({k})"],
	["ui/group_panel.gd", &"pause_menu", "Close ({k})"],
	["ui/ParchmentScroll.tscn", &"scroll_close", "Close scroll ({k})"],
	["ui/ParchmentScroll.tscn", &"scroll_close", "Game paused, {k} closes"],
	["scripts/group_controls.gd", &"select_cancel", "Right-click or {k} to cancel"],
	["scripts/map_tools.gd", &"clear_cancel", "trees and stumps. Right-click or {k} to cancel"],
	["scripts/map_tools.gd", &"build_cancel", "Right-click or {k} to cancel"],
	["scripts/map_tools.gd", &"work_area_cancel", "Right-click or {k} to cancel"],
	["scripts/map_tools.gd", &"field_cancel", "Right-click or {k} to cancel"],
	["data/guide.tres", &"pause_menu", "{k} cancels what you are doing"],
	["data/guide.tres", &"pause_menu", "or {k} brings it back."],
]
## file -> the actions whose key it asks for.
const ASKED: Dictionary = {
	"ui/build_panel.gd": [&"plan_mode", &"walk_map", &"toggle_soil_view"],
	"ui/undo_button.gd": [&"undo_placement"],
	"ui/building_buttons.gd": [&"set_work_area", &"add_field", &"remove_field", &"move_building"],
	"scripts/main.gd": [&"demolish_selected"],
	"scripts/camera_jumps.gd": [&"follow_settler"],
	"scripts/road_offer_view.gd": [&"accept_road_offer"],
	"scripts/main_saves.gd": [&"quick_save"],
}
## file -> the {action} marks in its text.
const MARKED: Dictionary = {
	"ui/settler_panel.gd": [&"toggle_jobs"],
	"data/buildings/scholars_hut.tres": [&"toggle_research"],
	"data/guide.tres": [&"game_pause", &"quick_save", &"quick_load", &"undo_placement",
			&"next_idle_settler", &"camera_turn_left", &"camera_turn_right", &"camera_spot_1",
			&"camera_spot_save_1", &"photo_mode", &"walk_map", &"accept_road_offer",
			&"toggle_soil_view", &"demolish_selected", &"camera_back", &"toggle_chronicle",
			&"game_forward_hour", &"toggle_world_map", &"group_1", &"group_save_1"],
}
## Godot's name for a key -> the name the game writes.
const SHORT := {"Escape": "Esc", "QuoteLeft": "`", "Slash": "/", "Comma": ",", "Period": "."}
## Mouse actions the texts call "Right-click".
const RIGHT_CLICK: Array[StringName] = [&"select_cancel", &"clear_cancel", &"build_cancel_click",
		&"work_area_cancel", &"field_cancel", &"resource_info"]

var _failures: int = 0


func _initialize() -> void:
	for hint: Array in HINTS:
		var text: String = (hint[2] as String).replace("{k}", _key_name(hint[1]))
		_check(_read(hint[0]).contains(text), "%s says '%s'" % [hint[0], text])
	for path: String in ASKED:
		for action: StringName in ASKED[path]:
			_check(_read(path).contains("KeyBindings.label(&\"%s\")" % action), "%s asks for %s" % [path, action])
	for path: String in MARKED:
		for action: StringName in MARKED[path]:
			_check(_read(path).contains("{%s}" % action) and KeyBindings.names().has(action),
					"%s marks %s" % [path, action])
	for slot in range(1, CameraSpots.COUNT + 1):
		_check(_key_name("camera_spot_%d" % slot) == str(slot + 5)
				and _key_name("camera_spot_save_%d" % slot) == "Ctrl+%d" % (slot + 5),
				"camera spot %d is on %d, saved with Ctrl+%d" % [slot, slot + 5, slot + 5])
	for action in RIGHT_CLICK:
		_check(InputMap.action_get_events(action).any(func(event: InputEvent) -> bool:
			return event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT),
			"%s is on the right mouse button" % action)
	_test_no_unlisted_hints()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1


func _read(path: String) -> String:
	return FileAccess.get_file_as_string("res://" + path)


func _key_name(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		var key := event as InputEventKey
		if key != null:
			var written := OS.get_keycode_string(key.get_physical_keycode_with_modifiers()
					if key.physical_keycode != KEY_NONE else key.get_keycode_with_modifiers())
			return SHORT.get(written, written)
	return "?"


## "(G)", "(Esc)", "(Shift+F)" and the like anywhere in the game's own files.
func _test_no_unlisted_hints() -> void:
	var pattern := RegEx.create_from_string("\\((Esc|Space|Delete|Enter|F\\d+|[A-Z]|(Ctrl|Shift|Alt)\\+\\w+)\\)")
	var listed := HINTS.map(func(hint: Array) -> String:
		return "%s %s" % [hint[0], (hint[2] as String).replace("{k}", _key_name(hint[1]))])
	for folder: String in ["ui", "scripts", "data"]:
		for path in _files(folder):
			for line in _read(path).split("\n"):
				if line.strip_edges().begins_with("#") or line.begins_with("lines = "):
					continue   # comments, and the "What is new" history
				for found in pattern.search_all(line):
					var covered := listed.any(func(entry: String) -> bool:
						return entry.begins_with(path + " ") and entry.contains(found.get_string()))
					if not covered:
						_check(false, "%s has a key hint %s with no line in HINTS" % [path, found.get_string()])


func _files(folder: String) -> PackedStringArray:
	var paths: PackedStringArray = []
	for file in DirAccess.get_files_at("res://" + folder):
		if file.get_extension() in ["gd", "tscn", "tres"]:
			paths.append(folder + "/" + file)
	for sub in DirAccess.get_directories_at("res://" + folder):
		paths.append_array(_files(folder + "/" + sub))
	return paths
