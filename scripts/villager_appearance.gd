class_name VillagerAppearance
extends Node3D
## A settler's modular body and gear. equipment_slots.json says which slot each piece fills and
## which body parts it covers; covered parts are made invisible, so they cost nothing to draw.

const MANIFEST_PATH := "res://assets/models/villager/equipment_slots.json"

static var _manifest: Dictionary = {}

## What the settler wears when first shown.
@export var starting_gear: Array[String] = ["cloth_chest", "cloth_shoulders", "cloth_legs", "cloth_boots"]

var _worn: Dictionary = {}  # slot -> piece
var _variants: Dictionary = {}  # slot with variants (hair, beard) -> chosen mesh


static func manifest() -> Dictionary:
	if _manifest.is_empty():
		_manifest = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))
	return _manifest


func _ready() -> void:
	for slot: String in manifest()["variants"]:
		if not _variants.has(slot):
			_variants[slot] = slot
	for piece in starting_gear:
		_worn[manifest()["equipment"][piece]["slot"]] = piece
	_refresh()
	var player := animation_player()
	for animation in player.get_animation_list():
		player.get_animation(animation).loop_mode = Animation.LOOP_LINEAR
	player.play("idle")


## Puts a piece on, in place of whatever filled its slot.
func equip(piece: String) -> void:
	_worn[manifest()["equipment"][piece]["slot"]] = piece
	_refresh()


func unequip(piece: String) -> void:
	var slot: String = manifest()["equipment"][piece]["slot"]
	if _worn.get(slot) == piece:
		_worn.erase(slot)
		_refresh()


func wear_only(pieces: Array[String]) -> void:
	_worn.clear()
	for piece in pieces:
		_worn[manifest()["equipment"][piece]["slot"]] = piece
	_refresh()


func is_worn(piece: String) -> bool:
	return _worn.values().has(piece)


## Picks a hair or beard mesh, for example set_variant("hair", "hair_short").
func set_variant(slot: String, mesh_name: String) -> void:
	_variants[slot] = mesh_name
	_refresh()


## Shows just these meshes, for looking at single parts. The next equip goes back to normal.
func show_parts(mesh_names: Array[String]) -> void:
	for mesh in meshes():
		mesh.visible = mesh_names.has(String(mesh.name))


func meshes() -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for node in $Model.find_children("*", "MeshInstance3D", true, false):
		found.append(node as MeshInstance3D)
	return found


func animation_player() -> AnimationPlayer:
	return $Model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer


## Triangles of the meshes that are drawn, outlines included.
func visible_triangles() -> int:
	var total := 0
	for mesh in meshes():
		if mesh.visible:
			for surface in mesh.mesh.get_surface_count():
				var arrays := mesh.mesh.surface_get_arrays(surface)
				total += int((arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3.0)
	return total


func _refresh() -> void:
	var covered: Array = []
	for piece: String in _worn.values():
		covered.append_array(manifest()["equipment"][piece]["hides_slots"])
	var variants: Dictionary = manifest()["variants"]
	for mesh in meshes():
		var part := String(mesh.name)
		if manifest()["equipment"].has(part):
			mesh.visible = _worn.values().has(part)
			continue
		var slot := part
		for variant_slot: String in variants:
			if variants[variant_slot].has(part):
				slot = variant_slot
		mesh.visible = not covered.has(slot) and _variants.get(slot, slot) == part
