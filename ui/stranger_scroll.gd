class_name StrangerScroll
extends ParchmentScroll
## The parchment about the stranger at the gate: who they are, their traits and passions.
## Closing it leaves them waiting. It only draws; Main turns the buttons into commands.

signal welcome_pressed
signal turn_away_pressed
## The player chose which strangers are welcomed automatically (VillageOrders.Welcome).
signal welcome_rule_chosen(rule: int)

var _welcome: Button
var _turn_away: Button
var _rule: WelcomeChoice


## `can_welcome` = there is a free bed for them. `rule` = the automatic welcome now.
func show_stranger(stranger: Stranger, can_welcome: bool, rule: int = 0, road_word: String = "") -> void:
	var person := stranger.person
	var hero := HeroesDef.find(person.hero)
	title = "A stranger at the gate" if hero == null else "A hero at the gate"
	subtitle = person.display_name
	_clear()
	var days := "%d day%s" % [stranger.days_left, "" if stranger.days_left == 1 else "s"]
	var gender := "A woman" if person.is_female() else "A man"
	_add_text("%s of %d, looking for a home. Moves on in %s." % [gender, person.age, days], &"ParchmentLabel")
	if hero != null:
		_add_text("%s. %s" % [hero.title, hero.description], &"ParchmentLabel")
	_add_text("Traits", &"ParchmentMutedLabel")
	if person.days_until_known > 0:
		_add_text(WorkerText.TRAITS_UNKNOWN, &"ParchmentLabel")
	else:
		for item in person.traits:
			_add_text("%s: %s" % [item.display_name, item.description], &"ParchmentLabel")
		if person.traits.is_empty():
			_add_text("None", &"ParchmentLabel")
	_add_text("Passions", &"ParchmentMutedLabel")
	var skills := passion_skills(person)
	for skill in skills:
		_add_passion(skill, person.skills.passion_of(skill))
	if skills.is_empty():
		_add_text("None", &"ParchmentLabel")
	if not road_word.is_empty():
		_add_text(road_word, &"ParchmentMutedLabel")
	_welcome = _add_button("Welcome them", welcome_pressed)
	_welcome.disabled = not can_welcome
	if not can_welcome:
		_add_text("Not enough free beds (build another house).", &"ParchmentMutedLabel")
	_turn_away = _add_button("Turn them away", turn_away_pressed)
	_add_text("Welcome strangers automatically", &"ParchmentMutedLabel")
	_rule = WelcomeChoice.new(rule)
	_rule.chosen.connect(func(chosen_rule: int) -> void: welcome_rule_chosen.emit(chosen_rule))
	content().add_child(_rule)
	open()


func welcome_button() -> Button:
	return _welcome


## The automatic welcome drop-down (for tests).
func welcome_choice() -> WelcomeChoice:
	return _rule


## The skills this person has a passion for.
static func passion_skills(person: Worker) -> Array[SkillDef]:
	var result: Array[SkillDef] = []
	if person.type.skills == null:
		return result
	for skill in person.type.skills.skills:
		if person.skills.special_passion(skill) != null:
			result.append(skill)
	return result


## The skill's name with its flame, and what the passion does underneath.
func _add_passion(skill: SkillDef, passion: PassionDef) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var label := Label.new()
	label.text = skill.display_name
	label.theme_type_variation = &"ParchmentLabel"
	row.add_child(label)
	if passion.icon != null:
		row.add_child(PassionIcon.new(passion))
	content().add_child(row)
	_add_text(PassionIcon.effect(passion), &"ParchmentMutedLabel")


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
