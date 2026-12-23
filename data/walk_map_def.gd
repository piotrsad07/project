class_name WalkMapDef
extends Resource
## Settings of the walking map: which walk lengths share a colour.

## The upper end of each colour band, in game hours, from short to long.
@export var band_hours: Array[float] = []
## One see-through colour per band, in the same order.
@export var band_colors: Array[Color] = []
## The colour for walks longer than the last band.
@export var beyond_color: Color = Color(0.45, 0.05, 0.05, 0.55)
## The colour swatch beside "No storehouse yet".
@export var no_store_color: Color = Color(0.5, 0.5, 0.5, 0.55)


## Which band a walk of this many game hours is in (band_hours.size() = beyond them all).
func band_of(hours: float) -> int:
	for i in band_hours.size():
		if hours < band_hours[i]:
			return i
	return band_hours.size()


func color_of(band: int) -> Color:
	return band_colors[band] if band < band_hours.size() else beyond_color
