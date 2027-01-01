class_name CombatRules
extends RefCounted
## The hit, damage and timing sums of a fight. Pure: no state, no nodes.


## True if this attack is a shot (a bow or crossbow with something to shoot, not face to face).
static func shoots(attacker: Combatant, distance: int) -> bool:
	return attacker.weapon != null and attacker.weapon.shot_range > 0 and attacker.ammo > 0 and distance > 1


## Tiles this fighter can attack across right now.
static func reach(attacker: Combatant) -> int:
	if attacker.weapon == null:
		return 1
	if attacker.weapon.shot_range > 0:
		return attacker.weapon.shot_range if attacker.ammo > 0 else 1
	return attacker.weapon.reach


static func hit_chance(def: CombatDef, attacker: Combatant, target: Combatant, shot: bool) -> float:
	if shot:
		var cover := target.formation.arrow_cover if target.formation != null and target.at_post() else 0.0
		return clampf((def.ranged_hit_chance + attacker.ranged * def.ranged_hit_per_level
				+ attacker.hunting * def.hunting_hit_per_level) * attacker.aim_factor - cover - target.cover
				+ (def.oath_hit if attacker.sworn else 0.0), 0.05, 0.95)
	return clampf(def.melee_hit_chance + attacker.melee * def.melee_hit_per_level
			- target.defence * def.defence_per_level + (def.oath_hit if attacker.sworn else 0.0), 0.05, 0.95)


static func block_chance(target: Combatant) -> float:
	if target.shield == null:
		return 0.0
	var bonus := target.formation.block_bonus if target.formation != null and target.at_post() else 0.0
	return clampf(target.shield.block_chance * _quality(target.shield) + bonus, 0.0, 0.9)


static func damage(def: CombatDef, attacker: Combatant, shot: bool, rng: RandomNumberGenerator) -> int:
	var weapon := attacker.weapon
	# A bow or crossbow is no use face to face: fists.
	if weapon == null or (weapon.shot_range > 0 and not shot):
		return _scaled(def, attacker, rng.randi_range(def.fist_damage_min, def.fist_damage_max), false)
	return _scaled(def, attacker, rng.randi_range(weapon.damage_min, weapon.damage_max) * _quality(weapon), shot)


## A hit after the target's armour, never less than 1.
static func after_armour(target: Combatant, blow: int) -> int:
	if target.armour == null:
		return blow
	var taken := target.armour.damage_reduction * _quality(target.armour)
	return maxi(roundi(blow * (1.0 - clampf(taken, 0.0, 0.9))), 1)


static func seconds_between(def: CombatDef, attacker: Combatant) -> float:
	var base := attacker.weapon.attack_seconds if attacker.weapon != null else def.fist_seconds
	return base / (1.0 + attacker.agility * def.agility_speed_per_level)


static func _scaled(def: CombatDef, attacker: Combatant, roll: float, shot: bool) -> int:
	if not shot:
		roll *= (1.0 + attacker.melee * def.melee_damage_per_level
				+ attacker.strength * def.strength_damage_per_level) * attacker.damage_factor
	if attacker.sworn:
		roll *= def.oath_damage
	return maxi(roundi(roll), 1)


static func _quality(item: ResourceDef) -> float:
	return item.tier.combat_multiplier if item.tier != null else 1.0
