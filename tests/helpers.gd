class_name TestHelpers
extends RefCounted
## Code several tests share. Not a test itself (its name does not start with "test_").


## Runs the rules and walks the workers until `done` returns true or `seconds` pass. Returns the
## time it took.
static func run_until(system: WorkerSystem, done: Callable, seconds: float) -> float:
	var passed := 0.0
	while not done.call() and passed < seconds:
		system.tick(0.05)
		system.move_workers(0.05)
		passed += 0.05
	return passed


## Ticks the rules (without walking) until the worker is in `state`. False if it never was.
static func tick_until(system: WorkerSystem, worker: Worker, state: Worker.State, seconds: float = 20.0) -> bool:
	var passed := 0.0
	while worker.state != state and passed < seconds:
		system.tick(0.25)
		passed += 0.25
	return worker.state == state


## The corner of a width x height patch of plain grass, away from the map edge, or (-1, -1).
static func find_grass_area(map: MapData, width: int, height: int) -> Vector2i:
	for y in range(8, map.height - height - 8):
		for x in range(8, map.width - width - 8):
			var clear := true
			for dy in height:
				for dx in width:
					if map.get_tile(x + dx, y + dy) != MapData.Tile.GRASS:
						clear = false
			if clear:
				return Vector2i(x, y)
	return Vector2i(-1, -1)
