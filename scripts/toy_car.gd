extends CharacterBody3D
class_name ToyCar

signal speed_changed(speed_kmh: float)
signal drift_charge_changed(charge: float, is_drifting: bool, is_boosting: bool)

@export var max_speed: float = 26.0
@export var reverse_speed: float = 11.0
@export var acceleration: float = 30.0
@export var braking: float = 42.0
@export var friction: float = 14.0
@export var turn_speed: float = 2.6
@export var drift_turn_multiplier: float = 1.45
@export var drift_charge_rate: float = 0.75
@export var min_drift_charge_for_boost: float = 0.45
@export var boost_speed_bonus: float = 12.0
@export var boost_duration: float = 1.15
@export var gravity: float = 28.0

@onready var car_visual: Node3D = $CarVisual
@onready var pilot_socket: Node3D = $CarVisual/PilotSocket

var _forward_speed: float = 0.0
var _is_drifting: bool = false
var _drift_dir: float = 0.0
var _drift_charge: float = 0.0
var _boost_timer: float = 0.0
var _pilot_lean: float = 0.0


func _physics_process(delta: float) -> void:
	var throttle: float = _get_throttle_input()
	var steer: float = _get_steer_input()
	var drift_held: bool = Input.is_action_pressed("ui_accept") or Input.is_key_pressed(KEY_SHIFT)

	if _boost_timer > 0.0:
		_boost_timer = maxf(0.0, _boost_timer - delta)

	var current_max_speed: float = max_speed + (boost_speed_bonus if _boost_timer > 0.0 else 0.0)

	if throttle > 0.0:
		_forward_speed = move_toward(_forward_speed, current_max_speed * throttle, acceleration * delta)
	elif throttle < 0.0:
		if _forward_speed > 1.0:
			_forward_speed = move_toward(_forward_speed, 0.0, braking * delta)
		else:
			_forward_speed = move_toward(_forward_speed, -reverse_speed * absf(throttle), acceleration * 0.8 * delta)
	else:
		_forward_speed = move_toward(_forward_speed, 0.0, friction * delta)

	if _boost_timer > 0.0 and _forward_speed < current_max_speed * 0.85:
		_forward_speed = move_toward(_forward_speed, current_max_speed, acceleration * 1.5 * delta)

	_update_drift(delta, steer, drift_held)

	var speed_factor: float = clampf(absf(_forward_speed) / 8.0, 0.0, 1.0)
	var reverse_sign: float = -1.0 if _forward_speed < -0.5 else 1.0
	var active_turn: float = steer

	if _is_drifting:
		active_turn = (_drift_dir * 0.75 + steer * 0.45) * drift_turn_multiplier

	rotate_y(active_turn * turn_speed * speed_factor * reverse_sign * delta)

	var forward_dir: Vector3 = -global_transform.basis.z
	var target_vel: Vector3 = forward_dir * _forward_speed
	if _is_drifting:
		var side_dir: Vector3 = global_transform.basis.x
		target_vel += side_dir * (_drift_dir * 4.5)

	velocity.x = target_vel.x
	velocity.z = target_vel.z

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.5

	move_and_slide()

	_update_visuals(delta, steer)
	speed_changed.emit(absf(_forward_speed) * 3.6)
	drift_charge_changed.emit(_drift_charge, _is_drifting, _boost_timer > 0.0)


func _update_drift(delta: float, steer: float, drift_held: bool) -> void:
	if not _is_drifting:
		if drift_held and is_on_floor() and _forward_speed > 8.0 and absf(steer) > 0.15:
			_is_drifting = true
			_drift_dir = signf(steer)
			_drift_charge = 0.0
	else:
		if not drift_held or _forward_speed < 5.0:
			if _drift_charge >= min_drift_charge_for_boost:
				_boost_timer = boost_duration * clampf(_drift_charge, 0.5, 1.0)
			_is_drifting = false
			_drift_dir = 0.0
			_drift_charge = 0.0
		else:
			_drift_charge = clampf(_drift_charge + drift_charge_rate * delta, 0.0, 1.0)


func _update_visuals(delta: float, steer: float) -> void:
	var target_car_roll: float = -steer * 0.08
	var target_car_yaw: float = _drift_dir * 0.22 if _is_drifting else 0.0
	car_visual.rotation.z = lerpf(car_visual.rotation.z, target_car_roll, 10.0 * delta)
	car_visual.rotation.y = lerpf(car_visual.rotation.y, target_car_yaw, 10.0 * delta)

	var target_pilot_lean: float = steer * 0.35 + (_drift_dir * 0.2 if _is_drifting else 0.0)
	_pilot_lean = lerpf(_pilot_lean, target_pilot_lean, 12.0 * delta)
	pilot_socket.rotation.z = _pilot_lean


func _get_throttle_input() -> float:
	var forward: float = 1.0 if (Input.is_action_pressed("ui_up") or Input.is_key_pressed(KEY_W)) else 0.0
	var backward: float = 1.0 if (Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S)) else 0.0
	return forward - backward


func _get_steer_input() -> float:
	var left: float = 1.0 if (Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A)) else 0.0
	var right: float = 1.0 if (Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D)) else 0.0
	return left - right
