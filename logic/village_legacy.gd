class_name VillageLegacy
extends RefCounted
## The village's living history: runs the parts below. WorkerSystem owns it. Numbers:
## LegacyDef (GameRulesDef.legacy); without one nothing happens. No nodes.

var rng := RandomNumberGenerator.new()
var places: PlaceNamer
var renown: Renown
var midsummer: Midsummer
var writer: VillageWriter
var _state: GameState


func _init(state: GameState, system: WorkerSystem) -> void:
	_state = state
	rng.randomize()
	places = PlaceNamer.new(state, system)
	renown = Renown.new(state, system)
	midsummer = Midsummer.new(state, system, rng)
	writer = VillageWriter.new(state, system)
	state.clock.day_changed.connect(_on_new_day)
	state.clock.season_changed.connect(func(_season: SeasonDef) -> void: writer.write_last_season())


func def() -> LegacyDef:
	return _state.rules.legacy if _state.rules != null else null


## Call once per simulation step.
func tick() -> void:
	if def() != null:
		midsummer.tick(def())


func _on_new_day(_day: int) -> void:
	if def() == null:
		return
	renown.on_new_day(def())
	Timelapse.record(_state, def().frames_kept)
