class_name HudPanel
extends Control

## Redesigned HUD matching `references/ui/RUD Game Design Style Guide Board.png`:
##   - Top-Left: Sculpted glossy Hearts + overlapping Sprout Leaf HP bar,
##               and `Lv. X` Shield Crest overlapping `#5BA8FF` Sky-Blue XP capsule bar.
##   - Top-Right: Dark translucent pill counters + warm parchment `[⚙ Options]` pill button.
##   - Bottom-Left: 3 Wooden-Gold framed loadout item slots (Sword, Hint Potion, Safety Shield).
##   - Bottom-Center: Warm cream RUD dialogue-style Objective card with floating wooden `"Rud"` tab.
##   - Top-Center: Pumpkin King boss capsule bar during boss encounters.

signal pause_requested()

const HEART_COUNT: int = 5

var _tex_heart_full: Texture2D
var _tex_heart_half: Texture2D
var _tex_heart_empty: Texture2D

var _heart_icons: Array[TextureRect] = []
var _leaf_bar: ProgressBar
var _hp_numeric_label: Label
var _lv_crest_label: Label
var _xp_bar: ProgressBar
var _xp_text_label: Label

var _bonk_pill_label: Label
var _hint_pill_label: Label
var _shield_pill_label: Label

var _slot_sword_badge: Label
var _slot_hint_badge: Label
var _slot_shield_badge: Label

var _goal_wrapper: Control
var _objective_label: Label

var _boss_wrapper: Control
var _boss_name_label: Label
var _boss_bar: ProgressBar
var _boss_hp_label: Label

var _telemetry_pill: PanelContainer
var _telemetry_label: Label
var _telemetry_base_text: String = ""
var _fps_refresh_accum: float = 0.0


func _ready() -> void:
	theme = UiThemeHelper.build_global_theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_tex_heart_full = UiThemeHelper.load_icon("heart_full.svg")
	_tex_heart_half = UiThemeHelper.load_icon("heart_half.svg")
	_tex_heart_empty = UiThemeHelper.load_icon("heart_empty.svg")
	_build_hud()


func update_player_vitals(hp: int, max_hp: int, state: UpgradeState) -> void:
	if _hp_numeric_label == null:
		return
	var safe_max: int = maxi(1, max_hp)
	var clamped_hp: int = clampi(hp, 0, safe_max)
	var hp_per_heart: float = float(safe_max) / float(HEART_COUNT)

	for i: int in range(HEART_COUNT):
		var low: float = float(i) * hp_per_heart
		var full: float = float(i + 1) * hp_per_heart
		var rect: TextureRect = _heart_icons[i]
		if float(clamped_hp) >= full - 0.01:
			rect.texture = _tex_heart_full
		elif float(clamped_hp) > low:
			rect.texture = _tex_heart_half
		else:
			rect.texture = _tex_heart_empty

	_leaf_bar.max_value = float(safe_max)
	_leaf_bar.value = float(clamped_hp)
	_hp_numeric_label.text = "%d / %d HP" % [clamped_hp, safe_max]

	if state != null:
		_lv_crest_label.text = "Lv.%d" % state.level
		_xp_bar.max_value = float(state.xp_per_level)
		_xp_bar.value = float(state.xp)
		_xp_text_label.text = "%d / %d XP" % [state.xp, state.xp_per_level]

		var dmg_pct: int = int(round(minf(state.damage_bonus_pct, UpgradeState.MAX_PCT_BONUS) * 100.0))
		_bonk_pill_label.text = "+%d%%" % dmg_pct
		_hint_pill_label.text = str(state.hint_charges)
		_shield_pill_label.text = str(state.mistake_shields)

		_slot_sword_badge.text = "+%d%%" % dmg_pct if dmg_pct > 0 else "J"
		_slot_hint_badge.text = "H:%d" % state.hint_charges
		_slot_shield_badge.text = "x%d" % state.mistake_shields


func set_objective(text: String) -> void:
	if _objective_label != null:
		_objective_label.text = text


func show_boss_bar(boss_name: String, hp: int, max_hp: int) -> void:
	if _boss_wrapper == null:
		return
	_boss_wrapper.visible = true
	if _goal_wrapper != null:
		_goal_wrapper.visible = false
	var safe_max: int = maxi(1, max_hp)
	var cur: int = clampi(hp, 0, safe_max)
	_boss_name_label.text = "%s" % boss_name
	_boss_bar.max_value = float(safe_max)
	_boss_bar.value = float(cur)
	_boss_hp_label.text = "%d / %d HP  •  Knowledge Combat" % [cur, safe_max]


func set_goal_banner_visible(show_banner: bool) -> void:
	if _goal_wrapper != null:
		_goal_wrapper.visible = show_banner and (_boss_wrapper == null or not _boss_wrapper.visible)


func hide_boss_bar() -> void:
	if _boss_wrapper != null:
		_boss_wrapper.visible = false
	if _goal_wrapper != null:
		_goal_wrapper.visible = true


func update_supervisor_telemetry(
	show_badge: bool,
	age_label: String,
	learn_tier: int,
	comb_tier: int,
	rolling_acc: int,
	window_count: int
) -> void:
	if _telemetry_pill == null or _telemetry_label == null:
		return
	_telemetry_pill.visible = show_badge
	if not show_badge:
		return
	var acc_txt: String = ("%d%% (%d/4)" % [rolling_acc, window_count]) if rolling_acc >= 0 else ("0/4 window")
	_telemetry_base_text = "[FYP Demo] %s  •  Learn Tier: %d/4  •  Combat Tier: %d/3  •  Acc: %s" % [
		age_label,
		learn_tier,
		comb_tier,
		acc_txt,
	]
	_refresh_telemetry_label_with_fps()


func _process(delta: float) -> void:
	if _telemetry_pill == null or not _telemetry_pill.visible or _telemetry_base_text.is_empty():
		return
	_fps_refresh_accum += delta
	if _fps_refresh_accum >= 0.25:
		_fps_refresh_accum = 0.0
		_refresh_telemetry_label_with_fps()


func _refresh_telemetry_label_with_fps() -> void:
	if _telemetry_label == null:
		return
	var fps: int = maxi(0, int(round(Engine.get_frames_per_second())))
	var frame_ms: float = (1000.0 / float(fps)) if fps > 0 else 0.0
	_telemetry_label.text = "%s  •  %d FPS (%.1f ms)" % [_telemetry_base_text, fps, frame_ms]


func _build_hud() -> void:
	_build_top_left_vitals()
	_build_top_right_pills_and_options()
	_build_bottom_left_item_slots()
	_build_bottom_center_rud_dialogue_goal()
	_build_top_center_boss_bar()


func _build_top_left_vitals() -> void:
	var tl_vbox: VBoxContainer = VBoxContainer.new()
	tl_vbox.position = Vector2(20.0, 16.0)
	tl_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl_vbox.add_theme_constant_override("separation", 10)
	add_child(tl_vbox)

	# Row 1: Sculpted Hearts + Overlapping Sprout Leaf Vitality Bar
	var row1: HBoxContainer = HBoxContainer.new()
	row1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row1.alignment = BoxContainer.ALIGNMENT_BEGIN
	row1.add_theme_constant_override("separation", 14)
	tl_vbox.add_child(row1)

	var hearts_row: HBoxContainer = HBoxContainer.new()
	hearts_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hearts_row.add_theme_constant_override("separation", 3)
	row1.add_child(hearts_row)

	for _i: int in range(HEART_COUNT):
		var h_icon: TextureRect = TextureRect.new()
		h_icon.texture = _tex_heart_full
		h_icon.custom_minimum_size = Vector2(36.0, 34.0)
		h_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		h_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		h_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hearts_row.add_child(h_icon)
		_heart_icons.append(h_icon)

	# Leaf Gauge Container (leaf emblem overlapping left end of green capsule bar)
	var leaf_gauge: Control = Control.new()
	leaf_gauge.custom_minimum_size = Vector2(170.0, 36.0)
	leaf_gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row1.add_child(leaf_gauge)

	_leaf_bar = ProgressBar.new()
	_leaf_bar.position = Vector2(18.0, 5.0)
	_leaf_bar.size = Vector2(150.0, 26.0)
	_leaf_bar.show_percentage = false
	_leaf_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiThemeHelper.style_progress_bar(_leaf_bar, "leaf")
	leaf_gauge.add_child(_leaf_bar)

	_hp_numeric_label = Label.new()
	_hp_numeric_label.text = "100 / 100 HP"
	_hp_numeric_label.position = Vector2(26.0, 5.0)
	_hp_numeric_label.size = Vector2(140.0, 26.0)
	_hp_numeric_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_numeric_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiThemeHelper.style_heading(_hp_numeric_label, 14, UiThemeHelper.COL_CREAM, true)
	leaf_gauge.add_child(_hp_numeric_label)

	var leaf_emblem: TextureRect = UiThemeHelper.make_icon_rect("icon_leaf.svg", Vector2(38.0, 38.0))
	leaf_emblem.position = Vector2(-2.0, -1.0)
	leaf_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	leaf_gauge.add_child(leaf_emblem)

	# Row 2: `Lv. X` Shield Crest overlapping `#5BA8FF` Sky-Blue XP Capsule Bar
	var xp_widget: Control = Control.new()
	xp_widget.custom_minimum_size = Vector2(290.0, 48.0)
	xp_widget.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl_vbox.add_child(xp_widget)

	_xp_bar = ProgressBar.new()
	_xp_bar.position = Vector2(30.0, 10.0)
	_xp_bar.size = Vector2(245.0, 28.0)
	_xp_bar.show_percentage = false
	_xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiThemeHelper.style_progress_bar(_xp_bar, "xp")
	xp_widget.add_child(_xp_bar)

	_xp_text_label = Label.new()
	_xp_text_label.text = "0 / 60 XP"
	_xp_text_label.position = Vector2(44.0, 10.0)
	_xp_text_label.size = Vector2(225.0, 28.0)
	_xp_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_xp_text_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiThemeHelper.style_heading(_xp_text_label, 15, UiThemeHelper.COL_CREAM, true)
	xp_widget.add_child(_xp_text_label)

	var crest_icon: TextureRect = UiThemeHelper.make_icon_rect("lv_crest.svg", Vector2(48.0, 50.0))
	crest_icon.position = Vector2(0.0, -1.0)
	crest_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	xp_widget.add_child(crest_icon)

	_lv_crest_label = Label.new()
	_lv_crest_label.text = "Lv.1"
	_lv_crest_label.position = Vector2(0.0, 1.0)
	_lv_crest_label.size = Vector2(48.0, 44.0)
	_lv_crest_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lv_crest_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiThemeHelper.style_heading(_lv_crest_label, 14, UiThemeHelper.COL_CREAM, true)
	xp_widget.add_child(_lv_crest_label)


func _build_top_right_pills_and_options() -> void:
	var tr_row: HBoxContainer = HBoxContainer.new()
	tr_row.anchor_left = 1.0
	tr_row.anchor_right = 1.0
	tr_row.offset_left = -460.0
	tr_row.offset_right = -20.0
	tr_row.offset_top = 16.0
	tr_row.alignment = BoxContainer.ALIGNMENT_END
	tr_row.add_theme_constant_override("separation", 10)
	add_child(tr_row)

	var bonk_pill: Dictionary = UiThemeHelper.make_dark_counter_pill("icon_sword.svg", "+0%")
	_bonk_pill_label = bonk_pill["label"] as Label
	tr_row.add_child(bonk_pill["pill"] as Control)

	var hint_pill: Dictionary = UiThemeHelper.make_dark_counter_pill("icon_gem.svg", "1")
	_hint_pill_label = hint_pill["label"] as Label
	tr_row.add_child(hint_pill["pill"] as Control)

	var shield_pill: Dictionary = UiThemeHelper.make_dark_counter_pill("icon_shield.svg", "0")
	_shield_pill_label = shield_pill["label"] as Label
	tr_row.add_child(shield_pill["pill"] as Control)

	var pause_btn: Button = Button.new()
	pause_btn.text = "Options"
	pause_btn.custom_minimum_size = Vector2(130.0, 42.0)
	pause_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiThemeHelper.style_button(pause_btn, UiThemeHelper.COL_CREAM, UiThemeHelper.COL_WOOD, "icon_gear.svg")
	pause_btn.pressed.connect(func() -> void: pause_requested.emit())
	tr_row.add_child(pause_btn)

	# Live Supervisor Telemetry Badge (`FR-13`) — visible only when Developer Debug Mode is ON
	_telemetry_pill = PanelContainer.new()
	_telemetry_pill.visible = false
	_telemetry_pill.anchor_left = 1.0
	_telemetry_pill.anchor_right = 1.0
	_telemetry_pill.offset_left = -495.0
	_telemetry_pill.offset_right = -20.0
	_telemetry_pill.offset_top = 64.0
	_telemetry_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tel_sb: StyleBoxFlat = StyleBoxFlat.new()
	tel_sb.bg_color = Color(0.14, 0.10, 0.06, 0.84)
	tel_sb.border_color = UiThemeHelper.COL_GOLD
	tel_sb.set_border_width_all(2)
	tel_sb.set_corner_radius_all(12)
	tel_sb.content_margin_left = 12.0
	tel_sb.content_margin_right = 12.0
	tel_sb.content_margin_top = 4.0
	tel_sb.content_margin_bottom = 4.0
	_telemetry_pill.add_theme_stylebox_override("panel", tel_sb)
	add_child(_telemetry_pill)

	_telemetry_label = Label.new()
	_telemetry_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiThemeHelper.style_body(_telemetry_label, 13, UiThemeHelper.COL_CREAM, true)
	_telemetry_pill.add_child(_telemetry_label)


func _build_bottom_left_item_slots() -> void:
	var slots_row: HBoxContainer = HBoxContainer.new()
	slots_row.anchor_top = 1.0
	slots_row.anchor_bottom = 1.0
	slots_row.offset_left = 20.0
	slots_row.offset_top = -84.0
	slots_row.offset_bottom = -20.0
	slots_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slots_row.add_theme_constant_override("separation", 10)
	add_child(slots_row)

	var s_sword: Dictionary = UiThemeHelper.make_wooden_item_slot("icon_sword.svg", "J")
	_slot_sword_badge = s_sword["badge"] as Label
	slots_row.add_child(s_sword["slot"] as Control)

	var s_hint: Dictionary = UiThemeHelper.make_wooden_item_slot("icon_gem.svg", "H:1")
	_slot_hint_badge = s_hint["badge"] as Label
	slots_row.add_child(s_hint["slot"] as Control)

	var s_shield: Dictionary = UiThemeHelper.make_wooden_item_slot("icon_shield.svg", "x0")
	_slot_shield_badge = s_shield["badge"] as Label
	slots_row.add_child(s_shield["slot"] as Control)


func _build_bottom_center_rud_dialogue_goal() -> void:
	# Mirrors the `"Rud — ...Wait, where's my sandwich?!"` dialogue box on the Style Guide!
	_goal_wrapper = Control.new()
	_goal_wrapper.anchor_left = 0.5
	_goal_wrapper.anchor_right = 0.5
	_goal_wrapper.anchor_top = 1.0
	_goal_wrapper.anchor_bottom = 1.0
	_goal_wrapper.offset_left = -265.0
	_goal_wrapper.offset_right = 295.0
	_goal_wrapper.offset_top = -104.0
	_goal_wrapper.offset_bottom = -18.0
	_goal_wrapper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_goal_wrapper)

	var speech_card: PanelContainer = PanelContainer.new()
	speech_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	speech_card.offset_top = 16.0
	speech_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speech_card.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style("cream", 22.0, 12.0))
	_goal_wrapper.add_child(speech_card)

	var msg_row: HBoxContainer = HBoxContainer.new()
	msg_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	msg_row.add_theme_constant_override("separation", 10)
	speech_card.add_child(msg_row)

	_objective_label = Label.new()
	_objective_label.text = "Explore Backyard (WASD, Space, Click/J to swing). Reach Pumpkin King's ring!"
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_objective_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiThemeHelper.style_body(_objective_label, 15, UiThemeHelper.COL_INK, true)
	msg_row.add_child(_objective_label)

	var caret: Label = Label.new()
	caret.text = "▼"
	caret.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	UiThemeHelper.style_heading(caret, 14, UiThemeHelper.COL_WOOD)
	msg_row.add_child(caret)

	# Floating wooden `"Rud"` speaker nameplate perched on top-left border
	var name_tab: PanelContainer = PanelContainer.new()
	name_tab.position = Vector2(22.0, 0.0)
	name_tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tab_sb: StyleBoxFlat = UiThemeHelper.make_panel_style("wood_tab", 18.0, 3.0)
	tab_sb.set_corner_radius_all(12)
	name_tab.add_theme_stylebox_override("panel", tab_sb)
	_goal_wrapper.add_child(name_tab)

	var name_lbl: Label = Label.new()
	name_lbl.text = "Rud"
	UiThemeHelper.style_heading(name_lbl, 16, UiThemeHelper.COL_CREAM)
	name_tab.add_child(name_lbl)

	# Kid-friendly Controls Hint Pill perched cleanly on top-right of RUD's dialogue box (`FR-11`)
	var ctrl_tab: PanelContainer = PanelContainer.new()
	ctrl_tab.position = Vector2(102.0, 1.0)
	ctrl_tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ctrl_sb: StyleBoxFlat = UiThemeHelper.make_panel_style("parchment", 12.0, 2.0)
	ctrl_sb.set_corner_radius_all(10)
	ctrl_tab.add_theme_stylebox_override("panel", ctrl_sb)
	_goal_wrapper.add_child(ctrl_tab)

	var ctrl_lbl: Label = Label.new()
	ctrl_lbl.text = "WASD/Arrows: Move  •  Space: Jump  •  Click/J: Bonk  •  Right-Drag/QE: Cam"
	UiThemeHelper.style_body(ctrl_lbl, 12, UiThemeHelper.COL_WOOD, true)
	ctrl_tab.add_child(ctrl_lbl)


func _build_top_center_boss_bar() -> void:
	_boss_wrapper = Control.new()
	_boss_wrapper.visible = false
	_boss_wrapper.anchor_left = 0.5
	_boss_wrapper.anchor_right = 0.5
	_boss_wrapper.offset_left = -220.0
	_boss_wrapper.offset_right = 220.0
	_boss_wrapper.offset_top = 12.0
	_boss_wrapper.offset_bottom = 90.0
	_boss_wrapper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_boss_wrapper)

	var boss_card: PanelContainer = PanelContainer.new()
	boss_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	boss_card.offset_top = 18.0
	boss_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_card.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style("cream", 16.0, 11.0))
	_boss_wrapper.add_child(boss_card)

	var bar_stack: Control = Control.new()
	bar_stack.custom_minimum_size = Vector2(400.0, 28.0)
	bar_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_card.add_child(bar_stack)

	_boss_bar = ProgressBar.new()
	_boss_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_boss_bar.show_percentage = false
	UiThemeHelper.style_progress_bar(_boss_bar, "pumpkin")
	bar_stack.add_child(_boss_bar)

	_boss_hp_label = Label.new()
	_boss_hp_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_boss_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiThemeHelper.style_heading(_boss_hp_label, 14, UiThemeHelper.COL_CREAM, true)
	bar_stack.add_child(_boss_hp_label)

	# Perched parchment ribbon header matching all other modal/card headers
	var boss_ribbon: PanelContainer = UiThemeHelper.make_ribbon_banner("Pumpkin King", "icon_sword.svg")
	boss_ribbon.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style("ribbon", 18.0, 3.0))
	boss_ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_name_label = boss_ribbon.get_meta("title_label") as Label
	UiThemeHelper.style_heading(_boss_name_label, 16, UiThemeHelper.COL_INK)
	var boss_ic: TextureRect = boss_ribbon.get_meta("icon_rect") as TextureRect
	if boss_ic != null:
		boss_ic.custom_minimum_size = Vector2(18.0, 18.0)
	_boss_wrapper.add_child(boss_ribbon)
