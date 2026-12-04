class_name UpgradeDraftPanel
extends Control

## Style-Guide redesigned Two-Card Upgrade Draft overlay:
## Warm cream board with perched parchment ribbon, wooden-gold framed ability emblems,
## Baloo 2 card titles, Nunito descriptions, and golden stadium pill action badges.

signal card_chosen(card_index: int)

var _ribbon_label: Label
var _sub_label: Label
var _card_buttons: Array[Button] = []
var _card_slot_icons: Array[TextureRect] = []
var _card_titles: Array[Label] = []
var _card_descs: Array[Label] = []
var _card_pills: Array[PanelContainer] = []
var _active_count: int = 0
var _accepting: bool = false


func _ready() -> void:
	theme = UiThemeHelper.build_global_theme()
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_overlay()


func present_cards(cards: Array[UpgradeCardData], is_post_victory: bool) -> void:
	if cards.is_empty():
		visible = false
		return
	visible = true
	_accepting = true
	_active_count = mini(2, cards.size())

	if is_post_victory:
		_ribbon_label.text = "Post-Victory Bonus!"
		_sub_label.text = "Defeating the boss also leveled RUD up — choose 1 reward:"
	else:
		_ribbon_label.text = "Level Up! Pick 1"
		_sub_label.text = "Timers are paused while you choose an upgrade."

	for i: int in range(_card_buttons.size()):
		var btn: Button = _card_buttons[i]
		if i < _active_count:
			var c: UpgradeCardData = cards[i]
			btn.visible = true
			btn.disabled = false
			_card_slot_icons[i].texture = UiThemeHelper.load_icon(_icon_for_card(c))
			_card_titles[i].text = c.title
			_card_descs[i].text = c.description
		else:
			btn.visible = false

	_card_buttons[0].grab_focus()


func hide_panel() -> void:
	_accepting = false
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not _accepting:
		return
	if event.is_action_pressed("choice_1") and _active_count >= 1:
		_choose(0)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("choice_2") and _active_count >= 2:
		_choose(1)
		get_viewport().set_input_as_handled()


func _choose(index: int) -> void:
	if not _accepting or index < 0 or index >= _active_count:
		return
	_accepting = false
	visible = false
	card_chosen.emit(index)


static func _icon_for_card(card: UpgradeCardData) -> String:
	match card.effect_type:
		UpgradeCardData.EffectType.DAMAGE_PCT, UpgradeCardData.EffectType.STREAK_BONUS_PCT:
			return "icon_sword.svg"
		UpgradeCardData.EffectType.INSTANT_HEAL_PCT:
			return "icon_potion.svg"
		UpgradeCardData.EffectType.HINT_CHARGES:
			return "icon_gem.svg"
		UpgradeCardData.EffectType.MISTAKE_SHIELD:
			return "icon_shield.svg"
		UpgradeCardData.EffectType.TIME_BONUS_SEC:
			return "icon_coin.svg"
	return "icon_star.svg"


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
	wrapper.offset_left = -380.0
	wrapper.offset_right = 380.0
	wrapper.offset_top = -235.0
	wrapper.offset_bottom = 225.0
	add_child(wrapper)

	var board: PanelContainer = PanelContainer.new()
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	board.offset_top = 18.0
	board.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style("cream", 24.0, 20.0))
	wrapper.add_child(board)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	board.add_child(vbox)

	var top_pad: Control = Control.new()
	top_pad.custom_minimum_size = Vector2(0.0, 8.0)
	vbox.add_child(top_pad)

	_sub_label = Label.new()
	_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiThemeHelper.style_body(_sub_label, 16, UiThemeHelper.COL_WOOD, true)
	vbox.add_child(_sub_label)

	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 24)
	vbox.add_child(row)

	for i: int in range(2):
		var card_btn: Button = Button.new()
		card_btn.custom_minimum_size = Vector2(325.0, 290.0)
		UiThemeHelper.style_button(card_btn, UiThemeHelper.COL_PARCHMENT, UiThemeHelper.COL_WOOD, "", true)
		var captured: int = i
		card_btn.pressed.connect(func() -> void: _choose(captured))
		row.add_child(card_btn)
		_card_buttons.append(card_btn)

		var inner: VBoxContainer = VBoxContainer.new()
		inner.set_anchors_preset(Control.PRESET_FULL_RECT)
		inner.offset_left = 18.0
		inner.offset_right = -18.0
		inner.offset_top = 16.0
		inner.offset_bottom = -18.0
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_theme_constant_override("separation", 10)
		card_btn.add_child(inner)

		var slot_dict: Dictionary = UiThemeHelper.make_wooden_item_slot("icon_sword.svg", "")
		var slot_ctrl: Control = slot_dict["slot"] as Control
		slot_ctrl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		slot_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(slot_ctrl)
		_card_slot_icons.append(slot_dict["icon"] as TextureRect)

		var title_lbl: Label = Label.new()
		title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UiThemeHelper.style_heading(title_lbl, 24, UiThemeHelper.COL_INK)
		inner.add_child(title_lbl)
		_card_titles.append(title_lbl)

		var desc_lbl: Label = Label.new()
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		UiThemeHelper.style_body(desc_lbl, 15, UiThemeHelper.COL_WOOD, true)
		inner.add_child(desc_lbl)
		_card_descs.append(desc_lbl)

		var pick_pill: PanelContainer = PanelContainer.new()
		pick_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pick_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pill_sb: StyleBoxFlat = UiThemeHelper.make_card_style(UiThemeHelper.COL_GOLD, UiThemeHelper.COL_INK, 3, 999)
		pill_sb.content_margin_left = 22.0
		pill_sb.content_margin_right = 22.0
		pill_sb.content_margin_top = 6.0
		pill_sb.content_margin_bottom = 8.0
		pick_pill.add_theme_stylebox_override("panel", pill_sb)
		inner.add_child(pick_pill)
		_card_pills.append(pick_pill)

		var pick_lbl: Label = Label.new()
		pick_lbl.text = "[%d]  Select Card" % (i + 1)
		UiThemeHelper.style_heading(pick_lbl, 16, UiThemeHelper.COL_INK)
		pick_pill.add_child(pick_lbl)

	# Perched Parchment Ribbon Header on top border
	var ribbon: PanelContainer = UiThemeHelper.make_ribbon_banner("Level Up! Pick 1", "icon_star.svg")
	wrapper.add_child(ribbon)
	_ribbon_label = ribbon.get_meta("title_label") as Label
