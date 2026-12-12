extends Resource
## A conversation line, its outgoing links, and discoveries to award.

const DialogueChoice = preload("res://data/dialogue_choice.gd")

@export var speaker: String = ""
@export_multiline var text: String = ""
@export var next: String = ""
@export var discoveries: PackedStringArray = []
@export var choices: Array[DialogueChoice] = []
