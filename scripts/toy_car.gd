extends CharacterBody3D
class_name ToyCar

signal speed_changed(speed_kmh: float)
signal drift_charge_changed(charge: float, is_drifting: bool, is_boosting: bool)

@export var car_data: CarData
@export var pilot_data: PilotData
@export var is_player: bool = true
@export var is_showcase: bool = false
@export var controls_enabled: bool = true
@export var body_color: Color = Color(0.92, 0.22, 0.18, 1.0)
@export var max_speed: float = 26.0
@export var reverse_speed: float = 11.0
@export var acceleration: float = 30.0
@export var braking: float = 42.0
@export var friction: float = 14.0
@export var turn_speed: float = 2.6
@export var mass_factor: float = 1.0
@export var drift_turn_multiplier: float = 1.45
@export var drift_charge_rate: float = 0.75
@export var min_drift_charge_for_boost: float = 0.45
@export var boost_speed_bonus: float = 12.0
@export var boost_duration: float = 1.15
@export var gravity: float = 28.0

@onready var car_visual: Node3D = $CarVisual
@onready var pilot_socket: Node3D = $CarVisual/PilotSocket
@onready var pilot_head: MeshInstance3D = $CarVisual/PilotSocket/Head
@onready var pilot_torso: MeshInstance3D = $CarVisual/PilotSocket/Torso
@onready var weapon_socket: Node3D = $CarVisual/WeaponSocket
@onready var weapon_controller: WeaponController = $WeaponController
@onready var chassis_mesh: MeshInstance3D = $CarVisual/Chassis
@onready var camera: Camera3D = $SpringArm3D/Camera3D

var _forward_speed: float = 0.0
var _is_drifting: bool = false
var _drift_dir: float = 0.0
var _drift_charge: float = 0.0
var _boost_timer: float = 0.0
var _slow_timer: float = 0.0
var _wet_timer: float = 0.0
var _spin_timer: float = 0.0
var _bump_sfx_timer: float = 0.0
var external_impulse: Vector3 = Vector3.ZERO
var _impulse_decay_rate: float = 1.0 / 0.6
var _flash_timer: float = 0.0
var _shake_timer: float = 0.0
var _pilot_lean: float = 0.0
var _hit_resistance: float = 1.0
var _weapon_cooldown_mult: float = 1.0

var _input_throttle: float = 0.0
var _input_steer: float = 0.0
var _input_drift: bool = false

var current_lap: int = 1
var next_checkpoint: int = 1


func _ready() -> void:
	if is_showcase:
		is_player = false
		controls_enabled = false
		camera.current = false
		set_physics_process(false)
	else:
		camera.current = is_player
	apply_loadout(car_data, pilot_data)


func apply_loadout(new_car: CarData, new_pilot: PilotData, car_lvl: int = 1, pilot_lvl: int = 1) -> void:
	car_data = new_car
	pilot_data = new_pilot
	_hit_resistance = 1.0
	_weapon_cooldown_mult = 1.0
	drift_charge_rate = 0.75
	_apply_car_data(car_lvl)
	_apply_pilot_data(pilot_lvl)
	_apply_body_color()
	weapon_controller.setup(self, weapon_socket, car_data, _weapon_cooldown_mult)


func set_control_inputs(throttle: float, steer: float, drift_held: bool) -> void:
	_input_throttle = clampf(throttle, -1.0, 1.0)
	_input_steer = clampf(steer, -1.0, 1.0)
	_input_drift = drift_held


func fire_weapon() -> bool:
	return weapon_controller.fire()


func apply_hit_impulse(impulse: Vector3, slow_duration: float = 0.0, twist_rad: float = 0.0) -> void:
	external_impulse += (impulse * _hit_resistance) / maxf(mass_factor, 0.2)
	if slow_duration > 0.0:
		_slow_timer = maxf(_slow_timer, slow_duration * _hit_resistance)
	if twist_rad != 0.0:
		car_visual.rotate_y(twist_rad * _hit_resistance)
	_trigger_hit_feedback()


func apply_spin_out(duration: float = 1.2, upward_pop: float = 8.0) -> void:
	_spin_timer = maxf(_spin_timer, duration * _hit_resistance)
	_forward_speed *= 0.4
	external_impulse.y = maxf(external_impulse.y, (upward_pop * _hit_resistance) / maxf(mass_factor, 0.2))
	_trigger_hit_feedback()


func apply_wet_surface(duration: float = 0.6) -> void:
	_wet_timer = maxf(_wet_timer, duration)


func _trigger_hit_feedback() -> void:
	_flash_timer = 0.2
	if is_player:
		_shake_timer = 0.22


func add_camera_shake(duration: float = 0.15) -> void:
	if is_player:
		_shake_timer = maxf(_shake_timer, duration)


func _physics_process(delta: float) -> void:
	if is_player:
		if controls_enabled:
			set_control_inputs(
				_get_player_throttle_input(),
				_get_player_steer_input(),
				Input.is_key_pressed(KEY_SHIFT)
			)
			if Input.is_action_just_pressed("ui_accept") or Input.is_key_pressed(KEY_SPACE):
				fire_weapon()
		else:
			set_control_inputs(0.0, 0.0, false)
	elif not controls_enabled:
		set_control_inputs(0.0, 0.0, false)

	if _boost_timer > 0.0:
		_boost_timer = maxf(0.0, _boost_timer - delta)
	if _slow_timer > 0.0:
		_slow_timer = maxf(0.0, _slow_timer - delta)
	if _wet_timer > 0.0:
		_wet_timer = maxf(0.0, _wet_timer - delta)
	if _spin_timer > 0.0:
		_spin_timer = maxf(0.0, _spin_timer - delta)
		car_visual.rotate_y(12.0 * delta)
	else:
		car_visual.rotation.y = lerpf(car_visual.rotation.y, _drift_dir * 0.22 if _is_drifting else 0.0, 10.0 * delta)
	if _bump_sfx_timer > 0.0:
		_bump_sfx_timer = maxf(0.0, _bump_sfx_timer - delta)

	var throttle: float = 0.0 if _spin_timer > 0.0 else _input_throttle
	var steer: float = 0.0 if _spin_timer > 0.0 else _input_steer
	var drift_held: bool = false if _spin_timer > 0.0 else _input_drift

	var current_max_speed: float = max_speed + (boost_speed_bonus if _boost_timer > 0.0 else 0.0)
	if _slow_timer > 0.0:
		current_max_speed *= 0.5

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
	if _wet_timer > 0.0:
		active_turn *= 0.45

	if _is_drifting:
		active_turn = (_drift_dir * 0.75 + steer * 0.45) * drift_turn_multiplier

	rotate_y(active_turn * turn_speed * speed_factor * reverse_sign * delta)

	var forward_dir: Vector3 = -global_transform.basis.z
	var target_vel: Vector3 = forward_dir * _forward_speed
	if _is_drifting:
		var side_dir: Vector3 = global_transform.basis.x
		target_vel += side_dir * (_drift_dir * 4.5)
	elif _wet_timer > 0.0:
		var side_dir: Vector3 = global_transform.basis.x
		target_vel += side_dir * (-steer * 10.5)

	velocity.x = target_vel.x + external_impulse.x
	velocity.z = target_vel.z + external_impulse.z

	if external_impulse.y > 0.5:
		velocity.y = external_impulse.y
		external_impulse.y = 0.0
	elif not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.5

	external_impulse.x = move_toward(external_impulse.x, 0.0, external_impulse.length() * _impulse_decay_rate * delta + 18.0 * delta)
	external_impulse.z = move_toward(external_impulse.z, 0.0, external_impulse.length() * _impulse_decay_rate * delta + 18.0 * delta)

	move_and_slide()
	_handle_car_collisions()

	_update_visuals(delta, steer)
	_update_hit_feedback(delta)
	if is_player:
		speed_changed.emit(absf(_forward_speed) * 3.6)
		drift_charge_changed.emit(_drift_charge, _is_drifting, _boost_timer > 0.0)


func _handle_car_collisions() -> void:
	for i: int in get_slide_collision_count():
		var col: KinematicCollision3D = get_slide_collision(i)
		var other: Object = col.get_collider()
		if other is ToyCar:
			var push_dir: Vector3 = (other.global_position - global_position)
			push_dir.y = 0.0
			if push_dir.length_squared() > 0.001:
				push_dir = push_dir.normalized()
				var rel_speed: float = maxf(absf(_forward_speed), 6.0)
				var force: float = rel_speed * 0.55 * (mass_factor / maxf(other.mass_factor, 0.2))
				other.external_impulse += push_dir * force
				external_impulse -= push_dir * (force * 0.35 * (other.mass_factor / maxf(mass_factor, 0.2)))
				_bump_feedback(col.get_position())
		elif other is StaticBody3D:
			if absf(col.get_normal().y) < 0.7:
				_bump_feedback(col.get_position())


func _bump_feedback(world_position: Vector3) -> void:
	if _bump_sfx_timer > 0.0:
		return
	_bump_sfx_timer = 0.35
	ImpactFX.burst(get_parent(), world_position, Color(0.95, 0.85, 0.55), 4, 0.8, 0.18)
	if is_player:
		AudioManager.play("bump", 0.14, -6.0)
		_shake_timer = maxf(_shake_timer, 0.12)


func _update_hit_feedback(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		var mat: StandardMaterial3D = chassis_mesh.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color = Color(1.0, 0.25, 0.25, 1.0) if int(_flash_timer * 30.0) % 2 == 0 else Color.WHITE
			if _flash_timer == 0.0:
				mat.albedo_color = body_color

	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		camera.h_offset = randf_range(-0.18, 0.18) * (_shake_timer / 0.22)
		camera.v_offset = randf_range(-0.14, 0.14) * (_shake_timer / 0.22)
		if _shake_timer == 0.0:
			camera.h_offset = 0.0
			camera.v_offset = 0.0


func _apply_car_data(car_lvl: int = 1) -> void:
	if car_data == null:
		return
	var mult: float = 1.0 + float(maxi(0, car_lvl - 1)) * 0.05
	body_color = car_data.primary_color
	max_speed = car_data.max_speed * mult
	acceleration = car_data.acceleration * mult
	turn_speed = car_data.turn_speed
	mass_factor = car_data.mass_factor * mult


func _apply_pilot_data(pilot_lvl: int = 1) -> void:
	if pilot_data == null:
		return
	var bonus: float = float(maxi(0, pilot_lvl - 1)) * 0.05
	var head_mat: StandardMaterial3D = StandardMaterial3D.new()
	head_mat.albedo_color = pilot_data.helmet_color
	head_mat.roughness = 0.18
	pilot_head.material_override = head_mat

	var torso_mat: StandardMaterial3D = StandardMaterial3D.new()
	torso_mat.albedo_color = pilot_data.visor_color
	torso_mat.roughness = 0.3
	pilot_torso.material_override = torso_mat

	match pilot_data.passive_type:
		PilotData.PassiveType.FAST_DRIFT:
			drift_charge_rate *= (1.25 + bonus)
		PilotData.PassiveType.FAST_RELOAD:
			_weapon_cooldown_mult = maxf(0.35, 0.70 - bonus)
		PilotData.PassiveType.APEX_OVERDRIVE:
			max_speed *= (1.15 + bonus)
			_hit_resistance = maxf(0.2, 0.50 - bonus)


func _apply_body_color() -> void:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = body_color
	mat.roughness = 0.22
	chassis_mesh.material_override = mat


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
	car_visual.rotation.z = lerpf(car_visual.rotation.z, target_car_roll, 10.0 * delta)

	var target_pilot_lean: float = steer * 0.35 + (_drift_dir * 0.2 if _is_drifting else 0.0)
	_pilot_lean = lerpf(_pilot_lean, target_pilot_lean, 12.0 * delta)
	pilot_socket.rotation.z = _pilot_lean


func _get_player_throttle_input() -> float:
	var forward: float = 1.0 if (Input.is_action_pressed("ui_up") or Input.is_key_pressed(KEY_W)) else 0.0
	var backward: float = 1.0 if (Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S)) else 0.0
	return forward - backward


func _get_player_steer_input() -> float:
	var left: float = 1.0 if (Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A)) else 0.0
	var right: float = 1.0 if (Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D)) else 0.0
	return left - right
