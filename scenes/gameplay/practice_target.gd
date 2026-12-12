extends StaticBody3D
## A courtyard test target that shows the health of its existing component.

const Health = preload("res://components/health_component.gd")

@onready var health: Health = $HealthComponent
@onready var readout: Label3D = $HealthReadout


func _ready() -> void:
	health.changed.connect(_refresh_readout)
	_refresh_readout()


func _refresh_readout() -> void:
	readout.text = "%d / %d" % [ceili(health.current_health), ceili(health.max_health)]
