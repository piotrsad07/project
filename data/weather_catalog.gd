class_name WeatherCatalog
extends Resource
## Every kind of weather. The first one is used on day 1.

@export var weathers: Array[WeatherDef] = []
## No severe weather up to and including this day.
@export_range(0, 30) var calm_days: int = 0
