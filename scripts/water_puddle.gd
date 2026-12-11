extends Area3D
class_name WaterPuddle

@export var wet_duration: float = 0.65


func _physics_process(_delta: float) -> void:
	for body: Node3D in get_overlapping_bodies():
		if body is ToyCar and not body.is_showcase:
			body.apply_wet_surface(wet_duration)
