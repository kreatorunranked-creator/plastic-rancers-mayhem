extends CanvasLayer
class_name RaceHUD

@onready var speed_label: Label = $MarginContainer/BottomRight/SpeedLabel
@onready var drift_bar: ProgressBar = $MarginContainer/BottomRight/DriftBar
@onready var lap_label: Label = $MarginContainer/TopLeft/LapLabel


func update_speed(speed_kmh: float) -> void:
	speed_label.text = "%d km/h" % roundi(speed_kmh)


func update_lap(lap: int) -> void:
	lap_label.text = "Volta %d" % lap


func update_drift(charge: float, is_drifting: bool, is_boosting: bool) -> void:
	drift_bar.value = charge * 100.0
	if is_boosting:
		drift_bar.modulate = Color(1.0, 0.45, 0.1, 1.0)
	elif is_drifting and charge >= 0.45:
		drift_bar.modulate = Color(0.2, 0.9, 1.0, 1.0)
	elif is_drifting:
		drift_bar.modulate = Color(0.95, 0.8, 0.2, 1.0)
	else:
		drift_bar.modulate = Color(0.45, 0.48, 0.55, 1.0)
