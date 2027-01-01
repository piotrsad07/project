extends SceneTree
## Difficulty: starting goods, hunger and raids follow it, and a save keeps it.
## Run: bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_difficulty.gd

const SLOT := "zz_difficulty_test"

var _failures: int = 0


func _initialize() -> void:
	var catalog := SaveLoadService.DIFFICULTIES
	var usual := await _village(catalog.usual)
	var goods := _goods(usual)
	_check(usual.game_state.difficulty.id == &"normal" and usual.hunger_system.difficulty == 1.0, "Normal changes nothing")
	usual.free()

	var hard := await _village(catalog.find(&"hard"))
	_check(_goods(hard) < goods, "Hard starts with fewer goods (%d, usual %d)" % [_goods(hard), goods])
	_check(is_equal_approx(hard.hunger_system.difficulty, 1.2), "Hard is hungrier")
	var raids: RaidSystem = hard.worker_system.raids
	var size := raids.start_raid("the hills", 3).kinds.size()
	_check(size == 4, "Hard raids bring one more (%d)" % size)
	hard.saves.save_to_slot(SLOT, "Difficulty test")
	var session := SaveLoadService.load_slot(hard.saves.make_save_context(), SLOT)
	_check(session != null and session.state.difficulty.id == &"hard"
			and is_equal_approx(session.hunger_system.difficulty, 1.2), "a save keeps it")
	SaveSlots.delete(SLOT)
	hard.free()

	var calm := await _village(catalog.find(&"calm"))
	var quiet: RaidSystem = calm.worker_system.raids
	calm.game_state.difficulty = catalog.find(&"calm")
	_check(quiet.chance() == 0.0, "Calm has no raids")
	calm.free()
	_check(catalog.find(&"") == catalog.usual, "an old save is Normal")
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _village(difficulty: DifficultyDef) -> Main:
	Main.pending_difficulty = difficulty
	var main: Main = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	return main


func _goods(main: Main) -> int:
	var total := 0
	for building in main.game_state.buildings:
		for resource in main.resource_catalog.resources:
			total += building.storage.get_amount(resource)
	return total


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1
