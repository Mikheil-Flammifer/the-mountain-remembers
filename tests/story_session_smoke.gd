extends SceneTree
## Exercise branching without instantiating the player, UI, camera or save system.

const Session = preload("res://story/story_session.gd")
const WAYFARER = preload("res://data/dialogues/wayfarer.tres")

var _failures: Array[String] = []


func _initialize() -> void:
	var original := WAYFARER.get_nodes()
	var first := Session.new()
	var second := Session.new()
	var fresh := PackedStringArray()
	var note := PackedStringArray(["folded_note"])
	_check(first.start(WAYFARER, fresh) and second.start(WAYFARER, note), "Two independent readers")
	_check(first.available_choices().size() == 2 and second.available_choices().size() == 3,
		"Only the reader with the note can ask about it")
	_check(not first.advance(fresh) and not first.choose(-1, fresh) and not first.choose(2, fresh),
		"Invalid input leaves the current conversation alone")
	_check(first.discoveries.is_empty() and first.current_node_id == &"start", "Greeting earns no clue")
	var copy := second.available_choices()
	copy[1].next = ""
	_check(second.choose(1, note) and second.current_node_id == &"sketch", "Caller cannot edit links")
	_check(second.discoveries == PackedStringArray(["witness_lead"]), "Only this line earns the lead")
	_check(first.choose(1, fresh) and first.current_node_id.is_empty(), "Leave ends the first session")
	_check(not first.advance(fresh) and not first.choose(0, fresh), "Closed sessions reject input")
	_check(first.start(WAYFARER, second.discoveries) and first.current_node_id == &"return",
		"Discovery selects the repeat greeting on a later visit")
	_check(second.current_node_id == &"sketch" and WAYFARER.get_nodes() == original, "Shared graph is immutable")
	if _failures.is_empty():
		print("PASS: independent dialogue sessions, requirements, choices, repeat visit and immutable definitions.")
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
