class_name LifeStoryFile
extends RefCounted
## Writes a settler's life story into a text file the player can keep.

const FOLDER := "user://stories"


## Returns the file's path, or "" if there is nothing to write or it could not be written.
static func write(state: GameState, system: WorkerSystem, settler_id: int, folder: String = FOLDER) -> String:
	var text := LifeStory.text(state, system, settler_id)
	if text.is_empty():
		return ""
	DirAccess.make_dir_recursive_absolute(folder)
	# The id keeps two settlers of one name apart.
	var file_name := "%s (%d) day %d.txt" % [text.get_slice("\n", 0).validate_filename(), settler_id, state.clock.day()]
	var path := folder.path_join(file_name)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return ""
	file.store_string(text)
	file.close()
	return path
