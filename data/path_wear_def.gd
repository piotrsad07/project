class_name PathWearDef
extends Resource
## How foot traffic wears grass into paths: the stages, and how fast wear fades again.
## Stages must be listed from least to most worn. The first stage is plain grass
## (threshold 0, speed 1.0). Keep every speed below the best road's, so roads stay worth building.

## The stages in order, e.g. grass, trampled, dirt path.
@export var stages: Array[PathWearStage] = []
## How many footsteps every tile loses per second when nobody walks on it.
@export_range(0.0, 100.0) var decay_per_second: float = 0.02


## Index of the stage a tile with this many footsteps is at (0 = plain grass).
func stage_for(count: float) -> int:
	var result := 0
	for i in stages.size():
		if count >= stages[i].threshold:
			result = i
	return result


## Speed multiplier of a stage (1.0 for an unknown one).
func speed_multiplier_of(stage: int) -> float:
	if stage < 0 or stage >= stages.size():
		return 1.0
	return stages[stage].speed_multiplier
