class_name ProfessionDef
extends Resource
## A job a worker can have, e.g. woodcutter. Workers without a workplace use their unit's
## default profession (hauler/builder): they carry goods and build construction sites.
## A building with worker slots names the profession its workers take on (`required_profession`).

## Short unique name used in code and saves, e.g. "woodcutter".
@export var id: StringName = &""
## Name shown to the player.
@export var display_name: String = ""
## How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
@export_range(0.1, 5.0) var work_speed: float = 1.0
## True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
@export var needs_no_tool: bool = false
## Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
@export var heavy_work: bool = false
## "Fill all workplaces" fills lower numbers first (food jobs 0, storehouse and builder 1).
@export_range(0, 9) var staffing_order: int = 2
## True for jobs that carry or build for the village (hauler, builder): while one is staffed,
## "Fill all workplaces" keeps nobody free.
@export var does_village_chores: bool = false
