class_name CropCatalog
extends Resource
## Every crop in the game. Add a CropDef file in data/crops/ and list it here.
## OWNER: teammate "crops".

@export var crops: Array[CropDef] = []


## Finds a crop by its id, or null.
func find(crop_id: StringName) -> CropDef:
	for crop in crops:
		if crop != null and crop.id == crop_id:
			return crop
	return null
