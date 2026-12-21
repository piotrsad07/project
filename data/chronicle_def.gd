class_name ChronicleDef
extends Resource
## The sentences of the village chronicle. Words in {braces} are filled in by the game.

@export var founding_text: String = "{names} founded the village."
@export var newcomer_text: String = "{name} came to the village looking for a home."
@export var birth_text: String = "{name} was born to {mother} and {father}."
@export var of_age_text: String = "{name} came of age."
## Written for the first harvest of each crop in each year.
@export var harvest_text: String = "{name} brought in the first {crop} harvest of year {year}."
## Written the first time a settler takes up a job.
@export var first_job_text: String = "{name} took up work as a {job}."
@export var skill_text: String = "{name} reached level {level} in {skill}."
## Skill levels that are worth a line in the chronicle.
@export var story_skill_levels: Array[int] = [25, 50, 75, 100]
