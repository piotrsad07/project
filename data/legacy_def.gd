class_name LegacyDef
extends Resource
## The village's living history (data/legacy.tres): place names, renown, midsummer contests,
## the tapestry, the village writer and the yearly timelapse. Words in {braces} are filled in.

@export_group("Places that name themselves")
## Names given by an event; {name} is the settler's first name. Each happens once per village.
@export var harvest_place: String = "{name}'s Furlong"
@export var masterwork_place: String = "{name}'s Corner"
@export var death_place: String = "{name}'s Rest"
@export var fire_place: String = "The Ashes"
## No new name closer than this to an old one.
@export_range(0, 50) var place_spacing: int = 4
@export var place_text: String = "People have started calling a spot {place}."

@export_group("Known for")
@export var renowns: Array[RenownDef] = []
@export var renown_text: String = "Thornvale became known for {title}."
## A new renown replaces the old one only when this many times stronger.
@export_range(1.0, 5.0) var renown_switch: float = 1.25
## Happiness while the village is known for something.
@export_range(0, 30) var renown_points: int = 3

@export_group("Midsummer contests")
@export var contest_season: StringName = &"summer"
@export var contests: Array[ContestDef] = []
## Random levels added to each contestant, so the best doesn't always win.
@export_range(0, 100) var contest_luck: int = 10
@export_range(0, 30) var winner_points: int = 8
@export_range(0, 30) var contest_points: int = 4
## Game hours the good mood lasts.
@export_range(1.0, 500.0) var contest_hours: float = 72.0
@export var contest_text: String = "Midsummer: {name} won the {title}."

@export_group("Tapestry")
## Chronicle kinds woven into the tapestry (the first of each in a year) and their titles.
@export var tapestry_titles: Dictionary[StringName, String] = {
	&"founding": "The founding", &"rank": "We grew", &"birth": "A child", &"wedding": "A wedding",
	&"feast": "The feast", &"contest": "Midsummer", &"renown": "Our name", &"grove": "The grove",
	&"burned": "The fire", &"death": "A farewell",
}

@export_group("Village writer")
## The writer is the grown settler best at this skill.
@export var writer_skill: StringName = &"scholarship"
@export var writer_text: String = "{name} writes of {season}: {news}"
## Sentences by chronicle kind, with {count}. Only kinds with something to tell are written.
@export var writer_lines: Dictionary[StringName, String] = {
	&"birth": "Children born: {count}.", &"newcomer": "Newcomers: {count}.",
	&"death": "Friends we lost: {count}.", &"wedding": "Weddings: {count}.",
	&"burned": "Buildings lost to fire: {count}.",
}
@export var writer_quiet: String = "It was a quiet season."
@export var writer_count_text: String = "We are {count} souls."

@export_group("Yearly timelapse")
## Pictures kept (one a day); the oldest are dropped.
@export_range(1, 500) var frames_kept: int = 48
