class_name LetterDef
extends Resource
## One parchment letter. Each letter is its own file in data/letters/ and is listed in
## data/letter_catalog.tres.

@export var id: StringName = &""
## The heading on the parchment.
@export var title: String = ""
## Who wrote it or how it arrived.
@export var subtitle: String = ""
@export_multiline var body: String = ""
## Two or three answers. Keep at least one free (no cost, no newcomers).
@export var choices: Array[LetterChoiceDef] = []
