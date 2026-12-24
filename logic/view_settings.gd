class_name ViewSettings
extends RefCounted
## What the player likes to see on screen. Remembered in the settings file for all games
## (the same file as ResourcePins, not in the save files).

const SECTION := "view"
const KEY_ALL_NAMES := "show_all_names"
const KEY_FRAME_RATE := "show_frame_rate"
const KEY_EDGE_SCROLL := "edge_scroll"
const KEY_LOAD_SUMMARY := "load_summary"

## True: every settler's name shows all the time, not only on hover.
var show_all_names := false
## True: the frame rate counter shows at the bottom of the screen.
var show_frame_rate := false
## True: the camera moves when the mouse is at the edge of the window.
var edge_scroll := true
## True: a summary scroll opens after loading from the Load screen.
var load_summary := true
var _path: String


func _init(settings_path: String = ResourcePins.DEFAULT_PATH) -> void:
	_path = settings_path


## Reads the settings file. A missing file or key gives the default.
func load_or_default() -> void:
	var file := ConfigFile.new()
	var found := file.load(_path) == OK
	show_all_names = found and bool(file.get_value(SECTION, KEY_ALL_NAMES, false))
	show_frame_rate = found and bool(file.get_value(SECTION, KEY_FRAME_RATE, false))
	edge_scroll = not found or bool(file.get_value(SECTION, KEY_EDGE_SCROLL, true))
	load_summary = not found or bool(file.get_value(SECTION, KEY_LOAD_SUMMARY, true))


## Writes the setting into the file and keeps every other section and key in it.
func save() -> Error:
	var file := ConfigFile.new()
	file.load(_path)
	file.set_value(SECTION, KEY_ALL_NAMES, show_all_names)
	file.set_value(SECTION, KEY_FRAME_RATE, show_frame_rate)
	file.set_value(SECTION, KEY_EDGE_SCROLL, edge_scroll)
	file.set_value(SECTION, KEY_LOAD_SUMMARY, load_summary)
	return file.save(_path)


## Changes the setting and saves it.
func set_show_all_names(on: bool) -> void:
	show_all_names = on
	save()


## Changes the setting and saves it.
func set_show_frame_rate(on: bool) -> void:
	show_frame_rate = on
	save()


## Changes the setting and saves it.
func set_edge_scroll(on: bool) -> void:
	edge_scroll = on
	save()


## Changes the setting and saves it.
func set_load_summary(on: bool) -> void:
	load_summary = on
	save()
