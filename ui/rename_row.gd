class_name RenameRow
extends HBoxContainer
## Two text boxes to rename a settler: first name and surname. Hidden until opened.

## The player pressed Save or Enter.
signal name_submitted(first_name: String, surname: String)

var _first: LineEdit
var _surname: LineEdit


func _init() -> void:
	visible = false
	add_theme_constant_override("separation", 6)
	_first = _make_edit("First name")
	_surname = _make_edit("Surname")
	var save := Button.new()
	save.text = "Save"
	save.pressed.connect(submit)
	add_child(save)
	var cancel := Button.new()
	cancel.text = "Cancel"
	cancel.pressed.connect(close)
	add_child(cancel)


func open(first_name: String, surname: String) -> void:
	_first.text = first_name
	_surname.text = surname
	visible = true
	if is_inside_tree():
		_first.grab_focus()


func close() -> void:
	visible = false


## Fills the boxes as if the player typed. Used by tests.
func type_name(first_name: String, surname: String) -> void:
	_first.text = first_name
	_surname.text = surname


func submit() -> void:
	name_submitted.emit(_first.text, _surname.text)
	close()


func _make_edit(hint: String) -> LineEdit:
	var edit := LineEdit.new()
	edit.placeholder_text = hint
	edit.max_length = RenameSettlerCommand.MAX_LENGTH
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.text_submitted.connect(func(_text: String) -> void: submit())
	edit.gui_input.connect(_on_edit_input)
	add_child(edit)
	return edit


## Esc leaves renaming instead of closing the panel or opening the menu.
func _on_edit_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		close()
		accept_event()
