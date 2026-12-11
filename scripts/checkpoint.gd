extends Area3D
class_name TrackCheckpoint

signal checkpoint_reached(index: int, car: ToyCar)

@export var checkpoint_index: int = 0


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body is ToyCar:
		checkpoint_reached.emit(checkpoint_index, body)
