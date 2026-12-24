class_name ReportButton
extends Button
## At the foot of the Village needs note: "Spring report is ready", for the first game day of the
## next season or until the report is opened.

var _state: GameState
## The last day of the season whose report was opened.
var _read_day: int = 0


func _init() -> void:
	name = "ReportButton"
	focus_mode = Control.FOCUS_NONE
	visible = false


## `needs` rechecks every so often; the button follows it.
func setup(state: GameState, needs: VillageNeeds) -> void:
	_state = state
	needs.rechecked.connect(refresh)
	refresh()


func refresh() -> void:
	# Only on a season's first day, so most rechecks cost nothing.
	var report: SeasonReport = null
	if _state.clock.day_in_season() == 1:
		report = SeasonReport.last_finished(_state)
	visible = report != null and _read_day != report.last_day
	if visible:
		text = "%s report is ready" % report.season_name


## The report scroll was opened: no need to say it is ready.
func mark_read() -> void:
	var report := SeasonReport.last_finished(_state)
	if report != null:
		_read_day = report.last_day
	refresh()
