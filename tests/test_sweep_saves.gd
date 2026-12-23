extends "res://tests/sweep_base.gd"
## Overnight sweep, saves: round trip of the newer parts, missing and legacy keys, and
## damaged files. A damaged save should give null with a reason, or a sane session, and never
## a script error.

const SLOT := "zz_sweep_broken"

var _ctx: SaveContext


func _run() -> void:
	_ctx = _make_context()
	test("full_round_trip_is_stable", _round_trip)
	test("optional_keys_may_be_missing", _optional_keys)
	test("required_keys_missing_gives_reason", _required_keys)
	test("version_1_minimal_save_loads", _version_1)
	test("unreadable_text_gives_reason", _bad_text)
	test("truncated_save_gives_reason", _truncated)
	test("negative_goods_are_dropped", _negative_goods)
	for case_name: String in _type_cases():
		test("wrong_type_" + case_name, _wrong_type.bind(_type_cases()[case_name]))
	for case_name: String in _list_cases():
		test("broken_entry_" + case_name, _broken_entry.bind(_list_cases()[case_name]))
	test("tile_off_the_map", _tile_off_map)
	test("zero_sized_map_is_refused", _zero_map)
	test("infinite_clock_is_refused_or_clamped", _infinite_clock)
	test("worker_values_are_clamped", _worker_values)
	test("infinite_effect_is_refused", _infinite_effect)
	test("unknown_research_ids_are_dropped", _unknown_research)
	test("save_list_survives_a_damaged_file", _save_list)


func _make_context() -> SaveContext:
	var ctx := SaveContext.new()
	ctx.building_catalog = load("res://data/building_catalog.tres")
	ctx.resource_catalog = load("res://data/resource_catalog.tres")
	ctx.road_catalog = load("res://data/road_catalog.tres")
	ctx.unit_catalog = load("res://data/unit_catalog.tres")
	ctx.crop_catalog = load("res://data/crop_catalog.tres")
	ctx.research_catalog = load("res://data/research_catalog.tres")
	ctx.terrain_catalog = load("res://data/terrain_catalog.tres")
	ctx.path_wear_def = load("res://data/path_wear.tres")
	ctx.game_rules = load("res://data/game_rules.tres")
	ctx.clock_def = load("res://data/game_clock.tres")
	ctx.hunger_def = load("res://data/hunger.tres")
	ctx.daily_routine_def = load("res://data/daily_routine.tres")
	ctx.letter_catalog = load("res://data/letter_catalog.tres")
	ctx.social_def = load("res://data/social.tres")
	ctx.warmth_def = load("res://data/warmth.tres")
	return ctx


func _base() -> Dictionary:
	return {"version": 3, "world": {"settings": {}}, "clock": {}, "buildings": [], "workers": []}


func _load(data: Dictionary) -> GameSession:
	return SaveLoadService.from_dictionary(data, _ctx)


## A session with something in every part of the save.
func _rich_save() -> Dictionary:
	var data := _base()
	data["buildings"] = [
		{"type": "storehouse", "x": 40, "y": 40, "storage": {"wood": 20, "stone": 5}, "name": "Old Store"},
		{"type": "house", "x": 46, "y": 40, "storage": {}, "cold": true},
	]
	data["workers"] = [
		{"id": 1, "unit": "worker", "name": "Aldric", "x": 40, "y": 45, "home": 1, "hunger": 61.5,
				"gender": "male", "age": 30, "traits": [], "carried_resource": "", "carried_amount": 0},
		{"id": 2, "unit": "worker", "name": "Odette", "x": 41, "y": 45, "home": 1, "hunger": 80.0,
				"gender": "female", "age": 28, "traits": [], "mother": 0, "father": 0},
	]
	var session := _load(data)
	var state := session.state
	state.clock.advance(1234.5)
	state.add_village_effect(&"sweep", &"work_speed", 0.15, 48.0)
	state.last_feast_year = 2
	state.letters.waiting_id = &"old_mason"
	state.letters.next_day = 9
	state.letters.seen = [&"old_mason"]
	state.chronicle.add(&"sweep", "A line", [session.worker_system.workers[0]])
	state.chronicle.recorded_harvests["wheat:1"] = true
	state.research.done = [&"digging"]
	state.research.progress = {&"milling": 12.5}
	state.research.active = state.research.catalog.find(&"milling")
	state.life.cats = 1
	state.life.wishes = [{"id": 0, "who": "Odette", "resource": "bread", "amount": 4}]
	state.life.places = {Vector2i(3, 4): "The Oak"}
	state.life.memorials = ["Someone"]
	state.life.won = true
	state.life.last_day = state.clock.day()
	session.social.add_affinity(session.worker_system.workers[0], session.worker_system.workers[1], 7.0)
	return SaveLoadService.to_dictionary(session, _ctx)


## What the file would hold, without the wall-clock time.
func _as_file(data: Dictionary) -> Dictionary:
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(data))
	parsed.erase("meta")
	return parsed


func _round_trip() -> void:
	var first := _rich_save()
	var session := _load(JSON.parse_string(JSON.stringify(first)))
	check(session != null, "rich save did not load: " + SaveLoadService.last_error)
	if session == null:
		return
	var a := _as_file(first)
	var b := _as_file(SaveLoadService.to_dictionary(session, _ctx))
	for key: String in a:
		check(str(a[key]) == str(b.get(key)), "'%s' changed:\n   saved %s\n   again %s" % [key, a[key], b.get(key)])
	check(a.size() == b.size(), "keys differ: %s / %s" % [a.keys(), b.keys()])


func _optional_keys() -> void:
	var full := _as_file(_rich_save())
	for key in ["fields", "letters", "effects", "next_settler_id", "bonds", "feast", "chronicle", "research", "life"]:
		var data: Dictionary = full.duplicate(true)
		data.erase(key)
		check(_load(data) != null, "did not load without '%s': %s" % [key, SaveLoadService.last_error])


func _required_keys() -> void:
	for key in ["version", "world", "clock", "buildings", "workers"]:
		var data := _base()
		data.erase(key)
		check(_load(data) == null, "loaded without '%s'" % key)
		check(not SaveLoadService.last_error.is_empty(), "no reason without '%s'" % key)


func _version_1() -> void:
	var data := _base()
	data["version"] = 1
	data["workers"] = [{"unit": "worker", "name": "Aldric", "x": 40, "y": 40}]
	var session := _load(data)
	check(session != null, "version 1 did not load")
	if session != null:
		var worker := session.worker_system.workers[0]
		check(worker.hunger == _ctx.hunger_def.max_hunger, "version 1 worker is not fed")
		check(worker.settler_id > 0, "no settler id given")


func _write_slot(text: String) -> void:
	DirAccess.make_dir_recursive_absolute(SaveSlots.DIR)
	var file := FileAccess.open(SaveSlots.slot_path(SLOT), FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _check_refused(text: String) -> void:
	_write_slot(text)
	check(SaveLoadService.load_slot(_ctx, SLOT) == null, "loaded from %s" % text.left(30))
	check(not SaveLoadService.last_error.is_empty(), "no reason for %s" % text.left(30))
	SaveSlots.delete(SLOT)


func _bad_text() -> void:
	for text in ["", "{", "[]", "null", "not a save", "\"x\"", "{}", "{\"version\": 99}", "{\"version\": \"abc\"}"]:
		_check_refused(text)


func _truncated() -> void:
	var text := JSON.stringify(_rich_save())
	for share in [0.1, 0.5, 0.9, 0.999]:
		_check_refused(text.left(int(text.length() * share)))


func _negative_goods() -> void:
	var data := _base()
	data["buildings"] = [{"type": "storehouse", "x": 40, "y": 40, "storage": {"wood": -5, "nothing": 3}}]
	var session := _load(data)
	var wood: ResourceDef = load("res://data/resources/wood.tres")
	check(session != null and session.state.buildings[0].storage.get_amount(wood) == 0, "negative goods kept")


## Top-level values of the wrong type: the whole key is replaced.
func _type_cases() -> Dictionary:
	return {
		"version": {"version": []}, "settings": {"world": {"settings": []}}, "letters": {"letters": []},
		"effects": {"effects": {}}, "feast": {"feast": []}, "research": {"research": []},
		"chronicle": {"chronicle": []}, "life": {"life": []}, "fields": {"fields": "x"},
		"next_settler_id": {"next_settler_id": []}, "clock_hours": {"clock": {"total_hours": []}},
	}


func _wrong_type(changes: Dictionary) -> void:
	var data := _base()
	data.merge(changes, true)
	var session := _load(data)
	var actual := "%s, last_error='%s', %s" % ["a half-loaded session" if session != null else "null",
			SaveLoadService.last_error, catcher.errors[0] if not catcher.errors.is_empty() else "no script error"]
	expect(catcher.errors.is_empty() and (session != null or not SaveLoadService.last_error.is_empty()),
			"null with a reason (or ignore the bad value), no script error", actual)


## One broken entry inside a list.
func _list_cases() -> Dictionary:
	return {
		"tile_too_short": {"world": {"settings": {}, "tiles": [[1]]}},
		"cell_not_a_pair": {"world": {"settings": {}, "cells": [5]}},
		"building_not_a_dictionary": {"buildings": [5]},
		"worker_not_a_dictionary": {"workers": [5]},
		"effect_not_a_dictionary": {"effects": [5]},
	}


func _broken_entry(changes: Dictionary) -> void:
	_wrong_type(changes)


func _tile_off_map() -> void:
	var data := _base()
	data["world"]["tiles"] = [[99999, 99999, 1]]
	var session := _load(data)
	expect(catcher.errors.is_empty(), "the tile is skipped or the save refused, no script error",
			catcher.errors[0] if not catcher.errors.is_empty() else "")
	check(session != null or not SaveLoadService.last_error.is_empty(), "null without reason")


func _zero_map() -> void:
	var data := _base()
	data["world"]["settings"] = {"width": 0, "height": 0}
	var session := _load(data)
	expect(session == null, "null with a reason for a 0 x 0 map",
			"a session with a %s map" % (str(session.state.map.rect()) if session != null else "?"))


func _infinite_clock() -> void:
	var data := _base()
	data["clock"] = {"total_hours": 1e999}
	var session := _load(data)
	expect(session == null or is_finite(session.state.clock.total_hours), "finite total_hours",
			"total_hours=%s" % (session.state.clock.total_hours if session != null else 0.0))
	data["clock"] = {"speed": 999}
	check(_load(data).state.clock.speed in _ctx.clock_def.speed_steps, "speed 999 accepted")


func _worker_values() -> void:
	var data := _base()
	data["workers"] = [{"unit": "worker", "name": "A", "x": 99999, "y": 99999, "hunger": -500.0,
			"gender": "male", "age": 30, "carried_resource": "wood", "carried_amount": -7}]
	var session := _load(data)
	expect(session != null, "out-of-range worker values are repaired on load", "the save was refused")
	if session == null:
		return
	var worker := session.worker_system.workers[0]
	expect(worker.hunger >= 0.0 and worker.carried_amount >= 0 and session.state.is_on_map(worker.tile),
			"hunger >= 0, carried >= 0, tile on the map",
			"hunger=%s carried=%d tile=%s" % [worker.hunger, worker.carried_amount, worker.tile])


func _infinite_effect() -> void:
	var data := _base()
	data["effects"] = [{"id": "x", "stat": "work_speed", "amount": 1e999, "until_hours": 1e9}]
	var session := _load(data)
	var bonus := session.state.effects.bonus(&"work_speed")
	expect(is_finite(bonus), "finite work speed bonus", "bonus=%s" % bonus)


func _unknown_research() -> void:
	var data := _base()
	data["research"] = {"done": ["no_such"], "progress": {"gone": 5.0}, "active": "gone"}
	var session := _load(data)
	check(session.state.research.active == null, "unknown active research kept")
	expect(session.state.research.done.is_empty() and session.state.research.progress.is_empty(),
			"unknown ids dropped (ResearchService.read says so)",
			"done=%s progress=%s" % [session.state.research.done, session.state.research.progress])


func _save_list() -> void:
	_write_slot("{\"version\": []}")
	var listed := SaveSlots.list()
	SaveSlots.delete(SLOT)
	var good := listed.filter(func(e: Dictionary) -> bool: return e.get("slot", "") == SLOT and not e.get("valid", true))
	var empty := listed.filter(func(e: Dictionary) -> bool: return not e.has("slot")).size()
	expect(catcher.errors.is_empty() and good.size() == 1, "the damaged file is listed as not valid",
			"listed as not valid %d times, %d empty entries in the list, %s" % [good.size(), empty,
			catcher.errors[0] if not catcher.errors.is_empty() else "no error"])
