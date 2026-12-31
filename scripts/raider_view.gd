class_name RaiderView
extends Node3D
## The dummy raider: a red capsule with a health bar, where CombatSystem says he is.

const COLOUR := Color(0.75, 0.12, 0.1)
const BAR_HEIGHT := 0.95

var _combat: CombatSystem
var _map_view: MapView


func setup(combat: CombatSystem, map_view: MapView) -> void:
	_combat = combat
	_map_view = map_view
	var tile_size := map_view.settings.tile_size
	add_child(UnitModel.create(COLOUR, tile_size))
	var bar := HealthBar.create()
	bar.position.y = tile_size * BAR_HEIGHT
	bar.show_share(1.0, false)   # nothing can hurt him yet
	bar.visible = true
	add_child(bar)
	combat.raider_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	visible = _combat.has_raider
	position = _map_view.tile_units_to_world(Worker.tile_centre(_combat.raider_tile))
