class_name ChallengePanel
extends Control

## Style-Guide redesigned 3-option Knowledge Challenge card:
## Warm cream board with perched parchment ribbon header, leaf-green timer capsule,
## parchment equation plaque, 3 golden stadium pill buttons, and worked explanation.

signal answer_selected(option_index: int)
signal hint_requested()

var _wrapper: Control
var _prompt_label: Label
var _timer_label: Label
var _timer_bar: ProgressBar
var _option_buttons: Array[Button] = []
var _hint_button: Button
var _hint_box_label: Label
var _feedback_box: PanelContainer
var _feedback_icon: TextureRect
var _feedback_label: Label
var _accepting_input: bool = false
var _prompt_line_count: int = 1
var _has_sudoku_board: bool = false
var _sudoku_board: GridContainer
var _sudoku_cell_panels: Array[PanelContainer] = []
var _sudoku_cell_labels: Array[Label] = []
var _has_vdiff_board: bool = false
var _vdiff_board: HBoxContainer
var _vdiff_left_grid: GridContainer
var _vdiff_right_grid: GridContainer


func _ready() -> void:
	theme = UiThemeHelper.build_global_theme()
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_panel()


func present_challenge(challenge: ChallengeData, total_sec: float, untimed: bool, hint_charges: int) -> void:
	visible = true
	_accepting_input = true
	_feedback_box.visible = false
	_hint_box_label.visible = false
	_has_sudoku_board = (challenge.grid_cells.size() == 16 and _sudoku_board != null)
	_has_vdiff_board = (not challenge.scene_left_zones.is_empty() and _vdiff_board != null)
	if _has_sudoku_board:
		if _vdiff_board != null:
			_vdiff_board.visible = false
		_prompt_label.text = "4x4 Mini-Sudoku — Which number goes in [?]?"
		_prompt_line_count = 1
		_prompt_label.add_theme_font_size_override("font_size", 21)
		_sudoku_board.visible = true
		_populate_sudoku_board(challenge.grid_cells, challenge.grid_target_index)
	elif _has_vdiff_board:
		if _sudoku_board != null:
			_sudoku_board.visible = false
		_prompt_label.text = challenge.prompt
		_prompt_line_count = 1
		_prompt_label.add_theme_font_size_override("font_size", 19)
		_vdiff_board.visible = true
		_populate_vdiff_board(challenge.scene_left_zones, challenge.scene_right_zones)
	else:
		if _sudoku_board != null:
			_sudoku_board.visible = false
		if _vdiff_board != null:
			_vdiff_board.visible = false
		_prompt_label.text = challenge.prompt
		_prompt_line_count = challenge.prompt.count("\n") + 1
		var p_len: int = challenge.prompt.length()
		var p_size: int = 19 if _prompt_line_count >= 4 else (32 if p_len <= 18 else (23 if p_len <= 34 else 19))
		_prompt_label.add_theme_font_size_override("font_size", p_size)

	if untimed:
		_timer_label.text = "Untimed Mode  •  Take your time!"
		_timer_bar.visible = false
	else:
		_timer_bar.visible = true
		_timer_bar.max_value = maxf(0.1, total_sec)
		_timer_bar.value = total_sec
		_timer_label.text = "Answer Timer: %.1fs" % total_sec

	for i: int in range(_option_buttons.size()):
		var btn: Button = _option_buttons[i]
		btn.disabled = false
		if i < challenge.options.size():
			btn.visible = true
			btn.text = "[%d]   %s" % [i + 1, challenge.options[i]]
		else:
			btn.visible = false

	update_hint_button(hint_charges)
	_sync_card_height()
	if not _option_buttons.is_empty():
		_option_buttons[0].grab_focus()


func update_timer(remaining_sec: float, total_sec: float) -> void:
	if not visible or not _timer_bar.visible:
		return
	_timer_bar.max_value = maxf(0.1, total_sec)
	_timer_bar.value = clampf(remaining_sec, 0.0, total_sec)
	_timer_label.text = "Answer Timer: %.1fs" % maxf(0.0, remaining_sec)


func update_hint_button(hint_charges: int) -> void:
	if _hint_button == null:
		return
	_hint_button.text = "[H] Hint (%d)" % maxi(0, hint_charges)
	_hint_button.disabled = (not _accepting_input) or (hint_charges <= 0)


func show_hint_text(hint_text: String, remaining_charges: int) -> void:
	if hint_text.is_empty():
		return
	_hint_box_label.text = "Hint: %s" % hint_text
	_hint_box_label.visible = true
	update_hint_button(remaining_charges)
	_sync_card_height()


func show_feedback(correct: bool, headline: String, explanation: String) -> void:
	_accepting_input = false
	for btn: Button in _option_buttons:
		btn.release_focus()
		btn.disabled = true
	_hint_button.release_focus()
	_hint_button.disabled = true

	_feedback_box.add_theme_stylebox_override(
		"panel",
		UiThemeHelper.make_panel_style("correct" if correct else "wrong", 16.0, 8.0)
	)
	_feedback_icon.texture = UiThemeHelper.load_icon("icon_check.svg" if correct else "icon_cross.svg")
	_feedback_label.text = "%s\n%s" % [headline, explanation]
	_feedback_box.visible = true
	_sync_card_height()


func _sync_card_height() -> void:
	if _wrapper == null:
		return
	var h: float = 296.0
	if _has_sudoku_board:
		h += 140.0
	elif _has_vdiff_board:
		h += 144.0
	elif _prompt_line_count >= 4:
		h += 108.0
	if _hint_box_label != null and _hint_box_label.visible:
		h += 28.0
	if _feedback_box != null and _feedback_box.visible:
		h += 76.0
	_wrapper.offset_top = -14.0 - h
	_wrapper.offset_bottom = -14.0


func hide_panel() -> void:
	_accepting_input = false
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not _accepting_input:
		return
	if event.is_action_pressed("choice_1"):
		_submit(0)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("choice_2"):
		_submit(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("choice_3"):
		_submit(2)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("use_hint"):
		hint_requested.emit()
		get_viewport().set_input_as_handled()


func _submit(idx: int) -> void:
	if not _accepting_input:
		return
	_accepting_input = false
	answer_selected.emit(idx)


func _build_panel() -> void:
	_wrapper = Control.new()
	_wrapper.anchor_left = 0.5
	_wrapper.anchor_right = 0.5
	_wrapper.anchor_top = 1.0
	_wrapper.anchor_bottom = 1.0
	_wrapper.offset_left = -380.0
	_wrapper.offset_right = 380.0
	_wrapper.offset_top = -322.0
	_wrapper.offset_bottom = -18.0
	add_child(_wrapper)

	var card: PanelContainer = PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.offset_top = 18.0
	card.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style("cream", 24.0, 14.0))
	_wrapper.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 8)
	card.add_child(vbox)

	var top_spacer: Control = Control.new()
	top_spacer.custom_minimum_size = Vector2(0.0, 10.0)
	vbox.add_child(top_spacer)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	vbox.add_child(top_row)

	_timer_label = Label.new()
	_timer_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_timer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiThemeHelper.style_body(_timer_label, 16, UiThemeHelper.COL_INK, true)
	top_row.add_child(_timer_label)

	_hint_button = Button.new()
	_hint_button.text = "[H] Hint (1)"
	_hint_button.custom_minimum_size = Vector2(148.0, 40.0)
	UiThemeHelper.style_button(_hint_button, UiThemeHelper.COL_CREAM, UiThemeHelper.COL_WOOD, "icon_gem.svg")
	_hint_button.pressed.connect(func() -> void: hint_requested.emit())
	top_row.add_child(_hint_button)

	_timer_bar = ProgressBar.new()
	_timer_bar.custom_minimum_size = Vector2(0.0, 16.0)
	_timer_bar.show_percentage = false
	UiThemeHelper.style_progress_bar(_timer_bar, "leaf")
	vbox.add_child(_timer_bar)

	# Parchment Equation Plaque
	var plaque: PanelContainer = PanelContainer.new()
	plaque.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style("parchment", 18.0, 8.0))
	vbox.add_child(plaque)

	var plaque_vbox: VBoxContainer = VBoxContainer.new()
	plaque_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	plaque_vbox.add_theme_constant_override("separation", 6)
	plaque.add_child(plaque_vbox)

	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiThemeHelper.style_heading(_prompt_label, 32, UiThemeHelper.COL_INK)
	plaque_vbox.add_child(_prompt_label)

	_build_sudoku_board_widget(plaque_vbox)
	_build_vdiff_board_widget(plaque_vbox)

	_hint_box_label = Label.new()
	_hint_box_label.visible = false
	_hint_box_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiThemeHelper.style_body(_hint_box_label, 15, UiThemeHelper.COL_EMERALD, true)
	vbox.add_child(_hint_box_label)

	var options_row: HBoxContainer = HBoxContainer.new()
	options_row.alignment = BoxContainer.ALIGNMENT_CENTER
	options_row.add_theme_constant_override("separation", 16)
	vbox.add_child(options_row)

	for i: int in range(3):
		var opt_btn: Button = Button.new()
		opt_btn.custom_minimum_size = Vector2(215.0, 52.0)
		UiThemeHelper.style_button(opt_btn, UiThemeHelper.COL_GOLD, UiThemeHelper.COL_INK)
		var captured_i: int = i
		opt_btn.pressed.connect(func() -> void: _submit(captured_i))
		options_row.add_child(opt_btn)
		_option_buttons.append(opt_btn)

	_feedback_box = PanelContainer.new()
	_feedback_box.visible = false
	vbox.add_child(_feedback_box)

	var fb_row: HBoxContainer = HBoxContainer.new()
	fb_row.alignment = BoxContainer.ALIGNMENT_CENTER
	fb_row.add_theme_constant_override("separation", 12)
	_feedback_box.add_child(fb_row)

	_feedback_icon = UiThemeHelper.make_icon_rect("icon_check.svg", Vector2(28.0, 28.0))
	fb_row.add_child(_feedback_icon)

	_feedback_label = Label.new()
	_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeHelper.style_body(_feedback_label, 15, UiThemeHelper.COL_INK, true)
	fb_row.add_child(_feedback_label)

	# Perched Parchment Ribbon Header on top border
	var ribbon: PanelContainer = UiThemeHelper.make_ribbon_banner("Solve to Bonk!", "icon_leaf.svg")
	_wrapper.add_child(ribbon)


func _build_sudoku_board_widget(parent: VBoxContainer) -> void:
	_sudoku_board = GridContainer.new()
	_sudoku_board.columns = 2
	_sudoku_board.visible = false
	_sudoku_board.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_sudoku_board.add_theme_constant_override("h_separation", 8)
	_sudoku_board.add_theme_constant_override("v_separation", 8)
	parent.add_child(_sudoku_board)

	_sudoku_cell_panels.resize(16)
	_sudoku_cell_labels.resize(16)

	var box_sb: StyleBoxFlat = StyleBoxFlat.new()
	box_sb.bg_color = Color("#593B25")
	box_sb.set_corner_radius_all(10)
	box_sb.content_margin_left = 5.0
	box_sb.content_margin_right = 5.0
	box_sb.content_margin_top = 5.0
	box_sb.content_margin_bottom = 5.0

	for box_idx: int in range(4):
		var box_panel: PanelContainer = PanelContainer.new()
		box_panel.add_theme_stylebox_override("panel", box_sb)
		_sudoku_board.add_child(box_panel)

		var sub_grid: GridContainer = GridContainer.new()
		sub_grid.columns = 2
		sub_grid.add_theme_constant_override("h_separation", 4)
		sub_grid.add_theme_constant_override("v_separation", 4)
		box_panel.add_child(sub_grid)

		var br: int = (box_idx / 2) * 2
		var bc: int = (box_idx % 2) * 2
		for dr: int in range(2):
			for dc: int in range(2):
				var cell_idx: int = (br + dr) * 4 + (bc + dc)
				var cp: PanelContainer = PanelContainer.new()
				cp.custom_minimum_size = Vector2(42.0, 34.0)
				sub_grid.add_child(cp)

				var cl: Label = Label.new()
				cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				cl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				UiThemeHelper.style_heading(cl, 19, UiThemeHelper.COL_INK)
				cp.add_child(cl)

				_sudoku_cell_panels[cell_idx] = cp
				_sudoku_cell_labels[cell_idx] = cl


func _populate_sudoku_board(cells: Array[int], target_idx: int) -> void:
	var sb_given: StyleBoxFlat = StyleBoxFlat.new()
	sb_given.bg_color = Color("#FFF9EE")
	sb_given.border_color = Color("#C4AB89")
	sb_given.set_border_width_all(1)
	sb_given.set_corner_radius_all(6)

	var sb_empty: StyleBoxFlat = StyleBoxFlat.new()
	sb_empty.bg_color = Color("#DFD1B8")
	sb_empty.set_corner_radius_all(6)

	var sb_target: StyleBoxFlat = StyleBoxFlat.new()
	sb_target.bg_color = UiThemeHelper.COL_GOLD
	sb_target.border_color = UiThemeHelper.COL_INK
	sb_target.set_border_width_all(2)
	sb_target.set_corner_radius_all(6)

	for i: int in range(16):
		var cp: PanelContainer = _sudoku_cell_panels[i]
		var cl: Label = _sudoku_cell_labels[i]
		if i == target_idx:
			cp.add_theme_stylebox_override("panel", sb_target)
			cl.text = "?"
			cl.add_theme_color_override("font_color", UiThemeHelper.COL_INK)
		elif cells[i] == 0:
			cp.add_theme_stylebox_override("panel", sb_empty)
			cl.text = ""
		else:
			cp.add_theme_stylebox_override("panel", sb_given)
			cl.text = str(cells[i])
			cl.add_theme_color_override("font_color", UiThemeHelper.COL_INK)


func _build_vdiff_board_widget(parent: VBoxContainer) -> void:
	_vdiff_board = HBoxContainer.new()
	_vdiff_board.visible = false
	_vdiff_board.alignment = BoxContainer.ALIGNMENT_CENTER
	_vdiff_board.add_theme_constant_override("separation", 14)
	parent.add_child(_vdiff_board)

	for side_idx: int in range(2):
		var is_copycat: bool = (side_idx == 1)
		var frame: PanelContainer = PanelContainer.new()
		frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var frame_sb: StyleBoxFlat = StyleBoxFlat.new()
		frame_sb.bg_color = Color("#EDE2FA") if is_copycat else Color("#FAF2DF")
		frame_sb.border_color = Color("#7E3FD6") if is_copycat else Color("#4E9F6E")
		frame_sb.set_border_width_all(2)
		frame_sb.set_corner_radius_all(12)
		frame_sb.content_margin_left = 8.0
		frame_sb.content_margin_right = 8.0
		frame_sb.content_margin_top = 6.0
		frame_sb.content_margin_bottom = 8.0
		frame.add_theme_stylebox_override("panel", frame_sb)
		_vdiff_board.add_child(frame)

		var col_v: VBoxContainer = VBoxContainer.new()
		col_v.add_theme_constant_override("separation", 6)
		frame.add_child(col_v)

		var hdr: Label = Label.new()
		hdr.text = "Scene B (Copycat's Mirror)" if is_copycat else "Scene A (True Forest)"
		hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UiThemeHelper.style_heading(hdr, 14, Color("#5E359E") if is_copycat else UiThemeHelper.COL_EMERALD)
		col_v.add_child(hdr)

		var grid: GridContainer = GridContainer.new()
		grid.columns = 2
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		col_v.add_child(grid)

		if is_copycat:
			_vdiff_right_grid = grid
		else:
			_vdiff_left_grid = grid


func _populate_vdiff_board(left_zones: Array[Dictionary], right_zones: Array[Dictionary]) -> void:
	_fill_vdiff_grid(_vdiff_left_grid, left_zones)
	_fill_vdiff_grid(_vdiff_right_grid, right_zones)


func _fill_vdiff_grid(grid: GridContainer, zones: Array[Dictionary]) -> void:
	if grid == null:
		return
	for child: Node in grid.get_children():
		grid.remove_child(child)
		child.free()

	var zone_sb: StyleBoxFlat = StyleBoxFlat.new()
	zone_sb.bg_color = Color("#FFFDF8")
	zone_sb.border_color = Color("#BBA382")
	zone_sb.set_border_width_all(1)
	zone_sb.set_corner_radius_all(8)
	zone_sb.content_margin_left = 6.0
	zone_sb.content_margin_right = 6.0
	zone_sb.content_margin_top = 4.0
	zone_sb.content_margin_bottom = 4.0

	for z: Dictionary in zones:
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(142.0, 52.0)
		card.add_theme_stylebox_override("panel", zone_sb)
		grid.add_child(card)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 2)
		card.add_child(vb)

		var tag_lbl: Label = Label.new()
		tag_lbl.text = "[%s] %s" % [str(z.get("id", "?")), str(z.get("name", ""))]
		tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UiThemeHelper.style_heading(tag_lbl, 12, UiThemeHelper.COL_WOOD)
		vb.add_child(tag_lbl)

		var item_row: HBoxContainer = HBoxContainer.new()
		item_row.alignment = BoxContainer.ALIGNMENT_CENTER
		item_row.add_theme_constant_override("separation", 4)
		vb.add_child(item_row)

		var count: int = clampi(int(z.get("count", 1)), 1, 3)
		var icon_name: String = str(z.get("icon", "icon_star.svg"))
		for _k: int in range(count):
			item_row.add_child(UiThemeHelper.make_icon_rect(icon_name, Vector2(18.0, 18.0)))

		var sum_lbl: Label = Label.new()
		sum_lbl.text = str(z.get("summary", ""))
		UiThemeHelper.style_body(sum_lbl, 12, UiThemeHelper.COL_INK, true)
		item_row.add_child(sum_lbl)
