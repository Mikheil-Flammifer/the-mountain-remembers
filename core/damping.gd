extends RefCounted
## Exponential interpolation for a response rate per second and a time step in seconds.


static func weight(response: float, delta: float) -> float:
	return 1.0 - exp(-response * delta)
