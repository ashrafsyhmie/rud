class_name UiThemeHelper
extends RefCounted

## RUD Game Design Style Guide UI System (`references/ui/RUD Game Design Style Guide Board.png`).
##
## Palette:
##   Primary   : Gold #F7C25A, Orange #EF8D3A, Leaf #7FC35A, Emerald #4E9F6E
##   Secondary : XP Blue #5BA8FF, Crystal #A07BEF, Heart Coral #FF6B6B, Aqua #5DD4D6
##   Neutral   : Ink #2E1F14, Wood #5B3E2B, Taupe #9F7A5A, Parchment #E8D9C2, Cream #FFF8E6
## Typography  : Baloo 2 Bold/SemiBold (Headings & Buttons), Nunito Medium/Bold (Body & Readouts)

const SVG_DIR: String = "res://assets/ui/style_guide/"
const KENNEY_DIR: String = "res://assets/ui/kenney/"
const SFX_DIR: String = "res://assets/audio/ui/"
const FONT_BALOO_PATH: String = "res://assets/fonts/Baloo2-Variable.ttf"
const FONT_NUNITO_PATH: String = "res://assets/fonts/Nunito-Variable.ttf"

# Style Guide Palette Constants
const COL_GOLD: Color = Color("#F7C25A")
const COL_ORANGE: Color = Color("#EF8D3A")
const COL_LEAF: Color = Color("#7FC35A")
const COL_EMERALD: Color = Color("#4E9F6E")
const COL_XP_BLUE: Color = Color("#5BA8FF")
const COL_CRYSTAL: Color = Color("#A07BEF")
const COL_CORAL: Color = Color("#FF6B6B")
const COL_AQUA: Color = Color("#5DD4D6")

const COL_INK: Color = Color("#2E1F14")
const COL_WOOD: Color = Color("#5B3E2B")
const COL_TAUPE: Color = Color("#9F7A5A")
const COL_PARCHMENT: Color = Color("#E8D9C2")
const COL_CREAM: Color = Color("#FFF8E6")

# Backwards-compatible aliases used across panels
const COL_DARK_TEXT: Color = COL_INK
const COL_PANEL_ALT: Color = COL_PARCHMENT
const COL_FOREST: Color = COL_EMERALD
const COL_HEART_FULL: Color = COL_CORAL
const COL_HEART_HALF: Color = COL_ORANGE
const COL_HEART_EMPTY: Color = Color("#6E5648")
const COL_CORRECT: Color = COL_LEAF
const COL_WRONG: Color = COL_CORAL

static var _baloo_bold: Font
static var _nunito_bold: Font
static var _nunito_regular: Font
static var _shared_theme: Theme


static func get_heading_font() -> Font:
	if _baloo_bold == null and ResourceLoader.exists(FONT_BALOO_PATH):
		var base_f: FontFile = load(FONT_BALOO_PATH) as FontFile
		if base_f != null:
			var fv: FontVariation = FontVariation.new()
			fv.base_font = base_f
			fv.variation_opentype = {"wght": 800}
			fv.variation_embolden = 0.32
			_baloo_bold = fv
	return _baloo_bold


static func get_body_font(bold: bool = true) -> Font:
	var cached: Font = _nunito_bold if bold else _nunito_regular
	if cached != null:
		return cached
	if ResourceLoader.exists(FONT_NUNITO_PATH):
		var base_f: FontFile = load(FONT_NUNITO_PATH) as FontFile
		if base_f != null:
			var fv: FontVariation = FontVariation.new()
			fv.base_font = base_f
			fv.variation_opentype = {"wght": 750 if bold else 600}
			fv.variation_embolden = 0.20 if bold else 0.05
			if bold:
				_nunito_bold = fv
			else:
				_nunito_regular = fv
			return fv
	return null


static func build_global_theme() -> Theme:
	if _shared_theme != null:
		return _shared_theme
	var t: Theme = Theme.new()
	var body_f: Font = get_body_font(true)
	var head_f: Font = get_heading_font()
	if body_f != null:
		t.default_font = body_f
		t.default_font_size = 16
	if head_f != null:
		t.set_font("font", "Button", head_f)
	_shared_theme = t
	return t


static func style_heading(lbl: Label, size: int = 26, color: Color = COL_INK, outline: bool = false) -> void:
	var f: Font = get_heading_font()
	if f != null:
		lbl.add_theme_font_override("font", f)
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	if outline:
		lbl.add_theme_color_override("font_outline_color", COL_INK)
		lbl.add_theme_constant_override("outline_size", 6)


static func style_body(lbl: Label, size: int = 16, color: Color = COL_INK, bold: bool = true, outline: bool = false) -> void:
	var f: Font = get_body_font(bold)
	if f != null:
		lbl.add_theme_font_override("font", f)
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	if outline:
		lbl.add_theme_color_override("font_outline_color", COL_INK)
		lbl.add_theme_constant_override("outline_size", 5)


## Warm Cream Style-Guide Board Card (#FFF8E6 surface, #5B3E2B wood border + soft shadow).
static func make_panel_style(variant: String = "cream", pad_h: float = 20.0, pad_v: float = 16.0) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	match variant:
		"sand", "parchment":
			sb.bg_color = COL_PARCHMENT
			sb.border_color = COL_WOOD
		"wood_tab":
			sb.bg_color = COL_WOOD
			sb.border_color = COL_INK
		"ribbon":
			sb.bg_color = Color("#F5E4C8")
			sb.border_color = COL_WOOD
		"dark_pill":
			sb.bg_color = Color(0.18, 0.12, 0.08, 0.84)
			sb.border_color = COL_WOOD
		"slot_outer":
			sb.bg_color = COL_GOLD
			sb.border_color = COL_INK
		"slot_inner":
			sb.bg_color = Color("#6A4933")
			sb.border_color = Color("#3E281B")
		"correct":
			sb.bg_color = Color("#EAF9E2")
			sb.border_color = COL_EMERALD
		"wrong":
			sb.bg_color = Color("#FFF0EE")
			sb.border_color = COL_CORAL
		"orange":
			sb.bg_color = COL_CREAM
			sb.border_color = COL_ORANGE
		_:
			sb.bg_color = COL_CREAM
			sb.border_color = COL_WOOD

	var radius: int = 999 if (variant == "ribbon" or variant == "dark_pill") else (12 if variant.begins_with("slot") else 18)
	sb.set_corner_radius_all(radius)
	sb.border_width_left = 3
	sb.border_width_right = 3
	sb.border_width_top = 3
	sb.border_width_bottom = 6 if variant in ["cream", "forest", "orange", "ribbon"] else 3
	sb.shadow_color = Color(0.12, 0.07, 0.03, 0.22)
	sb.shadow_size = 6 if variant in ["cream", "forest", "orange"] else 0
	sb.shadow_offset = Vector2(0.0, 3.0)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


static func make_card_style(bg: Color, border: Color, border_width: int = 3, radius: int = 16) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.border_width_bottom = border_width + 2
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 16.0
	sb.content_margin_right = 16.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 12.0
	return sb


## Styles a Button as a full stadium Pill Button matching `[▷ Play]` (primary gold),
## `[⚙ Options]` / `[← Back]` (secondary cream), or Parchment Upgrade Cards (`is_card = true`).
static func style_button(
	btn: Button,
	bg: Color = COL_GOLD,
	border: Color = COL_INK,
	icon_file: String = "",
	is_card: bool = false
) -> void:
	var is_primary: bool = bg.is_equal_approx(COL_GOLD)
	var is_parchment: bool = bg.is_equal_approx(COL_PARCHMENT)
	var radius: int = 20 if is_card else 999
	var head_f: Font = get_heading_font()
	if head_f != null:
		btn.add_theme_font_override("font", head_f)

	var main_col: Color = COL_GOLD if is_primary else (COL_PARCHMENT if is_parchment else COL_CREAM)
	var hov_col: Color = main_col.lightened(0.09) if not is_parchment else COL_CREAM
	var lip_col: Color = Color("#C97E22") if is_primary else COL_TAUPE
	var stroke_col: Color = COL_INK if is_primary else (border if not border.is_equal_approx(COL_INK) else COL_WOOD)

	btn.add_theme_stylebox_override("normal", _pill_box(main_col, stroke_col, lip_col, radius, 20.0, 9.0, 12.0, 4))
	btn.add_theme_stylebox_override("hover", _pill_box(hov_col, COL_INK, lip_col, radius, 20.0, 9.0, 12.0, 4))
	btn.add_theme_stylebox_override("focus", _pill_box(main_col, COL_ORANGE, COL_ORANGE.darkened(0.22), radius, 20.0, 9.0, 12.0, 4))
	btn.add_theme_stylebox_override("pressed", _pill_box(main_col.darkened(0.07), stroke_col, stroke_col, radius, 20.0, 11.0, 10.0, 2))
	btn.add_theme_stylebox_override("disabled", _pill_box(Color("#D8CFC2"), Color("#8C7B6B"), Color("#8C7B6B"), radius, 20.0, 10.0, 10.0, 2))

	btn.add_theme_color_override("font_color", COL_INK)
	btn.add_theme_color_override("font_hover_color", COL_INK)
	btn.add_theme_color_override("font_focus_color", COL_INK)
	btn.add_theme_color_override("font_pressed_color", COL_INK)
	btn.add_theme_color_override("font_disabled_color", Color("#7A6A5C"))
	btn.add_theme_font_size_override("font_size", 19 if is_primary else 17)

	if not icon_file.is_empty():
		var ic: Texture2D = load_icon(icon_file)
		if ic != null:
			btn.icon = ic
			btn.expand_icon = true
			btn.add_theme_constant_override("icon_max_width", 22)
			btn.add_theme_constant_override("h_separation", 8)

	_attach_ui_sfx(btn, "click-a.ogg")


## Styles a capsule ProgressBar matching the Leaf Bar (#7FC35A), XP Bar (#5BA8FF),
## or Boss Bar (#EF8D3A) on `RUD Game Design Style Guide Board.png`.
static func style_progress_bar(bar: ProgressBar, fill_variant: String = "leaf") -> void:
	var trough: StyleBoxFlat = StyleBoxFlat.new()
	trough.bg_color = Color("#463325")
	trough.border_color = COL_INK
	trough.set_border_width_all(3)
	trough.set_corner_radius_all(999)
	bar.add_theme_stylebox_override("background", trough)

	var fill_col: Color = COL_LEAF
	if fill_variant == "xp" or fill_variant == "blue":
		fill_col = COL_XP_BLUE
	elif fill_variant == "pumpkin" or fill_variant == "orange":
		fill_col = COL_ORANGE
	elif fill_variant == "coral":
		fill_col = COL_CORAL

	# Inset fill cleanly inside the 3px dark trough border with zero mid-bar vertical black stroke
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = fill_col
	fill.border_color = Color(0.0, 0.0, 0.0, 0.0)
	fill.set_border_width_all(3)
	fill.set_corner_radius_all(999)
	bar.add_theme_stylebox_override("fill", fill)


static func style_checkbox(chk: CheckButton) -> void:
	var on_tex: Texture2D = load_icon("icon_check.svg")
	var off_tex: Texture2D = load_icon("icon_check_off.svg")
	if off_tex == null:
		off_tex = load_icon("check_off.png")
	if on_tex != null and off_tex != null:
		chk.add_theme_icon_override("checked", on_tex)
		chk.add_theme_icon_override("unchecked", off_tex)
	var f: Font = get_body_font(true)
	if f != null:
		chk.add_theme_font_override("font", f)
	chk.custom_minimum_size.y = 50.0
	var sb_norm: StyleBoxFlat = _pill_box(COL_PARCHMENT, COL_WOOD, COL_TAUPE, 16, 16.0, 8.0, 10.0, 4)
	var sb_hov: StyleBoxFlat = _pill_box(COL_PARCHMENT.lightened(0.06), COL_INK, COL_TAUPE, 16, 16.0, 8.0, 10.0, 4)
	var sb_foc: StyleBoxFlat = _pill_box(COL_PARCHMENT.lightened(0.04), COL_ORANGE, COL_ORANGE.darkened(0.22), 16, 16.0, 8.0, 10.0, 4)
	chk.add_theme_stylebox_override("normal", sb_norm)
	chk.add_theme_stylebox_override("pressed", sb_norm)
	chk.add_theme_stylebox_override("hover", sb_hov)
	chk.add_theme_stylebox_override("hover_pressed", sb_hov)
	chk.add_theme_stylebox_override("focus", sb_foc)
	chk.add_theme_color_override("font_color", COL_INK)
	chk.add_theme_color_override("font_hover_color", COL_INK)
	chk.add_theme_color_override("font_pressed_color", COL_INK)
	chk.add_theme_color_override("font_focus_color", COL_INK)
	chk.add_theme_font_size_override("font_size", 16)
	_attach_ui_sfx(chk, "switch-a.ogg")


static func style_slider(slider: HSlider) -> void:
	var grab: Texture2D = load_icon("icon_coin.svg")
	if grab != null:
		slider.add_theme_icon_override("grabber", grab)
		slider.add_theme_icon_override("grabber_highlight", grab)
	var track: StyleBoxFlat = StyleBoxFlat.new()
	track.bg_color = Color("#463325")
	track.border_color = COL_INK
	track.set_border_width_all(2)
	track.set_corner_radius_all(999)
	track.content_margin_top = 7.0
	track.content_margin_bottom = 7.0
	slider.add_theme_stylebox_override("slider", track)

	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = COL_GOLD
	fill.border_color = COL_INK
	fill.set_border_width_all(2)
	fill.set_corner_radius_all(999)
	fill.content_margin_top = 7.0
	fill.content_margin_bottom = 7.0
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)


## Builds a floating Parchment Ribbon Header (`#E8D9C2` pill with `#5B3E2B` border),
## matching the section headers ("Color Palette", "UI Style", "Typography") on the board.
static func make_ribbon_banner(title_text: String, icon_name: String = "") -> PanelContainer:
	var ribbon: PanelContainer = PanelContainer.new()
	ribbon.anchor_left = 0.5
	ribbon.anchor_right = 0.5
	ribbon.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ribbon.offset_top = 0.0
	ribbon.add_theme_stylebox_override("panel", make_panel_style("ribbon", 24.0, 6.0))

	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	ribbon.add_child(row)

	var tr: TextureRect = null
	if not icon_name.is_empty():
		tr = make_icon_rect(icon_name, Vector2(24.0, 24.0))
		row.add_child(tr)

	var lbl: Label = Label.new()
	lbl.text = title_text
	style_heading(lbl, 22, COL_INK)
	row.add_child(lbl)

	ribbon.set_meta("icon_rect", tr)
	ribbon.set_meta("title_label", lbl)
	return ribbon


## Builds a Wooden-Gold Framed Item Slot (`[Sword]`, `[Potion]`, `[Shield]`) from the Style Guide.
static func make_wooden_item_slot(icon_name: String, initial_badge: String = "") -> Dictionary:
	var outer: PanelContainer = PanelContainer.new()
	outer.custom_minimum_size = Vector2(64.0, 64.0)
	outer.add_theme_stylebox_override("panel", make_panel_style("slot_outer", 4.0, 4.0))

	var inner: PanelContainer = PanelContainer.new()
	inner.add_theme_stylebox_override("panel", make_panel_style("slot_inner", 6.0, 6.0))
	outer.add_child(inner)

	var stack: Control = Control.new()
	stack.custom_minimum_size = Vector2(44.0, 44.0)
	inner.add_child(stack)

	var icon_rect: TextureRect = make_icon_rect(icon_name, Vector2(38.0, 38.0))
	icon_rect.set_anchors_preset(Control.PRESET_CENTER)
	icon_rect.offset_left = -19.0
	icon_rect.offset_right = 19.0
	icon_rect.offset_top = -19.0
	icon_rect.offset_bottom = 19.0
	stack.add_child(icon_rect)

	var badge: Label = Label.new()
	badge.text = initial_badge
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	badge.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	badge.set_anchors_preset(Control.PRESET_FULL_RECT)
	badge.offset_right = 2.0
	badge.offset_bottom = 4.0
	style_heading(badge, 14, COL_CREAM, true)
	stack.add_child(badge)

	return {"slot": outer, "badge": badge, "icon": icon_rect}


static func make_dark_counter_pill(icon_name: String, initial_text: String) -> Dictionary:
	var pill: PanelContainer = PanelContainer.new()
	pill.custom_minimum_size = Vector2(74.0, 42.0)
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_theme_stylebox_override("panel", make_panel_style("dark_pill", 14.0, 5.0))

	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 7)
	pill.add_child(row)

	var icon_rect: TextureRect = make_icon_rect(icon_name, Vector2(22.0, 22.0))
	icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon_rect)

	var lbl: Label = Label.new()
	lbl.text = initial_text
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	style_heading(lbl, 17, COL_CREAM)
	row.add_child(lbl)

	return {"pill": pill, "label": lbl}


static func make_icon_rect(file_name: String, min_size: Vector2 = Vector2(28.0, 28.0)) -> TextureRect:
	var tr: TextureRect = TextureRect.new()
	tr.texture = load_icon(file_name)
	tr.custom_minimum_size = min_size
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return tr


static func make_divider() -> ColorRect:
	var line: ColorRect = ColorRect.new()
	line.color = COL_PARCHMENT.darkened(0.08)
	line.custom_minimum_size = Vector2(0.0, 3.0)
	return line


static func make_heart_tile_style(state_key: String) -> StyleBoxFlat:
	# Kept for unit-test backward compatibility; HUD now uses sculpted heart SVGs directly.
	var col: Color = COL_CORAL if state_key == "full" else (COL_ORANGE if state_key == "half" else COL_HEART_EMPTY)
	return make_card_style(col, COL_INK, 2, 12)


static func load_icon(file_name: String) -> Texture2D:
	for folder: String in [SVG_DIR, KENNEY_DIR]:
		var full: String = folder + file_name
		if ResourceLoader.exists(full):
			return load(full) as Texture2D
	# Map legacy icon requests cleanly to new Style Guide SVGs
	if file_name == "icon_star_gold.png":
		return load_icon("icon_star.svg")
	if file_name == "icon_check_green.png":
		return load_icon("icon_check.svg")
	if file_name == "icon_cross_red.png":
		return load_icon("icon_cross.svg")
	return null


static func _pill_box(bg: Color, border: Color, bottom_lip: Color, radius: int, pad_h: float, pad_t: float, pad_b: float, lip_px: int) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 3
	sb.border_width_right = 3
	sb.border_width_top = 3
	sb.border_width_bottom = 3 + lip_px
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(bottom_lip.r, bottom_lip.g, bottom_lip.b, 0.35)
	sb.shadow_size = 2
	sb.shadow_offset = Vector2(0.0, 2.0)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_t
	sb.content_margin_bottom = pad_b
	return sb


static func _attach_ui_sfx(btn: BaseButton, sfx_file: String) -> void:
	if btn.has_meta("rud_sfx_bound"):
		return
	btn.set_meta("rud_sfx_bound", true)
	var sfx_path: String = SFX_DIR + sfx_file
	if not ResourceLoader.exists(sfx_path):
		return
	var stream: AudioStream = load(sfx_path) as AudioStream
	if stream == null:
		return
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = -6.0
	btn.add_child(player)
	btn.pressed.connect(func() -> void:
		if DisplayServer.get_name() != "headless":
			player.play()
	)
