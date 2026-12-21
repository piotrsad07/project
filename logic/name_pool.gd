class_name NamePool
extends RefCounted
## Hands out random names from a NameListDef, each name once. When every name is taken,
## names repeat with a number: "Aldric II", "Aldric III"...
## Without a list (or an empty one) it falls back to "Worker 1", "Worker 2"...

## The dice. Set rng.seed in tests to get the same names every run.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## How many times each name has been given out.
var _times_used: Dictionary[String, int] = {}
var _count: int = 0


func _init() -> void:
	rng.randomize()


## The next name. `fallback` is used with a number when the list is missing or empty.
func next(list: NameListDef, fallback: String = "Worker") -> String:
	_count += 1
	if list == null or list.names.is_empty():
		return "%s %d" % [fallback, _count]
	var unused: Array[String] = []
	for name_text in list.names:
		if not _times_used.has(name_text):
			unused.append(name_text)
	var pool: Array[String] = unused
	if pool.is_empty():
		pool.assign(Array(list.names))
	var picked: String = pool[rng.randi_range(0, pool.size() - 1)]
	var times: int = _times_used.get(picked, 0) + 1
	_times_used[picked] = times
	return picked if times == 1 else "%s %s" % [picked, roman(times)]


## Marks a name from a saved game as given out, so it isn't handed to someone else.
func reserve(full_name: String) -> void:
	var base := full_name
	var times := 1
	var space := full_name.rfind(" ")
	if space > 0:
		var number := from_roman(full_name.substr(space + 1))
		if number > 1:
			base = full_name.substr(0, space)
			times = number
	_times_used[base] = maxi(_times_used.get(base, 0), times)


## "XII" -> 12; 0 if the text isn't a Roman numeral as written by roman().
static func from_roman(text: String) -> int:
	for number in range(1, 100):
		if roman(number) == text:
			return number
	return 0


## 2 -> "II", 4 -> "IV", 12 -> "XII".
static func roman(number: int) -> String:
	var values: Array[int] = [1000, 900, 500, 400, 100, 90, 50, 40, 10, 9, 5, 4, 1]
	var symbols: Array[String] = ["M", "CM", "D", "CD", "C", "XC", "L", "XL", "X", "IX", "V", "IV", "I"]
	var result := ""
	for i in values.size():
		while number >= values[i]:
			number -= values[i]
			result += symbols[i]
	return result
