class_name Bond
extends RefCounted
## What two settlers are to each other. Settlers are named by their `settler_id`.

var first_id: int
var second_id: int
## Added to the score every day they spend near each other (rolled once).
var chemistry: float = 0.0
## Closeness: high = friends, low (negative) = rivals.
var score: float = 0.0


func _init(one_id: int, other_id: int) -> void:
	first_id = mini(one_id, other_id)
	second_id = maxi(one_id, other_id)


func other_id(settler_id: int) -> int:
	return second_id if settler_id == first_id else first_id


func involves(settler_id: int) -> bool:
	return settler_id == first_id or settler_id == second_id


func to_dictionary() -> Dictionary:
	return {"a": first_id, "b": second_id, "chemistry": chemistry, "score": score}


static func from_dictionary(data: Dictionary) -> Bond:
	var bond := Bond.new(int(data.get("a", 0)), int(data.get("b", 0)))
	bond.chemistry = float(data.get("chemistry", 0.0))
	bond.score = float(data.get("score", 0.0))
	return bond
