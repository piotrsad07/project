extends SceneTree
## The villager's gear shows and hides the right meshes, as equipment_slots.json says.
## Run: godot --headless -s res://tests/test_villager_appearance.gd

var _failed := false


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var villager: VillagerAppearance = load("res://scenes/villager_appearance.tscn").instantiate()
	root.add_child(villager)
	var shown := {}
	for mesh in villager.meshes():
		shown[String(mesh.name)] = mesh
	var data := VillagerAppearance.manifest()
	for part: String in data["body_slots"] + data["equipment"].keys():
		_check(shown.has(part), "the model has a mesh called " + part)
	for slot: String in data["variants"]:
		for part: String in data["variants"][slot]:
			_check(shown.has(part), "the model has a mesh called " + part)
	if _failed:
		_finish()
		return
	_check(shown["cloth_chest"].visible and not shown["body_torso"].visible, "starts dressed, torso hidden")
	_check(shown["body_arms_upper"].visible, "short work sleeves leave the arms")
	_check(not shown["weapon_hand_R"].visible and not shown["hair_short"].visible, "no axe, one hair")
	villager.equip("iron_chest")
	_check(shown["iron_chest"].visible and not shown["cloth_chest"].visible, "one piece per slot")
	villager.unequip("iron_chest")
	_check(shown["body_torso"].visible, "taking armour off shows the body again")
	villager.equip("iron_helmet")
	villager.set_variant("hair", "hair_short")
	_check(not shown["hair"].visible and not shown["hair_short"].visible, "a helmet hides either hair")
	_check(shown["beard"].visible, "an open helmet keeps the beard")
	villager.unequip("iron_helmet")
	_check(shown["hair_short"].visible and not shown["hair"].visible, "the chosen hair returns")
	var bare: Array[String] = []
	var dressed := villager.visible_triangles()
	villager.wear_only(bare)
	_check(villager.visible_triangles() > 0 and villager.visible_triangles() != dressed, "triangles follow the gear")
	for animation in ["idle", "walk", "chop"]:
		_check(villager.animation_player().has_animation(animation), "has the " + animation + " movement")
	var gallery: Node = load("res://scenes/debug/model_gallery.tscn").instantiate()
	root.add_child(gallery)
	_check(gallery.get_child_count() > 20, "the gallery builds itself")
	_finish()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed = true
		print("failed: " + what)


func _finish() -> void:
	print("FAIL" if _failed else "PASS")
	quit(1 if _failed else 0)
