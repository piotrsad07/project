class_name StoresView
extends RefCounted
## How the player likes the Stores scroll: the sort order and the hidden goods. Remembered in
## the settings file for all games (like the pins), never in a save.

signal changed

enum Sort { USUAL, MOST, NAME, FULLEST }

const SECTION := "stores"

var sort_mode: Sort = Sort.USUAL
var _path: String
## Hidden ids (StringName -> true).
var _hidden: Dictionary = {}


func _init(settings_path: String = ResourcePins.DEFAULT_PATH) -> void:
	_path = settings_path


func load_or_default() -> void:
	_hidden.clear()
	sort_mode = Sort.USUAL
	var file := ConfigFile.new()
	if file.load(_path) == OK:
		var saved: Variant = file.get_value(SECTION, "sort", 0)
		if saved is int and saved >= 0 and saved < Sort.size():
			sort_mode = saved as Sort
		var ids: Variant = file.get_value(SECTION, "hidden", [])
		if ids is Array:
			for id in ids:
				_hidden[StringName(str(id))] = true
	changed.emit()


## Writes into the file and keeps every other section in it.
func save() -> Error:
	var file := ConfigFile.new()
	file.load(_path)
	var ids: Array[String] = []
	for id: StringName in _hidden:
		ids.append(String(id))
	file.set_value(SECTION, "sort", int(sort_mode))
	file.set_value(SECTION, "hidden", ids)
	return file.save(_path)


func next_sort() -> void:
	sort_mode = ((sort_mode + 1) % Sort.size()) as Sort
	save()
	changed.emit()


func is_hidden(resource: ResourceDef) -> bool:
	return _hidden.has(resource.id)


func set_hidden(resource: ResourceDef, hide: bool) -> void:
	if is_hidden(resource) == hide:
		return
	if hide:
		_hidden[resource.id] = true
	else:
		_hidden.erase(resource.id)
	save()
	changed.emit()


func hidden_count(catalog: ResourceCatalog) -> int:
	return catalog.resources.filter(is_hidden).size()


## The goods in the chosen order. Equal goods keep the catalog order.
func sorted(catalog: ResourceCatalog, stockpile: StockpileService) -> Array[ResourceDef]:
	var result: Array[ResourceDef] = catalog.resources.duplicate()
	var place := {}
	for i in result.size():
		place[result[i]] = i
	if sort_mode == Sort.USUAL:
		return result
	result.sort_custom(func(a: ResourceDef, b: ResourceDef) -> bool:
		var first: Variant = _sort_key(a, stockpile)
		var second: Variant = _sort_key(b, stockpile)
		return place[a] < place[b] if first == second else first < second)
	return result


## Smaller comes first.
func _sort_key(resource: ResourceDef, stockpile: StockpileService) -> Variant:
	match sort_mode:
		Sort.MOST:
			return -stockpile.total(resource)
		Sort.NAME:
			return resource.display_name.to_lower()
	return -stockpile.fullness_percent(resource)
