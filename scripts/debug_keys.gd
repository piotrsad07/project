class_name DebugKeys
extends RefCounted
## The test keys (free goods, start a fire, show coal and paths) only work in a debug build, such
## as running the game from the editor. A released game ignores them.


static func pressed(event: InputEvent, action: StringName) -> bool:
	return OS.is_debug_build() and event.is_action_pressed(action)
