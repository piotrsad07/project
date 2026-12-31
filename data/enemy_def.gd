class_name EnemyDef
extends Resource
## One kind of enemy (data/enemies/). The file name is the id.

@export var id: StringName = &""
@export var display_name: String = ""
@export var color: Color = Color(0.75, 0.12, 0.1)
@export var health: int = 70
@export var weapon: ResourceDef
@export var shield: ResourceDef
## Arrows or bolts carried.
@export var ammo: int = 0
@export_range(0, 150) var melee: int = 0
@export_range(0, 150) var ranged: int = 0
@export_range(0, 150) var defence: int = 0
@export var move_speed: float = 2.2


static func find(enemy_id: StringName) -> EnemyDef:
	var path := "res://data/enemies/%s.tres" % enemy_id
	return load(path) as EnemyDef if ResourceLoader.exists(path) else null
