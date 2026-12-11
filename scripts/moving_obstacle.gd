extends AnimatableBody3D
class_name MovingObstacle

@export var travel: Vector3 = Vector3(8, 0, 0)
@export var duration: float = 3.0


func _ready() -> void:
	var start: Vector3 = position
	var tween: Tween = create_tween()
	tween.set_loops()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "position", start + travel, duration).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "position", start, duration).set_trans(Tween.TRANS_SINE)
