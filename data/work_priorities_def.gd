class_name WorkPrioritiesDef
extends Resource
## The priorities a new settler starts with for helping out (see WorkPriorities).
## 1 is done first, 0 means never. Equal numbers are treated alike: the nearest job wins.

## The highest number a priority can have.
@export_range(1, 9) var levels: int = 3
@export_range(0, 9) var build: int = 2
@export_range(0, 9) var haul: int = 2
@export_range(0, 9) var clear: int = 3
## Grown settlers "Fill all workplaces" leaves without a job, to haul and build, while no
## storehouse or builder's workshop has a worker.
@export_range(0, 20) var kept_free: int = 2
