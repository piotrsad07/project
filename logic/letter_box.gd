class_name LetterBox
extends RefCounted
## Which letter is waiting for an answer, when the next one is due and which were already seen.
## GameState owns one (`GameState.letters`). With no catalog no letter ever arrives. No nodes.

## The dice. Set rng.seed in tests.
var rng := RandomNumberGenerator.new()
var catalog: LetterCatalog
## Returns the letter a neighbour's open request makes, or null (see NeighbourAid).
var request_letter := Callable()
## The id of the unanswered letter, or empty.
var waiting_id: StringName = &""
## The game day the next letter is due (0 = not set yet: the catalog's first day).
var next_day: int = 0
## Letters already delivered in this round. Emptied once every letter has been seen.
var seen: Array[StringName] = []
## Letters answered, oldest first, so they can be read again.
var answered: Array[AnsweredLetter] = []


func _init() -> void:
	rng.randomize()


## The unanswered letter, or null.
func waiting() -> LetterDef:
	if catalog == null or waiting_id == &"":
		return null
	if waiting_id == NeighbourAid.LETTER:
		return _request()
	return catalog.find(waiting_id)


## Delivers a letter if one is due at this time of day. Returns true if one just arrived.
func update(clock: GameClock) -> bool:
	if catalog == null or waiting() != null:
		return false
	if clock.hour() < catalog.earliest_hour or clock.hour() >= catalog.latest_hour:
		return false
	if _request() != null:
		waiting_id = NeighbourAid.LETTER
		return true
	if clock.day() < _due_day():
		return false
	var letter := _pick()
	if letter == null:
		return false
	waiting_id = letter.id
	seen.append(letter.id)
	return true


## Remembers an answer, keeping only the newest `letters_kept`.
func remember(letter_id: StringName, day: int, choice_label: String, story: String) -> void:
	var past := AnsweredLetter.new()
	past.letter_id = letter_id
	past.day = day
	past.choice_label = choice_label
	past.story = story
	answered.append(past)
	trim_answered()


func trim_answered() -> void:
	while catalog != null and answered.size() > maxi(catalog.letters_kept, 0):
		answered.remove_at(0)


## Puts the waiting letter away and sets the day of the next one.
func close_waiting(today: int) -> void:
	var asked := waiting_id == NeighbourAid.LETTER
	waiting_id = &""
	if asked:
		return   # a neighbour's request doesn't move the next ordinary letter
	var gap := rng.randi_range(catalog.min_days_between, maxi(catalog.min_days_between, catalog.max_days_between))
	next_day = today + gap


func _due_day() -> int:
	return next_day if next_day > 0 else catalog.first_day


func _request() -> LetterDef:
	return request_letter.call() if request_letter.is_valid() else null


## A random letter not seen yet. When all were seen, starts over (never the same one twice in a row).
func _pick() -> LetterDef:
	var fresh := catalog.letters.filter(func(letter: LetterDef) -> bool: return not seen.has(letter.id))
	if fresh.is_empty():
		var last: StringName = seen.back() if not seen.is_empty() else &""
		seen.clear()
		fresh = catalog.letters.filter(func(letter: LetterDef) -> bool: return letter.id != last or catalog.letters.size() == 1)
	if fresh.is_empty():
		return null
	return fresh[rng.randi_range(0, fresh.size() - 1)]
