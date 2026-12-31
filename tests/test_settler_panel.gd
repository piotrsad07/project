extends SceneTree
## The settler panel on its own (no Main): header texts, Overview cards, Hunger, trait chips,
## gender sign and portrait, Skills rows, the Jobs drop-down moving a worker through commands,
## tabs, live refresh on state_changed, close and hide.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_settler_panel.gd

var _failures: int = 0
var _unit: UnitDef = load("res://data/units/worker.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _woodcutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _building_skill: SkillDef = load("res://data/skills/building.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	var state := GameState.new(MapData.new(40, 40))
	var system := WorkerSystem.new(state, PathfindingService.new(state, _terrain))
	system.set_hunger_def(load("res://data/hunger.tres"))
	var house := state.add_building(_house, Vector2i(5, 5))
	var worker := system.spawn_worker(_unit, house)
	if worker == null:
		worker = system.spawn_worker_at(_unit, Vector2i(10, 10))
		worker.home = house
	var panel := SettlerPanel.new()
	root.add_child(panel)
	panel.setup(state, system)
	_check(not panel.visible, "the panel starts hidden")
	panel.show_worker(worker)
	_test_header(panel, worker)
	_test_overview(panel, worker, system, house)
	_test_skills(panel, worker)
	_test_jobs(panel, worker, state, system)
	_test_overview_and_priorities_lines(panel)
	_test_social_line(panel, worker, state, system)
	_test_rename_and_family(panel, worker, state)
	_test_tabs_and_close(panel, worker)
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_header(panel: SettlerPanel, worker: Worker) -> void:
	_check(panel.visible and panel.shown_worker() == worker, "show_worker shows the panel")
	_check(panel.name_text() == worker.display_name, "the name is shown (%s)" % panel.name_text())
	_check(panel.subtitle_text() == "Hauler, age %d\nHealth 100 / 100" % worker.age, "job and age (%s)" % panel.subtitle_text())
	var names: Array[String] = []
	for item in worker.traits:
		names.append(item.display_name)
	_check(panel.trait_texts() == names and not names.is_empty(), "one chip per trait (%s)" % str(panel.trait_texts()))
	_check(panel.gender_marker().female == worker.is_female() and panel.portrait().female == worker.is_female(), "sign and portrait match the gender")
	worker.gender = Worker.Gender.FEMALE if not worker.is_female() else Worker.Gender.MALE
	panel.refresh()
	_check(panel.gender_marker().female == worker.is_female() and panel.portrait().female == worker.is_female(), "sign and portrait follow a gender change")


func _test_overview(panel: SettlerPanel, worker: Worker, system: WorkerSystem, house: PlacedBuilding) -> void:
	var living := system.workers.filter(func(w: Worker) -> bool: return w.home == house).size()
	var expected := "%s, %s (%d of %d)" % [house.display_name, system.family.house_family(house), living, house.type.beds()]
	_check(panel.value_text("lives_in") == expected, "Lives in: '%s' (%s)" % [expected, panel.value_text("lives_in")])
	_check(panel.value_text("works_at") == "Nowhere (hauler)", "Works at: nowhere")
	_check(panel.value_text("doing_now") == WorkerText.state_text(worker), "Doing now: the worker's state")
	_check(panel.value_text("last_meal") == "Nothing yet", "Last meal: nothing yet")
	_check(panel.hunger_text() == "100 / 100", "full hunger (%s)" % panel.hunger_text())
	worker.hunger = 40.4
	worker.record_meal(load("res://data/resources/berries.tres"))
	worker.state_changed.emit()
	_check(panel.hunger_text() == "40 / 100", "state_changed refreshes hunger at once (%s)" % panel.hunger_text())
	_check(panel.value_text("last_meal") == "Berries, just now", "state_changed refreshes the last meal")
	var homeless := system.spawn_worker_at(_unit, Vector2i(20, 20))
	_check(panel.home_text(homeless) == "Homeless", "no home: 'Homeless'")


func _test_skills(panel: SettlerPanel, worker: Worker) -> void:
	worker.skills.passions.clear()   # a passion would change the experience speed
	var rows := panel.skill_texts()
	_check(rows.size() == worker.type.skills.skills.size(), "one row per skill (%d)" % rows.size())
	_check("Building|Level 0" in rows, "a new worker is Building level 0 (%s)" % str(rows))
	worker.skills.add_xp(_building_skill, _building_skill.xp_per_level * 2.5)
	panel.refresh()
	_check("Building|Level 2" in panel.skill_texts(), "levels show after a refresh (%s)" % str(panel.skill_texts()))


func _test_jobs(panel: SettlerPanel, worker: Worker, state: GameState, system: WorkerSystem) -> void:
	_check(panel.job_choice_texts() == ["No workplace (hauler)"], "no workplaces yet: only 'No workplace'")
	var cutter := state.add_building(_woodcutter, Vector2i(20, 5))
	var texts := panel.job_choice_texts()
	_check(texts.size() == 2 and texts[1].begins_with(cutter.display_name), "a new workplace appears in the drop-down (%s)" % str(texts))
	panel.choose_job(1)
	_check(state.workplace_of(worker) == cutter, "choosing it assigns the worker")
	_check(panel.value_text("works_at") == cutter.display_name, "Works at shows the workplace")
	_check(panel.subtitle_text().begins_with("Woodcutter"), "the job in the header changes (%s)" % panel.subtitle_text())
	panel.choose_job(0)
	_check(state.workplace_of(worker) == null, "'No workplace' unassigns the worker")
	for i in _woodcutter.worker_slots:
		state.execute(AssignWorkerCommand.new(system.spawn_worker_at(_unit, Vector2i(25, 25 + i)), cutter))
	_check(panel.job_choice_texts().size() == 1, "a full workplace is not offered (%s)" % str(panel.job_choice_texts()))


func _test_overview_and_priorities_lines(panel: SettlerPanel) -> void:
	_check(_has_label(panel, "Happiness"), "Overview has the happiness row")
	_check(_has_label(panel, "Job priorities: see the Jobs tab (J)"), "Jobs points to the Jobs tab for priorities")
	_check(not _has_label(panel, "Job priorities come in a later step."), "the old priorities line is gone")


func _has_label(panel: SettlerPanel, text: String) -> bool:
	for node in panel.find_children("*", "Label", true, false):
		if (node as Label).text == text:
			return true
	return false


func _test_social_line(panel: SettlerPanel, worker: Worker, state: GameState, system: WorkerSystem) -> void:
	var social := SocialSystem.new(load("res://data/social.tres"), state, system)
	panel.set_social(social)
	_check(panel.social_text() == "No close friends or feuds yet", "no friends yet")
	var other := system.spawn_worker_at(_unit, Vector2i(10, 10))
	social.add_affinity(worker, other, 15.0)
	panel.refresh()
	_check(panel.social_text() == "Friend: %s." % other.display_name, "the friend line")


func _test_rename_and_family(panel: SettlerPanel, worker: Worker, _state: GameState) -> void:
	worker.partner_id = 0   # random genders may have married them to the settler above
	panel.refresh()
	_check(panel.family_texts() == ["No family yet."], "no family yet (%s)" % [panel.family_texts()])
	panel.open_rename()
	_check(panel.rename_row().visible, "Rename opens the boxes")
	panel.rename_row().type_name("Ada", "Stone")
	panel.rename_row().submit()
	_check(worker.display_name == "Ada Stone" and panel.name_text() == "Ada Stone", "renamed")
	_check(not panel.rename_row().visible, "the boxes close")
	_check(worker.surname == "Stone" and panel.portrait().look_seed == worker.look_name, "same face")
	panel.select_tab(SettlerPanel.Tab.FAMILY)
	_check(panel.current_tab() == SettlerPanel.Tab.FAMILY, "the Family tab")
	panel.select_tab(SettlerPanel.Tab.OVERVIEW)


func _test_tabs_and_close(panel: SettlerPanel, worker: Worker) -> void:
	_check(panel.current_tab() == SettlerPanel.Tab.OVERVIEW, "Overview is the first tab")
	panel.select_tab(SettlerPanel.Tab.SKILLS)
	_check(panel.current_tab() == SettlerPanel.Tab.SKILLS, "select_tab switches tabs")
	var closed := [false]
	panel.close_requested.connect(func() -> void: closed[0] = true)
	(panel.find_child("Close", true, false) as Button).pressed.emit()
	_check(closed[0], "the X button asks to close")
	panel.show_worker(null)
	_check(not panel.visible and panel.shown_worker() == null, "show_worker(null) hides the panel")
	_check(not worker.state_changed.is_connected(panel.refresh), "the hidden panel stops listening to the worker")


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)
