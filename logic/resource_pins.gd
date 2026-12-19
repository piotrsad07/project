class_name ResourcePins
extends RefCounted
## Which resources the player pinned to the corner of the screen. Remembered in a settings
## file for all games. Without a file, the resources with `pinned_by_default` are pinned.

signal changed

const DEFAULT_PATH := "user://ui_settings.cfg"
const SECTION := "pins"
const KEY := "resources"

var _catalog: ResourceCatalog
var _path: String
## Pinned ids (StringName -> true).
var _ids: Dictionary = {}


func _init(catalog: ResourceCatalog, settings_path: String = DEFAULT_PATH) -> void:
	_catalog = catalog
	_path = settings_path
	_ids = _default_ids()


## Reads the settings file. A missing file or key gives the default pins. Emits changed.
func load_or_default() -> void:
	_ids = _default_ids()
	var file := ConfigFile.new()
	if file.load(_path) == OK and file.has_section_key(SECTION, KEY):
		_ids = _ids_from_file(file.get_value(SECTION, KEY, []))
	changed.emit()


## Writes the pins into the file and keeps every other section and key in it.
func save() -> Error:
	var file := ConfigFile.new()
	file.load(_path)
	var list: Array[String] = []
	for res in pinned():
		list.append(String(res.id))
	file.set_value(SECTION, KEY, list)
	return file.save(_path)


func is_pinned(res: ResourceDef) -> bool:
	return res != null and _ids.has(res.id)


## Pins or unpins. Does nothing if nothing changes; otherwise saves and emits changed.
func set_pinned(res: ResourceDef, pin: bool) -> void:
	if res == null or _catalog.find(res.id) == null or is_pinned(res) == pin:
		return
	if pin:
		_ids[res.id] = true
	else:
		_ids.erase(res.id)
	save()
	changed.emit()


func toggle(res: ResourceDef) -> void:
	set_pinned(res, not is_pinned(res))


## The pinned resources in catalog order.
func pinned() -> Array[ResourceDef]:
	var result: Array[ResourceDef] = []
	for res in _catalog.resources:
		if _ids.has(res.id):
			result.append(res)
	return result


func _default_ids() -> Dictionary:
	var ids: Dictionary = {}
	for res in _catalog.resources:
		if res.pinned_by_default:
			ids[res.id] = true
	return ids


func _ids_from_file(value: Variant) -> Dictionary:
	var ids: Dictionary = {}
	if not value is Array:
		return ids
	for entry in value:
		var id := StringName(str(entry))
		if _catalog.find(id) != null:
			ids[id] = true
	return ids
