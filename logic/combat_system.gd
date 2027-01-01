class_name CombatSystem
extends RefCounted
## Fights in the village, and what they leave behind: health, bleeding, healing, death and
## lasting injuries. A Battle decides what happens on the field; this class is the one place
## it reaches the settlers. All dice are seeded, so a test or a replay gets the same fight.
## No nodes.

## Enemies came, or went.
signal enemies_changed
signal battle_started
## The report: {"dead": Array[String], "injured": Array[String], "enemies_killed": int,
## "enemies_fled": int, "arrows_used": int}.
signal battle_ended(report: Dictionary)
## A settler was killed; `line` is the memorial sentence.
signal died(worker: Worker, line: String)
signal enemy_beaten(enemy: Combatant)
## A settler is about to die and is still in the village.
signal falling(worker: Worker)

var def: CombatDef = load("res://data/combat.tres")
## The dice. Set rng.seed in tests.
var rng := RandomNumberGenerator.new()
## The healers who stop bleeding and speed healing (null = nobody can).
var healers: IllnessSystem
## Who is friends with whom (set by SocialSystem; null = nobody).
var social: SocialSystem
## The fight going on (null = no enemies on the map).
var battle: Battle
var _state: GameState
var _system: WorkerSystem
var _service: PathfindingService
var _next_enemy_id := 1
var _dead: Array[String] = []
var _arrows_used := 0
var _enemy_service: PathfindingService


func _init(state: GameState, system: WorkerSystem, service: PathfindingService) -> void:
	_state = state
	_system = system
	_service = service
	rng.randomize()
	state.clock.hour_changed.connect(func(_hour: int) -> void: on_new_hour())
	state.clock.day_changed.connect(func(_day: int) -> void: on_new_day())


func is_fighting() -> bool:
	return battle != null


func enemies() -> Array[Combatant]:
	return battle.enemies() if battle != null else ([] as Array[Combatant])


## The enemy standing on or next to this tile, or null.
func enemy_at(cell: Vector2i) -> Combatant:
	for enemy in enemies():
		var away := (enemy.tile - cell).abs()
		if maxi(away.x, away.y) <= 1:
			return enemy
	return null


## Raiders' routes: the same ground with the gates shut. Made when first needed.
func enemy_service() -> PathfindingService:
	if _enemy_service == null:
		_enemy_service = PathfindingService.new(_state, _service.terrain_catalog(), true)
	return _enemy_service


## Puts a raid on the map: these enemies come for the goods at `loot`.
func start_raid(kinds: Array[EnemyDef], at: Vector2i, loot: Vector2i) -> void:
	start_battle(kinds, at)
	set_raid(loot)


## The fight at a bandit camp: these guards stay near it.
func start_camp(kinds: Array[EnemyDef], at: Vector2i) -> void:
	start_battle(kinds, at)
	if battle != null:
		battle.guard_tile = at


## Makes the fight a raid on `loot` (also after a load).
func set_raid(loot: Vector2i) -> void:
	if battle != null:
		battle.loot_tile = loot
		_find_barriers()


## Every second raider goes for the pen at `at` instead.
func set_stock(at: Vector2i) -> void:
	if battle == null:
		return
	battle.stock_tile = at
	var raiders := battle.enemies()
	for i in range(1, raiders.size(), 2):
		raiders[i].after_stock = true


## Puts enemies on the map around this tile (the fight starts, or they join it).
func start_battle(kinds: Array[EnemyDef], at: Vector2i) -> void:
	for i in kinds.size():
		var spot: Variant = _service.nearest_walkable(at + Vector2i(i % 3, int(i / 3.0)))
		if spot != null:
			add_enemy(kinds[i], spot)
	enemies_changed.emit()


func add_enemy(kind: EnemyDef, at: Vector2i) -> Combatant:
	if battle == null:
		_open()
	var enemy := Combatant.for_enemy(kind, _next_enemy_id, at)
	_next_enemy_id += 1
	enemy.walker.speed_factor = func(point: Vector2) -> float:
		return _service.speed_factor(Vector2i(floori(point.x), floori(point.y)))
	battle.fighters.append(enemy)
	return enemy


## Takes every enemy off the map at once (debug key).
func clear_enemies() -> void:
	if battle != null:
		for enemy in battle.enemies():
			enemy.fled = true
		_finish()


func tick(delta: float) -> void:
	if battle == null:
		return
	_sync()
	_find_traps()
	if battle.is_raid():
		_find_barriers()
	battle.step(delta)
	if battle == null:
		return
	for fighter in battle.fighters:
		if fighter.worker != null and fighter.engaged and not fighter.dead:
			fighter.worker.tile = fighter.tile
		# Someone who has run away is out of the fight and back to their life.
		if fighter.worker != null and fighter.fled and fighter.worker.task is FightTask \
				and _system.workers.has(fighter.worker):
			fighter.worker.release_post()
			fighter.worker.finish_task()
	if not battle.is_raid() and battle.defenders().is_empty():
		battle.enemies_flee()   # nobody to stop them: they leave
		for enemy in battle.enemies():
			if enemy_service().find_path(enemy.tile, enemy.flee_to).is_empty():
				enemy.fled = true
	if battle.enemies().is_empty() or battle.guard_abandoned():
		_finish()


## Ran from the fight that is still going on.
func has_fled(worker: Worker) -> bool:
	return battle != null and battle.fighters.any(func(f: Combatant) -> bool: return f.worker == worker and f.fled)


## Orders for a settler who is fighting: walk to their new post first.
func order_march(worker: Worker) -> void:
	var fighter := _fighter(worker)
	if fighter != null:
		fighter.marching = true
		fighter.order_id = 0
		fighter.provoker = null
		fighter.goal = Worker.NO_POST


## Sends these settlers at one enemy. Returns how many go.
func order_attack(workers: Array[Worker], enemy_id: int) -> int:
	if battle == null or battle.by_id(enemy_id) == null:
		return 0
	_sync()
	var sent := 0
	for worker in workers:
		var fighter := _fighter(worker)
		if fighter != null:
			fighter.order_id = enemy_id
			fighter.marching = false
			sent += 1
	return sent


## Takes health; 0 kills, unless the village is down to its last few adults.
func hurt(worker: Worker, damage: int) -> void:
	var was_injured := is_injured(worker)
	worker.health = maxi(worker.health - damage, 0)
	if worker.health == 0:
		if _adults() <= def.spared_adults:
			worker.health = 1
			worker.bleed_hours = -1
		else:
			kill(worker)
			return
	_refresh(worker)
	if not was_injured and is_injured(worker):
		_state.messages.add(&"people", "%s is injured" % worker.display_name, worker)


func kill(worker: Worker) -> void:
	var line := def.death_text.format({"name": worker.display_name, "age": worker.age, "day": _state.clock.day()})
	_dead.append(worker.display_name)
	_state.life.memorials.append(line)
	_state.life.drop_wishes_of(worker.settler_id)
	falling.emit(worker)
	_system.remove_worker(worker)
	died.emit(worker, line)


## A second wound while bleeding adds nothing.
func start_bleeding(worker: Worker) -> void:
	if worker.is_bleeding():
		return
	worker.bleed_hours = 0
	_state.messages.add(&"people", "%s is bleeding" % worker.display_name, worker)
	worker.state_changed.emit()


func is_injured(worker: Worker) -> bool:
	return worker.health < def.injured_below


## Every wound costs blood; then a healer with a remedy, or time, closes it.
func on_new_hour() -> void:
	for worker in _system.workers:
		if worker.is_lying():
			worker.lying_hours += 1
			if worker.lying_hours >= def.lie_hours:
				worker.get_up()
	for worker in _system.workers.duplicate():
		if not worker.is_bleeding():
			continue
		worker.bleed_hours += 1
		hurt(worker, def.bleed_per_hour)
		if not worker.is_bleeding():
			continue
		var treated := healers != null and healers.has_healer() and healers.use_remedy()
		if treated or (def.bleed_stops_after_hours > 0 and worker.bleed_hours >= def.bleed_stops_after_hours):
			worker.bleed_hours = -1
			worker.state_changed.emit()


## On a day of rest everyone with a weapon practises.
func drill() -> void:
	if not _system.life.is_rest_day():
		return
	var count := 0
	for worker in _system.workers:
		if worker.weapon == null or not worker.can_march() or worker.is_gravely_ill():
			continue
		var skills: Array[StringName] = [&"melee", &"defence"]
		if worker.weapon.shot_range > 0:
			skills.append(&"ranged")
		practise(worker, def.drill_xp, skills)
		count += 1
	if count > 0:
		_state.messages.add(&"people", "%d drilled on the day of rest" % count)


## Experience in these fighting skills, from practice (guards and the drill).
static func practise(worker: Worker, xp: float, ids: Array[StringName]) -> void:
	if worker.type.skills == null:
		return
	for skill: SkillDef in worker.type.skills.skills:
		if skill.id in ids:
			worker.skills.add_xp(skill, xp, worker.stat(Stats.XP_RATE, skill))


## A night's healing for everyone who isn't bleeding; a healer's care adds more.
func on_new_day() -> void:
	drill()
	var places := healers.healer_count() * healers.def.patients_per_healer if healers != null else 0
	for worker in _system.workers:
		if worker.health >= def.max_health or worker.is_bleeding():
			continue
		var healed := def.heal_per_day
		if places > 0 and healers.use_remedy():
			places -= 1
			healed += def.healer_heal_per_day
		worker.health = mini(worker.health + healed, def.max_health)
		_refresh(worker)


## Gives every settler the speeds that go with their health (also used after a load).
func apply() -> void:
	for worker in _system.workers:
		_refresh(worker)


## Writes the outcome of a simulated copy of the fight to the village and ends the fight.
func apply_result(result: Battle) -> void:
	if battle == null:
		return
	for fighter in result.fighters:
		if fighter.worker != null and _system.workers.has(fighter.worker) and fighter.engaged:
			if fighter.dead:
				fighter.worker.tile = fighter.tile   # the grave is where they fell
				kill(fighter.worker)
			else:
				_write(fighter)
	for cell in result.broken:
		_on_broke(cell)
	for cell in result.sprung:
		_on_trapped(cell)
	for fighter in result.fighters:
		if fighter.is_enemy() and fighter.dead:
			var before := battle.by_id(fighter.id)
			if before != null and not before.dead:   # not one beaten before the simulation
				enemy_beaten.emit(fighter)
	battle.fighters = result.fighters
	_finish()


## The fight brought up to date, ready to be copied (null = no fight).
func snapshot() -> Battle:
	if battle != null:
		_sync()
		_find_traps()
		if battle.is_raid():
			_find_barriers()
	return battle


## Settles the whole fight at once, by the same rules, with the game's dice.
func simulate_now() -> void:
	var result := BattleForecast.ready_copy(snapshot(), rng)
	result.simulate()
	apply_result(result)


## Gives up a raid: nobody fights, and every raider leaves with a load.
func retreat() -> void:
	for enemy in enemies():
		enemy.loaded = true
		enemy.fled = true
	_finish()


func _open() -> void:
	battle = Battle.new(def, _state.map, _service, rng)
	battle.enemy_service = enemy_service()
	battle.broke.connect(_on_broke)
	battle.trapped.connect(_on_trapped)
	_dead = []
	_arrows_used = 0
	battle.engaged.connect(_on_engaged)
	battle.hurt.connect(_on_hurt)
	battle.beaten.connect(_on_beaten)
	battle.panicked.connect(func(fighter: Combatant) -> void:
		_state.messages.add(&"people", "%s loses heart and runs" % fighter.worker.display_name, fighter.worker))
	_sync()
	battle_started.emit()


## Keeps the battle's walls and gates in step with the village's, damage kept.
func _find_barriers() -> void:
	var found: Dictionary[Vector2i, int] = {}
	for building in _state.buildings:
		if building.type.wall_health > 0 and not building.is_planned() \
				and (building.type.solid or not building.is_under_construction()):
			var cell := building.grid_position
			found[cell] = battle.barriers.get(cell, building.type.wall_health)
	battle.barriers = found


## Finished stakes, for any enemy.
func _find_traps() -> void:
	var traps: Dictionary[Vector2i, int] = {}
	for building in _state.buildings:
		if building.type.trap_damage > 0 and not building.is_under_construction():
			traps[building.grid_position] = building.type.trap_damage
	battle.traps = traps


func _on_broke(cell: Vector2i) -> void:
	var building := _state.building_at(cell)
	if building != null and building.type.wall_health > 0:
		_state.messages.add(&"region", "Raiders broke through a %s" % building.type.display_name.to_lower())
		_state.remove_building(building)


func _on_trapped(cell: Vector2i) -> void:
	var building := _state.building_at(cell)
	if building != null and building.type.trap_damage > 0:
		_state.messages.add(&"region", "A raider stepped on the stakes")
		_state.remove_building(building)


## Brings the fighters up to date with the village: who can fight, and how they are.
func _sync() -> void:
	var known: Dictionary[Worker, bool] = {}
	for fighter in battle.fighters:
		if fighter.worker == null or not fighter.is_active():
			continue
		known[fighter.worker] = true
		if not _system.workers.has(fighter.worker):
			fighter.fled = true   # left or died some other way
			continue
		fighter.read(fighter.worker, def)
		fighter.hidden = not fighter.engaged and fighter.worker.is_indoors()
		if fighter.engaged and not fighter.worker.task is FightTask:
			_take_up_arms(fighter.worker)
	for worker in _system.workers:
		if known.has(worker) or not worker.can_march() or worker.is_gravely_ill() \
				or battle.fighters.any(func(f: Combatant) -> bool: return f.worker == worker):
			continue
		var fighter := Combatant.for_worker(worker, def)
		fighter.hidden = worker.is_indoors()
		battle.fighters.append(fighter)
	battle.adults = _adults()
	set_sky(battle)
	befriend(battle)
	var foe := _system.raid_story.current_foe() if _system.raid_story != null else ""
	for fighter in battle.fighters:
		fighter.sworn = foe != "" and fighter.worker != null and _state.saga.oaths.get(fighter.id, "") == foe


## Night and today's weather, on a fight in the village or far from it.
func set_sky(fight: Battle) -> void:
	var weather := WeatherService.today(_state.rules.weather, _state.clock)
	var night := _state.clock.is_night()
	var penalty := def.night_arrow_penalty if night else 0.0
	var parts: PackedStringArray = []
	if night:
		parts.append("night")
	if weather != null and weather.arrow_penalty > 0.0:
		penalty += weather.arrow_penalty
		parts.append(weather.display_name.to_lower())
	fight.arrow_penalty = penalty
	fight.sky = " and ".join(parts).capitalize()


## Tells each settler on the field which of the others are their friends.
func befriend(fight: Battle) -> void:
	if social == null:
		return
	var own := fight.fighters.filter(func(f: Combatant) -> bool: return f.worker != null)
	for fighter: Combatant in own:
		var found: Array[int] = []
		for other: Combatant in own:
			if other != fighter and social.are_friends(fighter.worker, other.worker):
				found.append(other.id)
		fighter.friends = found   # a new array: copies share the old one


func _adults() -> int:
	return _system.workers.filter(func(worker: Worker) -> bool: return not worker.is_child()).size()


func _fighter(worker: Worker) -> Combatant:
	if battle == null:
		return null
	for fighter in battle.fighters:
		if fighter.worker == worker and fighter.is_active():
			if not fighter.engaged:
				fighter.engaged = true
				_on_engaged(fighter)
			return fighter
	return null


func _on_engaged(fighter: Combatant) -> void:
	if fighter.worker != null:
		_take_up_arms(fighter.worker)


func _take_up_arms(worker: Worker) -> void:
	worker.stand_down()
	_system.empty_hands(worker)
	worker.begin(FightTask.new(_service))


func _on_hurt(fighter: Combatant) -> void:
	if fighter.worker != null and not fighter.dead:
		_write(fighter)


## The one place a fighter's state goes back to its settler.
func _write(fighter: Combatant) -> void:
	var worker := fighter.worker
	_arrows_used += maxi(worker.ammo_count - fighter.ammo, 0)
	worker.ammo_count = fighter.ammo
	if fighter.health < worker.health:
		hurt(worker, worker.health - maxi(fighter.health, 1))
	if fighter.bleeding:
		start_bleeding(worker)
	worker.state_changed.emit()


func _on_beaten(fighter: Combatant) -> void:
	if fighter.is_enemy():
		enemy_beaten.emit(fighter)
		enemies_changed.emit()
		return
	if fighter.dead:
		kill(fighter.worker)
	else:
		_state.messages.add(&"people", "%s is knocked out" % fighter.worker.display_name, fighter.worker)


## Training, lasting injuries, everyone back to their life, and the report.
func _finish() -> void:
	var ended := battle
	battle = null
	var report := {"dead": _dead.duplicate(), "injured": [], "enemies_killed": 0, "enemies_fled": 0,
			"arrows_used": _arrows_used, "loaded": 0, "stolen": 0, "survivors": [], "ground": [], "downed": []}
	for fighter in ended.fighters:
		fighter.provoker = null   # two pointing at each other would never be freed
		if fighter.attacked > 0 or fighter.dead or fighter.down:
			report["ground"].append(fighter.tile)
		if fighter.is_enemy():
			report["enemies_killed" if fighter.dead else "enemies_fled"] += 1
			if not fighter.dead:
				report["survivors"].append(String(fighter.enemy.id))
			if fighter.loaded and not fighter.dead:
				report["stolen" if fighter.after_stock else "loaded"] += 1
			continue
		var worker := fighter.worker
		if not fighter.engaged or not _system.workers.has(worker):
			continue
		train(worker, fighter)
		if fighter.lowest_health < def.injured_below:
			report["injured"].append(worker.display_name)
			maybe_scar(worker)
		if worker.task is FightTask:
			worker.finish_task()
		if fighter.down and not fighter.dead:
			worker.lie_down()
			report["downed"].append(worker.settler_id)
	enemies_changed.emit()
	battle_ended.emit(report)


func train(worker: Worker, fighter: Combatant) -> void:
	if worker.type.skills == null:
		return
	var seconds := {&"melee": fighter.swings * def.xp_per_swing, &"ranged": fighter.shots * def.xp_per_swing,
			&"defence": fighter.attacked * def.xp_per_swing, &"leadership": def.xp_per_fight}
	for skill in worker.type.skills.skills:
		if seconds.get(skill.id, 0.0) > 0.0:
			worker.skills.add_xp(skill, seconds[skill.id], worker.stat(Stats.XP_RATE, skill))


func maybe_scar(worker: Worker) -> void:
	var missing := def.injuries.filter(func(entry: InjuryDef) -> bool: return not worker.scars.has(entry.id))
	if missing.is_empty() or rng.randf() >= def.scar_chance:
		return
	var injury: InjuryDef = missing[rng.randi() % missing.size()]
	worker.scars.append(injury.id)
	_state.messages.add(&"people", "%s will not fully recover: %s" % [worker.display_name, injury.display_name.to_lower()], worker)
	_refresh(worker)
	worker.state_changed.emit()


func _refresh(worker: Worker) -> void:
	var injured := is_injured(worker)
	var work := def.injured_work_multiplier if injured else 1.0
	var walk := def.injured_walk_multiplier if injured else 1.0
	for scar in worker.scars:
		var injury := def.injury(scar)
		if injury != null:
			work *= injury.work_multiplier
			walk *= injury.walk_multiplier
	worker.set_injury_factors(work, walk)
