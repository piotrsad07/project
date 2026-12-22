class_name ChroniclePanel
extends ParchmentScroll
## The Chronicle scroll (C key): the village's history by day, newest first. Only reads.
## A line about a settler who is still here can be clicked to jump to them.

## A clickable line was clicked (the first settler in it who is still in the village).
signal settler_clicked(settler_id: int)

## The most lines shown at once (all are kept and saved).
@export var max_lines: int = 200

const EMPTY_TEXT := "Nothing has happened yet."

var _chronicle: Chronicle
## Takes a settler id and says whether they are still in the village.
var _is_here: Callable


func _ready() -> void:
	super()
	opened.connect(refresh)


## Connects the scroll to the game. Call once.
func setup(chronicle: Chronicle, is_here: Callable = Callable()) -> void:
	_chronicle = chronicle
	_is_here = is_here
	chronicle.entry_added.connect(_on_entry_added)


func refresh() -> void:
	if _chronicle == null:
		return
	for child in content().get_children():
		content().remove_child(child)
		child.queue_free()
	if _chronicle.entries.is_empty():
		_add_label(EMPTY_TEXT, &"ParchmentMutedLabel")
		return
	var day := -1
	var oldest := maxi(_chronicle.entries.size() - max_lines, 0)
	for index in range(_chronicle.entries.size() - 1, oldest - 1, -1):
		var entry := _chronicle.entries[index]
		if entry.day != day:
			day = entry.day
			_add_label("Day %d" % day, &"ParchmentHeadingLabel")
		var settler_id := _settler_to_show(entry)
		if settler_id == 0:
			_add_label(entry.text, &"ParchmentLabel")
		else:
			_make_clickable(_add_label(entry.text, &"ParchmentLinkLabel"), settler_id)


## The shown texts, headings included. Used by tests.
func line_texts() -> Array[String]:
	var texts: Array[String] = []
	for child in content().get_children():
		texts.append((child as Label).text)
	return texts


func _on_entry_added(_entry: ChronicleEntry) -> void:
	if is_open():
		refresh()


## The first settler in the line who can be jumped to, or 0 for none.
func _settler_to_show(entry: ChronicleEntry) -> int:
	if _is_here.is_valid():
		for settler_id in entry.people:
			if _is_here.call(settler_id):
				return settler_id
	return 0


func _make_clickable(label: Label, settler_id: int) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	label.tooltip_text = "Click to go there"
	label.gui_input.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed("select_building"):
			label.accept_event()
			settler_clicked.emit(settler_id))


func _add_label(text: String, style: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = style
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content().add_child(label)
	return label
