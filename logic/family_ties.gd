class_name FamilyTies
extends RefCounted
## The deeper family history (numbers: data/ties.tres): godparents, what houses remember,
## heirlooms and weddings. WorkerSystem owns one and ticks it. No nodes.

var def: TiesDef = load("res://data/ties.tres")
var godparents: Godparents
var houses: HouseMemory
var heirlooms: Heirlooms
var weddings: Weddings
var _state: GameState
var _system: WorkerSystem
## [worker, the house they lived in] of those removed since the last tick.
var _gone: Array[Array] = []
var _day: int = 0
var _second: float = 0.0


func _init(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system
	godparents = Godparents.new(def, state, system)
	houses = HouseMemory.new(def, state, system)
	heirlooms = Heirlooms.new(def, state, system)
	weddings = Weddings.new(def, state, system)
	system.worker_removed.connect(_on_worker_removed)


## Friendships, once they exist (they are made after the WorkerSystem).
func connect_social(social: SocialSystem) -> void:
	godparents.social = social
	weddings.social = social


## Call once per simulation step.
func tick(delta: float) -> void:
	settle()
	var today := _state.clock.day()
	var new_day := today != _day
	_second += delta
	if new_day or _second >= 1.0:
		_second = 0.0
		houses.sync()
	if new_day:
		# Not on the first tick of a game or of a loaded save: that day has been handled.
		if _day != 0:
			godparents.on_new_day()
			heirlooms.on_new_day()
		_day = today
	weddings.tick()


## Whether someone removed is away or dead is only known once their removal is done.
func _on_worker_removed(worker: Worker) -> void:
	_gone.append([worker, worker.home])


## Writes down the deaths and departures not yet dealt with. Also call before saving: the
## morning autosave can come between a death and the next step.
func settle() -> void:
	if _gone.is_empty():
		return
	for pair in _gone:
		var worker: Worker = pair[0]
		var away := _system.family.is_away(worker.settler_id)
		houses.record_end(pair[1], worker, HouseMemory.LEFT if away else HouseMemory.DIED)
		if not away:
			heirlooms.on_death(worker)
	_gone.clear()
	godparents.take_in_orphans()
