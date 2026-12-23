class_name GameVersion
extends RefCounted
## Which version of the game this is. The number is application/config/version in
## project.godot; build_friends.sh adds the commit it packed as application/config/build.


static func number() -> String:
	return str(ProjectSettings.get_setting("application/config/version", ""))


## "0.2", or "0.2 (9f6ccb9)" in a packed build.
static func label() -> String:
	var build := str(ProjectSettings.get_setting("application/config/build", ""))
	return number() if build.is_empty() else "%s (%s)" % [number(), build]
