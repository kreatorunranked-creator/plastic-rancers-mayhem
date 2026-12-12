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

@onready var btn_banner_featured: Button = $MarginContainer/VBox/MainContent/SidePanel/GachaTab/BannerSwitch/BtnBannerFeatured
@onready var btn_banner_cars: Button = $MarginContainer/VBox/MainContent/SidePanel/GachaTab/BannerSwitch/BtnBannerCars
@onready var btn_banner_pilots: Button = $MarginContainer/VBox/MainContent/SidePanel/GachaTab/BannerSwitch/BtnBannerPilots
@onready var banner_card: PanelContainer = $MarginContainer/VBox/MainContent/SidePanel/GachaTab/BannerCard
@onready var banner_title: Label = $MarginContainer/VBox/MainContent/SidePanel/GachaTab/BannerCard/VBox/BannerTitle
@onready var banner_theme: Label = $MarginContainer/VBox/MainContent/SidePanel/GachaTab/BannerCard/VBox/BannerTheme
@onready var featured_label: Label = $MarginContainer/VBox/MainContent/SidePanel/GachaTab/BannerCard/VBox/FeaturedLabel
@onready var pool_label: Label = $MarginContainer/VBox/MainContent/SidePanel/GachaTab/BannerCard/VBox/PoolLabel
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
var _preview_nodes: Array[Node3D] = []
var _preview_key: String = ""
var _current_tab: int = 0
var _banner_mode: String = "both"
var _gacha_mode_pilots: bool = false
var _banners: Array[Dictionary] = []
var _active_banner: int = 0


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
	btn_banner_featured.pressed.connect(func() -> void: _set_banner(0))
	btn_banner_cars.pressed.connect(func() -> void: _set_banner(1))
	btn_banner_pilots.pressed.connect(func() -> void: _set_banner(2))
	btn_pull_1.pressed.connect(func() -> void: _do_gacha(1))
	btn_pull_5.pressed.connect(func() -> void: _do_gacha(10))
	btn_close_popup.pressed.connect(func() -> void: gacha_popup.visible = false)
	btn_start_race.pressed.connect(func() -> void:
		get_tree().change_scene_to_file(GameManager.selected_track)
	)
	_setup_track_selector()

	_selected_car = GameManager.equipped_car
	_selected_pilot = GameManager.equipped_pilot
	_build_banners()
	_set_banner(0)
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
	_current_tab = idx
	garage_tab.visible = idx == 0
	pilots_tab.visible = idx == 1
	gacha_tab.visible = idx == 2
	_refresh_preview()


func _refresh_preview() -> void:
	if _current_tab == 1:
		_update_pilot_preview(_selected_pilot)
	elif _current_tab == 2:
		_update_banner_preview()
	elif _current_tab == 0:
		_update_3d_preview(_selected_car)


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

	if _current_tab == 0:
		_update_3d_preview(car)


func _update_3d_preview(car: CarData) -> void:
	if car == null:
		return
	var key: String = "car|%s" % car.resource_path
	if key == _preview_key:
		return
	_clear_preview()
	var toy: ToyCar = _make_car_preview(car)
	toy.position = Vector3(0, 0.0, 0)
	_add_preview(toy)
	_preview_key = key


func _update_pilot_preview(pilot: PilotData) -> void:
	if pilot == null:
		return
	var key: String = "pilot|%s" % pilot.resource_path
	if key == _preview_key:
		return
	_clear_preview()
	var figure: Node3D = _build_pilot_figure(pilot)
	figure.position = Vector3(0, 0.14, 0)
	_add_preview(figure)
	_preview_key = key


func _make_car_preview(car: CarData) -> ToyCar:
	var toy: ToyCar = TOY_CAR_SCENE.instantiate() as ToyCar
	toy.car_data = car
	toy.pilot_data = GameManager.equipped_pilot
	toy.is_showcase = true
	return toy


func _add_preview(node: Node3D) -> void:
	turntable.add_child(node)
	_preview_nodes.append(node)


func _clear_preview() -> void:
	for node: Node3D in _preview_nodes:
		if is_instance_valid(node):
			if node.get_parent() == turntable:
				turntable.remove_child(node)
			node.queue_free()
	_preview_nodes.clear()
	_preview_key = ""


func _build_pilot_figure(pilot: PilotData) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "PilotPreview"
	root.scale = Vector3(0.9, 0.9, 0.9)

	var suit: StandardMaterial3D = _plastic_mat(pilot.visor_color, 0.22)
	var helmet: StandardMaterial3D = _plastic_mat(pilot.helmet_color, 0.1)
	var dark: StandardMaterial3D = _plastic_mat(Color(0.14, 0.15, 0.2, 1.0), 0.4)
	var glass: StandardMaterial3D = _plastic_mat(pilot.helmet_color.darkened(0.72), 0.06)
	glass.emission_enabled = true
	glass.emission = pilot.visor_color.darkened(0.2)
	glass.emission_energy_multiplier = 0.5

	_add_cylinder(root, 0.95, 0.08, Vector3(0, -0.12, 0), dark)
	_add_box(root, Vector3(0.34, 0.16, 0.46), Vector3(-0.18, 0.1, 0.02), dark)
	_add_box(root, Vector3(0.34, 0.16, 0.46), Vector3(0.18, 0.1, 0.02), dark)
	_add_box(root, Vector3(0.28, 0.5, 0.32), Vector3(-0.18, 0.42, 0), dark)
	_add_box(root, Vector3(0.28, 0.5, 0.32), Vector3(0.18, 0.42, 0), dark)
	_add_box(root, Vector3(0.78, 0.7, 0.5), Vector3(0, 1.0, 0), suit)
	_add_box(root, Vector3(0.8, 0.12, 0.52), Vector3(0, 0.68, 0), dark)
	_add_box(root, Vector3(0.26, 0.26, 0.06), Vector3(0, 1.06, 0.27), helmet)

	var arm_left: MeshInstance3D = _add_box(root, Vector3(0.2, 0.58, 0.26), Vector3(-0.5, 0.98, 0), suit)
	arm_left.rotation.z = 0.16
	var arm_right: MeshInstance3D = _add_box(root, Vector3(0.2, 0.58, 0.26), Vector3(0.5, 0.98, 0), suit)
	arm_right.rotation.z = -0.16
	_add_sphere(root, 0.13, Vector3(-0.55, 0.66, 0), dark)
	_add_sphere(root, 0.13, Vector3(0.55, 0.66, 0), dark)

	_add_sphere(root, 0.38, Vector3(0, 1.6, 0), helmet)
	_add_box(root, Vector3(0.46, 0.17, 0.14), Vector3(0, 1.62, 0.33), glass)
	_add_box(root, Vector3(0.08, 0.2, 0.5), Vector3(0, 1.98, 0), helmet)

	return root


func _plastic_mat(color: Color, roughness: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = 0.1
	mat.clearcoat_enabled = true
	mat.clearcoat = 0.8
	mat.clearcoat_roughness = 0.08
	return mat


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	box.material = mat
	mesh_inst.mesh = box
	mesh_inst.position = pos
	parent.add_child(mesh_inst)
	return mesh_inst


func _add_sphere(parent: Node3D, radius: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = radius
	sph.height = radius * 2.0
	sph.material = mat
	mesh_inst.mesh = sph
	mesh_inst.position = pos
	parent.add_child(mesh_inst)
	return mesh_inst


func _add_cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.material = mat
	mesh_inst.mesh = cyl
	mesh_inst.position = pos
	parent.add_child(mesh_inst)
	return mesh_inst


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

	if _current_tab == 1:
		_update_pilot_preview(pilot)


func _on_equip_pilot_pressed() -> void:
	if _selected_pilot != null:
		GameManager.equip_pilot(_selected_pilot)
		AudioManager.play("equip", 0.05, -2.0)
		_pulse_control(btn_equip_pilot)
		_refresh_pilot_list()
		_select_pilot(_selected_pilot)
		_refresh_preview()
		_update_equipped_summary()


func _build_banners() -> void:
	_banners = [
		{
			"name": "Destaque SSR",
			"theme": "Lendas da Garagem",
			"mode": "both",
			"car": _find_car("Brick Tank"),
			"pilot": _find_pilot("Commander Apex"),
			"pool": "Brick Tank [SSR] + Commander Apex [SSR]",
		},
		{
			"name": "Carros em Destaque",
			"theme": "Maquinas de Brinquedo",
			"mode": "car",
			"car": _find_car("Brick Tank"),
			"pool": "Brick Tank [SSR] + carros da Serie 1",
		},
		{
			"name": "Pilotos Serie 1",
			"theme": "Herois da Pista",
			"mode": "pilot",
			"pilot": _find_pilot("Commander Apex"),
			"pool": "Commander Apex [SSR] + pilotos da Serie 1",
		},
	]


func _find_pilot(pilot_name: String) -> PilotData:
	for pilot: PilotData in GameManager.all_pilots:
		if pilot.pilot_name == pilot_name:
			return pilot
	return GameManager.all_pilots[0] if not GameManager.all_pilots.is_empty() else null


func _find_car(car_name: String) -> CarData:
	for car: CarData in GameManager.all_cars:
		if car.car_name == car_name:
			return car
	return GameManager.all_cars[0] if not GameManager.all_cars.is_empty() else null


func _set_banner(idx: int) -> void:
	if _banners.is_empty():
		return
	_active_banner = clampi(idx, 0, _banners.size() - 1)
	var banner: Dictionary = _banners[_active_banner]
	_banner_mode = str(banner.get("mode", "car"))
	_gacha_mode_pilots = _banner_mode == "pilot"

	banner_title.text = str(banner["name"])
	banner_theme.text = str(banner["theme"])
	pool_label.text = "Pool: %s" % str(banner.get("pool", "-"))

	var names: PackedStringArray = PackedStringArray()
	var best_rarity: int = -1
	var car: CarData = banner.get("car") as CarData
	if car != null:
		names.append("%s [%s]" % [car.car_name, _get_rarity_name(car.rarity)])
		best_rarity = maxi(best_rarity, int(car.rarity))
	var pilot: PilotData = banner.get("pilot") as PilotData
	if pilot != null:
		names.append("%s [%s]" % [pilot.pilot_name, _get_rarity_name(pilot.rarity)])
		best_rarity = maxi(best_rarity, int(pilot.rarity))

	featured_label.text = "Destaque: %s" % ", ".join(names)
	if best_rarity >= 0:
		featured_label.modulate = _get_rarity_color(best_rarity)
		_apply_banner_card_style(best_rarity)

	_update_pity_label()
	_update_banner_buttons()
	if _current_tab == 2:
		_update_banner_preview()


func _apply_banner_card_style(rarity: int) -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.08, 0.11, 0.92)
	style.border_width_left = 4
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = _get_rarity_color(rarity)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_right = 8
	style.corner_radius_bottom_left = 8
	style.content_margin_left = 12.0
	style.content_margin_top = 10.0
	style.content_margin_right = 12.0
	style.content_margin_bottom = 10.0
	banner_card.add_theme_stylebox_override("panel", style)


func _update_banner_buttons() -> void:
	var buttons: Array[Button] = [btn_banner_featured, btn_banner_cars, btn_banner_pilots]
	for i: int in buttons.size():
		buttons[i].modulate = Color(1.0, 0.82, 0.25, 1.0) if i == _active_banner else Color(0.8, 0.85, 0.95, 1.0)


func _update_banner_preview() -> void:
	if _banners.is_empty():
		return
	var banner: Dictionary = _banners[_active_banner]
	var car: CarData = banner.get("car") as CarData
	var pilot: PilotData = banner.get("pilot") as PilotData
	if car != null and pilot != null:
		_show_banner_combo(car, pilot)
	elif car != null:
		_update_3d_preview(car)
	elif pilot != null:
		_update_pilot_preview(pilot)


func _show_banner_combo(car: CarData, pilot: PilotData) -> void:
	var key: String = "combo|%s|%s" % [car.resource_path, pilot.resource_path]
	if key == _preview_key:
		return
	_clear_preview()
	var toy: ToyCar = _make_car_preview(car)
	toy.position = Vector3(-0.9, 0.0, -0.1)
	_add_preview(toy)
	var figure: Node3D = _build_pilot_figure(pilot)
	figure.scale = Vector3(0.5, 0.5, 0.5)
	figure.position = Vector3(1.25, 0.08, 0.2)
	_add_preview(figure)
	_preview_key = key


func _update_pity_label() -> void:
	if _banner_mode == "both":
		pity_label.text = "Pity SSR: Carros %d/%d | Pilotos %d/%d" % [
			GameManager.car_pity, GameManager.PITY_MAX,
			GameManager.pilot_pity, GameManager.PITY_MAX
		]
		return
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
	var results: Array[Dictionary] = []
	if _banner_mode == "both":
		if GameManager.coins < amount * 150:
			return
		var car_pulls: int = int(ceil(float(amount) / 2.0))
		results.append_array(GameManager.pull_car_gacha(car_pulls))
		results.append_array(GameManager.pull_pilot_gacha(amount - car_pulls))
	elif _gacha_mode_pilots:
		results = GameManager.pull_pilot_gacha(amount)
	else:
		results = GameManager.pull_car_gacha(amount)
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
		var pilot_result: PilotData = item.get("pilot") as PilotData
		if pilot_result != null:
			rarity = int(pilot_result.rarity)
			item_name = pilot_result.pilot_name
		else:
			var car_result: CarData = item.get("car") as CarData
			rarity = int(car_result.rarity)
			item_name = car_result.car_name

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
