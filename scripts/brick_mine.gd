extends Area3D
class_name BrickMine

var owner_car: ToyCar
var _arm_timer: float = 1.0
var _lifetime: float = 14.0
var _pulse_time: float = 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_pulse_time += delta * 6.0
	scale = Vector3.ONE * (1.0 + sin(_pulse_time) * 0.08)
	if _arm_timer > 0.0:
		_arm_timer -= delta
	_lifetime -= delta
	if _lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	if body == owner_car or _arm_timer > 0.0:
		return
	if body is ToyCar:
		body.apply_spin_out(1.2, 8.0)
		AudioManager.play("explosion", 0.06, 0.0, 0.8)
		ImpactFX.burst(get_parent(), global_position, Color(0.95, 0.3, 0.2), 12, 2.2, 0.4)
		queue_free()
