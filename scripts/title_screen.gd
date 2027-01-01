class_name TitleScreen
extends Control
## The first screen: Continue, New game, Load, Settings, Quit. The menu itself is the PauseMenu
## in its title form. This script loads or starts a village and hands it to Main.

const MAIN_SCENE := "res://scenes/Main.tscn"

var menu: PauseMenu
## Goes to the game screen (tests swap it).
var enter_game: Callable = func() -> void: get_tree().change_scene_to_file(MAIN_SCENE)
var _settings := ViewSettings.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().set_auto_accept_quit(true)   # Main turned it off; nothing to save here
	if get_tree().current_scene == self:
		FullscreenSwitch.apply_saved(get_window())
		KeyBindings.apply_saved()
	var background := ColorRect.new()
	background.color = UiPalette.CLOTH
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	menu = (load("res://ui/PauseMenu.tscn") as PackedScene).instantiate() as PauseMenu
	menu.on_title = true
	add_child(menu)
	_bind_tick_boxes()
	menu.load_requested.connect(load_village)
	menu.new_game_requested.connect(new_village)
	menu.quit_requested.connect(get_tree().quit)
	menu.open()


## Builds the saved village in logic, then goes to the game screen. A save that can't be
## loaded says why and stays here.
func load_village(slot_name: String) -> void:
	# An off-tree Main holds the catalogs a load needs; none of its _ready code runs.
	var probe := (load(MAIN_SCENE) as PackedScene).instantiate() as Main
	var session := SaveLoadService.load_slot(MainSaves.new(probe).make_save_context(), slot_name)
	probe.free()
	if session == null:
		var reason := SaveLoadService.last_error
		menu.show_status(reason if not reason.is_empty() else "Could not load the save")
		return
	_settings.load_or_default()
	Main.pending_summary = _settings.load_summary
	Main.pending_session = session
	MapView.pending_map = session.state.map
	MapView.pending_settings = session.settings
	enter_game.call()


func new_village(seed_value: int, start: StartSettings, difficulty: DifficultyDef,
		identity: VillageIdentity) -> void:
	Main.pending_session = null
	Main.pending_difficulty = difficulty
	Main.pending_identity = identity
	Main.pending_start = start
	MapView.pending_seed = seed_value
	enter_game.call()


## In the game Main looks after these boxes; here they are only remembered.
func _bind_tick_boxes() -> void:
	_settings.load_or_default()
	menu.set_show_all_names(_settings.show_all_names)
	menu.set_edge_scroll(_settings.edge_scroll)
	menu.set_load_summary(_settings.load_summary)
	menu.show_all_names_toggled.connect(func(on: bool) -> void:
		_settings.load_or_default()
		_settings.set_show_all_names(on))
	menu.edge_scroll_toggled.connect(func(on: bool) -> void:
		_settings.load_or_default()
		_settings.set_edge_scroll(on))
	menu.load_summary_toggled.connect(func(on: bool) -> void:
		_settings.load_or_default()
		_settings.set_load_summary(on))
