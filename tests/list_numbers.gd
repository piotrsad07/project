extends SceneTree
## Not a test: writes docs/numbers.md, every number in /data with what it is (the `##` comment
## in its def script) and the Inspector field to change. Run it again after changing /data:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/list_numbers.gd

const OUT := "res://docs/numbers.md"

var _comments: Dictionary = {}   # script path -> {field: comment}
var _lines: PackedStringArray = []


func _initialize() -> void:
	_lines.append_array(["# Every number you can tune", "",
			"Made by `tests/list_numbers.gd`; do not edit by hand. In Godot, double-click the file",
			"in FileSystem and change the field in the Inspector. `a > b` means open a, then b."])
	_folder("res://data")
	var file := FileAccess.open(OUT, FileAccess.WRITE)
	file.store_string("\n".join(_lines) + "\n")
	file.close()
	print("wrote %s (%d lines)" % [OUT, _lines.size()])
	quit(0)


func _folder(path: String) -> void:
	var files := Array(DirAccess.get_files_at(path))
	files.sort()
	for file_name: String in files:
		if file_name.get_extension() != "tres":
			continue
		var rows: PackedStringArray = []
		_numbers(load(path.path_join(file_name)), "", rows, [])
		if not rows.is_empty():
			_lines.append_array(["", "## %s" % path.path_join(file_name).trim_prefix("res://"), ""])
			_lines.append_array(rows)
	var folders := Array(DirAccess.get_directories_at(path))
	folders.sort()
	for folder: String in folders:
		_folder(path.path_join(folder))


## The resource's own numbers, then those of the resources stored inside the same file.
func _numbers(resource: Resource, prefix: String, rows: PackedStringArray, seen: Array) -> void:
	if resource == null or resource in seen or resource.get_script() == null:
		return
	seen.append(resource)
	var comments := _comments_of(resource.get_script())
	for property in resource.get_property_list():
		if not (property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and property.usage & PROPERTY_USAGE_STORAGE):
			continue
		var field: String = property.name
		var value: Variant = resource.get(field)
		if value is int or value is float or value is Vector2i or value is Vector2 or value is bool:
			var about: String = comments.get(field, "")
			rows.append("- `%s%s` = %s%s" % [prefix, field, value, "" if about.is_empty() else ": " + about])
		elif value is Resource:
			_inside(value, prefix + field, rows, seen)
		elif value is Array:
			for i in value.size():
				if value[i] is Resource:
					_inside(value[i], "%s%s %d" % [prefix, field, i], rows, seen)
		elif value is Dictionary:
			for key: Variant in value:
				var name: String = key.resource_path.get_file().get_basename() if key is Resource else str(key)
				if value[key] is int or value[key] is float:
					rows.append("- `%s%s > %s` = %s" % [prefix, field, name, value[key]])


func _inside(resource: Resource, label: String, rows: PackedStringArray, seen: Array) -> void:
	# A resource with its own file is listed under that file.
	if resource.resource_path.is_empty() or "::" in resource.resource_path:
		_numbers(resource, label + " > ", rows, seen)


func _comments_of(script: Script) -> Dictionary:
	if _comments.has(script.resource_path):
		return _comments[script.resource_path]
	var result: Dictionary = {}
	var base := script.get_base_script()
	if base != null:
		result.merge(_comments_of(base))
	var pending: PackedStringArray = []
	for line in FileAccess.get_file_as_string(script.resource_path).split("\n"):
		var text := line.strip_edges()
		if text.begins_with("##"):
			pending.append(text.trim_prefix("##").strip_edges())
			continue
		if text.begins_with("@export") and " var " in text:
			var field := text.get_slice(" var ", 1).get_slice(":", 0).get_slice(" ", 0)
			if "##" in text:
				pending.append(text.get_slice("##", 1).strip_edges())
			result[field] = " ".join(pending)
		if not (text.begins_with("@") and not " var " in text):
			pending.clear()
	_comments[script.resource_path] = result
	return result
