class_name LayoutBook
extends RefCounted
## The player's saved layouts, in one file of their own so every village can use them.

var path: String
var layouts: Array[Dictionary] = []


func _init(file_path: String = "user://layouts.json") -> void:
	path = file_path
	_read()


## Gives it the first free "Layout N" name, keeps it and writes the file.
func add(layout: Dictionary) -> String:
	var number := 1
	while layouts.any(func(other: Dictionary) -> bool: return other["name"] == "Layout %d" % number):
		number += 1
	layout["name"] = "Layout %d" % number
	layouts.append(layout)
	_write()
	return layout["name"]


func remove(layout_name: String) -> void:
	layouts.assign(layouts.filter(func(other: Dictionary) -> bool: return other["name"] != layout_name))
	_write()


func find(layout_name: String) -> Dictionary:
	for layout in layouts:
		if layout["name"] == layout_name:
			return layout
	return {}


func _read() -> void:
	if not FileAccess.file_exists(path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Array:
		push_warning("Layouts file is damaged: %s" % path)
		# Kept aside, so the next save doesn't wipe it.
		DirAccess.rename_absolute(path, path + ".bad")
		return
	for entry: Variant in data:
		if _is_layout(entry):
			layouts.append(entry)


static func _is_layout(entry: Variant) -> bool:
	if not (entry is Dictionary and entry.get("name") is String and entry.get("buildings") is Array
			and entry.get("roads") is Array):
		return false
	return entry["buildings"].all(func(item: Variant) -> bool:
			return item is Dictionary and item.has_all(["type", "x", "y", "rotation"])) \
		and entry["roads"].all(func(item: Variant) -> bool:
			return item is Dictionary and item.has_all(["road", "x", "y"]))


func _write() -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("Can't write %s" % path)
		return
	file.store_string(JSON.stringify(layouts))
