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


func add_coins(amount: int) -> void:
	coins = maxi(0, coins + amount)
	coins_changed.emit(coins)


func is_car_unlocked(car: CarData) -> bool:
	return car in unlocked_cars


func equip_car(car: CarData) -> void:
	if is_car_unlocked(car):
		equipped_car = car


func is_pilot_unlocked(pilot: PilotData) -> bool:
	return pilot in unlocked_pilots


func equip_pilot(pilot: PilotData) -> void:
	if is_pilot_unlocked(pilot):
		equipped_pilot = pilot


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

	return results


func _pick_pilot_by_rarity(rarity: int) -> PilotData:
	var pool: Array[PilotData] = []
	for pilot: PilotData in all_pilots:
		if int(pilot.rarity) == rarity:
			pool.append(pilot)
	if pool.is_empty():
		return all_pilots[0]
	return pool[randi() % pool.size()]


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
