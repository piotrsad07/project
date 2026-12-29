class_name SetRotationCommand
extends Command
## "Sow these crops in turn at this farmhouse": two or more of its field crops. Each tile then
## gets the crop after the one it grew last (FarmWork.crop_to_plant). SetCropCommand ends it.

var building: PlacedBuilding
var crops: Array


func _init(farm: PlacedBuilding, picked: Array) -> void:
	building = farm
	crops = picked


func is_valid(state: GameState) -> bool:
	if building == null or not state.buildings.has(building) or building.is_under_construction():
		return false
	var work := building.type.work as FarmWork
	if work == null or not work.tires_soil() or crops.size() < 2:
		return false
	for crop: CropDef in crops:
		if not work.crops.has(crop) or crops.count(crop) > 1:
			return false
	return building.rotation != _ordered(work)


func apply(_state: GameState) -> void:
	building.rotation = _ordered(building.type.work as FarmWork)
	building.fields_resting = false


## The picked crops in the farm's own order.
func _ordered(work: FarmWork) -> Array[CropDef]:
	return work.crops.filter(func(crop: CropDef) -> bool: return crops.has(crop))
