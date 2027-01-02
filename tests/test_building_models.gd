extends SceneTree
## Every building model loads, stays on its tiles, has a door the people fit through on the
## south side, and its outline casts no shadow.
## Run: godot --headless -s res://tests/test_building_models.gd

const TILE := 1.5

var _failed := false


func _init() -> void:
	var catalog: BuildingCatalog = load("res://data/building_catalog.tres")
	for type in catalog.buildings:
		if type.model != null:
			_check_model(type)
	var stand_in: BuildingDef = load("res://data/buildings/house.tres").duplicate()
	stand_in.model = _stand_in_scene()
	_check_model(stand_in)   # so the loading is checked even with no model file wired in
	var box: BuildingDef = load("res://data/buildings/house.tres").duplicate()
	box.model = null
	var plain := BuildingModel.create(box, TILE)
	_check(plain.get_node_or_null(^"Door") != null, "without a model the box and its door strip are used")
	plain.paint_door(Color.RED)
	_check((plain.get_node(^"Door") as MeshInstance3D).material_override.albedo_color == Color.RED, "box door painted")
	plain.free()
	print("FAIL" if _failed else "PASS")
	quit(1 if _failed else 0)


func _check_model(type: BuildingDef) -> void:
	var model := BuildingModel.create(type, TILE)
	var half := Vector2(type.footprint) * TILE / 2.0 + Vector2(0.08, 0.08)
	var door := AABB()
	var has_door := false
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var bounds := _bounds(model, mesh)
		_check(bounds.position.x >= -half.x and bounds.end.x <= half.x
				and bounds.position.z >= -half.y and bounds.end.z <= half.y,
				"%s: %s stays on its tiles" % [type.id, mesh.name])
		if String(mesh.name).ends_with("_outline"):
			_check(mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s: no outline shadow" % type.id)
		elif String(mesh.name).begins_with("Door"):
			door = door.merge(bounds) if has_door else bounds
			has_door = true
	_check(has_door, "%s has a door" % type.id)
	_check(door.get_center().z > 0.0, "%s: door on the south side" % type.id)
	_check(door.size.y >= 1.4 and door.size.x >= 0.85, "%s: door big enough %s" % [type.id, door.size])
	model.paint_door(Color.RED)
	var ghost := BuildingModel.create(type, TILE, StandardMaterial3D.new())
	for mesh: MeshInstance3D in ghost.find_children("*", "MeshInstance3D", true, false):
		_check(mesh.material_override != null, "%s: preview uses its material" % type.id)
		_check(mesh.visible != String(mesh.name).ends_with("_outline"), "%s: preview has no outline" % type.id)
	model.free()
	ghost.free()


## A door and its outline, named as in the model files.
func _stand_in_scene() -> PackedScene:
	var root_node := Node3D.new()
	for part_name: String in ["Door", "Door_outline"]:
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.9, 1.45, 0.05)
		mesh.material = StandardMaterial3D.new()
		var instance := MeshInstance3D.new()
		instance.name = part_name
		instance.mesh = mesh
		instance.position = Vector3(0, 0.72, 0.6)
		root_node.add_child(instance)
		instance.owner = root_node
	var scene := PackedScene.new()
	scene.pack(root_node)
	root_node.free()
	return scene


## Bounds of a mesh as seen from the building model (no scene tree needed).
func _bounds(model: Node3D, mesh: MeshInstance3D) -> AABB:
	var place := mesh.transform
	var node := mesh.get_parent() as Node3D
	while node != model:
		place = node.transform * place
		node = node.get_parent() as Node3D
	return place * mesh.mesh.get_aabb()


func _check(passed: bool, what: String) -> void:
	if not passed:
		_failed = true
		printerr("FAIL: ", what)
