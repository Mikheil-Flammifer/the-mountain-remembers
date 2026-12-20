extends RefCounted


static func unload(game: Node) -> void:
	# Fixed-FPS simulation outruns the real-time mixer. Give the audio thread
	# time to retire playing streams before Godot checks for leaked resources.
	var tree := game.get_tree()
	game.queue_free()
	await tree.process_frame
	var deadline := Time.get_ticks_msec() + 250
	while Time.get_ticks_msec() < deadline:
		OS.delay_msec(10)
		await tree.process_frame
