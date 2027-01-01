class_name MainSaves
extends RefCounted
## Main's saving, loading and problem report.

var _main: Main


func _init(owner: Main) -> void:
	_main = owner


func make_save_context() -> SaveContext:
	var ctx := SaveContext.new()
	ctx.building_catalog = _main.building_catalog
	ctx.resource_catalog = _main.resource_catalog
	ctx.road_catalog = _main.road_catalog
	ctx.unit_catalog = _main.unit_catalog
	ctx.crop_catalog = _main.crop_catalog
	ctx.research_catalog = _main.research_catalog
	ctx.rank_catalog = _main.rank_catalog
	ctx.terrain_catalog = _main.terrain_catalog
	ctx.path_wear_def = _main.path_wear_def
	ctx.game_rules = _main.game_rules
	ctx.clock_def = _main.game_clock_def
	ctx.hunger_def = _main.hunger_def
	ctx.daily_routine_def = _main.daily_routine_def
	ctx.letter_catalog = _main.letter_catalog
	ctx.social_def = _main.social_def
	ctx.warmth_def = _main.warmth_def
	return ctx


func quick_save() -> void:
	save_to_slot(SaveSlots.QUICK_NAME, "Quick save")


## Saves the running game into a slot (a file in user://saves). Returns true if it worked.
func save_to_slot(slot_name: String, display_name: String) -> bool:
	var saved := save_paused_free(func(session: GameSession) -> bool:
		return SaveLoadService.save_slot(session, make_save_context(), slot_name, display_name))
	var text := "Saved" if saved else "Could not save"
	_main._message_label.show_message(text)
	_main._pause_menu.show_status("%s: %s" % [text, slot_name] if saved else text)
	return saved


## The morning save: keeps the last few (see Autosave).
func autosave() -> void:
	var saved := save_paused_free(func(session: GameSession) -> bool:
		return Autosave.save(session, make_save_context(), _main.autosave_def))
	# A quiet "Autosaved" must not cover news the player can still click.
	if not saved or not _main._message_label.is_clickable():
		_main._message_label.show_message("Autosaved" if saved else "Could not autosave")


## Saves, then ends the program, or does `leave` (back to the title screen). If the save fails
## the player is told and asked first.
func save_and_quit(leave: Callable = Callable()) -> void:
	var done := leave if leave.is_valid() else _main.quit_game
	_main.confirm_dialog.dismiss()   # an open question must not save the game as paused
	var saved := save_paused_free(func(session: GameSession) -> bool:
		return Autosave.save(session, make_save_context(), _main.quit_save_def, _main.QUIT_SAVE_NAME))
	if saved:
		done.call()
		return
	if not _main._pause_menu.is_open():
		_main.open_menu()
	_main._pause_menu.ask_quit_unsaved(done)


## Hands the running game to `write` for saving and returns its answer.
func save_paused_free(write: Callable) -> bool:
	var session := GameSession.new()
	session.settings = _main._map_view.settings
	session.state = _main.game_state
	session.pathfinding = _main.pathfinding
	session.worker_system = _main.worker_system
	session.path_wear = _main.path_wear
	session.hunger_system = _main.hunger_system
	# A letter holds the clock paused: save the player's own pause and speed, not the hold.
	var holding := _main._scrolls.clock_hold.is_holding()
	_main._scrolls.clock_hold.release(_main.game_state)
	session.social = _main.social
	session.stories = _main.stories
	session.warmth_system = _main.warmth_system
	session.picture = _main._menu_picture if _main.is_menu_open() else SavePicture.capture(_main.get_viewport())
	var saved: bool = write.call(session)
	if holding:
		_main._scrolls.clock_hold.hold(_main.game_state)
	return saved


## F4. Loading throws the running village away, so it asks first.
func quick_load() -> void:
	if not SaveSlots.exists(SaveSlots.QUICK_NAME):
		load_from_slot(SaveSlots.QUICK_NAME)   # only says there is none
		return
	_main.confirm_dialog.ask("Load the quick save? Your current village is replaced, and anything not saved is lost.",
			load_from_slot.bind(SaveSlots.QUICK_NAME))


## A load picked on the Load screen: like load_from_slot, then the summary scroll (not after F4).
func load_from_menu(slot_name: String) -> void:
	var view_settings := ViewSettings.new()
	view_settings.load_or_default()
	Main.pending_summary = view_settings.load_summary
	load_from_slot(slot_name)
	if Main.pending_session == null:
		Main.pending_summary = false


## Builds the saved game in logic, then reloads the scene so every view is made fresh for it.
func load_from_slot(slot_name: String) -> void:
	if not SaveSlots.exists(slot_name):
		_main._message_label.show_message("No saved game yet (%s saves)" % KeyBindings.label(&"quick_save") if slot_name == SaveSlots.QUICK_NAME else "No such save")
		return
	var session := SaveLoadService.load_slot(make_save_context(), slot_name)
	if session == null:
		var reason := SaveLoadService.last_error if not SaveLoadService.last_error.is_empty() else "Could not load the save"
		_main._message_label.show_message(reason)
		_main._pause_menu.show_status(reason)
		return
	Main.pending_session = session
	MapView.pending_map = session.state.map
	MapView.pending_settings = session.settings
	_main.get_tree().reload_current_scene()


## A copy of the village in the friends folder, to send.
func save_friend_copy() -> void:
	DirAccess.make_dir_recursive_absolute(VillageVisit.FOLDER)
	var path := "%s/%s" % [VillageVisit.FOLDER, VillageVisit.MY_COPY]
	var saved := save_paused_free(func(session: GameSession) -> bool:
		return SaveLoadService.save_game(session, make_save_context(), path, "My village"))
	_main._pause_menu.show_friends()
	_main._pause_menu.show_status("Saved %s. Send this file to your friend." % VillageVisit.MY_COPY if saved \
			else "Could not save")
	if saved:
		_main._pause_menu.open_friends_folder()


## Opens the watch window on a friend's village. Squad 0 = every armed settler.
func raid_friend(file_name: String, squad: int, folder: String = VillageVisit.FOLDER) -> VisitView:
	var members := VillageVisit.armed(_main.worker_system.workers)
	if squad > 0:
		var ids := _main.game_state.squads.ids(squad)
		members = members.filter(func(w: Worker) -> bool: return ids.has(w.settler_id))
	if members.is_empty():
		_main._pause_menu.show_status("Nobody there can fight. Arm your settlers first.")
		return null
	var friend := VillageVisit.load_village(make_save_context(), "%s/%s" % [folder, file_name])
	if friend == null:
		_main._pause_menu.show_status(VillageVisit.last_error)
		return null
	var visit := VillageVisit.new(friend)
	if not visit.start(members):
		_main._pause_menu.show_status("Your squad finds no way into this village.")
		return null
	var view := VisitView.new()
	_main.get_node("UI").add_child(view)
	view.show_visit(visit)
	return view


## Writes a settler's life story into a file; the message opens its folder.
func save_life_story(settler_id: int, folder: String = LifeStoryFile.FOLDER) -> String:
	var path := LifeStoryFile.write(_main.game_state, _main.worker_system, settler_id, folder)
	if path.is_empty():
		_main._message_label.show_message("Could not save the life story")
		return ""
	var full := ProjectSettings.globalize_path(path)
	_main._message_label.show_message("Saved %s. Click to open the folder." % full.get_file(),
			func() -> void: _main._pause_menu.open_folder.call(full.get_base_dir()))
	return path


## Makes the zip a player can send. The village goes in from a fresh save of its own, so no
## save slot is touched.
func report_problem(what_happened: String, folder: String = NewPlayerHelp.REPORT_DIR) -> String:
	var village := folder + "/village.tmp"
	save_paused_free(func(session: GameSession) -> bool:
		return SaveLoadService.save_game(session, make_save_context(), village, "Problem report"))
	var zip_path := _main.help.write_report(what_happened, village, _main._menu_screenshot, folder)
	DirAccess.remove_absolute(village)
	if zip_path.is_empty():
		_main._pause_menu.show_status("Could not make the report file.")
		return ""
	var full := ProjectSettings.globalize_path(zip_path)
	_main._pause_menu.show_status("Saved %s. Send it to whoever gave you the game." % full.get_file())
	_main._pause_menu.open_folder.call(full.get_base_dir())
	return zip_path
