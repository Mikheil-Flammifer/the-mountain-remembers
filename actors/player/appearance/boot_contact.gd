extends RefCounted
## One boot's support plane in the upright visual rig's local coordinates.
## The sole extends further forward than behind the ankle.
const TOE := -.20
const HEEL := .088
const SOLE := .12
const MAX_STEP := .22
const Damping = preload("res://core/damping.gd")

var ankle := Vector2.ZERO # Longitudinal Z and height above the player's origin.
var orientation := Quaternion.IDENTITY
var _normal := Vector3.UP
var _ground := 0.0
var _has_support := false
var _query := PhysicsRayQueryParameters3D.new()


func configure(body: CharacterBody3D) -> void:
	_query.collision_mask = body.collision_mask
	_query.exclude = [body.get_rid()]
	_query.collide_with_areas = false


func reset() -> void:
	_normal = Vector3.UP
	_ground = 0.0
	_has_support = false


func _probe(space: PhysicsDirectSpaceState3D, origin: Vector3, floor_y: float) -> Dictionary:
	_query.from = origin + Vector3.UP * .55
	_query.to = origin - Vector3.UP * .55
	var hit := space.intersect_ray(_query)
	if hit.is_empty() or hit.normal.y < floor_y:
		return {}
	return hit


func sample(space: PhysicsDirectSpaceState3D, frame: Transform3D, floor_normal: Vector3,
		floor_y: float, delta: float, x: float, z: float) -> void:
	# Project the probes onto the expected pitch of the boot. The height
	# check below rejects unrelated tops of obstacles and deep ledges.
	var origin := frame * Vector3(x, 0, z)
	var forward_pitch := atan2(floor_normal.z, floor_normal.y)
	var toe_z := TOE * cos(forward_pitch) - SOLE * sin(forward_pitch)
	var heel_z := HEEL * cos(forward_pitch) - SOLE * sin(forward_pitch)
	var toe := _probe(space, origin + frame.basis.z * toe_z, floor_y)
	var heel := _probe(space, origin + frame.basis.z * heel_z, floor_y)
	var normal := Vector3.UP
	var ground := 0.0
	var supported := not toe.is_empty() or not heel.is_empty()
	if supported:
		var hit := heel if toe.is_empty() else toe
		normal = frame.basis.transposed() * Vector3(hit.normal)
		if not toe.is_empty() and not heel.is_empty():
			var other := frame.basis.transposed() * Vector3(heel.normal)
			var mean := (normal + other).normalized()
			var rise: float = toe.position.y - heel.position.y
			var grade := rise / (heel_z - toe_z)
			# Follow a continuous ridge across triangle seams. On a step
			# keep the sole on the upper tread instead of tipping into space.
			if absf(grade - mean.z / mean.y) < .24:
				normal = Vector3(mean.x, mean.y, grade * mean.y).normalized()
			elif rise < 0.0:
				normal = other
		var smooth := Damping.weight(32.0, delta) if _has_support else 1.0
		normal = _normal.lerp(normal, smooth).normalized()
		ground = -INF
		if not toe.is_empty():
			ground = toe.position.y - origin.y + toe_z * normal.z / normal.y
		if not heel.is_empty():
			ground = maxf(ground, heel.position.y - origin.y + heel_z * normal.z / normal.y)
		var expected := -(floor_normal.x * x + floor_normal.z * z) / floor_normal.y
		supported = absf(ground - expected) <= MAX_STEP
	if not supported:
		normal = Vector3.UP
		ground = 0.0
	# Allow a rising surface to lift the boot immediately. Ease down over
	# abrupt drops without filtering the ordinary motion of a planted foot.
	if _ground - ground > .055:
		ground = maxf(ground, _ground - 3.5 * delta)
	_normal = normal
	_ground = ground
	_has_support = supported


func place(z: float, pitch: float, lift: float) -> void:
	# Rotate the gait's heel strike and toe roll in the surface frame.
	var slope := Quaternion(Vector3.RIGHT, atan2(_normal.z, _normal.y))
	var bank := Quaternion(Vector3.BACK, -asin(clampf(_normal.x, -1.0, 1.0)))
	orientation = slope * bank * Quaternion(Vector3.RIGHT, pitch)
	var clearance := SOLE * cos(pitch) + maxf(HEEL * sin(pitch), TOE * sin(pitch))
	ankle = Vector2(z, _ground + clearance / _normal.y + lift)


func hip_limit(length: float) -> float:
	return ankle.y + sqrt(maxf(0.0, length * length - ankle.x * ankle.x))
