class_name UnitModel
extends Node3D
## The look of a walking unit: a capsule body with a small "nose" box on the front so you
## can see which way it faces. The front is the local -Z side (see Facing).


## Builds the model. `unshaded` gives flat colours (used by the debug tool).
static func create(color: Color, tile_size: float, unshaded: bool = false) -> UnitModel:
	var model := UnitModel.new()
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


static func _material(color: Color, unshaded: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if unshaded:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
