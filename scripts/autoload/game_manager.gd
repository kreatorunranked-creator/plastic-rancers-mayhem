extends Node

signal coins_changed(new_coins: int)

var coins: int = 500
var all_cars: Array[CarData] = []
var unlocked_cars: Array[CarData] = []
var equipped_car: CarData

var all_pilots: Array[PilotData] = []
var unlocked_pilots: Array[PilotData] = []
var equipped_pilot: PilotData


func _ready() -> void:
	all_cars = [
		load("res://resources/cars/dart_racer.tres") as CarData,
		load("res://resources/cars/shock_buggy.tres") as CarData,
		load("res://resources/cars/brick_tank.tres") as CarData,
	]
	if not all_cars.is_empty():
		unlocked_cars.append(all_cars[0])
		equipped_car = all_cars[0]

	all_pilots = [
		load("res://resources/pilots/rookie_brick.tres") as PilotData,
		load("res://resources/pilots/captain_nitro.tres") as PilotData,
		load("res://resources/pilots/commander_apex.tres") as PilotData,
	]
	if not all_pilots.is_empty():
		unlocked_pilots.append(all_pilots[0])
		equipped_pilot = all_pilots[0]

	_load_from_save()


func add_coins(amount: int) -> void:
	coins = maxi(0, coins + amount)
	coins_changed.emit(coins)
	_save_progress()


func is_car_unlocked(car: CarData) -> bool:
	return car in unlocked_cars


func equip_car(car: CarData) -> void:
	if is_car_unlocked(car):
		equipped_car = car
		_save_progress()


func is_pilot_unlocked(pilot: PilotData) -> bool:
	return pilot in unlocked_pilots


func equip_pilot(pilot: PilotData) -> void:
	if is_pilot_unlocked(pilot):
		equipped_pilot = pilot
		_save_progress()


func pull_pilot_gacha(amount: int) -> Array[Dictionary]:
	var cost: int = 100 if amount == 1 else 450
	if coins < cost:
		return []

	add_coins(-cost)
	var results: Array[Dictionary] = []

	for i: int in amount:
		var rolled_rarity: CarData.Rarity = _roll_rarity()
		var pilot: PilotData = _pick_pilot_by_rarity(rolled_rarity)
		var duplicate: bool = is_pilot_unlocked(pilot)
		if duplicate:
			add_coins(50)
		else:
			unlocked_pilots.append(pilot)
		results.append({
			"pilot": pilot,
			"is_duplicate": duplicate,
			"bonus_coins": 50 if duplicate else 0
		})

	_save_progress()
	return results


func _pick_pilot_by_rarity(rarity: int) -> PilotData:
	var pool: Array[PilotData] = []
	for pilot: PilotData in all_pilots:
		if int(pilot.rarity) == rarity:
			pool.append(pilot)
	if pool.is_empty():
		return all_pilots[0]
	return pool[randi() % pool.size()]


func reset_progress() -> void:
	SaveSystem.delete_save()
	coins = 500
	unlocked_cars.clear()
	if not all_cars.is_empty():
		unlocked_cars.append(all_cars[0])
		equipped_car = all_cars[0]
	else:
		equipped_car = null

	unlocked_pilots.clear()
	if not all_pilots.is_empty():
		unlocked_pilots.append(all_pilots[0])
		equipped_pilot = all_pilots[0]
	else:
		equipped_pilot = null

	coins_changed.emit(coins)


func _save_progress() -> void:
	var car_ids: Array[String] = []
	for c: CarData in unlocked_cars:
		car_ids.append(c.resource_path)

	var pilot_ids: Array[String] = []
	for p: PilotData in unlocked_pilots:
		pilot_ids.append(p.resource_path)

	SaveSystem.save_game({
		"coins": coins,
		"unlocked_car_ids": car_ids,
		"equipped_car_id": equipped_car.resource_path if equipped_car != null else "",
		"unlocked_pilot_ids": pilot_ids,
		"equipped_pilot_id": equipped_pilot.resource_path if equipped_pilot != null else ""
	})


func _load_from_save() -> void:
	var data: Dictionary = SaveSystem.load_game()
	if data.is_empty():
		return

	coins = int(data.get("coins", 500))

	var saved_cars: Array = data.get("unlocked_car_ids", [])
	if not saved_cars.is_empty():
		unlocked_cars.clear()
		for c: CarData in all_cars:
			if c.resource_path in saved_cars:
				unlocked_cars.append(c)

	var eq_car_id: String = str(data.get("equipped_car_id", ""))
	for c: CarData in unlocked_cars:
		if c.resource_path == eq_car_id:
			equipped_car = c
			break

	var saved_pilots: Array = data.get("unlocked_pilot_ids", [])
	if not saved_pilots.is_empty():
		unlocked_pilots.clear()
		for p: PilotData in all_pilots:
			if p.resource_path in saved_pilots:
				unlocked_pilots.append(p)

	var eq_pilot_id: String = str(data.get("equipped_pilot_id", ""))
	for p: PilotData in unlocked_pilots:
		if p.resource_path == eq_pilot_id:
			equipped_pilot = p
			break


func pull_car_gacha(amount: int) -> Array[Dictionary]:
	var cost: int = 100 if amount == 1 else 450
	if coins < cost:
		return []

	add_coins(-cost)
	var results: Array[Dictionary] = []

	for i: int in amount:
		var rolled_rarity: CarData.Rarity = _roll_rarity()
		var car: CarData = _pick_car_by_rarity(rolled_rarity)
		var duplicate: bool = is_car_unlocked(car)
		if duplicate:
			add_coins(50)
		else:
			unlocked_cars.append(car)
		results.append({
			"car": car,
			"is_duplicate": duplicate,
			"bonus_coins": 50 if duplicate else 0
		})

	_save_progress()
	return results


func _roll_rarity() -> CarData.Rarity:
	var roll: float = randf()
	if roll < 0.70:
		return CarData.Rarity.R
	elif roll < 0.95:
		return CarData.Rarity.SR
	return CarData.Rarity.SSR


func _pick_car_by_rarity(rarity: CarData.Rarity) -> CarData:
	var pool: Array[CarData] = []
	for car: CarData in all_cars:
		if car.rarity == rarity:
			pool.append(car)
	if pool.is_empty():
		return all_cars[0]
	return pool[randi() % pool.size()]
