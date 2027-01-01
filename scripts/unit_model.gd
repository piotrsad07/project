class_name UnitModel
extends Node3D
## The look of a walking unit: a capsule body with a small "nose" box on the front so you
## can see which way it faces. The front is the local -Z side (see Facing).


var _tile_size: float = 1.0
var _armour: Node3D


## Builds the model. `unshaded` gives flat colours (used by the debug tool).
static func create(color: Color, tile_size: float, unshaded: bool = false) -> UnitModel:
	var model := UnitModel.new()
	model._tile_size = tile_size
	model.name = "Model"
	var body := MeshInstance3D.new()
	body.name = "Body"
	var capsule := CapsuleMesh.new()
	capsule.radius = tile_size * 0.2
	capsule.height = tile_size * 0.8
	capsule.material = _material(color, unshaded)
	body.mesh = capsule
	body.position = Vector3(0, capsule.height / 2.0, 0)
	model.add_child(body)
	var nose := MeshInstance3D.new()
	nose.name = "Nose"
	var box := BoxMesh.new()
	box.size = Vector3(tile_size * 0.14, tile_size * 0.14, tile_size * 0.2)
	box.material = _material(color.lightened(0.5), unshaded)
	nose.mesh = box
	nose.position = Vector3(0, capsule.height * 0.7, -capsule.radius)
	model.add_child(nose)
	return model


## Puts armour on the model ({} = takes it off). See CultureDef.look for the keys.
func dress(look: Dictionary) -> void:
	if _armour != null:
		_armour.free()
		_armour = null
	if look.is_empty():
		return
	_armour = Node3D.new()
	_armour.name = "Armour"
	add_child(_armour)
	var color: Color = look["color"]
	var size := _tile_size
	_add_part("Vest", _cylinder(size * 0.23, size * 0.23, size * 0.34), Vector3(0, size * 0.36, 0), color)
	if look["head"] == &"cap":
		var cap := SphereMesh.new()
		cap.radius = size * 0.17
		cap.height = size * 0.17
		cap.is_hemisphere = true
		_add_part("Head", cap, Vector3(0, size * 0.69, 0), color.darkened(0.2))
	elif look["head"] == &"helm":
		_add_part("Head", _cylinder(0.0, size * 0.18, size * 0.3), Vector3(0, size * 0.86, 0), color.lightened(0.25))
	if look["shoulders"]:
		for side: float in [-1.0, 1.0]:
			var fur := SphereMesh.new()
			fur.radius = size * 0.1
			fur.height = size * 0.16
			_add_part("Shoulder%d" % int(side), fur, Vector3(side * size * 0.22, size * 0.53, 0), Color(0.55, 0.42, 0.28))
	if look["sash"]:
		_add_part("Sash", _cylinder(size * 0.245, size * 0.245, size * 0.08), Vector3(0, size * 0.33, 0), Color(0.93, 0.89, 0.72))


func _add_part(part_name: String, mesh: PrimitiveMesh, at: Vector3, color: Color) -> void:
	var part := MeshInstance3D.new()
	part.name = part_name
	mesh.material = _material(color, false)
	part.mesh = mesh
	part.position = at
	_armour.add_child(part)


static func _cylinder(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	return mesh


static func _material(color: Color, unshaded: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if unshaded:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
