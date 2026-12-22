class_name AutosaveDef
extends Resource
## When the game saves by itself and how many autosaves it keeps (see Autosave).

## The game hour of the morning save (6 = 06:00).
@export_range(0, 23) var hour: int = 6
## How many autosaves are kept; a new one pushes out the oldest. 0 = no autosaving.
@export_range(0, 20) var keep: int = 3
## The file names: <prefix>_1 is the newest, <prefix>_2 the one before it, and so on.
@export var slot_prefix: String = "autosave"
