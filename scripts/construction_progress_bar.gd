class_name ConstructionProgressBar
extends Node3D
## A small bar floating above a construction site. Amber while materials are being
## delivered (share delivered), green while a builder works (share of build time done).
## Blue instead on the site to be built first, grey while paused.

const WIDTH := 1.2
const HEIGHT := 0.15
const DEPTH := 0.05
const BACK_COLOR := Color(0.1, 0.1, 0.1)
const DELIVERY_COLOR := Color(0.95, 0.7, 0.2)
const BUILD_COLOR := Color(0.3, 0.85, 0.3)
const FIRST_COLOR := Color(0.3, 0.6, 1.0)
const PAUSED_COLOR := Color(0.55, 0.55, 0.55)
## Smallest fill width (as a scale), used for an empty bar.
const MIN_SCALE := 0.001

var _fill: MeshInstance3D
var _fill_material: StandardMaterial3D


func _init() -> void:
	add_child(_box(Vector3(WIDTH, HEIGHT, DEPTH), _material(BACK_COLOR)))
	_fill_material = _material(DELIVERY_COLOR)
	_fill = _box(Vector3(WIDTH, HEIGHT * 0.8, DEPTH * 1.5), _fill_material)
	add_child(_fill)
	show_progress(0.0, false)


## ratio: 0.0 to 1.0. building: true once all materials are in (the bar turns green).
func show_progress(ratio: float, building: bool) -> void:
	var r := clampf(ratio, 0.0, 1.0)
	_fill.scale.x = maxf(r, MIN_SCALE)   # a scale of exactly 0 is not allowed in 3D
	_fill.position.x = -WIDTH * (1.0 - r) / 2.0
	_fill_material.albedo_color = BUILD_COLOR if building else DELIVERY_COLOR


## Reads the site and shows the right stage.
func show_site(site: ConstructionSite) -> void:
	if site.has_all_materials():
		show_progress(site.build_ratio(), true)
	else:
		show_progress(site.delivery_ratio(), false)
	if site.paused:
		_fill_material.albedo_color = PAUSED_COLOR
	elif site.build_first:
		_fill_material.albedo_color = FIRST_COLOR


## The fill colour now (for tests).
func fill_color() -> Color:
	return _fill_material.albedo_color


## Current fill, 0.0 to 1.0 (for tests).
func fill_ratio() -> float:
	return _fill.scale.x if _fill.scale.x > MIN_SCALE * 2.0 else 0.0


static func _box(size: Vector3, material: StandardMaterial3D) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	PhotoMode.mark_overlay(instance)
	instance.mesh = mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
