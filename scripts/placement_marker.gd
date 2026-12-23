class_name PlacementMarker
extends Node3D
## Part of the placement preview: a tint on the tile in front of the door (green if it can be
## reached, red with a cross if not) and a line of text floating above it.

const ALPHA := 0.65
## Above the work radius tint, so the two don't flicker.
const LIFT := 0.06
const TEXT_HEIGHT := 4.0

var _map_view: MapView
var _tile: MeshInstance3D
var _material: StandardMaterial3D
var _label: FloatingLabel
var _cross: Node3D


func setup(map_view: MapView) -> void:
	_map_view = map_view
	var t := map_view.settings.tile_size
	var plane := PlaneMesh.new()
	plane.size = Vector2(t * 0.7, t * 0.7)
	_material = StandardMaterial3D.new()
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plane.material = _material
	_tile = MeshInstance3D.new()
	_tile.mesh = plane
	_tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_tile)
	_label = FloatingLabel.new()
	add_child(_label)
	_cross = _make_cross(t)
	add_child(_cross)
	hide_marker()


## Marks this door tile and writes the text above it.
func show_at(door: Vector2i, reachable: bool, message: String) -> void:
	var tint := UiPalette.GOOD if reachable else UiPalette.BAD
	tint.a = ALPHA
	_material.albedo_color = tint
	_tile.transform = _map_view.ground_transform(door).translated(Vector3(0, LIFT, 0))
	_label.position = _tile.position + Vector3(0, TEXT_HEIGHT, 0)
	_label.text = message
	_cross.position = _tile.position + Vector3(0, LIFT, 0)
	_cross.visible = not reachable
	visible = true


func hide_marker() -> void:
	visible = false


## True if the door tile is crossed out. Used by tests.
func crossed() -> bool:
	return visible and _cross.visible


## The text shown ("" when hidden). Used by tests.
func text() -> String:
	return _label.text if visible else ""


## The door tile's colour. Used by tests.
func colour() -> Color:
	return _material.albedo_color


## Two dark bars in an X over the door tile.
func _make_cross(tile_size: float) -> Node3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.15, 0.0, 0.0)
	var bar := BoxMesh.new()
	bar.size = Vector3(tile_size * 0.85, 0.05, tile_size * 0.12)
	bar.material = material
	var cross := Node3D.new()
	for angle: float in [45.0, -45.0]:
		var half := MeshInstance3D.new()
		half.mesh = bar
		half.rotation_degrees.y = angle
		half.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cross.add_child(half)
	return cross
