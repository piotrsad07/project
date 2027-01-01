class_name CommandCodec
extends RefCounted
## Turns a player command into plain data (for the action recording) and back again.
## Every command class has one line in ARGS: the variables that hold what its _init() was given,
## in the same order. A new command needs a new line here (test_action_replay checks that).

const ARGS: Dictionary[String, Array] = {
	"toggle_dummy_raider_command": ["_system", "cell"],
	"attack_command": ["_system", "workers", "enemy_id"],
	"set_battle_order_command": ["_system", "workers", "charge", "formation"],
	"set_making_command": ["cell", "good"],
	"set_gear_command": ["worker", "slot", "good"],
	"set_banner_command": ["_system", "worker", "on"],
	"simulate_battle_command": ["_system"],
	"retreat_command": ["_system"],
	"parley_command": ["_system"],
	"ransom_command": ["_system"],
	"recruit_prisoner_command": ["_system", "index"],
	"release_prisoner_command": ["_system", "index"],
	"accept_master_command": ["_stories"],
	"ask_to_stay_command": ["_stories"],
	"bless_journey_command": ["_stories"],
	"decline_master_command": ["_stories"],
	"add_resources_command": ["amounts"],
	"answer_letter_command": ["choice_index", "_system", "_pathfinding", "_unit"],
	"assign_worker_command": ["worker", "building"],
	"autumn_hunt_command": ["lodge"],
	"buy_map_piece_command": [],
	"build_first_command": ["cell", "first"],
	"copy_workplace_settings_command": ["cell"],
	"demolish_building_command": ["cell"],
	"dismiss_need_command": ["key", "hours"],
	"dismount_command": ["worker"],
	"forward_hour_command": [],
	"found_village_command": ["_system", "_pathfinding"],
	"grant_wish_command": ["index"],
	"haggle_command": ["_market"],
	"judge_quarrel_command": ["_stories", "winner_id"],
	"hold_feast_command": ["_feast"],
	"march_command": ["_system", "workers", "target"],
	"release_post_command": ["workers"],
	"mark_clearing_command": ["rect"],
	"merge_cell_command": ["cell", "population"],
	"move_building_command": ["cell", "grid_position", "rotation_degrees"],
	"name_place_command": ["cell", "place_name"],
	"pause_game_command": [],
	"pause_site_command": ["cell", "pause"],
	"pause_workplace_command": ["cell", "pause"],
	"place_building_command": ["building_type", "grid_position", "rotation_degrees", "planned"],
	"place_field_command": ["building", "rect"],
	"place_layout_command": ["layout", "origin", "as_plan"],
	"place_offered_road_command": ["road_type", "cells"],
	"place_road_command": ["road_type", "cell"],
	"place_road_line_command": ["road_type", "cells"],
	"queue_research_command": ["research", "queued"],
	"rebuild_burnt_command": ["as_plan"],
	"remove_field_command": ["building", "rect"],
	"remove_road_command": ["cell"],
	"rename_settler_command": ["system", "worker", "first_name", "surname"],
	"reveal_deposits_command": ["material_id"],
	"ride_horse_command": ["worker", "stable"],
	"send_expedition_command": ["_stories", "ids", "cell", "place"],
	"found_outpost_command": ["_caravans", "cell", "ids"],
	"recall_outpost_command": ["_caravans", "cell"],
	"send_caravan_command": ["_caravans", "place", "give", "take", "ids"],
	"raid_caravan_command": ["_caravans", "place", "ids"],
	"arrange_match_command": ["_matches", "place", "settler_id"],
	"escort_family_command": ["_caravans", "ids"],
	"set_crop_command": ["building", "crop"],
	"set_hours_command": ["building", "length", "shift"],
	"set_lesson_command": ["building", "skill"],
	"set_rotation_command": ["building", "crops"],
	"set_travellers_command": ["closed"],
	"set_food_order_command": ["foods"],
	"set_for_trade_command": ["resource", "for_trade"],
	"set_game_speed_command": ["step"],
	"set_home_command": ["_system", "worker", "house", "swap_with"],
	"set_keep_amount_command": ["resource", "amount"],
	"set_mix_foods_command": ["mix"],
	"set_pause_goal_command": ["kind", "resource", "research", "amount"],
	"set_pinned_command": ["_system", "worker", "pinned"],
	"set_production_limit_command": ["resource", "limit"],
	"set_site_builders_command": ["cell", "builders"],
	"set_reserve_command": ["resource", "amount"],
	"set_skill_level_command": ["worker", "skill", "level"],
	"set_standing_order_command": ["resource", "order", "target"],
	"set_storehouse_goods_command": ["cell", "resources", "accept"],
	"set_auto_welcome_command": ["welcome"],
	"set_village_priority_command": ["_system", "kind", "level"],
	"set_work_area_command": ["building", "rect"],
	"set_work_priority_command": ["worker", "kind", "level"],
	"set_worker_places_command": ["cell", "places"],
	"start_all_planned_command": [],
	"start_building_command": ["cell"],
	"start_fire_command": ["fire", "building"],
	"start_research_command": ["research"],
	"swap_jobs_command": ["first", "second"],
	"toggle_charter_command": ["rule_id"],
	"toggle_pause_command": [],
	"pay_for_peace_command": ["place_id"],
	"place_wall_line_command": ["building_type", "cells", "planned"],
	"ring_bell_command": ["_system"],
	"trade_command": ["_market", "give", "take"],
	"turn_away_stranger_command": [],
	"unassign_worker_command": ["worker"],
	"undo_placement_command": [],
	"upgrade_building_command": ["cell"],
	"welcome_stranger_command": ["_system"],
}


## {"c": command name, "a": [arguments]}, or {} if the command can't be written down.
## Call it before the command is applied: afterwards a building or settler may be gone.
static func encode(command: Command, state: GameState, system: WorkerSystem) -> Dictionary:
	var script := command.get_script() as GDScript
	var command_name := script.resource_path.get_file().get_basename()
	if not ARGS.has(command_name):
		return {}
	var args: Array = []
	for property: String in ARGS[command_name]:
		var encoded: Variant = _encode_value(command.get(property), state, system)
		if encoded is String and encoded == "?":
			return {}
		args.append(encoded)
	return {"c": command_name, "a": args}


## The command again, pointing at the matching things in `state`. `services` holds the helper
## objects some commands need, by class name. Null if the entry can't be rebuilt.
static func decode(entry: Dictionary, state: GameState, system: WorkerSystem, services: Dictionary) -> Command:
	var command_name := str(entry.get("c", ""))
	if not ARGS.has(command_name):
		return null
	var args: Array = []
	for raw: Variant in entry["a"]:
		args.append(_decode_value(raw, state, system, services))
	var script := load("res://logic/%s.gd" % command_name) as GDScript
	return script.callv("new", args) as Command


## Plain data for one argument, or "?" if there is no way to write it down.
static func _encode_value(value: Variant, state: GameState, system: WorkerSystem) -> Variant:
	match typeof(value):
		TYPE_NIL:
			return null
		TYPE_BOOL, TYPE_INT, TYPE_FLOAT:
			return value
		TYPE_STRING:
			return {"s": value}
		TYPE_STRING_NAME:
			return {"sn": str(value)}
		TYPE_VECTOR2I:
			return {"v": [value.x, value.y]}
		TYPE_RECT2I:
			return {"r": [value.position.x, value.position.y, value.size.x, value.size.y]}
		TYPE_ARRAY:
			return _encode_array(value, state, system)
		TYPE_DICTIONARY:
			return _encode_dictionary(value, state, system)
		TYPE_OBJECT:
			return _encode_object(value, state, system)
	return "?"


static func _encode_array(value: Array, state: GameState, system: WorkerSystem) -> Variant:
	var items: Array = []
	for item: Variant in value:
		items.append(_encode_value(item, state, system))
	var script: Variant = value.get_typed_script()
	return {"arr": items, "type": [value.get_typed_builtin(), str(value.get_typed_class_name()),
			script.resource_path if script != null else ""]}


static func _encode_dictionary(value: Dictionary, state: GameState, system: WorkerSystem) -> Variant:
	var pairs: Array = []
	for key: Variant in value:
		pairs.append([_encode_value(key, state, system), _encode_value(value[key], state, system)])
	var key_script: Variant = value.get_typed_key_script()
	var value_script: Variant = value.get_typed_value_script()
	return {"dict": pairs,
			"key": [value.get_typed_key_builtin(), str(value.get_typed_key_class_name()),
					key_script.resource_path if key_script != null else ""],
			"value": [value.get_typed_value_builtin(), str(value.get_typed_value_class_name()),
					value_script.resource_path if value_script != null else ""]}


static func _encode_object(value: Object, state: GameState, _system: WorkerSystem) -> Variant:
	if value == null:
		return null
	if value is Worker:
		return {"worker": (value as Worker).settler_id}
	if value is PlacedBuilding:
		var index := state.buildings.find(value)
		if index >= 0:
			return {"building": index}
		return "?"
	if value is WorkerSystem:
		return {"service": "system"}
	for service: Array in [[PathfindingService, "pathfinding"], [FeastService, "feast"],
			[Market, "market"], [FireSystem, "fire"], [LifeStories, "stories"],
			[CaravanSystem, "caravans"]]:
		if is_instance_of(value, service[0]):
			return {"service": service[1]}
	if value is ResourceDef and (value as ResourceDef).base != null:
		return {"good": String((value as ResourceDef).id)}
	if value is Resource and not (value as Resource).resource_path.is_empty():
		return {"res": (value as Resource).resource_path}
	return "?"


static func _decode_value(raw: Variant, state: GameState, system: WorkerSystem, services: Dictionary) -> Variant:
	if raw is float:
		# JSON has only floats; whole ones become ints again, 0.5 (the half speed) stays.
		return int(raw) if raw == floorf(raw) else raw
	if not raw is Dictionary:
		return raw
	var data := raw as Dictionary
	if data.has("s"):
		return str(data["s"])
	if data.has("sn"):
		return StringName(data["sn"])
	if data.has("v"):
		return Vector2i(int(data["v"][0]), int(data["v"][1]))
	if data.has("r"):
		return Rect2i(int(data["r"][0]), int(data["r"][1]), int(data["r"][2]), int(data["r"][3]))
	if data.has("arr"):
		var items: Array = []
		for item: Variant in data["arr"]:
			items.append(_decode_value(item, state, system, services))
		var type: Array = data["type"]
		if int(type[0]) == TYPE_NIL:
			return items
		return Array(items, int(type[0]), StringName(type[1]), _script(type[2]))
	if data.has("dict"):
		var pairs: Dictionary = {}
		for pair: Array in data["dict"]:
			pairs[_decode_value(pair[0], state, system, services)] = _decode_value(pair[1], state, system, services)
		var key: Array = data["key"]
		var value: Array = data["value"]
		return Dictionary(pairs, int(key[0]), StringName(key[1]), _script(key[2]),
				int(value[0]), StringName(value[1]), _script(value[2]))
	if data.has("worker"):
		return system.worker_by_id(int(data["worker"]))
	if data.has("building"):
		return state.buildings[int(data["building"])]
	if data.has("service"):
		return system if data["service"] == "system" else services[data["service"]]
	if data.has("good"):
		return (load("res://data/resource_catalog.tres") as ResourceCatalog).find(StringName(data["good"]))
	return load(data["res"])


static func _script(path: String) -> Variant:
	return null if path.is_empty() else load(path)
