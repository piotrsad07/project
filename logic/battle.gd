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
## A settler's nerve broke and they are running.
signal panicked(fighter: Combatant)
## Raiders hacked through the wall or gate on this tile.
signal broke(cell: Vector2i)
## A raider stepped on the stakes on this tile.
signal trapped(cell: Vector2i)

## Step used by simulate().
const SIMULATION_STEP := 0.1

var def: CombatDef
var service: PathfindingService
var map: MapData
var rng: RandomNumberGenerator
var fighters: Array[Combatant] = []
## Adults alive in the village: at def.spared_adults nobody else can be killed.
var adults: int = 0
## Taken off every shot (night and weather), and what the sky is called ("" = fair).
var arrow_penalty: float = 0.0
var sky: String = ""
var seconds: float = 0.0
## Enemies' routes (shut gates); the settlers' routes unless set.
var enemy_service: PathfindingService
## Where raiders load up; NO_POST = not a raid.
var loot_tile := Worker.NO_POST
## The pen some raiders make for; NO_POST = none.
var stock_tile := Worker.NO_POST
## Walls and gates raiders can hack down: tile -> health left.
var barriers: Dictionary[Vector2i, int] = {}
## The tiles they broke through.
var broken: Array[Vector2i] = []
## Stakes: tile -> damage to the first raider on it. `sprung` are the used ones.
var traps: Dictionary[Vector2i, int] = {}
var sprung: Array[Vector2i] = []
## A camp fight: its guards stay near this tile (NO_POST = not one).
var guard_tile := Worker.NO_POST
var _routed := false


func _init(combat_def: CombatDef, map_data: MapData, path_service: PathfindingService,
		dice: RandomNumberGenerator) -> void:
	def = combat_def
	map = map_data
	service = path_service
	enemy_service = path_service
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
	return guard_abandoned() or enemies().is_empty() or not is_raid() and defenders().is_empty()


## At a camp: no standing settler is near any more.
func guard_abandoned() -> bool:
	return guard_tile != Worker.NO_POST and not defenders().any(func(f: Combatant) -> bool:
		return tiles_apart(f.tile, guard_tile) <= def.camp_reach_tiles)


func is_raid() -> bool:
	return loot_tile != Worker.NO_POST


func step(delta: float) -> void:
	seconds += delta
	_check_rout()
	_check_nerve()
	for fighter in fighters:
		if fighter.is_active():
			_act(fighter, delta)
			if fighter.is_enemy() and traps.has(fighter.tile) and fighter.is_active():
				_spring(fighter)


## Sends a fighter away: they walk there and leave the fight.
func flee(fighter: Combatant, to: Vector2i) -> void:
	fighter.fleeing = true
	fighter.flee_to = to


## A loaded save: this one was running away.
func flee_again(fighter: Combatant) -> void:
	_run_off(fighter)


## Every enemy still standing makes for the nearest edge of the map.
func enemies_flee() -> void:
	for fighter in enemies():
		_run_off(fighter)


## The same fight with its own fighters and dice, safe to run to the end.
func copy(dice: RandomNumberGenerator) -> Battle:
	var other := Battle.new(def, map, service, dice)
	other.adults = adults
	other.arrow_penalty = arrow_penalty
	other.sky = sky
	other.enemy_service = enemy_service
	other.loot_tile = loot_tile
	other.stock_tile = stock_tile
	other.guard_tile = guard_tile
	other.barriers = barriers.duplicate()
	other.traps = traps.duplicate()
	other._routed = _routed
	for fighter in fighters:
		other.fighters.append(fighter.copy(_paths(fighter)))   # raiders walk broken walls
	return other


## Runs to the end in fixed steps (only ever on a copy).
func simulate() -> void:
	var limit := def.max_raid_seconds if is_raid() else def.max_fight_seconds
	while not is_over():
		if seconds > limit:
			if guard_tile == Worker.NO_POST:   # a camp that holds out is not beaten
				for fighter in enemies():
					fighter.fled = true
			break
		step(SIMULATION_STEP)
	for cell in broken:
		enemy_service.refresh_cell(cell)   # only the real fight tears walls down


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
	elif fighter.is_enemy() and is_raid():
		_raid(fighter, delta)
	elif not fighter.is_enemy() and fighter.post != Worker.NO_POST:
		_walk(fighter, fighter.post, delta)
	elif fighter.is_enemy() and guard_tile != Worker.NO_POST and _distance_to_guard(fighter) > 2:
		_walk(fighter, guard_tile, delta)


func _distance_to_guard(fighter: Combatant) -> int:
	return tiles_apart(fighter.tile, guard_tile)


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
		if fighter.is_enemy() and guard_tile != Worker.NO_POST and other != fighter.provoker \
				and tiles_apart(other.tile, guard_tile) > def.camp_reach_tiles:
			continue
		if fighter.is_enemy() and is_raid() and other != fighter.provoker \
				and _distance(fighter, other) > maxi(def.raid_notice_tiles, CombatRules.reach(fighter)):
			continue
		if (best == null or _distance(fighter, other) < _distance(fighter, best)) \
				and (_distance(fighter, other) <= CombatRules.reach(fighter) or _paths(fighter).connected(fighter.tile, other.tile)):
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
		var path := _paths(fighter).find_path(fighter.tile, to)
		if path.is_empty():
			return false
		var waypoints: Array[Vector2] = []
		for cell in PathSmoother.smooth(path, _paths(fighter)):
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
	var leader := _leader_near(attacker)
	if shot:
		target.cover = cover_of(target)
	var chance := CombatRules.hit_chance(def, attacker, target, shot)
	if shot:
		chance = maxf(chance - arrow_penalty, 0.05)
	if leader != null:
		chance += leader.hit_bonus
	if _friend_near(attacker):
		chance += def.friend_hit_bonus
	if rng.randf() >= chance \
			or rng.randf() < CombatRules.block_chance(target):
		hurt.emit(attacker)   # an arrow may be gone
		return
	var blow := CombatRules.after_armour(target, CombatRules.damage(def, attacker, shot, rng))
	if attacker.mounted and not attacker.charged and not shot:
		blow = roundi(blow * def.charge_multiplier)
		attacker.charged = true
	target.health -= blow
	target.lowest_health = mini(target.lowest_health, target.health)
	if not target.is_enemy() and rng.randf() < def.bleed_chance:
		target.bleeding = true
	if target.health <= 0:
		_beat(target)
	hurt.emit(attacker)
	hurt.emit(target)


func _spring(fighter: Combatant) -> void:
	var cell := fighter.tile
	fighter.health -= CombatRules.after_armour(fighter, traps[cell])
	fighter.lowest_health = mini(fighter.lowest_health, fighter.health)
	traps.erase(cell)
	sprung.append(cell)
	trapped.emit(cell)
	if fighter.health <= 0:
		_beat(fighter)
	hurt.emit(fighter)


## Your own ground: a settler beside a wall or gate, else beside a tree, is harder to shoot.
func cover_of(target: Combatant) -> float:
	if target.is_enemy():
		return 0.0
	var trees := 0.0
	for y in range(-1, 2):
		for x in range(-1, 2):
			var cell := target.tile + Vector2i(x, y)
			if barriers.has(cell):
				return def.wall_cover
			if map.in_bounds(cell.x, cell.y) and map.get_tile(cell.x, cell.y) == MapData.Tile.TREE:
				trees = def.tree_cover
	return trees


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
	if not fighter.is_enemy():
		_shake(fighter)
	beaten.emit(fighter)


## A settler fell: the others lose heart, far more if it was the banner.
func _shake(fallen: Combatant) -> void:
	for other in fighters:
		if not other.is_enemy() and other.is_active() and other.engaged:
			other.morale -= def.morale_ally_lost + (def.banner_fall if fallen.banner else 0) \
					+ (def.friend_lost_morale if other.friends.has(fallen.id) else 0)


func banner_stands() -> bool:
	return fighters.any(func(f: Combatant) -> bool: return f.banner and f.engaged and f.is_active())


## The hero leading this settler: one standing within their reach (they don't stack).
func _leader_near(fighter: Combatant) -> HeroDef:
	if fighter.is_enemy():
		return null
	for other in fighters:
		if other != fighter and other.lead != null and other.engaged and other.is_active() \
				and tiles_apart(other.tile, fighter.tile) <= other.lead.lead_radius:
			return other.lead
	return null


func _friend_near(fighter: Combatant) -> bool:
	return not fighter.is_enemy() and fighters.any(func(other: Combatant) -> bool:
		return not other.is_enemy() and other.engaged and other.is_active() \
				and fighter.friends.has(other.id) and tiles_apart(other.tile, fighter.tile) <= def.friend_tiles)


## Settlers with no nerve left run home (the banner bearer never does).
func _check_nerve() -> void:
	var lift := def.banner_morale if banner_stands() else 0
	for fighter in fighters:
		if fighter.is_enemy() or fighter.banner or fighter.fleeing or not fighter.engaged \
				or not fighter.is_active() or fighter.morale + lift > 0:
			continue
		var leader := _leader_near(fighter)
		if leader != null and fighter.morale + lift + leader.morale_bonus > 0:
			continue
		if fighter.refuge == Worker.NO_POST:
			fighter.fled = true
		else:
			flee(fighter, fighter.refuge)
		panicked.emit(fighter)


func _paths(fighter: Combatant) -> PathfindingService:
	return enemy_service if fighter.is_enemy() else service


## Half of the raid beaten: the others run.
func _check_rout() -> void:
	if not is_raid() or _routed:
		return
	var all := fighters.filter(func(f: Combatant) -> bool: return f.is_enemy())
	var lost := all.filter(func(f: Combatant) -> bool: return f.dead).size()
	if lost > 0 and lost >= all.size() * def.raid_flee_losses:
		_routed = true
		enemies_flee()


## A raider with nobody to fight: get to the goods, load up and run; hack a way in if shut out.
func _raid(fighter: Combatant, delta: float) -> void:
	var target := stock_tile if fighter.after_stock and stock_tile != Worker.NO_POST else loot_tile
	if fighter.tile == target:
		fighter.walker.stop()
		fighter.looting += delta
		if fighter.looting >= def.loot_seconds:
			fighter.loaded = true
			_run_off(fighter)
	elif enemy_service.connected(fighter.tile, target):
		_walk(fighter, target, delta)
	else:
		_breach(fighter, delta)


func _breach(fighter: Combatant, delta: float) -> void:
	var best := Worker.NO_POST
	var stand := Worker.NO_POST
	var best_score := INF
	for cell: Vector2i in barriers:
		for side in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var at: Vector2i = cell + side
			if not enemy_service.connected(fighter.tile, at):
				continue
			# Nearest first; between two as near, the weaker one (a gate).
			var score: float = Vector2(at - fighter.tile).length() + barriers[cell] / 100.0
			if score < best_score:
				best_score = score
				best = cell
				stand = at
	if best == Worker.NO_POST:
		_run_off(fighter)
		return
	if fighter.tile != stand:
		_walk(fighter, stand, delta)
		return
	fighter.walker.stop()
	fighter.goal = Worker.NO_POST
	fighter.walker.face(Vector2(best - stand))
	if fighter.cooldown > 0.0:
		return
	fighter.cooldown = CombatRules.seconds_between(def, fighter)
	barriers[best] -= def.wall_damage
	if barriers[best] <= 0:
		barriers.erase(best)
		broken.append(best)
		enemy_service.open_cell(best)
		broke.emit(best)


## One raider makes for the nearest edge of the map.
func _run_off(fighter: Combatant) -> void:
	var area := map.rect()
	var at := fighter.tile
	var edges: Array[Vector2i] = [Vector2i(area.position.x, at.y), Vector2i(area.end.x - 1, at.y),
			Vector2i(at.x, area.position.y), Vector2i(at.x, area.end.y - 1)]
	edges.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return at.distance_squared_to(a) < at.distance_squared_to(b))
	for edge in edges:
		if enemy_service.connected(at, edge):
			flee(fighter, edge)
			return
	flee(fighter, edges[0])


static func _distance(a: Combatant, b: Combatant) -> int:
	return tiles_apart(a.tile, b.tile)


## Tiles between two spots, diagonals counting as one.
static func tiles_apart(a: Vector2i, b: Vector2i) -> int:
	var away := (a - b).abs()
	return maxi(away.x, away.y)
