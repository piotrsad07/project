class_name LetterCatalog
extends Resource
## Every letter in the game and how often letters arrive.

@export var letters: Array[LetterDef] = []
## The first game day a letter can arrive.
@export var first_day: int = 3
## Days between answering one letter and the next one arriving (picked between these two).
@export var min_days_between: int = 4
@export var max_days_between: int = 6
## Letters only arrive from this hour of the day ...
@export_range(0, 23) var earliest_hour: int = 9
## ... up to (not including) this hour.
@export_range(1, 24) var latest_hour: int = 19
## The kind of pile used for reward goods that don't fit in the storehouses.
@export var overflow_pile: BuildingDef
## How many answered letters are kept to read again.
@export var letters_kept: int = 50


## Finds a letter by its id, or null.
func find(letter_id: StringName) -> LetterDef:
	for letter in letters:
		if letter != null and letter.id == letter_id:
			return letter
	return null
