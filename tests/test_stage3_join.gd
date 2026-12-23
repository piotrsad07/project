extends SceneTree
## The places where the "Getting around" parts meet: photo mode hides the box-select marks,
## and the screen edge stays still while a box is dragged.

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var controls: GroupControls = main.group_controls
	for node in controls.routes().get_children():
		_check((node as VisualInstance3D).layers == PhotoMode.OVERLAY_LAYER, "%s is a photo mode mark" % node.name)
	var rig: CameraController = main.get_node("CameraRig")
	_check(rig.edge_held.is_valid() and not rig.edge_held.call(), "The edge is free while no box is dragged")
	print("PASS" if _failures == 0 else "FAILED: %d" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("Failed: " + what)
