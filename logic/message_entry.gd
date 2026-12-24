class_name MessageEntry
extends RefCounted
## One line of the message log.

var day: int = 1
var hour: int = 0
## One of MessageLogDef.kinds.
var kind: StringName = &"village"
var text: String = ""
## The settler the news is about (0 = none).
var settler_id: int = 0
## The building it is about, as its tile; (-1, -1) = none.
var cell: Vector2i = NO_CELL

const NO_CELL := Vector2i(-1, -1)
