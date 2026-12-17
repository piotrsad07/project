extends SceneTree
## Checks posting and claiming jobs on the JobBoard.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_job_board.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _cutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	_test_posting_a_job()
	_test_posting_is_refused_without_stock_or_room()
	_test_claiming_a_job()
	_test_two_workers_never_claim_the_same_job()
	_test_nearest_job_is_chosen()
	_test_too_big_and_unreachable_jobs_are_skipped()
	_test_releasing_a_job()
	_test_completing_a_job()
	_test_cancelling_a_job()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## A 40x12 grass map with a storehouse in the middle (x 19-20, y 8-9).
func _make_state() -> GameState:
	return GameState.new(MapData.new(40, 12))


func _add_cutter(state: GameState, x: int, wood: int = 20) -> PlacedBuilding:
	var building := state.add_building(_cutter, Vector2i(x, 1))
	building.storage.add_produced(_wood, wood)
	return building


func _add_store(state: GameState) -> PlacedBuilding:
	return state.add_building(_storehouse, Vector2i(19, 8))


func _test_posting_a_job() -> void:
	var state := _make_state()
	var source := _add_cutter(state, 2)
	var target := _add_store(state)
	var board := JobBoard.new()
	var job := board.post_haul(source, target, _wood, 10)
	_check(job != null and job.state == Job.State.OPEN and job.amount == 10, "a posted job is open with the right amount")
	_check(job.source == source and job.target == target and job.resource == _wood and job.type == Job.Type.HAUL, "it remembers type, source, target and resource")
	_check(board.open_jobs() == [job], "it shows up in the open jobs")
	_check(source.storage.available_to_take(_wood) == 10, "10 of the source's wood is now promised")
	_check(target.storage.free_space(_wood) == 190, "10 of the target's room is now promised")


func _test_posting_is_refused_without_stock_or_room() -> void:
	var state := _make_state()
	var source := _add_cutter(state, 2, 5)
	var target := _add_store(state)
	var board := JobBoard.new()
	_check(board.post_haul(source, target, _wood, 10) == null, "no job for more wood than the source has")
	_check(board.post_haul(source, source, _wood, 5) == null, "no job from a building to itself")
	_check(board.post_haul(source, target, _wood, 0) == null, "no job for nothing")
	target.storage.reserve_space(_wood, 196)
	_check(board.post_haul(source, target, _wood, 5) == null, "no job when the target has no room")
	_check(source.storage.available_to_take(_wood) == 5, "a refused job promises nothing at the source")
	_check(board.open_jobs().is_empty(), "nothing was posted")


func _test_claiming_a_job() -> void:
	var state := _make_state()
	var source := _add_cutter(state, 2)
	var target := _add_store(state)
	var service := PathfindingService.new(state, _terrain)
	var board := JobBoard.new()
	var posted := board.post_haul(source, target, _wood, 10)
	var worker := RefCounted.new()
	var claimed := board.claim_nearest(worker, Vector2i(5, 5), service, 10)
	_check(claimed == posted and claimed.state == Job.State.CLAIMED and claimed.claimed_by == worker, "claiming gives the job to the worker")
	_check(board.open_jobs().is_empty() and board.claimed_jobs() == [posted], "it is no longer open")
	_check(board.claim_nearest(RefCounted.new(), Vector2i(5, 5), service, 10) == null, "nothing is left to claim")


func _test_two_workers_never_claim_the_same_job() -> void:
	var state := _make_state()
	var source := _add_cutter(state, 2)
	var target := _add_store(state)
	var service := PathfindingService.new(state, _terrain)
	var board := JobBoard.new()
	board.post_haul(source, target, _wood, 10)
	var first := RefCounted.new()
	var second := RefCounted.new()
	var got_first := board.claim_nearest(first, Vector2i(5, 5), service, 10)
	var got_second := board.claim_nearest(second, Vector2i(5, 5), service, 10)
	_check(got_first != null and got_second == null, "with one job, only the first worker gets it")
	board.post_haul(source, target, _wood, 10)
	var third := board.claim_nearest(second, Vector2i(5, 5), service, 10)
	_check(third != null and third != got_first and third.claimed_by == second, "a second job goes to the second worker, not the first job again")
	_check(got_first.claimed_by == first, "the first job is still the first worker's")


func _test_nearest_job_is_chosen() -> void:
	var state := _make_state()
	var near_source := _add_cutter(state, 2)
	var far_source := _add_cutter(state, 30)
	var target := _add_store(state)
	var service := PathfindingService.new(state, _terrain)
	var board := JobBoard.new()
	var far_job := board.post_haul(far_source, target, _wood, 10)   # posted first, but far away
	var near_job := board.post_haul(near_source, target, _wood, 10)
	var from_left := board.claim_nearest(RefCounted.new(), Vector2i(4, 5), service, 10)
	_check(from_left == near_job, "a worker on the left takes the job on the left, not the older one")
	board.release(near_job)
	var from_right := board.claim_nearest(RefCounted.new(), Vector2i(32, 5), service, 10)
	_check(from_right == far_job, "a worker on the right takes the job on the right")
	# Same distance: the older job wins.
	var board2 := JobBoard.new()
	var state2 := _make_state()
	var left := _add_cutter(state2, 10)
	var right := _add_cutter(state2, 27)
	var target2 := _add_store(state2)
	var service2 := PathfindingService.new(state2, _terrain)
	var older := board2.post_haul(right, target2, _wood, 10)
	board2.post_haul(left, target2, _wood, 10)
	var from_middle := board2.claim_nearest(RefCounted.new(), Vector2i(19, 5), service2, 10)
	_check(from_middle == older, "equal distance: the older job is taken (mirror layout)")


func _test_too_big_and_unreachable_jobs_are_skipped() -> void:
	var map := MapData.new(40, 12)
	# Stone ring around a woodcutter at x 30-31, y 1-2: nobody can reach it.
	for x in range(29, 33):
		for y in range(0, 4):
			if x < 30 or x > 31 or y < 1 or y > 2:
				map.set_tile(x, y, MapData.Tile.STONE)
	var state := GameState.new(map)
	var walled := _add_cutter(state, 30)
	var open_source := _add_cutter(state, 2)
	var target := _add_store(state)
	var service := PathfindingService.new(state, _terrain)
	var board := JobBoard.new()
	board.post_haul(walled, target, _wood, 10)
	var big := board.post_haul(open_source, target, _wood, 15)
	_check(board.claim_nearest(RefCounted.new(), Vector2i(5, 5), service, 10) == null, "a job that is too big for the worker, and one that can't be reached, are skipped")
	var reachable := board.claim_nearest(RefCounted.new(), Vector2i(5, 5), service, 20)
	_check(reachable == big, "a worker with more capacity takes the big job")


func _test_releasing_a_job() -> void:
	var state := _make_state()
	var source := _add_cutter(state, 2)
	var target := _add_store(state)
	var service := PathfindingService.new(state, _terrain)
	var board := JobBoard.new()
	var job := board.post_haul(source, target, _wood, 10)
	var first := RefCounted.new()
	board.claim_nearest(first, Vector2i(5, 5), service, 10)
	board.release(job)
	_check(job.state == Job.State.OPEN and job.claimed_by == null and board.open_jobs() == [job], "a released job is open again")
	_check(source.storage.available_to_take(_wood) == 10, "its goods stay promised, so nobody else takes them")
	var second := RefCounted.new()
	_check(board.claim_nearest(second, Vector2i(5, 5), service, 10) == job and job.claimed_by == second, "another worker can now claim it")


func _test_completing_a_job() -> void:
	var state := _make_state()
	var source := _add_cutter(state, 2)
	var target := _add_store(state)
	var service := PathfindingService.new(state, _terrain)
	var board := JobBoard.new()
	var job := board.post_haul(source, target, _wood, 10)
	board.claim_nearest(RefCounted.new(), Vector2i(5, 5), service, 10)
	board.complete(job)
	_check(job.state == Job.State.DONE and board.open_jobs().is_empty() and board.claimed_jobs().is_empty(), "a completed job leaves the board")


func _test_cancelling_a_job() -> void:
	var state := _make_state()
	var source := _add_cutter(state, 2)
	var target := _add_store(state)
	var service := PathfindingService.new(state, _terrain)
	var board := JobBoard.new()
	var open_job := board.post_haul(source, target, _wood, 10)
	board.cancel(open_job)
	_check(open_job.state == Job.State.CANCELLED and board.open_jobs().is_empty(), "a cancelled open job leaves the board")
	_check(source.storage.available_to_take(_wood) == 20 and target.storage.free_space(_wood) == 200, "cancelling gives back both promises")
	var claimed_job := board.post_haul(source, target, _wood, 10)
	var worker := RefCounted.new()
	board.claim_nearest(worker, Vector2i(5, 5), service, 10)
	board.cancel(claimed_job)
	_check(claimed_job.state == Job.State.CANCELLED and claimed_job.claimed_by == null and board.claimed_jobs().is_empty(), "a cancelled claimed job is removed too")
	_check(source.storage.available_to_take(_wood) == 20 and target.storage.free_space(_wood) == 200, "and its promises are given back")
	board.cancel(claimed_job)
	_check(source.storage.available_to_take(_wood) == 20, "cancelling twice changes nothing")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
