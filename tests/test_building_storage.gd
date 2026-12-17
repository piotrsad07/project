extends SceneTree
## Checks BuildingStorage: capacity and reservations of goods and room.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_building_storage.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _stone: ResourceDef = load("res://data/resources/stone.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")


func _initialize() -> void:
	_test_capacity_comes_from_data()
	_test_producing_stops_when_full()
	_test_goods_cannot_be_promised_twice()
	_test_room_cannot_be_promised_twice()
	_test_take_and_receive()
	_test_cancelled_promises_free_things_up()
	_test_put_back()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_capacity_comes_from_data() -> void:
	var building := PlacedBuilding.new(_storehouse, Vector2i(0, 0))
	_check(building.storage.capacity_of(_wood) == 200 and building.storage.capacity_of(_stone) == 100, "capacity is read from the building data")
	var house := PlacedBuilding.new(load("res://data/buildings/house.tres"), Vector2i(0, 0))
	_check(not house.storage.can_hold(_wood), "a house holds nothing")


func _test_producing_stops_when_full() -> void:
	var storage := BuildingStorage.new({_wood: 20})
	_check(storage.add_produced(_wood, 15) == 15, "15 wood fit")
	_check(storage.add_produced(_wood, 15) == 5, "only 5 more fit")
	_check(storage.get_amount(_wood) == 20 and storage.free_space(_wood) == 0, "the store is full")
	_check(storage.add_produced(_stone, 5) == 0, "a resource it can't hold is refused")


func _test_goods_cannot_be_promised_twice() -> void:
	var storage := BuildingStorage.new({_wood: 20})
	storage.add_produced(_wood, 10)
	_check(storage.reserve_take(_wood, 10), "10 wood can be promised")
	_check(not storage.reserve_take(_wood, 1), "the same wood can't be promised again")
	_check(storage.available_to_take(_wood) == 0 and storage.get_amount(_wood) == 10, "still inside, but none left to promise")


func _test_room_cannot_be_promised_twice() -> void:
	var storage := BuildingStorage.new({_wood: 20})
	_check(storage.reserve_space(_wood, 15), "15 of the room can be promised")
	_check(not storage.reserve_space(_wood, 10), "the same room can't be promised twice")
	_check(storage.free_space(_wood) == 5, "5 of the room is left")
	_check(storage.add_produced(_wood, 10) == 5, "production can't use room promised to a job")


func _test_take_and_receive() -> void:
	var source := BuildingStorage.new({_wood: 20})
	var target := BuildingStorage.new({_wood: 20})
	source.add_produced(_wood, 10)
	source.reserve_take(_wood, 10)
	target.reserve_space(_wood, 10)
	source.take_reserved(_wood, 10)
	target.receive_reserved(_wood, 10)
	_check(source.get_amount(_wood) == 0 and target.get_amount(_wood) == 10, "10 wood moved from the source to the target")
	_check(target.free_space(_wood) == 10 and source.free_space(_wood) == 20, "room is counted correctly afterwards")


func _test_cancelled_promises_free_things_up() -> void:
	var storage := BuildingStorage.new({_wood: 20})
	storage.add_produced(_wood, 10)
	storage.reserve_take(_wood, 10)
	storage.reserve_space(_wood, 10)
	storage.cancel_reserved_take(_wood, 10)
	storage.cancel_reserved_space(_wood, 10)
	_check(storage.available_to_take(_wood) == 10 and storage.free_space(_wood) == 10, "cancelling gives back both promises")


func _test_put_back() -> void:
	var storage := BuildingStorage.new({_wood: 20})
	storage.add_produced(_wood, 10)
	storage.reserve_take(_wood, 10)
	storage.take_reserved(_wood, 10)
	storage.add_produced(_wood, 20)
	storage.put_back(_wood, 10)
	_check(storage.get_amount(_wood) == 30, "goods put back can go over capacity")
	_check(storage.free_space(_wood) == 0 and storage.add_produced(_wood, 5) == 0, "...and production waits until it drops again")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
