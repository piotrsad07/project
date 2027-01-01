class_name CaravanScroll
extends ParchmentScroll
## Who goes: tick up to the party size, then set off. It only draws; whoever opens it says what
## the note reads and what "Set off" does.

var _boxes: Dictionary[int, CheckBox] = {}
var _note := Label.new()
var _send := Button.new()
## Callable (ids) -> [note, reason they can't go ("" = they can)].
var _judge: Callable
## Callable (ids) -> bool: true once they have gone.
var _go: Callable


func setup() -> void:
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.theme_type_variation = &"ParchmentLabel"
	_send.theme_type_variation = &"ParchmentButton"
	_send.focus_mode = Control.FOCUS_NONE
	_send.text = "Set off"
	_send.pressed.connect(func() -> void:
		if bool(_go.call(chosen())):
			close())


## `extra` (may be null) goes above the names, for example the goods to trade.
func show_party(heading: String, under: String, people: Array[Worker], judge: Callable, go: Callable,
		extra: Control = null, send_text: String = "Set off") -> void:
	_send.text = send_text
	title = heading
	subtitle = under
	_judge = judge
	_go = go
	for child in content().get_children():
		content().remove_child(child)
		if child != _note and child != _send:
			child.queue_free()
	_boxes.clear()
	content().add_child(_note)
	var list := VBoxContainer.new()
	if extra != null:
		list.add_child(extra)
	for worker in people:
		var box := CheckBox.new()
		box.theme_type_variation = &"ParchmentCheck"
		box.focus_mode = Control.FOCUS_NONE
		box.text = worker.display_name if worker.weapon == null \
				else "%s (%s)" % [worker.display_name, worker.weapon.display_name.to_lower()]
		box.toggled.connect(refresh.unbind(1))
		_boxes[worker.settler_id] = box
		list.add_child(box)
	var scroller := ScrollContainer.new()
	scroller.custom_minimum_size.y = 220
	scroller.add_child(list)
	content().add_child(scroller)
	content().add_child(_send)
	refresh()
	open()


func chosen() -> Array:
	return _boxes.keys().filter(func(id: int) -> bool: return _boxes[id].button_pressed)


func box_for(settler_id: int) -> CheckBox:
	return _boxes.get(settler_id)


func send_button() -> Button:
	return _send


func refresh() -> void:
	var ids := chosen()
	var verdict: Array = _judge.call(ids)
	_note.text = verdict[0]
	if not ids.is_empty() and verdict[1] != "":
		_note.text += "\n" + verdict[1]
	_send.disabled = verdict[1] != ""
