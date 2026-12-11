extends Resource
class_name PilotData

enum Rarity { R, SR, SSR }
enum PassiveType { FAST_DRIFT, FAST_RELOAD, APEX_OVERDRIVE }

@export var pilot_name: String = "Rookie Brick"
@export var rarity: Rarity = Rarity.R
@export var helmet_color: Color = Color(0.96, 0.96, 0.96, 1.0)
@export var visor_color: Color = Color(0.18, 0.52, 0.92, 1.0)
@export var passive_name: String = "Drift Rapido"
@export var passive_description: String = "Carrega a barra de drift 25% mais rapido."
@export var passive_type: PassiveType = PassiveType.FAST_DRIFT
