class_name SettlerPanel
extends PanelContainer
## The settler panel on the right (docs/ui_spec.md, piece 8): oval portrait, name with a gender
## sign, "Woodcutter, age 21", trait chips, and three tabs:
## - Overview: Lives in, Works at, Doing now, Last meal, the Hunger bar, and happiness with its reasons.
## - Jobs: the profession and workplace, and a drop-down to move the settler to a workplace with
##   a free slot or take them off work (AssignWorkerCommand / UnassignWorkerCommand).
## - Skills: every skill with its level and a bar to the next level; hovering a skill
##   says what the level and the next step give.
## - Story: the settler's life story, every chronicle line about them, oldest first.
## - Family: grandparents, parents, husband or wife, brothers, sisters and children.
## The Rename button under the name opens two text boxes (RenameSettlerCommand).
## Only shows the game; changes go through commands. Texts refresh twice a second while open
## and at once when the settler's state changes. Styles come from the theme by name.

## The close button was pressed.
## "Release from post" was pressed.
signal release_pressed(worker: Worker)
signal close_requested
## Something the player should read (a move left a child behind).
## "Save as text file" on the Story tab.
signal story_requested(settler_id: int)
signal notice(message: String)
## A friend's or rival's name was clicked.
signal settler_clicked(worker: Worker)
## "Lives in" or "Works at" was clicked.
signal building_clicked(building: PlacedBuilding)
## An arrow by the name was pressed (-1 previous, 1 next).
## Another settler was picked under "Compare with...".
signal compare_requested(first: Worker, second: Worker)
signal step_requested(step: int)

enum Tab { OVERVIEW, JOBS, SKILLS, STORY, FAMILY, GEAR }

## Seconds between refreshes of the texts and bars while the panel is open.
@export var refresh_interval: float = 0.5

const ON_FOOT_TEXT := "On foot"
const NO_WORKPLACE_TEXT := "No workplace (hauler)"
const NO_HAPPINESS_TEXT := "Happiness: no moods in this game"
const PRIORITIES_TEXT := "Job priorities: see the Jobs tab ({toggle_jobs})"
const NO_STORY_TEXT := "Nothing has been written about them yet."
## Height of the scrolling Story page.
const STORY_HEIGHT := 260.0
## Gap between the panel and the bottom of the window.
const BOTTOM_MARGIN := 18.0
## The skill list is never shrunk into less than this, however small the window.
const MIN_SKILLS_HEIGHT := 140.0

var _state: GameState
var _system: WorkerSystem
var _worker: Worker
var _social: SocialSystem
var _stories: LifeStories
## The dream for life and the craft rival.
var _story_lines: Label
var _social_label: Label
## The friend and rival names as links (the plain label shows when there are none).
var _social_links: HFlowContainer
## Settler ids in _social_links, so it is only rebuilt when they change.
var _social_ids := Vector2i.ZERO
var _friend_link: LinkButton
var _rival_link: LinkButton
var _since_refresh := 0.0

var _portrait: SettlerPortrait
var _name_label: Label
var _gender: GenderMarker
var _subtitle: Label
var _chips: HBoxContainer
var _tabs: TabBar
var _pages: Array[Control] = []
## Value labels of the Overview cards, by key: lives_in, works_at, doing_now, last_meal, tool.
var _values: Dictionary[String, Label] = {}
var _cards: Dictionary[String, PanelContainer] = {}
var _hunger_value: Label
var _hunger_bar: ProgressBar
var _happiness_value: Label
var _happiness_bar: ProgressBar
var _happiness_reasons: Label
var _profession_label: Label
var _workplace_label: Label
var _job_choice: OptionButton
## The building behind each drop-down item (null = no workplace).
var _job_targets: Array[PlacedBuilding] = []
var _horse_choice: OptionButton
## The stable behind each horse drop-down item (null = on foot).
var _horse_targets: Array[PlacedBuilding] = []
var _skills_box: VBoxContainer
## Work speed, carry and walking speed, above the skills.
var _numbers_line: Label
## Holds _skills_box, which is drawn smaller when it is taller than the room.
var _skills_area: Control
var _skills_scale := 1.0
var _home_picker: HomePicker
var _story_box: VBoxContainer
var _made_line: Label
var _family_page: FamilyPage
var _gear_page: GearPage
var _compare: OptionButton
## The settler behind each "Compare with..." item (the first item is the title).
var _compare_targets: Array[Worker] = []
var _rename_row: RenameRow
var _release := Button.new()


func _init() -> void:
	custom_minimum_size = Vector2(420, 0)
	visible = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	column.add_child(_make_header())
	_rename_row = RenameRow.new()
	_rename_row.name_submitted.connect(_on_renamed)
	column.add_child(_rename_row)
	_tabs = TabBar.new()
	_tabs.name = "Tabs"
	for title in ["Overview", "Jobs", "Skills", "Story", "Family", "Gear"]:
		_tabs.add_tab(title)
	_tabs.tab_changed.connect(_on_tab_changed)
	column.add_child(_tabs)
	_pages = [_make_overview(), _make_jobs(), _make_skills(), _make_story(), _make_family(), _make_gear()]
	for page in _pages:
		column.add_child(page)
	_release.name = "Release"
	_release.text = "Release from post"
	_release.focus_mode = Control.FOCUS_NONE
	_release.pressed.connect(func() -> void: release_pressed.emit(_worker))
	column.add_child(_release)
	_on_tab_changed(Tab.OVERVIEW)


## Gives the panel the game to read from. Call once before show_worker.
func setup(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system
	_home_picker.setup(state, system)
	_gear_page.setup(state, system)
	state.chronicle.entry_added.connect(func(_e: ChronicleEntry) -> void: _build_story())
	state.worker_assignment_changed.connect(func(_w: Worker, _b: PlacedBuilding) -> void: _refresh_jobs())
	state.building_placed.connect(func(_b: PlacedBuilding) -> void: _refresh_jobs())
	state.building_removed.connect(func(_b: PlacedBuilding) -> void: _refresh_jobs())
	state.construction_finished.connect(func(_b: PlacedBuilding, _s: ConstructionSite) -> void: _refresh_jobs())


## Gives the panel the friendships to show (without it the line stays hidden).
func set_social(social: SocialSystem) -> void:
	_social = social
	refresh()


## Gives the panel the ambitions and craft rivals to show.
func set_stories(stories: LifeStories) -> void:
	_stories = stories
	refresh()


func _refresh_stories() -> void:
	var lines: PackedStringArray = []
	if _stories != null:
		var dream := _stories.ambitions.describe(_worker)
		if not dream.is_empty():
			lines.append(dream)
		var rival := _stories.rivalry.rival_of(_worker)
		if rival != null:
			lines.append("Craft rival: %s" % rival.display_name)
		if _stories.speaker.speaker() == _worker:
			lines.append("Village speaker this year: %s" % _state.speaker.effects_text())
	_story_lines.text = "\n".join(lines)
	_story_lines.visible = not lines.is_empty()


## Shows this settler (null hides the panel).
func show_worker(worker: Worker) -> void:
	if _worker != null and _worker.state_changed.is_connected(refresh):
		_worker.state_changed.disconnect(refresh)
	_worker = worker
	_rename_row.close()
	visible = worker != null
	if worker == null:
		return
	worker.state_changed.connect(refresh)
	_home_picker.show_worker(worker)
	_gear_page.show_worker(worker)
	_fill_compare()
	_build_chips()
	_build_skills()
	_build_story()
	_refresh_jobs()
	refresh()
	_refit_skills()


func _fill_compare() -> void:
	_compare.clear()
	_compare.add_item("Compare with...")
	_compare_targets = [null]
	if _system != null:
		for other in _system.workers:
			if other != _worker:
				_compare.add_item(other.display_name)
				_compare_targets.append(other)


## Picks the settler to compare with, by its place in the drop-down.
func choose_compare(index: int) -> void:
	_compare.select(0)
	if index > 0 and index < _compare_targets.size():
		compare_requested.emit(_worker, _compare_targets[index])


## The settler shown, or null.
func shown_worker() -> Worker:
	return _worker


## Switches to a tab (Tab.OVERVIEW, Tab.JOBS, Tab.SKILLS or Tab.STORY).
func select_tab(tab: Tab) -> void:
	_tabs.current_tab = tab


func current_tab() -> Tab:
	return _tabs.current_tab as Tab


## Updates every text and bar from the game.
func refresh() -> void:
	if _worker == null:
		return
	_since_refresh = 0.0
	_release.visible = _worker.has_post()
	_portrait.female = _worker.is_female()
	_portrait.look_seed = _worker.look_name
	_name_label.text = _worker.display_name
	_gender.female = _worker.is_female()
	_subtitle.text = WorkerText.job_and_age_text(_worker)
	var wrong := WorkerText.health_text(_worker)
	if wrong != "":
		_subtitle.text += ", " + wrong.to_lower()
	if _system != null:
		_subtitle.text += "\nHealth %d / %d" % [_worker.health, _system.combat.def.max_health]
	_values["lives_in"].text = home_text(_worker)
	if not _home_picker.get_popup().visible:
		_home_picker.fill()
	_values["works_at"].text = _worker.workplace.display_name if _worker.workplace != null \
			else ("Nowhere (hauler)" if _worker.hero == &"" else "No village job (hero)")
	_refresh_card_link("lives_in")
	_refresh_card_link("works_at")
	_values["doing_now"].text = WorkerText.state_text(_worker)
	_values["last_meal"].text = WorkerText.last_meal_text(_worker)
	_values["tool"].text = WorkerText.tool_text(_worker)
	_values["clothes"].text = WorkerText.clothes_text(_worker)
	_gear_page.refresh()
	var max_hunger := _worker.hunger_def.max_hunger if _worker.hunger_def != null else 100.0
	_hunger_bar.max_value = max_hunger
	_hunger_bar.value = _worker.hunger
	_hunger_value.text = "%d / %d" % [int(_worker.hunger), int(max_hunger)]
	_refresh_happiness()
	_profession_label.text = "Profession: %s" % WorkerText.profession_name(_worker)
	_workplace_label.text = "Workplace: %s" % _values["works_at"].text
	_refresh_social()
	_refresh_stories()
	if (_worker.days_until_known > 0) != trait_texts().has(WorkerText.TRAITS_UNKNOWN):
		_build_chips()
	_made_line.text = "Made: %s" % ProducedGoods.text(_worker.made)
	_refresh_skill_rows()
	if _system != null:
		_family_page.show_family(_system.family, _worker.settler_id)


## "House 2, the Millers (2 of 2)": the home, the family living there and how full it is, or "Homeless".
func home_text(worker: Worker) -> String:
	if worker.home == null:
		return "Homeless"
	var living := 0
	if _system != null:
		for other in _system.workers:
			if other.home == worker.home:
				living += 1
	var place := worker.home.display_name
	var household := _system.family.house_family(worker.home) if _system != null else ""
	if not household.is_empty():
		place += ", " + household
	return "%s (%d of %d)" % [place, living, worker.home.type.beds()]


## The text of an Overview card: lives_in, works_at, doing_now, last_meal or tool. Used by tests.
func value_text(key: String) -> String:
	return _values[key].text


## The friends and rivals line. Used by tests.
func social_text() -> String:
	return _social_label.text


## The clickable name of the friend, or null. Used by tests.
func friend_link() -> LinkButton:
	return _friend_link


## The clickable name of the rival, or null. Used by tests.
func rival_link() -> LinkButton:
	return _rival_link


func _refresh_social() -> void:
	if _social == null:
		_social_label.visible = false
		_social_links.visible = false
		return
	_social_label.text = _social.describe(_worker)
	var friend := _social.best_friend(_worker)
	var rival := _social.worst_rival(_worker)
	var ids := Vector2i(friend.settler_id if friend != null else 0, rival.settler_id if rival != null else 0)
	if ids != _social_ids:
		_social_ids = ids
		for child in _social_links.get_children():
			_social_links.remove_child(child)
			child.queue_free()
		_friend_link = _add_social_link("Friend:", friend)
		_rival_link = _add_social_link("Feud with:", rival)
	_social_links.visible = ids != Vector2i.ZERO
	_social_label.visible = ids == Vector2i.ZERO


## "Friend: <name>", the name being a button. Null if there is nobody.
func _add_social_link(caption: String, other: Worker) -> LinkButton:
	if other == null:
		return null
	_social_links.add_child(_label(caption, ""))
	var link := LinkButton.new()
	link.text = other.display_name
	link.theme_type_variation = &"NameLink"
	link.tooltip_text = "Click to go there"
	link.pressed.connect(func() -> void: settler_clicked.emit(other))
	_social_links.add_child(link)
	return link


func name_text() -> String:
	return _name_label.text


func subtitle_text() -> String:
	return _subtitle.text


func hunger_text() -> String:
	return _hunger_value.text


## The trait chip texts, in order. Used by tests.
func trait_texts() -> Array[String]:
	var texts: Array[String] = []
	for chip in _chips.get_children():
		texts.append((chip as Label).text)
	return texts


## "Woodcutting|Level 2" for each skill row. Used by tests.
func skill_texts() -> Array[String]:
	var texts: Array[String] = []
	for row in _skills_box.get_children():
		if not row.has_meta("level"):
			continue
		# By name, not by position: a passion's flame sits between the two.
		var title := row.get_child(0).get_child(0) as Label
		texts.append("%s|%s" % [title.text, (row.get_meta("level") as Label).text])
	return texts


## The lines of the Story tab, oldest first. Used by tests.
func story_texts() -> Array[String]:
	var texts: Array[String] = []
	for label in _story_box.get_children():
		texts.append((label as Label).text)
	return texts


## The drop-down texts of the Jobs tab. Used by tests.
func job_choice_texts() -> Array[String]:
	var texts: Array[String] = []
	for i in _job_choice.item_count:
		texts.append(_job_choice.get_item_text(i))
	return texts


## Picks a drop-down item as if the player chose it. Used by tests.
func choose_job(index: int) -> void:
	_job_choice.select(index)
	_on_job_chosen(index)


func portrait() -> SettlerPortrait:
	return _portrait


func gender_marker() -> GenderMarker:
	return _gender


func _ready() -> void:
	get_viewport().size_changed.connect(_refit_skills)
	visibility_changed.connect(_refit_skills, CONNECT_DEFERRED)


func _process(delta: float) -> void:
	if not visible:
		return
	_since_refresh += delta
	if _since_refresh >= refresh_interval:
		refresh()


# ---------- building the panel ----------

func _make_family() -> Control:
	_family_page = FamilyPage.new()
	_family_page.relative_clicked.connect(_on_relative_clicked)
	return _family_page


## The Family tab's links. Used by tests.
func family_links() -> Array[LinkButton]:
	return _family_page.links()


## The Family tab's lines. Used by tests.
func family_texts() -> Array[String]:
	return _family_page.texts()


func rename_row() -> RenameRow:
	return _rename_row


## Opens the rename boxes with the current name. Used by the Rename button and tests.
func open_rename() -> void:
	if _worker != null:
		_rename_row.open(_worker.first_name, _worker.surname)


func _on_renamed(first_name: String, surname: String) -> void:
	if _worker == null:
		return
	_state.execute(RenameSettlerCommand.new(_system, _worker, first_name, surname))
	_refresh_jobs()
	_build_story()
	refresh()


func _make_header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_portrait = SettlerPortrait.new()
	row.add_child(_portrait)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 4)
	var name_row := HBoxContainer.new()
	_name_label = _label("", "TitleLabel")
	name_row.add_child(_name_label)
	_gender = GenderMarker.new()
	_gender.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_row.add_child(_gender)
	info.add_child(name_row)
	_subtitle = _label("", "MutedLabel")
	info.add_child(_subtitle)
	var rename := Button.new()
	rename.name = "Rename"
	rename.text = "Rename"
	rename.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rename.pressed.connect(open_rename)
	var buttons := HBoxContainer.new()
	buttons.add_child(rename)
	buttons.add_child(_step_button("Previous", "<", -1))
	buttons.add_child(_step_button("Next", ">", 1))
	info.add_child(buttons)
	_chips = HBoxContainer.new()
	_chips.add_theme_constant_override("separation", 6)
	info.add_child(_chips)
	row.add_child(info)
	var close := Button.new()
	close.name = "Close"
	close.text = "X"
	close.tooltip_text = "Close (Esc)"
	close.custom_minimum_size = Vector2(32, 32)
	close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close.pressed.connect(func() -> void: close_requested.emit())
	row.add_child(close)
	return row


func _step_button(node_name: String, text: String, step: int) -> Button:
	var item := Button.new()
	item.name = node_name
	item.text = text
	item.tooltip_text = "%s settler" % node_name
	item.custom_minimum_size = Vector2(32, 0)
	item.pressed.connect(func() -> void: step_requested.emit(step))
	return item


## The building behind the "lives_in" or "works_at" card, or null.
func _card_building(key: String) -> PlacedBuilding:
	if _worker == null:
		return null
	return _worker.home if key == "lives_in" else _worker.workplace


## Cards with a building behind them look and act like a link.
func _refresh_card_link(key: String) -> void:
	var linked := _card_building(key) != null
	var card := _cards[key]
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if linked else Control.CURSOR_ARROW
	card.tooltip_text = "Click to go there" if linked else ""
	_values[key].theme_type_variation = &"CardLinkLabel" if linked else &"CardNameLabel"


func _on_card_input(event: InputEvent, key: String) -> void:
	if event.is_action_pressed("select_building") and _card_building(key) != null:
		_cards[key].accept_event()
		building_clicked.emit(_card_building(key))


## A click on the "lives_in" or "works_at" card, like the mouse would. Used by tests.
func click_card(key: String) -> void:
	var click := InputEventAction.new()
	click.action = &"select_building"
	click.pressed = true
	_cards[key].gui_input.emit(click)


func _on_relative_clicked(settler_id: int) -> void:
	var relative := _system.worker_by_id(settler_id)
	if relative != null:
		settler_clicked.emit(relative)


func _make_gear() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_child(_make_card("tool", "Tool", "CardNameLabel"))
	grid.add_child(_make_card("clothes", "Clothes", "CardNameLabel"))
	page.add_child(grid)
	_gear_page = GearPage.new()
	page.add_child(_gear_page)
	return page


func _make_overview() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.add_child(_make_card("lives_in", "Lives in", "CardNameLabel"))
	grid.add_child(_make_card("works_at", "Works at", "CardNameLabel"))
	grid.add_child(_make_card("doing_now", "Doing now", "DetailNoteGoodLabel"))
	grid.add_child(_make_card("last_meal", "Last meal", "CardNameLabel"))
	page.add_child(grid)
	_home_picker = HomePicker.new()
	_home_picker.name = "HomeChoice"
	_home_picker.notice.connect(notice.emit)
	page.add_child(_home_picker)
	_compare = OptionButton.new()
	_compare.name = "CompareChoice"
	_compare.focus_mode = Control.FOCUS_NONE
	_compare.fit_to_longest_item = false
	_compare.get_popup().about_to_popup.connect(_fill_compare)
	_compare.item_selected.connect(choose_compare)
	page.add_child(_compare)
	var hunger_row := HBoxContainer.new()
	var caption := _label("Hunger", "MutedLabel")
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hunger_row.add_child(caption)
	_hunger_value = _label("", "")
	hunger_row.add_child(_hunger_value)
	page.add_child(hunger_row)
	_hunger_bar = _bar("HungerBar")
	page.add_child(_hunger_bar)
	_social_label = _label("", "")
	_social_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_social_label.visible = false
	page.add_child(_social_label)
	_social_links = HFlowContainer.new()
	_social_links.visible = false
	page.add_child(_social_links)
	_story_lines = _label("", "")
	_story_lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story_lines.visible = false
	page.add_child(_story_lines)
	_add_happiness(page)
	return page


func _add_happiness(page: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	var caption := _label("Happiness", "MutedLabel")
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(caption)
	_happiness_value = _label("", "")
	row.add_child(_happiness_value)
	page.add_child(row)
	_happiness_bar = _bar("HungerBar")
	_happiness_bar.max_value = 100.0
	page.add_child(_happiness_bar)
	_happiness_reasons = _label("", "MutedLabel")
	_happiness_reasons.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_happiness_reasons.custom_minimum_size = Vector2(380, 0)
	page.add_child(_happiness_reasons)


func _refresh_happiness() -> void:
	var on := _system != null and _system.happiness.def() != null
	_happiness_bar.visible = on
	_happiness_value.text = "%d / 100" % _worker.happiness if on else ""
	_happiness_bar.value = _worker.happiness
	var lines: PackedStringArray = []
	for reason in _worker.happiness_reasons:
		lines.append(reason.line())
	_happiness_reasons.text = ", ".join(lines) if on else NO_HAPPINESS_TEXT


func _make_card(key: String, caption: String, value_style: StringName) -> Control:
	var card := PanelContainer.new()
	card.theme_type_variation = &"InfoCard"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_child(_label(caption, "MutedLabel"))
	var value := _label("", value_style)
	value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	value.custom_minimum_size = Vector2(170, 0)
	if key == "lives_in":
		value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # the family name makes it long
		value.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING   # trimming hides a wrapped label
	box.add_child(value)
	card.add_child(box)
	_values[key] = value
	_cards[key] = card
	if key == "lives_in" or key == "works_at":
		card.gui_input.connect(_on_card_input.bind(key))
	return card


func _make_jobs() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	_profession_label = _label("", "CardNameLabel")
	page.add_child(_profession_label)
	_workplace_label = _label("", "CardNameLabel")
	page.add_child(_workplace_label)
	page.add_child(_label("Move to another workplace:", "MutedLabel"))
	_job_choice = OptionButton.new()
	_job_choice.name = "JobChoice"
	_job_choice.item_selected.connect(_on_job_chosen)
	page.add_child(_job_choice)
	page.add_child(_label("Horse:", "MutedLabel"))
	_horse_choice = OptionButton.new()
	_horse_choice.name = "HorseChoice"
	_horse_choice.item_selected.connect(_on_horse_chosen)
	page.add_child(_horse_choice)
	page.add_child(_label(KeyBindings.fill(PRIORITIES_TEXT), "MutedLabel"))
	return page


func _make_skills() -> Control:
	_skills_area = Control.new()
	_skills_area.mouse_filter = Control.MOUSE_FILTER_PASS
	_skills_area.resized.connect(_fit_skills, CONNECT_DEFERRED)
	_skills_box = VBoxContainer.new()
	_skills_box.add_theme_constant_override("separation", 6)
	_skills_box.minimum_size_changed.connect(_fit_skills, CONNECT_DEFERRED)
	_numbers_line = _label("", "CardNameLabel")
	_numbers_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_skills_box.add_child(_numbers_line)
	_skills_area.add_child(_skills_box)
	return _skills_area


## Starts again from full-size text (another settler, tab or window size).
func _refit_skills() -> void:
	_skills_scale = 1.0
	_fit_skills.call_deferred()


## Every skill shows without scrolling: the list is drawn just small enough to end inside the
## window. The scale only goes down until _refit_skills, so wrapping text can't flip it back and forth.
## Height kept free under the panel (the minimap).
var reserved_bottom := 0.0


func _fit_skills() -> void:
	if not is_inside_tree() or not is_visible_in_tree() or not _skills_area.visible:
		return
	var rest := get_combined_minimum_size().y - _skills_area.custom_minimum_size.y
	var room := get_viewport_rect().size.y - maxf(BOTTOM_MARGIN, reserved_bottom) - global_position.y - rest
	var needed := _skills_box.get_combined_minimum_size().y
	if needed <= 0.0 or _skills_area.size.x <= 0.0:
		return
	_skills_scale = minf(_skills_scale, maxf(room, MIN_SKILLS_HEIGHT) / needed)
	_skills_box.scale = Vector2(_skills_scale, _skills_scale)
	_skills_box.size = Vector2(_skills_area.size.x / _skills_scale, needed)
	_skills_area.custom_minimum_size.y = needed * _skills_scale
	_shrink()


## A Control keeps its old height: with both edges together it takes just what its contents need.
func _shrink() -> void:
	offset_bottom = offset_top


func _make_story() -> Control:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, STORY_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_story_box = VBoxContainer.new()
	_story_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_story_box.add_theme_constant_override("separation", 6)
	scroll.add_child(_story_box)
	var page := VBoxContainer.new()
	_made_line = _label("", "")
	_made_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(_made_line)
	page.add_child(scroll)
	var save := Button.new()
	save.name = "SaveStory"
	save.text = "Save as text file"
	save.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	save.pressed.connect(func() -> void:
		if _worker != null:
			story_requested.emit(_worker.settler_id))
	page.add_child(save)
	return page


func _build_story() -> void:
	if _worker == null or _state == null:
		return
	for label in _story_box.get_children():
		_story_box.remove_child(label)
		label.queue_free()
	for entry in _state.chronicle.entries_about(_worker.settler_id):
		_add_story_line("Day %d: %s" % [entry.day, entry.text], "")
	if _story_box.get_child_count() == 0:
		_add_story_line(NO_STORY_TEXT, "MutedLabel")


func _add_story_line(text: String, style: StringName) -> void:
	var line := _label(text, style)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story_box.add_child(line)


func _build_chips() -> void:
	for chip in _chips.get_children():
		_chips.remove_child(chip)
		chip.queue_free()
	if _worker.days_until_known > 0:
		var unknown := _label(WorkerText.TRAITS_UNKNOWN, "TraitChipLabel")
		unknown.tooltip_text = "Traits show after %d more days here" % _worker.days_until_known
		unknown.mouse_filter = Control.MOUSE_FILTER_PASS
		_chips.add_child(unknown)
		return
	for item in _worker.traits:
		var chip := _label(item.display_name, "TraitChipLabel")
		chip.tooltip_text = item.description
		chip.mouse_filter = Control.MOUSE_FILTER_PASS
		_chips.add_child(chip)


## One row per skill of the settler's unit: name, level, and a bar to the next level.
func _build_skills() -> void:
	for row in _skills_box.get_children():
		if row != _numbers_line:
			_skills_box.remove_child(row)
			row.queue_free()
	if _worker.type.skills == null:
		_skills_box.add_child(_label("No skills", "MutedLabel"))
		return
	for skill in _worker.type.skills.skills:
		var row := VBoxContainer.new()
		var line := HBoxContainer.new()
		line.add_child(_label(skill.display_name, "CardNameLabel"))
		var passion := _worker.skills.special_passion(skill)
		if passion != null and passion.icon != null:
			line.add_child(PassionIcon.new(passion))
		var note := _label("", "MutedLabel")
		note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(note)
		var level := _label("", "MutedLabel")
		line.add_child(level)
		row.add_child(line)
		var bar := _bar("SkillBar")
		bar.mouse_filter = Control.MOUSE_FILTER_PASS   # so the row's tooltip shows over the bar too
		row.add_child(bar)
		row.set_meta("skill", skill)
		row.set_meta("note", note)
		row.set_meta("level", level)
		_skills_box.add_child(row)


func _refresh_skill_rows() -> void:
	var current := _worker.current_skill()
	_numbers_line.text = "Work speed %d%%, carries %d, walking %d%%" % [roundi(_worker.stat(Stats.WORK_SPEED) * 100.0),
			_worker.carry_capacity(), roundi(_worker.stat(Stats.MOVE_SPEED) * 100.0)]
	for row in _skills_box.get_children():
		if not row.has_meta("skill"):
			continue
		var skill: SkillDef = row.get_meta("skill")
		(row.get_meta("note") as Label).text = "  (current job)" if skill == current else ""
		(row.get_meta("level") as Label).text = "Level %d" % _worker.skills.level(skill)
		(row.get_child(1) as ProgressBar).value = _worker.skills.level_progress(skill)
		# One sentence to a line: the tooltip doesn't wrap by itself.
		(row as Control).tooltip_text = SkillGainsText.describe(skill, _worker.skills.level(skill),
				_worker.skills.cap(skill)).replace(". ", "\n")


## Fills the drop-down: "No workplace", then every finished workplace with a free slot (and the
## current one, selected).
func _refresh_jobs() -> void:
	if _worker == null or _state == null:
		return
	_job_choice.clear()
	_job_targets.clear()
	_job_choice.add_item(NO_WORKPLACE_TEXT)
	_job_targets.append(null)
	var current := _state.workplace_of(_worker)
	for building in _state.buildings:
		if building.type.worker_slots <= 0 or building.is_under_construction():
			continue
		if building != current and not _state.can_assign_worker(_worker, building):
			continue
		var profession := building.type.required_profession
		var job_name := profession.display_name if profession != null else "Worker"
		_job_choice.add_item("%s (%s, %d free)" % [building.display_name, job_name, _state.free_slots(building)])
		_job_targets.append(building)
	_job_choice.select(maxi(_job_targets.find(current), 0))
	_refresh_horses()


## "On foot", then every stable with a free horse (and the settler's own, selected).
func _refresh_horses() -> void:
	_horse_choice.clear()
	_horse_targets.clear()
	_horse_choice.add_item(ON_FOOT_TEXT)
	_horse_targets.append(null)
	for building in _state.buildings:
		if building.herd == null or not building.herd.is_mount() or building.is_under_construction():
			continue
		if building != _worker.mount and (_worker.is_child() or not building.herd.has_free_mount()):
			continue
		var free := building.herd.count - building.herd.riders.size()
		_horse_choice.add_item("%s (%d free)" % [building.display_name, free])
		_horse_targets.append(building)
	_horse_choice.select(maxi(_horse_targets.find(_worker.mount), 0))


func _on_horse_chosen(index: int) -> void:
	if _worker == null or index < 0 or index >= _horse_targets.size():
		return
	var stable := _horse_targets[index]
	if stable == null:
		_state.execute(DismountCommand.new(_worker))
	else:
		_state.execute(RideHorseCommand.new(_worker, stable))
	_refresh_horses()


## The horse drop-down texts. Used by tests.
func horse_choice_texts() -> Array[String]:
	var texts: Array[String] = []
	for i in _horse_choice.item_count:
		texts.append(_horse_choice.get_item_text(i))
	return texts


## Picks a horse drop-down item as if the player chose it. Used by tests.
func choose_horse(index: int) -> void:
	_horse_choice.select(index)
	_on_horse_chosen(index)


func _on_job_chosen(index: int) -> void:
	if _worker == null or index < 0 or index >= _job_targets.size():
		return
	var target := _job_targets[index]
	if target == _state.workplace_of(_worker):
		return
	if target == null:
		_state.execute(UnassignWorkerCommand.new(_worker))
	else:
		_state.execute(AssignWorkerCommand.new(_worker, target))
	refresh()


func _on_tab_changed(tab: int) -> void:
	for i in _pages.size():
		_pages[i].visible = i == tab
	_shrink()
	_refit_skills()


func _label(text: String, style: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = style
	return label


func _bar(style: StringName) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 6)
	bar.max_value = 1.0
	bar.step = 0.0
	if style != &"":
		bar.theme_type_variation = style
	return bar
