class_name GearPage
extends VBoxContainer
## The settler panel's Gear tab: the weapon and shield drop-downs and the quiver.

var _state: GameState
var _worker: Worker
var _catalog: ResourceCatalog = load("res://data/resource_catalog.tres")
var _choices: Dictionary[StringName, OptionButton] = {}
## The good behind each drop-down item (null = none).
var _goods: Dictionary[StringName, Array] = {}
var _quiver := Label.new()
var _banner := CheckBox.new()
var _system: WorkerSystem


func _init() -> void:
	add_theme_constant_override("separation", 8)
	for slot: StringName in [GearSystem.WEAPON, GearSystem.SHIELD]:
		var caption := Label.new()
		caption.text = String(slot).capitalize()
		caption.theme_type_variation = &"MutedLabel"
		add_child(caption)
		var choice := OptionButton.new()
		choice.name = "%sChoice" % String(slot).capitalize()
		choice.focus_mode = Control.FOCUS_NONE
		choice.fit_to_longest_item = false
		choice.item_selected.connect(choose.bind(slot))
		_choices[slot] = choice
		add_child(choice)
	_quiver.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quiver.custom_minimum_size = Vector2(380, 0)
	add_child(_quiver)
	_banner.name = "BannerBox"
	_banner.text = "Carries the village banner"
	_banner.tooltip_text = "Lifts everyone's nerve while they stand. No shield or two-handed weapon."
	_banner.focus_mode = Control.FOCUS_NONE
	_banner.toggled.connect(carry_banner)
	add_child(_banner)


func setup(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system


## Ticks or unticks the banner box, like the mouse would.
func carry_banner(on: bool) -> void:
	_state.execute(SetBannerCommand.new(_system, _worker, on))
	refresh()


func show_worker(worker: Worker) -> void:
	_worker = worker


func refresh() -> void:
	if _state == null or _worker == null:
		return
	for slot in _choices:
		if not _choices[slot].get_popup().visible:
			_fill(slot)
	_banner.set_pressed_no_signal(_worker.carries_banner)
	_banner.disabled = _worker.is_child()
	var ammo := _worker.ammo_good()
	_quiver.text = "%s: %d / %d" % [ammo.display_name, _worker.ammo_count, _worker.weapon.quiver_size] \
			if ammo != null else "Quiver: not needed"


## Picks a drop-down item, like the mouse would. Item 0 is what they hold now.
func choose(index: int, slot: StringName) -> void:
	if index > 0 and index < _goods[slot].size():
		_state.execute(SetGearCommand.new(_worker, slot, _goods[slot][index]))
		refresh()


## The texts of a drop-down. Used by tests.
func choice_texts(slot: StringName) -> Array[String]:
	var texts: Array[String] = []
	for i in _choices[slot].item_count:
		texts.append(_choices[slot].get_item_text(i))
	return texts


func _fill(slot: StringName) -> void:
	var choice := _choices[slot]
	var held := _worker.weapon if slot == GearSystem.WEAPON else _worker.shield
	choice.clear()
	choice.add_item(held.display_name if held != null else "None")
	_goods[slot] = [held]
	if held != null:
		choice.add_item("Put back")
		_goods[slot].append(null)
	for good: ResourceDef in _catalog.resources:
		if good.base == null and good.gear_slot == slot and GearSystem.can_set(_state, _worker, slot, good):
			choice.add_item("Take %s" % GearSystem.best_in_store(_state, good).display_name.to_lower())
			_goods[slot].append(good)
	choice.disabled = choice.item_count == 1
	choice.tooltip_text = ""
	if _worker.is_child():
		choice.tooltip_text = "Children carry no weapons"
	elif slot == GearSystem.SHIELD and (_worker.weapon == null or _worker.weapon.two_handed):
		choice.tooltip_text = "A shield needs a spear, sword, dagger or mace"
	elif choice.disabled:
		choice.tooltip_text = "Nothing in storage"
