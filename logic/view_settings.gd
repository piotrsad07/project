class_name ViewSettings
extends RefCounted
## What the player likes to see on screen. Remembered in the settings file for all games
## (the same file as ResourcePins, not in the save files).

const SECTION := "view"
const KEY_ALL_NAMES := "show_all_names"

## True: every settler's name shows all the time, not only on hover.
var show_all_names := false
var _path: String


func _init(settings_path: String = ResourcePins.DEFAULT_PATH) -> void:
	_path = settings_path


## Reads the settings file. A missing file or key gives the default (off).
func load_or_default() -> void:
	var file := ConfigFile.new()
	show_all_names = file.load(_path) == OK and bool(file.get_value(SECTION, KEY_ALL_NAMES, false))


## Writes the setting into the file and keeps every other section and key in it.
func save() -> Error:
	var file := ConfigFile.new()
	file.load(_path)
	file.set_value(SECTION, KEY_ALL_NAMES, show_all_names)
	return file.save(_path)


## Changes the setting and saves it.
func set_show_all_names(on: bool) -> void:
	show_all_names = on
	save()
