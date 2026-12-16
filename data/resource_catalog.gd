class_name ResourceCatalog
extends Resource
## The list of every resource that exists in the game.
## To add a resource: create a ResourceDef file, then add it to this list.
## The resource bar and the debug key use this list, so no code changes are needed.

@export var resources: Array[ResourceDef] = []


## Finds a resource by its id, or null if there is none.
func find(resource_id: StringName) -> ResourceDef:
	for resource in resources:
		if resource.id == resource_id:
			return resource
	return null
