class_name QualityDef
extends Resource
## The quality tiers of crafted goods (data/quality.tres). A good takes part when its
## ResourceDef has `has_quality`. Add a tier by adding an entry to `tiers`.

## What the lowest quality is called in the Market scroll. Its chance is what the others leave.
@export var plain_name: String = "Plain"
## The crafter levels the tiers' chances are given for, lowest first.
@export var levels: PackedInt32Array = []
## The better qualities, worst first.
@export var tiers: Array[QualityTierDef] = []
