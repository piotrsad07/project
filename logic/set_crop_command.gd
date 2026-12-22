class_name SetCropCommand
extends Command
## "Sow this crop at this farmhouse from now on." Valid for a finished farm on the map and a crop
## from its FarmWork list that it isn't sowing already. Tiles already planted are not touched.

var building: PlacedBuilding
var crop: CropDef


func _init(farm: PlacedBuilding, picked: CropDef) -> void:
	building = farm
	crop = picked


func is_valid(state: GameState) -> bool:
	if building == null or not state.buildings.has(building) or building.is_under_construction():
		return false
	var work := building.type.work as FarmWork
	return work != null and work.crops.has(crop) and work.crop_for(building) != crop


func apply(_state: GameState) -> void:
	building.crop = crop
