extends SceneTree
## Every key name written on screen matches the key set in the Input Map. A new on-screen hint
## gets a line in HINTS; one like "(G)" that has no line fails the test.
## Run: ..\..\Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_key_names.gd

## file, action, text as it must appear ({k} is the action's key).
const HINTS: Array = [
	["ui/settler_panel.gd", &"toggle_jobs", "see the Jobs tab ({k})"],
	["ui/settler_panel.gd", &"pause_menu", "Close ({k})"],
	["ui/building_panel.gd", &"pause_menu", "Close ({k})"],
	["ui/group_panel.gd", &"pause_menu", "Close ({k})"],
	["ui/ParchmentScroll.tscn", &"scroll_close", "Close scroll ({k})"],
	["ui/ParchmentScroll.tscn", &"scroll_close", "Game paused, {k} closes"],
	["ui/build_panel.gd", &"plan_mode", "Planning ({k})"],
	["ui/build_panel.gd", &"walk_map", "Walking map ({k})"],
	["ui/build_panel.gd", &"toggle_soil_view", "Tired soil ({k})"],
	["ui/undo_button.gd", &"undo_placement", "Undo ({k})"],
	["ui/building_buttons.gd", &"set_work_area", "Set work area ({k})"],
	["ui/building_buttons.gd", &"add_field", "Add field ({k})"],
	["ui/building_buttons.gd", &"remove_field", "Remove field ({k})"],
	["ui/building_buttons.gd", &"move_building", "Move ({k})"],
	["scripts/group_controls.gd", &"select_cancel", "Right-click or {k} to cancel"],
	["scripts/map_tools.gd", &"clear_cancel", "trees and stumps. Right-click or {k} to cancel"],
	["scripts/map_tools.gd", &"build_cancel", "Right-click or {k} to cancel"],
	["scripts/map_tools.gd", &"work_area_cancel", "Right-click or {k} to cancel"],
	["scripts/map_tools.gd", &"field_cancel", "Right-click or {k} to cancel"],
	["scripts/main.gd", &"demolish_selected", "{k} to stop"],
	["scripts/camera_jumps.gd", &"follow_settler", "press {k} to follow"],
	["scripts/road_offer_view.gd", &"accept_road_offer", "else \"{k}\""],
	["data/buildings/scholars_hut.tres", &"toggle_research", "Research scroll ({k})"],
	["data/guide.tres", &"game_pause", "{k} pauses the game."],
	["data/guide.tres", &"quick_save", "{k} saves quickly"],
	["data/guide.tres", &"quick_load", "and {k} loads that save."],
	["data/guide.tres", &"pause_menu", "{k} cancels what you are doing"],
	["data/guide.tres", &"undo_placement", "{k} takes back"],
	["data/guide.tres", &"next_idle_settler", "{k} jumps to the next settler"],
	["data/guide.tres", &"camera_turn_left", "\"{k} and"],
	["data/guide.tres", &"camera_turn_right", "and {k} turn the camera."],
	["data/guide.tres", &"photo_mode", "{k} hides the interface"],
	["data/guide.tres", &"pause_menu", "or {k} brings it back."],
	["data/guide.tres", &"walk_map", "{k} colours the ground"],
	["data/guide.tres", &"accept_road_offer", "{k} lays the dotted road"],
	["data/guide.tres", &"toggle_soil_view", "{k} shows how tired"],
	["data/guide.tres", &"demolish_selected", "{k} demolishes"],
	["data/guide.tres", &"toggle_chronicle", "{k} opens the chronicle"],
]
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
	for slot in range(1, CameraSpots.COUNT + 1):
		_check(_key_name("camera_spot_%d" % slot) == str(slot + 5)
				and _key_name("camera_spot_save_%d" % slot) == "Ctrl+%d" % (slot + 5),
				"camera spot %d is on %d, saved with Ctrl+%d" % [slot, slot + 5, slot + 5])
	_check(_read("data/guide.tres").contains("Ctrl+6 to %d remembers a view, 6 to %d goes back"
			% [CameraSpots.COUNT + 5, CameraSpots.COUNT + 5]), "the camera spot tip names keys 6 to 9")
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
