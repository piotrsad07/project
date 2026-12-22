class_name StrangerScroll
extends ParchmentScroll
## The parchment about the stranger at the gate: who they are, their traits and passions.
## Closing it leaves them waiting. It only draws; Main turns the buttons into commands.

signal welcome_pressed
signal turn_away_pressed

var _welcome: Button
var _turn_away: Button


## `can_welcome` = there is a free bed for them.
func show_stranger(stranger: Stranger, can_welcome: bool) -> void:
	var person := stranger.person
	title = "A stranger at the gate"
	subtitle = person.display_name
	_clear()
	var days := "%d day%s" % [stranger.days_left, "" if stranger.days_left == 1 else "s"]
	var gender := "A woman" if person.is_female() else "A man"
	_add_text("%s of %d, looking for a home. Moves on in %s." % [gender, person.age, days], &"ParchmentLabel")
	_add_text("Traits", &"ParchmentMutedLabel")
	for item in person.traits:
		_add_text("%s: %s" % [item.display_name, item.description], &"ParchmentLabel")
	if person.traits.is_empty():
		_add_text("None", &"ParchmentLabel")
	_add_text("Passions", &"ParchmentMutedLabel")
	var lines := passion_lines(person)
	for line in lines:
		_add_text(line, &"ParchmentLabel")
	if lines.is_empty():
		_add_text("None", &"ParchmentLabel")
	_welcome = _add_button("Welcome them", welcome_pressed)
	_welcome.disabled = not can_welcome
	if not can_welcome:
		_add_text("Not enough free beds.", &"ParchmentMutedLabel")
	_turn_away = _add_button("Turn them away", turn_away_pressed)
	open()


func welcome_button() -> Button:
	return _welcome


func turn_away_button() -> Button:
	return _turn_away


## E.g. "Woodcutting: Burning (learns 2x as fast, up to level 150)".
static func passion_lines(person: Worker) -> PackedStringArray:
	var result: PackedStringArray = []
	if person.type.skills == null:
		return result
	for skill in person.type.skills.skills:
		var passion := person.skills.passion_of(skill)
		if passion == null or passion == person.skills.base_passion:
			continue
		result.append("%s: %s (learns %sx as fast, up to level %d)" % [skill.display_name,
				passion.display_name, String.num(passion.xp_multiplier), passion.level_cap])
	return result


func _add_text(text: String, style: StringName) -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = style
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content().add_child(label)


func _add_button(text: String, pressed_signal: Signal) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"ParchmentButton"
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, 44)
	button.text = text
	button.pressed.connect(func() -> void: pressed_signal.emit())
	content().add_child(button)
	return button


func _clear() -> void:
	for child in content().get_children():
		content().remove_child(child)
		child.queue_free()
