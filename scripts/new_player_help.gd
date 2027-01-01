class_name NewPlayerHelp
extends Node
## Main's helper for new players: the First steps, What is new and Credits scrolls, the
## First steps button on the Village needs note, and the problem report file.

## Something to tell the player.
signal message(text: String)

const GUIDE: GuideDef = preload("res://data/guide.tres")
const REPORT_DIR := "user://reports"
## The player's actions, if the game records them.
const REPLAYS: Array[String] = ["user://replays/last_session.jsonl", "user://replays/previous_session.jsonl"]
const LOG_DIR := "user://logs"
## The log of this run and of the two before it.
const LOGS_KEPT := 3

## The newest of these goes in the report: after a crash, the running village is a new one.
var autosave_defs: Array[AutosaveDef] = [preload("res://data/autosave.tres"), preload("res://data/quit_save.tres")]
var settings := GuideSettings.new()
var first_steps_scroll: FirstStepsScroll
var guide_scroll: GuideScroll
var button: FirstStepsButton
var _state: GameState
var _system: WorkerSystem
## False until `enable`: a Main that a test adds shows nothing by itself.
var _enabled := false


## Makes the two scrolls in `ui`, under `pause_menu`.
func make_scrolls(ui: Node, pause_menu: Node) -> void:
	first_steps_scroll = (load("res://ui/FirstStepsScroll.tscn") as PackedScene).instantiate() as FirstStepsScroll
	guide_scroll = (load("res://ui/GuideScroll.tscn") as PackedScene).instantiate() as GuideScroll
	for scroll: ParchmentScroll in [first_steps_scroll, guide_scroll]:
		ui.add_child(scroll)
		ui.move_child(scroll, pause_menu.get_index())


func scrolls() -> Array[ParchmentScroll]:
	return [first_steps_scroll, guide_scroll]


func setup(state: GameState, system: WorkerSystem, needs_note: VillageNeedsNote) -> void:
	_state = state
	_system = system
	button = FirstStepsButton.new()
	needs_note.add_footer(button)
	button.pressed.connect(show_first_steps)
	first_steps_scroll.hide_pressed.connect(_close_first_steps)


## Turns on what happens by itself: the reminder button and the scroll shown at the start.
## `has_saves` tells an old player from a new one.
func enable(has_saves: bool, settings_path: String = ResourcePins.DEFAULT_PATH) -> void:
	settings = GuideSettings.new(settings_path)
	settings.load_or_default()
	_enabled = true
	var first_start := settings.seen_version.is_empty()
	var is_new := first_start and not has_saves
	var show_news := not is_new and settings.seen_version != GUIDE.news_version
	if first_start and has_saves:
		settings.first_steps_closed = true   # somebody who has played needs no reminder
	settings.seen_version = GUIDE.news_version
	settings.save()
	button.setup(_button_text)
	if is_new:
		show_first_steps()
	elif show_news:
		show_news_scroll()


func show_first_steps() -> void:
	var done: Array[bool] = []
	for step in GUIDE.steps:
		done.append(FirstSteps.is_done(step, _state, _system))
	first_steps_scroll.show_steps(GUIDE.steps, done, _enabled and not settings.first_steps_closed)


func show_news_scroll() -> void:
	guide_scroll.show_sections("What is new", "Version %s" % GameVersion.number(), GUIDE.news)


func show_credits() -> void:
	guide_scroll.show_sections("Credits", "Banners over Thornvale", GUIDE.credits)


## The key tips for the Help page, only for keys the game has.
static func tips() -> PackedStringArray:
	var result := PackedStringArray()
	for tip in GUIDE.tips:
		if InputMap.has_action(tip.action):
			result.append(KeyBindings.fill(tip.text))
	return result


func _button_text() -> String:
	if settings.first_steps_closed:
		return ""
	var done := FirstSteps.done_count(GUIDE, _state, _system)
	if done >= GUIDE.steps.size():
		_close_first_steps.call_deferred()
		message.emit("First steps done. %s is on its way" % _state.identity.village_name)
		settings.first_steps_closed = true
		return ""
	return "First steps %d of %d" % [done, GUIDE.steps.size()]


func _close_first_steps() -> void:
	settings.first_steps_closed = true
	settings.save()
	first_steps_scroll.close()
	button.refresh()


## Packs the report into a new zip and returns its path ("" if it could not be written).
## `village_path` is a fresh save of the running game, `screenshot` may be null.
func write_report(what_happened: String, village_path: String, screenshot: Image,
		folder: String = REPORT_DIR) -> String:
	var entries: Dictionary[String, PackedByteArray] = {}
	entries["note.txt"] = ProblemReport.without_user_names(_note(what_happened, village_path)).to_utf8_buffer()
	if FileAccess.file_exists(village_path):
		entries["village.json"] = FileAccess.get_file_as_bytes(village_path)
	var autosave := _last_autosave()
	if not autosave.is_empty():
		entries["last_autosave.json"] = FileAccess.get_file_as_bytes(autosave)
	if screenshot != null and not screenshot.is_empty():
		entries["screen.png"] = screenshot.save_png_to_buffer()
	for path in _recent_logs():
		entries["logs/" + path.get_file()] = ProblemReport.clean_file(path)
	for path in REPLAYS:
		if FileAccess.file_exists(path):
			entries["replays/" + path.get_file()] = ProblemReport.clean_file(path)
	var stamp := Time.get_datetime_string_from_system().replace(":", "").replace("T", "-")
	var zip_path := "%s/thornvale-report-%s.zip" % [folder, stamp]
	return zip_path if ProblemReport.write(zip_path, entries) == OK else ""


func _note(what_happened: String, village_path: String) -> String:
	var said := what_happened.strip_edges()
	var lines := PackedStringArray([
		"Banners over Thornvale, problem report",
		"Version: %s" % GameVersion.label(),
		"Time: %s" % Time.get_datetime_string_from_system(false, true),
		"System: %s %s" % [OS.get_name(), OS.get_version()],
		"Graphics: %s" % RenderingServer.get_video_adapter_name(),
		"Window: %s" % str(DisplayServer.window_get_size()),
		"Map seed: %d" % (_state.map_settings.map_seed if _state.map_settings != null else 0),
		"Village played: %d h %d min" % [int(_state.played_seconds / 3600.0), int(_state.played_seconds / 60.0) % 60],
		"Village included: %s" % ("yes" if FileAccess.file_exists(village_path) else "no"),
		"To open the village, copy village.json into the game's saves folder.",
		"",
		"What happened:",
		said if not said.is_empty() else "(nothing written)",
	])
	return "\n".join(lines) + "\n"


## The newest autosave or quit save, "" if there is none.
func _last_autosave() -> String:
	var newest := ""
	for def in autosave_defs:
		var path := SaveSlots.slot_path(Autosave.slot_name(def, 1))
		if FileAccess.file_exists(path) and (newest.is_empty()
				or FileAccess.get_modified_time(path) > FileAccess.get_modified_time(newest)):
			newest = path
	return newest


## The newest log files, this run's first.
func _recent_logs() -> Array[String]:
	var files: Array[String] = []
	if not DirAccess.dir_exists_absolute(LOG_DIR):
		return files
	for file_name in DirAccess.get_files_at(LOG_DIR):
		if file_name.get_extension() == "log":
			files.append("%s/%s" % [LOG_DIR, file_name])
	files.sort_custom(func(a: String, b: String) -> bool:
		return FileAccess.get_modified_time(a) > FileAccess.get_modified_time(b))
	return files.slice(0, LOGS_KEPT)
