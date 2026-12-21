class_name ChroniclePanel
extends ParchmentScroll
## The Chronicle scroll (C key): the village's history by day, newest first. Only reads.

## The most lines shown at once (all are kept and saved).
@export var max_lines: int = 200

const EMPTY_TEXT := "Nothing has happened yet."

var _chronicle: Chronicle


func _ready() -> void:
	super()
	opened.connect(refresh)


## Connects the scroll to the game. Call once.
func setup(chronicle: Chronicle) -> void:
	_chronicle = chronicle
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
		_add_label(entry.text, &"ParchmentLabel")


## The shown texts, headings included. Used by tests.
func line_texts() -> Array[String]:
	var texts: Array[String] = []
	for child in content().get_children():
		texts.append((child as Label).text)
	return texts


func _on_entry_added(_entry: ChronicleEntry) -> void:
	if is_open():
		refresh()


func _add_label(text: String, style: StringName) -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = style
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content().add_child(label)
