class_name PauseMenu
extends Control
## The Esc menu: Resume, Save game, Load game, New game, Help, Save and quit. It only draws and asks:
## Main does the saving and loading (signals below). The game stands still while it is open (Main stops the
## simulation). The layout is built in code (_build).

signal resume_requested
## A slot name (the file) and the name to show in the list.
signal save_requested(slot_name: String, display_name: String)
signal load_requested(slot_name: String)
signal quit_requested
## "Save and quit to title".
signal title_requested
## The player changed a key (see KeysPage).
signal keys_changed
signal new_game_requested(seed_value: int, start: StartSettings, difficulty: DifficultyDef,
		identity: VillageIdentity)
## The "Show all names" box was ticked or unticked.
signal show_all_names_toggled(on: bool)
## The "Move camera at screen edge" box was ticked or unticked.
signal edge_scroll_toggled(on: bool)
## "Summary after loading" was ticked or unticked.
signal load_summary_toggled(on: bool)
## A button on the Help page: &"first_steps", &"news" or &"credits".
signal guide_requested(page: StringName)
## "Make the report file", with what the player typed.
signal report_requested(what_happened: String)
## "Save a copy for a friend".
signal friend_copy_requested
## Raid the village in this file of the friends folder; squad 0 = every armed settler.
signal friend_raid_requested(file_name: String, squad: int)

enum Mode { MAIN, SAVE, LOAD, NEW_GAME, HELP, REPORT, FRIENDS, SETTINGS, KEYS }

const PICTURE_SIZE := Vector2(128, 72)
const STARTS: StartCatalog = preload("res://data/start_catalog.tres")

## The start picked in the New game box.
var selected_start: StartSettings = STARTS.starts[0]
## The title screen's menu: no village runs, so nothing to resume, save or lose. Set before adding.
var on_title := false
var _start_buttons: Dictionary[StringName, Button] = {}
var _start_note: Label
## The difficulty picked in the New game box.
var selected_difficulty: DifficultyDef = SaveLoadService.DIFFICULTIES.usual
var _difficulty_buttons: Dictionary[StringName, Button] = {}
var _difficulty_note: Label
## The name and banner being made in the New game box.
var new_identity := VillageIdentity.new()
var _village_edit: LineEdit
var _banner_preview: VillageBanner

var _mode: Mode = Mode.MAIN
var _main_box: VBoxContainer
var _slots_box: VBoxContainer
var _slots_title: Label
var _name_row: HBoxContainer
var _name_edit: LineEdit
var _list: VBoxContainer
var _status: Label
var _confirm: ConfirmDialog
var _new_box: VBoxContainer
var _seed_edit: LineEdit
var _seed_button: Button
var _map_seed: int = 0
var _names_box: CheckBox
var _edge_box: CheckBox
var _summary_box: CheckBox
var _help_box: VBoxContainer
var _report_box: VBoxContainer
var _friends_box: VBoxContainer
var _settings_box: VBoxContainer
var _keys_page: KeysPage
var _friends_list: VBoxContainer
var _squad_pick: OptionButton
var _report_edit: TextEdit
## Opens a folder in the computer's file browser (tests swap it out).
var open_folder: Callable = OS.shell_open
## Puts the map seed on the clipboard (tests swap it).
var copy_text: Callable = DisplayServer.clipboard_set


func _ready() -> void:
	_build()
	visible = false


func is_open() -> bool:
	return visible


func open() -> void:
	visible = true
	_show_main()


func close() -> void:
	visible = false
	_confirm.dismiss()


func mode() -> Mode:
	return _mode


## Shows a short line under the buttons ("Saved ...").
func show_status(text: String) -> void:
	_status.text = text


## Esc closes the menu (or goes back from the file list). While it is open, keys never reach
## the game behind it, except when typing a name.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause_menu"):
		if _mode == Mode.MAIN:
			resume_requested.emit()
		elif _mode == Mode.REPORT:
			show_help()
		elif _mode == Mode.KEYS:
			show_settings()
		else:
			_show_main()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and not _is_typing():
		get_viewport().set_input_as_handled()


func _is_typing() -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	return focused is LineEdit or focused is TextEdit


func _show_main() -> void:
	_mode = Mode.MAIN
	_main_box.visible = true
	_slots_box.visible = false
	_new_box.visible = false
	_help_box.visible = false
	_report_box.visible = false
	_friends_box.visible = false
	_settings_box.visible = false
	_keys_page.visible = false
	_status.text = ""


## Window, interface size, sound and the tick boxes.
func show_settings() -> void:
	_show_main()
	_mode = Mode.SETTINGS
	_main_box.visible = false
	_settings_box.visible = true


func show_keys() -> void:
	_show_main()
	_mode = Mode.KEYS
	_main_box.visible = false
	_keys_page.visible = true


## The friends' village files, each with its Raid button.
func show_friends() -> void:
	_show_main()
	_mode = Mode.FRIENDS
	_main_box.visible = false
	_friends_box.visible = true
	for child in _friends_list.get_children():
		_friends_list.remove_child(child)
		child.queue_free()
	var files := VillageVisit.files()
	if files.is_empty():
		var none := Label.new()
		none.text = "No village files yet."
		_friends_list.add_child(none)
	for file_name in files:
		_add_button(_friends_list, "Raid %s" % file_name.get_basename(), func() -> void:
			friend_raid_requested.emit(file_name, _squad_pick.get_selected_id()))


func open_friends_folder() -> void:
	DirAccess.make_dir_recursive_absolute(VillageVisit.FOLDER)
	var path := ProjectSettings.globalize_path(VillageVisit.FOLDER)
	if open_folder.call(path) != OK:
		show_status("Could not open %s" % path)


func show_help() -> void:
	_show_main()
	_mode = Mode.HELP
	_main_box.visible = false
	_help_box.visible = true


func show_report() -> void:
	_show_main()
	_mode = Mode.REPORT
	_main_box.visible = false
	_report_box.visible = true
	_report_edit.text = ""


## Asks for the report file with what is typed now.
func request_report() -> void:
	report_requested.emit(_report_edit.text)


func show_slots(new_mode: Mode) -> void:
	_mode = new_mode
	_main_box.visible = false
	_slots_box.visible = true
	_slots_title.text = "Save game" if new_mode == Mode.SAVE else "Load game"
	_name_row.visible = new_mode == Mode.SAVE
	_status.text = ""
	refresh_list()


## The seed of the running map, shown in the menu so it can be used again.
func set_map_seed(seed_value: int) -> void:
	_map_seed = seed_value
	_seed_button.text = "Map seed: %d (copy)" % seed_value


func copy_seed() -> void:
	copy_text.call(str(_map_seed))
	_seed_button.text = "Map seed: %d (copied)" % _map_seed


func show_new_game() -> void:
	_mode = Mode.NEW_GAME
	_main_box.visible = false
	_new_box.visible = true
	_seed_edit.text = ""
	_status.text = ""
	select_start(STARTS.starts[0].id)


## Picks which start the next new game uses.
func select_start(start_id: StringName) -> void:
	var start := STARTS.find(start_id)
	if start == null:
		return
	selected_start = start
	for other in _start_buttons:
		_start_buttons[other].set_pressed_no_signal(other == start_id)
	_start_note.text = start.description


## Ticks the "Show all names" box without sending the signal.
func set_show_all_names(on: bool) -> void:
	_names_box.set_pressed_no_signal(on)


## Ticks the "Move camera at screen edge" box without sending the signal.
func set_edge_scroll(on: bool) -> void:
	_edge_box.set_pressed_no_signal(on)


func set_load_summary(on: bool) -> void:
	_summary_box.set_pressed_no_signal(on)


## Start a new village from what is in the seed box. It asks first (`confirmed` skips that).
func request_new_game(seed_text: String, confirmed: bool = false) -> void:
	if not confirmed and not on_title:
		_ask("Start a new village? Anything not saved is lost.", request_new_game.bind(seed_text, true))
		return
	new_game_requested.emit(MapSeed.from_text(seed_text), selected_start, selected_difficulty, _typed_identity())


## Rebuilds the list of save files (newest first).
func refresh_list() -> void:
	for child in _list.get_children():
		child.queue_free()
		_list.remove_child(child)
	var slots := SaveSlots.list()
	if slots.is_empty():
		var none := Label.new()
		none.text = "No save files yet."
		_list.add_child(none)
	for entry in slots:
		_list.add_child(_make_row(entry))


## How many save files the list shows (tests).
func row_count() -> int:
	var count := 0
	for child in _list.get_children():
		if child is HBoxContainer:
			count += 1
	return count


## Save under this name. If a file of that name exists it asks first (`confirmed` skips that).
func request_save(raw_name: String, confirmed: bool = false) -> void:
	var slot := SaveSlots.sanitize(raw_name)
	if slot.is_empty():
		show_status("Type a name for the save.")
		return
	if SaveSlots.exists(slot) and not confirmed:
		_ask("Overwrite '%s'?" % slot, request_save.bind(raw_name, true))
		return
	save_requested.emit(slot, raw_name.strip_edges())


## Loading throws the running village away, so it asks first (`confirmed` skips that).
func request_load(slot_name: String, shown_name: String = "", confirmed: bool = false) -> void:
	if not confirmed and not on_title:
		var shown := shown_name if not shown_name.is_empty() else slot_name
		_ask("Load '%s'? Your current village is replaced, and anything not saved is lost." % shown,
				request_load.bind(slot_name, shown_name, true))
		return
	load_requested.emit(slot_name)


## Shows the folder with the save files (to back them up or send one to a friend).
func open_saves_folder() -> void:
	DirAccess.make_dir_recursive_absolute(SaveSlots.DIR)
	var path := ProjectSettings.globalize_path(SaveSlots.DIR)
	if open_folder.call(path) != OK:
		show_status("Could not open %s" % path)


func request_delete(slot_name: String, confirmed: bool = false) -> void:
	if not confirmed:
		_ask("Delete '%s'?" % slot_name, request_delete.bind(slot_name, true))
		return
	SaveSlots.delete(slot_name)
	refresh_list()


## The save on quitting failed: quit anyway only if the player says so.
func ask_quit_unsaved(quit_anyway: Callable) -> void:
	show_status("Could not save.")
	_ask("Could not save the game. Quit anyway? Progress since your last save is lost.", quit_anyway)


func _ask(text: String, action: Callable) -> void:
	_confirm.ask(text, action)


func _on_slot_pressed(entry: Dictionary) -> void:
	if _mode == Mode.SAVE:
		request_save(String(entry["slot"]))
	elif entry["valid"]:
		request_load(String(entry["slot"]), String(entry["name"]))


func _make_row(entry: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_child(_make_picture(entry))
	var banner := VillageBanner.new(Vector2(30, 60))
	banner.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	banner.show_identity(entry["village"])
	row.add_child(banner)
	var slot_button := Button.new()
	slot_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	slot_button.clip_text = true   # a long name must not widen the menu
	slot_button.text = _row_text(entry)
	slot_button.disabled = _mode == Mode.LOAD and not entry["valid"]
	slot_button.pressed.connect(_on_slot_pressed.bind(entry))
	row.add_child(slot_button)
	var delete_button := Button.new()
	delete_button.text = "Delete"
	delete_button.pressed.connect(request_delete.bind(String(entry["slot"])))
	row.add_child(delete_button)
	return row


func _row_text(entry: Dictionary) -> String:
	if not entry["valid"]:
		return "%s  (damaged or from another version)" % entry["slot"]
	var real_time := Time.get_datetime_string_from_unix_time(int(entry["saved_at"]), true)
	var village := PackedStringArray([entry["village"].village_name])
	if entry["people"] >= 0:
		village.append("%d %s" % [entry["people"], "person" if entry["people"] == 1 else "people"])
	if not String(entry["rank"]).is_empty():
		village.append(entry["rank"])
	village.append(entry["when"])
	return "%s\n%s\n%s" % [entry["name"], "   ·   ".join(village), real_time]


## The save's picture; saves without one keep the same space empty.
func _make_picture(entry: Dictionary) -> TextureRect:
	var picture := TextureRect.new()
	picture.custom_minimum_size = PICTURE_SIZE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture = SavePicture.decode(entry["picture"])
	return picture


func _build() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 0)
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	_build_main_box(column)
	_build_slots_box(column)
	_build_new_box(column)
	_build_help_box(column)
	_build_report_box(column)
	_build_friends_box(column)
	_build_settings_box(column)
	_keys_page = KeysPage.new()
	_keys_page.keys_changed.connect(func() -> void: keys_changed.emit())
	column.add_child(_keys_page)
	_add_button(_keys_page, "Back", show_settings)
	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_status)
	_confirm = ConfirmDialog.new()   # no setup: the game already stands still in this menu
	add_child(_confirm)


func _build_main_box(parent: Control) -> void:
	_main_box = VBoxContainer.new()
	_main_box.add_theme_constant_override("separation", 8)
	parent.add_child(_main_box)
	var title := Label.new()
	title.text = "Banners over Thornvale" if on_title else "Paused"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_main_box.add_child(title)
	if on_title:
		_build_title_buttons()
		return
	_add_button(_main_box, "Resume", func() -> void: resume_requested.emit())
	_add_button(_main_box, "Save game", show_slots.bind(Mode.SAVE))
	_add_button(_main_box, "Load game", show_slots.bind(Mode.LOAD))
	_add_button(_main_box, "New game", show_new_game)
	_add_button(_main_box, "Friends' villages", show_friends)
	_add_button(_main_box, "Settings", show_settings)
	_add_button(_main_box, "Help", show_help)
	_add_button(_main_box, "Save and quit to title", func() -> void: title_requested.emit())
	_add_button(_main_box, "Save and quit to desktop", func() -> void: quit_requested.emit())
	_seed_button = Button.new()
	_seed_button.name = "SeedButton"
	_seed_button.flat = true
	_seed_button.pressed.connect(copy_seed)
	_main_box.add_child(_seed_button)
	var version := Label.new()
	version.name = "VersionLabel"
	version.text = "Version %s" % GameVersion.label()
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_main_box.add_child(version)


func _build_title_buttons() -> void:
	var newest := SaveSlots.list().filter(func(entry: Dictionary) -> bool: return entry["valid"])
	if not newest.is_empty():
		var slot := String(newest[0]["slot"])
		_add_button(_main_box, "Continue\n%s   ·   %s" % ["%s, %s" % [newest[0]["village"].village_name, newest[0]["name"]], newest[0]["when"]],
				func() -> void: load_requested.emit(slot))
	_add_button(_main_box, "New game", show_new_game)
	_add_button(_main_box, "Load game", show_slots.bind(Mode.LOAD))
	_add_button(_main_box, "Settings", show_settings)
	_add_button(_main_box, "Quit", func() -> void: quit_requested.emit())
	var version := Label.new()
	version.text = "Version %s" % GameVersion.label()
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_main_box.add_child(version)


func _build_settings_box(parent: Control) -> void:
	_settings_box = VBoxContainer.new()
	_settings_box.add_theme_constant_override("separation", 8)
	parent.add_child(_settings_box)
	var title := Label.new()
	title.text = "Settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_settings_box.add_child(title)
	_settings_box.add_child(FullscreenSwitch.new())
	_settings_box.add_child(UiSizeSlider.new())
	_settings_box.add_child(VolumeSlider.new(&"Master", "All sound"))
	_settings_box.add_child(VolumeSlider.new(&"Music", "Music"))
	_settings_box.add_child(VolumeSlider.new(&"Sounds", "Sounds"))
	_names_box = CheckBox.new()
	_names_box.text = "Show all names"
	_names_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_names_box.toggled.connect(func(on: bool) -> void: show_all_names_toggled.emit(on))
	_settings_box.add_child(_names_box)
	_edge_box = CheckBox.new()
	_edge_box.text = "Move camera at screen edge"
	_edge_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_edge_box.toggled.connect(func(on: bool) -> void: edge_scroll_toggled.emit(on))
	_settings_box.add_child(_edge_box)
	_summary_box = CheckBox.new()
	_summary_box.text = "Summary after loading"
	_summary_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_summary_box.toggled.connect(func(on: bool) -> void: load_summary_toggled.emit(on))
	_settings_box.add_child(_summary_box)
	_settings_box.add_child(FrameRateSwitch.new())
	_add_button(_settings_box, "Keys", show_keys)
	_add_button(_settings_box, "Back", _show_main)


func _build_slots_box(parent: Control) -> void:
	_slots_box = VBoxContainer.new()
	_slots_box.add_theme_constant_override("separation", 8)
	parent.add_child(_slots_box)
	_slots_title = Label.new()
	_slots_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_slots_box.add_child(_slots_title)
	_name_row = HBoxContainer.new()
	_slots_box.add_child(_name_row)
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Name of the new save"
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.max_length = SaveSlots.MAX_NAME_LENGTH
	_name_edit.text_submitted.connect(func(text: String) -> void: request_save(text))
	_name_row.add_child(_name_edit)
	_add_button(_name_row, "Save", func() -> void: request_save(_name_edit.text))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 340)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_slots_box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_add_button(_slots_box, "Open saves folder", open_saves_folder)
	_add_button(_slots_box, "Back", _show_main)


func _build_new_box(parent: Control) -> void:
	_new_box = VBoxContainer.new()
	_new_box.add_theme_constant_override("separation", 8)
	_new_box.visible = false
	parent.add_child(_new_box)
	var title := Label.new()
	title.text = "New game"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_new_box.add_child(title)
	_build_identity_row(_new_box)
	_build_start_buttons(_new_box)
	_build_difficulty_buttons(_new_box)
	var row := HBoxContainer.new()
	_new_box.add_child(row)
	_seed_edit = LineEdit.new()
	_seed_edit.placeholder_text = "Map seed (empty = random)"
	_seed_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_seed_edit.max_length = SaveSlots.MAX_NAME_LENGTH
	_seed_edit.text_submitted.connect(func(text: String) -> void: request_new_game(text))
	row.add_child(_seed_edit)
	_add_button(row, "Random", func() -> void: _seed_edit.text = str(MapSeed.random()))
	_add_button(_new_box, "Start", func() -> void: request_new_game(_seed_edit.text))
	_add_button(_new_box, "Back", _show_main)


## The village's name, its banner and a button for each part of the banner.
func _build_identity_row(parent: Control) -> void:
	_village_edit = LineEdit.new()
	_village_edit.name = "VillageName"
	_village_edit.placeholder_text = "Village name (%s)" % VillageIdentity.USUAL_NAME
	_village_edit.max_length = VillageIdentity.MAX_NAME_LENGTH
	parent.add_child(_village_edit)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(row)
	_banner_preview = VillageBanner.new()
	row.add_child(_banner_preview)
	var choices := VillageBanner.CHOICES
	for part: Array in [["Cloth", &"cloth", choices.cloths.size()], ["Trim", &"trim", choices.trims.size()],
			["Pattern", &"pattern", choices.patterns.size()], ["Emblem", &"emblem", choices.emblems.size()]]:
		var button := _add_button(row, part[0], change_banner.bind(part[1], part[2]))
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_banner_preview.show_identity(new_identity)


## The next choice for one part of the new banner.
func change_banner(part: StringName, count: int) -> void:
	new_identity.set(part, (int(new_identity.get(part)) + 1) % count)
	_banner_preview.show_identity(new_identity)


func _typed_identity() -> VillageIdentity:
	var identity := VillageIdentity.from_dictionary(new_identity.to_dictionary())
	identity.village_name = VillageIdentity.clean_name(_village_edit.text)
	return identity


func _build_difficulty_buttons(parent: Control) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	for difficulty in SaveLoadService.DIFFICULTIES.difficulties:
		var button := Button.new()
		button.text = difficulty.display_name
		button.toggle_mode = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(select_difficulty.bind(difficulty.id))
		row.add_child(button)
		_difficulty_buttons[difficulty.id] = button
	_difficulty_note = Label.new()
	_difficulty_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_difficulty_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(_difficulty_note)
	select_difficulty(selected_difficulty.id)


func select_difficulty(difficulty_id: StringName) -> void:
	selected_difficulty = SaveLoadService.DIFFICULTIES.find(difficulty_id)
	for other in _difficulty_buttons:
		_difficulty_buttons[other].set_pressed_no_signal(other == selected_difficulty.id)
	_difficulty_note.text = selected_difficulty.description


func _build_help_box(parent: Control) -> void:
	_help_box = VBoxContainer.new()
	_help_box.add_theme_constant_override("separation", 8)
	_help_box.visible = false
	parent.add_child(_help_box)
	var title := Label.new()
	title.text = "Help"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_help_box.add_child(title)
	_add_button(_help_box, "First steps", func() -> void: guide_requested.emit(&"first_steps"))
	_add_button(_help_box, "What is new", func() -> void: guide_requested.emit(&"news"))
	_add_button(_help_box, "Credits", func() -> void: guide_requested.emit(&"credits"))
	_add_button(_help_box, "Report a problem", show_report)
	for tip in NewPlayerHelp.tips():
		var label := Label.new()
		label.text = tip
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_help_box.add_child(label)
	_add_button(_help_box, "Back", _show_main)


func _build_report_box(parent: Control) -> void:
	_report_box = VBoxContainer.new()
	_report_box.add_theme_constant_override("separation", 8)
	_report_box.visible = false
	parent.add_child(_report_box)
	var title := Label.new()
	title.text = "Report a problem"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_report_box.add_child(title)
	var explain := Label.new()
	explain.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	explain.custom_minimum_size = Vector2(580, 0)
	explain.text = "This makes one zip file on your computer and opens its folder. It holds your village, your last autosave, a picture of the screen, the game's logs, a record of your actions if there is one, and your computer's system and graphics card. Nothing is sent: you send the file yourself."
	_report_box.add_child(explain)
	_report_edit = TextEdit.new()
	_report_edit.placeholder_text = "What happened? (you can leave this empty)"
	_report_edit.custom_minimum_size = Vector2(0, 140)
	_report_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_report_box.add_child(_report_edit)
	_add_button(_report_box, "Make the report file", request_report)
	_add_button(_report_box, "Back", show_help)


func _build_friends_box(parent: Control) -> void:
	_friends_box = VBoxContainer.new()
	_friends_box.add_theme_constant_override("separation", 8)
	_friends_box.visible = false
	parent.add_child(_friends_box)
	var title := Label.new()
	title.text = "Friends' villages"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_friends_box.add_child(title)
	var explain := Label.new()
	explain.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	explain.custom_minimum_size = Vector2(580, 0)
	explain.text = "Send your copy to a friend. Put their file in the friends folder, then raid it. It is practice: neither village changes."
	_friends_box.add_child(explain)
	_add_button(_friends_box, "Save a copy for a friend", func() -> void: friend_copy_requested.emit())
	_add_button(_friends_box, "Open friends folder", open_friends_folder)
	_squad_pick = OptionButton.new()
	_squad_pick.add_item("All armed settlers", 0)
	for slot in range(1, Squads.COUNT + 1):
		_squad_pick.add_item("Squad %d" % slot, slot)
	_friends_box.add_child(_squad_pick)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 220)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_friends_box.add_child(scroll)
	_friends_list = VBoxContainer.new()
	_friends_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_friends_list)
	_add_button(_friends_box, "Back", _show_main)


## One toggle button per start, with the picked one's description under them.
func _build_start_buttons(parent: Control) -> void:
	var group := ButtonGroup.new()
	var row := HBoxContainer.new()
	parent.add_child(row)
	for start in STARTS.starts:
		var button := Button.new()
		button.text = start.display_name
		button.toggle_mode = true
		button.button_group = group
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(select_start.bind(start.id))
		row.add_child(button)
		_start_buttons[start.id] = button
	_start_note = Label.new()
	_start_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_start_note.custom_minimum_size = Vector2(360, 66)
	parent.add_child(_start_note)


func _add_button(parent: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	parent.add_child(button)
	return button
