class_name LetterScroll
extends ParchmentScroll
## The parchment that shows a letter and its answers. It can't be closed without answering.
## It only draws; Main turns `choice_pressed` into an AnswerLetterCommand.

signal choice_pressed(index: int)

var _buttons: Array[Button] = []


## `reasons` holds, per choice, why it can't be picked ("" if it can).
func show_letter(letter: LetterDef, reasons: Array[String]) -> void:
	title = letter.title
	subtitle = letter.subtitle
	_clear()
	content().add_child(_label(letter.body, &"ParchmentLabel"))
	for i in letter.choices.size():
		_add_choice(letter.choices[i], i, reasons[i])
	open()


func choice_buttons() -> Array[Button]:
	return _buttons


## "Costs 5 wood. Gives 10 stone." (empty for a free answer with nothing in return).
static func effect_text(choice: LetterChoiceDef) -> String:
	var parts: PackedStringArray = []
	if not choice.cost.is_empty():
		parts.append("Costs %s." % StockpileService.describe(choice.cost))
	if not choice.reward.is_empty():
		parts.append("Gives %s." % StockpileService.describe(choice.reward))
	if choice.newcomers > 0:
		parts.append("%d new settler%s." % [choice.newcomers, "" if choice.newcomers == 1 else "s"])
	if choice.effect_stat != &"" and choice.effect_days > 0:
		parts.append(_village_effect_text(choice))
	return " ".join(parts)


static func _village_effect_text(choice: LetterChoiceDef) -> String:
	var names: Dictionary[StringName, String] = {
		Stats.WORK_SPEED: "work speed", Stats.MOVE_SPEED: "walking speed", Stats.HUNGER_DRAIN: "hunger"}
	return "%+d%% %s for %d days." % [roundi(choice.effect_amount * 100.0),
			names.get(choice.effect_stat, String(choice.effect_stat)), choice.effect_days]


func _add_choice(choice: LetterChoiceDef, index: int, reason: String) -> void:
	var button := Button.new()
	button.theme_type_variation = &"ParchmentButton"
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, 44)
	button.text = choice.label
	button.disabled = not reason.is_empty()
	button.pressed.connect(func() -> void: choice_pressed.emit(index))
	_buttons.append(button)
	content().add_child(button)
	var note := effect_text(choice)
	if not reason.is_empty():
		note = "%s %s." % [note, reason] if not note.is_empty() else reason + "."
	if not note.is_empty():
		content().add_child(_label(note, &"ParchmentMutedLabel"))


func _label(text: String, style: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = style
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _clear() -> void:
	_buttons.clear()
	for child in content().get_children():
		content().remove_child(child)
		child.queue_free()
