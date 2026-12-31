class_name Battle
extends RefCounted
## A fight on the map: who moves where, who hits whom. Works only on its Combatants, so the
## same code runs the live game and a simulation on copies (see simulate()). All dice come
## from `rng`. Nothing here knows about the village. No nodes.

signal engaged(fighter: Combatant)
## Health (and maybe bleeding or ammunition) changed.
signal hurt(fighter: Combatant)
## Killed, or knocked out. The one place a fighter is beaten.
signal beaten(fighter: Combatant)

## Step used by simulate().
const SIMULATION_STEP := 0.1

var def: CombatDef
var service: PathfindingService
var map: MapData
var rng: RandomNumberGenerator
var fighters: Array[Combatant] = []
## Adults alive in the village: at def.spared_adults nobody else can be killed.
var adults: int = 0
var seconds: float = 0.0


func _init(combat_def: CombatDef, map_data: MapData, path_service: PathfindingService,
		dice: RandomNumberGenerator) -> void:
	def = combat_def
	map = map_data
	service = path_service
	rng = dice


## Enemies still on the field.
func enemies() -> Array[Combatant]:
	return fighters.filter(func(fighter: Combatant) -> bool: return fighter.is_enemy() and fighter.is_active())


## Grown settlers still standing, whether they have joined the fight or not.
func defenders() -> Array[Combatant]:
	return fighters.filter(func(fighter: Combatant) -> bool: return not fighter.is_enemy() and fighter.is_active())


func by_id(enemy_id: int) -> Combatant:
	for fighter in fighters:
		if fighter.is_enemy() and fighter.id == enemy_id:
			return fighter
	return null


## Over once one side has nobody left.
func is_over() -> bool:
	return enemies().is_empty() or defenders().is_empty()


func step(delta: float) -> void:
	seconds += delta
	for fighter in fighters:
		if fighter.is_active():
			_act(fighter, delta)


## Sends a fighter away: they walk there and leave the fight.
func flee(fighter: Combatant, to: Vector2i) -> void:
	fighter.fleeing = true
	fighter.flee_to = to


## Every enemy still standing makes for the nearest edge of the map.
func enemies_flee() -> void:
	for fighter in enemies():
		var area := map.rect()
		var at := fighter.tile
		var edges: Array[Vector2i] = [Vector2i(area.position.x, at.y), Vector2i(area.end.x - 1, at.y),
				Vector2i(at.x, area.position.y), Vector2i(at.x, area.end.y - 1)]
		edges.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			return at.distance_squared_to(a) < at.distance_squared_to(b))
		flee(fighter, edges[0])


## The same fight with its own fighters and dice, safe to run to the end.
func copy(dice: RandomNumberGenerator) -> Battle:
	var other := Battle.new(def, map, service, dice)
	other.adults = adults
	for fighter in fighters:
		other.fighters.append(fighter.copy(service))
	return other


## Runs to the end in fixed steps (only ever on a copy).
func simulate() -> void:
	while not is_over():
		if seconds > def.max_fight_seconds:
			for fighter in enemies():
				fighter.fled = true
			return
		step(SIMULATION_STEP)


func _act(fighter: Combatant, delta: float) -> void:
	if not fighter.engaged:
		if not _should_join(fighter):
			return
		fighter.engaged = true
		engaged.emit(fighter)
	fighter.cooldown = maxf(fighter.cooldown - delta, 0.0)
	if fighter.fleeing:
		if not _walk(fighter, fighter.flee_to, delta):
			fighter.fled = true
		return
	if fighter.marching:
		fighter.marching = _walk(fighter, fighter.post, delta)
		return
	var target := _target(fighter)
	if target != null and _distance(fighter, target) <= CombatRules.reach(fighter):
		fighter.walker.stop()
		fighter.goal = Worker.NO_POST
		fighter.walker.face(target.walker.position - fighter.walker.position)
		if fighter.cooldown <= 0.0:
			_attack(fighter, target)
	elif target != null and _goes_after(fighter, target):
		_walk(fighter, target.tile, delta)
	elif not fighter.is_enemy() and fighter.post != Worker.NO_POST:
		_walk(fighter, fighter.post, delta)


func _should_join(fighter: Combatant) -> bool:
	if fighter.hidden:
		return false
	if fighter.order_id != 0 or (fighter.charge and fighter.post != Worker.NO_POST):
		return true
	var near := def.notice_tiles
	if fighter.post != Worker.NO_POST:
		near = maxi(near, CombatRules.reach(fighter))
	return enemies().any(func(enemy: Combatant) -> bool: return _distance(fighter, enemy) <= near)


## The ordered enemy, else the nearest foe that can be reached.
func _target(fighter: Combatant) -> Combatant:
	if fighter.order_id != 0:
		var ordered := by_id(fighter.order_id)
		if ordered != null and ordered.is_active():
			return ordered
		fighter.order_id = 0
	var best: Combatant = null
	for other in fighters:
		if other.is_enemy() == fighter.is_enemy() or not other.is_active() or other.hidden:
			continue
		if (best == null or _distance(fighter, other) < _distance(fighter, best)) \
				and (_distance(fighter, other) <= CombatRules.reach(fighter) or service.connected(fighter.tile, other.tile)):
			best = other
	return best


## Enemies always close in. Settlers do when charging, ordered to, or shot at from afar.
func _goes_after(fighter: Combatant, target: Combatant) -> bool:
	if fighter.is_enemy() or fighter.charge or fighter.order_id != 0:
		return true
	if fighter.provoker != null and fighter.provoker.is_active():
		return true
	# Someone with nowhere to hold fights whoever is close.
	return fighter.post == Worker.NO_POST and _distance(fighter, target) <= def.notice_tiles


## Walks towards a tile. False once there (or if there is no way).
func _walk(fighter: Combatant, to: Vector2i, delta: float) -> bool:
	if fighter.goal != to or not fighter.walker.is_moving():
		if fighter.tile == to:
			return false
		var path := service.find_path(fighter.tile, to)
		if path.is_empty():
			return false
		var waypoints: Array[Vector2] = []
		for cell in PathSmoother.smooth(path, service):
			waypoints.append(Worker.tile_centre(cell))
		fighter.walker.follow(waypoints)
		fighter.goal = to
	return not fighter.walker.advance(delta)


func _attack(attacker: Combatant, target: Combatant) -> void:
	var shot := CombatRules.shoots(attacker, _distance(attacker, target))
	attacker.cooldown = CombatRules.seconds_between(def, attacker)
	if shot:
		attacker.ammo -= 1
		attacker.shots += 1
	else:
		attacker.swings += 1
	target.attacked += 1
	if _distance(attacker, target) > CombatRules.reach(target):
		target.provoker = attacker
	if rng.randf() >= CombatRules.hit_chance(def, attacker, target, shot) \
			or rng.randf() < CombatRules.block_chance(target):
		hurt.emit(attacker)   # an arrow may be gone
		return
	target.health -= CombatRules.damage(def, attacker, shot, rng)
	target.lowest_health = mini(target.lowest_health, target.health)
	if not target.is_enemy() and rng.randf() < def.bleed_chance:
		target.bleeding = true
	if target.health <= 0:
		_beat(target)
	hurt.emit(attacker)
	hurt.emit(target)


func _beat(fighter: Combatant) -> void:
	if not fighter.is_enemy() and adults <= def.spared_adults:
		fighter.health = 1
		fighter.down = true
		fighter.bleeding = false
	else:
		fighter.health = 0
		fighter.dead = true
		if not fighter.is_enemy():
			adults -= 1
	fighter.walker.stop()
	beaten.emit(fighter)


static func _distance(a: Combatant, b: Combatant) -> int:
	var away := (a.tile - b.tile).abs()
	return maxi(away.x, away.y)
