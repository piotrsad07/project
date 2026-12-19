class_name BuildCategoryCatalog
extends Resource
## The tabs of the build menu, in the order they are shown.

@export var categories: Array[BuildCategoryDef] = []


## Finds a tab by its id, or null if there is none.
func find(category_id: StringName) -> BuildCategoryDef:
	for category in categories:
		if category.id == category_id:
			return category
	return null
