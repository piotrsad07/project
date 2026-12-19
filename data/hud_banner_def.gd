class_name HudBannerDef
extends Resource
## One cloth banner of the top-left menu (Build, Jobs, Stores ...).

## Short unique id, e.g. "jobs".
@export var id: StringName = &""
## Name printed on the banner.
@export var display_name: String = ""
## Input Map action that toggles it; empty = no key (the key letter is read from the Input Map).
@export var input_action: StringName = &""
## Cloth colour.
@export var colour: Color = Color.WHITE
## White line icon drawn on the cloth.
@export var icon: Texture2D
## False = greyed out and cannot be pressed yet.
@export var enabled: bool = true
## Tooltip shown while the banner is disabled.
@export var disabled_tooltip: String = "Coming later"
