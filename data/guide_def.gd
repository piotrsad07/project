class_name GuideDef
extends Resource
## The texts that help new players (data/guide.tres): first steps, what is new, credits and
## key tips.

## The First steps, in the order shown.
@export var steps: Array[FirstStepDef] = []
## The version the `news` below is about. It matches application/config/version.
@export var news_version: String = ""
## What changed since the version before.
@export var news: Array[GuideSectionDef] = []
@export var credits: Array[GuideSectionDef] = []
@export var tips: Array[HelpTipDef] = []
