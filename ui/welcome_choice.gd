class_name WelcomeChoice
extends OptionButton
## The drop-down for which strangers are welcomed automatically. It only draws and reports.

signal chosen(rule: int)


func _init(current: int) -> void:
	theme_type_variation = &"ParchmentOptionButton"
	focus_mode = Control.FOCUS_NONE
	for option_text in VillageOrders.WELCOME_NAMES:
		add_item(option_text)
	select(current)
	item_selected.connect(func(index: int) -> void: chosen.emit(index))
