class_name SpeakerDef
extends Resource
## The village speaker (see SpeakerSystem): who can be chosen and how each of their traits
## colours the year. A trait that isn't listed changes nothing; several add up.

## Grown-ups the village needs before it picks a speaker.
@export_range(1, 50) var min_adults: int = 6
## Trait id -> added to everyone's work speed (0.03 = 3% faster).
@export var work_speed: Dictionary[StringName, float] = {&"hard_worker": 0.03, &"strong": 0.02, &"lazy": -0.02}
## Trait id -> added to everyone's walking speed.
@export var move_speed: Dictionary[StringName, float] = {&"early_riser": 0.03}
## Trait id -> added to how fast everyone gets hungry.
@export var hunger_drain: Dictionary[StringName, float] = {&"glutton": 0.03}
## Trait id -> happiness points for everyone.
@export var happiness: Dictionary[StringName, int] = {&"cheerful": 3, &"glutton": 3, &"lazy": 3}
@export var chosen_text: String = "{name} was chosen to speak for the village."
