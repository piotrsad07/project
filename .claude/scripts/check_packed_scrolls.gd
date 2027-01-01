extends SceneTree
## Runs inside the PACKED game: opens every parchment scroll in Main and measures it. A scene
## export can lose a scroll's size while the editor still shows it fine. Used by build_friends.sh:
##   godot --headless --main-pack <exe or pck> -s <full path to this file>
## Sizes only: it can't tell how a scroll looks.

const BASE_SCRIPT := "res://ui/parchment_scroll.gd"
const BASE_SCENE := "res://ui/ParchmentScroll.tscn"
## The sheet is the scroll minus a margin on each side; much narrower means squashed.
const MIN_SHEET_SHARE := 0.8

var _failures: int = 0


func _initialize() -> void:
	root.size = Vector2i(1440, 810)
	var expected := _scroll_scenes("res://ui")
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	# Collected first: opening one scroll can rebuild (free) other controls.
	var scrolls: Array[Node] = main.find_children("*", "Control", true, false).filter(_is_scroll)
	for scene_path: String in expected:
		if not scrolls.any(func(n: Node) -> bool: return n.scene_file_path == scene_path):
			_fail("%s is not in the Main scene, so it could not be opened" % scene_path)
	if scrolls.is_empty():
		_fail("no scrolls found at all")
	# The game closes the raid forecast by itself when there is no raid: stand still meanwhile.
	main.process_mode = Node.PROCESS_MODE_DISABLED
	for scroll: Control in scrolls:
		await _check(scroll)
	if _failures == 0:
		print("SCROLL CHECK PASSED: %d scrolls" % scrolls.size())
	else:
		print("SCROLL CHECK FAILED: %d problem(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(scroll: Control) -> void:
	scroll.call("open")
	await process_frame
	await process_frame
	if not scroll.visible:
		_fail("%s did not open" % scroll.name)
		return
	scroll.call("finish_animation")
	var sheet: Control = scroll.get_node("%Sheet")
	var sizes := "%s: scroll %d wide, sheet %d x %d" % [scroll.name, scroll.size.x, sheet.size.x, sheet.size.y]
	var fits := sheet.size.x <= scroll.size.x and sheet.size.x >= scroll.size.x * MIN_SHEET_SHARE
	if scroll.size.x > 0.0 and sheet.size.y > 0.0 and fits:
		print("  ok      " + sizes)
	else:
		_fail("squashed, " + sizes)
	scroll.call("close")
	await process_frame


func _fail(message: String) -> void:
	_failures += 1
	print("  FAILED  " + message)


func _is_scroll(node: Node) -> bool:
	var script := node.get_script() as Script
	while script != null:
		if script.resource_path == BASE_SCRIPT:
			return true
		script = script.get_base_script()
	return false


## Every scene under `folder` whose root is a parchment scroll (the empty base scene aside).
func _scroll_scenes(folder: String) -> Array[String]:
	var found: Array[String] = []
	for sub: String in DirAccess.get_directories_at(folder):
		found.append_array(_scroll_scenes(folder.path_join(sub)))
	for file: String in DirAccess.get_files_at(folder):
		var path := folder.path_join(file.trim_suffix(".remap"))
		if path.get_extension() != "tscn" or path == BASE_SCENE:
			continue
		var node: Node = (load(path) as PackedScene).instantiate()
		if _is_scroll(node):
			found.append(path)
		node.free()
	return found
