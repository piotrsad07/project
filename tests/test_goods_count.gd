extends SceneTree
## No good appears or vanishes without a reason: a village is played for a while and everything
## in buildings, sites and hands is counted after every step.
## Run: bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_goods_count.gd

const Village = preload("res://tests/checked_village.gd")
const DAYS := 8
const SEED := 3

var _failures: int = 0


func _initialize() -> void:
	var village := Village.new()
	await village.start(self, SEED, false, true)
	_test_counts(village)
	village.play(float(DAYS * village.state.clock.def.hours_per_day))
	_check(village.goods_reports.is_empty(), "%d days of village life and every good is accounted for %s" % [
			DAYS, village.goods_reports.slice(0, 5)])
	village.close()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## The counter itself: goods added behind its back are noticed, explained ones are not.
func _test_counts(village: Village) -> void:
	var wood: ResourceDef = load("res://data/resources/wood.tres")
	var pile: PlacedBuilding = village.state.buildings.filter(
			func(b: PlacedBuilding) -> bool: return b.type.is_pile)[0]
	pile.storage.put_back(wood, 3)
	_check(village.goods.drift() == {&"wood": 3}, "3 logs from nowhere are noticed")
	village.goods.allow({wood: 3})
	_check(village.goods.drift().is_empty(), "explained goods are not reported")


func _check(condition: bool, label: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", label])
	if not condition:
		_failures += 1
