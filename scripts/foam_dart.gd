extends Area3D
class_name FoamDart

var shooter: ToyCar
var speed: float = 55.0
var lifetime: float = 2.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	global_position += -global_transform.basis.z * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	if body == shooter:
		return
	if body is ToyCar:
		var side_sign: float = 1.0 if randf() > 0.5 else -1.0
		var side_dir: Vector3 = global_transform.basis.x * side_sign
		body.apply_hit_impulse(side_dir * 18.0, 1.5, side_sign * 0.45)
		AudioManager.play("hit", 0.12)
		ImpactFX.burst(get_parent(), global_position, Color(1.0, 0.6, 0.15), 7, 1.4, 0.3)
		queue_free()
	elif body is StaticBody3D:
		AudioManager.play("bump", 0.12, -4.0)
		ImpactFX.burst(get_parent(), global_position, Color(1.0, 0.75, 0.3), 4, 0.7, 0.2)
		queue_free()
