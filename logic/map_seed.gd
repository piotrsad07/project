class_name MapSeed
extends RefCounted
## Turns what the player typed into a map seed. The same text always gives the same seed.

## The largest seed: small enough to stay exact in a save file.
const MAX_SEED: int = 999999999


## A number from 0 to MAX_SEED is used as it is, any other text is turned into a number,
## and an empty box gives a random one.
static func from_text(text: String) -> int:
	var cleaned := text.strip_edges()
	if cleaned.is_empty():
		return random()
	if cleaned.is_valid_int():
		var number := cleaned.to_int()
		if number >= 0 and number <= MAX_SEED:
			return number
	return cleaned.hash() % (MAX_SEED + 1)


static func random() -> int:
	return randi_range(0, MAX_SEED)
