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
@export var air_gravity: float = 56.0
@export_group("Suspensao")
@export var center_of_mass_height: float = 0.45
@export var max_ground_tilt: float = 1.05
@export var tip_spring: float = 16.0
@export var tip_damping: float = 6.0
@export var air_pitch_torque: float = 2.4
@export_group("Camera")
@export var base_fov: float = 68.0
@export var speed_fov_gain: float = 5.0
@export var boost_fov: float = 78.0
@export var spring_length_base: float = 6.2
@export var spring_length_boost: float = 7.0
@export_group("Impacto")
@export var bounce_min_speed: float = 6.0
@export var bounce_impulse: float = 9.0
@export var damage_penalty_duration: float = 2.5

@onready var car_visual: Node3D = $CarVisual
@onready var pilot_socket: Node3D = $CarVisual/PilotSocket
@onready var pilot_head: MeshInstance3D = $CarVisual/PilotSocket/Head
@onready var pilot_torso: MeshInstance3D = $CarVisual/PilotSocket/Torso
@onready var weapon_socket: Node3D = $CarVisual/WeaponSocket
@onready var weapon_controller: WeaponController = $WeaponController
@onready var chassis_mesh: MeshInstance3D = $CarVisual/Chassis
@onready var spring_arm: SpringArm3D = $SpringArm3D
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
var _look_back_blend: float = 0.0
var _hit_resistance: float = 1.0
var _weapon_cooldown_mult: float = 1.0
var _damage_timer: float = 0.0
var _damage_duration: float = 1.0
var _impact_roll: float = 0.0
var _impact_pitch: float = 0.0
var _base_roll: float = 0.0
var _body_roll: float = 0.0
var _body_pitch: float = 0.0
var _body_roll_vel: float = 0.0
var _body_pitch_vel: float = 0.0
var _visual_yaw: float = 0.0
var _air_yaw: float = 0.0
var _air_yaw_vel: float = 0.0
var _support_roll: float = 0.0
var _support_pitch: float = 0.0
var _landing_lock: float = 0.0
var _ground_normal: Vector3 = Vector3.UP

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
	camera.fov = base_fov
	spring_arm.spring_length = spring_length_base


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
	_trigger_hit_feedback(damage_penalty_duration)


func apply_spin_out(duration: float = 1.2, upward_pop: float = 8.0) -> void:
	_spin_timer = maxf(_spin_timer, duration * _hit_resistance)
	_forward_speed *= 0.4
	external_impulse.y = maxf(external_impulse.y, (upward_pop * _hit_resistance) / maxf(mass_factor, 0.2))
	_trigger_hit_feedback(damage_penalty_duration + 0.6)


func apply_wet_surface(duration: float = 0.6) -> void:
	_wet_timer = maxf(_wet_timer, duration)


func _trigger_hit_feedback(penalty_duration: float = 0.0) -> void:
	_flash_timer = 0.2
	if penalty_duration > 0.0:
		_damage_duration = maxf(penalty_duration, 0.6)
		_damage_timer = maxf(_damage_timer, _damage_duration)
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

	var was_on_floor: bool = is_on_floor()

	if _boost_timer > 0.0:
		_boost_timer = maxf(0.0, _boost_timer - delta)
	if _slow_timer > 0.0:
		_slow_timer = maxf(0.0, _slow_timer - delta)
	if _wet_timer > 0.0:
		_wet_timer = maxf(0.0, _wet_timer - delta)
	if _damage_timer > 0.0:
		_damage_timer = maxf(0.0, _damage_timer - delta)
	if _spin_timer > 0.0:
		_spin_timer = maxf(0.0, _spin_timer - delta)
		_visual_yaw += 12.0 * delta
	else:
		_visual_yaw = lerpf(_visual_yaw, _drift_dir * 0.22 if _is_drifting else 0.0, 10.0 * delta)
	if _bump_sfx_timer > 0.0:
		_bump_sfx_timer = maxf(0.0, _bump_sfx_timer - delta)

	var throttle: float = 0.0 if _spin_timer > 0.0 else _input_throttle
	var steer: float = 0.0 if _spin_timer > 0.0 else _input_steer
	var drift_held: bool = false if _spin_timer > 0.0 else _input_drift

	var current_max_speed: float = max_speed + (boost_speed_bonus if _boost_timer > 0.0 else 0.0)
	var damage_ratio: float = 0.0
	if _damage_timer > 0.0:
		damage_ratio = clampf(_damage_timer / maxf(_damage_duration, 0.01), 0.0, 1.0)
	if _slow_timer > 0.0:
		current_max_speed *= 0.8
	current_max_speed *= lerpf(1.0, 0.55, damage_ratio)
	var current_acceleration: float = acceleration * lerpf(1.0, 0.35, damage_ratio)

	if throttle > 0.0:
		_forward_speed = move_toward(_forward_speed, current_max_speed * throttle, current_acceleration * delta)
	elif throttle < 0.0:
		if _forward_speed > 1.0:
			_forward_speed = move_toward(_forward_speed, 0.0, braking * delta)
		else:
			_forward_speed = move_toward(_forward_speed, -reverse_speed * absf(throttle), current_acceleration * 0.8 * delta)
	else:
		_forward_speed = move_toward(_forward_speed, 0.0, friction * delta)

	if _boost_timer > 0.0 and _forward_speed < current_max_speed * 0.85:
		_forward_speed = move_toward(_forward_speed, current_max_speed, current_acceleration * 1.5 * delta)

	_update_drift(delta, steer, drift_held)

	var tilt_ratio: float = clampf(absf(_body_roll) / 1.15, 0.0, 1.0)
	if is_on_floor() and tilt_ratio > 0.2:
		_forward_speed = move_toward(_forward_speed, 0.0, friction * 0.9 * tilt_ratio * delta)

	var speed_factor: float = clampf(absf(_forward_speed) / 8.0, 0.0, 1.0)
	var reverse_sign: float = -1.0 if _forward_speed < -0.5 else 1.0
	var active_turn: float = steer
	if _wet_timer > 0.0:
		active_turn *= 0.45

	if _is_drifting:
		active_turn = (_drift_dir * 0.75 + steer * 0.45) * drift_turn_multiplier

	active_turn *= lerpf(1.0, 0.4, tilt_ratio)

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
		velocity.y -= air_gravity * delta
	else:
		velocity.y = -0.5

	external_impulse.x = move_toward(external_impulse.x, 0.0, external_impulse.length() * _impulse_decay_rate * delta + 18.0 * delta)
	external_impulse.z = move_toward(external_impulse.z, 0.0, external_impulse.length() * _impulse_decay_rate * delta + 18.0 * delta)

	var pre_move_velocity: Vector3 = velocity
	move_and_slide()
	_handle_car_collisions(pre_move_velocity)
	_update_balance(delta, was_on_floor, is_on_floor(), pre_move_velocity.y, steer)

	_update_visuals(delta, steer)
	_update_hit_feedback(delta)
	_update_camera(delta)
	if is_player:
		speed_changed.emit(absf(_forward_speed) * 3.6)
		drift_charge_changed.emit(_drift_charge, _is_drifting, _boost_timer > 0.0)


func _update_balance(delta: float, was_on_floor: bool, on_floor: bool, pre_move_vy: float, steer: float) -> void:
	if _landing_lock > 0.0:
		_landing_lock = maxf(0.0, _landing_lock - delta)
	if on_floor:
		if not was_on_floor:
			_on_landing(pre_move_vy)
		_update_ground_balance(delta)
	else:
		if was_on_floor:
			_on_takeoff(steer)
		_update_air_rotation(delta)


func _on_takeoff(steer: float) -> void:
	var ramp_pitch: float = clampf(_body_pitch, 0.0, 0.6)
	var launch_speed: float = maxf(_forward_speed, 0.0)
	if launch_speed > 4.0:
		velocity.y = maxf(velocity.y, launch_speed * sin(ramp_pitch) * 0.8)
	_body_pitch_vel = clampf(ramp_pitch * 3.0 + velocity.y * 0.12, 0.0, 3.0)
	_body_roll_vel = clampf(_support_roll * 2.8 - steer * 0.6, -4.5, 4.5)
	_air_yaw_vel = clampf(steer * 1.4, -2.2, 2.2)


func _update_air_rotation(delta: float) -> void:
	_body_pitch_vel -= air_pitch_torque * delta
	_body_pitch += _body_pitch_vel * delta
	_body_roll += _body_roll_vel * delta
	_air_yaw += _air_yaw_vel * delta
	_body_pitch_vel *= maxf(0.0, 1.0 - 0.15 * delta)
	_body_roll_vel *= maxf(0.0, 1.0 - 0.35 * delta)
	_air_yaw_vel *= maxf(0.0, 1.0 - 0.55 * delta)


func _on_landing(pre_move_vy: float) -> void:
	var tilt: float = maxf(absf(_body_roll), absf(_body_pitch))
	var impact: float = absf(pre_move_vy)
	if tilt > 0.75 or impact > 16.0:
		_landing_lock = clampf(0.45 + tilt * 0.4, 0.4, 1.3)
		if is_player:
			add_camera_shake(0.1 + tilt * 0.1)
		_bump_feedback(global_position + Vector3(0, 0.1, 0))
	if absf(_body_roll) > 1.1:
		_air_yaw_vel -= _support_roll * 1.5
	_forward_speed *= clampf(1.0 - tilt * 0.35 - impact * 0.01, 0.3, 1.0)
	_body_roll_vel *= 0.2
	_body_pitch_vel *= 0.2


func _update_ground_balance(delta: float) -> void:
	_ground_normal = get_floor_normal()
	var support: Vector2 = _probe_ground_support()
	_support_roll = support.x
	_support_pitch = support.y

	var local_normal: Vector3 = global_transform.basis.inverse() * _ground_normal
	var slope_roll: float = atan2(-local_normal.x, maxf(local_normal.y, 0.25))
	var slope_pitch: float = atan2(local_normal.z, maxf(local_normal.y, 0.25))
	var com_factor: float = clampf(center_of_mass_height / 0.45, 0.6, 1.5)
	var roll_target: float = slope_roll + _support_roll * max_ground_tilt * com_factor
	var pitch_target: float = slope_pitch + _support_pitch * max_ground_tilt * 0.7 * com_factor
	if absf(_support_roll) > 0.6 and absf(_forward_speed) > 8.0:
		roll_target += _support_roll * 0.35
	if _landing_lock > 0.0 and absf(_body_roll) > 1.15:
		roll_target = _body_roll

	var spring: float = tip_spring * (0.55 if _landing_lock > 0.0 else 1.0)
	_body_roll_vel += (roll_target - _body_roll) * spring * delta
	_body_pitch_vel += (pitch_target - _body_pitch) * spring * delta
	var damp: float = maxf(0.0, 1.0 - tip_damping * delta)
	_body_roll_vel *= damp
	_body_pitch_vel *= damp
	_body_roll_vel = clampf(_body_roll_vel, -8.0, 8.0)
	_body_pitch_vel = clampf(_body_pitch_vel, -8.0, 8.0)
	_body_roll += _body_roll_vel * delta
	_body_pitch += _body_pitch_vel * delta
	_air_yaw = lerpf(_air_yaw, 0.0, 6.0 * delta)


func _probe_ground_support() -> Vector2:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var left_hits: int = 0
	var right_hits: int = 0
	var front_hits: int = 0
	var rear_hits: int = 0
	for x: float in [-0.72, 0.72]:
		for z: float in [-0.8, 0.8]:
			var from: Vector3 = global_position + global_transform.basis * Vector3(x, 0.45, z)
			var to: Vector3 = from + Vector3(0.0, -1.0, 0.0)
			var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
			query.exclude = [get_rid()]
			query.collision_mask = collision_mask if collision_mask != 0 else 1
			var hit: Dictionary = space.intersect_ray(query)
			if hit.is_empty():
				continue
			if hit["collider"] is ToyCar:
				continue
			var normal: Vector3 = hit["normal"]
			if absf(normal.y) < 0.5:
				continue
			if x < 0.0:
				left_hits += 1
			else:
				right_hits += 1
			if z < 0.0:
				front_hits += 1
			else:
				rear_hits += 1
	var roll_bias: float = clampf(float(right_hits - left_hits) / 2.0, -1.0, 1.0)
	var pitch_bias: float = clampf(float(front_hits - rear_hits) / 2.0, -1.0, 1.0)
	return Vector2(roll_bias, pitch_bias)


func _handle_car_collisions(pre_move_velocity: Vector3) -> void:
	for i: int in get_slide_collision_count():
		var col: KinematicCollision3D = get_slide_collision(i)
		var other: Object = col.get_collider()
		var normal: Vector3 = col.get_normal()

		if other is ToyCar:
			var other_car: ToyCar = other as ToyCar
			var away: Vector3 = normal
			away.y = 0.0
			if away.length_squared() < 0.001:
				continue
			away = away.normalized()

			var into_speed: float = absf(pre_move_velocity.dot(away))
			var rel_speed: float = maxf(into_speed, absf(_forward_speed - other_car._forward_speed))
			_bump_feedback(col.get_position())
			if rel_speed < bounce_min_speed:
				continue

			var strength: float = clampf(rel_speed / 22.0, 0.15, 1.0)
			var force: float = bounce_impulse * strength * (mass_factor / maxf(other_car.mass_factor, 0.2))
			other_car.external_impulse -= away * force
			other_car._forward_speed *= lerpf(1.0, 0.7, strength)
			other_car._rock_chassis(-away, strength)

			external_impulse += away * force * 0.6 * (other_car.mass_factor / maxf(mass_factor, 0.2))
			_forward_speed *= lerpf(1.0, 0.8, strength)
			_rock_chassis(away, strength)
			if is_player and strength > 0.5:
				add_camera_shake(0.12)

		elif other is StaticBody3D:
			if absf(normal.y) >= 0.7:
				continue
			var wall_normal: Vector3 = normal
			wall_normal.y = 0.0
			if wall_normal.length_squared() < 0.001:
				continue
			wall_normal = wall_normal.normalized()

			_bump_feedback(col.get_position())
			var wall_speed: float = maxf(0.0, -pre_move_velocity.dot(wall_normal))
			if wall_speed < bounce_min_speed:
				continue

			var strength: float = clampf(wall_speed / maxf(max_speed, 1.0), 0.1, 1.0)
			external_impulse += wall_normal * bounce_impulse * strength / maxf(mass_factor, 0.2)
			_forward_speed *= lerpf(1.0, 0.45, strength)
			_rock_chassis(wall_normal, strength)
			if is_player:
				add_camera_shake(0.1 + strength * 0.08)


func _rock_chassis(normal: Vector3, strength: float) -> void:
	var local_normal: Vector3 = global_transform.basis.inverse() * normal
	_impact_roll = clampf(_impact_roll - local_normal.x * 0.35 * strength, -0.28, 0.28)
	_impact_pitch = clampf(_impact_pitch + local_normal.z * 0.3 * strength, -0.3, 0.3)


func _bump_feedback(world_position: Vector3) -> void:
	if _bump_sfx_timer > 0.0:
		return
	_bump_sfx_timer = 0.35
	ImpactFX.burst(get_parent(), world_position, Color(0.95, 0.85, 0.55), 4, 0.8, 0.18)
	if is_player:
		AudioManager.play("bump", 0.14, -6.0)


func _update_hit_feedback(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)

	var mat: StandardMaterial3D = chassis_mesh.material_override as StandardMaterial3D
	if mat != null:
		if _flash_timer > 0.0 and int(_flash_timer * 30.0) % 2 == 0:
			mat.albedo_color = Color(1.0, 0.25, 0.25, 1.0)
		elif _damage_timer > 0.0 and int(_damage_timer * 14.0) % 2 == 0:
			mat.albedo_color = body_color.darkened(0.55)
		else:
			mat.albedo_color = body_color

	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		camera.h_offset = randf_range(-0.18, 0.18) * (_shake_timer / 0.22)
		camera.v_offset = randf_range(-0.14, 0.14) * (_shake_timer / 0.22)
		if _shake_timer == 0.0:
			camera.h_offset = 0.0
			camera.v_offset = 0.0


func _update_camera(delta: float) -> void:
	if not is_player:
		return
	var speed_ratio: float = clampf(absf(_forward_speed) / maxf(max_speed, 1.0), 0.0, 1.0)
	var target_fov: float = base_fov + speed_fov_gain * speed_ratio
	var target_length: float = spring_length_base
	if _boost_timer > 0.0:
		target_fov = boost_fov
		target_length = spring_length_boost
	camera.fov = lerpf(camera.fov, target_fov, 5.0 * delta)
	spring_arm.spring_length = lerpf(spring_arm.spring_length, target_length, 4.0 * delta)

	var look_target: float = 1.0 if is_look_back_active() else 0.0
	_look_back_blend = move_toward(_look_back_blend, look_target, delta / 0.18)
	var look_ease: float = smoothstep(0.0, 1.0, _look_back_blend)
	spring_arm.rotation.y = -PI * look_ease


func is_look_back_active() -> bool:
	if not is_player or not controls_enabled:
		return false
	if InputMap.has_action("look_back") and Input.is_action_pressed("look_back"):
		return true
	return Input.is_key_pressed(KEY_C) or Input.is_key_pressed(KEY_V)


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
	head_mat.roughness = 0.1
	head_mat.clearcoat_enabled = true
	head_mat.clearcoat = 1.0
	head_mat.clearcoat_roughness = 0.04
	pilot_head.material_override = head_mat

	var torso_mat: StandardMaterial3D = StandardMaterial3D.new()
	torso_mat.albedo_color = pilot_data.visor_color
	torso_mat.metallic = 0.05
	torso_mat.roughness = 0.2
	torso_mat.clearcoat_enabled = true
	torso_mat.clearcoat = 0.5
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
	mat.metallic = 0.15
	mat.roughness = 0.14
	mat.clearcoat_enabled = true
	mat.clearcoat = 0.8
	mat.clearcoat_roughness = 0.06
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
	_base_roll = lerpf(_base_roll, target_car_roll, 10.0 * delta)
	_impact_roll = lerpf(_impact_roll, 0.0, 9.0 * delta)
	_impact_pitch = lerpf(_impact_pitch, 0.0, 9.0 * delta)
	car_visual.rotation.z = _body_roll + _base_roll + _impact_roll
	car_visual.rotation.x = _body_pitch + _impact_pitch
	car_visual.rotation.y = _visual_yaw + _air_yaw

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
