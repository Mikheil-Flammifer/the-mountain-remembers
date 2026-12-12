extends "res://data/character_definition.gd"
## Shared character attributes and prototype behavior tuning for an enemy.

@export_group("Enemy Behavior")
## Ground movement speed in meters per second.
@export_range(0.0, 12.0, 0.1, "or_greater") var move_speed: float = 0.0
## Distance in meters at which an enemy can detect a target.
@export_range(0.0, 40.0, 0.1, "or_greater") var detection_range_m: float = 0.0
## Distance in meters at which an enemy can attempt an attack.
@export_range(0.0, 6.0, 0.1, "or_greater") var attack_range_m: float = 0.0
## Minimum delay in seconds between attacks.
@export_range(0.1, 10.0, 0.01, "or_greater") var attack_cooldown_s: float = 1.0
