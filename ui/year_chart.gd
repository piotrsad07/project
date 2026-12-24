class_name YearChart
extends Control
## Three lines over the last year: food (meals), wood and people. Each is drawn against its own
## highest value, so all three can be read on one picture. Only draws.

const HEIGHT := 160.0
const LINE_WIDTH := 2.0
## Columns of SeasonLog.samples and their names and colours.
const SERIES: Array = [[1, "Food (meals)", UiPalette.CHART_FOOD], [2, "Wood", UiPalette.CHART_WOOD],
		[3, "People", UiPalette.CHART_PEOPLE]]

var _samples: Array[Array] = []


func _init() -> void:
	custom_minimum_size = Vector2(0.0, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_samples(samples: Array[Array]) -> void:
	_samples = samples
	queue_redraw()


## The highest value of a series (at least 1, so a flat zero line stays at the bottom).
func peak(column: int) -> int:
	var result := 1
	for row in _samples:
		result = maxi(result, row[column])
	return result


## "Food (meals): 12 now, highest 40".
func legend(column: int, series_name: String) -> String:
	var now: int = 0 if _samples.is_empty() else _samples.back()[column]
	return "%s: %d now, highest %d" % [series_name, now, peak(column)]


## The points of a series inside a picture of this size.
func points(column: int, area: Vector2) -> PackedVector2Array:
	var result := PackedVector2Array()
	var top := float(peak(column))
	for i in _samples.size():
		var x := area.x * i / maxf(_samples.size() - 1.0, 1.0)
		result.append(Vector2(x, area.y - area.y * _samples[i][column] / top))
	return result


func _draw() -> void:
	draw_line(Vector2(0.0, size.y), size, UiPalette.PARCHMENT_RULE, 1.0)
	draw_line(Vector2.ZERO, Vector2(size.x, 0.0), UiPalette.PARCHMENT_DASH, 1.0)
	if _samples.size() < 2:
		return
	for series in SERIES:
		draw_polyline(points(series[0], size), series[2], LINE_WIDTH, true)
