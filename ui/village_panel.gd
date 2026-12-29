class_name VillagePanel
extends ParchmentScroll
## The Village scroll: every village need, happiness (click a reason to see who has it), wishes to
## grant, the charter, the village's beauty and animals, named places, masterworks and the
## memorial. Buttons run commands; rebuilt each time it opens. It only reads the game.

## A need with somewhere to go was clicked.
signal need_clicked(line: VillageNeeds.Line)
## A settler's name under a happiness reason was clicked.
signal settler_clicked(worker: Worker)
## "Season report and year chart" was pressed.
signal report_requested

## How many of the newest masterworks and memorials are listed.
const LIST_LENGTH := 10

var _state: GameState
var _system: WorkerSystem
var _needs: VillageNeeds
## The happiness reason whose settlers are listed ("" = none).
var _shown_reason := ""


func setup(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system
	opened.connect(refresh)


## Lists every need at the top of the scroll. Call once.
func set_needs(needs: VillageNeeds) -> void:
	_needs = needs
	needs.changed.connect(func() -> void:
		if is_open():
			refresh.call_deferred())


func refresh() -> void:
	for child in content().get_children():
		content().remove_child(child)
		child.queue_free()
	var rules := _state.rules.life
	if rules == null:
		return
	var life := _state.life
	if life.won:
		_line("The Great Banner Hall stands. You have won!", &"ParchmentHeadingLabel")
	_add_report_button()
	_add_needs()
	_add_rank()
	_add_happiness()
	_add_best_at_trade()
	_add_speaker()
	_add_newcomers()
	_add_grove()
	_heading("Wishes")
	if life.wishes.is_empty():
		_line("Nobody is wishing for anything.")
	for i in life.wishes.size():
		var wish := life.wishes[i]
		var command := GrantWishCommand.new(i)
		var button := _button("%s: %d %s (give)" % [wish["who"], wish["amount"], wish["resource"]], command)
		button.disabled = not command.is_valid(_state)
	_heading("Charter")
	if not _state.ranks.has_reached(rules.charter_rank):
		_line("Opens when you are a %s." % _state.ranks.catalog.ranks[_state.ranks.catalog.index_of(rules.charter_rank)].display_name)
	for rule in rules.charter if _state.ranks.has_reached(rules.charter_rank) else []:
		var button := _button("%s: %s" % [rule.display_name, "on" if life.charter.has(rule.id) else "off"],
				ToggleCharterCommand.new(rule.id))
		button.tooltip_text = rule.description
		_line(rule.description, &"ParchmentMutedLabel")
	_heading("Village")
	_add_legacy()
	_line("Beauty %d, wild animals %d, cats %d, dogs %d" % [_system.life.beauty(), life.animals.size(), life.cats, life.dogs])
	_list("Named places (L names the spot under the mouse)", life.places.values())
	_list("Masterworks", life.masterworks.slice(-LIST_LENGTH))
	_list("Memorial", life.memorials.slice(-LIST_LENGTH))


## What the village is known for and who writes its chronicle.
func _add_legacy() -> void:
	var def := _system.legacy.def()
	if def == null:
		return
	var known := _system.legacy.renown.current(def)
	_line("Not known for anything yet." if known == null else "Known for %s." % known.title)
	var author := _system.worker_by_id(_state.legacy.writer_id) if _state.legacy.writer_id != 0 else null
	if author != null:
		_link("Village writer: %s" % author.display_name, func() -> void: settler_clicked.emit(author))


## The rank now, what the next one asks for and what it opens.
func _add_rank() -> void:
	var rank := _state.ranks.current()
	if rank == null:
		return
	_heading("Rank: %s" % rank.display_name)
	var next := _state.ranks.next()
	if next == null:
		if not _state.life.won:
			_line(_state.ranks.catalog.final_goal_text)
		return
	_line("To become a %s:" % next.display_name)
	for need in _state.ranks.requirements(next, _system):
		if need["met"]:
			_line("%s: done" % need["text"], &"ParchmentMutedLabel")
		else:
			_line(need["text"])
	var opens: PackedStringArray = []
	for type in next.unlocks_buildings:
		opens.append(type.display_name)
	opens.append_array(next.also_opens)
	_line("It opens: %s." % ", ".join(opens), &"ParchmentMutedLabel")


func _add_happiness() -> void:
	if _system.happiness.def() == null or _system.workers.is_empty():
		return
	_heading("Happiness")
	_line("Village average %d of 100. %d happy, %d unhappy." % [HappinessSystem.average_of(_system.workers),
			_system.happiness.happy_count(), _system.happiness.unhappy_count()])
	for reason in HappinessSystem.common_reasons(_system.workers):
		_add_reason(reason)


## A reason and how many have it; clicking it lists them by name.
func _add_reason(reason: Dictionary) -> void:
	var text: String = reason["text"]
	var effect := HappinessReason.new(text, reason["points"])
	var row := _link("%s (%d %s)" % [effect.line(), reason["count"], "settler" if reason["count"] == 1 else "settlers"],
			func() -> void:
				_shown_reason = "" if _shown_reason == text else text
				refresh.call_deferred())
	row.tooltip_text = "Click to see who"
	if _shown_reason != text:
		return
	for worker in settlers_with(text):
		var name_line := _link("    %s" % worker.display_name, func() -> void: settler_clicked.emit(worker))
		name_line.tooltip_text = "Click to go there"


## The settlers who have this happiness reason.
func settlers_with(reason_text: String) -> Array[Worker]:
	return _system.workers.filter(func(worker: Worker) -> bool:
		return worker.happiness_reasons.any(func(reason: HappinessReason) -> bool: return reason.text == reason_text))


func _add_best_at_trade() -> void:
	var best := BestAtTrade.list(_system.workers)
	if best.is_empty():
		return
	_heading("Best at each trade")
	for entry in best:
		var skill: SkillDef = entry["skill"]
		var worker: Worker = entry["worker"]
		var row := _link("%s: %s (%d)" % [skill.display_name, worker.display_name, worker.skills.level(skill)],
				func() -> void: settler_clicked.emit(worker))
		row.tooltip_text = "Click to go there"


func _add_speaker() -> void:
	var chosen := _system.worker_by_id(_state.speaker.settler_id) if _state.speaker.settler_id != 0 else null
	if chosen == null:
		return
	_heading("Speaker")
	var row := _link("%s: %s" % [chosen.display_name, _state.speaker.effects_text()],
			func() -> void: settler_clicked.emit(chosen))
	row.tooltip_text = "Click to go there"


func _add_newcomers() -> void:
	_heading("Newcomers")
	_line(_state.road_word.describe())
	_line("Welcome strangers automatically, if there is a bed and food:")
	var choice := WelcomeChoice.new(_state.village_orders.welcome)
	choice.chosen.connect(func(rule: int) -> void:
		_state.execute(SetAutoWelcomeCommand.new(rule))
		refresh.call_deferred())
	content().add_child(choice)


func _add_report_button() -> void:
	var button := Button.new()
	button.text = "Season report and year chart"
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(report_requested.emit)
	content().add_child(button)


func _add_needs() -> void:
	if _needs == null:
		return
	_heading("Village needs")
	if _needs.all_lines().is_empty():
		_line("Nothing is needed right now.")
	for need in _needs.all_lines():
		# The wishes are listed in this scroll already.
		var text := need.text + (" (hidden)" if need.hidden else "")
		if need.is_clickable() and need.key != VillageNeeds.WISH_KEY:
			_link(text, func() -> void: need_clicked.emit(need))
		else:
			_line(text)


## A clickable line.
func _link(text: String, clicked: Callable) -> Label:
	var label := _line(text, &"ParchmentLinkLabel")
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	label.gui_input.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed("select_building"):
			label.accept_event()
			clicked.call())
	return label


func _add_grove() -> void:
	var grove := _state.grove
	var def := grove.def()
	if def == null or not grove.exists():
		return
	_heading("Sacred grove")
	match grove.mood():
		SacredGrove.Mood.PEACE:
			if grove.is_mature():
				_line("At peace. Everyone is happier and the sick mend faster.")
			else:
				var left := def.mature_days - grove.days_at_peace
				_line("At peace. %d more quiet %s until the sick mend faster." % [left, "day" if left == 1 else "days"])
		SacredGrove.Mood.DISTURBED:
			_line("Disturbed. Keep buildings, fields and roads %d tiles away." % def.quiet_radius)
		SacredGrove.Mood.FELLED:
			_line("Felled. Its blessing is gone for good.")


func _list(title_text: String, lines: Array) -> void:
	_heading(title_text)
	if lines.is_empty():
		_line("None yet.")
	for line in lines:
		_line(str(line))


func _heading(text: String) -> void:
	_line(text, &"ParchmentHeadingLabel")


func _line(text: String, variation: StringName = &"ParchmentLabel") -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content().add_child(label)
	return label


func _button(text: String, command: Command) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(func() -> void:
		_state.execute(command)
		refresh.call_deferred())
	content().add_child(button)
	return button
