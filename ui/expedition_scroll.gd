class_name ExpeditionScroll
extends ParchmentScroll
## Who goes to search a ruin or a dead village, or to scout land: tick up to the party size, then set off.
## It only draws; Main turns "Set off" into SendExpeditionCommand.

signal send_pressed(ids: Array, cell: Vector2i, place: int)

var _expeditions: ExpeditionSystem
var _cell: Vector2i
var _place: int = 0
var _boxes: Dictionary[int, CheckBox] = {}
var _note := Label.new()
var _send := Button.new()


func setup(expeditions: ExpeditionSystem) -> void:
	_expeditions = expeditions
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.theme_type_variation = &"ParchmentLabel"
	_send.theme_type_variation = &"ParchmentButton"
	_send.focus_mode = Control.FOCUS_NONE
	_send.text = "Set off"
	_send.pressed.connect(func() -> void: send_pressed.emit(chosen(), _cell, _place))


## Opens for a ruin tile (place 0), a dead village or land to scout (ExpeditionSystem.SCOUT). False if there is nothing to search.
func show_target(cell: Vector2i, place: int = 0) -> bool:
	if not _expeditions.is_target(cell, place):
		return false
	_cell = cell
	_place = place
	var scout := place == ExpeditionSystem.SCOUT
	title = "Send scouts" if scout else "Send an expedition"
	if place == ExpeditionSystem.CAMP:
		title = "Scout the camp"
	subtitle = "Unknown land" if scout else "Bandits somewhere out there" if place == ExpeditionSystem.CAMP else "An empty village" if place != 0 else "A ruin"
	for child in content().get_children():
		content().remove_child(child)
		if child != _note and child != _send:
			child.queue_free()
	_boxes.clear()
	content().add_child(_note)
	var list := VBoxContainer.new()
	for worker in _expeditions.candidates():
		var box := CheckBox.new()
		box.theme_type_variation = &"ParchmentCheck"
		box.focus_mode = Control.FOCUS_NONE
		box.text = worker.display_name
		box.toggled.connect(_refresh.unbind(1))
		_boxes[worker.settler_id] = box
		list.add_child(box)
	var scroller := ScrollContainer.new()
	scroller.custom_minimum_size.y = 220
	scroller.add_child(list)
	content().add_child(scroller)
	content().add_child(_send)
	_refresh()
	open()
	return true


func chosen() -> Array:
	return _boxes.keys().filter(func(id: int) -> bool: return _boxes[id].button_pressed)


func box_for(settler_id: int) -> CheckBox:
	return _boxes.get(settler_id)


func send_button() -> Button:
	return _send


func _refresh() -> void:
	var ids := chosen()
	var count := maxi(ids.size(), 1)
	var days := _expeditions.days(_place, _cell)
	var length := "%d day%s" % [days, "" if days == 1 else "s"] if days > 0 else "%d hours" % _expeditions.hours(_cell, _place)
	var reason := _expeditions.blocked_reason(ids, _cell, _place)
	_note.text = "Pick up to %d. Away for %s, taking %d food. Chance of trouble: %d%%." % [
			_expeditions.party_max(_place), length, ceili(_expeditions.food_needed(count, _place, _cell)),
			roundi(_expeditions.risk(_place, _cell) * 100.0)]
	if not ids.is_empty() and not reason.is_empty():
		_note.text += "\n" + reason
	_send.disabled = not reason.is_empty()
