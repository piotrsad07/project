class_name LifeStory
extends RefCounted
## One settler's life as plain text: who they are, their family and every chronicle line about
## them. Works for the dead too, with less to tell. A new part is one more function in `text`.


## Empty if nobody with this id is known.
static func text(state: GameState, system: WorkerSystem, settler_id: int) -> String:
	var worker := system.worker_by_id(settler_id)
	var title := system.family.full_name(settler_id) if worker == null else worker.display_name
	if title.is_empty():
		return ""
	var lines := PackedStringArray([title, "A life in Thornvale, written down on day %d." % state.clock.day()])
	if worker != null:
		_about(worker, lines)
	elif system.family.is_away(settler_id):
		lines.append("")
		lines.append("Away, seeking their fortune.")
	_family(system.family, settler_id, lines)
	_story(state.chronicle, settler_id, lines)
	return "\n".join(lines) + "\n"


static func _about(worker: Worker, lines: PackedStringArray) -> void:
	lines.append("")
	lines.append("%s, %d years old." % ["Woman" if worker.is_female() else "Man", worker.age])
	var traits := PackedStringArray()
	for item in worker.traits:
		traits.append(item.display_name)
	if not traits.is_empty():
		lines.append("Traits: %s." % ", ".join(traits))
	var skills := PackedStringArray()
	if worker.type.skills != null:
		for skill in worker.type.skills.skills:
			var passion := worker.skills.special_passion(skill)
			var level := worker.skills.level(skill)
			if level > 0 or passion != null:
				var said := "%s %d" % [skill.display_name, level]
				skills.append(said if passion == null else "%s (%s)" % [said, passion.display_name.to_lower()])
	if not skills.is_empty():
		lines.append("Skills: %s." % ", ".join(skills))
	if worker.home != null:
		lines.append("Lives in: %s." % worker.home.display_name)
	if worker.workplace != null:
		lines.append("Works at: %s." % worker.workplace.display_name)


static func _family(family: FamilySystem, settler_id: int, lines: PackedStringArray) -> void:
	var found := family.record(settler_id)
	var rows := PackedStringArray()
	for key: String in ["mother", "father", "partner"]:
		var name := family.full_name(int(found.get(key, 0)))
		if not name.is_empty():
			rows.append("%s: %s" % [key.capitalize(), name])
	for group: Array in [["Children", family.children(settler_id)], ["Brothers and sisters", family.siblings(settler_id)]]:
		var names := PackedStringArray()
		for id: int in group[1]:
			names.append(family.full_name(id))
		if not names.is_empty():
			rows.append("%s: %s" % [group[0], ", ".join(names)])
	if not rows.is_empty():
		lines.append("")
		lines.append_array(rows)


static func _story(chronicle: Chronicle, settler_id: int, lines: PackedStringArray) -> void:
	lines.append("")
	lines.append("Story")
	var entries := chronicle.entries_about(settler_id)
	for entry in entries:
		lines.append("Day %d: %s" % [entry.day, entry.text])
	if entries.is_empty():
		lines.append("Nothing has been written about them yet.")
