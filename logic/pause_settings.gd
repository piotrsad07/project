class_name PauseSettings
extends RefCounted
## What pauses the game and whether nights run faster. Remembered in the settings file for all
## games (the same file as ResourcePins, not in the save files).

const SECTION := "pause"
const KEY_EVENTS := "events"
const KEY_FAST_NIGHTS := "faster_nights"

## The ticked message log kinds (see GameClockDef.pause_events).
var events: Array[StringName] = []
var faster_nights := false
var _path: String


func _init(settings_path: String = ResourcePins.DEFAULT_PATH) -> void:
	_path = settings_path


## Reads the settings file. A missing file or key means nothing is ticked.
func load_or_default() -> void:
	var file := ConfigFile.new()
	var found := file.load(_path) == OK
	events.clear()
	faster_nights = found and bool(file.get_value(SECTION, KEY_FAST_NIGHTS, false))
	var saved: Variant = file.get_value(SECTION, KEY_EVENTS, []) if found else []
	if saved is Array:
		for id: Variant in saved:
			events.append(StringName(str(id)))


## Writes the settings into the file and keeps every other section and key in it.
func save() -> Error:
	var file := ConfigFile.new()
	file.load(_path)
	file.set_value(SECTION, KEY_EVENTS, events.map(func(id: StringName) -> String: return String(id)))
	file.set_value(SECTION, KEY_FAST_NIGHTS, faster_nights)
	return file.save(_path)


func set_event(id: StringName, on: bool) -> void:
	events.erase(id)
	if on:
		events.append(id)
	save()


func set_faster_nights(on: bool) -> void:
	faster_nights = on
	save()
