class_name WorkerGroup
extends RefCounted
## Several settlers selected at once. It only remembers who is in the group, so anything that
## acts on a group (a workplace now, a squad order in battles later) can use it.

## Sent when someone joins or leaves the group.
signal changed

var _members: Array[Worker] = []


## Replaces the group with these settlers.
func set_members(members: Array[Worker]) -> void:
	_members = members.duplicate()
	changed.emit()


## A copy of the list of members.
func members() -> Array[Worker]:
	return _members.duplicate()


func size() -> int:
	return _members.size()


func is_empty() -> bool:
	return _members.is_empty()


func remove(worker: Worker) -> void:
	if _members.has(worker):
		_members.erase(worker)
		changed.emit()


func clear() -> void:
	if not _members.is_empty():
		_members.clear()
		changed.emit()
