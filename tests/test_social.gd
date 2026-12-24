extends SceneTree
## Friendships and feuds: who grows close, the work speed at a shared workplace, friends moving
## in together, family never pairing, and saving the bonds.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_social.gd

var _failures: int = 0
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _woodcutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _rules: GameRulesDef = load("res://data/game_rules.tres")
var _def: SocialDef = load("res://data/social.tres")


class World:
	extends RefCounted
	var state: GameState
	var system: WorkerSystem
	var social: SocialSystem
	var formed: Array[int] = []


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_days_together()
	_test_work_speed()
	_test_move_in_with_lone_friend()
	_test_move_into_empty_house()
	_test_no_move()
	_test_family()
	_test_save()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _world() -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(40, 30))
	world.state.rules = _rules
	world.system = WorkerSystem.new(world.state, PathfindingService.new(world.state, _terrain))
	var def := _def.duplicate() as SocialDef
	def.chemistry_min = 2.0
	def.chemistry_max = 2.0
	def.daily_jitter = 0.0
	world.social = SocialSystem.new(def, world.state, world.system)
	world.social.bond_formed.connect(func(_a: Worker, _b: Worker, kind: int) -> void: world.formed.append(kind))
	return world


func _spawn(world: World, gender: Worker.Gender, home: PlacedBuilding = null) -> Worker:
	var worker := world.system.spawn_worker_at(_unit, Vector2i(2, 16), gender)
	worker.age = 20
	worker.home = home
	return worker


func _add_house(world: World, cell: Vector2i) -> PlacedBuilding:
	return world.state.add_building(_house, cell)


func _test_days_together() -> void:
	var world := _world()
	var house := _add_house(world, Vector2i(8, 4))
	var first := _spawn(world, Worker.Gender.MALE, house)
	var second := _spawn(world, Worker.Gender.MALE, house)
	var stranger := _spawn(world, Worker.Gender.MALE)
	for day in 4:
		world.social.on_new_day()
	_check(not world.social.are_friends(first, second), "4 days are not enough for a friendship")
	_check(world.social.describe(first) == "No close friends or feuds yet", "the empty line")
	world.social.on_new_day()
	_check(world.social.are_friends(first, second), "5 days under one roof make friends")
	_check(world.social.bond_of(first, stranger) == null, "no bond without a shared house or workplace")
	_check(world.social.describe(first) == "Friend: %s." % second.display_name, "the friend is named")
	_check(world.formed == [SocialSystem.Kind.FRIENDS], "one signal, friends")


func _test_work_speed() -> void:
	var world := _world()
	var work := world.state.add_building(_woodcutter, Vector2i(14, 4))
	var first := _spawn(world, Worker.Gender.MALE)
	var second := _spawn(world, Worker.Gender.MALE)
	var plain := first.work_speed_multiplier()
	first.workplace = work
	second.workplace = work
	var at_work := first.work_speed_multiplier()
	world.social.add_affinity(first, second, 10.0)
	_check(is_equal_approx(first.social_work_factor, 1.1), "a friend at work: 1.1x")
	_check(is_equal_approx(first.work_speed_multiplier(), at_work * 1.1) and plain > 0.0, "it speeds up the work")
	world.social.add_affinity(first, second, -20.0)
	_check(world.social.are_rivals(first, second) and is_equal_approx(first.social_work_factor, 0.9), "a rival at work: 0.9x")
	_check(world.social.describe(second) == "Feud with: %s." % first.display_name, "the rival is named")
	second.workplace = null
	world.social.refresh_work_factors()
	_check(is_equal_approx(first.social_work_factor, 1.0), "apart again: normal speed")


func _test_move_in_with_lone_friend() -> void:
	var world := _world()
	var first_house := _add_house(world, Vector2i(8, 4))
	var second_house := _add_house(world, Vector2i(20, 4))
	var man := _spawn(world, Worker.Gender.MALE, first_house)
	var woman := _spawn(world, Worker.Gender.FEMALE, second_house)
	world.social.add_affinity(man, woman, 10.0)
	world.social.on_new_day()
	_check(man.home == woman.home and man.home != null, "friends who live alone move in together")
	_check(world.formed.has(SocialSystem.Kind.COUPLE), "they are reported as a couple")


func _test_move_into_empty_house() -> void:
	var world := _world()
	var shared := _add_house(world, Vector2i(8, 4))
	var man := _spawn(world, Worker.Gender.MALE, shared)
	var other := _spawn(world, Worker.Gender.MALE, shared)
	var other_house := _add_house(world, Vector2i(20, 4))
	var woman := _spawn(world, Worker.Gender.FEMALE, other_house)
	var friend_of_hers := _spawn(world, Worker.Gender.FEMALE, other_house)
	var empty := _add_house(world, Vector2i(8, 14))
	world.social.add_affinity(man, woman, 10.0)
	world.social.on_new_day()
	_check(man.home == empty and woman.home == empty, "both move into the empty house")
	_check(other.home == shared and friend_of_hers.home == other_house, "the others stay")


func _test_no_move() -> void:
	var world := _world()
	var first_house := _add_house(world, Vector2i(8, 4))
	var second_house := _add_house(world, Vector2i(20, 4))
	var man := _spawn(world, Worker.Gender.MALE, first_house)
	var wife := _spawn(world, Worker.Gender.FEMALE, first_house)
	var woman := _spawn(world, Worker.Gender.FEMALE, second_house)
	world.social.add_affinity(man, woman, 10.0)
	world.social.on_new_day()
	_check(man.home == first_house and wife.home == first_house and woman.home == second_house,
			"a settler with a partner does not move out")


func _test_family() -> void:
	var world := _world()
	var first_house := _add_house(world, Vector2i(8, 4))
	var second_house := _add_house(world, Vector2i(20, 4))
	var brother := _spawn(world, Worker.Gender.MALE, first_house)
	var sister := _spawn(world, Worker.Gender.FEMALE, second_house)
	brother.mother_id = 99
	sister.mother_id = 99
	world.social.add_affinity(brother, sister, 10.0)
	world.social.on_new_day()
	_check(brother.home == first_house and sister.home == second_house, "siblings never pair up")
	var parent := _spawn(world, Worker.Gender.FEMALE)
	brother.mother_id = parent.settler_id
	_check(SocialSystem.are_family(parent, brother), "parent and child are family")


func _test_save() -> void:
	var world := _world()
	var first := _spawn(world, Worker.Gender.MALE)
	var second := _spawn(world, Worker.Gender.FEMALE)
	world.social.add_affinity(first, second, 12.0)
	var data: Array = JSON.parse_string(JSON.stringify(world.social.to_array()))
	var loaded := SocialSystem.new(world.social.def, world.state, world.system)
	loaded.load_array(data)
	_check(loaded.are_friends(first, second) and is_equal_approx(loaded.bond_of(first, second).chemistry, 2.0),
			"bonds survive a save")


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: " + message)
	else:
		print("PASS: " + message)
