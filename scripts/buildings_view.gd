class_name BuildingsView
extends Node3D
## Draws a placeholder model for every building in the game state. A construction site is
## drawn as a see-through ghost of the model with a progress bar above it; when it is
## finished, the ghost is swapped for the real model. A planned building is a pale blue ghost
## with a "Planned" label and no bar.

## How see-through a construction site's ghost is (0 = invisible, 1 = solid).
const GHOST_ALPHA := 0.35
## Height of the progress bar above the top of the building.
const BAR_GAP := 0.4
const PLAN_COLOR := Color(0.55, 0.75, 1.0)

var _map_view: MapView
## The model drawn for each building, so it can be removed again.
var _models: Dictionary[PlacedBuilding, Node3D] = {}
var _state: GameState
## The progress bar of each construction site.
var _bars: Dictionary[PlacedBuilding, ConstructionProgressBar] = {}
## The "Planned" label of each planned building.
var _plan_labels: Dictionary[PlacedBuilding, Label3D] = {}


## Starts listening to the game state for new buildings.
func setup(state: GameState, map_view: MapView) -> void:
	_state = state
	state.visitors.changed.connect(_paint_doors)
	_map_view = map_view
	state.building_placed.connect(_on_building_placed)
	state.building_removed.connect(_on_building_demolished)
	state.construction_finished.connect(_on_construction_finished)
	state.site_orders_changed.connect(_on_site_orders_changed)
	state.building_moved.connect(_on_building_moved)
	for building in state.buildings:
		_on_building_placed(building)


## The model drawn for a building (null if none). Used by tests.
func model_of(building: PlacedBuilding) -> Node3D:
	return _models.get(building)


## The progress bar of a construction site (null if it has none). Used by tests.
func bar_of(building: PlacedBuilding) -> ConstructionProgressBar:
	return _bars.get(building)


## The "Planned" label of a planned building (null if it has none). Used by tests.
func plan_label_of(building: PlacedBuilding) -> Label3D:
	return _plan_labels.get(building)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	for site in _bars:
		if camera != null:
			_bars[site].rotation.y = camera.global_rotation.y   # never seen edge-on
		if site.construction != null:
			_bars[site].show_site(site.construction)


func _on_building_placed(building: PlacedBuilding) -> void:
	if building.upgrade_of != null:
		_add_bar(building)   # the old model stays; only the progress shows
		return
	var ghost := building.is_under_construction()
	var colour := PLAN_COLOR if building.is_planned() else building.type.color
	var material: StandardMaterial3D = _ghost_material(colour) if ghost else null
	var model := BuildingModel.create(building.type, _map_view.settings.tile_size, material)
	model.name = "%s_%d_%d" % [building.type.id, building.grid_position.x, building.grid_position.y]
	model.position = _map_view.footprint_center(building.grid_position, building.size())
	model.set_rotation_degrees_cw(building.rotation_degrees)
	add_child(model)
	_models[building] = model
	_paint_door(building)
	if building.is_planned():
		_add_plan_label(building)
	elif ghost:
		_add_bar(building)


func _paint_doors() -> void:
	for building in _models:
		_paint_door(building)


## A painted house keeps one colour, picked from where it stands.
func _paint_door(building: PlacedBuilding) -> void:
	var numbers := _state.rules.visitors if _state.rules != null else null
	if numbers == null or numbers.door_colors.is_empty() or building.is_under_construction() \
			or not _state.visitors.painted.has(building.grid_position):
		return
	var colour := numbers.door_colors[posmod(hash(building.grid_position), numbers.door_colors.size())]
	(_models[building] as BuildingModel).paint_door(colour)


func _add_plan_label(building: PlacedBuilding) -> void:
	var label := Label3D.new()
	label.text = "Planned"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.fixed_size = true
	label.pixel_size = 0.001
	label.font_size = 30
	label.outline_size = 8
	label.modulate = PLAN_COLOR
	label.outline_modulate = UiPalette.CLOTH
	PhotoMode.mark_overlay(label)
	label.position = _map_view.footprint_center(building.grid_position, building.size()) \
		+ Vector3(0, building.type.height + BAR_GAP, 0)
	add_child(label)
	_plan_labels[building] = label


## A started plan becomes an ordinary ghost with its progress bar.
func _on_site_orders_changed(site: PlacedBuilding) -> void:
	if _plan_labels.has(site) and not site.is_planned():
		_on_building_removed(site)
		_on_building_placed(site)


func _add_bar(building: PlacedBuilding) -> void:
	var bar := ConstructionProgressBar.new()
	bar.position = _map_view.footprint_center(building.grid_position, building.size()) \
		+ Vector3(0, building.type.height + BAR_GAP, 0)
	bar.show_site(building.construction)
	add_child(bar)
	_bars[building] = bar


func _on_construction_finished(building: PlacedBuilding, _site: ConstructionSite) -> void:
	_on_building_removed(building)
	_on_building_placed(building)


func _on_building_moved(building: PlacedBuilding, _old_cells: Array[Vector2i]) -> void:
	_on_building_removed(building)
	_on_building_placed(building)


func _on_building_demolished(building: PlacedBuilding) -> void:
	_on_building_removed(building)


func _on_building_removed(building: PlacedBuilding) -> void:
	if _models.has(building):
		_models[building].queue_free()
		_models.erase(building)
	if _bars.has(building):
		_bars[building].queue_free()
		_bars.erase(building)
	if _plan_labels.has(building):
		_plan_labels[building].queue_free()
		_plan_labels.erase(building)


static func _ghost_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color.r, color.g, color.b, GHOST_ALPHA)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material
