class_name LetterChoiceDef
extends Resource
## One answer to a letter: what it costs, what it gives and the story it leaves behind.

## The words on the button.
@export var label: String = ""
## Goods taken from the stores. The answer is greyed out if the village can't pay.
@export var cost: Dictionary[ResourceDef, int] = {}
## Goods received. What doesn't fit in the storehouses is left in a pile on the ground.
@export var reward: Dictionary[ResourceDef, int] = {}
## Adults who join the village. The answer needs that many free adult beds.
@export_range(0, 5) var newcomers: int = 0
## Village-wide effect for a while: a Stats name (work_speed, move_speed, hunger_drain) or empty.
@export var effect_stat: StringName = &""
## 0.1 = 10% more, -0.1 = 10% less (for hunger_drain, less is better).
@export var effect_amount: float = 0.0
## How many game days the effect lasts.
@export var effect_days: int = 0
## What happened, in one line. Shown after answering and offered to the village chronicle.
@export var story: String = ""
