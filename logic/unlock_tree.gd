class_name UnlockTree
extends RefCounted
## The rules of any unlock tree: `done` is the list of finished node ids.


## True if the node is not done yet and its prerequisites are met.
static func is_available(node: UnlockNodeDef, done: Array[StringName]) -> bool:
	if node.id in done or node.excludes.any(func(id: StringName) -> bool: return id in done):
		return false
	if node.prerequisites.is_empty():
		return true
	var met := node.prerequisites.filter(func(before: UnlockNodeDef) -> bool: return before.id in done).size()
	return met == node.prerequisites.size() if node.needs_all else met > 0


## How many steps of prerequisites lead to this node (0 = none).
static func depth(node: UnlockNodeDef) -> int:
	var result := 0
	for before in node.prerequisites:
		result = maxi(result, depth(before) + 1)
	return result
