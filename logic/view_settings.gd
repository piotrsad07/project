class_name ViewSettings
extends RefCounted
## What the player likes to see on screen. Remembered in the settings file for all games
## (the same file as ResourcePins, not in the save files).

const SECTION := "view"
const KEY_ALL_NAMES := "show_all_names"
const KEY_FRAME_RATE := "show_frame_rate"
const KEY_EDGE_SCROLL := "edge_scroll"
const KEY_LOAD_SUMMARY := "load_summary"
const KEY_UI_SIZE := "ui_size"
const KEY_MINIMAP := "minimap"
const KEY_FULLSCREEN := "fullscreen"
## The key of a bus's volume is this and the bus name.
const KEY_VOLUME := "volume_"
## Loudness (0 to 1) of each audio bus before the player moves its slider.
const DEFAULT_VOLUMES: Dictionary[StringName, float] = {&"Master": 0.8, &"Music": 0.7, &"Sounds": 0.8}
## The UI size before the player moves the slider, and the slider's ends (1.0 = full size).
const DEFAULT_UI_SIZE := 0.9
const MIN_UI_SIZE := 0.5
const MAX_UI_SIZE := 1.0

## True: every settler's name shows all the time, not only on hover.
var show_all_names := false
## True: the frame rate counter shows at the bottom of the screen.
var show_frame_rate := false
## True: the camera moves when the mouse is at the edge of the window.
var edge_scroll := true
## True: a summary scroll opens after loading from the Load screen.
var load_summary := true
## How big the UI and its text are drawn.
var ui_size := DEFAULT_UI_SIZE
var fullscreen := true
## True: the small map shows in the bottom-right corner.
var minimap := true
var volumes: Dictionary[StringName, float] = DEFAULT_VOLUMES.duplicate()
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
	minimap = not found or bool(file.get_value(SECTION, KEY_MINIMAP, true))
	var saved_size := float(file.get_value(SECTION, KEY_UI_SIZE, DEFAULT_UI_SIZE)) if found else DEFAULT_UI_SIZE
	ui_size = clampf(saved_size, MIN_UI_SIZE, MAX_UI_SIZE)
	fullscreen = not found or bool(file.get_value(SECTION, KEY_FULLSCREEN, true))
	for bus in DEFAULT_VOLUMES:
		var saved := float(file.get_value(SECTION, KEY_VOLUME + bus, DEFAULT_VOLUMES[bus])) if found else DEFAULT_VOLUMES[bus]
		volumes[bus] = clampf(saved, 0.0, 1.0)


## Writes the setting into the file and keeps every other section and key in it.
func save() -> Error:
	var file := ConfigFile.new()
	file.load(_path)
	file.set_value(SECTION, KEY_ALL_NAMES, show_all_names)
	file.set_value(SECTION, KEY_FRAME_RATE, show_frame_rate)
	file.set_value(SECTION, KEY_EDGE_SCROLL, edge_scroll)
	file.set_value(SECTION, KEY_LOAD_SUMMARY, load_summary)
	file.set_value(SECTION, KEY_UI_SIZE, ui_size)
	file.set_value(SECTION, KEY_FULLSCREEN, fullscreen)
	file.set_value(SECTION, KEY_MINIMAP, minimap)
	for bus in volumes:
		file.set_value(SECTION, KEY_VOLUME + bus, volumes[bus])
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


## Changes the setting and saves it.
func set_ui_size(size: float) -> void:
	ui_size = clampf(size, MIN_UI_SIZE, MAX_UI_SIZE)
	save()


## Changes the setting and saves it.
func set_minimap(on: bool) -> void:
	minimap = on
	save()


## Changes the setting and saves it.
func set_fullscreen(on: bool) -> void:
	fullscreen = on
	save()


## Changes the setting and saves it.
func set_volume(bus: StringName, volume: float) -> void:
	volumes[bus] = clampf(volume, 0.0, 1.0)
	save()
