extends Node
class_name AIDriver

@export var waypoints_path: NodePath
@export var speed_multiplier: float = 1.0
@export var waypoint_reach_distance: float = 5.5
@export var pace_multiplier: float = 1.12
@export var rubber_band_gain: float = 0.08
@export var rubber_band_loss: float = 0.06
@export var dart_range: float = 16.0
@export var shockwave_range: float = 9.5
@export var mine_range: float = 12.0

var _car: ToyCar
var _player: ToyCar
var _waypoints: Array[Marker3D] = []
var _current_waypoint: int = 0
var _stuck_timer: float = 0.0
var _unstuck_timer: float = 0.0
var _unstuck_steer: float = 1.0
var _pace_applied: bool = false


func _ready() -> void:
	_car = get_parent() as ToyCar
	if waypoints_path != NodePath(""):
		var wp_node: Node = get_node_or_null(waypoints_path)
		if wp_node != null:
			for child: Node in wp_node.get_children():
				if child is Marker3D:
					_waypoints.append(child)


func _physics_process(delta: float) -> void:
	if _car == null:
		return
	if not _pace_applied:
		_apply_pace()

	if _car.is_player or not _car.controls_enabled or _waypoints.is_empty():
		return

	if _unstuck_timer > 0.0:
		_unstuck_timer = maxf(0.0, _unstuck_timer - delta)
		_car.set_control_inputs(-0.85, _unstuck_steer, false)
		return

	if _car.velocity.length() < 2.0:
		_stuck_timer += delta
		if _stuck_timer >= 0.8:
			_stuck_timer = 0.0
			_unstuck_timer = 0.7
			_unstuck_steer = 1.0 if randf() > 0.5 else -1.0
			return
	else:
		_stuck_timer = 0.0

	var target: Vector3 = _waypoints[_current_waypoint].global_position
	var to_target: Vector3 = target - _car.global_position
	to_target.y = 0.0

	if to_target.length() <= waypoint_reach_distance:
		_current_waypoint = (_current_waypoint + 1) % _waypoints.size()
		target = _waypoints[_current_waypoint].global_position
		to_target = target - _car.global_position
		to_target.y = 0.0

	var forward: Vector3 = -_car.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()

	var dir: Vector3 = to_target.normalized()
	var angle: float = forward.signed_angle_to(dir, Vector3.UP)

	var steer: float = clampf(angle * 1.6, -1.0, 1.0)
	var throttle: float = clampf(speed_multiplier + _get_rubber_band(), 0.72, 1.0)
	if absf(angle) > 0.75:
		throttle *= 0.72

	var drift_held: bool = absf(angle) > 0.45 and absf(angle) < 1.25
	_car.set_control_inputs(throttle, steer, drift_held)
	_try_use_weapon()


func _apply_pace() -> void:
	_pace_applied = true
	if _car == null:
		return
	_find_player()

	var target_max: float = _car.max_speed * pace_multiplier
	if _player != null and _player.max_speed > 0.0:
		target_max = maxf(target_max, _player.max_speed * clampf(speed_multiplier, 0.9, 1.02))

	_car.max_speed = target_max
	_car.acceleration = maxf(_car.acceleration * pace_multiplier * 1.15, target_max * 1.2)


func _find_player() -> void:
	_player = null
	for node: Node in _car.get_parent().get_children():
		if node is ToyCar:
			var candidate: ToyCar = node as ToyCar
			if candidate.is_player:
				_player = candidate
				return


func _get_rubber_band() -> float:
	if _player == null:
		_find_player()
	if _player == null or _player.controls_enabled == false:
		return 0.0
	var my_score: int = _car.current_lap * 10 + _car.next_checkpoint
	var player_score: int = _player.current_lap * 10 + _player.next_checkpoint
	if my_score < player_score:
		return rubber_band_gain
	if my_score > player_score:
		return -rubber_band_loss
	return 0.0


func _try_use_weapon() -> void:
	if not _car.weapon_controller.can_fire():
		return

	var target: ToyCar = null
	var best_dist: float = INF
	var forward: Vector3 = -_car.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()

	for node: Node in _car.get_parent().get_children():
		if node is ToyCar:
			var other_car: ToyCar = node as ToyCar
			if other_car == _car or other_car.is_showcase:
				continue
			var to: Vector3 = other_car.global_position - _car.global_position
			to.y = 0.0
			var dist: float = to.length()
			if dist > 0.5 and dist < best_dist:
				best_dist = dist
				target = other_car

	if target == null:
		return

	var to_target: Vector3 = target.global_position - _car.global_position
	to_target.y = 0.0
	var ahead: float = forward.dot(to_target.normalized())

	match _car.weapon_controller.get_weapon_type():
		CarData.WeaponType.FOAM_DART:
			if best_dist < dart_range and ahead > 0.35:
				_car.fire_weapon()
		CarData.WeaponType.SHOCKWAVE:
			if best_dist < shockwave_range:
				_car.fire_weapon()
		CarData.WeaponType.BRICK_MINE:
			if best_dist < mine_range and (ahead < -0.1 or best_dist < 6.0):
				_car.fire_weapon()
