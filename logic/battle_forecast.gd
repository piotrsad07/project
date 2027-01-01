class_name BattleForecast
extends RefCounted
## What a simulated fight is likely to bring: the same fight run many times on copies with
## their own dice, so nothing in the village or the game's dice changes. Works for any Battle.

var runs: int = 0
var wins: int = 0
## Averages per run.
var dead: float = 0.0
var injured: float = 0.0
## Raiders who get away with a load.
var loaded: float = 0.0
var armed: int = 0
var enemies: int = 0
var own_strength: int = 0
var enemy_strength: int = 0
## Battle.sky: "" in fair daylight.
var sky: String = ""

var win_percent: int:
	get:
		return roundi(100.0 * wins / maxi(runs, 1))


## A copy in which everyone armed (and the banner bearer) has been ordered to charge.
static func ready_copy(battle: Battle, dice: RandomNumberGenerator) -> Battle:
	var other := battle.copy(dice)
	order_charge(other)
	return other


## Everyone armed on the settlers' side goes after the enemy.
static func order_charge(battle: Battle) -> void:
	for fighter in battle.fighters:
		if not fighter.is_enemy() and fighter.is_active() and not fighter.fleeing \
				and (fighter.weapon != null or fighter.banner) and (battle.guard_tile == Worker.NO_POST
				or Battle.tiles_apart(fighter.tile, battle.guard_tile) <= battle.def.camp_reach_tiles):
			fighter.engaged = true
			fighter.charge = true
			fighter.hidden = false


static func of(battle: Battle) -> BattleForecast:
	var forecast := BattleForecast.new()
	forecast.sky = battle.sky
	for fighter in ready_copy(battle, RandomNumberGenerator.new()).fighters:
		if not fighter.is_active():
			continue
		if fighter.is_enemy():
			forecast.enemies += 1
			forecast.enemy_strength += _strength(battle.def, fighter)
		elif fighter.engaged:
			forecast.armed += 1
			forecast.own_strength += _strength(battle.def, fighter)
	var dice := RandomNumberGenerator.new()
	var started := Time.get_ticks_msec()
	for i in battle.def.forecast_runs:
		dice.seed = i + 1
		forecast._add(ready_copy(battle, dice))
		if forecast.runs >= battle.def.forecast_min_runs \
				and Time.get_ticks_msec() - started > battle.def.forecast_budget_ms:
			break
	forecast.dead /= maxi(forecast.runs, 1)
	forecast.injured /= maxi(forecast.runs, 1)
	forecast.loaded /= maxi(forecast.runs, 1)
	return forecast


## Won: the raiders leave with nothing; elsewhere, the enemy is gone and someone still stands.
func _add(fight: Battle) -> void:
	fight.simulate()
	runs += 1
	var carried := 0
	for fighter in fight.fighters:
		fighter.provoker = null   # two pointing at each other would never be freed
		if fighter.is_enemy():
			if fighter.loaded and not fighter.dead and not fighter.after_stock:
				carried += 1
		elif fighter.dead:
			dead += 1
		elif fighter.engaged and fighter.lowest_health < fight.def.injured_below:
			injured += 1
	loaded += carried
	if (carried == 0) if fight.is_raid() else (fight.enemies().is_empty() and not fight.defenders().is_empty()):
		wins += 1


## Health times damage a second: a rough size for one fighter.
static func _strength(def: CombatDef, fighter: Combatant) -> int:
	var weapon := fighter.weapon
	var hit := (def.fist_damage_min + def.fist_damage_max) / 2.0 if weapon == null \
			else (weapon.damage_min + weapon.damage_max) / 2.0
	return roundi(fighter.health * hit / CombatRules.seconds_between(def, fighter) / 10.0)
