extends Node
class_name WeaponController

signal cooldown_updated(remaining: float, max_cooldown: float, weapon_name: String)

var _car: ToyCar
var _socket: Node3D
var _weapon_type: CarData.WeaponType = CarData.WeaponType.FOAM_DART
var _max_cooldown: float = 3.0
var _cooldown_timer: float = 0.0


func setup(car: ToyCar, socket: Node3D, data: CarData, cooldown_mult: float = 1.0) -> void:
	_car = car
	_socket = socket
	if data != null:
		_weapon_type = data.weapon_type
		_max_cooldown = data.weapon_cooldown * cooldown_mult
	_build_weapon_mesh()
	cooldown_updated.emit(_cooldown_timer, _max_cooldown, get_weapon_label())


func _process(delta: float) -> void:
	if _cooldown_timer > 0.0:
		_cooldown_timer = maxf(0.0, _cooldown_timer - delta)
		cooldown_updated.emit(_cooldown_timer, _max_cooldown, get_weapon_label())


func can_fire() -> bool:
	return _cooldown_timer <= 0.0 and _car != null and _car.controls_enabled


func get_weapon_type() -> CarData.WeaponType:
	return _weapon_type


func fire() -> bool:
	if not can_fire():
		return false

	_cooldown_timer = _max_cooldown
	cooldown_updated.emit(_cooldown_timer, _max_cooldown, get_weapon_label())

	match _weapon_type:
		CarData.WeaponType.FOAM_DART:
			_fire_foam_dart()
		CarData.WeaponType.SHOCKWAVE:
			_fire_shockwave()
		CarData.WeaponType.BRICK_MINE:
			_drop_brick_mine()

	return true


func get_weapon_label() -> String:
	match _weapon_type:
		CarData.WeaponType.FOAM_DART:
			return "Dardo"
		CarData.WeaponType.SHOCKWAVE:
			return "Onda"
		CarData.WeaponType.BRICK_MINE:
			return "Bloco"
	return "Arma"


func _build_weapon_mesh() -> void:
	if _socket == null:
		return
	for child: Node in _socket.get_children():
		child.queue_free()

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.metallic = 0.2
	mat.roughness = 0.14

	match _weapon_type:
		CarData.WeaponType.FOAM_DART:
			mat.albedo_color = Color(1.0, 0.45, 0.1, 1.0)
			for x_off: float in [-0.16, 0.16]:
				var barrel: MeshInstance3D = MeshInstance3D.new()
				var cyl: CylinderMesh = CylinderMesh.new()
				cyl.top_radius = 0.08
				cyl.bottom_radius = 0.09
				cyl.height = 0.85
				cyl.material = mat
				barrel.mesh = cyl
				barrel.rotation_degrees = Vector3(90, 0, 0)
				barrel.position = Vector3(x_off, 0.06, -0.1)
				_socket.add_child(barrel)
		CarData.WeaponType.SHOCKWAVE:
			mat.albedo_color = Color(0.2, 0.85, 1.0, 1.0)
			mat.emission_enabled = true
			mat.emission = Color(0.1, 0.6, 0.9, 1.0)
			var dome: MeshInstance3D = MeshInstance3D.new()
			var sph: SphereMesh = SphereMesh.new()
			sph.radius = 0.28
			sph.height = 0.36
			sph.material = mat
			dome.mesh = sph
			dome.position = Vector3(0, 0.08, 0.15)
			_socket.add_child(dome)
		CarData.WeaponType.BRICK_MINE:
			mat.albedo_color = Color(0.95, 0.82, 0.15, 1.0)
			var dispenser: MeshInstance3D = MeshInstance3D.new()
			var box: BoxMesh = BoxMesh.new()
			box.size = Vector3(0.55, 0.28, 0.45)
			box.material = mat
			dispenser.mesh = box
			dispenser.position = Vector3(0, 0.05, 0.95)
			_socket.add_child(dispenser)


func _fire_foam_dart() -> void:
	var dart: FoamDart = FoamDart.new()
	dart.shooter = _car

	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: SphereShape3D = SphereShape3D.new()
	shape.radius = 0.35
	col.shape = shape
	dart.add_child(col)

	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.16
	cyl.bottom_radius = 0.18
	cyl.height = 1.2
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.42, 0.05, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.35, 0.05, 1.0)
	cyl.material = mat
	mesh_inst.mesh = cyl
	mesh_inst.rotation_degrees = Vector3(90, 0, 0)
	dart.add_child(mesh_inst)

	var trail: MeshInstance3D = MeshInstance3D.new()
	var trail_box: BoxMesh = BoxMesh.new()
	trail_box.size = Vector3(0.14, 0.14, 1.6)
	var trail_mat: StandardMaterial3D = StandardMaterial3D.new()
	trail_mat.albedo_color = Color(1.0, 0.75, 0.2, 0.55)
	trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trail_box.material = trail_mat
	trail.mesh = trail_box
	trail.position = Vector3(0, 0, 1.1)
	dart.add_child(trail)

	_car.get_parent().add_child(dart)
	dart.global_transform = _socket.global_transform
	dart.global_position += -_car.global_transform.basis.z * 1.4
	AudioManager.play("shoot", 0.08, -2.0)
	ImpactFX.burst(_car.get_parent(), dart.global_position, Color(1.0, 0.6, 0.15), 5, 0.9, 0.2)


func _fire_shockwave() -> void:
	var radius: float = 10.5
	for node: Node in _car.get_parent().get_children():
		if node is ToyCar and node != _car:
			var dist: float = _car.global_position.distance_to(node.global_position)
			if dist <= radius and dist > 0.01:
				var push_dir: Vector3 = (node.global_position - _car.global_position).normalized()
				push_dir.y = 0.0
				node.apply_hit_impulse(push_dir * 22.0 + Vector3.UP * 11.0, 0.6)

	var sphere_inst: MeshInstance3D = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 1.0
	sph.height = 2.0
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.85, 1.0, 0.45)
	mat.emission_enabled = true
	mat.emission = Color(0.2, 0.85, 1.0, 1.0)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sph.material = mat
	sphere_inst.mesh = sph
	_car.get_parent().add_child(sphere_inst)
	sphere_inst.global_position = _car.global_position + Vector3(0, 0.4, 0)

	var tween: Tween = sphere_inst.create_tween()
	tween.tween_property(sphere_inst, "scale", Vector3(radius, radius * 0.45, radius), 0.32)
	tween.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.32)
	tween.tween_callback(sphere_inst.queue_free)
	AudioManager.play("shockwave", 0.05, -2.0)
	ImpactFX.burst(_car.get_parent(), _car.global_position + Vector3(0, 0.5, 0), Color(0.2, 0.85, 1.0), 10, 2.4, 0.35)
	_car.add_camera_shake(0.18)


func _drop_brick_mine() -> void:
	var mine: BrickMine = BrickMine.new()
	mine.owner_car = _car

	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(1.1, 0.6, 1.1)
	col.shape = shape
	mine.add_child(col)

	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(1.0, 0.4, 1.0)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.2, 0.25, 1.0)
	mat.metallic = 0.15
	mat.roughness = 0.16
	mat.clearcoat_enabled = true
	mat.clearcoat = 0.6
	box.material = mat
	mesh_inst.mesh = box
	mine.add_child(mesh_inst)

	_car.get_parent().add_child(mine)
	mine.global_position = _car.global_position + _car.global_transform.basis.z * 2.1 + Vector3(0, 0.25, 0)
	AudioManager.play("mine", 0.1, -4.0)
