class_name MainMenuOverlay
extends Control

## Style-Guide Main Menu for RUD: The Knowledge Adventure:
##   - Home View         : Adventure banner, status pills, Play, Level Select, Monster Index, Settings, Quit.
##   - Level Select View : 4 playable map cards (Chaotic Backyard, Forgotten Jungle, Lost Temple, Nature Sandbox).
##   - Monster Index     : Filterable Bestiary of all 13 implemented enemies & bosses with stats and tips.

signal play_world_requested(world_id: String)
signal settings_requested()
signal quit_requested()

const WORLD_ENTRIES: Array[Dictionary] = [
	{
		"id": "chaotic_backyard",
		"title": "World 1: Chaotic Backyard",
		"skill": "Arithmetic (+, -, x, /)",
		"boss": "Pumpkin King (120 HP)",
		"enemies": "Angry Carrot, Potato Knight, Tomato Bomber, Mushroom Slime",
		"icon": "icon_leaf.svg",
		"accent": "#7FC35A",
	},
	{
		"id": "forgotten_jungle",
		"title": "World 2: Forgotten Jungle",
		"skill": "Number Patterns",
		"boss": "Forgotten Guardian (150 HP)",
		"enemies": "Vine Crawler, Wild Mushroom, Stone Minion, Coconut Goblin",
		"icon": "icon_gem.svg",
		"accent": "#4E9F6E",
	},
	{
		"id": "lost_temple",
		"title": "World 3: Lost Temple",
		"skill": "Logic & Memory Riddles",
		"boss": "Riddle Master (180 HP)",
		"enemies": "Sand Crawler, Puzzle Mimic, Floating Eye, Temple Sentinel",
		"icon": "icon_star.svg",
		"accent": "#EF8D3A",
	},
	{
		"id": "mad_laboratory",
		"title": "World 4: Mad Laboratory",
		"skill": "Virtual Science Experiments",
		"boss": "Professor Goo (200 HP)",
		"enemies": "Toxic Slime, Walking Flask, Mutant Bubble, Experiment Bot",
		"icon": "icon_potion.svg",
		"accent": "#5DD4D6",
	},
	{
		"id": "frozen_kingdom",
		"title": "World 5: Frozen Kingdom",
		"skill": "4x4 Mini-Sudoku",
		"boss": "Frost King (220 HP)",
		"enemies": "Snow Slime, Ice Knight, Angry Snowman, Frost Bat",
		"icon": "icon_shield.svg",
		"accent": "#5BA8FF",
	},
	{
		"id": "illusion_forest",
		"title": "World 6: Illusion Forest",
		"skill": "Find-the-Difference",
		"boss": "The Copycat (240 HP)",
		"enemies": "Mimic Mushroom, Mirror Ghost, Invisible Slime, Copycat Sprout",
		"icon": "icon_gem.svg",
		"accent": "#A07BEF",
	},
	{
		"id": "nature_sandbox",
		"title": "Bonus: 3D Nature Sandbox",
		"skill": "Combat & Model Showcase",
		"boss": "Pumpkin King + Training Dummy",
		"enemies": "Carrots, Avocado, XP Crystal, RUD Turntables",
		"icon": "icon_coin.svg",
		"accent": "#5BA8FF",
	},
]

const MONSTER_INDEX: Array[Dictionary] = [
	# World 1 — Chaotic Backyard
	{
		"name": "Angry Carrot",
		"world": "backyard",
		"world_label": "Chaotic Backyard",
		"kind": "Enemy",
		"icon": "icon_sword.svg",
		"stats": "30 HP  •  10 ATK  •  +25 XP",
		"desc": "Grumpy garden root that charges head-first once it spots RUD.",
	},
	{
		"name": "Potato Knight",
		"world": "backyard",
		"world_label": "Chaotic Backyard",
		"kind": "Enemy",
		"icon": "icon_shield.svg",
		"stats": "50 HP  •  14 ATK  •  4 Armor  •  +40 XP",
		"desc": "Slow armored spud knight wearing a colander helmet and pot-lid shield.",
	},
	{
		"name": "Tomato Bomber",
		"world": "backyard",
		"world_label": "Chaotic Backyard",
		"kind": "Enemy",
		"icon": "icon_sword.svg",
		"stats": "32 HP  •  12 ATK  •  +30 XP",
		"desc": "Puffs up bright orange during telegraph before hurling into a juicy splat lunge.",
	},
	{
		"name": "Mushroom Slime",
		"world": "backyard",
		"world_label": "Chaotic Backyard",
		"kind": "Enemy",
		"icon": "icon_sword.svg",
		"stats": "36 HP  •  11 ATK  •  +30 XP",
		"desc": "Bouncy terracotta garden mushroom-blob hopping cheerfully along the stepping stones.",
	},
	{
		"name": "Avocado Bruiser",
		"world": "backyard",
		"world_label": "Chaotic Backyard",
		"kind": "Enemy",
		"icon": "icon_sword.svg",
		"stats": "45 HP  •  15 ATK  •  +35 XP",
		"desc": "Chunky pit-bellied brawler with heavier knockback and generous XP.",
	},
	{
		"name": "Pumpkin King",
		"world": "backyard",
		"world_label": "Chaotic Backyard",
		"kind": "Boss",
		"icon": "icon_star.svg",
		"stats": "120 HP  •  Arithmetic Boss",
		"desc": "Immune to ordinary sword hits! Solve math questions to bonk the King.",
	},
	# World 2 — Forgotten Jungle
	{
		"name": "Vine Crawler",
		"world": "jungle",
		"world_label": "Forgotten Jungle",
		"kind": "Enemy",
		"icon": "icon_sword.svg",
		"stats": "35 HP  •  12 ATK  •  +30 XP",
		"desc": "Slithering vine serpent with an extended forward whip-lunge reach.",
	},
	{
		"name": "Wild Mushroom",
		"world": "jungle",
		"world_label": "Forgotten Jungle",
		"kind": "Enemy",
		"icon": "icon_sword.svg",
		"stats": "40 HP  •  14 ATK  •  +35 XP",
		"desc": "Bouncy crimson-spotted fungus that hops rhythmically across the ruins.",
	},
	{
		"name": "Stone Minion",
		"world": "jungle",
		"world_label": "Forgotten Jungle",
		"kind": "Enemy",
		"icon": "icon_shield.svg",
		"stats": "55 HP  •  16 ATK  •  5 Armor  •  +45 XP",
		"desc": "Moss-crowned ancient golem whose stone skin reduces sword hits by 5.",
	},
	{
		"name": "Coconut Goblin",
		"world": "jungle",
		"world_label": "Forgotten Jungle",
		"kind": "Enemy",
		"icon": "icon_sword.svg",
		"stats": "30 HP  •  11 ATK  •  +30 XP",
		"desc": "Goofy wide-eyed coconut imp that darts in fast for sneaky bonks.",
	},
	{
		"name": "Forgotten Guardian",
		"world": "jungle",
		"world_label": "Forgotten Jungle",
		"kind": "Boss",
		"icon": "icon_star.svg",
		"stats": "150 HP  •  Number Patterns Boss",
		"desc": "Towering jade totem with 4 orbiting stone shields that shatter as you solve patterns.",
	},
	# World 3 — Lost Temple
	{
		"name": "Sand Crawler",
		"world": "temple",
		"world_label": "Lost Temple",
		"kind": "Enemy",
		"icon": "icon_sword.svg",
		"stats": "35 HP  •  12 ATK  •  +30 XP",
		"desc": "Golden desert scarab with snapping mandibles that scurries across sandstone.",
	},
	{
		"name": "Puzzle Mimic",
		"world": "temple",
		"world_label": "Lost Temple",
		"kind": "Enemy",
		"icon": "icon_shield.svg",
		"stats": "45 HP  •  15 ATK  •  3 Armor  •  +40 XP",
		"desc": "Mischievous treasure chest that chomps its lid open when RUD gets close.",
	},
	{
		"name": "Floating Eye",
		"world": "temple",
		"world_label": "Lost Temple",
		"kind": "Enemy",
		"icon": "icon_sword.svg",
		"stats": "32 HP  •  13 ATK  •  +35 XP",
		"desc": "Hovering temple orb with a spinning golden halo and long dash attack.",
	},
	{
		"name": "Temple Sentinel",
		"world": "temple",
		"world_label": "Lost Temple",
		"kind": "Enemy",
		"icon": "icon_shield.svg",
		"stats": "65 HP  •  18 ATK  •  6 Armor  •  +50 XP",
		"desc": "Heavily armored sandstone knight blocking the Pyramid Checkpoint.",
	},
	{
		"name": "Riddle Master",
		"world": "temple",
		"world_label": "Lost Temple",
		"kind": "Boss",
		"icon": "icon_star.svg",
		"stats": "180 HP  •  Logic & Memory Boss",
		"desc": "Levitating pyramid sage whose 3 orbiting puzzle seals glow emerald-gold as riddles fall.",
	},
	# World 4 — Mad Laboratory
	{
		"name": "Toxic Slime",
		"world": "lab",
		"world_label": "Mad Laboratory",
		"kind": "Enemy",
		"icon": "icon_sword.svg",
		"stats": "38 HP  •  13 ATK  •  +35 XP",
		"desc": "Squishy neon-lime ooze blob that bounces across the steel lab floor.",
	},
	{
		"name": "Walking Flask",
		"world": "lab",
		"world_label": "Mad Laboratory",
		"kind": "Enemy",
		"icon": "icon_sword.svg",
		"stats": "42 HP  •  15 ATK  •  +40 XP",
		"desc": "Corked glass beaker on stubby metal legs overflowing with purple potion.",
	},
	{
		"name": "Mutant Bubble",
		"world": "lab",
		"world_label": "Mad Laboratory",
		"kind": "Enemy",
		"icon": "icon_sword.svg",
		"stats": "30 HP  •  12 ATK  •  +35 XP",
		"desc": "Floating iridescent soap-orb that darts in fast for a long-reach pop.",
	},
	{
		"name": "Experiment Bot",
		"world": "lab",
		"world_label": "Mad Laboratory",
		"kind": "Enemy",
		"icon": "icon_shield.svg",
		"stats": "70 HP  •  19 ATK  •  7 Armor  •  +55 XP",
		"desc": "Heavy steel lab robot with a glowing cyan visor and 7 flat armor.",
	},
	{
		"name": "Professor Goo",
		"world": "lab",
		"world_label": "Mad Laboratory",
		"kind": "Boss",
		"icon": "icon_star.svg",
		"stats": "200 HP  •  Virtual Science Boss",
		"desc": "Goggled slime scientist whose 4 glass shields drop as you complete experiments!",
	},
	# World 5 — Frozen Kingdom
	{
		"name": "Snow Slime",
		"world": "frozen",
		"world_label": "Frozen Kingdom",
		"kind": "Enemy",
		"icon": "icon_sword.svg",
		"stats": "40 HP  •  14 ATK  •  +35 XP",
		"desc": "Bouncy frost-blue snow blob crowned with sparkling ice-crystal spikes.",
	},
	{
		"name": "Angry Snowman",
		"world": "frozen",
		"world_label": "Frozen Kingdom",
		"kind": "Enemy",
		"icon": "icon_sword.svg",
		"stats": "48 HP  •  16 ATK  •  +45 XP",
		"desc": "Grumpy 3-snowball brawler with a carrot nose, red scarf, and stovepipe hat.",
	},
	{
		"name": "Frost Bat",
		"world": "frozen",
		"world_label": "Frozen Kingdom",
		"kind": "Enemy",
		"icon": "icon_sword.svg",
		"stats": "34 HP  •  14 ATK  •  +40 XP",
		"desc": "Fast hovering cavern bat that swoops in with translucent frost wings.",
	},
	{
		"name": "Ice Knight",
		"world": "frozen",
		"world_label": "Frozen Kingdom",
		"kind": "Enemy",
		"icon": "icon_shield.svg",
		"stats": "75 HP  •  20 ATK  •  8 Armor  •  +60 XP",
		"desc": "Glacial paladin carrying a crystalline tower shield and 8 flat armor.",
	},
	{
		"name": "Frost King",
		"world": "frozen",
		"world_label": "Frozen Kingdom",
		"kind": "Boss",
		"icon": "icon_star.svg",
		"stats": "220 HP  •  4x4 Mini-Sudoku Boss",
		"desc": "Crowned glacier monarch whose 4 orbiting ice shields shatter on valid placements!",
	},
	# World 6 — Illusion Forest
	{
		"name": "Mimic Mushroom",
		"world": "illusion",
		"world_label": "Illusion Forest",
		"kind": "Enemy",
		"icon": "icon_sword.svg",
		"stats": "44 HP  •  15 ATK  •  +40 XP",
		"desc": "Bioluminescent violet toadstool with glowing teal spots and sneaky amber eyes.",
	},
	{
		"name": "Mirror Ghost",
		"world": "illusion",
		"world_label": "Illusion Forest",
		"kind": "Enemy",
		"icon": "icon_sword.svg",
		"stats": "38 HP  •  15 ATK  •  +45 XP",
		"desc": "Floating golden-framed mirror shard that glides and lunges from afar.",
	},
	{
		"name": "Invisible Slime",
		"world": "illusion",
		"world_label": "Illusion Forest",
		"kind": "Enemy",
		"icon": "icon_sword.svg",
		"stats": "42 HP  •  14 ATK  •  +40 XP",
		"desc": "Phase-cloaked gel with a visible golden prism core that shimmers bright when chasing.",
	},
	{
		"name": "Copycat Sprout",
		"world": "illusion",
		"world_label": "Illusion Forest",
		"kind": "Enemy",
		"icon": "icon_shield.svg",
		"stats": "78 HP  •  20 ATK  •  8 Armor  •  +65 XP",
		"desc": "Armored twilight imp wearing a carved wooden fake-RUD disguise with 8 flat armor.",
	},
	{
		"name": "The Copycat",
		"world": "illusion",
		"world_label": "Illusion Forest",
		"kind": "Boss",
		"icon": "icon_star.svg",
		"stats": "240 HP  •  Find-the-Difference Boss",
		"desc": "Masked illusionist whose 4 holographic decoys vanish as you spot visual differences!",
	},
]

var _active_view: String = "home" # "home", "levels", "monsters"
var _active_filter: String = "all"
var _unlocked_worlds: Array[String] = ["chaotic_backyard"]

var _home_wrapper: Control
var _levels_wrapper: Control
var _monsters_wrapper: Control

var _home_status_label: Label
var _play_primary_btn: Button
var _level_status_labels: Dictionary = {} # world_id -> Label
var _monster_grid: GridContainer
var _filter_buttons: Dictionary = {} # filter_key -> Button


func _ready() -> void:
	theme = UiThemeHelper.build_global_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	show_view("home")


func open_menu(unlocked_worlds: Array, learning_tier: int = 1, using_cape: bool = false) -> void:
	_unlocked_worlds.clear()
	for w: Variant in unlocked_worlds:
		_unlocked_worlds.append(str(w))
	if not _unlocked_worlds.has("chaotic_backyard"):
		_unlocked_worlds.append("chaotic_backyard")

	var outfit_str: String = "Adventurer Cape" if using_cape else "Classic Mascot"
	if _home_status_label != null:
		_home_status_label.text = "Worlds Unlocked: %d / 6   •   Math Tier: %d   •   Hero: RUD (%s)" % [
			mini(6, _unlocked_worlds.size()),
			learning_tier,
			outfit_str,
		]

	for entry: Dictionary in WORLD_ENTRIES:
		var wid: String = str(entry["id"])
		if _level_status_labels.has(wid):
			var lbl: Label = _level_status_labels[wid] as Label
			if wid == "nature_sandbox":
				lbl.text = "SANDBOX"
				lbl.add_theme_color_override("font_color", UiThemeHelper.COL_XP_BLUE)
			elif _unlocked_worlds.has(wid):
				lbl.text = "UNLOCKED"
				lbl.add_theme_color_override("font_color", UiThemeHelper.COL_EMERALD)
			else:
				lbl.text = "PREVIEW READY"
				lbl.add_theme_color_override("font_color", UiThemeHelper.COL_ORANGE)

	visible = true
	show_view("home")


func close_menu() -> void:
	visible = false


func show_view(view_name: String) -> void:
	_active_view = view_name
	if _home_wrapper != null:
		_home_wrapper.visible = (view_name == "home")
	if _levels_wrapper != null:
		_levels_wrapper.visible = (view_name == "levels")
	if _monsters_wrapper != null:
		_monsters_wrapper.visible = (view_name == "monsters")

	if view_name == "home" and _play_primary_btn != null:
		_play_primary_btn.grab_focus()
	elif view_name == "monsters":
		_apply_monster_filter(_active_filter)


func get_active_view() -> String:
	return _active_view


func get_visible_monster_count() -> int:
	if _monster_grid == null:
		return 0
	return _monster_grid.get_child_count()


func _build_ui() -> void:
	var dimmer: ColorRect = ColorRect.new()
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.10, 0.07, 0.04, 0.56)
	add_child(dimmer)

	_build_home_view()
	_build_level_select_view()
	_build_monster_index_view()


func _build_home_view() -> void:
	_home_wrapper = Control.new()
	_home_wrapper.anchor_left = 0.5
	_home_wrapper.anchor_right = 0.5
	_home_wrapper.anchor_top = 0.5
	_home_wrapper.anchor_bottom = 0.5
	_home_wrapper.offset_left = -310.0
	_home_wrapper.offset_right = 310.0
	_home_wrapper.offset_top = -265.0
	_home_wrapper.offset_bottom = 265.0
	add_child(_home_wrapper)

	var board: PanelContainer = PanelContainer.new()
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	board.offset_top = 20.0
	board.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style("cream", 30.0, 22.0))
	_home_wrapper.add_child(board)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	board.add_child(vbox)

	var top_pad: Control = Control.new()
	top_pad.custom_minimum_size = Vector2(0.0, 10.0)
	vbox.add_child(top_pad)

	# Title Crest Row
	var title_plaque: PanelContainer = PanelContainer.new()
	title_plaque.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style("parchment", 18.0, 12.0))
	vbox.add_child(title_plaque)

	var tp_vbox: VBoxContainer = VBoxContainer.new()
	tp_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	tp_vbox.add_theme_constant_override("separation", 2)
	title_plaque.add_child(tp_vbox)

	var logo_row: HBoxContainer = HBoxContainer.new()
	logo_row.alignment = BoxContainer.ALIGNMENT_CENTER
	logo_row.add_theme_constant_override("separation", 10)
	tp_vbox.add_child(logo_row)

	logo_row.add_child(UiThemeHelper.make_icon_rect("icon_leaf.svg", Vector2(40.0, 40.0)))

	var title_lbl: Label = Label.new()
	title_lbl.text = "RUD"
	UiThemeHelper.style_heading(title_lbl, 46, UiThemeHelper.COL_GOLD, true)
	logo_row.add_child(title_lbl)

	logo_row.add_child(UiThemeHelper.make_icon_rect("icon_star.svg", Vector2(36.0, 36.0)))

	var sub_lbl: Label = Label.new()
	sub_lbl.text = "The Knowledge Adventure"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiThemeHelper.style_heading(sub_lbl, 20, UiThemeHelper.COL_WOOD)
	tp_vbox.add_child(sub_lbl)

	_home_status_label = Label.new()
	_home_status_label.text = "Worlds Unlocked: 1 / 3   •   Math Tier: 1   •   Hero: RUD"
	_home_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiThemeHelper.style_body(_home_status_label, 14, UiThemeHelper.COL_WOOD, true)
	vbox.add_child(_home_status_label)

	vbox.add_child(UiThemeHelper.make_divider())

	_play_primary_btn = Button.new()
	_play_primary_btn.text = "Play Adventure"
	_play_primary_btn.custom_minimum_size = Vector2(0.0, 54.0)
	UiThemeHelper.style_button(_play_primary_btn, UiThemeHelper.COL_GOLD, UiThemeHelper.COL_INK, "icon_play.svg")
	_play_primary_btn.pressed.connect(func() -> void: play_world_requested.emit("chaotic_backyard"))
	vbox.add_child(_play_primary_btn)

	var mid_row: HBoxContainer = HBoxContainer.new()
	mid_row.add_theme_constant_override("separation", 12)
	vbox.add_child(mid_row)

	var levels_btn: Button = Button.new()
	levels_btn.text = "Level Select"
	levels_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	levels_btn.custom_minimum_size = Vector2(0.0, 48.0)
	UiThemeHelper.style_button(levels_btn, UiThemeHelper.COL_CREAM, UiThemeHelper.COL_WOOD, "icon_leaf.svg")
	levels_btn.pressed.connect(func() -> void: show_view("levels"))
	mid_row.add_child(levels_btn)

	var bestiary_btn: Button = Button.new()
	bestiary_btn.text = "Monster Index"
	bestiary_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bestiary_btn.custom_minimum_size = Vector2(0.0, 48.0)
	UiThemeHelper.style_button(bestiary_btn, UiThemeHelper.COL_CREAM, UiThemeHelper.COL_WOOD, "icon_sword.svg")
	bestiary_btn.pressed.connect(func() -> void: show_view("monsters"))
	mid_row.add_child(bestiary_btn)

	var bottom_row: HBoxContainer = HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 12)
	vbox.add_child(bottom_row)

	var settings_btn: Button = Button.new()
	settings_btn.text = "Settings"
	settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_btn.custom_minimum_size = Vector2(0.0, 48.0)
	UiThemeHelper.style_button(settings_btn, UiThemeHelper.COL_CREAM, UiThemeHelper.COL_WOOD, "icon_gear.svg")
	settings_btn.pressed.connect(func() -> void: settings_requested.emit())
	bottom_row.add_child(settings_btn)

	var quit_btn: Button = Button.new()
	quit_btn.text = "Quit Game"
	quit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quit_btn.custom_minimum_size = Vector2(0.0, 48.0)
	UiThemeHelper.style_button(quit_btn, UiThemeHelper.COL_CREAM, UiThemeHelper.COL_WOOD, "icon_cross.svg")
	quit_btn.pressed.connect(func() -> void: quit_requested.emit())
	bottom_row.add_child(quit_btn)

	var ribbon: PanelContainer = UiThemeHelper.make_ribbon_banner("Main Menu", "icon_star.svg")
	_home_wrapper.add_child(ribbon)


func _build_level_select_view() -> void:
	_levels_wrapper = Control.new()
	_levels_wrapper.visible = false
	_levels_wrapper.anchor_left = 0.5
	_levels_wrapper.anchor_right = 0.5
	_levels_wrapper.anchor_top = 0.5
	_levels_wrapper.anchor_bottom = 0.5
	_levels_wrapper.offset_left = -470.0
	_levels_wrapper.offset_right = 470.0
	_levels_wrapper.offset_top = -295.0
	_levels_wrapper.offset_bottom = 295.0
	add_child(_levels_wrapper)

	var board: PanelContainer = PanelContainer.new()
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	board.offset_top = 18.0
	board.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style("cream", 24.0, 18.0))
	_levels_wrapper.add_child(board)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	board.add_child(vbox)

	var top_pad: Control = Control.new()
	top_pad.custom_minimum_size = Vector2(0.0, 8.0)
	vbox.add_child(top_pad)

	var scroll_lv: ScrollContainer = ScrollContainer.new()
	scroll_lv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_lv.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll_lv)

	var scroll_pad: MarginContainer = MarginContainer.new()
	scroll_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_pad.add_theme_constant_override("margin_right", 10)
	scroll_lv.add_child(scroll_pad)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 14)
	scroll_pad.add_child(grid)

	for entry: Dictionary in WORLD_ENTRIES:
		var wid: String = str(entry["id"])
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style("parchment", 16.0, 12.0))
		grid.add_child(card)

		var cv: VBoxContainer = VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)

		var hdr: HBoxContainer = HBoxContainer.new()
		hdr.add_theme_constant_override("separation", 10)
		cv.add_child(hdr)

		var slot_d: Dictionary = UiThemeHelper.make_wooden_item_slot(str(entry["icon"]), "")
		var slot_c: Control = slot_d["slot"] as Control
		slot_c.custom_minimum_size = Vector2(48.0, 48.0)
		hdr.add_child(slot_c)

		var title_col: VBoxContainer = VBoxContainer.new()
		title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_col.add_theme_constant_override("separation", 1)
		hdr.add_child(title_col)

		var w_title: Label = Label.new()
		w_title.text = str(entry["title"])
		UiThemeHelper.style_heading(w_title, 19, UiThemeHelper.COL_INK)
		title_col.add_child(w_title)

		var status_lbl: Label = Label.new()
		status_lbl.text = "UNLOCKED"
		UiThemeHelper.style_heading(status_lbl, 13, UiThemeHelper.COL_EMERALD)
		title_col.add_child(status_lbl)
		_level_status_labels[wid] = status_lbl

		var meta: Label = Label.new()
		meta.text = "Challenge: %s\nGuardian: %s\nFoes: %s" % [
			str(entry["skill"]),
			str(entry["boss"]),
			str(entry["enemies"]),
		]
		meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		meta.size_flags_vertical = Control.SIZE_EXPAND_FILL
		UiThemeHelper.style_body(meta, 14, UiThemeHelper.COL_WOOD, true)
		cv.add_child(meta)

		var play_btn: Button = Button.new()
		play_btn.text = "Play Map"
		play_btn.custom_minimum_size = Vector2(0.0, 42.0)
		UiThemeHelper.style_button(play_btn, UiThemeHelper.COL_GOLD, UiThemeHelper.COL_INK, "icon_play.svg")
		play_btn.add_theme_font_size_override("font_size", 16)
		var captured_id: String = wid
		play_btn.pressed.connect(func() -> void: play_world_requested.emit(captured_id))
		cv.add_child(play_btn)

	var footer: HBoxContainer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(footer)

	var back_btn: Button = Button.new()
	back_btn.text = "Back to Menu"
	back_btn.custom_minimum_size = Vector2(210.0, 46.0)
	UiThemeHelper.style_button(back_btn, UiThemeHelper.COL_CREAM, UiThemeHelper.COL_WOOD, "icon_back.svg")
	back_btn.pressed.connect(func() -> void: show_view("home"))
	footer.add_child(back_btn)

	var ribbon: PanelContainer = UiThemeHelper.make_ribbon_banner("Level Select", "icon_leaf.svg")
	_levels_wrapper.add_child(ribbon)


func _build_monster_index_view() -> void:
	_monsters_wrapper = Control.new()
	_monsters_wrapper.visible = false
	_monsters_wrapper.anchor_left = 0.5
	_monsters_wrapper.anchor_right = 0.5
	_monsters_wrapper.anchor_top = 0.5
	_monsters_wrapper.anchor_bottom = 0.5
	_monsters_wrapper.offset_left = -480.0
	_monsters_wrapper.offset_right = 480.0
	_monsters_wrapper.offset_top = -305.0
	_monsters_wrapper.offset_bottom = 305.0
	add_child(_monsters_wrapper)

	var board: PanelContainer = PanelContainer.new()
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	board.offset_top = 18.0
	board.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style("cream", 22.0, 16.0))
	_monsters_wrapper.add_child(board)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	board.add_child(vbox)

	var top_pad: Control = Control.new()
	top_pad.custom_minimum_size = Vector2(0.0, 8.0)
	vbox.add_child(top_pad)

	# Category Filter Row
	var filter_row: HBoxContainer = HBoxContainer.new()
	filter_row.alignment = BoxContainer.ALIGNMENT_CENTER
	filter_row.add_theme_constant_override("separation", 8)
	vbox.add_child(filter_row)

	var filters: Array[Array] = [
		["all", "All (31)"],
		["backyard", "Backyard (6)"],
		["jungle", "Jungle (5)"],
		["temple", "Temple (5)"],
		["lab", "Lab (5)"],
		["frozen", "Frozen (5)"],
		["illusion", "Illusion (5)"],
		["boss", "Bosses (6)"],
	]
	for spec: Array in filters:
		var f_key: String = str(spec[0])
		var f_btn: Button = Button.new()
		f_btn.text = str(spec[1])
		f_btn.custom_minimum_size = Vector2(96.0, 38.0)
		UiThemeHelper.style_button(f_btn, UiThemeHelper.COL_GOLD if f_key == "all" else UiThemeHelper.COL_CREAM, UiThemeHelper.COL_WOOD)
		f_btn.add_theme_font_size_override("font_size", 15)
		f_btn.pressed.connect(func() -> void: _apply_monster_filter(f_key))
		filter_row.add_child(f_btn)
		_filter_buttons[f_key] = f_btn

	# Scrollable 2-Column Monster Grid
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_monster_grid = GridContainer.new()
	_monster_grid.columns = 2
	_monster_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_monster_grid.add_theme_constant_override("h_separation", 12)
	_monster_grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_monster_grid)

	var footer: HBoxContainer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(footer)

	var back_btn: Button = Button.new()
	back_btn.text = "Back to Menu"
	back_btn.custom_minimum_size = Vector2(210.0, 44.0)
	UiThemeHelper.style_button(back_btn, UiThemeHelper.COL_CREAM, UiThemeHelper.COL_WOOD, "icon_back.svg")
	back_btn.pressed.connect(func() -> void: show_view("home"))
	footer.add_child(back_btn)

	var ribbon: PanelContainer = UiThemeHelper.make_ribbon_banner("Monster Index", "icon_sword.svg")
	_monsters_wrapper.add_child(ribbon)

	_apply_monster_filter("all")


func _apply_monster_filter(filter_key: String) -> void:
	_active_filter = filter_key
	for k: String in _filter_buttons.keys():
		var fb: Button = _filter_buttons[k] as Button
		UiThemeHelper.style_button(fb, UiThemeHelper.COL_GOLD if k == filter_key else UiThemeHelper.COL_CREAM, UiThemeHelper.COL_WOOD)
		fb.add_theme_font_size_override("font_size", 15)

	if _monster_grid == null:
		return
	for child: Node in _monster_grid.get_children():
		_monster_grid.remove_child(child)
		child.free()

	for m: Dictionary in MONSTER_INDEX:
		var matches: bool = (
			filter_key == "all"
			or (filter_key == "boss" and str(m["kind"]) == "Boss")
			or str(m["world"]) == filter_key
		)
		if not matches:
			continue

		var is_boss: bool = str(m["kind"]) == "Boss"
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style("orange" if is_boss else "parchment", 14.0, 10.0))
		_monster_grid.add_child(card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		var slot_d: Dictionary = UiThemeHelper.make_wooden_item_slot(str(m["icon"]), "BOSS" if is_boss else "")
		var slot_c: Control = slot_d["slot"] as Control
		slot_c.custom_minimum_size = Vector2(54.0, 54.0)
		slot_c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(slot_c)

		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		row.add_child(info)

		var name_row: HBoxContainer = HBoxContainer.new()
		name_row.add_theme_constant_override("separation", 8)
		info.add_child(name_row)

		var m_name: Label = Label.new()
		m_name.text = str(m["name"])
		UiThemeHelper.style_heading(m_name, 18, UiThemeHelper.COL_INK)
		name_row.add_child(m_name)

		var w_tag: Label = Label.new()
		w_tag.text = "[%s]" % str(m["world_label"])
		w_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		UiThemeHelper.style_body(w_tag, 13, UiThemeHelper.COL_ORANGE if is_boss else UiThemeHelper.COL_EMERALD, true)
		name_row.add_child(w_tag)

		var stats_lbl: Label = Label.new()
		stats_lbl.text = str(m["stats"])
		UiThemeHelper.style_body(stats_lbl, 13, UiThemeHelper.COL_WOOD, true)
		info.add_child(stats_lbl)

		var desc_lbl: Label = Label.new()
		desc_lbl.text = str(m["desc"])
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiThemeHelper.style_body(desc_lbl, 13, UiThemeHelper.COL_INK, false)
		info.add_child(desc_lbl)
