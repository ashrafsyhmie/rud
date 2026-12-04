class_name PauseSettingsMenu
extends Control

## Style-Guide Options Menu with expandable Developer Debug Sandbox column:
##   - Left Column : Untimed Mode, Reduced Motion, Debug Mode toggle, Master Volume,
##                   Swap RUD, Switch Map, Fresh Run, and Play/Resume.
##   - Right Column (when Debug Mode is ON): Enemy AI toggle, God Mode toggle,
##                   Base Damage slider (5..120), Damage Boost % slider (0%..150%),
##                   and instant Debug Actions (+1 Level, Heal+Gear, Boss Warp).

signal settings_changed(settings: GameSettings)
signal resume_requested()
signal fresh_run_requested()
signal main_menu_requested()
signal switch_map_requested()
signal switch_character_requested()
signal debug_action_requested(action_id: String)
signal age_band_changed(age_band_id: String)

var _wrapper: Control
var _debug_panel: PanelContainer

var _untimed_check: CheckButton
var _reduced_motion_check: CheckButton
var _debug_mode_check: CheckButton
var _volume_slider: HSlider
var _volume_label: Label
var _sfx_slider: HSlider
var _sfx_label: Label
var _age_band_buttons: Dictionary = {}

var _ai_check: CheckButton
var _god_check: CheckButton
var _unlock_cosmetics_check: CheckButton
var _base_dmg_slider: HSlider
var _base_dmg_label: Label
var _boost_slider: HSlider
var _boost_label: Label

var _settings: GameSettings


func _ready() -> void:
	theme = UiThemeHelper.build_global_theme()
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_menu()


func open_with_settings(settings: GameSettings, current_boost_pct: float = -1.0) -> void:
	_settings = settings
	if current_boost_pct >= 0.0:
		_settings.debug_damage_boost_pct = clampf(current_boost_pct, 0.0, UpgradeState.MAX_PCT_BONUS)

	_untimed_check.set_pressed_no_signal(settings.untimed_mode)
	_reduced_motion_check.set_pressed_no_signal(settings.reduced_motion)
	_debug_mode_check.set_pressed_no_signal(settings.debug_mode)
	_volume_slider.set_value_no_signal(settings.master_volume * 100.0)
	_volume_label.text = "Master Volume: %d%%" % int(round(settings.master_volume * 100.0))
	_sfx_slider.set_value_no_signal(settings.sfx_volume * 100.0)
	_sfx_label.text = "Sound Effects (SFX): %d%%" % int(round(settings.sfx_volume * 100.0))

	_ai_check.set_pressed_no_signal(settings.enemy_ai_enabled)
	_god_check.set_pressed_no_signal(settings.god_mode)
	if _unlock_cosmetics_check != null:
		_unlock_cosmetics_check.set_pressed_no_signal(settings.debug_unlock_all_cosmetics)
	_refresh_age_band_highlights(settings.learner_age_band)
	_base_dmg_slider.set_value_no_signal(float(settings.custom_base_damage))
	_base_dmg_label.text = "Base Damage (Sword & Math): %d" % settings.custom_base_damage
	var boost_int: int = int(round(settings.debug_damage_boost_pct * 100.0))
	_boost_slider.set_value_no_signal(float(boost_int))
	_boost_label.text = "Damage Boost %%: +%d%% (Total %d DMG)" % [
		boost_int,
		UpgradeState.compute_capped_value(settings.custom_base_damage, settings.debug_damage_boost_pct)
	]

	_sync_panel_width(settings.debug_mode)
	visible = true
	_untimed_check.grab_focus()


func close_menu() -> void:
	visible = false


func _sync_panel_width(show_debug: bool) -> void:
	if _debug_panel != null:
		_debug_panel.visible = show_debug
	if _wrapper != null:
		var half_w: float = 478.0 if show_debug else 270.0
		_wrapper.offset_left = -half_w
		_wrapper.offset_right = half_w
		_wrapper.offset_top = -302.0
		_wrapper.offset_bottom = 306.0


func _emit_updated() -> void:
	if _settings == null:
		return
	_settings.untimed_mode = _untimed_check.button_pressed
	_settings.reduced_motion = _reduced_motion_check.button_pressed
	_settings.debug_mode = _debug_mode_check.button_pressed
	_settings.master_volume = clampf(float(_volume_slider.value) / 100.0, 0.0, 1.0)
	_volume_label.text = "Master Volume: %d%%" % int(round(_settings.master_volume * 100.0))
	_settings.sfx_volume = clampf(float(_sfx_slider.value) / 100.0, 0.0, 1.0)
	_sfx_label.text = "Sound Effects (SFX): %d%%" % int(round(_settings.sfx_volume * 100.0))

	_settings.enemy_ai_enabled = _ai_check.button_pressed
	_settings.god_mode = _god_check.button_pressed
	if _unlock_cosmetics_check != null:
		_settings.debug_unlock_all_cosmetics = _unlock_cosmetics_check.button_pressed
	_settings.custom_base_damage = clampi(int(round(_base_dmg_slider.value)), 5, 120)
	_settings.debug_damage_boost_pct = clampf(float(_boost_slider.value) / 100.0, 0.0, UpgradeState.MAX_PCT_BONUS)

	_base_dmg_label.text = "Base Damage (Sword & Math): %d" % _settings.custom_base_damage
	var boost_int: int = int(round(_settings.debug_damage_boost_pct * 100.0))
	_boost_label.text = "Damage Boost %%: +%d%% (Total %d DMG)" % [
		boost_int,
		UpgradeState.compute_capped_value(_settings.custom_base_damage, _settings.debug_damage_boost_pct)
	]

	_sync_panel_width(_settings.debug_mode)

	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, _settings.master_volume <= 0.01)
		if _settings.master_volume > 0.01:
			AudioServer.set_bus_volume_db(master_idx, linear_to_db(_settings.master_volume))

	settings_changed.emit(_settings)


func _build_menu() -> void:
	var dimmer: ColorRect = ColorRect.new()
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.10, 0.07, 0.04, 0.66)
	add_child(dimmer)

	_wrapper = Control.new()
	_wrapper.anchor_left = 0.5
	_wrapper.anchor_right = 0.5
	_wrapper.anchor_top = 0.5
	_wrapper.anchor_bottom = 0.5
	_wrapper.offset_left = -270.0
	_wrapper.offset_right = 270.0
	_wrapper.offset_top = -244.0
	_wrapper.offset_bottom = 250.0
	add_child(_wrapper)

	var card: PanelContainer = PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.offset_top = 18.0
	card.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style("cream", 22.0, 16.0))
	_wrapper.add_child(card)

	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	card.add_child(columns)

	# ---------------- LEFT COLUMN: GENERAL & ACCESSIBILITY ----------------
	var left_vbox: VBoxContainer = VBoxContainer.new()
	left_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vbox.custom_minimum_size = Vector2(420.0, 0.0)
	left_vbox.add_theme_constant_override("separation", 9)
	columns.add_child(left_vbox)

	var top_pad: Control = Control.new()
	top_pad.custom_minimum_size = Vector2(0.0, 6.0)
	left_vbox.add_child(top_pad)

	var age_lbl: Label = Label.new()
	age_lbl.text = "Learner Age Band (Sets Starting Tier — Adapts Automatically):"
	UiThemeHelper.style_body(age_lbl, 14, UiThemeHelper.COL_INK, true)
	left_vbox.add_child(age_lbl)

	var age_row: HBoxContainer = HBoxContainer.new()
	age_row.add_theme_constant_override("separation", 8)
	left_vbox.add_child(age_row)

	for ab_spec: Array in [
		["ages_5_7", "5-7 yrs (T1)"],
		["ages_8_9", "8-9 yrs (T2)"],
		["ages_10_12", "10-12 yrs (T3)"],
	]:
		var band_id: String = str(ab_spec[0])
		var ab_btn: Button = Button.new()
		ab_btn.text = str(ab_spec[1])
		ab_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ab_btn.custom_minimum_size = Vector2(0.0, 38.0)
		UiThemeHelper.style_button(ab_btn, UiThemeHelper.COL_PARCHMENT, UiThemeHelper.COL_WOOD)
		ab_btn.add_theme_font_size_override("font_size", 14)
		ab_btn.pressed.connect(func() -> void: _select_age_band(band_id))
		age_row.add_child(ab_btn)
		_age_band_buttons[band_id] = ab_btn

	_untimed_check = CheckButton.new()
	_untimed_check.text = "Untimed Challenges (No Time Cards)"
	UiThemeHelper.style_checkbox(_untimed_check)
	_untimed_check.toggled.connect(func(_v: bool) -> void: _emit_updated())
	left_vbox.add_child(_untimed_check)

	_reduced_motion_check = CheckButton.new()
	_reduced_motion_check.text = "Reduced Motion (Calmer Animations)"
	UiThemeHelper.style_checkbox(_reduced_motion_check)
	_reduced_motion_check.toggled.connect(func(_v: bool) -> void: _emit_updated())
	left_vbox.add_child(_reduced_motion_check)

	_debug_mode_check = CheckButton.new()
	_debug_mode_check.text = "Developer Debug Mode (AI / DMG / Boost)"
	UiThemeHelper.style_checkbox(_debug_mode_check)
	_debug_mode_check.toggled.connect(func(_v: bool) -> void: _emit_updated())
	left_vbox.add_child(_debug_mode_check)

	_volume_label = Label.new()
	_volume_label.text = "Master Volume: 85%"
	UiThemeHelper.style_body(_volume_label, 15, UiThemeHelper.COL_INK, true)
	left_vbox.add_child(_volume_label)

	_volume_slider = HSlider.new()
	_volume_slider.min_value = 0.0
	_volume_slider.max_value = 100.0
	_volume_slider.step = 5.0
	_volume_slider.value = 85.0
	_volume_slider.custom_minimum_size = Vector2(0.0, 26.0)
	UiThemeHelper.style_slider(_volume_slider)
	_volume_slider.value_changed.connect(func(_v: float) -> void: _emit_updated())
	left_vbox.add_child(_volume_slider)

	_sfx_label = Label.new()
	_sfx_label.text = "Sound Effects (SFX): 85%"
	UiThemeHelper.style_body(_sfx_label, 15, UiThemeHelper.COL_INK, true)
	left_vbox.add_child(_sfx_label)

	_sfx_slider = HSlider.new()
	_sfx_slider.min_value = 0.0
	_sfx_slider.max_value = 100.0
	_sfx_slider.step = 5.0
	_sfx_slider.value = 85.0
	_sfx_slider.custom_minimum_size = Vector2(0.0, 26.0)
	UiThemeHelper.style_slider(_sfx_slider)
	_sfx_slider.value_changed.connect(func(_v: float) -> void: _emit_updated())
	left_vbox.add_child(_sfx_slider)

	var left_spacer: Control = Control.new()
	left_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vbox.add_child(left_spacer)

	left_vbox.add_child(UiThemeHelper.make_divider())

	var swap_row: HBoxContainer = HBoxContainer.new()
	swap_row.add_theme_constant_override("separation", 8)
	left_vbox.add_child(swap_row)

	var char_btn: Button = Button.new()
	char_btn.text = "Swap RUD"
	char_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	char_btn.custom_minimum_size = Vector2(0.0, 44.0)
	UiThemeHelper.style_button(char_btn, UiThemeHelper.COL_CREAM, UiThemeHelper.COL_WOOD, "icon_star.svg")
	char_btn.add_theme_font_size_override("font_size", 15)
	char_btn.pressed.connect(func() -> void:
		visible = false
		switch_character_requested.emit()
	)
	swap_row.add_child(char_btn)

	var switch_btn: Button = Button.new()
	switch_btn.text = "Switch Map"
	switch_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	switch_btn.custom_minimum_size = Vector2(0.0, 44.0)
	UiThemeHelper.style_button(switch_btn, UiThemeHelper.COL_CREAM, UiThemeHelper.COL_WOOD, "icon_leaf.svg")
	switch_btn.add_theme_font_size_override("font_size", 15)
	switch_btn.pressed.connect(func() -> void:
		visible = false
		switch_map_requested.emit()
	)
	swap_row.add_child(switch_btn)

	var menu_btn: Button = Button.new()
	menu_btn.text = "Menu"
	menu_btn.custom_minimum_size = Vector2(106.0, 44.0)
	UiThemeHelper.style_button(menu_btn, UiThemeHelper.COL_CREAM, UiThemeHelper.COL_WOOD, "icon_back.svg")
	menu_btn.add_theme_font_size_override("font_size", 15)
	menu_btn.pressed.connect(func() -> void:
		visible = false
		main_menu_requested.emit()
	)
	swap_row.add_child(menu_btn)

	var bottom_row: HBoxContainer = HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 10)
	left_vbox.add_child(bottom_row)

	var fresh_btn: Button = Button.new()
	fresh_btn.text = "Fresh Run"
	fresh_btn.custom_minimum_size = Vector2(165.0, 48.0)
	UiThemeHelper.style_button(fresh_btn, UiThemeHelper.COL_CREAM, UiThemeHelper.COL_WOOD, "icon_back.svg")
	fresh_btn.pressed.connect(func() -> void:
		visible = false
		fresh_run_requested.emit()
	)
	bottom_row.add_child(fresh_btn)

	var resume_btn: Button = Button.new()
	resume_btn.text = "Play / Resume"
	resume_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resume_btn.custom_minimum_size = Vector2(0.0, 48.0)
	UiThemeHelper.style_button(resume_btn, UiThemeHelper.COL_GOLD, UiThemeHelper.COL_INK, "icon_play.svg")
	resume_btn.pressed.connect(func() -> void:
		visible = false
		resume_requested.emit()
	)
	bottom_row.add_child(resume_btn)

	# ---------------- RIGHT COLUMN: DEVELOPER DEBUG SANDBOX ----------------
	_debug_panel = PanelContainer.new()
	_debug_panel.visible = false
	_debug_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_debug_panel.custom_minimum_size = Vector2(435.0, 0.0)
	_debug_panel.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style("parchment", 18.0, 14.0))
	columns.add_child(_debug_panel)

	var dbg_vbox: VBoxContainer = VBoxContainer.new()
	dbg_vbox.add_theme_constant_override("separation", 9)
	_debug_panel.add_child(dbg_vbox)

	var dbg_hdr: Label = Label.new()
	dbg_hdr.text = "Debug Sandbox Controls"
	dbg_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiThemeHelper.style_heading(dbg_hdr, 20, UiThemeHelper.COL_INK)
	dbg_vbox.add_child(dbg_hdr)

	_ai_check = CheckButton.new()
	_ai_check.text = "Enemy AI Enabled (Chase & Attack)"
	_ai_check.button_pressed = true
	UiThemeHelper.style_checkbox(_ai_check)
	_ai_check.toggled.connect(func(_v: bool) -> void: _emit_updated())
	dbg_vbox.add_child(_ai_check)

	_god_check = CheckButton.new()
	_god_check.text = "God Mode (Invincible RUD)"
	UiThemeHelper.style_checkbox(_god_check)
	_god_check.toggled.connect(func(_v: bool) -> void: _emit_updated())
	dbg_vbox.add_child(_god_check)

	_unlock_cosmetics_check = CheckButton.new()
	_unlock_cosmetics_check.text = "Unlock All Skins & Weapons (Demo)"
	UiThemeHelper.style_checkbox(_unlock_cosmetics_check)
	_unlock_cosmetics_check.toggled.connect(func(_v: bool) -> void: _emit_updated())
	dbg_vbox.add_child(_unlock_cosmetics_check)

	_base_dmg_label = Label.new()
	_base_dmg_label.text = "Base Damage (Sword & Math): 15"
	UiThemeHelper.style_body(_base_dmg_label, 15, UiThemeHelper.COL_INK, true)
	dbg_vbox.add_child(_base_dmg_label)

	_base_dmg_slider = HSlider.new()
	_base_dmg_slider.min_value = 5.0
	_base_dmg_slider.max_value = 120.0
	_base_dmg_slider.step = 5.0
	_base_dmg_slider.value = 15.0
	_base_dmg_slider.custom_minimum_size = Vector2(0.0, 28.0)
	UiThemeHelper.style_slider(_base_dmg_slider)
	_base_dmg_slider.value_changed.connect(func(_v: float) -> void: _emit_updated())
	dbg_vbox.add_child(_base_dmg_slider)

	_boost_label = Label.new()
	_boost_label.text = "Damage Boost %: +0% (Total 15 DMG)"
	UiThemeHelper.style_body(_boost_label, 15, UiThemeHelper.COL_INK, true)
	dbg_vbox.add_child(_boost_label)

	_boost_slider = HSlider.new()
	_boost_slider.min_value = 0.0
	_boost_slider.max_value = 150.0
	_boost_slider.step = 25.0
	_boost_slider.value = 0.0
	_boost_slider.custom_minimum_size = Vector2(0.0, 28.0)
	UiThemeHelper.style_slider(_boost_slider)
	_boost_slider.value_changed.connect(func(_v: float) -> void: _emit_updated())
	dbg_vbox.add_child(_boost_slider)

	var dbg_spacer: Control = Control.new()
	dbg_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dbg_vbox.add_child(dbg_spacer)

	var act_row: HBoxContainer = HBoxContainer.new()
	act_row.alignment = BoxContainer.ALIGNMENT_CENTER
	act_row.add_theme_constant_override("separation", 8)
	dbg_vbox.add_child(act_row)

	for spec: Array in [
		["+1 Level", "grant_level", UiThemeHelper.COL_GOLD],
		["Full Heal", "full_heal", UiThemeHelper.COL_CREAM],
		["Boss Warp", "warp_boss", UiThemeHelper.COL_CREAM],
	]:
		var abtn: Button = Button.new()
		abtn.text = str(spec[0])
		abtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		abtn.custom_minimum_size = Vector2(0.0, 46.0)
		UiThemeHelper.style_button(abtn, spec[2] as Color, UiThemeHelper.COL_INK)
		abtn.add_theme_font_size_override("font_size", 16)
		var action_key: String = str(spec[1])
		abtn.pressed.connect(func() -> void:
			visible = false
			debug_action_requested.emit(action_key)
		)
		act_row.add_child(abtn)

	var ribbon: PanelContainer = UiThemeHelper.make_ribbon_banner("Options", "icon_gear.svg")
	_wrapper.add_child(ribbon)


func _select_age_band(band_id: String) -> void:
	if _settings == null:
		return
	_settings.learner_age_band = band_id
	_refresh_age_band_highlights(band_id)
	SfxService.trigger("chirp")
	age_band_changed.emit(band_id)
	_emit_updated()


func _refresh_age_band_highlights(active_band: String) -> void:
	for k: String in _age_band_buttons.keys():
		var b: Button = _age_band_buttons[k] as Button
		var is_sel: bool = (k == active_band)
		UiThemeHelper.style_button(b, UiThemeHelper.COL_GOLD if is_sel else UiThemeHelper.COL_PARCHMENT, UiThemeHelper.COL_INK if is_sel else UiThemeHelper.COL_WOOD)
		b.add_theme_font_size_override("font_size", 14)
