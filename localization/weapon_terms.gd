extends RefCounted
## Stable anatomy IDs map to English translation keys in weapon_parts.csv.
## These are anatomical labels, not a requirement for separate render nodes.
## Historical synonyms and unresolved reference labels stay in the source note:
## docs/technical/georgian-weapon-terms.md

const PART_LABELS: Dictionary = {
	"blade": "Blade",
	"grip": "Handle",
	"guard": "Crossguard",
	"pommel": "Pommel",
	"fuller": "Fuller",
	"spine": "Spine",
	"edge": "Cutting edge",
	"point": "Point",
	"rivet": "Grip rivet",
}

const TYPE_LABELS: Dictionary = {
	"curved_sword": "Curved sword",
	"straight_sword": "Straight sword",
	"dagger": "Dagger",
}
