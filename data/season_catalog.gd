class_name SeasonCatalog
extends Resource
## The seasons of one year, in order (spring first). To add or change a season: edit the
## SeasonDef files in data/seasons/ and this list. No code change needed.

@export var seasons: Array[SeasonDef] = []


## Finds a season by its id, or null.
func find(season_id: StringName) -> SeasonDef:
	for season in seasons:
		if season != null and season.id == season_id:
			return season
	return null


## Where the season is in the list (0 = first), or -1. Compared by id.
func index_of(season: SeasonDef) -> int:
	if season == null:
		return -1
	for i in range(seasons.size()):
		if seasons[i] != null and seasons[i].id == season.id:
			return i
	return -1


## Days in one whole year (all season lengths added up).
func days_per_year() -> int:
	var total := 0
	for season in seasons:
		if season != null:
			total += season.length_days
	return total
