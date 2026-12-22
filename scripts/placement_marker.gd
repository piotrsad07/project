class_name PlacementMarker
extends Node3D
## Part of the placement preview: a tint on the tile in front of the door (green if it can be
## reached, red if not) and a line of text floating above it.

const ALPHA := 0.65
## Above the work radius tint, so the two don't flicker.
const LIFT := 0.06
const TEXT_HEIGHT := 4.0

var _map_view: MapView
var _tile: MeshInstance3D
var _material: StandardMaterial3D
var _label: Label3D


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
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.render_priority = 10   # above the settlers' name tags
	_label.outline_render_priority = 9
	_label.fixed_size = true
	_label.pixel_size = 0.001
	_label.font_size = 34
	_label.outline_size = 8
	_label.modulate = UiPalette.LIGHT_TEXT
	_label.outline_modulate = UiPalette.CLOTH
	add_child(_label)
	hide_marker()


## Marks this door tile and writes the text above it.
func show_at(door: Vector2i, reachable: bool, text: String) -> void:
	var colour := UiPalette.GOOD if reachable else UiPalette.BAD
	colour.a = ALPHA
	_material.albedo_color = colour
	_tile.transform = _map_view.ground_transform(door).translated(Vector3(0, LIFT, 0))
	_label.position = _tile.position + Vector3(0, TEXT_HEIGHT, 0)
	_label.text = text
	visible = true


func hide_marker() -> void:
	visible = false


## The text shown ("" when hidden). Used by tests.
func text() -> String:
	return _label.text if visible else ""


## The door tile's colour. Used by tests.
func colour() -> Color:
	return _material.albedo_color
