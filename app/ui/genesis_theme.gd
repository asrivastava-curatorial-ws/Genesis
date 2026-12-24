extends RefCounted

# The look of the whole program: a dark palette in GitHub's family of blues
# with amber for "here" and "do this" (addons/genesis/ui/gn_palette.gd has the
# colours, and a light and a high-contrast palette), JetBrains Mono or Inter,
# and room around things.
#
# Everything is built here in code and set on the root window once, so every
# panel, menu, dialog and tooltip follows it. Widgets ask for a variation by
# name (theme_type_variation) for the roles plain controls cannot tell apart:
# the amber main button, a step of the rail, a floating bar, a card.

const GnIcons := preload("res://addons/genesis/ui/gn_icons.gd")
const P := preload("res://addons/genesis/ui/gn_palette.gd")

# ---------------------------------------------------------------- type
const FONT_SIZE := 14
const SMALL := 13
const TINY := 12
const FACES := {
	"JetBrains Mono": "res://app/ui/fonts/JetBrainsMono-%s.ttf",
	"Inter": "res://app/ui/fonts/Inter-%s.ttf",
}
const WEIGHTS := {"regular": "Regular", "medium": "Medium", "semibold": "SemiBold", "bold": "Bold", "italic": "Italic"}
const RADIUS := 7

static var face := "JetBrains Mono"
static var _fonts := {}
static var _theme: Theme


## The interface's typeface in one of its weights: regular, medium, semibold, bold, italic.
static func font(weight := "regular", which := "") -> Font:
	var name: String = which if FACES.has(which) else face
	var key := name + "/" + weight
	if _fonts.has(key):
		return _fonts[key]
	var f: FontFile = load(str(FACES[name]) % WEIGHTS.get(weight, "Regular"))
	if f:
		f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		f.hinting = TextServer.HINTING_LIGHT
		f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
		f.generate_mipmaps = false
		# Anything the typeface does not draw (other scripts, emoji) comes from
		# the computer's own fonts.
		f.allow_system_fallback = true
	_fonts[key] = f
	return f


## Numbers, keys and the log are always in JetBrains Mono: columns line up.
static func mono(weight := "regular") -> Font:
	return font(weight, "JetBrains Mono")


## The theme, built once for the palette and typeface in use.
static func get_theme() -> Theme:
	if _theme == null:
		_theme = build()
	return _theme


## Takes a palette ("night", "contrast", "day") and a typeface; the next apply() shows them.
static func choose(palette: String, typeface: String) -> void:
	P.use(palette)
	face = typeface if FACES.has(typeface) else "JetBrains Mono"
	_theme = null


## Puts the theme on the whole program: the root window and everything in it,
## the fallback for anything drawn outside it, and the colour behind it all.
static func apply(tree: SceneTree) -> void:
	var t := get_theme()
	tree.root.theme = t
	ThemeDB.fallback_font = font()
	ThemeDB.fallback_font_size = FONT_SIZE
	RenderingServer.set_default_clear_color(P.BG)
	if not tree.node_added.is_connected(_on_node_added):
		tree.node_added.connect(_on_node_added)


## Lets go of the fonts and the theme while the renderer and the text server
## are still running (the program calls this as it closes). Held in static
## variables, they would otherwise be let go after both have shut down, which
## crashes the program on its way out.
static func release(tree: SceneTree) -> void:
	if tree and tree.node_added.is_connected(_on_node_added):
		tree.node_added.disconnect(_on_node_added)
	ThemeDB.fallback_font = null
	_fonts.clear()
	_theme = null


# Every dialog's main button is the amber one, and a button that removes or
# throws something away is red, without each dialog having to say so.
static func _on_node_added(node: Node) -> void:
	if node is AcceptDialog:
		# (Nothing behind the round corners.)
		(node as AcceptDialog).transparent_bg = true
		_style_dialog.call_deferred(node)


static func _style_dialog(d: AcceptDialog) -> void:
	if not is_instance_valid(d):
		return
	var ok := d.get_ok_button()
	if ok and ok.theme_type_variation == &"":
		var text := ok.text.to_lower()
		var danger := false
		for word in ["remove", "delete", "discard", "don't save", "replace"]:
			danger = danger or text.begins_with(word)
		if d is ConfirmationDialog:
			ok.theme_type_variation = &"DangerButton" if danger else &"PrimaryButton"


# ---------------------------------------------------------------- helpers
static func box(bg: Color, border := Color(0, 0, 0, 0), width := 0, radius := 0,
		margin_h := 0.0, margin_v := 0.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.corner_detail = 8
	s.anti_aliasing = true
	s.content_margin_left = margin_h
	s.content_margin_right = margin_h
	s.content_margin_top = margin_v
	s.content_margin_bottom = margin_v
	return s


static func empty(margin_h := 0.0, margin_v := 0.0) -> StyleBoxEmpty:
	var s := StyleBoxEmpty.new()
	s.content_margin_left = margin_h
	s.content_margin_right = margin_h
	s.content_margin_top = margin_v
	s.content_margin_bottom = margin_v
	return s


## Only an outline: what has the keyboard, what is under the mouse.
static func ring(colour: Color, width := 2, radius := RADIUS, grow := 0) -> StyleBoxFlat:
	var s := box(Color(0, 0, 0, 0), colour, width, radius)
	s.draw_center = false
	s.set_expand_margin_all(grow)
	return s


## A panel with a border on some sides only: "top", "bottom", "left", "right".
static func edged(bg: Color, sides: Array, margin_h := 0.0, margin_v := 0.0) -> StyleBoxFlat:
	var s := box(bg, P.LINE, 0, 0, margin_h, margin_v)
	s.anti_aliasing = false
	for side in sides:
		s.set("border_width_" + side, 1)
	return s


static func line(vertical := false, colour := Color(0, 0, 0, 0)) -> StyleBoxLine:
	var s := StyleBoxLine.new()
	s.color = colour if colour.a > 0.0 else P.LINE
	s.thickness = 1
	s.vertical = vertical
	return s


static func icon(name: String, size := 16, colour := Color(0, 0, 0, 0)) -> Texture2D:
	return GnIcons.tinted(name, size, colour if colour.a > 0.0 else P.SOFT)


# A small picture drawn from SVG text at `size` px (16-unit grid).
static func drawn(svg: String, size := 16) -> Texture2D:
	return DPITexture.create_from_string(svg, size / 16.0)


static func _hex(c: Color) -> String:
	return "#" + c.to_html(false)


# The same style for several states of several kinds of control.
static func _styles(t: Theme, types: Array, states: Dictionary) -> void:
	for type in types:
		for state in states:
			t.set_stylebox(state, type, states[state])


static func _colours(t: Theme, types: Array, colours: Dictionary) -> void:
	for type in types:
		for name in colours:
			t.set_color(name, type, colours[name])


# Words and icon of a button, by state.
static func _button_ink(t: Theme, types: Array, normal: Color, hover: Color, pressed: Color, disabled: Color) -> void:
	_colours(t, types, {
		"font_color": normal, "font_focus_color": normal, "font_hover_color": hover, "font_pressed_color": pressed,
		"font_hover_pressed_color": pressed, "font_disabled_color": disabled,
		"icon_normal_color": normal, "icon_focus_color": normal, "icon_hover_color": hover, "icon_pressed_color": pressed,
		"icon_hover_pressed_color": pressed, "icon_disabled_color": disabled,
	})


# ---------------------------------------------------------------- the theme
static func build() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = FONT_SIZE
	_text(t)
	_buttons(t)
	_inputs(t)
	_checks(t)
	_ranges(t)
	_lists(t)
	_containers(t)
	_popups(t)
	_windows(t)
	_labels(t)
	_button_kinds(t)
	_panel_kinds(t)
	return t


static func _text(t: Theme) -> void:
	t.set_color("font_color", "Label", P.FG)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0))
	t.set_constant("line_spacing", "Label", 4)
	t.set_color("default_color", "RichTextLabel", P.FG)
	t.set_color("font_selected_color", "RichTextLabel", P.FG)
	t.set_color("selection_color", "RichTextLabel", P.ACCENT_TINT)
	t.set_stylebox("normal", "RichTextLabel", empty())
	t.set_stylebox("focus", "RichTextLabel", empty())
	t.set_font("bold_font", "RichTextLabel", font("bold"))
	t.set_font("italics_font", "RichTextLabel", font("italic"))
	t.set_font("bold_italics_font", "RichTextLabel", font("bold"))
	t.set_font("mono_font", "RichTextLabel", mono())
	t.set_constant("line_separation", "RichTextLabel", 4)
	for k in ["font_color", "font_focus_color", "font_pressed_color"]:
		t.set_color(k, "LinkButton", P.ACCENT)
	t.set_color("font_hover_color", "LinkButton", P.FG)
	t.set_stylebox("focus", "LinkButton", empty())


static func _buttons(t: Theme) -> void:
	var types := ["Button", "MenuButton", "OptionButton", "ColorPickerButton"]
	_styles(t, types, {
		"normal": box(P.RAISED, P.LINE, 1, RADIUS, 13, 7),
		"hover": box(P.HOVER, P.LINE_STRONG, 1, RADIUS, 13, 7),
		"pressed": box(P.HOVER, P.LINE_STRONG, 1, RADIUS, 13, 7),
		"hover_pressed": box(P.HOVER, P.LINE_STRONG, 1, RADIUS, 13, 7),
		"disabled": box(Color(P.RAISED, 0.55), Color(P.LINE, 0.6), 1, RADIUS, 13, 7),
		"focus": ring(P.ACCENT, 2, RADIUS + 1, 1),
	})
	_button_ink(t, types, P.FG, P.FG, P.FG, P.OFF)
	for type in types:
		t.set_constant("h_separation", type, 8)
		t.set_font("font", type, font("medium"))
	# A button that stays down (something that is on) shows it in blue.
	for k in ["pressed", "hover_pressed"]:
		t.set_stylebox(k, "Button", box(P.ACCENT_TINT, P.ACCENT, 1, RADIUS, 13, 7))
	# Drop-downs look like the fields they stand among, with a chevron.
	var drop := box(P.FIELD, P.LINE, 1, RADIUS, 11, 7)
	var drop_hover := box(P.FIELD, P.LINE_STRONG, 1, RADIUS, 11, 7)
	_styles(t, ["OptionButton"], {"normal": drop, "hover": drop_hover, "pressed": drop_hover, "hover_pressed": drop_hover,
		"normal_mirrored": drop, "hover_mirrored": drop_hover, "pressed_mirrored": drop_hover,
		"disabled_mirrored": t.get_stylebox("disabled", "OptionButton")})
	t.set_font("font", "OptionButton", font())
	t.set_icon("arrow", "OptionButton", GnIcons.get_icon("chevron_down", 16))
	t.set_constant("modulate_arrow", "OptionButton", 1)
	t.set_constant("arrow_margin", "OptionButton", 9)
	# The menu bar along the top.
	t.set_stylebox("normal", "MenuBar", empty(9, 6))
	t.set_stylebox("disabled", "MenuBar", empty(9, 6))
	var menu_hover := box(P.HOVER, Color(0, 0, 0, 0), 0, 6, 9, 6)
	t.set_stylebox("hover", "MenuBar", menu_hover)
	t.set_stylebox("pressed", "MenuBar", menu_hover)
	t.set_color("font_color", "MenuBar", P.SOFT)
	for k in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(k, "MenuBar", P.FG)
	t.set_color("font_disabled_color", "MenuBar", P.OFF)
	t.set_constant("h_separation", "MenuBar", 0)


static func _inputs(t: Theme) -> void:
	var normal := box(P.FIELD, P.LINE, 1, RADIUS, 10, 7)
	var read_only := box(P.RAISED, P.LINE, 1, RADIUS, 10, 7)
	for type in ["LineEdit", "TextEdit"]:
		t.set_stylebox("normal", type, normal)
		t.set_stylebox("focus", type, ring(P.ACCENT, 2))
		t.set_stylebox("read_only", type, read_only)
		t.set_color("font_color", type, P.FG)
		t.set_color("font_selected_color", type, P.FG)
		t.set_color("font_placeholder_color", type, P.DIM)
		t.set_color("caret_color", type, P.BRAND_TEXT)
		t.set_color("selection_color", type, P.ACCENT_TINT)
	t.set_color("font_uneditable_color", "LineEdit", P.DIM)
	t.set_color("font_readonly_color", "TextEdit", P.DIM)
	t.set_color("background_color", "TextEdit", Color(0, 0, 0, 0))
	t.set_color("current_line_color", "TextEdit", Color(P.HOVER, 0.4))
	t.set_color("clear_button_color", "LineEdit", P.DIM)
	t.set_color("clear_button_color_pressed", "LineEdit", P.FG)
	t.set_icon("clear", "LineEdit", GnIcons.get_icon("close", 14))
	t.set_constant("caret_width", "LineEdit", 2)
	t.set_constant("minimum_character_width", "LineEdit", 4)
	# Number fields: the field, with small chevrons for up and down.
	for k in ["up", "up_hover", "up_pressed", "up_disabled"]:
		t.set_icon(k, "SpinBox", GnIcons.get_icon("chevron_up", 12))
	for k in ["down", "down_hover", "down_pressed", "down_disabled"]:
		t.set_icon(k, "SpinBox", GnIcons.get_icon("chevron_down", 12))
	for k in ["up_icon_modulate", "down_icon_modulate"]:
		t.set_color(k, "SpinBox", P.DIM)
	for k in ["up_hover_icon_modulate", "up_pressed_icon_modulate", "down_hover_icon_modulate", "down_pressed_icon_modulate"]:
		t.set_color(k, "SpinBox", P.FG)
	for k in ["up_disabled_icon_modulate", "down_disabled_icon_modulate"]:
		t.set_color(k, "SpinBox", P.OFF)
	for k in ["up_background", "down_background", "up_background_disabled", "down_background_disabled"]:
		t.set_stylebox(k, "SpinBox", empty(3, 0))
	for k in ["up_background_hovered", "down_background_hovered", "up_background_pressed", "down_background_pressed"]:
		t.set_stylebox(k, "SpinBox", box(P.HOVER, Color(0, 0, 0, 0), 0, 3, 3, 0))
	t.set_stylebox("field_and_buttons_separator", "SpinBox", empty())
	t.set_stylebox("up_down_buttons_separator", "SpinBox", empty())
	t.set_constant("buttons_width", "SpinBox", 16)
	t.set_constant("field_and_buttons_separation", "SpinBox", 0)
	t.set_constant("buttons_vertical_separation", "SpinBox", 0)
	t.set_constant("set_min_buttons_width_from_icons", "SpinBox", 1)
	# Without the chevrons, where three stand side by side.
	_kind(t, "PlainSpin", "SpinBox")
	var none := ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RGBA8))
	for k in ["up", "up_hover", "up_pressed", "up_disabled", "down", "down_hover", "down_pressed", "down_disabled", "updown"]:
		t.set_icon(k, "PlainSpin", none)
	for k in ["up_background", "down_background", "up_background_disabled", "down_background_disabled",
			"up_background_hovered", "down_background_hovered", "up_background_pressed", "down_background_pressed"]:
		t.set_stylebox(k, "PlainSpin", empty())
	t.set_constant("buttons_width", "PlainSpin", 0)
	t.set_constant("set_min_buttons_width_from_icons", "PlainSpin", 0)


# Tick boxes, radio buttons and switches, drawn for this theme.
static func _checks(t: Theme) -> void:
	var off := '<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18"><rect x="1" y="1" width="16" height="16" rx="4.5" fill="%s" stroke="%s" stroke-width="1.6"/></svg>'
	var on := '<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18"><rect x="0.4" y="0.4" width="17.2" height="17.2" rx="5" fill="%s"/><path d="M5 9.3 7.9 12.1l5.2-5.9" fill="none" stroke="%s" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"/></svg>'
	var r_off := '<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18"><circle cx="9" cy="9" r="7.7" fill="%s" stroke="%s" stroke-width="1.6"/></svg>'
	var r_on := '<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18"><circle cx="9" cy="9" r="8.5" fill="%s"/><circle cx="9" cy="9" r="3.3" fill="%s"/></svg>'
	var fill := _hex(P.ACCENT_FILL)
	var field := _hex(P.FIELD)
	var edge := _hex(P.LINE_STRONG)
	var faint := _hex(P.LINE)
	t.set_icon("unchecked", "CheckBox", drawn(off % [field, edge]))
	t.set_icon("unchecked_disabled", "CheckBox", drawn(off % [field, faint]))
	t.set_icon("checked", "CheckBox", drawn(on % [fill, "#ffffff"]))
	t.set_icon("checked_disabled", "CheckBox", drawn(on % [faint, _hex(P.OFF)]))
	t.set_icon("radio_unchecked", "CheckBox", drawn(r_off % [field, edge]))
	t.set_icon("radio_unchecked_disabled", "CheckBox", drawn(r_off % [field, faint]))
	t.set_icon("radio_checked", "CheckBox", drawn(r_on % [fill, "#ffffff"]))
	t.set_icon("radio_checked_disabled", "CheckBox", drawn(r_on % [faint, _hex(P.OFF)]))
	# Menus use the same marks.
	for k in ["checked", "checked_disabled", "unchecked", "unchecked_disabled",
			"radio_checked", "radio_checked_disabled", "radio_unchecked", "radio_unchecked_disabled"]:
		t.set_icon(k, "PopupMenu", t.get_icon(k, "CheckBox"))
	var sw := '<svg xmlns="http://www.w3.org/2000/svg" width="36" height="20"><rect x="0.8" y="0.8" width="34.4" height="18.4" rx="9.2" fill="%s" stroke="%s" stroke-width="1.4"/><circle cx="%s" cy="10" r="6.2" fill="%s"/></svg>'
	var sw_off := drawn(sw % [_hex(P.RAISED), edge, "10.2", _hex(P.DIM)])
	var sw_on := drawn(sw % [fill, fill, "25.8", "#ffffff"])
	var sw_off_dis := drawn(sw % [_hex(P.RAISED), faint, "10.2", _hex(P.OFF)])
	var sw_on_dis := drawn(sw % [faint, faint, "25.8", _hex(P.OFF)])
	for suffix in ["", "_mirrored"]:
		t.set_icon("unchecked" + suffix, "CheckButton", sw_off)
		t.set_icon("checked" + suffix, "CheckButton", sw_on)
		t.set_icon("unchecked_disabled" + suffix, "CheckButton", sw_off_dis)
		t.set_icon("checked_disabled" + suffix, "CheckButton", sw_on_dis)
	for type in ["CheckBox", "CheckButton"]:
		for k in ["normal", "pressed", "hover", "hover_pressed", "disabled"]:
			t.set_stylebox(k, type, empty(0, 5))
		t.set_stylebox("focus", type, ring(P.ACCENT, 2, 5, 2))
		t.set_color("font_color", type, P.FG)
		for k in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			t.set_color(k, type, P.FG)
		t.set_color("font_disabled_color", type, P.OFF)
		t.set_constant("h_separation", type, 10)
		t.set_font("font", type, font())
	for k in ["checkbox_checked_color", "checkbox_unchecked_color"]:
		t.set_color(k, "CheckBox", Color.WHITE)
	for k in ["button_checked_color", "button_unchecked_color"]:
		t.set_color(k, "CheckButton", Color.WHITE)


static func _ranges(t: Theme) -> void:
	# Sliders: a track you can see, filled in blue up to a round handle.
	var track := box(P.LINE, Color(0, 0, 0, 0), 0, 3)
	track.content_margin_top = 2.5
	track.content_margin_bottom = 2.5
	var filled := box(P.ACCENT_FILL, Color(0, 0, 0, 0), 0, 3)
	filled.content_margin_top = 2.5
	filled.content_margin_bottom = 2.5
	var filled_hot := box(P.ACCENT, Color(0, 0, 0, 0), 0, 3)
	filled_hot.content_margin_top = 2.5
	filled_hot.content_margin_bottom = 2.5
	var knob := '<svg xmlns="http://www.w3.org/2000/svg" width="20" height="20"><circle cx="10" cy="10" r="%s" fill="%s" stroke="%s" stroke-width="2"/></svg>'
	var knob_fill := "#ffffff"
	var knob_edge := _hex(P.ACCENT_FILL)
	for type in ["HSlider", "VSlider"]:
		t.set_stylebox("slider", type, track)
		t.set_stylebox("grabber_area", type, filled)
		t.set_stylebox("grabber_area_highlight", type, filled_hot)
		t.set_icon("grabber", type, drawn(knob % ["7", knob_fill, knob_edge]))
		t.set_icon("grabber_highlight", type, drawn(knob % ["8.5", knob_fill, _hex(P.ACCENT)]))
		t.set_icon("grabber_disabled", type, drawn(knob % ["7", _hex(P.OFF), _hex(P.LINE)]))
		t.set_constant("center_grabber", type, 1)
	# Progress: amber on the line colour (something is being made).
	var bar_bg := box(P.LINE, Color(0, 0, 0, 0), 0, 4)
	bar_bg.content_margin_top = 4
	bar_bg.content_margin_bottom = 4
	t.set_stylebox("background", "ProgressBar", bar_bg)
	t.set_stylebox("fill", "ProgressBar", box(P.BRAND, Color(0, 0, 0, 0), 0, 4))
	t.set_color("font_color", "ProgressBar", P.FG)
	t.set_font_size("font_size", "ProgressBar", SMALL)
	# Scroll bars: slim, and easy to see where you are.
	for type in ["VScrollBar", "HScrollBar"]:
		var vertical: bool = type == "VScrollBar"
		var track_box := empty(0, 0)
		if vertical:
			track_box.content_margin_left = 2
			track_box.content_margin_right = 2
		else:
			track_box.content_margin_top = 2
			track_box.content_margin_bottom = 2
		t.set_stylebox("scroll", type, track_box)
		t.set_stylebox("scroll_focus", type, track_box)
		for pair in [["grabber", Color(P.LINE_STRONG, 0.6)], ["grabber_highlight", P.LINE_STRONG], ["grabber_pressed", P.DIM]]:
			var g := box(pair[1], Color(0, 0, 0, 0), 0, 4)
			if vertical:
				g.content_margin_left = 3
				g.content_margin_right = 3
			else:
				g.content_margin_top = 3
				g.content_margin_bottom = 3
			t.set_stylebox(pair[0], type, g)
		var none := ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RGBA8))
		for k in ["increment", "increment_highlight", "increment_pressed", "decrement", "decrement_highlight", "decrement_pressed"]:
			t.set_icon(k, type, none)


static func _lists(t: Theme) -> void:
	# The scene list, file lists and grids of pictures.
	var selected := box(P.ACCENT_TINT, Color(0, 0, 0, 0), 0, 6)
	var selected_focus := box(P.ACCENT_TINT, P.ACCENT, 1, 6)
	var hovered := box(Color(P.HOVER, 0.6), Color(0, 0, 0, 0), 0, 6)
	for type in ["Tree", "ItemList"]:
		t.set_stylebox("panel", type, empty(2, 2))
		t.set_stylebox("focus", type, empty())
		t.set_stylebox("selected", type, selected)
		t.set_stylebox("selected_focus", type, selected_focus)
		t.set_stylebox("hovered", type, hovered)
		t.set_stylebox("hovered_selected", type, selected)
		t.set_stylebox("hovered_selected_focus", type, selected_focus)
		t.set_stylebox("cursor", type, ring(P.ACCENT, 1, 6))
		t.set_stylebox("cursor_unfocused", type, empty())
		t.set_color("font_color", type, P.FG)
		t.set_color("font_selected_color", type, P.FG)
		t.set_color("font_hovered_color", type, P.FG)
		t.set_color("font_hovered_selected_color", type, P.FG)
		t.set_color("guide_color", type, Color(0, 0, 0, 0))
	t.set_stylebox("hovered_dimmed", "Tree", hovered)
	t.set_color("font_hovered_dimmed_color", "Tree", P.SOFT)
	t.set_color("font_disabled_color", "Tree", P.OFF)
	t.set_color("drop_position_color", "Tree", P.ACCENT)
	t.set_color("relationship_line_color", "Tree", P.LINE)
	t.set_color("title_button_color", "Tree", P.SOFT)
	t.set_color("custom_button_font_highlight", "Tree", P.FG)
	for pair in [["draw_relationship_lines", 0], ["draw_guides", 0], ["v_separation", 5], ["h_separation", 6], ["item_margin", 16],
			["inner_item_margin_left", 4], ["inner_item_margin_right", 4], ["icon_h_separation", 8], ["button_margin", 3],
			["icon_max_width", 18], ["scroll_border", 20]]:
		t.set_constant(pair[0], "Tree", pair[1])
	t.set_icon("arrow", "Tree", icon("chevron_down", 16))
	t.set_icon("arrow_collapsed", "Tree", icon("chevron_right", 16))
	t.set_icon("arrow_collapsed_mirrored", "Tree", icon("chevron_left", 16))
	for k in ["checked", "unchecked", "checked_disabled", "unchecked_disabled"]:
		t.set_icon(k, "Tree", t.get_icon(k, "CheckBox"))
	t.set_icon("select_arrow", "Tree", icon("chevron_down", 12))
	t.set_icon("updown", "Tree", icon("sort", 12))
	var held := box(P.HOVER, Color(0, 0, 0, 0), 0, 5)
	t.set_stylebox("button_pressed", "Tree", held)
	t.set_stylebox("button_hover", "Tree", held)
	t.set_stylebox("custom_button", "Tree", empty(2, 0))
	t.set_stylebox("custom_button_hover", "Tree", held)
	t.set_stylebox("custom_button_pressed", "Tree", held)
	var head := edged(Color(0, 0, 0, 0), ["bottom"], 6, 5)
	for k in ["title_button_normal", "title_button_hover", "title_button_pressed"]:
		t.set_stylebox(k, "Tree", head)
	t.set_font("title_button_font", "Tree", font("semibold"))
	t.set_font_size("title_button_font_size", "Tree", SMALL)
	for pair in [["h_separation", 8], ["v_separation", 8], ["icon_margin", 6], ["line_separation", 2]]:
		t.set_constant(pair[0], "ItemList", pair[1])
	t.set_font_size("font_size", "ItemList", SMALL)


static func _containers(t: Theme) -> void:
	t.set_stylebox("panel", "Panel", box(P.PANEL))
	t.set_stylebox("panel", "PanelContainer", box(P.PANEL))
	t.set_stylebox("panel", "ScrollContainer", empty())
	t.set_stylebox("focus", "ScrollContainer", empty())
	for type in ["BoxContainer", "HBoxContainer", "VBoxContainer"]:
		t.set_constant("separation", type, 8)
	t.set_constant("h_separation", "GridContainer", 10)
	t.set_constant("v_separation", "GridContainer", 8)
	t.set_constant("h_separation", "HFlowContainer", 8)
	t.set_constant("v_separation", "HFlowContainer", 8)
	t.set_stylebox("separator", "HSeparator", line(false))
	t.set_stylebox("separator", "VSeparator", line(true))
	t.set_constant("separation", "HSeparator", 13)
	t.set_constant("separation", "VSeparator", 13)
	# Panels stand a little apart, with the window showing between them; the
	# gap is what is dragged to resize them, and lights up under the mouse.
	var none := ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RGBA8))
	for type in ["SplitContainer", "HSplitContainer", "VSplitContainer"]:
		t.set_constant("separation", type, 6)
		t.set_constant("minimum_grab_thickness", type, 8)
		t.set_constant("autohide", type, 0)
		t.set_stylebox("split_bar_background", type, empty())
		for k in ["grabber", "h_grabber", "v_grabber", "touch_dragger", "h_touch_dragger", "v_touch_dragger"]:
			t.set_icon(k, type, none)
	# Tabs: words, the open one on a raised tab.
	var tab := empty(13, 7)
	var tab_hover := box(Color(P.HOVER, 0.6), Color(0, 0, 0, 0), 0, RADIUS, 13, 7)
	var tab_on := box(P.RAISED, Color(0, 0, 0, 0), 0, RADIUS, 13, 7)
	for type in ["TabContainer", "TabBar"]:
		t.set_stylebox("tab_unselected", type, tab)
		t.set_stylebox("tab_hovered", type, tab_hover)
		t.set_stylebox("tab_selected", type, tab_on)
		t.set_stylebox("tab_disabled", type, tab)
		t.set_stylebox("tab_focus", type, empty())
		for pair in [["selected", P.FG], ["hovered", P.FG], ["unselected", P.SOFT]]:
			t.set_color("font_%s_color" % pair[0], type, pair[1])
			t.set_color("icon_%s_color" % pair[0], type, pair[1])
		t.set_color("font_disabled_color", type, P.OFF)
		t.set_font("font", type, font("medium"))
	t.set_stylebox("panel", "TabContainer", empty(0, 10))
	t.set_stylebox("tabbar_background", "TabContainer", empty())
	# Sections that fold: a chevron and a name, on a line of their own.
	var title := box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, RADIUS, 6, 7)
	var title_hover := box(P.RAISED, Color(0, 0, 0, 0), 0, RADIUS, 6, 7)
	for pair in [["title_panel", title], ["title_hover_panel", title_hover], ["title_collapsed_panel", title], ["title_collapsed_hover_panel", title_hover]]:
		t.set_stylebox(pair[0], "FoldableContainer", pair[1])
	var inside := empty(6, 6)
	inside.content_margin_bottom = 12
	t.set_stylebox("panel", "FoldableContainer", inside)
	t.set_stylebox("focus", "FoldableContainer", ring(P.ACCENT, 1))
	for k in ["font_color", "hover_font_color"]:
		t.set_color(k, "FoldableContainer", P.FG)
	t.set_color("collapsed_font_color", "FoldableContainer", P.SOFT)
	t.set_font("font", "FoldableContainer", font("semibold"))
	t.set_font_size("font_size", "FoldableContainer", FONT_SIZE)
	t.set_icon("expanded_arrow", "FoldableContainer", icon("chevron_down", 16))
	t.set_icon("folded_arrow", "FoldableContainer", icon("chevron_right", 16))
	t.set_icon("expanded_arrow_mirrored", "FoldableContainer", icon("chevron_down", 16))
	t.set_icon("folded_arrow_mirrored", "FoldableContainer", icon("chevron_left", 16))
	t.set_constant("h_separation", "FoldableContainer", 7)


static func _popups(t: Theme) -> void:
	var panel := box(P.RAISED, P.LINE_STRONG if not P.dark else P.LINE, 1, 9, 6, 6)
	panel.shadow_color = P.SHADOW
	panel.shadow_size = 18
	panel.shadow_offset = Vector2(0, 6)
	t.set_stylebox("panel", "PopupMenu", panel)
	t.set_stylebox("panel", "PopupPanel", panel)
	t.set_stylebox("hover", "PopupMenu", box(P.HOVER, Color(0, 0, 0, 0), 0, 6))
	var sep := line(false)
	sep.grow_begin = -6
	sep.grow_end = -6
	t.set_stylebox("separator", "PopupMenu", sep)
	t.set_stylebox("labeled_separator_left", "PopupMenu", sep)
	t.set_stylebox("labeled_separator_right", "PopupMenu", sep)
	t.set_color("font_color", "PopupMenu", P.FG)
	t.set_color("font_hover_color", "PopupMenu", P.FG)
	t.set_color("font_accelerator_color", "PopupMenu", P.DIM)
	t.set_color("font_disabled_color", "PopupMenu", P.OFF)
	t.set_color("font_separator_color", "PopupMenu", P.SOFT)
	for pair in [["v_separation", 11], ["h_separation", 10], ["item_start_padding", 12], ["item_end_padding", 14], ["icon_max_width", 18]]:
		t.set_constant(pair[0], "PopupMenu", pair[1])
	t.set_icon("submenu", "PopupMenu", icon("chevron_right", 14))
	t.set_icon("submenu_mirrored", "PopupMenu", icon("chevron_left", 14))
	t.set_icon("search", "PopupMenu", icon("search", 14))
	# Tooltips.
	var tip := box(P.RAISED, P.LINE_STRONG, 1, 7, 11, 8)
	tip.shadow_color = P.SHADOW
	tip.shadow_size = 10
	tip.shadow_offset = Vector2(0, 3)
	t.set_stylebox("panel", "TooltipPanel", tip)
	t.set_color("font_color", "TooltipLabel", P.FG)
	t.set_color("font_shadow_color", "TooltipLabel", Color(0, 0, 0, 0))
	t.set_font_size("font_size", "TooltipLabel", SMALL)


static func _windows(t: Theme) -> void:
	# Dialogs: a panel with a soft shadow; the title bar is part of the frame.
	var title_height := 42
	var frame := box(P.PANEL, P.LINE_STRONG if not P.dark else P.LINE, 1, 12)
	frame.set_expand_margin_all(1)
	frame.expand_margin_top = title_height
	frame.shadow_color = P.SHADOW
	frame.shadow_size = 32
	frame.shadow_offset = Vector2(0, 10)
	t.set_stylebox("embedded_border", "Window", frame)
	t.set_stylebox("embedded_unfocused_border", "Window", frame)
	t.set_font("title_font", "Window", font("semibold"))
	t.set_font_size("title_font_size", "Window", FONT_SIZE + 1)
	t.set_color("title_color", "Window", P.FG)
	t.set_constant("title_height", "Window", title_height)
	t.set_constant("close_h_offset", "Window", 28)
	t.set_constant("close_v_offset", "Window", 22)
	t.set_constant("resize_margin", "Window", 6)
	t.set_icon("close", "Window", icon("close", 18))
	t.set_icon("close_pressed", "Window", icon("close", 18, P.FG))
	# (Square at the top, where it meets the title bar.)
	var inside := box(P.PANEL, Color(0, 0, 0, 0), 0, 12, 20, 16)
	inside.corner_radius_top_left = 0
	inside.corner_radius_top_right = 0
	t.set_stylebox("panel", "AcceptDialog", inside)
	t.set_constant("buttons_separation", "AcceptDialog", 10)
	t.set_constant("buttons_min_height", "AcceptDialog", 38)
	t.set_constant("buttons_min_width", "AcceptDialog", 104)
	# The file picker that is used when the system has none of its own.
	for pair in [["folder", "folder"], ["file", "file"], ["parent_folder", "arrow_up"], ["back_folder", "arrow_left"],
			["forward_folder", "arrow_right"], ["reload", "refresh"], ["favorite", "star"], ["toggle_hidden", "eye"],
			["toggle_filename_filter", "filter"], ["thumbnail_mode", "layout_grid"], ["list_mode", "list"],
			["create_folder", "folder_plus"], ["sort", "sort"], ["favorite_up", "chevron_up"], ["favorite_down", "chevron_down"],
			["menu_copy_path", "copy"], ["menu_delete", "trash"], ["menu_new_folder", "folder_plus"], ["menu_refresh", "refresh"],
			["menu_show_in_file_manager", "folder_open"], ["menu_open_bundle", "folder_open"], ["clear", "close"],
			["load", "folder_open"], ["save", "save"]]:
		t.set_icon(pair[0], "FileDialog", icon(pair[1], 16))
	t.set_icon("file_thumbnail", "FileDialog", icon("file", 48))
	t.set_icon("folder_thumbnail", "FileDialog", icon("folder", 48))
	t.set_color("folder_icon_color", "FileDialog", P.ACCENT if P.dark else Color.WHITE)
	t.set_color("file_icon_color", "FileDialog", Color.WHITE)
	t.set_color("file_disabled_color", "FileDialog", P.OFF)
	t.set_constant("thumbnail_size", "FileDialog", 64)


# ---------------------------------------------------------------- roles
static func _kind(t: Theme, name: String, base: String) -> void:
	t.set_type_variation(name, base)


# Words, by what they are for.
static func _labels(t: Theme) -> void:
	for spec in [
			# name, colour, weight, size
			["MutedLabel", P.SOFT, "regular", FONT_SIZE],
			["SmallLabel", P.SOFT, "regular", SMALL],
			["NoteLabel", P.SOFT, "regular", SMALL],
			["HintLabel", P.DIM, "regular", SMALL],
			["SectionLabel", P.FG, "semibold", FONT_SIZE],
			["PageTitle", P.FG, "semibold", 17],
			["HeadingLabel", P.FG, "semibold", 18],
			["TitleLabel", P.FG, "bold", 34],
			["ErrorLabel", P.BAD, "medium", FONT_SIZE],
			["WarningLabel", P.WARN, "medium", FONT_SIZE],
			["SuccessLabel", P.GOOD, "medium", FONT_SIZE],
			["BrandLabel", P.BRAND_TEXT, "semibold", FONT_SIZE],
			["StatusLabel", P.SOFT, "regular", SMALL],
			["RailLabel", P.SOFT, "medium", TINY],
		]:
		_kind(t, spec[0], "Label")
		t.set_color("font_color", spec[0], spec[1])
		t.set_font("font", spec[0], font(spec[2]))
		t.set_font_size("font_size", spec[0], spec[3])
	_kind(t, "ValueLabel", "Label")
	t.set_color("font_color", "ValueLabel", P.FG)
	t.set_font("font", "ValueLabel", mono("medium"))
	t.set_font_size("font_size", "ValueLabel", SMALL)
	_kind(t, "KbdLabel", "Label")
	t.set_color("font_color", "KbdLabel", P.FG)
	t.set_font("font", "KbdLabel", mono("medium"))
	t.set_font_size("font_size", "KbdLabel", TINY)
	_kind(t, "SearchField", "LineEdit")
	# The log: in columns, on the panel.
	_kind(t, "LogText", "RichTextLabel")
	for k in ["normal_font_size", "bold_font_size", "mono_font_size"]:
		t.set_font_size(k, "LogText", SMALL)
	t.set_font("normal_font", "LogText", mono())
	t.set_color("default_color", "LogText", P.SOFT)


static func _button_kinds(t: Theme) -> void:
	# The amber button: the one main thing to do here.
	_kind(t, "PrimaryButton", "Button")
	_styles(t, ["PrimaryButton"], {
		"normal": box(P.BRAND, Color(0, 0, 0, 0), 0, RADIUS, 16, 8),
		"hover": box(P.BRAND_HOVER, Color(0, 0, 0, 0), 0, RADIUS, 16, 8),
		"pressed": box(P.BRAND_PRESS, Color(0, 0, 0, 0), 0, RADIUS, 16, 8),
		"hover_pressed": box(P.BRAND_PRESS, Color(0, 0, 0, 0), 0, RADIUS, 16, 8),
		"disabled": box(P.RAISED, P.LINE, 1, RADIUS, 16, 8),
	})
	_button_ink(t, ["PrimaryButton"], P.ON_BRAND, P.ON_BRAND, P.ON_BRAND, P.OFF)
	t.set_font("font", "PrimaryButton", font("semibold"))
	# The red one: removes or throws something away.
	_kind(t, "DangerButton", "Button")
	var red := Color("#c9303a")
	_styles(t, ["DangerButton"], {
		"hover": box(red, Color(0, 0, 0, 0), 0, RADIUS, 13, 7),
		"pressed": box(red.darkened(0.15), Color(0, 0, 0, 0), 0, RADIUS, 13, 7),
		"hover_pressed": box(red, Color(0, 0, 0, 0), 0, RADIUS, 13, 7),
	})
	_button_ink(t, ["DangerButton"], P.BAD, Color.WHITE, Color.WHITE, P.OFF)
	t.set_font("font", "DangerButton", font("semibold"))
	# Icon buttons on bars and headers: no frame until the mouse is on them.
	var quiet_hover := box(P.HOVER, Color(0, 0, 0, 0), 0, 6, 8, 6)
	var quiet_on := box(P.ACCENT_TINT, P.ACCENT, 1, 6, 8, 6)
	for name in ["ToolButton", "ToolMenuButton"]:
		_kind(t, name, "Button" if name == "ToolButton" else "MenuButton")
		_styles(t, [name], {"normal": empty(8, 6), "hover": quiet_hover, "pressed": quiet_on if name == "ToolButton" else quiet_hover,
			"hover_pressed": quiet_on if name == "ToolButton" else quiet_hover, "disabled": empty(8, 6)})
		_button_ink(t, [name], P.SOFT, P.FG, P.FG, P.OFF)
	# Words that do something, as a link.
	_kind(t, "TextButton", "Button")
	_styles(t, ["TextButton"], {"normal": empty(8, 6), "hover": quiet_hover, "pressed": quiet_hover, "hover_pressed": quiet_hover, "disabled": empty(8, 6)})
	_button_ink(t, ["TextButton"], P.ACCENT, P.FG, P.FG, P.OFF)
	# A step of the rail: its icon over its name; where you are is lit in amber.
	_kind(t, "RailButton", "Button")
	var lit := box(P.BRAND_TINT, P.BRAND, 0, 9, 4, 8)
	_styles(t, ["RailButton"], {"normal": empty(4, 8), "hover": box(P.RAISED, Color(0, 0, 0, 0), 0, 9, 4, 8), "pressed": lit, "hover_pressed": lit,
		"disabled": empty(4, 8), "focus": empty()})
	_button_ink(t, ["RailButton"], P.SOFT, P.FG, P.BRAND_TEXT, P.OFF)
	t.set_font_size("font_size", "RailButton", TINY)
	t.set_font("font", "RailButton", font("medium"))
	t.set_constant("h_separation", "RailButton", 0)
	# (The Godot editor's dock and older code know the rail's buttons by this name.)
	_kind(t, "ActivityButton", "RailButton")
	# One of a few choices side by side; the bar they stand on is "Segment".
	_kind(t, "SegmentButton", "Button")
	var picked := box(P.HOVER, P.LINE_STRONG, 1, 6, 12, 5)
	_styles(t, ["SegmentButton"], {"normal": empty(12, 5), "hover": box(P.RAISED, Color(0, 0, 0, 0), 0, 6, 12, 5), "pressed": picked, "hover_pressed": picked,
		"disabled": empty(12, 5), "focus": empty()})
	_button_ink(t, ["SegmentButton"], P.SOFT, P.FG, P.FG, P.OFF)
	# The modes along the top: as above, the open one lit.
	_kind(t, "ModeButton", "SegmentButton")
	var mode_on := box(P.BRAND, Color(0, 0, 0, 0), 0, 7, 16, 6)
	_styles(t, ["ModeButton"], {"normal": empty(16, 6), "hover": box(P.RAISED, Color(0, 0, 0, 0), 0, 7, 16, 6), "pressed": mode_on, "hover_pressed": mode_on})
	_button_ink(t, ["ModeButton"], P.SOFT, P.FG, P.ON_BRAND, P.OFF)
	t.set_font("font", "ModeButton", font("semibold"))
	# Status bar items.
	_kind(t, "StatusButton", "Button")
	var status_hover := box(P.HOVER, Color(0, 0, 0, 0), 0, 5, 9, 3)
	_styles(t, ["StatusButton"], {"normal": empty(9, 3), "hover": status_hover, "pressed": status_hover, "hover_pressed": status_hover, "focus": empty()})
	_button_ink(t, ["StatusButton"], P.SOFT, P.FG, P.FG, P.OFF)
	t.set_font_size("font_size", "StatusButton", SMALL)
	t.set_font("font", "StatusButton", font())
	# Kinds of things to show: rounded, the chosen one filled.
	_kind(t, "ChipButton", "Button")
	var chip_on := box(P.ACCENT_FILL, Color(0, 0, 0, 0), 0, 15, 13, 5)
	_styles(t, ["ChipButton"], {"normal": box(P.RAISED, P.LINE, 1, 15, 13, 5), "hover": box(P.HOVER, P.LINE_STRONG, 1, 15, 13, 5),
		"pressed": chip_on, "hover_pressed": chip_on})
	_button_ink(t, ["ChipButton"], P.SOFT, P.FG, Color.WHITE, P.OFF)
	t.set_font_size("font_size", "ChipButton", SMALL)
	# A card that is a button: a project, a demo, a choice of quality.
	_kind(t, "CardButton", "Button")
	_styles(t, ["CardButton"], {
		"normal": box(P.RAISED, P.LINE, 1, 11, 12, 12), "hover": box(P.HOVER, P.LINE_STRONG, 1, 11, 12, 12),
		"pressed": box(P.BRAND_TINT, P.BRAND, 2, 11, 12, 12), "hover_pressed": box(P.BRAND_TINT, P.BRAND, 2, 11, 12, 12),
		"disabled": box(Color(P.RAISED, 0.5), P.LINE, 1, 11, 12, 12), "focus": ring(P.ACCENT, 2, 12, 1),
	})


# Panels, by where they are.
static func _panel_kinds(t: Theme) -> void:
	for spec in [
			["SideBar", box(P.PANEL, P.LINE, 1, 12)],
			["EditorPanel", box(P.BG)],
			["Backdrop", box(P.BG)],
			["TopBar", box(P.PANEL, P.LINE, 0, 0, 10, 6)],
			["TitleBar", box(P.PANEL, P.LINE, 0, 0, 10, 6)],
			["ToolBar", box(P.PANEL, P.LINE, 0, 0, 10, 6)],
			["StatusBar", box(P.PANEL, P.LINE, 0, 0, 6, 3)],
			["Rail", empty(5, 6)],
			["ActivityBar", empty(5, 6)],
			["PanelHeader", empty(16, 12)],
			["SectionBar", empty(10, 6)],
			["Card", box(P.RAISED, P.LINE, 1, 10, 14, 12)],
			["HoverCard", box(P.HOVER, P.LINE_STRONG, 1, 10, 14, 12)],
			["Well", box(P.FIELD, P.LINE, 1, 9, 10, 8)],
			["Segment", box(P.FIELD, P.LINE, 1, 9, 3, 3)],
			["Overlay", box(P.VEIL, P.LINE, 1, 11, 6, 5)],
			["Notice", box(P.BRAND_TINT, P.BRAND, 1, 10, 14, 12)],
			["Popover", box(P.PANEL, P.LINE_STRONG, 1, 13, 8, 8)],
		]:
		_kind(t, spec[0], "PanelContainer")
		t.set_stylebox("panel", spec[0], spec[1])
	for name in ["TopBar", "TitleBar", "ToolBar"]:
		(t.get_stylebox("panel", name) as StyleBoxFlat).border_width_bottom = 1
	(t.get_stylebox("panel", "StatusBar") as StyleBoxFlat).border_width_top = 1
	var floating := t.get_stylebox("panel", "Overlay") as StyleBoxFlat
	floating.shadow_color = Color(P.SHADOW, 0.28)
	floating.shadow_size = 5
	floating.shadow_offset = Vector2(0, 2)
	var popover := t.get_stylebox("panel", "Popover") as StyleBoxFlat
	popover.shadow_color = Color(P.SHADOW, 0.4)
	popover.shadow_size = 12
	popover.shadow_offset = Vector2(0, 5)
	# A key on the keyboard: a small raised cap.
	_kind(t, "Kbd", "PanelContainer")
	var kbd := box(P.RAISED, P.LINE_STRONG, 1, 5, 7, 2)
	kbd.border_width_bottom = 2
	t.set_stylebox("panel", "Kbd", kbd)
	# A page of the panel: room around what is on it.
	_kind(t, "PageScroll", "ScrollContainer")
	var page := empty(16, 4)
	page.content_margin_right = 12
	page.content_margin_bottom = 22
	t.set_stylebox("panel", "PageScroll", page)
