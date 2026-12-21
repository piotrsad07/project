class_name ResearchDef
extends UnlockNodeDef
## One research: scholars fill its points; some also cost goods when first started.

## Research points needed (one scholar at normal speed makes 1 a second).
@export_range(1.0, 100000.0) var points: float = 100.0
## Goods paid once, when the research is first started.
@export var cost: Dictionary[ResourceDef, int] = {}
