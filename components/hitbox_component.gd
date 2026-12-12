class_name HitboxComponent
extends Area3D
## Samples reported physics overlaps while an explicit damage window is active.

const Hurtbox = preload("res://components/hurtbox_component.gd")

var _source: Node
var _damage := 0.0
var _hit_recipients: Dictionary[int, bool] = {}
var _window_generation := 0
var _sampling := false


func _init() -> void:
	collision_layer = 0
	collision_mask = 8
	monitoring = true
	monitorable = false


func _exit_tree() -> void:
	end_window()


func begin_window(source: Node, damage: float) -> bool:
	if not is_instance_valid(source) or source.is_queued_for_deletion() or not is_finite(damage) or damage <= 0.0:
		return false
	_window_generation += 1
	_source = source
	_damage = damage
	_hit_recipients.clear()
	return true


## Returns accepted hits. An optional predicate can reject a hurtbox and recipient.
func sample_hits(allow_hit: Callable = Callable()) -> int:
	if _sampling or not _can_sample():
		return 0
	_sampling = true
	var generation := _window_generation
	var hits := 0
	for area in get_overlapping_areas():
		if generation != _window_generation or not _can_sample():
			break
		if not is_instance_valid(area) or not area is Hurtbox:
			continue
		if not area.is_inside_tree() or area.is_queued_for_deletion() or not area.monitorable:
			continue
		var hurtbox := area as Hurtbox
		var target := hurtbox.get_recipient()
		if target == null or target == _source:
			continue
		var target_id := target.get_instance_id()
		if _hit_recipients.has(target_id):
			continue
		if not allow_hit.is_null():
			if not allow_hit.is_valid():
				break
			var allowed: Variant = allow_hit.callv([hurtbox, target])
			if not (allowed is bool and allowed):
				continue
			if generation != _window_generation or not _can_sample():
				break
			if not is_instance_valid(target) or not is_instance_valid(hurtbox) or hurtbox.get_recipient() != target:
				continue
		if not hurtbox.receive_damage(_damage):
			continue
		hits += 1
		# A handler may end this window or start a new one while accepting damage.
		if generation == _window_generation:
			_hit_recipients[target_id] = true
	_sampling = false
	return hits


func end_window() -> void:
	_window_generation += 1
	_source = null
	_damage = 0.0
	_hit_recipients.clear()


func _can_sample() -> bool:
	return is_inside_tree() and monitoring and not is_queued_for_deletion() and is_instance_valid(_source) and not _source.is_queued_for_deletion()
