extends SceneTree
## Writes Godot's licence and third-party notices to the file named after `--`.
## Used by build_friends.sh.


func _init() -> void:
	var out := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	out.store_string(Engine.get_license_text() + "\n\n")
	for part: Dictionary in Engine.get_copyright_info():
		out.store_line(part["name"])
		for piece: Dictionary in part["parts"]:
			for owner_line: String in piece["copyright"]:
				out.store_line("  (c) " + owner_line)
			out.store_line("  License: " + piece["license"])
	var licences := Engine.get_license_info()
	for key: String in licences:
		out.store_line("\n== " + key + " ==\n" + licences[key])
	quit()
