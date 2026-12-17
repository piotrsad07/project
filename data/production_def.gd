class_name ProductionDef
extends Resource
## A building making goods on a timer: `amount` of the building's `output` every
## `interval_seconds`. A building with worker slots only produces while assigned workers are
## inside, and each worker inside speeds it up (2 workers = twice as fast).

## How much it makes each cycle.
@export var amount: int = 5
## Seconds per cycle (with one worker inside).
@export var interval_seconds: float = 10.0
