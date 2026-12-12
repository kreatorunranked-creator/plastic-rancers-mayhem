extends Control
class_name GarageMenu

const TOY_CAR_SCENE: PackedScene = preload("res://scenes/toy_car.tscn")

@onready var coins_label: Label = $MarginContainer/VBox/TopBar/CoinsLabel
@onready var btn_debug_coins: Button = $MarginContainer/VBox/TopBar/BtnDebugCoins
@onready var btn_reset_save: Button = $MarginContainer/VBox/TopBar/BtnResetSave
@onready var btn_tab_garage: Button = $MarginContainer/VBox/TopBar/BtnTabGarage
@onready var btn_tab_pilots: Button = $MarginContainer/VBox/TopBar/BtnTabPilots
@onready var btn_tab_gacha: Button = $MarginContainer/VBox/TopBar/BtnTabGacha

@onready var turntable: Node3D = $MarginContainer/VBox/MainContent/ViewportPanel/SubViewportContainer/SubViewport/Turntable

@onready var garage_tab: VBoxContainer = $MarginContainer/VBox/MainContent/SidePanel/GarageTab
@onready var pilots_tab: VBoxContainer = $MarginContainer/VBox/MainContent/SidePanel/PilotsTab
@onready var gacha_tab: VBoxContainer = $MarginContainer/VBox/MainContent/SidePanel/GachaTab

@onready var car_list: VBoxContainer = $MarginContainer/VBox/MainContent/SidePanel/GarageTab/CarList
@onready var car_info_label: Label = $MarginContainer/VBox/MainContent/SidePanel/GarageTab/CarInfoLabel
@onready var speed_bar: ProgressBar = $MarginContainer/VBox/MainContent/SidePanel/GarageTab/SpeedBar
@onready var weight_bar: ProgressBar = $MarginContainer/VBox/MainContent/SidePanel/GarageTab/WeightBar
@onready var weapon_info_label: Label = $MarginContainer/VBox/MainContent/SidePanel/GarageTab/WeaponInfoLabel
@onready var btn_equip: Button = $MarginContainer/VBox/MainContent/SidePanel/GarageTab/BtnEquip

@onready var pilot_list: VBoxContainer = $MarginContainer/VBox/MainContent/SidePanel/PilotsTab/PilotList
@onready var pilot_info_label: Label = $MarginContainer/VBox/MainContent/SidePanel/PilotsTab/PilotInfoLabel
@onready var passive_name_label: Label = $MarginContainer/VBox/MainContent/SidePanel/PilotsTab/PassiveNameLabel
@onready var passive_desc_label: Label = $MarginContainer/VBox/MainContent/SidePanel/PilotsTab/PassiveDescLabel
@onready var btn_equip_pilot: Button = $MarginContainer/VBox/MainContent/SidePanel/PilotsTab/BtnEquipPilot

@onready var btn_banner_cars: Button = $MarginContainer/VBox/MainContent/SidePanel/GachaTab/BannerSwitch/BtnBannerCars
@onready var btn_banner_pilots: Button = $MarginContainer/VBox/MainContent/SidePanel/GachaTab/BannerSwitch/BtnBannerPilots
@onready var banner_title: Label = $MarginContainer/VBox/MainContent/SidePanel/GachaTab/BannerTitle
@onready var pity_label: Label = $MarginContainer/VBox/MainContent/SidePanel/GachaTab/PityLabel
@onready var btn_pull_1: Button = $MarginContainer/VBox/MainContent/SidePanel/GachaTab/BtnPull1
@onready var btn_pull_5: Button = $MarginContainer/VBox/MainContent/SidePanel/GachaTab/BtnPull5
@onready var equipped_summary_label: Label = $MarginContainer/VBox/BottomBar/EquippedSummaryLabel
@onready var track_selector: OptionButton = $MarginContainer/VBox/BottomBar/TrackSelector
@onready var btn_start_race: Button = $MarginContainer/VBox/BottomBar/BtnStartRace

@onready var gacha_popup: PanelContainer = $GachaPopup
@onready var gacha_results_list: VBoxContainer = $GachaPopup/VBox/ResultsList
@onready var btn_close_popup: Button = $GachaPopup/VBox/BtnClosePopup

var _selected_car: CarData
var _selected_pilot: PilotData
var _preview_car: ToyCar
var _gacha_mode_pilots: bool = false


func _ready() -> void:
	GameManager.coins_changed.connect(_on_coins_changed)
	_on_coins_changed(GameManager.coins)

	btn_debug_coins.pressed.connect(func() -> void: GameManager.add_coins(3000))
	btn_reset_save.pressed.connect(_on_reset_save_pressed)
	btn_tab_garage.pressed.connect(func() -> void: _switch_tab(0))
	btn_tab_pilots.pressed.connect(func() -> void: _switch_tab(1))
	btn_tab_gacha.pressed.connect(func() -> void: _switch_tab(2))

	btn_equip.pressed.connect(_on_equip_pressed)
	btn_equip_pilot.pressed.connect(_on_equip_pilot_pressed)
	btn_banner_cars.pressed.connect(func() -> void: _set_gacha_mode(false))
	btn_banner_pilots.pressed.connect(func() -> void: _set_gacha_mode(true))
	btn_pull_1.pressed.connect(func() -> void: _do_gacha(1))
	btn_pull_5.pressed.connect(func() -> void: _do_gacha(10))
	btn_close_popup.pressed.connect(func() -> void: gacha_popup.visible = false)
	btn_start_race.pressed.connect(func() -> void:
		get_tree().change_scene_to_file(GameManager.selected_track)
	)
	_setup_track_selector()

	_selected_car = GameManager.equipped_car
	_selected_pilot = GameManager.equipped_pilot
	_set_gacha_mode(false)
	_switch_tab(0)
	_refresh_car_list()
	_refresh_pilot_list()
	_select_car(_selected_car)
	_select_pilot(_selected_pilot)
	_update_equipped_summary()


func _process(delta: float) -> void:
	turntable.rotate_y(0.7 * delta)


func _on_coins_changed(new_coins: int) -> void:
	coins_label.text = "Fichas: %d" % new_coins


func _switch_tab(idx: int) -> void:
	garage_tab.visible = idx == 0
	pilots_tab.visible = idx == 1
	gacha_tab.visible = idx == 2


func _refresh_car_list() -> void:
	for child: Node in car_list.get_children():
		child.queue_free()

	for car: CarData in GameManager.all_cars:
		var btn: Button = Button.new()
		var status: String = _get_car_status_text(car)
		var lvl: int = GameManager.get_car_level(car)
		btn.text = "[%s] %s Lv.%d (%s)" % [_get_rarity_name(car.rarity), car.car_name, lvl, status]
		btn.modulate = _get_rarity_color(car.rarity)
		btn.pressed.connect(func() -> void: _select_car(car))
		car_list.add_child(btn)


func _select_car(car: CarData) -> void:
	if car == null:
		return
	_selected_car = car

	var status: String = _get_car_status_text(car)
	var lvl: int = GameManager.get_car_level(car)
	car_info_label.text = "%s [%s] Lv.%d - %s" % [car.car_name, _get_rarity_name(car.rarity), lvl, status]
	car_info_label.modulate = _get_rarity_color(car.rarity)

	speed_bar.value = (car.max_speed / 32.0) * 100.0
	weight_bar.value = (car.mass_factor / 1.6) * 100.0
	weapon_info_label.text = "Arma: %s" % _get_weapon_name(car.weapon_type)

	var unlocked: bool = GameManager.is_car_unlocked(car)
	btn_equip.disabled = not unlocked or GameManager.equipped_car == car
	btn_equip.text = "EQUIPADO" if GameManager.equipped_car == car else ("EQUIPAR" if unlocked else "BLOQUEADO")

	_update_3d_preview(car)


func _update_3d_preview(car: CarData) -> void:
	if _preview_car != null:
		_preview_car.queue_free()
	_preview_car = TOY_CAR_SCENE.instantiate() as ToyCar
	_preview_car.car_data = car
	_preview_car.pilot_data = GameManager.equipped_pilot
	_preview_car.is_showcase = true
	_preview_car.position = Vector3(0, 0.5, 0)
	turntable.add_child(_preview_car)


func _refresh_pilot_list() -> void:
	for child: Node in pilot_list.get_children():
		child.queue_free()

	for pilot: PilotData in GameManager.all_pilots:
		var btn: Button = Button.new()
		var status: String = _get_pilot_status_text(pilot)
		var lvl: int = GameManager.get_pilot_level(pilot)
		btn.text = "[%s] %s Lv.%d (%s)" % [_get_rarity_name(pilot.rarity), pilot.pilot_name, lvl, status]
		btn.modulate = _get_rarity_color(pilot.rarity)
		btn.pressed.connect(func() -> void: _select_pilot(pilot))
		pilot_list.add_child(btn)


func _select_pilot(pilot: PilotData) -> void:
	if pilot == null:
		return
	_selected_pilot = pilot
	var status: String = _get_pilot_status_text(pilot)
	var lvl: int = GameManager.get_pilot_level(pilot)
	pilot_info_label.text = "%s [%s] Lv.%d - %s" % [pilot.pilot_name, _get_rarity_name(pilot.rarity), lvl, status]
	pilot_info_label.modulate = _get_rarity_color(pilot.rarity)
	passive_name_label.text = "Passiva: %s" % pilot.passive_name
	passive_desc_label.text = pilot.passive_description

	var unlocked: bool = GameManager.is_pilot_unlocked(pilot)
	btn_equip_pilot.disabled = not unlocked or GameManager.equipped_pilot == pilot
	btn_equip_pilot.text = "EQUIPADO" if GameManager.equipped_pilot == pilot else ("EQUIPAR" if unlocked else "BLOQUEADO")


func _on_equip_pilot_pressed() -> void:
	if _selected_pilot != null:
		GameManager.equip_pilot(_selected_pilot)
		AudioManager.play("equip", 0.05, -2.0)
		_pulse_control(btn_equip_pilot)
		_refresh_pilot_list()
		_select_pilot(_selected_pilot)
		_update_3d_preview(_selected_car)
		_update_equipped_summary()


func _set_gacha_mode(pilots: bool) -> void:
	_gacha_mode_pilots = pilots
	banner_title.text = "Pilotos - Serie 1" if pilots else "Caixa de Brinquedos - Serie 1"
	btn_banner_cars.disabled = not pilots
	btn_banner_pilots.disabled = pilots
	_update_pity_label()


func _update_pity_label() -> void:
	var current_pity: int = GameManager.pilot_pity if _gacha_mode_pilots else GameManager.car_pity
	pity_label.text = "Pity SSR: %d / %d" % [current_pity, GameManager.PITY_MAX]


func _on_equip_pressed() -> void:
	if _selected_car != null:
		GameManager.equip_car(_selected_car)
		AudioManager.play("equip", 0.05, -2.0)
		_pulse_control(btn_equip)
		_refresh_car_list()
		_select_car(_selected_car)
		_update_equipped_summary()


func _update_equipped_summary() -> void:
	var c_name: String = GameManager.equipped_car.car_name if GameManager.equipped_car != null else "-"
	var p_name: String = GameManager.equipped_pilot.pilot_name if GameManager.equipped_pilot != null else "-"
	equipped_summary_label.text = "Carro Equipado: %s | Piloto Equipado: %s" % [c_name, p_name]


func _do_gacha(amount: int) -> void:
	var results: Array[Dictionary] = GameManager.pull_pilot_gacha(amount) if _gacha_mode_pilots else GameManager.pull_car_gacha(amount)
	if results.is_empty():
		return

	for child: Node in gacha_results_list.get_children():
		child.queue_free()

	var is_ssr: bool = false
	var has_level_up: bool = false
	for item: Dictionary in results:
		var dup: bool = item["is_duplicate"]
		var new_lvl: int = int(item.get("new_level", 1))
		var rarity: int = 0
		var item_name: String = ""
		if _gacha_mode_pilots:
			var pilot: PilotData = item["pilot"]
			rarity = int(pilot.rarity)
			item_name = pilot.pilot_name
		else:
			var car: CarData = item["car"]
			rarity = int(car.rarity)
			item_name = car.car_name

		var lbl: Label = Label.new()
		lbl.text = "[%s] %s%s" % [
			_get_rarity_name(rarity),
			item_name,
			" (Lv.%d +25 Fichas)" % new_lvl if dup else " (NOVO!)"
		]
		lbl.modulate = _get_rarity_color(rarity)
		gacha_results_list.add_child(lbl)

		if rarity == 2:
			is_ssr = true
			lbl.modulate = Color(2.0, 2.0, 2.0, 1.0)
			var glow: Tween = create_tween()
			glow.tween_property(lbl, "modulate", _get_rarity_color(rarity), 0.55)
		if dup:
			has_level_up = true

	AudioManager.play("gacha", 0.05, -2.0)
	if is_ssr:
		AudioManager.play("gacha_ssr", 0.02)
	elif has_level_up:
		AudioManager.play("level_up", 0.06, -2.0)

	_show_gacha_popup(is_ssr)
	_update_pity_label()
	_refresh_car_list()
	_refresh_pilot_list()
	_select_car(_selected_car)
	_select_pilot(_selected_pilot)
	_update_equipped_summary()


func _show_gacha_popup(is_ssr: bool) -> void:
	gacha_popup.visible = true
	gacha_popup.pivot_offset = gacha_popup.size * 0.5
	gacha_popup.scale = Vector2(0.82, 0.82)
	gacha_popup.self_modulate = Color(1.0, 0.95, 0.55) if is_ssr else Color.WHITE
	var tween: Tween = create_tween()
	tween.tween_property(gacha_popup, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(gacha_popup, "self_modulate", Color.WHITE, 0.7)


func _pulse_control(control: Control) -> void:
	if control == null:
		return
	control.pivot_offset = control.size * 0.5
	var tween: Tween = create_tween()
	tween.tween_property(control, "scale", Vector2(1.08, 1.08), 0.08)
	tween.tween_property(control, "scale", Vector2.ONE, 0.16)


func _on_reset_save_pressed() -> void:
	GameManager.reset_progress()
	_refresh_car_list()
	_refresh_pilot_list()
	_select_car(GameManager.equipped_car)
	_select_pilot(GameManager.equipped_pilot)
	_update_equipped_summary()


func _setup_track_selector() -> void:
	track_selector.clear()
	for i: int in GameManager.available_tracks.size():
		var t: Dictionary = GameManager.available_tracks[i]
		track_selector.add_item(str(t["name"]), i)
		if str(t["path"]) == GameManager.selected_track:
			track_selector.select(i)
	track_selector.item_selected.connect(func(idx: int) -> void:
		GameManager.selected_track = str(GameManager.available_tracks[idx]["path"])
	)
	_update_pity_label()


func _get_car_status_text(car: CarData) -> String:
	if GameManager.equipped_car == car:
		return "Equipado"
	elif GameManager.is_car_unlocked(car):
		return "Desbloqueado"
	return "Bloqueado"


func _get_pilot_status_text(pilot: PilotData) -> String:
	if GameManager.equipped_pilot == pilot:
		return "Equipado"
	elif GameManager.is_pilot_unlocked(pilot):
		return "Desbloqueado"
	return "Bloqueado"


func _get_rarity_name(rarity: int) -> String:
	match rarity:
		0: return "R"
		1: return "SR"
		2: return "SSR"
	return "R"


func _get_rarity_color(rarity: int) -> Color:
	match rarity:
		0: return Color(0.35, 0.68, 1.0, 1.0)
		1: return Color(0.75, 0.42, 1.0, 1.0)
		2: return Color(1.0, 0.82, 0.2, 1.0)
	return Color.WHITE


func _get_weapon_name(w: CarData.WeaponType) -> String:
	match w:
		CarData.WeaponType.FOAM_DART: return "Dardo de Espuma"
		CarData.WeaponType.SHOCKWAVE: return "Onda de Choque"
		CarData.WeaponType.BRICK_MINE: return "Mina de Bloco"
	return "Nenhuma"
