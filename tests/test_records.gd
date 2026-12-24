extends SceneTree
## Chronicle filters and size limit, rereading letters, the message tab, life story files and
## the summary after loading, in the real Main scene.
## Run: godot --headless --path . -s res://tests/test_records.gd

const FOLDER := "user://test_stories"

var _failures: int = 0


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_run.call_deferred()


func _run() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var state: GameState = main.get("game_state")
	var system: WorkerSystem = main.get("worker_system")
	var panel: ChroniclePanel = main.get_node("UI/ChroniclePanel")
	var who := system.workers[0]
	_test_filters(state, panel, who)
	_test_letters(main, state, panel)
	_test_messages(state, panel, who)
	_test_story(main, state, system, panel, who)
	_test_trim(state)
	await _test_summary(main, state)
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_filters(state: GameState, panel: ChroniclePanel, who: Worker) -> void:
	state.chronicle.add(&"fire", "A fire broke out.")
	state.chronicle.add(&"something_new", "A new kind.", [who])
	panel.open()
	_check(panel.line_texts().has("A fire broke out.") and panel.line_texts().has("A new kind."), "All shows everything")
	panel.select_filter(&"hardship")
	_check(panel.line_texts().has("A fire broke out.") and not panel.line_texts().has("A new kind."), "Hardship shows the fire only")
	panel.select_filter(&"village")
	_check(panel.line_texts().has("A new kind."), "an unlisted kind counts as village")
	panel.select_filter(&"work")
	_check(panel.line_texts() == [ChroniclePanel.EMPTY_FILTER_TEXT], "an empty filter says so")
	panel.select_filter(&"all")


func _test_letters(main: Node, state: GameState, panel: ChroniclePanel) -> void:
	panel.select_tab(ChroniclePanel.Tab.LETTERS)
	_check(panel.line_texts() == [ChroniclePanel.NO_LETTERS_TEXT], "no letters yet")
	panel.close()
	var letter: LetterDef = state.letters.catalog.letters[0]
	state.letters.waiting_id = letter.id
	var free := -1
	for i in letter.choices.size():
		var command: AnswerLetterCommand = main.call("_answer_command", i)
		if free < 0 and command.is_valid(state):
			free = i
	_check(free >= 0 and state.execute(main.call("_answer_command", free)), "a letter is answered")
	panel.open()
	_check(panel.line_texts().has(letter.body) and panel.line_texts().has("You chose: %s" % letter.choices[free].label),
			"and can be read again")
	var data := SaveLetterSerializer.write(state.letters)
	var box := LetterBox.new()
	box.catalog = state.letters.catalog
	SaveLetterSerializer.apply(JSON.parse_string(JSON.stringify(data)), box)
	_check(box.answered.size() == 1 and box.answered[0].letter_id == letter.id, "answers are saved")
	for i in box.catalog.letters_kept + 3:
		box.remember(letter.id, i, "x", "")
	_check(box.answered.size() == box.catalog.letters_kept, "only the newest answers are kept")
	_check(not SaveValidator.is_well_formed({"letters": {"answered": [{"day": "x"}]}}), "a damaged answer list is refused")


func _test_messages(state: GameState, panel: ChroniclePanel, who: Worker) -> void:
	state.messages.add(&"village", "News about someone", who)
	panel.select_tab(ChroniclePanel.Tab.MESSAGES)
	_check(panel.line_texts().any(func(t: String) -> bool: return t.ends_with("News about someone")), "the Messages tab lists news")
	panel.select_tab(ChroniclePanel.Tab.CHRONICLE)


func _test_story(main: Node, state: GameState, system: WorkerSystem, panel: ChroniclePanel, who: Worker) -> void:
	var path: String = main.call("save_life_story", who.settler_id, FOLDER)
	var text := FileAccess.get_file_as_string(path)
	_check(text.begins_with(who.display_name) and text.contains("Story\n") and text.contains("A new kind."), "a life story file")
	DirAccess.remove_absolute(path)
	var id := who.settler_id
	var full := system.family.full_name(id)
	system.remove_worker(who)
	state.chronicle.add(&"death", "They died.")
	state.chronicle.entries[-1].people.append(id)
	panel.refresh()
	_check(panel.line_texts().has(ChroniclePanel.STORY_LINK_TEXT), "a death line offers the story")
	var dead := LifeStory.text(state, system, id)
	_check(dead.begins_with(full) and dead.contains("They died."), "the dead have a story too")
	_check(LifeStory.text(state, system, 9999).is_empty(), "a stranger id has none")
	panel.close()


func _test_trim(state: GameState) -> void:
	var chronicle := Chronicle.new(state)
	chronicle.def = chronicle.def.duplicate()
	chronicle.def.max_entries = 4
	for kind: StringName in [&"founding", &"birth", &"skill", &"first_job", &"newcomer", &"death"]:
		chronicle.add(kind, String(kind))
	var kinds := chronicle.entries.map(func(e: ChronicleEntry) -> StringName: return e.kind)
	_check(kinds == [&"founding", &"first_job", &"newcomer", &"death"], "minor lines go first, kept ones stay: %s" % [kinds])


func _test_summary(main: Node, state: GameState) -> void:
	_check(main.call("save_to_slot", "records_test", "Test"), "saved")
	main.set("_summary_due", true)
	main.call("show_due_summary")
	var scroll: LoadSummaryScroll = main.get("summary_scroll")
	_check(scroll.is_open() and scroll.line_texts()[0].begins_with("Day %d" % state.clock.day()), "the summary opens")
	_check(scroll.line_texts().has("Lately"), "with the latest chronicle lines")
	scroll.close()
	main.call("show_due_summary")
	_check(not scroll.is_open(), "only once")
	await process_frame
	DirAccess.remove_absolute(SaveSlots.slot_path("records_test"))


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)
