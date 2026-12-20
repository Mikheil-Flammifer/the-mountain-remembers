extends RefCounted
## A pair of grounded steps about a fixed character origin. Angles are
## relative to the turning hips so the supporting boot stays in world space.
const MAX_ARC := PI / 3.0
const DURATION := .42

var active := false
var chest := 0.0
var head := 0.0
var shift := 0.0
var _previous_view := 0.0
var _watching := false
var _origin := 0.0
var _arc := 0.0
var _phase := 0.0
var _hips := 0.0
var _weight := 1.0


func reset() -> void:
	active = false
	_watching = false
	chest = 0.0
	head = 0.0
	shift = 0.0
	_weight = 1.0


## Let an interrupted step land while the controller starts moving.
func settle(delta: float) -> void:
	_watching = false
	if not active:
		return
	var next := maxf(0.0, _weight - delta / .08)
	if next <= 0.0:
		reset()
		return
	var fade := next / _weight
	head *= fade
	chest *= fade
	shift *= fade
	_weight = next


func advance(yaw: float, view: float, threshold: float, delta: float) -> float:
	if _weight < 1.0:
		settle(delta)
		return yaw
	var moved := _watching and absf(angle_difference(_previous_view, view)) > .00001
	_previous_view = view
	_watching = true
	if not active or _phase >= 1.0:
		var error := angle_difference(yaw, view)
		# Only begin on fresh camera input. Finish larger turns in short
		# arcs, updating the destination between pairs of steps.
		if active:
			active = absf(error) > deg_to_rad(8.0)
		else:
			active = moved and absf(error) >= threshold
		if not active:
			shift = 0.0
			return yaw
		_origin = yaw
		_arc = error / ceilf(absf(error) / MAX_ARC)
		_phase = 0.0
	_phase = minf(1.0, _phase + delta / DURATION)
	_hips = smoothstep(.14, .92, _phase)
	var shoulders := smoothstep(.055, .80, _phase)
	chest = _arc * (shoulders - _hips)
	head = _arc * (smoothstep(0.0, .65, _phase) - shoulders)
	shift = signf(_arc) * .044 * sin(TAU * _phase)
	return wrapf(_origin + _hips * _arc, -PI, PI)


## X is boot yaw relative to hips, Y is clearance above its ground sample.
func foot(left: bool) -> Vector2:
	var leads := left == (_arc > 0.0)
	var progress := smoothstep(.07, .48, _phase) if leads else smoothstep(.52, .93, _phase)
	return Vector2((progress - _hips) * _arc, .058 * sin(PI * progress)) * _weight
