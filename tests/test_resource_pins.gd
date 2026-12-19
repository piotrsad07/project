extends SceneTree
## Pinned resources: defaults without a file, toggling saves and emits changed once, loading
## restores, catalog order, unknown ids ignored, other keys of the file kept, no-op when unchanged.
## Run: ..\..\Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_resource_pins.gd

const PATH := "user://test_ui_settings.cfg"

var _failures: int = 0
var _changes: int = 0
var _catalog: ResourceCatalog


func _initialize() -> void:
	_catalog = load("res://data/resource_catalog.tres")
	_cleanup()
	_test_defaults()
	_test_toggle_saves_and_emits()
	_test_no_op_when_unchanged()
	_test_load_restores_in_catalog_order()
	_test_unknown_ids_ignored()
	_test_other_keys_kept()
	_cleanup()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1


func _cleanup() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func _on_changed() -> void:
	_changes += 1


func _make() -> ResourcePins:
	var pins := ResourcePins.new(_catalog, PATH)
	pins.changed.connect(_on_changed)
	_changes = 0
	return pins


func _ids(list: Array[ResourceDef]) -> Array:
	var ids: Array = []
	for res in list:
		ids.append(String(res.id))
	return ids


func _write_file(ids: Array, extra: bool = false) -> void:
	var file := ConfigFile.new()
	file.set_value("pins", "resources", ids)
	if extra:
		file.set_value("other", "volume", 7)
		file.set_value("pins", "layout", "compact")
	file.save(PATH)


func _test_defaults() -> void:
	_cleanup()
	var pins := _make()
	pins.load_or_default()
	var expected: Array = []
	for res in _catalog.resources:
		if res.pinned_by_default:
			expected.append(String(res.id))
	_check(_ids(pins.pinned()) == expected, "with no file the default resources are pinned")
	_check(_changes == 1, "loading emits changed once")
	_check(not FileAccess.file_exists(PATH), "loading defaults does not create a file")


func _test_toggle_saves_and_emits() -> void:
	_cleanup()
	var pins := _make()
	pins.load_or_default()
	var wheat: ResourceDef = _catalog.find(&"wheat")
	_changes = 0
	var before := pins.is_pinned(wheat)
	pins.toggle(wheat)
	_check(pins.is_pinned(wheat) != before, "toggle flips the pin")
	_check(_changes == 1, "toggle emits changed once")
	_check(FileAccess.file_exists(PATH), "toggle saves the file")
	pins.set_pinned(wheat, true)
	_check(pins.is_pinned(wheat), "set_pinned true pins it")
	pins.set_pinned(wheat, false)
	_check(not pins.is_pinned(wheat), "set_pinned false unpins it")


func _test_no_op_when_unchanged() -> void:
	_cleanup()
	var pins := _make()
	pins.load_or_default()
	var wood: ResourceDef = _catalog.find(&"wood")
	pins.set_pinned(wood, true)
	_changes = 0
	pins.set_pinned(wood, true)
	_check(_changes == 0, "setting the same pin again emits nothing")
	_check(not FileAccess.file_exists(PATH), "setting the same pin again saves nothing")


func _test_load_restores_in_catalog_order() -> void:
	_cleanup()
	var first := _make()
	first.load_or_default()
	for res in _catalog.resources:
		first.set_pinned(res, false)
	first.set_pinned(_catalog.find(&"wheat"), true)
	first.set_pinned(_catalog.find(&"wood"), true)
	var second := _make()
	second.load_or_default()
	_check(_ids(second.pinned()) == _ids(first.pinned()), "a new instance restores the saved pins")
	var order: Array = []
	for res in _catalog.resources:
		if res.id == &"wood" or res.id == &"wheat":
			order.append(String(res.id))
	_check(_ids(second.pinned()) == order, "pins come in catalog order")
	_check(second.pinned().size() == 2, "only the saved pins are pinned, not the defaults")


func _test_unknown_ids_ignored() -> void:
	_write_file(["wood", "unobtainium", "stone"])
	var pins := _make()
	pins.load_or_default()
	_check(_ids(pins.pinned()) == ["wood", "stone"], "unknown ids in the file are ignored")


func _test_other_keys_kept() -> void:
	_write_file(["wood"], true)
	var pins := _make()
	pins.load_or_default()
	pins.set_pinned(_catalog.find(&"stone"), true)
	var file := ConfigFile.new()
	file.load(PATH)
	_check(file.get_value("other", "volume", 0) == 7, "other sections of the file are kept")
	_check(file.get_value("pins", "layout", "") == "compact", "other keys in the pins section are kept")
	_check(file.get_value("pins", "resources", []) == ["wood", "stone"], "the pins key is updated")
