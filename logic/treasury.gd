class_name Treasury
extends RefCounted
## The village's silver. It is a number, not a stored good: nobody carries it and it takes no
## room. Market day earns and spends it; later features (hiring) spend it the same way.

signal changed

var silver: int = 0


func can_pay(amount: int) -> bool:
	return amount >= 0 and amount <= silver


func add(amount: int) -> void:
	if amount <= 0:
		return
	silver += amount
	changed.emit()


## All or nothing. False (and nothing changes) if there isn't enough.
func pay(amount: int) -> bool:
	if not can_pay(amount):
		return false
	silver -= amount
	if amount > 0:
		changed.emit()
	return true


## For the save file.
func to_dictionary() -> Dictionary:
	return {"silver": silver}


func read(data: Variant) -> void:
	var saved: Dictionary = data if data is Dictionary else {}
	silver = maxi(int(saved.get("silver", 0)), 0)
	changed.emit()
