class_name ForecastScroll
extends ParchmentScroll
## The parchment that opens when raiders arrive or a camp is attacked: both sides, the likely outcome, and the choice.
## Closing it means fighting yourself. It only draws; Main turns the buttons into commands.

signal simulate_pressed
signal retreat_pressed

var _simulate: Button
var _fight: Button
var _retreat: Button


## `camp`: we attack the bandit camp, `origin` is the leader's name, and there is nothing to retreat from.
func show_forecast(forecast: BattleForecast, origin: String, camp: bool = false) -> void:
	title = "The bandit camp" if camp else "Raiders at the village"
	subtitle = ("Led by %s" if camp else "From %s") % origin
	for child in content().get_children():
		content().remove_child(child)
		child.queue_free()
	_add_line("Your fighters: %d, strength %d\n%s: %d, strength %d"
			% [forecast.armed, forecast.own_strength, "Bandits" if camp else "Raiders", forecast.enemies,
			forecast.enemy_strength])
	_add_line("%s: %d%%\nLikely dead: %.1f\nLikely badly hurt: %.1f"
			% ["Chance to take the camp" if camp else "Chance to drive them off with nothing",
			forecast.win_percent, forecast.dead, forecast.injured])
	if forecast.sky != "":
		_add_line("%s: arrows miss more." % forecast.sky)
	_add_line("An estimate from %d practice fights." % forecast.runs, &"ParchmentMutedLabel")
	_simulate = _add_button("Simulate", func() -> void: simulate_pressed.emit())
	_fight = _add_button("Fight yourself", close)
	_retreat = _add_button("Retreat (they take goods)", func() -> void: retreat_pressed.emit())
	_retreat.visible = not camp
	open()


func simulate_button() -> Button:
	return _simulate


func fight_button() -> Button:
	return _fight


func retreat_button() -> Button:
	return _retreat


func _add_line(text: String, style: StringName = &"ParchmentLabel") -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = style
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content().add_child(label)


func _add_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"ParchmentButton"
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, 44)
	button.text = text
	button.pressed.connect(action)
	content().add_child(button)
	return button
