class_name MainMenuScene
extends Node3D

## Dedicated standalone 3D Scenic Main Menu (`res://scenes/main/main_menu.tscn`):
## Inspired by Meetlight (right-side wooden hanging signpost + bottom-left outlined title over live 3D cottage meadow)
## and Plants vs. Zombies (top-left hanging wooden welcome plaque).

const GAME_ROOT_SCENE: String = "res://scenes/main/game_root.tscn"

var save_service: SaveService
var save_payload: Dictionary = {}
var settings: GameSettings

var _camera: Camera3D
var _cam_base_pos: Vector3 = Vector3(0.55, 2.35, 9.4)
var _cam_clock: float = 0.0
var _customize_cam_active: bool = false
var _rud_holder: Node3D
var _rud_model: RudModel
var _menu_weapon: SwordWeapon

var _hud_layer: CanvasLayer
var _scenic_ui: Control
var _welcome_sub_label: Label
var _signpost_buttons: Array[Button] = []
var _sub_overlay: MainMenuOverlay
var _settings_overlay: PauseSettingsMenu
var _customize_overlay: CustomizePanel
var _report_overlay: LearningReportPanel


func _ready() -> void:
	InputMapSetup.ensure_actions()
	save_service = SaveService.new()
	save_payload = save_service.load_or_recover()
	settings = GameSettings.from_dict(save_payload.get("settings", {}) as Dictionary)
	var sfx: SfxService = SfxService.ensure_attached(self)
	sfx.apply_volumes(settings.master_volume, settings.sfx_volume)
	SceneLaunchState.selected_skin = settings.selected_skin
	SceneLaunchState.selected_weapon = settings.selected_weapon
	SceneLaunchState.using_cape_character = _skin_uses_cape(settings.selected_skin)

	_build_scenic_3d_diorama()
	_build_scenic_menu_ui()
	_refresh_welcome_sign()


func _process(delta: float) -> void:
	_cam_clock += delta
	if _camera != null:
		var target_pos: Vector3 = Vector3(0.85, 1.55, 6.2) if _customize_cam_active else _cam_base_pos
		var target_look: Vector3 = Vector3(0.35, 0.92, 2.55) if _customize_cam_active else Vector3(-1.0, 1.75, -1.2)
		if not settings.reduced_motion and not _customize_cam_active:
			target_pos += Vector3(sin(_cam_clock * 0.35) * 0.18, sin(_cam_clock * 0.55) * 0.07, 0.0)
		_camera.position = _camera.position.lerp(target_pos, clampf(delta * 6.0, 0.0, 1.0))
		_camera.look_at(target_look, Vector3.UP)
	if _rud_model != null:
		_rud_model.update_animation(delta, 0.0, true, 0.0)
	if _rud_holder != null:
		if _customize_cam_active and not settings.reduced_motion:
			_rud_holder.rotation.y += delta * 0.42
		else:
			_rud_holder.rotation.y = lerp_angle(_rud_holder.rotation.y, deg_to_rad(18.0), clampf(delta * 5.0, 0.0, 1.0))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if (_sub_overlay != null and _sub_overlay.visible) or (_customize_overlay != null and _customize_overlay.visible) or (_settings_overlay != null and _settings_overlay.visible) or (_report_overlay != null and _report_overlay.visible):
			_close_sub_panels()
			get_viewport().set_input_as_handled()


func open_sub_view(view_name: String) -> void:
	_customize_cam_active = false
	if _scenic_ui != null:
		_scenic_ui.visible = false
	var unlocked: Array = save_payload.get("unlocked_world_ids", ["chaotic_backyard"]) as Array
	var tier: int = int(save_payload.get("learning_tier", 1))
	_sub_overlay.open_menu(unlocked, tier, SceneLaunchState.using_cape_character)
	_sub_overlay.show_view(view_name)


func open_customize_panel() -> void:
	_customize_cam_active = true
	if _scenic_ui != null:
		_scenic_ui.visible = false
	save_payload = save_service.load_or_recover()
	var demo_unlock_all: bool = settings.debug_mode and settings.debug_unlock_all_cosmetics
	if _customize_overlay != null:
		_customize_overlay.open_with_loadout(settings.selected_skin, settings.selected_weapon, save_payload, demo_unlock_all)


func open_settings_panel() -> void:
	_customize_cam_active = false
	if _scenic_ui != null:
		_scenic_ui.visible = false
	_settings_overlay.open_with_settings(settings, settings.debug_damage_boost_pct)


func open_learning_report() -> void:
	_customize_cam_active = false
	if _scenic_ui != null:
		_scenic_ui.visible = false
	save_payload = save_service.load_or_recover()
	if _report_overlay != null:
		_report_overlay.open_with_payload(save_payload)


func _close_sub_panels() -> void:
	_customize_cam_active = false
	if _sub_overlay != null:
		_sub_overlay.close_menu()
	if _settings_overlay != null:
		_settings_overlay.close_menu()
	if _customize_overlay != null:
		_customize_overlay.close_panel()
	if _report_overlay != null:
		_report_overlay.close_panel()
	if _scenic_ui != null:
		_scenic_ui.visible = true
	_refresh_welcome_sign()
	if not _signpost_buttons.is_empty():
		_signpost_buttons[0].grab_focus()


static func _skin_uses_cape(skin_id: String) -> bool:
	return skin_id in ["adventurer", "jungle_leaf", "royal_gold"]


func _launch_world(world_id: String) -> void:
	SceneLaunchState.requested_world_id = world_id
	_persist_settings()
	if get_tree() != null:
		get_tree().change_scene_to_file(GAME_ROOT_SCENE)


func _persist_settings() -> void:
	save_payload["settings"] = settings.to_dict()
	save_service.save_atomic(save_payload)


func _refresh_welcome_sign() -> void:
	if _welcome_sub_label == null:
		return
	var unlocked: Array = save_payload.get("unlocked_world_ids", ["chaotic_backyard"]) as Array
	var tier: int = int(save_payload.get("learning_tier", 1))
	var outfit: String = "Adventurer Cape" if SceneLaunchState.using_cape_character else "Classic Mascot"
	_welcome_sub_label.text = "Worlds: %d / 6  •  Tier %d  •  %s" % [mini(6, unlocked.size()), tier, outfit]


# ==============================================================================
# 3D SCENIC BACKYARD TREEHOUSE MEADOW DIORAMA
# ==============================================================================

func _build_scenic_3d_diorama() -> void:
	var env_node: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#7EC4E8")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#FFF2D6")
	env.ambient_light_energy = 0.50
	env.fog_enabled = true
	env.fog_light_color = Color("#B7E0F2")
	env.fog_density = 0.0045
	env_node.environment = env
	add_child(env_node)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color("#FFF0C9")
	sun.light_energy = 0.90
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-34.0, 38.0, 0.0)
	add_child(sun)

	_camera = Camera3D.new()
	_camera.fov = 44.0
	_camera.position = _cam_base_pos
	add_child(_camera)
	_camera.look_at(Vector3(-1.0, 1.75, -1.2), Vector3.UP)

	# Lush sunlit rolling meadow floor
	var grass_mi: MeshInstance3D = MeshInstance3D.new()
	var gbox: BoxMesh = BoxMesh.new()
	gbox.size = Vector3(68.0, 1.0, 68.0)
	grass_mi.mesh = gbox
	grass_mi.material_override = _mat(Color("#69B34C"))
	grass_mi.position = Vector3(0.0, -0.5, -6.0)
	add_child(grass_mi)

	# Winding warm dirt path from cottage door toward foreground
	var path_mi: MeshInstance3D = MeshInstance3D.new()
	var pbox: BoxMesh = BoxMesh.new()
	pbox.size = Vector3(3.4, 0.04, 12.0)
	path_mi.mesh = pbox
	path_mi.material_override = _mat(Color("#9D7B56"))
	path_mi.position = Vector3(-1.4, 0.02, 2.2)
	path_mi.rotation_degrees.y = -14.0
	add_child(path_mi)

	for i: int in range(6):
		_place_prop("rock_1.glb", Vector3(-1.8 + float(i) * 0.25, 0.0, 5.4 - float(i) * 1.45), 0.36, float(i * 35))

	# Cozy RUD Wooden Cottage / Treehouse Landmark (Left-Center, echoing Meetlight & PvZ!)
	_build_cozy_cottage(Vector3(-3.8, 0.0, -3.2))

	# Live Animated RUD Hero waving/bouncing on the sunlit meadow path
	_rud_holder = Node3D.new()
	_rud_holder.position = Vector3(-0.75, 0.0, 2.7)
	_rud_holder.rotation_degrees.y = 198.0
	add_child(_rud_holder)
	_spawn_menu_rud_model()

	# Stylized Nature Pack Framing:
	# Big foreground hero oak tree on far-left edge (frames top-left welcome sign!)
	_place_prop("tree_3.glb", Vector3(-6.8, 0.0, 5.2), 1.05, 18.0)
	# Midground & background trees, bushes, stump, logs, flowers, and mountain horizon
	var scenery: Array[Array] = [
		["tree_2.glb", Vector3(-8.4, 0.0, -4.5), 0.92, -30.0],
		["tree_1.glb", Vector3(1.8, 0.0, -5.8), 0.82, 40.0],
		["tree_3.glb", Vector3(7.6, 0.0, -4.2), 0.95, -65.0],
		["tree_2.glb", Vector3(-1.4, 0.0, -10.5), 0.88, 110.0],
		["bush_1.glb", Vector3(-0.8, 0.0, -1.8), 0.85, 15.0],
		["bush_3.glb", Vector3(-6.2, 0.0, 0.8), 0.95, -25.0],
		["bush_2.glb", Vector3(3.2, 0.0, 1.4), 0.90, 45.0],
		["log_3.glb", Vector3(1.6, 0.0, 3.2), 0.85, 25.0],
		["log_1.glb", Vector3(-4.8, 0.0, 3.6), 0.65, -28.0],
		["plant_5.glb", Vector3(-2.6, 0.0, 4.4), 1.15, 20.0],
		["plant_2.glb", Vector3(0.9, 0.0, 4.8), 1.10, -40.0],
		["plant_3.glb", Vector3(-3.8, 0.0, 1.6), 1.10, 60.0],
		["plant_1.glb", Vector3(2.4, 0.0, -0.8), 1.05, -15.0],
		["grass_2.glb", Vector3(-1.9, 0.0, 5.8), 2.4, 10.0],
		["grass_2.glb", Vector3(0.4, 0.0, 5.5), 2.4, 75.0],
		["rock_2.glb", Vector3(3.4, 0.0, -3.5), 0.55, 22.0],
		["mounting_2.glb", Vector3(-12.0, -0.6, -24.0), 1.45, 12.0],
		["mounting_1.glb", Vector3(4.0, -0.6, -26.0), 1.55, -18.0],
		["mounting_3.glb", Vector3(20.0, -0.6, -23.0), 1.35, -35.0],
	]
	for s: Array in scenery:
		_place_prop(str(s[0]), s[1] as Vector3, float(s[2]), float(s[3]))


func _spawn_menu_rud_model() -> void:
	if _rud_holder == null:
		return
	for child: Node in _rud_holder.get_children():
		child.queue_free()
	var uses_cape: bool = _skin_uses_cape(settings.selected_skin)
	SceneLaunchState.using_cape_character = uses_cape
	var model_path: String = "res://scenes/player/rud_model.tscn" if uses_cape else "res://scenes/player/rud_classic_model.tscn"
	if ResourceLoader.exists(model_path):
		var packed: PackedScene = load(model_path) as PackedScene
		if packed != null:
			_rud_model = packed.instantiate() as RudModel
	if _rud_model == null:
		_rud_model = RudModel.new()
	_rud_model.scale = Vector3.ONE * 1.25
	_rud_holder.add_child(_rud_model)
	_rud_model.apply_skin_variant(settings.selected_skin)
	_rud_model.set_builtin_sword_visible(false)

	_menu_weapon = SwordWeapon.new()
	_menu_weapon.position = Vector3(0.64, 0.56, -0.25)
	_menu_weapon.scale = Vector3.ONE * 1.15
	_rud_holder.add_child(_menu_weapon)
	_menu_weapon.apply_weapon_preset(settings.selected_weapon)


func _build_cozy_cottage(origin: Vector3) -> void:
	var cottage: Node3D = Node3D.new()
	cottage.position = origin
	cottage.rotation_degrees.y = 18.0
	add_child(cottage)

	var mat_plaster: StandardMaterial3D = _mat(Color("#F0DFC2"))
	var mat_timber: StandardMaterial3D = _mat(Color("#6E4427"))
	var mat_roof: StandardMaterial3D = _mat(Color("#A85B2E"))
	var mat_stone: StandardMaterial3D = _mat(Color("#8E887E"))
	var mat_glow: StandardMaterial3D = StandardMaterial3D.new()
	mat_glow.albedo_color = Color("#FFE082")
	mat_glow.emission_enabled = true
	mat_glow.emission = Color("#F7C25A") * 0.75

	# Stone foundation + cream cottage walls
	_add_box(cottage, Vector3(0.0, 0.35, 0.0), Vector3(5.6, 0.7, 4.2), mat_stone)
	_add_box(cottage, Vector3(0.0, 1.75, 0.0), Vector3(5.3, 2.2, 3.9), mat_plaster)

	# Timber corner beams
	for sx: float in [-2.62, 2.62]:
		for sz: float in [-1.92, 1.92]:
			_add_box(cottage, Vector3(sx, 1.75, sz), Vector3(0.28, 2.35, 0.28), mat_timber)

	# Pitched wooden shingle roof (2 angled slabs)
	for side: float in [-1.0, 1.0]:
		var roof: MeshInstance3D = _add_box(cottage, Vector3(0.0, 3.55, side * 1.18), Vector3(6.2, 0.28, 2.95), mat_roof)
		roof.rotation_degrees.x = side * 34.0

	# Stone chimney
	_add_box(cottage, Vector3(1.5, 4.35, -0.6), Vector3(0.75, 1.8, 0.75), mat_stone)

	# Arched front wooden door & glowing warm windows
	_add_box(cottage, Vector3(0.25, 1.35, 1.98), Vector3(1.15, 1.75, 0.14), mat_timber)
	_add_box(cottage, Vector3(-1.55, 1.85, 1.98), Vector3(0.95, 0.85, 0.12), mat_glow)
	_add_box(cottage, Vector3(1.65, 1.85, 1.98), Vector3(0.85, 0.85, 0.12), mat_glow)


func _add_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _place_prop(file_name: String, pos: Vector3, uniform_scale: float, yaw_deg: float) -> void:
	var path: String = "res://assets/models/environment/" + file_name
	if not ResourceLoader.exists(path):
		return
	var packed: PackedScene = load(path) as PackedScene
	if packed == null:
		return
	var inst: Node3D = packed.instantiate() as Node3D
	inst.position = pos
	inst.scale = Vector3.ONE * uniform_scale
	inst.rotation_degrees.y = yaw_deg
	add_child(inst)


static func _mat(color: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.86
	return m


# ==============================================================================
# DIEGETIC SIGNPOST + HANGING WELCOME PLAQUE + OUTLINED TITLE LOGO UI
# ==============================================================================

func _build_scenic_menu_ui() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "MenuUILayer"
	add_child(_hud_layer)

	_scenic_ui = Control.new()
	_scenic_ui.name = "ScenicMenuRoot"
	_scenic_ui.theme = UiThemeHelper.build_global_theme()
	_scenic_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_layer.add_child(_scenic_ui)

	_build_top_left_hanging_welcome_sign()
	_build_bottom_left_title_logo()
	_build_right_wooden_signpost_menu()

	# Reuse MainMenuOverlay for Level Select & Monster Index sub-views
	var ov_path: String = "res://scenes/ui/main_menu_overlay.tscn"
	_sub_overlay = (load(ov_path) as PackedScene).instantiate() as MainMenuOverlay if ResourceLoader.exists(ov_path) else MainMenuOverlay.new()
	_sub_overlay.visible = false
	_hud_layer.add_child(_sub_overlay)
	_sub_overlay.play_world_requested.connect(_launch_world)
	# Override "Back to Menu" inside sub-views so it returns cleanly to the scenic 3D signpost page
	_rebind_sub_overlay_back_buttons()

	# Reuse PauseSettingsMenu for Settings
	var set_path: String = "res://scenes/ui/pause_settings_menu.tscn"
	_settings_overlay = (load(set_path) as PackedScene).instantiate() as PauseSettingsMenu if ResourceLoader.exists(set_path) else PauseSettingsMenu.new()
	_settings_overlay.visible = false
	_hud_layer.add_child(_settings_overlay)
	_settings_overlay.settings_changed.connect(func(updated: GameSettings) -> void:
		settings = updated
		SfxService.ensure_attached(self).apply_volumes(settings.master_volume, settings.sfx_volume)
		_persist_settings()
	)
	_settings_overlay.age_band_changed.connect(func(band_id: String) -> void:
		save_payload["learning_tier"] = GameSettings.get_base_tier_for_age_band(band_id)
		_persist_settings()
		_refresh_welcome_sign()
	)
	_settings_overlay.resume_requested.connect(_close_sub_panels)
	_settings_overlay.main_menu_requested.connect(_close_sub_panels)
	_settings_overlay.switch_character_requested.connect(func() -> void:
		SceneLaunchState.using_cape_character = not SceneLaunchState.using_cape_character
		_spawn_menu_rud_model()
		_close_sub_panels()
	)
	_settings_overlay.switch_map_requested.connect(func() -> void:
		open_sub_view("levels")
	)
	_settings_overlay.fresh_run_requested.connect(func() -> void:
		_launch_world("chaotic_backyard")
	)

	# Right-side Live 3D Customize RUD Panel
	var cust_path: String = "res://scenes/ui/customize_panel.tscn"
	_customize_overlay = (load(cust_path) as PackedScene).instantiate() as CustomizePanel if ResourceLoader.exists(cust_path) else CustomizePanel.new()
	_customize_overlay.visible = false
	_hud_layer.add_child(_customize_overlay)
	_customize_overlay.skin_selected.connect(func(skin_id: String) -> void:
		SfxService.trigger("chirp")
		settings.selected_skin = skin_id
		SceneLaunchState.selected_skin = skin_id
		_persist_settings()
		_spawn_menu_rud_model()
		if _rud_model != null:
			_rud_model.play_celebrate()
	)
	_customize_overlay.weapon_selected.connect(func(weapon_id: String) -> void:
		SfxService.trigger("swing")
		settings.selected_weapon = weapon_id
		SceneLaunchState.selected_weapon = weapon_id
		_persist_settings()
		if _menu_weapon != null:
			_menu_weapon.apply_weapon_preset(weapon_id)
			_menu_weapon.play_preview_swing()
		if _rud_model != null:
			_rud_model.play_attack()
	)
	_customize_overlay.play_requested.connect(func() -> void: _launch_world(SceneLaunchState.requested_world_id))
	_customize_overlay.back_requested.connect(_close_sub_panels)

	var rep_path: String = "res://scenes/ui/learning_report_panel.tscn"
	_report_overlay = (load(rep_path) as PackedScene).instantiate() as LearningReportPanel if ResourceLoader.exists(rep_path) else LearningReportPanel.new()
	_report_overlay.visible = false
	_hud_layer.add_child(_report_overlay)
	_report_overlay.back_requested.connect(_close_sub_panels)

	if not _signpost_buttons.is_empty():
		_signpost_buttons[0].grab_focus()


func _build_top_left_hanging_welcome_sign() -> void:
	# Hanging ropes from top-left tree canopy (inspired by PvZ welcome plank)
	for rx: float in [58.0, 294.0]:
		var rope: ColorRect = ColorRect.new()
		rope.color = Color("#3B2415")
		rope.position = Vector2(rx, 0.0)
		rope.size = Vector2(5.0, 34.0)
		_scenic_ui.add_child(rope)

	var plaque: PanelContainer = PanelContainer.new()
	plaque.position = Vector2(28.0, 28.0)
	plaque.custom_minimum_size = Vector2(305.0, 0.0)
	var sb: StyleBoxFlat = _wood_plank_style(Color("#7C4E2C"), Color("#3B2213"), 14)
	sb.content_margin_left = 18.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 12.0
	plaque.add_theme_stylebox_override("panel", sb)
	_scenic_ui.add_child(plaque)

	var pv: VBoxContainer = VBoxContainer.new()
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_theme_constant_override("separation", 2)
	plaque.add_child(pv)

	var greet: Label = Label.new()
	greet.text = "WELCOME BACK, RUD!"
	greet.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiThemeHelper.style_heading(greet, 18, UiThemeHelper.COL_LEAF, true)
	pv.add_child(greet)

	_welcome_sub_label = Label.new()
	_welcome_sub_label.text = "Worlds: 1 / 3  •  Tier 1  •  Classic Mascot"
	_welcome_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiThemeHelper.style_body(_welcome_sub_label, 13, UiThemeHelper.COL_CREAM, true)
	pv.add_child(_welcome_sub_label)

	# Second smaller PvZ-style hanging wooden sub-plank underneath Welcome Sign -> opens Learning Mastery Report (`FR-10`)!
	for rx2: float in [66.0, 286.0]:
		var chain2: ColorRect = ColorRect.new()
		chain2.color = Color("#3B2415")
		chain2.position = Vector2(rx2, 92.0)
		chain2.size = Vector2(4.0, 22.0)
		_scenic_ui.add_child(chain2)

	var report_btn: Button = Button.new()
	report_btn.text = "Learning Report (CSV)"
	report_btn.position = Vector2(40.0, 110.0)
	report_btn.size = Vector2(280.0, 40.0)
	_style_wooden_sign_button(report_btn, Color("#8C5024"), "icon_star.svg")
	report_btn.add_theme_font_size_override("font_size", 16)
	report_btn.pressed.connect(open_learning_report)
	_scenic_ui.add_child(report_btn)


func _build_bottom_left_title_logo() -> void:
	# Crisp floating title logo in bottom-left (inspired by Meetlight reference!)
	var box: VBoxContainer = VBoxContainer.new()
	box.anchor_left = 0.0
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_left = 36.0
	box.offset_top = -170.0
	box.offset_right = 560.0
	box.offset_bottom = -38.0
	box.add_theme_constant_override("separation", -4)
	_scenic_ui.add_child(box)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)

	var leaf: TextureRect = UiThemeHelper.make_icon_rect("icon_leaf.svg", Vector2(58.0, 58.0))
	leaf.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(leaf)

	var title: Label = Label.new()
	title.text = "RUD"
	UiThemeHelper.style_heading(title, 76, UiThemeHelper.COL_GOLD, true)
	title.add_theme_constant_override("outline_size", 11)
	row.add_child(title)

	var sub: Label = Label.new()
	sub.text = "The Knowledge Adventure"
	UiThemeHelper.style_heading(sub, 26, UiThemeHelper.COL_CREAM, true)
	sub.add_theme_constant_override("outline_size", 7)
	box.add_child(sub)


func _build_right_wooden_signpost_menu() -> void:
	# Sturdy vertical wooden signpost anchored on the right side (inspired by Meetlight!)
	var sign_root: Control = Control.new()
	sign_root.anchor_left = 1.0
	sign_root.anchor_right = 1.0
	sign_root.anchor_top = 0.0
	sign_root.anchor_bottom = 1.0
	sign_root.offset_left = -385.0
	sign_root.offset_right = -24.0
	_scenic_ui.add_child(sign_root)

	# Main vertical timber post
	var post: Panel = Panel.new()
	post.position = Vector2(288.0, 42.0)
	post.size = Vector2(54.0, 690.0)
	post.add_theme_stylebox_override("panel", _wood_plank_style(Color("#6A3D20"), Color("#2E1F14"), 10))
	sign_root.add_child(post)

	# Horizontal iron cross-rod across top of signpost
	var rod: Panel = Panel.new()
	rod.position = Vector2(12.0, 96.0)
	rod.size = Vector2(338.0, 14.0)
	rod.add_theme_stylebox_override("panel", _wood_plank_style(Color("#5E666E"), Color("#262A2E"), 6))
	sign_root.add_child(rod)

	# Iron strap bands wrapping the timber post
	for band_y: float in [84.0, 140.0, 216.0, 292.0, 368.0, 444.0, 520.0]:
		var band: Panel = Panel.new()
		band.position = Vector2(280.0, band_y)
		band.size = Vector2(70.0, 20.0)
		band.add_theme_stylebox_override("panel", _wood_plank_style(Color("#545C64"), Color("#22262A"), 5))
		sign_root.add_child(band)

	# 6 Hanging Wooden Signboard Buttons suspended down the left of the timber post
	var menu_specs: Array[Array] = [
		["Play", "icon_play.svg", Color("#BC6B22"), Callable(self, "_on_play_pressed")],
		["Level Select", "icon_leaf.svg", Color("#8C5024"), Callable(self, "_on_levels_pressed")],
		["Customize", "icon_star.svg", Color("#9B5B26"), Callable(self, "open_customize_panel")],
		["Monster Index", "icon_sword.svg", Color("#8C5024"), Callable(self, "_on_monsters_pressed")],
		["Settings", "icon_gear.svg", Color("#8C5024"), Callable(self, "open_settings_panel")],
		["Quit", "icon_cross.svg", Color("#713F1D"), Callable(self, "_on_quit_pressed")],
	]

	for i: int in range(menu_specs.size()):
		var spec: Array = menu_specs[i]
		var y_pos: float = 118.0 + float(i) * 78.0

		# Twin hanging iron chain links above each wooden plank
		for cx: float in [74.0, 212.0]:
			var chain: Panel = Panel.new()
			chain.position = Vector2(cx, y_pos - 18.0)
			chain.size = Vector2(10.0, 20.0)
			chain.add_theme_stylebox_override("panel", _wood_plank_style(Color("#69727A"), Color("#22262A"), 4))
			sign_root.add_child(chain)

		var btn: Button = Button.new()
		btn.text = str(spec[0])
		btn.position = Vector2(18.0, y_pos)
		btn.size = Vector2(264.0, 62.0)
		_style_wooden_sign_button(btn, spec[2] as Color, str(spec[1]))
		var cb: Callable = spec[3] as Callable
		btn.pressed.connect(cb)
		sign_root.add_child(btn)
		_signpost_buttons.append(btn)


func _style_wooden_sign_button(btn: Button, wood_col: Color, icon_file: String) -> void:
	var head_f: Font = UiThemeHelper.get_heading_font()
	if head_f != null:
		btn.add_theme_font_override("font", head_f)
	btn.add_theme_font_size_override("font_size", 24)
	btn.add_theme_color_override("font_color", UiThemeHelper.COL_CREAM)
	btn.add_theme_color_override("font_hover_color", UiThemeHelper.COL_GOLD)
	btn.add_theme_color_override("font_focus_color", UiThemeHelper.COL_GOLD)
	btn.add_theme_color_override("font_pressed_color", UiThemeHelper.COL_CREAM)
	btn.add_theme_color_override("font_outline_color", UiThemeHelper.COL_INK)
	btn.add_theme_constant_override("outline_size", 5)

	btn.add_theme_stylebox_override("normal", _wood_plank_style(wood_col, Color("#3B2213"), 14))
	btn.add_theme_stylebox_override("hover", _wood_plank_style(wood_col.lightened(0.14), UiThemeHelper.COL_GOLD, 14))
	btn.add_theme_stylebox_override("focus", _wood_plank_style(wood_col.lightened(0.10), UiThemeHelper.COL_GOLD, 14))
	btn.add_theme_stylebox_override("pressed", _wood_plank_style(wood_col.darkened(0.12), Color("#2E1F14"), 14))

	var ic: Texture2D = UiThemeHelper.load_icon(icon_file)
	if ic != null:
		btn.icon = ic
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 26)
		btn.add_theme_constant_override("h_separation", 10)


static func _wood_plank_style(bg: Color, border: Color, radius: int) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 4
	sb.border_width_right = 4
	sb.border_width_top = 4
	sb.border_width_bottom = 7
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.10, 0.05, 0.02, 0.35)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0.0, 3.0)
	sb.content_margin_left = 18.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 10.0
	return sb


func _rebind_sub_overlay_back_buttons() -> void:
	for node: Node in _sub_overlay.find_children("*", "Button", true, false):
		var b: Button = node as Button
		if b != null and b.text == "Back to Menu":
			for conn: Dictionary in b.pressed.get_connections():
				b.pressed.disconnect(conn["callable"] as Callable)
			b.pressed.connect(_close_sub_panels)


func _on_play_pressed() -> void:
	_launch_world("chaotic_backyard")


func _on_levels_pressed() -> void:
	open_sub_view("levels")


func _on_monsters_pressed() -> void:
	open_sub_view("monsters")


func _on_quit_pressed() -> void:
	_persist_settings()
	if DisplayServer.get_name() != "headless":
		get_tree().quit()
