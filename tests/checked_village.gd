extends "res://tests/year_village.gd"
## Test helper (not a test). The scripted village of year_village.gd that counts its goods after
## every step of the game, remembers its dice and can be saved and loaded in place.

const GoodsCount = preload("res://tests/goods_count.gd")
const Main = preload("res://scripts/main.gd")

var goods := GoodsCount.new()
## One line for each time the goods stopped adding up.
var goods_reports: Array[String] = []
## Called after every step, if set.
var after_step: Callable

var _tree: SceneTree


func start(tree: SceneTree, map_seed: int, with_bread: bool, is_careful: bool) -> void:
	_tree = tree
	await super.start(tree, map_seed, with_bread, is_careful)
	goods.watch(state, system)


func _observe() -> void:
	super._observe()
	check_goods("after a step")
	if after_step.is_valid():
		after_step.call()


## Reports a change in the goods that nothing explains, once.
func check_goods(when: String) -> void:
	var drift := goods.drift()
	if drift.is_empty():
		return
	goods_reports.append("day %d, %s: %s" % [state.clock.day(), when, drift])
	goods.allow(drift)


## The village as the text of a save file.
func save_text() -> String:
	var box := {}
	main._save_paused_free(func(session: GameSession) -> bool:
		box["text"] = JSON.stringify(SaveLoadService.to_dictionary(session, main._make_save_context()))
		return true)
	return box["text"]


## Closes the game and opens it again from a save, the way the Load screen does.
func load_text(text: String) -> void:
	var session := SaveLoadService.from_dictionary(JSON.parse_string(text), main._make_save_context())
	main.free()
	Main.pending_session = session
	MapView.pending_map = session.state.map
	MapView.pending_settings = session.settings
	main = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	main.process_mode = Node.PROCESS_MODE_DISABLED
	_tree.root.add_child(main)
	await _tree.process_frame
	state = main.game_state
	system = main.worker_system
	_feast = FeastService.new(main.feast_def, main.hunger_def, _resources, system)
	_track.clear()
	goods.watch(state, system)


## What a save and a load must keep: the goods, and the people.
func snapshot(meals: bool) -> Dictionary:
	var people: Array = system.workers.map(func(w: Worker) -> String:
		var workplace := state.workplace_of(w)
		return "%d at %s" % [w.settler_id, workplace.grid_position if workplace != null else "-"])
	people.sort()
	# Piles are left out: a load sets down what was in hand with no storehouse to go to.
	var buildings := state.buildings.filter(func(b: PlacedBuilding) -> bool: return not b.type.is_pile).size()
	return {"goods": GoodsCount.held(state, system, meals), "people": people, "buildings": buildings}


## The scripted player's letters hand out goods, which nothing records as made: explain them.
func _answer_letter() -> void:
	state.letters.update(state.clock)
	var letter := state.letters.waiting()
	if letter == null:
		return
	for i in letter.choices.size():
		if state.execute(main._answer_command(i)):
			goods.allow(letter.choices[i].reward)
			_add("letters", 1)
			return
