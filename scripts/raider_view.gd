class_name RaiderView
extends Node3D
## The enemies on the map: a capsule in their kind's colour with a health bar, where
## CombatSystem says they are.

const BAR_HEIGHT := 0.95

var _combat: CombatSystem
var _map_view: MapView
## Combatant -> the node that draws it.
var _shown: Dictionary[Combatant, Node3D] = {}


func setup(combat: CombatSystem, map_view: MapView) -> void:
	_combat = combat
	_map_view = map_view
	combat.enemies_changed.connect(_refresh)
	_refresh()


func _process(_delta: float) -> void:
	for enemy in _shown:
		_shown[enemy].position = _map_view.tile_units_to_world(enemy.walker.shown_position())
		var bar: HealthBar = _shown[enemy].get_child(1)
		bar.visible = true
		bar.show_share(float(enemy.health) / enemy.enemy.health, false)


func _refresh() -> void:
	var alive := _combat.enemies()
	for enemy in _shown.keys():
		if not alive.has(enemy):
			_shown[enemy].queue_free()
			_shown.erase(enemy)
	for enemy in alive:
		if not _shown.has(enemy):
			_shown[enemy] = _make(enemy)
	set_process(not _shown.is_empty())
	_process(0.0)


func _make(enemy: Combatant) -> Node3D:
	var node := Node3D.new()
	var tile_size := _map_view.settings.tile_size
	node.add_child(UnitModel.create(enemy.enemy.color, tile_size))
	var bar := HealthBar.create()
	bar.position.y = tile_size * BAR_HEIGHT
	node.add_child(bar)
	add_child(node)
	return node
