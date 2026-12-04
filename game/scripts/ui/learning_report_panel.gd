class_name LearningReportPanel
extends Control

## In-Game Learning Mastery & Adaptive Telemetry Report (`FR-09`, `FR-10`).
## Displays zero-PII aggregate accuracy, attempts, hints, and solve times across all 6 challenge engines,
## showcases decoupled `Learning Tier` vs `Combat Tier`, and exports an anonymous `.csv` report for FYP evaluation.

signal back_requested()

const SKILL_CARDS: Array[Dictionary] = [
	{"key": "arithmetic", "title": "Arithmetic (+, -, x, /)", "world": "World 1: Chaotic Backyard", "icon": "icon_leaf.svg"},
	{"key": "patterns", "title": "Number Patterns", "world": "World 2: Forgotten Jungle", "icon": "icon_gem.svg"},
	{"key": "logic", "title": "Logic & Memory", "world": "World 3: Lost Temple", "icon": "icon_star.svg"},
	{"key": "science", "title": "Virtual Science", "world": "World 4: Mad Laboratory", "icon": "icon_potion.svg"},
	{"key": "sudoku", "title": "4x4 Mini-Sudoku", "world": "World 5: Frozen Kingdom", "icon": "icon_shield.svg"},
	{"key": "visual_diff", "title": "Find-the-Difference", "world": "World 6: Illusion Forest", "icon": "icon_coin.svg"},
]

var _header_summary_label: Label
var _export_status_label: Label
var _skill_bars: Dictionary = {}
var _skill_stats: Dictionary = {}

var _last_recorder: SessionMetricsRecorder
var _last_profile_id: String = "rud_anon"
var _last_learning_tier: int = 1
var _last_combat_tier: int = 1
var _last_unlocked_count: int = 1


func _ready() -> void:
	theme = UiThemeHelper.build_global_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_panel()


func open_with_payload(save_payload: Dictionary) -> void:
	_last_profile_id = str(save_payload.get("profile_id", "rud_anon"))
	_last_learning_tier = int(save_payload.get("learning_tier", 1))
	_last_combat_tier = int(save_payload.get("combat_tier", 1))
	var unlocked: Array = save_payload.get("unlocked_world_ids", ["chaotic_backyard"]) as Array
	_last_unlocked_count = mini(6, unlocked.size())

	_last_recorder = SessionMetricsRecorder.new()
	if save_payload.has("skill_metrics") and save_payload["skill_metrics"] is Dictionary:
		_last_recorder.load_from_dict(save_payload["skill_metrics"] as Dictionary)

	_header_summary_label.text = (
		"Profile: %s   •   Learning Tier: %d / 4   •   Combat Tier: %d / 3   •   Worlds Cleared: %d / 6" % [
			_last_profile_id,
			_last_learning_tier,
			_last_combat_tier,
			_last_unlocked_count,
		]
	)
	_export_status_label.text = "Zero child PII stored  •  Learning & Combat difficulty adapt independently (FR-09)"

	for s: Dictionary in SKILL_CARDS:
		var k: String = str(s["key"])
		var summary: Dictionary = _last_recorder.get_skill_summary(k)
		var att: int = int(summary["attempts"])
		var cor: int = int(summary["correct"])
		var acc: int = int(summary["accuracy_pct"])
		var hints: int = int(summary["hints_used"])
		var avg_sec: float = float(summary["avg_solve_sec"])

		var bar: ProgressBar = _skill_bars[k] as ProgressBar
		var lbl: Label = _skill_stats[k] as Label
		bar.value = float(acc)
		if att == 0:
			lbl.text = "No attempts yet  •  Play %s to record mastery!" % str(s["world"])
		else:
			var speed_txt: String = ("%.1fs avg" % avg_sec) if avg_sec >= 0.0 else "Untimed"
			lbl.text = "%d%% Accuracy (%d/%d)  •  Hints: %d  •  %s" % [acc, cor, att, hints, speed_txt]

	visible = true


func close_panel() -> void:
	visible = false


func trigger_csv_export(custom_path: String = "user://rud_learning_report.csv") -> String:
	if _last_recorder == null:
		_last_recorder = SessionMetricsRecorder.new()
	var saved_path: String = _last_recorder.export_anonymous_csv(
		_last_profile_id,
		_last_learning_tier,
		_last_combat_tier,
		_last_unlocked_count,
		custom_path
	)
	if not saved_path.is_empty():
		SfxService.trigger("correct")
		_export_status_label.text = "Exported anonymous CSV report: rud_learning_report.csv!"
	return saved_path


func _build_panel() -> void:
	var dimmer: ColorRect = ColorRect.new()
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.10, 0.07, 0.04, 0.62)
	add_child(dimmer)

	var wrapper: Control = Control.new()
	wrapper.anchor_left = 0.5
	wrapper.anchor_right = 0.5
	wrapper.anchor_top = 0.5
	wrapper.anchor_bottom = 0.5
	wrapper.offset_left = -475.0
	wrapper.offset_right = 475.0
	wrapper.offset_top = -302.0
	wrapper.offset_bottom = 302.0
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

	var banner_plaque: PanelContainer = PanelContainer.new()
	banner_plaque.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style("parchment", 14.0, 8.0))
	vbox.add_child(banner_plaque)

	_header_summary_label = Label.new()
	_header_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiThemeHelper.style_heading(_header_summary_label, 16, UiThemeHelper.COL_INK)
	banner_plaque.add_child(_header_summary_label)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(grid)

	for s: Dictionary in SKILL_CARDS:
		var k: String = str(s["key"])
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style("parchment", 14.0, 10.0))
		grid.add_child(card)

		var cv: VBoxContainer = VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 5)
		card.add_child(cv)

		var hdr: HBoxContainer = HBoxContainer.new()
		hdr.add_theme_constant_override("separation", 8)
		cv.add_child(hdr)

		hdr.add_child(UiThemeHelper.make_icon_rect(str(s["icon"]), Vector2(22.0, 22.0)))

		var t_lbl: Label = Label.new()
		t_lbl.text = str(s["title"])
		t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiThemeHelper.style_heading(t_lbl, 16, UiThemeHelper.COL_INK)
		hdr.add_child(t_lbl)

		var bar: ProgressBar = ProgressBar.new()
		bar.min_value = 0.0
		bar.max_value = 100.0
		bar.value = 0.0
		bar.custom_minimum_size = Vector2(0.0, 16.0)
		bar.show_percentage = false
		UiThemeHelper.style_progress_bar(bar, "leaf")
		cv.add_child(bar)
		_skill_bars[k] = bar

		var st_lbl: Label = Label.new()
		st_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiThemeHelper.style_body(st_lbl, 13, UiThemeHelper.COL_WOOD, true)
		cv.add_child(st_lbl)
		_skill_stats[k] = st_lbl

	_export_status_label = Label.new()
	_export_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiThemeHelper.style_body(_export_status_label, 14, UiThemeHelper.COL_EMERALD, true)
	vbox.add_child(_export_status_label)

	var foot: HBoxContainer = HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 14)
	vbox.add_child(foot)

	var back_btn: Button = Button.new()
	back_btn.text = "Back to Menu"
	back_btn.custom_minimum_size = Vector2(205.0, 46.0)
	UiThemeHelper.style_button(back_btn, UiThemeHelper.COL_CREAM, UiThemeHelper.COL_WOOD, "icon_back.svg")
	back_btn.pressed.connect(func() -> void: back_requested.emit())
	foot.add_child(back_btn)

	var exp_btn: Button = Button.new()
	exp_btn.text = "Export Anonymous CSV"
	exp_btn.custom_minimum_size = Vector2(265.0, 46.0)
	UiThemeHelper.style_button(exp_btn, UiThemeHelper.COL_GOLD, UiThemeHelper.COL_INK, "icon_star.svg")
	exp_btn.pressed.connect(func() -> void: trigger_csv_export())
	foot.add_child(exp_btn)

	var ribbon: PanelContainer = UiThemeHelper.make_ribbon_banner("Learning Mastery", "icon_star.svg")
	wrapper.add_child(ribbon)
