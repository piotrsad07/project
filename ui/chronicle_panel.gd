class_name ChroniclePanel
extends ParchmentScroll
## The Chronicle scroll (C key), with six tabs: the village's history by day, the letters
## answered and the news messages, each newest first, then the tapestry and the yearly
## timelapse, and what was written of the world elsewhere. Only reads. A line about a settler who is
## still here (or, in the messages, a building) can be clicked to jump there.

## A clickable line was clicked (the first settler in it who is still in the village).
signal settler_clicked(settler_id: int)
## A message about a building was clicked.
signal cell_clicked(cell: Vector2i)
## "Save life story" under a death line.
signal story_requested(settler_id: int)

enum Tab { CHRONICLE, LETTERS, MESSAGES, TAPESTRY, YEARS, ELSEWHERE }

const TAB_NAMES: Array[String] = ["Chronicle", "Letters", "Messages", "Tapestry", "Years", "Elsewhere"]
const ALL := &"all"
const FILTERS: Dictionary[StringName, String] = {
	ALL: "All", &"family": "Family", &"work": "Work", &"hardship": "Hardship", &"village": "Village"}
const EMPTY_TEXT := "Nothing has happened yet."
const EMPTY_FILTER_TEXT := "Nothing of this kind yet."
const NO_LETTERS_TEXT := "No answered letters yet. Letters answered before this update were not kept."
const NO_MESSAGES_TEXT := "No news yet."
const NO_ELSEWHERE_TEXT := "No chronicle of other places has reached you yet."
const STORY_LINK_TEXT := "Save life story"

## The most lines shown at once (all are kept and saved).
@export var max_lines: int = 200

var _chronicle: Chronicle
## Takes a settler id and says whether they are still in the village.
var _is_here: Callable
var _letters: LetterBox
var _messages: MessageLog
var _state: GameState
var _def: ChronicleDef
var _tab: Tab = Tab.CHRONICLE
## Where each tab was left (Tab -> scroll offset).
var _tab_offsets: Dictionary[int, float] = {}
var _filter: StringName = ALL
var _tab_buttons: Array[Button] = []
var _filter_buttons: Dictionary[StringName, Button] = {}
var _filter_row: HBoxContainer


func _ready() -> void:
	super()
	_make_rows()
	opened.connect(refresh)


## Connects the scroll to the game. Call once.
func setup(chronicle: Chronicle, is_here: Callable = Callable(), def: ChronicleDef = null) -> void:
	_chronicle = chronicle
	_is_here = is_here
	_def = def if def != null else chronicle.def
	chronicle.entry_added.connect(_on_entry_added)


## Fills the Tapestry and Years tabs.
func setup_legacy(state: GameState) -> void:
	_state = state


## Fills the Letters and Messages tabs.
func setup_archive(letters: LetterBox, messages: MessageLog) -> void:
	_letters = letters
	_messages = messages
	messages.added.connect(func(_entry: MessageEntry, _who: Worker, _where: PlacedBuilding) -> void:
		if is_open() and _tab == Tab.MESSAGES:
			refresh())


func select_tab(tab: Tab) -> void:
	if tab == _tab:
		refresh()
		return
	_tab_offsets[_tab] = wanted_scroll()
	_tab = tab
	refresh()
	restore_scroll(_tab_offsets.get(_tab, 0.0))


## One of FILTERS: which kind of chronicle line to show.
func select_filter(filter: StringName) -> void:
	_filter = filter
	_redraw_from_top()


func refresh() -> void:
	if _chronicle == null:
		return
	for i in _tab_buttons.size():
		_tab_buttons[i].set_pressed_no_signal(i == _tab)
	for filter in _filter_buttons:
		_filter_buttons[filter].set_pressed_no_signal(filter == _filter)
	_filter_row.visible = _tab == Tab.CHRONICLE
	for child in content().get_children():
		content().remove_child(child)
		child.queue_free()
	match _tab:
		Tab.CHRONICLE:
			_show_chronicle()
		Tab.LETTERS:
			_show_letters()
		Tab.MESSAGES:
			_show_messages()
		Tab.TAPESTRY:
			TapestryPage.fill(content(), _state)
		Tab.YEARS:
			TimelapsePage.fill(content(), _state)
		Tab.ELSEWHERE:
			_show_elsewhere()


func _show_elsewhere() -> void:
	var pages := WorldEvents.arrived_annals(_state) if _state != null else []
	if pages.is_empty():
		_add_label(NO_ELSEWHERE_TEXT, &"ParchmentMutedLabel")
	for page: Dictionary in pages:
		_add_label("Year %d" % int(page["year"]), &"ParchmentHeadingLabel")
		if (page["lines"] as Array).is_empty():
			_add_label("Nothing worth writing down.", &"ParchmentMutedLabel")
		for line: String in page["lines"]:
			_add_label(line, &"ParchmentLabel")


## The shown texts, headings included. Used by tests.
func line_texts() -> Array[String]:
	var texts: Array[String] = []
	for child in content().get_children():
		if child is Label:
			texts.append((child as Label).text)
	return texts


func _show_chronicle() -> void:
	var day := -1
	var shown := 0
	for index in range(_chronicle.entries.size() - 1, -1, -1):
		var entry := _chronicle.entries[index]
		if _filter != ALL and _def.filter_of(entry.kind) != _filter:
			continue
		if entry.day != day:
			day = entry.day
			_add_label("Day %d" % day, &"ParchmentHeadingLabel")
		var settler_id := _settler_to_show(entry)
		if settler_id == 0:
			_add_label(entry.text, &"ParchmentLabel")
		else:
			_make_clickable(_add_label(entry.text, &"ParchmentLinkLabel"), "Click to go there",
					func() -> void: settler_clicked.emit(settler_id))
		if entry.kind == &"death" and not entry.people.is_empty():
			var dead := entry.people[0]
			_make_clickable(_add_label(STORY_LINK_TEXT, &"ParchmentLinkLabel"), "Write their life into a text file",
					func() -> void: story_requested.emit(dead))
		shown += 1
		if shown >= max_lines:
			break
	if shown == 0:
		_add_label(EMPTY_TEXT if _chronicle.entries.is_empty() else EMPTY_FILTER_TEXT, &"ParchmentMutedLabel")


func _show_letters() -> void:
	if _letters == null or _letters.catalog == null or _letters.answered.is_empty():
		_add_label(NO_LETTERS_TEXT, &"ParchmentMutedLabel")
		return
	for index in range(_letters.answered.size() - 1, -1, -1):
		var past := _letters.answered[index]
		var letter := _letters.catalog.find(past.letter_id)
		if letter == null:
			continue
		_add_label("Day %d: %s" % [past.day, letter.title], &"ParchmentHeadingLabel")
		_add_label(letter.subtitle, &"ParchmentMutedLabel")
		_add_label(letter.body, &"ParchmentLabel")
		_add_label("You chose: %s" % past.choice_label, &"ParchmentLabel")
		if not past.story.is_empty():
			_add_label(past.story, &"ParchmentMutedLabel")


func _show_messages() -> void:
	if _messages == null or _messages.entries.is_empty():
		_add_label(NO_MESSAGES_TEXT, &"ParchmentMutedLabel")
		return
	var day := -1
	for index in range(_messages.entries.size() - 1, -1, -1):
		var entry := _messages.entries[index]
		if entry.day != day:
			day = entry.day
			_add_label("Day %d" % day, &"ParchmentHeadingLabel")
		var text := "%d:00  %s" % [entry.hour, entry.text]
		var here: bool = entry.settler_id != 0 and _is_here.is_valid() and _is_here.call(entry.settler_id)
		if here:
			_make_clickable(_add_label(text, &"ParchmentLinkLabel"), "Click to go there",
					func() -> void: settler_clicked.emit(entry.settler_id))
		elif entry.cell != MessageEntry.NO_CELL:
			_make_clickable(_add_label(text, &"ParchmentLinkLabel"), "Click to go there",
					func() -> void: cell_clicked.emit(entry.cell))
		else:
			_add_label(text, &"ParchmentLabel")


## The tab buttons and the filter buttons, above the scroll's content.
func _make_rows() -> void:
	var tabs := _add_row("Tabs")
	for i in TAB_NAMES.size():
		_tab_buttons.append(_add_toggle(tabs, TAB_NAMES[i], select_tab.bind(i)))
	_filter_row = _add_row("Filters")
	for filter in FILTERS:
		_filter_buttons[filter] = _add_toggle(_filter_row, FILTERS[filter], select_filter.bind(filter))


func _add_row(node_name: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = node_name
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	content().add_sibling(row)
	content().get_parent().move_child(row, content().get_index())
	return row


func _add_toggle(row: HBoxContainer, text: String, pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.theme_type_variation = &"ParchmentButton"
	button.pressed.connect(pressed)
	row.add_child(button)
	return button


func _redraw_from_top() -> void:
	refresh()
	scroll_by(-scroll_offset())


func _on_entry_added(_entry: ChronicleEntry) -> void:
	# The timelapse would start over.
	if is_open() and _tab != Tab.YEARS:
		refresh()


## The first settler in the line who can be jumped to, or 0 for none.
func _settler_to_show(entry: ChronicleEntry) -> int:
	if _is_here.is_valid():
		for settler_id in entry.people:
			if _is_here.call(settler_id):
				return settler_id
	return 0


func _make_clickable(label: Label, hint: String, clicked: Callable) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	label.tooltip_text = hint
	label.gui_input.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed("select_building"):
			label.accept_event()
			clicked.call())


func _add_label(text: String, style: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = style
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content().add_child(label)
	return label
