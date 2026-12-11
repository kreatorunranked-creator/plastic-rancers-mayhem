extends Node

signal coins_changed(new_coins: int)

var coins: int = 500
var all_cars: Array[CarData] = []
var unlocked_cars: Array[CarData] = []
var equipped_car: CarData


func _ready() -> void:
	all_cars = [
		load("res://resources/cars/dart_racer.tres") as CarData,
		load("res://resources/cars/shock_buggy.tres") as CarData,
		load("res://resources/cars/brick_tank.tres") as CarData,
	]
	if not all_cars.is_empty():
		unlocked_cars.append(all_cars[0])
		equipped_car = all_cars[0]


func add_coins(amount: int) -> void:
	coins = maxi(0, coins + amount)
	coins_changed.emit(coins)


func is_car_unlocked(car: CarData) -> bool:
	return car in unlocked_cars


func equip_car(car: CarData) -> void:
	if is_car_unlocked(car):
		equipped_car = car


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
