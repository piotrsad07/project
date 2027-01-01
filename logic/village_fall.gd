class_name VillageFall
extends RefCounted
## Losing is allowed: when the last settler is gone, the village is marked fallen and stays
## that way until a new one is founded (FoundVillageCommand). No nodes.

const TEXT := "The village stands empty. Open the world map to found a new one nearby."

var _state: GameState
var _system: WorkerSystem
var _stories: LifeStories


func _init(state: GameState, system: WorkerSystem, stories: LifeStories) -> void:
	_state = state
	_system = system
	_stories = stories
	# Deferred: an expedition takes its members off before it records the party.
	system.worker_removed.connect(_on_worker_removed, CONNECT_DEFERRED)


func _on_worker_removed(_worker: Worker) -> void:
	on_new_day()


func on_new_day() -> void:
	if _state.region.fallen != 0 or not _system.workers.is_empty() \
			or not _stories.expeditions.parties.is_empty() or _stories.caravans.away_count() > 0 or _stories.journey.away != null:
		return
	_state.region.fallen = _state.clock.day()
	_state.region.request = {}
	if _state.stranger != null:
		_state.end_stranger(false)
	_state.chronicle.add(&"hardship", TEXT)
	_state.messages.add(&"region", TEXT)
	_state.region.changed.emit()
