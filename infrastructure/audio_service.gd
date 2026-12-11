extends RefCounted
## Applies the global mixer levels to Godot's audio buses.

const MASTER_BUS := &"Master"


## Levels are linear values from 0 to 1. Zero mutes the channel.
static func apply_mix(master: float, music: float, effects: float, ambience: float) -> void:
	_set_level(MASTER_BUS, master)
	_set_level(&"Music", music)
	_set_level(&"SFX", effects)
	_set_level(&"Ambience", ambience)


static func _set_level(bus_name: StringName, level: float) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		AudioServer.add_bus()
		bus_index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus_index, bus_name)
		AudioServer.set_bus_send(bus_index, MASTER_BUS)
	AudioServer.set_bus_mute(bus_index, level <= 0.0)
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(maxf(0.0001, level)))
