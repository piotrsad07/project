extends SceneTree
## Checks the ground colouring view: one view at a time, its colour key, Esc and photo mode.
## Run from the project folder:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_map_overlay.gd

var _failures: int = 0


func _initialize() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var overlay: MapOverlayView = main.map_overlay
	var seen: Array[StringName] = []
	overlay.view_changed.connect(func(id: StringName) -> void: seen.append(id))

	var cells: Dictionary[Vector2i, Color] = {Vector2i(3, 4): Color.RED, Vector2i(4, 4): Color.BLUE}
	var key: Array[Dictionary] = [{"color": Color.RED, "text": "far"}, {"color": Color.BLUE, "text": "near"}]
	overlay.show_view(&"one", cells, key)
	_check(overlay.current_view() == &"one" and overlay.visible, "the view shows")
	_check(overlay.shown_cells().size() == 2, "with its tiles")
	_check(overlay.key_texts() == PackedStringArray(["far", "near"]), "and its key")

	var soil: Dictionary[Vector2i, Color] = {Vector2i(1, 1): Color.GREEN}
	var soil_key: Array[Dictionary] = [{"color": Color.GREEN, "text": "rested"}]
	overlay.show_view(&"two", soil, soil_key)
	_check(overlay.current_view() == &"two" and overlay.shown_cells().size() == 1, "a second view replaces it")
	_check(overlay.key_texts() == PackedStringArray(["rested"]), "with its own key")

	var panel: Control = overlay.find_child("OverlayKey", true, false)
	main.photo_mode.enter()
	_check(not (panel.get_parent() as CanvasLayer).visible, "photo mode hides the key")
	main.photo_mode.leave()

	var escape := InputEventAction.new()
	escape.action = &"pause_menu"
	escape.pressed = true
	root.push_input(escape)
	_check(overlay.current_view() == &"" and not panel.visible, "Esc closes the view")
	_check(seen == [&"one", &"two", &""], "each change is told once")

	print("test_map_overlay: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)
