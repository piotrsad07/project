class_name BuildingModel
extends Node3D
## The look of a building: its type's 3D model, or without one a placeholder box plus a dark
## strip marking its door. Built unrotated; the door is where the type's entrance_offset says (south side for all the
## current buildings). Turn it with set_rotation_degrees_cw().

const FRONT_COLOR := Color(0.15, 0.1, 0.08)
const GAP := 0.2


## Makes a model for a building type. Pass a material to use it for the body
## (e.g. the see-through preview material); otherwise the type's colour is used.
static func create(type: BuildingDef, tile_size: float, body_material: StandardMaterial3D = null) -> BuildingModel:
	var model := BuildingModel.new()
	var size := Vector3(type.footprint.x * tile_size - GAP, type.height, type.footprint.y * tile_size - GAP)
	if type.model != null:
		model._add_scene(type.model, body_material)
		return model
	var material := body_material if body_material != null else _solid(type.color)
	if type.model_shape == BuildingDef.ModelShape.LOGS:
		_add_logs(model, size, material)
		return model
	if type.model_shape == BuildingDef.ModelShape.WELL:
		_add_well(model, size, material)
		return model
	if type.model_shape == BuildingDef.ModelShape.LAMP:
		model.add_child(_box(Vector3(0.14, size.y, 0.14), Vector3(0, size.y / 2.0, 0), material))
		model.add_child(_box(Vector3(0.3, 0.22, 0.3), Vector3(0, size.y + 0.1, 0), material))
		return model
	if type.model_shape == BuildingDef.ModelShape.PALISADE:
		_add_palisade(model, size, tile_size, material)
		return model
	if type.model_shape == BuildingDef.ModelShape.GATE:
		for side: float in [-1.0, 1.0]:
			model.add_child(_box(Vector3(0.3, size.y, 0.45), Vector3(side * (tile_size / 2.0 - 0.15), size.y / 2.0, 0), material))
		model.add_child(_box(Vector3(tile_size, 0.3, 0.35), Vector3(0, size.y - 0.15, 0), material))
		return model
	model.add_child(_box(size, Vector3(0, size.y / 2.0, 0), material))
	var front_color := FRONT_COLOR
	if body_material != null:
		front_color.a = 0.6
	var door := _door(type, size, tile_size, _solid(front_color))
	door.name = "Door"
	model.add_child(door)
	if body_material != null:
		for child in model.get_children():
			(child as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return model


## Paints the door, or both leaves of a double one (logs, wells and the like have none).
func paint_door(color: Color) -> void:
	for door: MeshInstance3D in find_children("Door*", "MeshInstance3D", true, false):
		if not _is_outline(door):
			var material := door.get_active_material(0).duplicate() as StandardMaterial3D
			material.albedo_color = color
			door.material_override = material


## A model file: its outlines cast no shadow. With a preview material it is drawn all in that
## material, without outlines.
func _add_scene(scene: PackedScene, body_material: StandardMaterial3D) -> void:
	var root := scene.instantiate()
	add_child(root)
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var outline := _is_outline(mesh)
		if outline or body_material != null:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if body_material != null:
			mesh.visible = not outline
			mesh.material_override = body_material


static func _is_outline(mesh: MeshInstance3D) -> bool:
	return String(mesh.name).ends_with("_outline")


## Turns the model clockwise as seen from above (0, 90, 180 or 270).
func set_rotation_degrees_cw(degrees: int) -> void:
	rotation.y = -deg_to_rad(degrees)


## The dark strip on the door: on the face the entrance is on, over the door tile.
static func _door(type: BuildingDef, body_size: Vector3, tile_size: float, material: StandardMaterial3D) -> MeshInstance3D:
	var direction := type.door_direction()
	var cell := type.door_cell()
	var width := tile_size * 0.5
	var height := body_size.y * 0.6
	var centre_x := (cell.x + 0.5 - type.footprint.x / 2.0) * tile_size
	var centre_z := (cell.y + 0.5 - type.footprint.y / 2.0) * tile_size
	var strip := Vector3(width, height, 0.1) if direction.y != 0 else Vector3(0.1, height, width)
	var place := Vector3(centre_x, height / 2.0, centre_z)
	if direction.y != 0:
		place.z = direction.y * (body_size.z / 2.0 + 0.05)
	else:
		place.x = direction.x * (body_size.x / 2.0 + 0.05)
	return _box(strip, place, material)


## A row of stakes running west to east across the whole tile.
static func _add_palisade(model: BuildingModel, size: Vector3, tile_size: float, material: StandardMaterial3D) -> void:
	for i in 4:
		var x := (i + 0.5) * tile_size / 4.0 - tile_size / 2.0
		model.add_child(_box(Vector3(tile_size / 4.0 - 0.02, size.y - 0.15 * (i % 2), 0.3),
				Vector3(x, (size.y - 0.15 * (i % 2)) / 2.0, 0), material))


## A log pile: two logs lying side by side and one on top, along the X axis.
static func _add_logs(model: BuildingModel, size: Vector3, material: StandardMaterial3D) -> void:
	var radius := size.y / 2.0
	var places := [Vector3(0, radius, -radius), Vector3(0, radius, radius), Vector3(0, radius * 2.7, 0)]
	for i in places.size():
		var log_mesh := CylinderMesh.new()
		log_mesh.top_radius = radius
		log_mesh.bottom_radius = radius
		log_mesh.height = size.x
		log_mesh.material = material
		var log_instance := MeshInstance3D.new()
		log_instance.name = "Log%d" % i
		log_instance.mesh = log_mesh
		log_instance.position = places[i]
		log_instance.rotation = Vector3(0, 0, PI / 2.0)   # lying down
		model.add_child(log_instance)


## A well: a low stone ring with dark water inside.
static func _add_well(model: BuildingModel, size: Vector3, material: StandardMaterial3D) -> void:
	for ring: Array in [[size.x * 0.45, size.y, material], [size.x * 0.32, size.y + 0.02, _solid(Color(0.1, 0.25, 0.5))]]:
		var mesh := CylinderMesh.new()
		mesh.top_radius = ring[0]
		mesh.bottom_radius = ring[0]
		mesh.height = ring[1]
		mesh.material = ring[2]
		var instance := MeshInstance3D.new()
		instance.mesh = mesh
		instance.position = Vector3(0, ring[1] / 2.0, 0)
		model.add_child(instance)


static func _box(size: Vector3, local_position: Vector3, material: StandardMaterial3D) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = local_position
	return instance


static func _solid(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material
