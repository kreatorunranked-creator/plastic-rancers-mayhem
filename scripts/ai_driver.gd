extends Node
class_name AIDriver

@export var waypoints_path: NodePath
@export var speed_multiplier: float = 1.0
@export var waypoint_reach_distance: float = 5.5

var _car: ToyCar
var _waypoints: Array[Marker3D] = []
var _current_waypoint: int = 0
var _stuck_timer: float = 0.0
var _unstuck_timer: float = 0.0
var _unstuck_steer: float = 1.0


func _ready() -> void:
	_car = get_parent() as ToyCar
	if waypoints_path != NodePath(""):
		var wp_node: Node = get_node_or_null(waypoints_path)
		if wp_node != null:
			for child: Node in wp_node.get_children():
				if child is Marker3D:
					_waypoints.append(child)


func _physics_process(delta: float) -> void:
	if _car == null or _car.is_player or not _car.controls_enabled or _waypoints.is_empty():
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
	var throttle: float = speed_multiplier
	if absf(angle) > 0.75:
		throttle *= 0.72

	var drift_held: bool = absf(angle) > 0.45 and absf(angle) < 1.25
	_car.set_control_inputs(throttle, steer, drift_held)
	_try_use_weapon()


func _try_use_weapon() -> void:
	if not _car.weapon_controller.can_fire():
		return
	for node: Node in _car.get_parent().get_children():
		if node is ToyCar and node != _car:
			if _car.global_position.distance_to(node.global_position) < 12.0:
				_car.fire_weapon()
				return
