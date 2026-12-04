class_name CustomizePanel
extends Control

## Right-side Style-Guide Wardrobe & Armory panel (`Customize RUD`).
## Leaves the left half of the viewport open so the live 3D RUD preview on the meadow
## updates in real time as the player selects skins and weapons.

signal skin_selected(skin_id: String)
signal weapon_selected(weapon_id: String)
signal play_requested()
signal back_requested()

const SKIN_OPTIONS: Array[Dictionary] = [
	{"id": "classic", "name": "Classic RUD", "tag": "Mascot", "icon": "icon_leaf.svg", "req": ""},
	{"id": "adventurer", "name": "Adventurer", "tag": "Red Cape", "icon": "icon_star.svg", "req": ""},
	{"id": "berry", "name": "Berry RUD", "tag": "Coral Tint", "icon": "icon_potion.svg", "req": ""},
	{"id": "jungle_leaf", "name": "Emerald RUD", "tag": "Cape + Leaf", "icon": "icon_gem.svg", "req": "Clear World 1"},
	{"id": "royal_gold", "name": "Golden Knight", "tag": "Cape + Gold", "icon": "icon_coin.svg", "req": "Clear W2 or Tier 3"},
]

const WEAPON_OPTIONS: Array[Dictionary] = [
	{
		"id": "wooden_sword",
		"name": "Wooden Sword",
		"stats": "15 DMG  •  Balanced Speed  •  2.1m Reach",
		"desc": "Trusty backyard starter blade with crisp, quick swings.",
		"icon": "icon_sword.svg",
		"req": "",
	},
	{
		"id": "battle_axe",
		"name": "Timber Axe",
		"stats": "22 DMG  •  Heavy Cleave  •  High Knockback",
		"desc": "Double-headed oak & steel axe that crushes armored minions.",
		"icon": "icon_shield.svg",
		"req": "Unlock: Defeat Forgotten Guardian (World 2) or solve 5 challenges!",
	},
	{
		"id": "hunter_bow",
		"name": "Sprout Bow",
		"stats": "13 DMG  •  Rapid Shot  •  4.6m Long Reach",
		"desc": "Fires glowing golden bolts from a safe distance!",
		"icon": "icon_star.svg",
		"req": "Unlock: Defeat Pumpkin King (World 1)!",
	},
]

var _skin_buttons: Dictionary = {}
var _weapon_buttons: Dictionary = {}
var _weapon_desc_labels: Dictionary = {}
var _unlocked_skins: Dictionary = {}
var _unlocked_weapons: Dictionary = {}
var _current_skin: String = "classic"
var _current_weapon: String = "wooden_sword"


func _ready() -> void:
	theme = UiThemeHelper.build_global_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_panel()


func open_with_loadout(
	skin_id: String,
	weapon_id: String,
	save_payload: Dictionary = {},
	unlock_override: bool = true
) -> void:
	_unlocked_skins.clear()
	_unlocked_weapons.clear()
	for s: Dictionary in SKIN_OPTIONS:
		var sid: String = str(s["id"])
		_unlocked_skins[sid] = is_skin_unlocked(sid, save_payload, unlock_override)
	for w: Dictionary in WEAPON_OPTIONS:
		var wid: String = str(w["id"])
		_unlocked_weapons[wid] = is_weapon_unlocked(wid, save_payload, unlock_override)

	_current_skin = skin_id if bool(_unlocked_skins.get(skin_id, true)) else "classic"
	_current_weapon = weapon_id if bool(_unlocked_weapons.get(weapon_id, true)) else "wooden_sword"
	_refresh_highlights()
	visible = true


static func is_skin_unlocked(skin_id: String, save_payload: Dictionary, unlock_override: bool = false) -> bool:
	if unlock_override or skin_id in ["classic", "adventurer", "berry"]:
		return true
	var worlds: Array = save_payload.get("unlocked_world_ids", []) as Array
	var cosmetics: Array = save_payload.get("cosmetics", []) as Array
	var tier: int = int(save_payload.get("learning_tier", 1))
	if cosmetics.has(skin_id):
		return true
	match skin_id:
		"jungle_leaf":
			return worlds.has("forgotten_jungle")
		"royal_gold":
			return worlds.has("lost_temple") or tier >= 3
	return true


static func is_weapon_unlocked(weapon_id: String, save_payload: Dictionary, unlock_override: bool = false) -> bool:
	if unlock_override or weapon_id == "wooden_sword":
		return true
	var worlds: Array = save_payload.get("unlocked_world_ids", []) as Array
	var cosmetics: Array = save_payload.get("cosmetics", []) as Array
	if cosmetics.has(weapon_id):
		return true
	var total_correct: int = 0
	if save_payload.has("skill_metrics") and save_payload["skill_metrics"] is Dictionary:
		var sm: Dictionary = save_payload["skill_metrics"] as Dictionary
		for k: Variant in sm.keys():
			if sm[k] is Dictionary:
				total_correct += int((sm[k] as Dictionary).get("correct", 0))
	match weapon_id:
		"hunter_bow":
			return worlds.has("forgotten_jungle")
		"battle_axe":
			return worlds.has("lost_temple") or total_correct >= 5
	return true


func close_panel() -> void:
	visible = false


func _select_skin(skin_id: String) -> void:
	if _unlocked_skins.has(skin_id) and not bool(_unlocked_skins[skin_id]):
		SfxService.trigger("wrong")
		return
	_current_skin = skin_id
	_refresh_highlights()
	skin_selected.emit(skin_id)


func _select_weapon(weapon_id: String) -> void:
	if _unlocked_weapons.has(weapon_id) and not bool(_unlocked_weapons[weapon_id]):
		SfxService.trigger("wrong")
		return
	_current_weapon = weapon_id
	_refresh_highlights()
	weapon_selected.emit(weapon_id)


func _refresh_highlights() -> void:
	for s: Dictionary in SKIN_OPTIONS:
		var sid: String = str(s["id"])
		if not _skin_buttons.has(sid):
			continue
		var btn: Button = _skin_buttons[sid] as Button
		var unlocked_s: bool = bool(_unlocked_skins.get(sid, true))
		var active: bool = (sid == _current_skin) and unlocked_s
		btn.disabled = not unlocked_s
		btn.text = str(s["name"]) if unlocked_s else ("%s (%s)" % [str(s["name"]), str(s["req"])])
		UiThemeHelper.style_button(btn, UiThemeHelper.COL_GOLD if active else UiThemeHelper.COL_PARCHMENT, UiThemeHelper.COL_INK if active else UiThemeHelper.COL_WOOD, str(s["icon"]))
		btn.add_theme_font_size_override("font_size", 14 if unlocked_s else 12)

	for w: Dictionary in WEAPON_OPTIONS:
		var wid: String = str(w["id"])
		if not _weapon_buttons.has(wid):
			continue
		var wbtn: Button = _weapon_buttons[wid] as Button
		var unlocked_w: bool = bool(_unlocked_weapons.get(wid, true))
		var active_w: bool = (wid == _current_weapon) and unlocked_w
		wbtn.disabled = not unlocked_w
		UiThemeHelper.style_button(wbtn, UiThemeHelper.COL_GOLD if active_w else UiThemeHelper.COL_PARCHMENT, UiThemeHelper.COL_INK if active_w else UiThemeHelper.COL_WOOD, "", true)
		if _weapon_desc_labels.has(wid):
			var dlbl: Label = _weapon_desc_labels[wid] as Label
			dlbl.text = str(w["desc"]) if unlocked_w else str(w["req"])
			dlbl.add_theme_color_override("font_color", UiThemeHelper.COL_WOOD if unlocked_w else UiThemeHelper.COL_INK)


func _build_panel() -> void:
	var wrapper: Control = Control.new()
	wrapper.anchor_left = 1.0
	wrapper.anchor_right = 1.0
	wrapper.anchor_top = 0.5
	wrapper.anchor_bottom = 0.5
	wrapper.offset_left = -610.0
	wrapper.offset_right = -24.0
	wrapper.offset_top = -318.0
	wrapper.offset_bottom = 318.0
	add_child(wrapper)

	var board: PanelContainer = PanelContainer.new()
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	board.offset_top = 18.0
	board.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style("cream", 22.0, 16.0))
	wrapper.add_child(board)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	board.add_child(vbox)

	var top_pad: Control = Control.new()
	top_pad.custom_minimum_size = Vector2(0.0, 8.0)
	vbox.add_child(top_pad)

	# --- HERO SKIN SECTION ---
	var skin_hdr: Label = Label.new()
	skin_hdr.text = "Hero Skin (Live 3D Preview)"
	UiThemeHelper.style_heading(skin_hdr, 19, UiThemeHelper.COL_INK)
	vbox.add_child(skin_hdr)

	var skin_grid: GridContainer = GridContainer.new()
	skin_grid.columns = 3
	skin_grid.add_theme_constant_override("h_separation", 8)
	skin_grid.add_theme_constant_override("v_separation", 8)
	vbox.add_child(skin_grid)

	for s: Dictionary in SKIN_OPTIONS:
		var sid: String = str(s["id"])
		var sbtn: Button = Button.new()
		sbtn.text = str(s["name"])
		sbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sbtn.custom_minimum_size = Vector2(0.0, 44.0)
		UiThemeHelper.style_button(sbtn, UiThemeHelper.COL_PARCHMENT, UiThemeHelper.COL_WOOD, str(s["icon"]))
		sbtn.add_theme_font_size_override("font_size", 15)
		var cap_sid: String = sid
		sbtn.pressed.connect(func() -> void: _select_skin(cap_sid))
		skin_grid.add_child(sbtn)
		_skin_buttons[sid] = sbtn

	vbox.add_child(UiThemeHelper.make_divider())

	# --- WEAPON ARMORY SECTION ---
	var weap_hdr: Label = Label.new()
	weap_hdr.text = "Weapon Loadout (Ordinary Enemies)"
	UiThemeHelper.style_heading(weap_hdr, 19, UiThemeHelper.COL_INK)
	vbox.add_child(weap_hdr)

	for w: Dictionary in WEAPON_OPTIONS:
		var wid: String = str(w["id"])
		var wbtn: Button = Button.new()
		wbtn.custom_minimum_size = Vector2(0.0, 86.0)
		UiThemeHelper.style_button(wbtn, UiThemeHelper.COL_PARCHMENT, UiThemeHelper.COL_WOOD, "", true)
		var cap_wid: String = wid
		wbtn.pressed.connect(func() -> void: _select_weapon(cap_wid))
		vbox.add_child(wbtn)
		_weapon_buttons[wid] = wbtn

		var row: HBoxContainer = HBoxContainer.new()
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 14.0
		row.offset_right = -14.0
		row.offset_top = 8.0
		row.offset_bottom = -10.0
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 12)
		wbtn.add_child(row)

		var slot_d: Dictionary = UiThemeHelper.make_wooden_item_slot(str(w["icon"]), "")
		var slot_c: Control = slot_d["slot"] as Control
		slot_c.custom_minimum_size = Vector2(52.0, 52.0)
		slot_c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slot_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(slot_c)

		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_theme_constant_override("separation", 1)
		row.add_child(info)

		var w_title: Label = Label.new()
		w_title.text = "%s   (%s)" % [str(w["name"]), str(w["stats"])]
		UiThemeHelper.style_heading(w_title, 16, UiThemeHelper.COL_INK)
		info.add_child(w_title)

		var w_desc: Label = Label.new()
		w_desc.text = str(w["desc"])
		w_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiThemeHelper.style_body(w_desc, 13, UiThemeHelper.COL_WOOD, true)
		info.add_child(w_desc)
		_weapon_desc_labels[wid] = w_desc

	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	# --- FOOTER ACTIONS ---
	var foot: HBoxContainer = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	vbox.add_child(foot)

	var back_btn: Button = Button.new()
	back_btn.text = "Back"
	back_btn.custom_minimum_size = Vector2(150.0, 48.0)
	UiThemeHelper.style_button(back_btn, UiThemeHelper.COL_CREAM, UiThemeHelper.COL_WOOD, "icon_back.svg")
	back_btn.pressed.connect(func() -> void: back_requested.emit())
	foot.add_child(back_btn)

	var play_btn: Button = Button.new()
	play_btn.text = "Play With Loadout"
	play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play_btn.custom_minimum_size = Vector2(0.0, 48.0)
	UiThemeHelper.style_button(play_btn, UiThemeHelper.COL_GOLD, UiThemeHelper.COL_INK, "icon_play.svg")
	play_btn.pressed.connect(func() -> void: play_requested.emit())
	foot.add_child(play_btn)

	var ribbon: PanelContainer = UiThemeHelper.make_ribbon_banner("Customize RUD", "icon_star.svg")
	wrapper.add_child(ribbon)

	_refresh_highlights()
