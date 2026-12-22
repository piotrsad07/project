class_name PassionDef
extends Resource
## How much a worker loves one skill: it sets the highest level that skill can reach and how
## fast experience comes in. Examples: none (cap 100, 1x), interested (125, 1.5x), burning
## (150, 2x). Passions are the part of a settler that is visible when recruiting.

## Short unique name used in code and saves, e.g. "burning".
@export var id: StringName = &""
## Name shown to the player.
@export var display_name: String = ""
## The highest level reachable in a skill with this passion.
@export_range(1, 150) var level_cap: int = 100
## Experience speed: 2.0 = levels twice as fast.
@export_range(0.1, 10.0) var xp_multiplier: float = 1.0
## How likely it is among the passions rolled for a new worker (higher = more common).
@export_range(0.0, 100.0) var roll_weight: float = 1.0
## The flame shown next to a skill with this passion (empty = nothing shown).
@export var icon: Texture2D
