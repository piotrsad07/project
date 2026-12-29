class_name SetCropCommand
extends Command
## "Sow this crop at this farmhouse from now on", or with no crop "rest its fields". Valid for a
## finished farm on the map, and for a choice it isn't following already (a crop must be in its
## FarmWork list). Tiles already planted are not touched. Orchards have no choice to make.

var building: PlacedBuilding
var crop: CropDef


func _init(farm: PlacedBuilding, picked: CropDef) -> void:
	building = farm
	crop = picked


func is_valid(state: GameState) -> bool:
	if building == null or not state.buildings.has(building) or building.is_under_construction():
		return false
	var work := building.type.work as FarmWork
	if work == null or not work.tires_soil():
		return false
	if crop == null:
		return not building.fields_resting
	return work.crops.has(crop) and (building.fields_resting or not building.rotation.is_empty()
			or work.crop_for(building) != crop)


func apply(_state: GameState) -> void:
	building.fields_resting = crop == null
	building.rotation.clear()
	if crop != null:
		building.crop = crop
