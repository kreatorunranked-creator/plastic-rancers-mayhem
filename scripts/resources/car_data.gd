extends Resource
class_name CarData

enum Rarity { R, SR, SSR }
enum WeaponType { FOAM_DART, SHOCKWAVE, BRICK_MINE }

@export var car_name: String = "Toy Racer"
@export var rarity: Rarity = Rarity.R
@export var primary_color: Color = Color(0.92, 0.22, 0.18, 1.0)
@export var max_speed: float = 26.0
@export var acceleration: float = 30.0
@export var turn_speed: float = 2.6
@export var mass_factor: float = 1.0
@export var weapon_type: WeaponType = WeaponType.FOAM_DART
@export var weapon_cooldown: float = 3.0
