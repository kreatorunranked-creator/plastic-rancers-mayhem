extends Node3D
class_name TestTrack

@onready var player_car: ToyCar = $ToyCar
@onready var hud: RaceHUD = $HUD

var _racers: Array[ToyCar] = []
var _checkpoints: Array[TrackCheckpoint] = []
var _race_finished: bool = false
const TOTAL_CHECKPOINTS: int = 3
const TOTAL_LAPS: int = 3


func _ready() -> void:
	player_car.apply_loadout(
		GameManager.equipped_car,
		GameManager.equipped_pilot,
		GameManager.get_car_level(GameManager.equipped_car),
		GameManager.get_pilot_level(GameManager.equipped_pilot)
	)

	player_car.speed_changed.connect(hud.update_speed)
	player_car.drift_charge_changed.connect(hud.update_drift)
	player_car.weapon_controller.cooldown_updated.connect(hud.update_weapon)
	hud.update_lap(1)

	for child: Node in get_children():
		if child is ToyCar:
			child.controls_enabled = false
			_racers.append(child)

	for child: Node in $Checkpoints.get_children():
		if child is TrackCheckpoint:
			_checkpoints.append(child)
			child.checkpoint_reached.connect(_on_checkpoint_reached)

	_checkpoints.sort_custom(func(a: TrackCheckpoint, b: TrackCheckpoint) -> bool:
		return a.checkpoint_index < b.checkpoint_index
	)

	_start_countdown()


func _process(_delta: float) -> void:
	_update_race_positions()


func _start_countdown() -> void:
	for step: String in ["3", "2", "1"]:
		hud.show_countdown(step)
		await get_tree().create_timer(1.0).timeout

	hud.show_countdown("GO!")
	for racer: ToyCar in _racers:
		racer.controls_enabled = true

	await get_tree().create_timer(0.8).timeout
	hud.show_countdown("")


func _on_checkpoint_reached(index: int, car: ToyCar) -> void:
	if _race_finished:
		return
	if index == car.next_checkpoint:
		car.next_checkpoint = (car.next_checkpoint + 1) % TOTAL_CHECKPOINTS
		if index == 0:
			car.current_lap += 1
			if car == player_car:
				if car.current_lap > TOTAL_LAPS:
					_finish_race()
				else:
					hud.update_lap(car.current_lap)
					hud.pulse_lap()
					hud.flash(Color(0.3, 0.8, 1.0, 0.3))
					AudioManager.play("lap", 0.04, -2.0)


func _finish_race() -> void:
	_race_finished = true
	for racer: ToyCar in _racers:
		racer.controls_enabled = false

	var sorted_racers: Array[ToyCar] = _racers.duplicate()
	sorted_racers.sort_custom(func(a: ToyCar, b: ToyCar) -> bool:
		return _get_race_score(a) > _get_race_score(b)
	)
	var player_pos: int = sorted_racers.find(player_car) + 1
	var reward: int = 250 if player_pos == 1 else 150
	GameManager.add_coins(reward)
	hud.show_finish(player_pos, reward)
	hud.flash(Color(1.0, 0.85, 0.25, 0.5), 0.6)
	AudioManager.play("finish", 0.03)


func _update_race_positions() -> void:
	if _racers.is_empty() or _checkpoints.is_empty():
		return

	var sorted_racers: Array[ToyCar] = _racers.duplicate()
	sorted_racers.sort_custom(func(a: ToyCar, b: ToyCar) -> bool:
		return _get_race_score(a) > _get_race_score(b)
	)

	var player_pos: int = sorted_racers.find(player_car) + 1
	hud.update_position(player_pos, _racers.size())


func _get_race_score(car: ToyCar) -> float:
	var completed_cps: int = (car.next_checkpoint - 1 + TOTAL_CHECKPOINTS) % TOTAL_CHECKPOINTS
	var next_cp_pos: Vector3 = _checkpoints[car.next_checkpoint].global_position
	var dist_to_next: float = car.global_position.distance_to(next_cp_pos)
	return float(car.current_lap * 1000 + completed_cps * 100) - dist_to_next * 0.1
