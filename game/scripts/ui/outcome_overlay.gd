class_name OutcomeOverlay
extends Control

## Style-Guide redesigned Victory, Defeat, and World Complete modal:
## Warm cream board, perched parchment ribbon header, `[▷ ...]` primary golden pill,
## and `[← ...]` secondary parchment pill.

signal primary_pressed(mode: String)
signal secondary_pressed(mode: String)

var _ribbon_icon: TextureRect
var _ribbon_label: Label
var _badge_icon: TextureRect
var _title_label: Label
var _body_label: Label
var _primary_btn: Button
var _secondary_btn: Button
var _mode: String = ""
var _ending_pages: Array[Dictionary] = []
var _ending_page_index: int = 0


func _ready() -> void:
	theme = UiThemeHelper.build_global_theme()
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_overlay()


func show_boss_victory(boss_name: String, unlocked_world_id: String, has_post_upgrade: bool) -> void:
	_mode = "boss_victory"
	visible = true
	_ribbon_label.text = "Guardian Defeated!"
	if _ribbon_icon != null:
		_ribbon_icon.texture = UiThemeHelper.load_icon("icon_star.svg")
	_badge_icon.texture = UiThemeHelper.load_icon("icon_check.svg")
	_title_label.text = "Victory Over %s!" % boss_name
	var pretty_world: String = "The Complete Core of Wisdom!" if unlocked_world_id == "core_complete" else unlocked_world_id.replace("_", " ").capitalize()
	_body_label.text = (
		"RUD recovered the Core of Wisdom fragment!\n"
		+ "Unlocked & saved: %s.\n" % pretty_world
		+ ("You also leveled up on the final answer — claim your upgrade next!" if has_post_upgrade else "Head through the glowing green Garden Exit Gate!")
	)
	_primary_btn.text = "Claim Upgrade" if has_post_upgrade else "Continue"
	_secondary_btn.visible = false
	_primary_btn.grab_focus()


func show_boss_defeat(boss_name: String) -> void:
	_mode = "boss_defeat"
	visible = true
	_ribbon_label.text = "Keep Trying!"
	if _ribbon_icon != null:
		_ribbon_icon.texture = UiThemeHelper.load_icon("icon_shield.svg")
	_badge_icon.texture = UiThemeHelper.load_icon("icon_cross.svg")
	_title_label.text = "Bonked Out Against %s!" % boss_name
	_body_label.text = "Every mistake helps RUD learn! Retry now with all your earned upgrades intact, or start a fresh run."
	_primary_btn.text = "Retry (Keep Upgrades)"
	_secondary_btn.text = "Fresh Run"
	_secondary_btn.visible = true
	_primary_btn.grab_focus()


func show_slice_complete(completed_world_id: String = "chaotic_backyard", next_world_id: String = "forgotten_jungle") -> void:
	_mode = "slice_complete"
	visible = true
	_ribbon_label.text = "Chapter Clear!"
	if _ribbon_icon != null:
		_ribbon_icon.texture = UiThemeHelper.load_icon("icon_star.svg")
	_badge_icon.texture = UiThemeHelper.load_icon("icon_star.svg")
	if completed_world_id == "illusion_forest":
		_title_label.text = "All 6 Worlds Complete!"
		_body_label.text = "RUD defeated The Copycat and reassembled the entire Core of Wisdom!\nThank you for playing RUD: The Knowledge Adventure!"
		_primary_btn.text = "Play New Adventure"
	elif completed_world_id == "frozen_kingdom":
		_title_label.text = "Frozen Kingdom Complete!"
		_body_label.text = "RUD claimed the Glacial Core of Wisdom fragment!\nReady for the final chapter inside The Copycat's Illusion Forest!"
		_primary_btn.text = "Enter Illusion Forest"
	elif completed_world_id == "mad_laboratory":
		_title_label.text = "Mad Laboratory Complete!"
		_body_label.text = "RUD restored the Lab Core of Wisdom fragment!\nReady to brave the Frost King's Frozen Kingdom!"
		_primary_btn.text = "Enter Frozen Kingdom"
	elif completed_world_id == "lost_temple":
		_title_label.text = "Lost Temple Complete!"
		_body_label.text = "RUD unlocked the Temple Core of Wisdom fragment!\nReady to experiment inside Professor Goo's Mad Laboratory!"
		_primary_btn.text = "Enter Mad Laboratory"
	elif completed_world_id == "forgotten_jungle":
		_title_label.text = "Forgotten Jungle Complete!"
		_body_label.text = "RUD claimed the Jungle Core of Wisdom fragment!\nReady to unlock the ancient riddles of the Lost Temple!"
		_primary_btn.text = "Enter Lost Temple"
	else:
		var pretty_next: String = next_world_id.replace("_", " ").capitalize()
		_title_label.text = "Chaotic Backyard Complete!"
		_body_label.text = "Progress and learning metrics are saved locally.\nReady to journey onward into %s!" % pretty_next
		_primary_btn.text = "Enter %s" % pretty_next
	_secondary_btn.text = "Explore Map"
	_secondary_btn.visible = true
	_primary_btn.grab_focus()


func show_game_ending(summary: Dictionary = {}) -> void:
	_mode = "game_ending"
	visible = true
	var total_correct: int = int(summary.get("total_correct", 0))
	var total_attempts: int = int(summary.get("total_attempts", 0))
	var acc_pct: int = int(summary.get("accuracy_pct", 100))
	var learning_tier: int = clampi(int(summary.get("learning_tier", 1)), 1, 4)
	var hero_level: int = maxi(1, int(summary.get("hero_level", 1)))
	var worlds_cleared: int = clampi(int(summary.get("worlds_cleared", 6)), 1, 6)

	_ending_pages = [
		{
			"ribbon": "Grand Finale (1/3)",
			"icon": "icon_gem.svg",
			"title": "The Core of Wisdom Is Restored!",
			"body": (
				"With The Copycat defeated, all six Core of Wisdom fragments swirl together "
				+ "in a dazzling golden flash!\n"
				+ "Across the Backyard, Jungle, Temple, Lab, Frozen Kingdom, and Illusion Forest, "
				+ "every goofy monster turns back into a peaceful friend."
			),
			"primary": "Next Page",
			"secondary": "Skip to Epilogue",
		},
		{
			"ribbon": "Hero Journey (2/3)",
			"icon": "icon_star.svg",
			"title": "RUD's Wisdom Report",
			"body": (
				"Curiosity, patience, and brainpower saved the day!\n"
				+ "Worlds Cleared: %d / 6   •   Hero Level: Lv.%d\n" % [worlds_cleared, hero_level]
				+ "Challenges Solved: %d / %d (%d%% Mastery)   •   Learning Tier: %d" % [
					total_correct,
					total_attempts,
					acc_pct,
					learning_tier,
				]
			),
			"primary": "Read Epilogue",
			"secondary": "Previous Page",
		},
		{
			"ribbon": "Epilogue (3/3)",
			"icon": "icon_leaf.svg",
			"title": "Back Home... For Now!",
			"body": (
				"Back at his cozy treehouse, RUD finally sits down for a peaceful afternoon — "
				+ "until a brand-new mysterious glowing object pops up behind the garden fence!\n"
				+ "Thank you for playing RUD: The Knowledge Adventure!"
			),
			"primary": "Play New Adventure",
			"secondary": "Main Menu",
		},
	]
	_ending_page_index = 0
	_render_ending_page()


func get_ending_page_index() -> int:
	return _ending_page_index


func get_ending_page_count() -> int:
	return _ending_pages.size()


func advance_ending_page() -> bool:
	if _mode != "game_ending" or _ending_pages.is_empty():
		return false
	if _ending_page_index + 1 < _ending_pages.size():
		_ending_page_index += 1
		_render_ending_page()
		return true
	return false


func _render_ending_page() -> void:
	if _ending_pages.is_empty():
		return
	var page: Dictionary = _ending_pages[_ending_page_index]
	var icon_name: String = str(page.get("icon", "icon_star.svg"))
	_ribbon_label.text = str(page.get("ribbon", "Grand Finale"))
	if _ribbon_icon != null:
		_ribbon_icon.texture = UiThemeHelper.load_icon(icon_name)
	_badge_icon.texture = UiThemeHelper.load_icon(icon_name)
	_title_label.text = str(page.get("title", "The End"))
	_body_label.text = str(page.get("body", ""))
	_primary_btn.text = str(page.get("primary", "Continue"))
	_secondary_btn.text = str(page.get("secondary", "Main Menu"))
	_secondary_btn.visible = true
	_primary_btn.grab_focus()


func hide_overlay() -> void:
	visible = false


func _build_overlay() -> void:
	var dimmer: ColorRect = ColorRect.new()
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.10, 0.07, 0.04, 0.66)
	add_child(dimmer)

	var wrapper: Control = Control.new()
	wrapper.anchor_left = 0.5
	wrapper.anchor_right = 0.5
	wrapper.anchor_top = 0.5
	wrapper.anchor_bottom = 0.5
	wrapper.offset_left = -330.0
	wrapper.offset_right = 330.0
	wrapper.offset_top = -195.0
	wrapper.offset_bottom = 195.0
	add_child(wrapper)

	var card: PanelContainer = PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.offset_top = 18.0
	card.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style("cream", 28.0, 22.0))
	wrapper.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	var top_pad: Control = Control.new()
	top_pad.custom_minimum_size = Vector2(0.0, 8.0)
	vbox.add_child(top_pad)

	var title_row: HBoxContainer = HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 12)
	vbox.add_child(title_row)

	_badge_icon = UiThemeHelper.make_icon_rect("icon_star.svg", Vector2(36.0, 36.0))
	title_row.add_child(_badge_icon)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiThemeHelper.style_heading(_title_label, 26, UiThemeHelper.COL_INK)
	title_row.add_child(_title_label)

	vbox.add_child(UiThemeHelper.make_divider())

	_body_label = Label.new()
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiThemeHelper.style_body(_body_label, 16, UiThemeHelper.COL_WOOD, true)
	vbox.add_child(_body_label)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	vbox.add_child(btn_row)

	_primary_btn = Button.new()
	_primary_btn.custom_minimum_size = Vector2(248.0, 50.0)
	UiThemeHelper.style_button(_primary_btn, UiThemeHelper.COL_GOLD, UiThemeHelper.COL_INK, "icon_play.svg")
	_primary_btn.pressed.connect(func() -> void:
		if _mode == "game_ending" and advance_ending_page():
			return
		visible = false
		primary_pressed.emit(_mode)
	)
	btn_row.add_child(_primary_btn)

	_secondary_btn = Button.new()
	_secondary_btn.custom_minimum_size = Vector2(168.0, 50.0)
	UiThemeHelper.style_button(_secondary_btn, UiThemeHelper.COL_CREAM, UiThemeHelper.COL_WOOD, "icon_back.svg")
	_secondary_btn.pressed.connect(func() -> void:
		if _mode == "game_ending" and _ending_page_index < _ending_pages.size() - 1:
			if _ending_page_index == 0:
				_ending_page_index = _ending_pages.size() - 1
			else:
				_ending_page_index = maxi(0, _ending_page_index - 1)
			_render_ending_page()
			return
		visible = false
		secondary_pressed.emit(_mode)
	)
	btn_row.add_child(_secondary_btn)

	var ribbon: PanelContainer = UiThemeHelper.make_ribbon_banner("Guardian Defeated!", "icon_star.svg")
	wrapper.add_child(ribbon)
	_ribbon_icon = ribbon.get_meta("icon_rect") as TextureRect
	_ribbon_label = ribbon.get_meta("title_label") as Label
