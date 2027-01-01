class_name Combatant
extends RefCounted
## One fighter in a Battle: a grown settler or an enemy, as plain numbers. A Battle changes
## only these; CombatSystem writes what happened back to the settlers. So a copy can fight a
## whole battle without touching the village.

var id: int = 0
## The settler this stands for (null = an enemy). A copy keeps it only to apply the result.
var worker: Worker
## The kind of enemy (null = a settler).
var enemy: EnemyDef
var walker := RouteWalker.new()
var health: int = 100
var weapon: ResourceDef
var shield: ResourceDef
var armour: ResourceDef
var ammo: int = 0
var melee: int = 0
var ranged: int = 0
var defence: int = 0
var strength: int = 0
var agility: int = 0
var hunting: int = 0
## From lasting and current injuries.
var damage_factor: float = 1.0
var aim_factor: float = 1.0
var formation: FormationDef
## Settlers only: how hard the ground they stand on makes them to shoot (set by the Battle).
var cover: float = 0.0
## Settlers only: nerve left (see Battle), the banner bearer, and where they run to.
var morale: int = 0
## Settlers only: fighting the foe they swore revenge on.
var sworn: bool = false
## Settler ids of their friends on this field.
var friends: Array[int] = []
var banner: bool = false
## Set for a hero leader: settlers fighting near them are braver and surer.
var lead: HeroDef
## On a horse, and whether the charge has landed.
var mounted: bool = false
var charged: bool = false
var refuge: Vector2i = Worker.NO_POST

## Orders. `charge`: go after the nearest enemy instead of holding.
var charge: bool = false
var post: Vector2i = Worker.NO_POST
## Walking to the post on a fresh order: enemies are ignored until there.
var marching: bool = false
## The enemy (by id) they were told to attack, 0 = none.
var order_id: int = 0

## A settler joins the fight when an enemy comes close (enemies always fight).
var engaged: bool = false
## Inside a building: cannot be seen or reached.
var hidden: bool = false
var fleeing: bool = false
## A raider carrying goods off, and how long they have been loading.
var loaded: bool = false
## A raider who makes for a pen instead of the goods, to take an animal.
var after_stock: bool = false
var looting: float = 0.0
var flee_to := Vector2i.ZERO
## Out of the fight: dead, knocked out, or gone.
var dead: bool = false
var down: bool = false
var fled: bool = false
var bleeding: bool = false
var lowest_health: int = 100
var cooldown: float = 0.0
## Who last shot at them from out of reach, so a holder goes after them.
var provoker: Combatant
## The tile the current route leads to.
var goal := Worker.NO_POST
## Attacks made and taken, for skill training.
var swings: int = 0
var shots: int = 0
var attacked: int = 0

var tile: Vector2i:
	get:
		return Vector2i(floori(walker.position.x), floori(walker.position.y))


static func for_worker(source: Worker, def: CombatDef) -> Combatant:
	var fighter := Combatant.new()
	fighter.worker = source
	fighter.id = source.settler_id
	fighter.walker = source.walker
	fighter.morale = roundi(def.morale_start * source.stat(Stats.NERVE))
	fighter.read(source, def)
	return fighter


static func for_enemy(kind: EnemyDef, enemy_id: int, at: Vector2i) -> Combatant:
	var fighter := Combatant.new()
	fighter.enemy = kind
	fighter.id = enemy_id
	fighter.walker.position = Worker.tile_centre(at)
	fighter.walker.previous_position = fighter.walker.position
	fighter.walker.speed = kind.move_speed
	fighter.health = kind.health
	fighter.lowest_health = kind.health
	fighter.weapon = kind.weapon
	fighter.shield = kind.shield
	fighter.ammo = kind.ammo
	fighter.melee = kind.melee
	fighter.ranged = kind.ranged
	fighter.defence = kind.defence
	fighter.engaged = true
	fighter.charge = true
	return fighter


## Takes the settler's numbers as they are now (the village is the truth while it is live).
func read(source: Worker, def: CombatDef) -> void:
	health = source.health
	lowest_health = mini(lowest_health, health)
	weapon = source.weapon
	shield = source.shield
	armour = source.armour
	ammo = source.ammo_count
	bleeding = source.is_bleeding()
	melee = _level(source, &"melee")
	ranged = _level(source, &"ranged")
	defence = _level(source, &"defence")
	strength = _level(source, &"strength")
	agility = _level(source, &"agility")
	hunting = _level(source, &"hunting")
	damage_factor = 1.0
	aim_factor = 1.0
	for scar in source.scars:
		var injury := def.injury(scar)
		if injury != null:
			damage_factor *= injury.damage_multiplier
			aim_factor *= injury.aim_multiplier
	formation = def.formation(source.formation)
	charge = source.charge
	post = source.post
	banner = source.carries_banner
	var hero := HeroesDef.find(source.hero)
	lead = hero if hero != null and hero.lead_radius > 0 else null
	mounted = source.is_riding()
	refuge = source.home.entrance_cell() if source.home != null else Worker.NO_POST


## Still standing on the field.
func is_active() -> bool:
	return not (dead or down or fled)


func is_enemy() -> bool:
	return enemy != null


## True while standing on the spot they were ordered to.
func at_post() -> bool:
	return post != Worker.NO_POST and tile == post


static func _level(source: Worker, skill_id: StringName) -> int:
	if source.type == null or source.type.skills == null:
		return 0
	for skill in source.type.skills.skills:
		if skill.id == skill_id:
			return source.skills.level(skill)
	return 0


## A separate fighter with the same numbers and its own walker.
func copy(service: PathfindingService) -> Combatant:
	var other := Combatant.new()
	for property in get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and property.name != "walker":
			other.set(property.name, get(property.name))
	other.walker.position = walker.position
	other.walker.previous_position = walker.position
	other.walker.speed = walker.speed
	other.walker.speed_factor = func(at: Vector2) -> float:
		return service.speed_factor(Vector2i(floori(at.x), floori(at.y)))
	other.goal = Worker.NO_POST
	other.provoker = null
	return other
