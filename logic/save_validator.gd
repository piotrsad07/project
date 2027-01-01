class_name SaveValidator
extends RefCounted
## Checks that every part of a save has the right shape before anything is built from it, so a
## damaged or hand-edited file is refused instead of half loading.
##
## How SHAPE reads: "num" = a finite number, "any_num" = a number (the reader drops infinite
## ones), "str" = text, "bool" = true/false. [x] = a list of x. [a, b, ...] = a fixed row with
## at least those entries. {key: x} = a dictionary whose `key`, if present, is x ("*" = every value).
## Keys not listed are not checked.

const CELL: Array = ["num", "num"]
const TRIPLE: Array = ["num", "num", "num"]

const WORKER: Dictionary = {
	"id": "num", "mother": "num", "father": "num", "godparent": "num",
	"heirloom": {"name": "str", "skill": "str", "family": "str"}, "unit": "str", "name": "str", "x": "num",
	"y": "num", "home": "num", "hero": "str", "home_chosen": "bool", "pinned": "bool",
	"workplace": "num", "joined": "num", "mount": "num", "carried_resource": "str",
	"carried_amount": "num", "hunger": "num", "ill_days": "num", "untreated_days": "num", "health": "num", "bleed_hours": "num", "lying": "num", "ration": "str", "ration_units": "num", "scars": ["str"], "charge": "bool", "formation": "str",
	"tool_left": "num", "tool_fine": "bool", "tool_quality": "str", "clothes_left": "num", "weapon": "str", "shield": "str", "armour": "str", "ammo": "num", "banner": "bool", "gender": "str", "age": "num", "year_days": "num", "traits": ["str"], "days_until_known": "num",
	"ambition": "str", "ambition_skill": "str", "ambition_done": "bool", "rival": "num", "rival_since": "num",
	"last_meal": "str", "hours_since_meal": "num", "recent_meals": ["str"],
	"moments": [{"text": "str", "points": "num", "until_hours": "num"}],
	"post": ["num"],
}

const SHAPE: Dictionary = {
	"difficulty": "str",
	"village": {"name": "str", "cloth": "num", "trim": "num", "pattern": "num", "emblem": "num"},
	"world": {
		"generator_version": "num",
		"settings": {"*": "num"},
		"cells": [CELL],
		"scouted": [CELL],
		"tiles": [TRIPLE],
		"roads": [["num", "num", "str"]],
		"wear": [TRIPLE],
		"growth": [TRIPLE],
		"clearing": [CELL],
		"deposits": [TRIPLE],
		"prospected": ["str"],
	},
	"clock": {"total_hours": "num", "speed": "num", "paused": "bool"},
	"buildings": [{
		"type": "str", "x": "num", "y": "num", "rotation": "facing", "site": "bool", "upgrade": "bool", "move_of": "num",
		"progress": "num", "storage": {"*": "num"}, "has_custom_work_area": "bool",
		"work_area": ["num"], "owner_worker": "num", "name": "str", "cold": "bool", "work_paused": "bool", "status": "str", "stop_reason": "str",
		"closed_places": "num", "builders": "num", "making": "str",
		"past": [{"id": "num", "name": "str", "from": "num", "to": "num", "born": "bool", "end": "str"}],
		"flames": "num", "fire_damage": "num", "crop": "str", "crop_rotation": ["str"], "lesson": "str", "fields_resting": "bool",
		"herd": {"count": "num", "hungry_days": "num", "care": "num", "care_yield": "num", "pending": "num", "manure_pending": "num"},
	}],
	"workers": [WORKER],
	"squads": {"*": ["num"]},
	"enemies": [{"kind": "str", "x": "num", "y": "num", "health": "num", "ammo": "num", "fleeing": "bool", "loaded": "bool", "stock": "bool"}],
	"raids": {
		"alarm": "bool", "mustered": ["num"], "last_day": "num",
		"raid": {"stage": "num", "origin": "str", "leader": "str", "place": "num", "hours": "num", "x": "num", "y": "num", "sx": "num", "sy": "num", "kinds": ["str"]},
	},
	"saga": {
		"marks": [["num", "num", "num", "num"]], "trophies": ["str"], "song_until": "num", "parleys": "num",
		"oaths": {"*": "str"}, "captive": WORKER, "captive_until": "num",
	},
	"bandits": {
		"leader": "str", "beaten": "num", "burned": "num", "released": "num", "jailed": "num", "camp": CELL,
		"garrison": ["str"], "chest": [["str", "num"]], "fighting": "bool", "next_day": "num", "found": "bool", "trail": "num",
		"prisoners": [{"name": "str", "kind": "str", "willing": "num"}],
	},
	"fields": [["num", "num", "num", "num", "str", "num"]],
	"orchards": [TRIPLE],
	"soil": [["num", "num", "str", "num"]],
	"stumps": [CELL],
	"letters": {
		"waiting": "str", "next_day": "num", "seen": ["str"],
		"answered": [{"id": "str", "day": "num", "choice": "str", "story": "str"}],
	},
	"stranger": {
		"unit": "str", "name": "str", "hero": "str", "home": "num", "gender": "str", "age": "num",
		"year_days": "num", "traits": ["str"], "days_until_known": "num", "days_left": "num", "hours_since_meal": "num",
		"last_meal": "str",
	},
	"effects": [{"id": "str", "stat": "str", "amount": "any_num", "until_hours": "any_num"}],
	"road_word": {"score": "num", "quiet_days": "num"},
	"speaker": {
		"id": "num", "year": "num", "work_speed": "num", "move_speed": "num", "hunger_drain": "num",
		"happiness": "num",
	},
	"quarrel": {"a": "num", "b": "num", "days": "num", "next_day": "num", "pairs": {"*": "num"}},
	"production_limits": {"*": "num"},
	"next_settler_id": "num",
	"bonds": [{"a": "num", "b": "num", "chemistry": "num", "score": "num"}],
	"feast": {"last_year": "num"},
	"legacy": {
		"named": ["str"], "made": {"*": "num"}, "known_for": "str", "contest_year": "num",
		"writer": "num", "frames": [{"day": "num", "year": "num", "png": "str"}],
	},
	"ties": {
		"weddings": [["num", "num"]], "last_wedding_day": "num",
		"held": [{"owner": "num", "item": {"name": "str", "skill": "str", "family": "str"}}],
	},
	"stories": {
		"heroes": {"*": "num"}, "asker": "num", "ask_days": "num", "left_day": "num", "return_day": "num",
		"away": WORKER,
		"parties": [{"members": [WORKER]}],
		"outposts": [{"kind": "str", "cell": CELL, "members": [WORKER], "stock": "num", "ready": "num"}],
		"caravans": [{"type": "str", "cell": CELL, "members": [WORKER], "cargo": {"*": "num"}, "start": "num", "arrive": "num",
				"place": "num", "take": {"*": "num"}, "gets": "num", "worth": "num"}],
		"plea": {"place": "num", "until": "num"},
		"their_caravans": [{"from": "num", "to": "num", "cargo": {"*": "num"}, "start": "num", "arrive": "num"}],
		"master": {"phase": "num", "skill": "str", "days": "num", "house": "num", "last_year": "num"},
	},
	"grove": {"cells": [CELL], "days_at_peace": "num", "felled_day": "num"},
	"visitors": {
		"pieces": "num", "offer_day": "num", "cache": CELL, "road_open": "bool", "players_day": "num",
		"painted": [CELL],
	},
	"region": {
		"places": [{"id": "num", "name": "str", "people": "num", "fortune": "num", "cell": CELL, "spot": CELL, "opinion": "num"}],
		"traders": [{"name": "str", "stops": ["num"], "stop": "num", "wants": ["str"], "delayed_until": "num"}],
		"people": [{"name": "str", "place": "num", "day": "num", "heard": "bool"}],
		"news": [{"day": "num", "kind": "str", "place": "num", "text": "str"}],
		"skipped_day": "num", "trade_day": "num",
		# "war" is checked by its own keys; {} (peace) has none of them.
		"war": {"sides": ["num"], "start": "num", "until": "num", "judged": "bool"},
		"match_pending": {"place": "num", "settler": "num", "day": "num", "told": "bool"},
		"war_ended": "num", "lord": "str", "lord_since": "num", "law_day": "num", "toll": "num", "tax": "num",
		"notices": [{"day": "num", "text": "str"}], "annals": [{"year": "num", "lines": ["str"]}],
		"year": "num", "year_start": "num",
	},
	"fire": {"last_day": "num"},
	"chronicle": {
		"entries": [{"day": "num", "kind": "str", "text": "str", "people": ["num"]}],
		"harvests": ["str"],
	},
	"messages": [{"day": "num", "hour": "num", "kind": "str", "text": "str", "who": "num", "cell": CELL}],
	"village_orders": {"priorities": {"*": "num"}, "welcome": "str"},
	"pause_goal": {"kind": "str", "resource": "str", "research": "str", "amount": "num"},
	"food_order": ["str"],
	"mix_foods": "bool",
	"day_tally": {
		"day": "num", "first_day": "num",
		"today": {"made": {"*": "num"}, "used": {"*": "num"}, "rotted": {"*": "num"}},
		"yesterday": {"made": {"*": "num"}, "used": {"*": "num"}, "rotted": {"*": "num"}},
	},
	"history": {
		"first_day": "num",
		"days": {"*": {"made": {"*": "num"}, "used": {"*": "num"}, "rotted": {"*": "num"}}},
		"samples": [["num", "num", "num", "num"]],
	},
	"treasury": {"silver": "num"},
	"market": {
		"keep": {"*": "num"}, "for_trade": ["str"], "visit_day": "num", "purse": "num", "stock": {"*": "num"},
		"orders": {"sell": ["str"], "buy": {"*": "num"}},
		"last_give": {"*": "num"}, "last_take": {"*": "num"},
		"report": {"day": "num", "sold": {"*": "num"}, "bought": {"*": "num"}, "silver": "num", "short": ["str"]},
	},
	"reserve": {"*": "num"},
	"hidden_needs": {"*": "num"},
	"research": {"done": ["str"], "progress": {"*": "num"}, "active": "str", "queue": ["str"]},
	"life": {
		"animals": [CELL], "cats": "num", "dogs": "num",
		"wishes": [{"id": "num", "who": "str", "resource": "str", "amount": "num"}],
		"charter": ["str"], "places": [["num", "num", "str"]], "memorials": ["str"],
		"masterworks": ["str"], "won": "bool", "last_day": "num",
		"dog_friend": "num", "bathed": [["num", "num"]], "fears": [["num", "str", "num"]],
		"debts": [["num", "num"]],
	},
}


static func is_well_formed(data: Dictionary) -> bool:
	return _matches(data, SHAPE)


static func _matches(value: Variant, shape: Variant) -> bool:
	if shape is Dictionary:
		return _matches_dictionary(value, shape)
	if shape is Array:
		return _matches_array(value, shape)
	match shape:
		"num":
			return _is_number(value) and is_finite(value)
		"any_num":
			return _is_number(value)
		"facing":
			# A list of crops: saves that wrote the crop rotation over the facing.
			return _matches(value, ["str"]) if value is Array else _matches(value, "num")
		"str":
			return value is String or value is StringName
	return value is bool


static func _is_number(value: Variant) -> bool:
	return value is int or value is float


static func _matches_dictionary(value: Variant, shape: Dictionary) -> bool:
	if not value is Dictionary:
		return false
	for key in value:
		var wanted: Variant = shape.get(key, shape.get("*"))
		if wanted != null and not _matches(value[key], wanted):
			return false
	return true


static func _matches_array(value: Variant, shape: Array) -> bool:
	if not value is Array:
		return false
	if shape.size() == 1:
		return value.all(func(item: Variant) -> bool: return _matches(item, shape[0]))
	if value.size() < shape.size():
		return false
	for i in shape.size():
		if not _matches(value[i], shape[i]):
			return false
	return true
