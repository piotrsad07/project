class_name AnsweredLetter
extends RefCounted
## A letter the player has answered, kept so it can be read again.

var letter_id: StringName = &""
var day: int = 1
## The answer as it was worded then, and what it led to.
var choice_label: String = ""
var story: String = ""
