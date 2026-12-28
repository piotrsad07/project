class_name CrashMarker
extends RefCounted
## A small file that is there while the game runs. Finding it at the start means the game did
## not close properly last time.

const PATH: String = "user://running.marker"

var _path: String = ""


## Leaves the marker and says whether one was already there.
## shortcut: a second copy of the game run at the same time also looks like a crash; lock the
## file if anyone does that.
func start(path: String = PATH) -> bool:
	var left_over := FileAccess.file_exists(path)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.close()
	_path = path
	return left_over


## A proper close: takes the marker away. Does nothing if `start` never ran.
func stop() -> void:
	if not _path.is_empty():
		DirAccess.remove_absolute(_path)
		_path = ""
