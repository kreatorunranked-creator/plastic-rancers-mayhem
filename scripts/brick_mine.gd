extends Area3D
class_name BrickMine

var owner_car: ToyCar
var _arm_timer: float = 0.35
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
	if _arm_timer > 0.0 and body == owner_car:
		return
	if body is ToyCar:
		body.apply_spin_out(1.2, 8.0)
		queue_free()
