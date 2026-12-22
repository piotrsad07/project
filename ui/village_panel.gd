class_name VillagePanel
extends ParchmentScroll
## The Village scroll: happiness, wishes to grant, the charter, the village's beauty and animals, named
## places, masterworks and the memorial. Buttons run commands; rebuilt each time it opens.

## How many of the newest masterworks and memorials are listed.
const LIST_LENGTH := 10

var _state: GameState
var _system: WorkerSystem


func setup(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system
	opened.connect(refresh)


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
	_add_rank()
	_add_happiness()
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
	_line("Beauty %d, wild animals %d, cats %d, dogs %d" % [_system.life.beauty(), life.animals.size(), life.cats, life.dogs])
	_list("Named places (L names the spot under the mouse)", life.places.values())
	_list("Masterworks", life.masterworks.slice(-LIST_LENGTH))
	_list("Memorial", life.memorials.slice(-LIST_LENGTH))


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
	_system.happiness.refresh()
	_heading("Happiness")
	_line("Village average %d of 100. %d happy, %d unhappy." % [HappinessSystem.average_of(_system.workers),
			_system.happiness.happy_count(), _system.happiness.unhappy_count()])
	for reason in HappinessSystem.common_reasons(_system.workers):
		var effect := HappinessReason.new(reason["text"], reason["points"])
		_line("%s (%d %s)" % [effect.line(), reason["count"], "settler" if reason["count"] == 1 else "settlers"], &"ParchmentMutedLabel")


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


func _line(text: String, variation: StringName = &"ParchmentLabel") -> void:
	var label := Label.new()
	label.theme_type_variation = variation
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content().add_child(label)


func _button(text: String, command: Command) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(func() -> void:
		_state.execute(command)
		refresh.call_deferred())
	content().add_child(button)
	return button
