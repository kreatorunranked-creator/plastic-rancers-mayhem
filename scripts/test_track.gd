extends Node3D
class_name TestTrack

@onready var car: ToyCar = $ToyCar
@onready var hud: RaceHUD = $HUD

var _current_lap: int = 1
var _next_checkpoint: int = 1
const TOTAL_CHECKPOINTS: int = 3


func _ready() -> void:
	car.speed_changed.connect(hud.update_speed)
	car.drift_charge_changed.connect(hud.update_drift)
	hud.update_lap(_current_lap)

	for child: Node in $Checkpoints.get_children():
		if child is TrackCheckpoint:
			child.checkpoint_reached.connect(_on_checkpoint_reached)


func _on_checkpoint_reached(index: int) -> void:
	if index == _next_checkpoint:
		_next_checkpoint = (_next_checkpoint + 1) % TOTAL_CHECKPOINTS
		if index == 0:
			_current_lap += 1
			hud.update_lap(_current_lap)
