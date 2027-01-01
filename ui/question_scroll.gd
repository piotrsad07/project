class_name QuestionScroll
extends ParchmentScroll
## A parchment with a question from the village: a young settler who asks to leave, a wandering
## master who asks to stay, or two who want a quarrel judged. Closing it leaves the question open. It only draws; Main
## turns the buttons into commands.

signal yes_pressed
signal no_pressed
## Only the quarrel has this third answer.
signal stay_out_pressed

var _yes: Button
var _no: Button
var _stay_out: Button


func show_parley(origin: String, raiders: int, price: int, can_pay: bool) -> void:
	title = "Raiders sighted"
	subtitle = "%d from %s" % [raiders, origin]
	_show_text("They have not reached the village yet. For %d silver they will turn back." % price)
	_add_buttons("Pay them (%d silver)" % price, can_pay, "Stand and fight")
	if not can_pay:
		_add_line("Not enough silver.", &"ParchmentMutedLabel")


func show_journey(asker: Worker, days_left: int) -> void:
	title = "Leave to seek a fortune?"
	subtitle = asker.display_name
	_show_text("%s, %d, wants to see the world and would come home in some years. With no answer in %s, %s stays."
			% [asker.first_name, asker.age, _days(days_left), asker.first_name])
	_add_buttons("Give your blessing", true, "Ask them to stay")


func show_master(skill: SkillDef, days_left: int, stay_days: int, can_take: bool) -> void:
	title = "A wandering master"
	subtitle = "Teaches %s" % skill.display_name
	_show_text("A master asks for a bed and food for %s. Meanwhile everyone learns %s faster. With no answer in %s, the master moves on."
			% [_days(stay_days), skill.display_name, _days(days_left)])
	_add_buttons("Take the master in", can_take, "Send the master on")
	if not can_take:
		_add_line("Not enough free beds (build another house).", &"ParchmentMutedLabel")


## "Yes" sides with `first`, "no" with `second`.
func show_quarrel(first: Worker, second: Worker, days_left: int) -> void:
	title = "A quarrel to judge"
	subtitle = "%s and %s" % [first.display_name, second.display_name]
	_show_text("Their feud has come before you. Whoever you side against will remember it. With no answer in %s, they stay at odds."
			% _days(days_left))
	_add_buttons("Side with %s" % first.first_name, true, "Side with %s" % second.first_name)
	_stay_out = _add_button("Stay out of it", stay_out_pressed)


func stay_out_button() -> Button:
	return _stay_out


func yes_button() -> Button:
	return _yes


func _days(count: int) -> String:
	return "%d day%s" % [count, "" if count == 1 else "s"]


func _show_text(text: String) -> void:
	for child in content().get_children():
		content().remove_child(child)
		child.queue_free()
	_add_line(text, &"ParchmentLabel")


func _add_line(text: String, style: StringName) -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = style
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content().add_child(label)


func _add_buttons(yes_text: String, can_yes: bool, no_text: String) -> void:
	_yes = _add_button(yes_text, yes_pressed)
	_yes.disabled = not can_yes
	_no = _add_button(no_text, no_pressed)
	open()


func _add_button(text: String, pressed_signal: Signal) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"ParchmentButton"
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, 44)
	button.text = text
	button.pressed.connect(func() -> void: pressed_signal.emit())
	content().add_child(button)
	return button
