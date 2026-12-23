class_name GuideSettings
extends RefCounted
## Which help the player has already seen. Remembered in the settings file for all games
## (the same file as ResourcePins, not in the save files).

const SECTION := "guide"

## The newest version whose What is new was shown or skipped ("" on a first start).
var seen_version := ""
## True once the First steps are finished or hidden.
var first_steps_closed := false
var _path: String


func _init(settings_path: String = ResourcePins.DEFAULT_PATH) -> void:
	_path = settings_path


func load_or_default() -> void:
	var file := ConfigFile.new()
	var found := file.load(_path) == OK
	seen_version = str(file.get_value(SECTION, "seen_version", "")) if found else ""
	first_steps_closed = found and bool(file.get_value(SECTION, "first_steps_closed", false))


## Writes the settings into the file and keeps every other section and key in it.
func save() -> Error:
	var file := ConfigFile.new()
	file.load(_path)
	file.set_value(SECTION, "seen_version", seen_version)
	file.set_value(SECTION, "first_steps_closed", first_steps_closed)
	return file.save(_path)
