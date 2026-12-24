class_name ChronicleDef
extends Resource
## The sentences of the village chronicle. Words in {braces} are filled in by the game.

@export var rank_text: String = "Thornvale is now a {rank}."
@export var founding_text: String = "{names} founded the village."
@export var newcomer_text: String = "{name} came to the village looking for a home."
@export var turned_away_text: String = "{name} was turned away at the gate."
@export var moved_on_text: String = "{name} waited at the gate and moved on."
@export var birth_text: String = "{name} was born to {mother} and {father}."
@export var of_age_text: String = "{name} came of age."
## Written for the first harvest of each crop in each year.
@export var harvest_text: String = "{name} brought in the first {crop} harvest of year {year}."
## Written the first time a settler takes up a job.
@export var first_job_text: String = "{name} took up work as a {job}."
@export var skill_text: String = "{name} reached level {level} in {skill}."
@export var grove_felled_text: String = "The sacred grove was felled."
@export var grove_matured_text: String = "The sacred grove has stood a year in peace. The sick mend faster."
@export var feast_text: String = "The village held a harvest feast."
@export var friends_text: String = "{first} and {second} became friends."
@export var rivals_text: String = "{first} and {second} are now in a feud."
@export var couple_text: String = "{first} and {second} became a couple."
@export var married_name_text: String = "{old} took the name {surname}."
@export var earned_name_text: String = "{old} is now called {name}."
@export var cold_text: String = "Homes went cold: there was not enough fuel."
## A new "homes went cold" line is written only after this many days since the last one.
@export var cold_repeat_days: int = 4
## Written once, the first time anyone spends an evening at a tavern.
@export var tavern_text: String = "{name} spent the village's first evening at the tavern."
@export var fire_text: String = "A fire broke out at {building}."
@export var fire_out_text: String = "The village put out the fire at {building}."
@export var burned_text: String = "{building} burned to the ground."
## Skill levels that are worth a line in the chronicle.
@export var story_skill_levels: Array[int] = [25, 50, 75, 100]

@export_group("Filters and size")
## Which Chronicle filter a kind of line belongs to: family, work, hardship or village.
## A new kind is one line here; a kind that is not listed counts as village.
@export var kind_filters: Dictionary[StringName, StringName] = {
	&"founding": &"family", &"birth": &"family", &"newcomer": &"family", &"stranger": &"family",
	&"of_age": &"family", &"name": &"family", &"bond": &"family",
	&"story": &"family",
	&"godparent": &"family", &"heirloom": &"family", &"wedding": &"family",
	&"first_job": &"work", &"skill": &"work", &"first_harvest": &"work",
	&"illness": &"hardship", &"death": &"hardship", &"cold": &"hardship", &"fire": &"hardship",
	&"fire_out": &"hardship", &"burned": &"hardship",
	&"feast": &"village", &"rank": &"village", &"grove": &"village", &"tavern": &"village",
	&"letter": &"village", &"speaker": &"village", &"quarrel": &"village",
	&"ambition": &"family", &"journey": &"family", &"rivalry": &"work", &"master": &"work",
}
## The most lines the chronicle keeps.
@export var max_entries: int = 5000
## Dropped first when the chronicle is full, oldest first.
@export var minor_kinds: Array[StringName] = [&"skill", &"first_harvest", &"cold", &"fire", &"fire_out", &"burned"]
## Never dropped (the game looks for some of these so as not to write them twice).
@export var kept_kinds: Array[StringName] = [&"founding", &"death", &"first_job", &"tavern"]


func filter_of(kind: StringName) -> StringName:
	return kind_filters.get(kind, &"village")
