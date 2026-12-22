class_name SaveFieldSerializer
extends RefCounted
## Farm fields <-> Array. Each entry is [x, y, building_index, state_int, crop_id, growth]
## (building_index = position in GameState.buildings). Tired soil is saved apart, as
## [x, y, crop_id, steps], because it outlives its field. JSON-safe.


static func write(state: GameState) -> Array:
	return state.fields.export_entries(state.buildings)


static func write_soil(state: GameState) -> Array:
	return state.fields.export_soil()


static func apply_soil(entries: Array, state: GameState) -> void:
	state.fields.import_soil(entries)


## Call after the buildings are restored and the growth timers are applied.
static func apply(entries: Array, ages: Array, state: GameState, ctx: SaveContext) -> void:
	state.fields.import_entries(entries, state.buildings, ctx.find_crop)
	state.fields.import_ages(ages)


## Fruit trees' ages as [x, y, age] (saved as "orchards"; older saves have none).
static func write_ages(state: GameState) -> Array:
	return state.fields.export_ages()
