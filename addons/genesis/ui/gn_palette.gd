@tool
extends RefCounted

# The interface's colours, by what they are for. Everything that draws takes
# its colours from here, so the whole program changes together when another
# palette is chosen (Preferences > Appearance).
#
# Two rules hold in every palette, and are checked by the tests:
#   - words you read (FG, SOFT) stand at least 7:1 against what they are on;
#   - words you may want to read (DIM: hints, placeholders) at least 4.5:1.
#
# Amber is the one colour of the program itself: a lit bay window, which is
# what an oriel is. It marks where you are and the one main thing to do. Blue
# is what is selected; green, orange and red say good, look here, and wrong.

const PALETTES := {
	"night": {
		"label": "Night",
		"dark": true,
		"bg": "#0a0e13", "panel": "#131a22", "raised": "#1d2630", "hover": "#2a3643", "field": "#0c1117",
		"line": "#2b3643", "line_strong": "#526274",
		"fg": "#f4f7fb", "soft": "#cbd5e0", "dim": "#9fadbc", "off": "#667483",
		"accent": "#58a6ff", "accent_fill": "#1f6feb", "accent_tint": "#1f6feb40",
		"brand": "#ffb340", "brand_hover": "#ffc56b", "brand_press": "#e89a22", "brand_text": "#ffb340", "on_brand": "#1b1202", "brand_tint": "#ffb34026",
		"good": "#4ade80", "warn": "#ff9f4a", "bad": "#ff7070", "special": "#c297ff", "pink": "#ff8cc6", "teal": "#45d6c4",
		"shadow": "#000000b0", "veil": "#0a0e13e8",
	},
	"contrast": {
		"label": "High contrast",
		"dark": true,
		"bg": "#000000", "panel": "#05080c", "raised": "#141b23", "hover": "#25303c", "field": "#000000",
		"line": "#5b6b7d", "line_strong": "#9fb0c2",
		"fg": "#ffffff", "soft": "#eef3f8", "dim": "#c9d5e1", "off": "#8696a6",
		"accent": "#7cbcff", "accent_fill": "#1a66e0", "accent_tint": "#3b8bff59",
		"brand": "#ffbf52", "brand_hover": "#ffd182", "brand_press": "#f0a530", "brand_text": "#ffbf52", "on_brand": "#000000", "brand_tint": "#ffbf5240",
		"good": "#5cf293", "warn": "#ffb066", "bad": "#ff8a8a", "special": "#d3b3ff", "pink": "#ffa8d6", "teal": "#6ceede",
		"shadow": "#000000d0", "veil": "#000000f0",
	},
	"day": {
		"label": "Day",
		"dark": false,
		"bg": "#dbe2ea", "panel": "#ffffff", "raised": "#eef2f6", "hover": "#dfe6ee", "field": "#ffffff",
		"line": "#cbd4de", "line_strong": "#8493a3",
		"fg": "#0d141c", "soft": "#2f3b48", "dim": "#4f5d6b", "off": "#8a97a5",
		"accent": "#0a5bd3", "accent_fill": "#0a5bd3", "accent_tint": "#0a5bd326",
		"brand": "#ffab2e", "brand_hover": "#ffbd57", "brand_press": "#f09a16", "brand_text": "#8a5200", "on_brand": "#1b1202", "brand_tint": "#ffab2e38",
		"good": "#0f7a38", "warn": "#a84a00", "bad": "#c21f2b", "special": "#6d35dd", "pink": "#b3206f", "teal": "#0b7568",
		"shadow": "#0d141c40", "veil": "#ffffffee",
	},
}

static var name := "night"
static var dark := true
## Behind everything; a panel; a button or a card on it; the same under the mouse; a field to type in.
static var BG: Color
static var PANEL: Color
static var RAISED: Color
static var HOVER: Color
static var FIELD: Color
static var LINE: Color
static var LINE_STRONG: Color
## Words: to read; beside them; hints and placeholders; switched off.
static var FG: Color
static var SOFT: Color
static var DIM: Color
static var OFF: Color
## What is selected, and links; behind white words; as a wash over a row.
static var ACCENT: Color
static var ACCENT_FILL: Color
static var ACCENT_TINT: Color
## The program's own amber: where you are, and the one main button.
static var BRAND: Color
static var BRAND_HOVER: Color
static var BRAND_PRESS: Color
static var ON_BRAND: Color
## Amber as words or an icon (darker on a light palette, where amber itself would not be read).
static var BRAND_TEXT: Color
static var BRAND_TINT: Color
static var GOOD: Color
static var WARN: Color
static var BAD: Color
static var SPECIAL: Color
static var PINK: Color
static var TEAL: Color
static var SHADOW: Color
static var VEIL: Color


static func _static_init() -> void:
	use("night")


## Takes the palette called `which` ("night" when there is no such one).
static func use(which: String) -> void:
	name = which if PALETTES.has(which) else "night"
	var p: Dictionary = PALETTES[name]
	dark = p.dark
	BG = Color(p.bg)
	PANEL = Color(p.panel)
	RAISED = Color(p.raised)
	HOVER = Color(p.hover)
	FIELD = Color(p.field)
	LINE = Color(p.line)
	LINE_STRONG = Color(p.line_strong)
	FG = Color(p.fg)
	SOFT = Color(p.soft)
	DIM = Color(p.dim)
	OFF = Color(p.off)
	ACCENT = Color(p.accent)
	ACCENT_FILL = Color(p.accent_fill)
	ACCENT_TINT = Color(p.accent_tint)
	BRAND = Color(p.brand)
	BRAND_HOVER = Color(p.brand_hover)
	BRAND_PRESS = Color(p.brand_press)
	ON_BRAND = Color(p.on_brand)
	BRAND_TEXT = Color(p.brand_text)
	BRAND_TINT = Color(p.brand_tint)
	GOOD = Color(p.good)
	WARN = Color(p.warn)
	BAD = Color(p.bad)
	SPECIAL = Color(p.special)
	PINK = Color(p.pink)
	TEAL = Color(p.teal)
	SHADOW = Color(p.shadow)
	VEIL = Color(p.veil)


## The colour a kind of thing has in the scene list and on its card, so a
## long list can be read by colour: lights amber, cameras purple, plants green…
static func of_kind(icon: String) -> Color:
	if icon in ["kind_light", "kind_spot", "kind_area_light", "kind_sun", "kind_lighting", "sun", "zap"]:
		return BRAND_TEXT
	if icon in ["kind_camera", "camera", "page_cameras", "kind_path", "kind_movie", "route"]:
		return SPECIAL
	if icon in ["kind_tree", "kind_grass", "kind_terrain", "kind_ground", "page_landscape", "scatter", "kind_animal"]:
		return GOOD
	if icon in ["kind_person", "kind_crowd", "users"]:
		return PINK
	if icon in ["kind_water", "kind_environment", "page_environment", "cloud", "globe", "kind_boat", "kind_aircraft", "kind_vehicle", "car"]:
		return TEAL
	if icon in ["kind_missing", "warning"]:
		return WARN
	if icon in ["kind_building", "kind_model", "kind_plan", "kind_furniture", "kind_props", "kind_stage", "kind_truss",
			"kind_screen", "kind_speaker", "kind_av", "kind_control"]:
		return ACCENT
	return SOFT


## How far apart two colours are to the eye: 1 (the same) to 21 (black on white), as WCAG measures it.
static func contrast(a: Color, b: Color) -> float:
	var la := _luminance(a) + 0.05
	var lb := _luminance(b) + 0.05
	return maxf(la, lb) / minf(la, lb)


static func _luminance(c: Color) -> float:
	var l := c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b
