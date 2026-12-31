class_name CombatSystem
extends RefCounted
## Health, bleeding and healing, and the dummy raider that hits settlers next to him. All hits
## roll on seeded dice, so a test or a replay gets the same fight. No nodes.

## The dummy raider was put down or taken away.
signal raider_changed

var def: CombatDef = load("res://data/combat.tres")
## The dice. Set rng.seed in tests.
var rng := RandomNumberGenerator.new()
## The healers who stop bleeding and speed healing (null = nobody can).
var healers: IllnessSystem
var has_raider := false
var raider_tile := Vector2i.ZERO
var _swing_timer := 0.0
var _state: GameState
var _system: WorkerSystem


func _init(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system
	rng.randomize()
	state.clock.hour_changed.connect(func(_hour: int) -> void: on_new_hour())
	state.clock.day_changed.connect(func(_day: int) -> void: on_new_day())


func set_raider(tile: Vector2i) -> void:
	has_raider = true
	raider_tile = tile
	_swing_timer = 0.0
	raider_changed.emit()


func remove_raider() -> void:
	has_raider = false
	raider_changed.emit()


func tick(delta: float) -> void:
	if not has_raider:
		return
	_swing_timer += delta
	while _swing_timer >= def.hit_every_seconds:
		_swing_timer -= def.hit_every_seconds
		_swing()


## One swing at one of the settlers within reach, if any.
func _swing() -> void:
	var near := _system.workers.filter(func(worker: Worker) -> bool:
		var away := (worker.tile - raider_tile).abs()
		return not worker.is_indoors() and maxi(away.x, away.y) <= def.reach_tiles)
	if near.is_empty():
		return
	var target: Worker = near[rng.randi() % near.size()]
	if rng.randf() >= def.hit_chance:
		return
	hurt(target, rng.randi_range(def.damage_min, def.damage_max))
	if rng.randf() < def.bleed_chance:
		start_bleeding(target)


func hurt(worker: Worker, damage: int) -> void:
	var was_injured := is_injured(worker)
	worker.health = maxi(worker.health - damage, def.min_health)
	_refresh(worker)
	if not was_injured and is_injured(worker):
		_state.messages.add(&"people", "%s is injured" % worker.display_name, worker)


## A second wound while bleeding adds nothing.
func start_bleeding(worker: Worker) -> void:
	if worker.is_bleeding():
		return
	worker.bleed_hours = 0
	_state.messages.add(&"people", "%s is bleeding" % worker.display_name, worker)
	worker.state_changed.emit()


func is_injured(worker: Worker) -> bool:
	return worker.health < def.injured_below


## Every wound costs blood; then a healer with a remedy, or time, closes it.
func on_new_hour() -> void:
	for worker in _system.workers:
		if not worker.is_bleeding():
			continue
		worker.bleed_hours += 1
		hurt(worker, def.bleed_per_hour)
		var treated := healers != null and healers.has_healer() and healers.use_remedy()
		if treated or (def.bleed_stops_after_hours > 0 and worker.bleed_hours >= def.bleed_stops_after_hours):
			worker.bleed_hours = -1
			worker.state_changed.emit()


## A night's healing for everyone who isn't bleeding; a healer's care adds more.
func on_new_day() -> void:
	var places := healers.healer_count() * healers.def.patients_per_healer if healers != null else 0
	for worker in _system.workers:
		if worker.health >= def.max_health or worker.is_bleeding():
			continue
		var healed := def.heal_per_day
		if places > 0 and healers.use_remedy():
			places -= 1
			healed += def.healer_heal_per_day
		worker.health = mini(worker.health + healed, def.max_health)
		_refresh(worker)


## Gives every settler the speeds that go with their health (also used after a load).
func apply() -> void:
	for worker in _system.workers:
		_refresh(worker)


func _refresh(worker: Worker) -> void:
	var injured := is_injured(worker)
	worker.set_injury_factors(def.injured_work_multiplier if injured else 1.0,
			def.injured_walk_multiplier if injured else 1.0)
