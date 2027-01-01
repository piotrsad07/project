extends SceneTree
## Village name and banner: New game hands them over, the crest and save list show them, a save
## keeps them, and odd or old data gives the usual ones.
## Run: bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_village_identity.gd

const SLOT := "zz_identity_test"

var _failures: int = 0


func _initialize() -> void:
	var old := VillageIdentity.from_dictionary(null)
	_check(old.village_name == "Thornvale" and old.cloth == 0, "an old save is Thornvale with the usual banner")
	var odd := VillageIdentity.from_dictionary({"name": "  A\nvery long village name ", "cloth": 1e12, "trim": "x"})
	_check(odd.village_name.length() <= VillageIdentity.MAX_NAME_LENGTH and odd.trim == 0, "odd data is cleaned")

	var menu: PauseMenu = load("res://ui/PauseMenu.tscn").instantiate()
	menu.on_title = true
	root.add_child(menu)
	await process_frame
	var handed: Array[VillageIdentity] = []
	menu.new_game_requested.connect(func(_seed: int, _start: StartSettings, _difficulty: DifficultyDef,
			identity: VillageIdentity) -> void: handed.append(identity))
	menu.show_new_game()
	(menu.find_child("VillageName", true, false) as LineEdit).text = "Ashby"
	menu.change_banner(&"cloth", VillageBanner.CHOICES.cloths.size())
	menu.request_new_game("1")
	_check(handed.size() == 1 and handed[0].village_name == "Ashby" and handed[0].cloth == 1, "New game hands them over")
	menu.free()

	Main.pending_identity = handed[0]
	var main: Main = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var crest := main.hud_banners.find_child("Crest", true, false)
	_check(crest.find_children("*", "Label", true, false).any(func(label: Label) -> bool: return label.text == "Ashby"),
			"the crest shows the name")
	main.saves.save_to_slot(SLOT, "Identity test")
	var session := SaveLoadService.load_slot(main.saves.make_save_context(), SLOT)
	_check(session != null and session.state.identity.village_name == "Ashby" and session.state.identity.cloth == 1,
			"a save keeps them")
	var entry: Dictionary = SaveSlots.list().filter(func(e: Dictionary) -> bool: return e["slot"] == SLOT)[0]
	_check(entry["village"].village_name == "Ashby", "the save list knows the name")
	SaveSlots.delete(SLOT)
	main.free()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1
