class_name TimeScroll
extends ParchmentScroll
## The Time scroll, opened from the sundial: the goal that pauses the game, the news that
## pauses it, and "faster nights". The goal is set with SetPauseGoalCommand; the tick boxes are
## player settings (PauseSettings).

## The choices of the goal list, in order.
const KINDS: Array[StringName] = [PauseGoal.GOODS, PauseGoal.SETTLERS, PauseGoal.SITES, PauseGoal.RESEARCH]
const KIND_NAMES: Array[String] = ["A good reaches an amount", "The village reaches a number of settlers",
		"All building sites are finished", "The research being studied is finished"]
const STEPS: Array[int] = [-10, -1, 1, 10]

var _state: GameState
var _system: WorkerSystem
var _catalog: ResourceCatalog
var _settings: PauseSettings
var _kind: StringName = PauseGoal.GOODS
var _resource: ResourceDef
## The number on the stepper, per kind that has one.
var _amounts: Dictionary[StringName, int] = {PauseGoal.GOODS: 50, PauseGoal.SETTLERS: 10}


func setup(state: GameState, system: WorkerSystem, catalog: ResourceCatalog, settings: PauseSettings) -> void:
	_state = state
	_system = system
	_catalog = catalog
	_settings = settings
	_resource = catalog.resources[0]
	opened.connect(rebuild)


func rebuild() -> void:
	for child in content().get_children():
		content().remove_child(child)
		child.queue_free()
	_add_goal_part()
	_line("Also pause when", &"ParchmentHeadingLabel")
	var events := _state.clock.def.pause_events
	for id: StringName in events:
		_add_check("Event_%s" % id, events[id], id in _settings.events,
				func(on: bool) -> void: _settings.set_event(id, on))
	_line("Nights", &"ParchmentHeadingLabel")
	_add_check("FasterNights", "Run %d times faster while everyone sleeps" % _state.clock.def.night_speed_multiplier,
			_settings.faster_nights, func(on: bool) -> void: _settings.set_faster_nights(on))


## Chooses what kind of goal is being set up.
func choose_kind(kind: StringName) -> void:
	_kind = kind
	rebuild()


func choose_resource(resource: ResourceDef) -> void:
	_resource = resource
	rebuild()


func step_amount(by: int) -> void:
	_amounts[_kind] = maxi(_amounts.get(_kind, 1) + by, 1)
	rebuild()


## The command for what the scroll shows now.
func goal_command() -> SetPauseGoalCommand:
	var research: StringName = &""
	if _kind == PauseGoal.RESEARCH and _state.research.active != null:
		research = _state.research.active.id
	return SetPauseGoalCommand.new(_kind, _resource if _kind == PauseGoal.GOODS else null,
			research, _amounts.get(_kind, 0))


## "" if the goal can be set, else why not.
func goal_problem() -> String:
	match _kind:
		PauseGoal.GOODS:
			if _state.stockpile.total(_resource) >= _amounts[_kind]:
				return "The stores already hold that much"
		PauseGoal.SETTLERS:
			if _system.workers.size() >= _amounts[_kind]:
				return "The village already has that many"
		PauseGoal.SITES:
			if not PauseGoal.has_open_sites(_state):
				return "Nothing is being built"
		PauseGoal.RESEARCH:
			if _state.research.active == null:
				return "Nothing is being researched"
	return ""


func set_goal() -> void:
	if goal_problem().is_empty():
		_state.execute(goal_command())
	rebuild()


func clear_goal() -> void:
	_state.execute(SetPauseGoalCommand.new())
	rebuild()


func _add_goal_part() -> void:
	_line("Pause when a goal is reached", &"ParchmentHeadingLabel")
	var goal := _state.pause_goal
	if goal.kind == PauseGoal.NONE:
		_line("No goal is set.", &"ParchmentMutedLabel")
	else:
		var goal_row := _row()
		goal_row.add_child(_label("Goal: %s" % goal.describe(_state)))
		goal_row.add_child(_button("Clear goal", clear_goal))
	var kinds := _option("GoalKind", KIND_NAMES, KINDS.find(_kind))
	kinds.item_selected.connect(func(index: int) -> void: choose_kind(KINDS[index]), CONNECT_DEFERRED)
	content().add_child(kinds)
	var row := _row()
	if _kind == PauseGoal.GOODS:
		var names: Array[String] = []
		for resource in _catalog.resources:
			names.append(resource.display_name)
		var goods := _option("GoalGood", names, _catalog.resources.find(_resource))
		goods.item_selected.connect(func(index: int) -> void:
			choose_resource(_catalog.resources[index]), CONNECT_DEFERRED)
		row.add_child(goods)
	if _amounts.has(_kind):
		for step in STEPS:
			if step == 1:
				var number := _label(str(_amounts[_kind]))
				number.custom_minimum_size.x = 48.0
				number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				row.add_child(number)
			row.add_child(_button("%+d" % step, step_amount.bind(step)))
	var problem := goal_problem()
	var set_button := _button("Set goal", set_goal)
	set_button.name = "SetGoal"
	set_button.disabled = not problem.is_empty()
	content().add_child(set_button)
	if not problem.is_empty():
		_line(problem, &"ParchmentMutedLabel")


func _option(node_name: String, items: Array[String], selected: int) -> OptionButton:
	var option := OptionButton.new()
	option.name = node_name
	option.theme_type_variation = &"ParchmentOptionButton"
	option.focus_mode = Control.FOCUS_NONE
	for item in items:
		option.add_item(item)
	option.select(selected)
	return option


func _add_check(node_name: String, text: String, ticked: bool, toggled_call: Callable) -> void:
	var box := CheckBox.new()
	box.name = node_name
	box.theme_type_variation = &"ParchmentCheck"
	box.focus_mode = Control.FOCUS_NONE
	box.text = text
	box.button_pressed = ticked
	box.toggled.connect(toggled_call)
	content().add_child(box)


func _button(text: String, pressed_call: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.theme_type_variation = &"ParchmentButton"
	# Deferred: the rows (and this button) are rebuilt by the call.
	button.pressed.connect(pressed_call, CONNECT_DEFERRED)
	return button


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	content().add_child(row)
	return row


func _label(text: String, variation: StringName = &"ParchmentLabel") -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.text = text
	return label


func _line(text: String, variation: StringName) -> void:
	var label := _label(text, variation)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content().add_child(label)
