extends CanvasLayer
class_name RaceHUD

@onready var speed_label: Label = $MarginContainer/BottomRight/VBox/SpeedLabel
@onready var boost_label: Label = $MarginContainer/BottomRight/VBox/BoostLabel
@onready var drift_bar: ProgressBar = $MarginContainer/BottomRight/VBox/DriftBar
@onready var weapon_label: Label = $MarginContainer/BottomRight/VBox/WeaponLabel
@onready var weapon_bar: ProgressBar = $MarginContainer/BottomRight/VBox/WeaponBar
@onready var lap_label: Label = $MarginContainer/TopLeft/VBox/LapLabel
@onready var position_label: Label = $MarginContainer/TopLeft/VBox/PositionLabel
@onready var countdown_label: Label = $MarginContainer/CountdownLabel
@onready var finish_panel: PanelContainer = $MarginContainer/FinishPanel
@onready var finish_label: Label = $MarginContainer/FinishPanel/VBox/FinishLabel
@onready var back_button: Button = $MarginContainer/FinishPanel/VBox/BackButton

var _flash_rect: ColorRect


func _ready() -> void:
	finish_panel.visible = false
	back_button.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/garage_menu.tscn")
	)
	_flash_rect = ColorRect.new()
	_flash_rect.color = Color(1, 1, 1, 0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash_rect)
	_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func flash(color: Color = Color(1, 1, 1, 0.4), duration: float = 0.35) -> void:
	if _flash_rect == null:
		return
	_flash_rect.color = color
	var tween: Tween = create_tween()
	tween.tween_property(_flash_rect, "color:a", 0.0, duration)


func pulse_lap() -> void:
	lap_label.pivot_offset = lap_label.size * 0.5
	var tween: Tween = create_tween()
	tween.tween_property(lap_label, "scale", Vector2(1.3, 1.3), 0.09)
	tween.tween_property(lap_label, "scale", Vector2.ONE, 0.18)


func update_speed(speed_kmh: float) -> void:
	speed_label.text = "%d km/h" % roundi(speed_kmh)


func update_lap(lap: int) -> void:
	lap_label.text = "VOLTA %d" % lap


func update_position(pos: int, total: int) -> void:
	position_label.text = "%dº / %d" % [pos, total]


func show_countdown(text: String) -> void:
	countdown_label.visible = text != ""
	countdown_label.text = text
	if text != "":
		countdown_label.pivot_offset = countdown_label.size * 0.5
		countdown_label.scale = Vector2(1.25, 1.25)
		var tween: Tween = create_tween()
		tween.tween_property(countdown_label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func show_finish(pos: int, reward_coins: int) -> void:
	finish_label.text = "Corrida Finalizada!\nPosicao: %dº\nRecompensa: +%d Fichas" % [pos, reward_coins]
	finish_panel.visible = true
	finish_panel.pivot_offset = finish_panel.size * 0.5
	finish_panel.scale = Vector2(0.85, 0.85)
	var tween: Tween = create_tween()
	tween.tween_property(finish_panel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func update_weapon(remaining: float, max_cooldown: float, w_name: String) -> void:
	var ready_ratio: float = 1.0 - (remaining / maxf(max_cooldown, 0.01))
	weapon_bar.value = clampf(ready_ratio, 0.0, 1.0) * 100.0
	if remaining <= 0.0:
		weapon_label.text = "%s PRONTO [ESPACO]" % w_name.to_upper()
		weapon_label.modulate = Color(0.45, 1.0, 0.6, 1.0)
		weapon_bar.modulate = Color.WHITE
	else:
		weapon_label.text = "%s  %.1fs" % [w_name.to_upper(), remaining]
		weapon_label.modulate = Color(0.7, 0.74, 0.82, 1.0)
		weapon_bar.modulate = Color(0.55, 0.6, 0.7, 1.0)


func update_drift(charge: float, is_drifting: bool, is_boosting: bool) -> void:
	drift_bar.value = charge * 100.0
	boost_label.visible = is_boosting
	speed_label.modulate = Color(0.6, 0.95, 1.0, 1.0) if is_boosting else Color.WHITE
	if is_boosting:
		drift_bar.modulate = Color(1.0, 0.5, 0.15, 1.0)
	elif is_drifting and charge >= 0.45:
		drift_bar.modulate = Color(0.35, 1.0, 0.55, 1.0)
	elif is_drifting:
		drift_bar.modulate = Color(1.0, 0.85, 0.3, 1.0)
	else:
		drift_bar.modulate = Color(0.7, 0.75, 0.85, 1.0)
