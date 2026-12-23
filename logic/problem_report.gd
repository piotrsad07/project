class_name ProblemReport
extends RefCounted
## The zip a player sends when something is wrong. It only writes a file on this computer;
## nothing is sent anywhere. User names in folder paths are blanked out of the texts.

const HIDDEN := "<name>"


## Writes `entries` (name inside the zip -> PackedByteArray) to `zip_path`.
static func write(zip_path: String, entries: Dictionary[String, PackedByteArray]) -> Error:
	DirAccess.make_dir_recursive_absolute(zip_path.get_base_dir())
	var packer := ZIPPacker.new()
	var error := packer.open(zip_path)
	if error != OK:
		return error
	for entry_name in entries:
		error = packer.start_file(entry_name)
		if error == OK:
			error = packer.write_file(entries[entry_name])
		if error != OK:
			packer.close()
			return error
		packer.close_file()
	return packer.close()


## The text with the user's name removed from paths such as C:\Users\Anna\... or /home/anna/...
static func without_user_names(text: String) -> String:
	var pattern := RegEx.create_from_string("(?i)([/\\\\]+(?:users|home)[/\\\\]+)[^/\\\\\\r\\n\"']+")
	return pattern.sub(text, "$1" + HIDDEN, true)


## A text file read and cleaned, ready for `write`. Empty if it can't be read.
static func clean_file(path: String) -> PackedByteArray:
	return without_user_names(FileAccess.get_file_as_string(path)).to_utf8_buffer()
