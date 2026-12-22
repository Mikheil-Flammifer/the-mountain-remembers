extends RefCounted
## One boot's support plane in the upright visual rig's local coordinates.
## The sole extends further forward than behind the ankle.
const TOE := -.20
const HEEL := .088
const SOLE := .12
const MAX_STEP := .22
const Damping = preload("res://core/damping.gd")

# Keep the existing probe result for contact events. No extra physics query.
var support_hit := {}
var ankle := Vector2.ZERO # Longitudinal Z and height above the player's origin.
var lateral := 0.0 # Sideways displacement from the hip socket.
var _anchor := Vector3.ZERO
var _planted := false
var _offset := Vector2.ZERO
var orientation := Quaternion.IDENTITY
var _normal := Vector3.UP
var _world_normal := Vector3.UP
var _ground := 0.0
var _has_support := false
var _query := PhysicsRayQueryParameters3D.new()


func configure(body: CharacterBody3D) -> void:
	_query.collision_mask = body.collision_mask
	_query.exclude = [body.get_rid()]
	_query.collide_with_areas = false


func reset() -> void:
	release()
	_normal = Vector3.UP
	_ground = 0.0
	_has_support = false


func release() -> void:
	if not support_hit.is_empty():
		support_hit = {}
	_planted = false
	_offset = Vector2.ZERO
	lateral = 0.0


## Hold the supporting ankle in world XZ while the pelvis sways. Fade
## the correction through toe-off and limit it on reversals and braking.
func plant(frame: Transform3D, x: float, z: float, phase: float, contact: float, pace: float) -> float:
	if phase < contact and pace > .1:
		if not _planted:
			_anchor = frame * Vector3(x, 0, z)
			_planted = true
		var local := frame.affine_inverse() * _anchor
		_offset = Vector2(clampf(local.x - x, -.065, .065), clampf(local.z - z, -.105, .105))
	else:
		_planted = false
	var weight := (1.0 - smoothstep(contact * .70, contact + .14, phase)) * smoothstep(.1, .45, pace)
	lateral = _offset.x * weight
	return z + _offset.y * weight


func _probe(space: PhysicsDirectSpaceState3D, origin: Vector3, floor_y: float) -> Dictionary:
	_query.from = origin + Vector3.UP * .55
	_query.to = origin - Vector3.UP * .55
	var hit := space.intersect_ray(_query)
	if hit.is_empty() or hit.normal.y < floor_y or absf(hit.position.y - origin.y) > MAX_STEP:
		return {}
	return hit


func sample(space: PhysicsDirectSpaceState3D, frame: Transform3D, floor_normal: Vector3,
		floor_y: float, delta: float, x: float, z: float) -> void:
	# Project the probes onto the expected pitch of the boot. The height
	# check below rejects unrelated tops of obstacles and deep ledges.
	var origin := frame * Vector3(x, 0, z)
	var expected := -(floor_normal.x * x + floor_normal.z * z) / floor_normal.y
	var grade_z := floor_normal.z / floor_normal.y
	var forward_pitch := atan(grade_z)
	var toe_z := TOE * cos(forward_pitch) - SOLE * sin(forward_pitch)
	var heel_z := HEEL * cos(forward_pitch) - SOLE * sin(forward_pitch)
	var middle_z := (toe_z + heel_z) * .5
	var center := origin + Vector3.UP * expected
	var along := frame.basis.z - Vector3.UP * grade_z
	var toe := _probe(space, center + along * toe_z, floor_y)
	var heel := _probe(space, center + along * heel_z, floor_y)
	var middle := _probe(space, center + along * middle_z, floor_y)
	var normal := Vector3.UP
	var ground := 0.0
	var supported := not toe.is_empty() or not heel.is_empty() or not middle.is_empty()
	if supported:
		var hit := toe if not toe.is_empty() else (heel if not heel.is_empty() else middle)
		support_hit = hit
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
				support_hit = heel
				normal = other
		var smooth := Damping.weight(32.0, delta) if _has_support else 1.0
		# Filter in a common frame as the boots change heading independently.
		var previous := frame.basis.transposed() * _world_normal
		normal = previous.lerp(normal, smooth).normalized()
		ground = -INF
		if not toe.is_empty():
			ground = toe.position.y - origin.y + toe_z * normal.z / normal.y
		if not heel.is_empty():
			ground = maxf(ground, heel.position.y - origin.y + heel_z * normal.z / normal.y)
		if not middle.is_empty():
			ground = maxf(ground, middle.position.y - origin.y + middle_z * normal.z / normal.y)
		supported = absf(ground - expected) <= MAX_STEP
	if not supported:
		support_hit = {}
		normal = Vector3.UP
		ground = 0.0
	# Allow a rising surface to lift the boot immediately. Ease down over
	# abrupt drops without filtering the ordinary motion of a planted foot.
	if _ground - ground > .055:
		ground = maxf(ground, _ground - 3.5 * delta)
	_normal = normal
	_world_normal = frame.basis * normal
	_ground = ground
	_has_support = supported


func place(z: float, pitch: float, lift: float) -> void:
	# Rotate the gait's heel strike and toe roll in the surface frame.
	var slope := Quaternion(Vector3.RIGHT, atan2(_normal.z, _normal.y))
	var bank := Quaternion(Vector3.BACK, -asin(clampf(_normal.x, -1.0, 1.0)))
	var surface := slope * bank
	orientation = surface * Quaternion(Vector3.RIGHT, pitch)
	var clearance := SOLE * cos(pitch) + maxf(HEEL * sin(pitch), TOE * sin(pitch))
	ankle = Vector2(z, _ground + clearance / _normal.y + lift)
	if pitch < 0.0 and _normal.z > 0.0:
		# Roll the ankle around the supporting toe on climbs.
		var tip := Vector3(0.0, -SOLE, TOE)
		var shift := (surface * tip - orientation * tip) * smoothstep(0.0, .18, _normal.z)
		lateral += shift.x
		ankle.x += shift.z
		ankle.y -= (shift.x * _normal.x + shift.z * _normal.z) / _normal.y


func hip_limit(length: float) -> float:
	return ankle.y + sqrt(maxf(0.0, length * length - ankle.x * ankle.x - lateral * lateral))
