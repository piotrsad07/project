class_name DebugStatsOverlay
extends PanelContainer
## Debug builds only. Backslash (debug_stats) shows the selected settler's numbers and where each bonus
## comes from; while open, [ and ] move their job skill down or up LEVEL_STEP levels.

const LEVEL_STEP := 25
const STATS: Array[StringName] = [Stats.WORK_SPEED, Stats.YIELD, Stats.CARRY_CAPACITY,
		Stats.MOVE_SPEED, Stats.RIDE_SPEED, Stats.HUNGER_DRAIN, Stats.XP_RATE]

var _state: GameState
var _panel: SettlerPanel
var _text := Label.new()


func _init() -> void:
	visible = false
	position = Vector2(18, 120)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_text)


## The settler shown is the one open in `panel`.
func setup(state: GameState, panel: SettlerPanel) -> void:
	_state = state
	_panel = panel


func _unhandled_input(event: InputEvent) -> void:
	if DebugKeys.pressed(event, &"debug_stats"):
		visible = not visible
		refresh()
	elif visible and DebugKeys.pressed(event, &"debug_skill_down"):
		change_level(-LEVEL_STEP)
	elif visible and DebugKeys.pressed(event, &"debug_skill_up"):
		change_level(LEVEL_STEP)


func _process(_delta: float) -> void:
	if visible:
		refresh()


## Moves the job skill of the selected settler by `by` levels.
func change_level(by: int) -> void:
	var worker := _selected()
	if worker == null or worker.current_skill() == null:
		return
	var skill := worker.current_skill()
	_state.execute(SetSkillLevelCommand.new(worker, skill, worker.skills.level(skill) + by))
	refresh()


func refresh() -> void:
	var worker := _selected()
	_text.text = "Select a settler" if worker == null else describe(worker)
	reset_size()


func shown_text() -> String:
	return _text.text


static func describe(worker: Worker) -> String:
	var lines: PackedStringArray = ["%s, tile %s, %s, hunger %d" % [worker.display_name, worker.tile,
			WorkerText.state_text(worker), int(worker.hunger)]]
	var current := worker.current_skill()
	for stat_id in STATS:
		var sources: PackedStringArray = []
		if worker.type.skills != null:
			for skill: SkillDef in worker.type.skills.affecting(stat_id):
				var bonus := skill.bonus_for(stat_id, worker.skills.level(skill))
				if bonus != 0.0 and (skill.category != SkillDef.Category.JOB or skill == current):
					sources.append("%s %+.2f" % [skill.display_name, bonus])
		for item in worker.traits:
			for change in item.changes:
				if change.stat == stat_id and (change.skill == &"" or (current != null and change.skill == current.id)):
					sources.append("%s %+.2f" % [item.display_name, change.amount])
		lines.append("%s %.2f  %s" % [stat_id, worker.stat(stat_id), ", ".join(sources)])
	if worker.type.skills != null:
		for skill in worker.type.skills.skills:
			if worker.skills.xp_of(skill) > 0.0 or skill == current:
				lines.append("%s%s: level %d/%d, xp %.0f" % ["> " if skill == current else "",
						skill.display_name, worker.skills.level(skill), worker.skills.cap(skill), worker.skills.xp_of(skill)])
	return "\n".join(lines)


func _selected() -> Worker:
	return _panel.shown_worker() if _panel != null and _panel.visible else null
