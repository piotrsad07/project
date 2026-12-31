class_name ProductionDef
extends Resource
## A building making goods on a timer: `amount` of the building's `output` every
## `interval_seconds`. A building with worker slots only produces while assigned workers are
## inside, and each worker inside speeds it up (2 workers = twice as fast).

## Only for a building's `other_recipes`: what this recipe makes.
@export var output: ResourceDef
## How much it makes each cycle.
@export var amount: int = 5
## Also made each cycle, e.g. beeswax -> 1 beside the honey. The building lists them in its
## `extra_outputs` too, so haulers fetch them.
@export var extra_amounts: Dictionary[ResourceDef, int] = {}
## Seconds per cycle (with one worker inside).
@export var interval_seconds: float = 10.0
## What one cycle uses up, e.g. wood -> 2 (empty = it needs nothing, like the mine shaft). The
## building only works while all of these are inside and it has room for `amount` of its output;
## haulers bring them from the storehouse while it has a worker assigned.
@export var inputs: Dictionary[ResourceDef, int] = {}
