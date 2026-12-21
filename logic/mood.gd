class_name Mood
extends RefCounted
## Where wishes, the bard and beauty report to. Nothing happens yet: the happiness system will
## fill these in.


static func add(_worker: Worker, _amount: float, _reason: String) -> void:
	pass


static func add_to_all(workers: Array[Worker], amount: float, reason: String) -> void:
	for worker in workers:
		add(worker, amount, reason)
