class_name BuildingsView
extends Node3D
## Draws a placeholder model for every building in the game state. A construction site is
## drawn as a see-through ghost of the model with a progress bar above it; when it is
## finished, the ghost is swapped for the real model.

## How see-through a construction site's ghost is (0 = invisible, 1 = solid).
const GHOST_ALPHA := 0.35
## Height of the progress bar above the top of the building.
const BAR_GAP := 0.4
## Height of the status text (e.g. "No trees") above the top of the building.
const STATUS_GAP := 0.7

var _map_view: MapView
## The model drawn for each building, so it can be removed again.
var _models: Dictionary[PlacedBuilding, Node3D] = {}
## The progress bar of each construction site.
var _bars: Dictionary[PlacedBuilding, ConstructionProgressBar] = {}
## The status text above buildings that have one (see PlacedBuilding.status).
var _status_labels: Dictionary[PlacedBuilding, Label3D] = {}
## The selected building, whose label shows its name (null = none).
var _selected: PlacedBuilding


## Starts listening to the game state for new buildings.
func setup(state: GameState, map_view: MapView) -> void:
	_map_view = map_view
	state.building_placed.connect(_on_building_placed)
	state.building_removed.connect(_on_building_demolished)
	state.construction_finished.connect(_on_construction_finished)
	for building in state.buildings:
		_on_building_placed(building)


## The model drawn for a building (null if none). Used by tests.
func model_of(building: PlacedBuilding) -> Node3D:
	return _models.get(building)


## The progress bar of a construction site (null if it has none). Used by tests.
func bar_of(building: PlacedBuilding) -> ConstructionProgressBar:
	return _bars.get(building)


func _process(_delta: float) -> void:
	for site in _bars:
		if site.construction != null:
			_bars[site].show_site(site.construction)
	for building in _models:
		_show_status(building)


func _on_building_placed(building: PlacedBuilding) -> void:
	var ghost := building.is_under_construction()
	var material: StandardMaterial3D = _ghost_material(building.type.color) if ghost else null
	var model := BuildingModel.create(building.type, _map_view.settings.tile_size, material)
	model.name = "%s_%d_%d" % [building.type.id, building.grid_position.x, building.grid_position.y]
	model.position = _map_view.footprint_center(building.grid_position, building.size())
	model.set_rotation_degrees_cw(building.rotation_degrees)
	add_child(model)
	_models[building] = model
	if ghost:
		_add_bar(building)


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


func _on_building_demolished(building: PlacedBuilding) -> void:
	if building == _selected:
		_selected = null
	_on_building_removed(building)


func _on_building_removed(building: PlacedBuilding) -> void:
	if _models.has(building):
		_models[building].queue_free()
		_models.erase(building)
	if _status_labels.has(building):
		_status_labels[building].queue_free()
		_status_labels.erase(building)
	if _bars.has(building):
		_bars[building].queue_free()
		_bars.erase(building)


static func _ghost_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color.r, color.g, color.b, GHOST_ALPHA)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


## The status text shown above a building, "" if none. Used by tests.
func status_text_of(building: PlacedBuilding) -> String:
	var label: Label3D = _status_labels.get(building)
	return label.text if label != null and label.visible else ""


## Shows the building's status (e.g. "No trees") above it, or hides it when there is none.
func _show_status(building: PlacedBuilding) -> void:
	var label: Label3D = _status_labels.get(building)
	var text := label_text_for(building)
	if text == "":
		if label != null:
			label.visible = false
		return
	if label == null:
		label = _make_status_label(building)
	label.text = text
	label.visible = true


## Selects a building: its label then shows its name (null = nothing selected).
func set_selected(building: PlacedBuilding) -> void:
	var previous := _selected
	_selected = building
	if previous != null and _models.has(previous):
		_show_status(previous)
	if building != null and _models.has(building):
		_show_status(building)


## What a building's label should say: the name when selected, then the status; "" = hidden.
func label_text_for(building: PlacedBuilding) -> String:
	if building != _selected:
		return building.status
	if building.status == "":
		return building.display_name
	return "%s\n%s" % [building.display_name, building.status]


func _make_status_label(building: PlacedBuilding) -> Label3D:
	var label := Label3D.new()
	label.name = "Status_%d_%d" % [building.grid_position.x, building.grid_position.y]
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.pixel_size = 0.01
	label.font_size = 40
	label.outline_size = 12
	label.modulate = Color(1.0, 0.85, 0.3)
	label.position = _map_view.footprint_center(building.grid_position, building.size()) \
		+ Vector3(0, building.type.height + STATUS_GAP, 0)
	add_child(label)
	_status_labels[building] = label
	return label
