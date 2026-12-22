class_name EarnedNameDef
extends Resource
## One name a settler can earn by work, e.g. "the Roadmaker".

## What is counted towards the name.
enum Deed { PATHS_WORN, TREES_FELLED, GATHERED, HARVESTS, BUILDINGS }

@export var id: StringName
## Added after the first name, e.g. "the Roadmaker".
@export var title: String = ""
@export var deed: Deed = Deed.PATHS_WORN
## GATHERED only: which goods count.
@export var resource: ResourceDef
## How much of the deed earns the name.
@export var threshold: int = 10


func counts(done: Deed, gathered: ResourceDef) -> bool:
	return done == deed and (deed != Deed.GATHERED or gathered == resource)
