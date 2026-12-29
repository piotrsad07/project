class_name QualityGoods
extends RefCounted
## Every tier of a good with `has_quality` is its own good ("Fine tools"), made here from the
## plain one and data/quality.tres, so a new tier or good needs no other files.

const PATH := "res://data/quality.tres"

## plain good -> its better versions, worst first
static var _made: Dictionary = {}


static func def() -> QualityDef:
	return load(PATH) as QualityDef


## The better versions of a plain good, worst first (empty for every other good).
static func variants(base: ResourceDef) -> Array[ResourceDef]:
	var result: Array[ResourceDef] = []
	if base == null or not base.has_quality:
		return result
	if not _made.has(base):
		var made: Array[ResourceDef] = []
		for quality_tier in def().tiers:
			var good := base.duplicate() as ResourceDef
			good.id = StringName("%s_%s" % [base.id, quality_tier.id])
			good.display_name = "%s %s" % [quality_tier.display_name, base.display_name.to_lower()]
			good.silver_value = base.silver_value * quality_tier.price_multiplier
			good.has_quality = false
			good.base = base
			good.tier = quality_tier
			made.append(good)
		_made[base] = made
	result.assign(_made[base])
	return result


## The plain good a better version comes from (other goods: themselves).
static func base_of(good: ResourceDef) -> ResourceDef:
	return good.base if good != null and good.base != null else good


## The goods with each one's better versions right after it.
static func with_variants(goods: Array) -> Array[ResourceDef]:
	var result: Array[ResourceDef] = []
	for good: ResourceDef in goods:
		if good != null and good.base != null:
			continue   # added after its plain good
		result.append(good)
		result.append_array(variants(good))
	return result


## Every version of a plain good, the best first.
static func best_first(base: ResourceDef) -> Array[ResourceDef]:
	var result := variants(base)
	result.reverse()
	result.append(base)
	return result


## The tier with this id, or null (plain).
static func tier(id: StringName) -> QualityTierDef:
	for entry in def().tiers:
		if entry.id == id:
			return entry
	return null


## What a crafter of this level turns out: the plain good or a better one.
static func roll(base: ResourceDef, level: int, rng: RandomNumberGenerator) -> ResourceDef:
	var levels := def().levels
	var goods := variants(base)
	var dice := rng.randf() * 100.0
	for i in range(goods.size() - 1, -1, -1):
		dice -= goods[i].tier.chance_at(level, levels)
		if dice < 0.0:
			return goods[i]
	return base
