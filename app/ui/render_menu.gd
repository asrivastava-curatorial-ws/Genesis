extends PopupPanel

# What the big Render button opens: three ways to make a picture of what the
# 3D view shows, in the words of what it is for, each with how long it takes
# on this computer once that is known. Everything finer is on the Render page.

const App := preload("res://app/core/app.gd")
const GnHost := preload("res://addons/genesis/core/gn_host.gd")
const GnIcons := preload("res://addons/genesis/ui/gn_icons.gd")
const GnCameras := preload("res://addons/genesis/core/gn_cameras.gd")
const GnRender := preload("res://addons/genesis/core/gn_render.gd")
const GnBlender := preload("res://addons/genesis/core/gn_blender.gd")
const P := preload("res://addons/genesis/ui/gn_palette.gd")

## What the choices are: words, what they are for, icon, renderer, quality, size.
const CHOICES := [
	["Quick look", "As the 3D view shows it", "zap", "godot", 16, "1920 × 1080 (HD)"],
	["Presentation", "Photoreal, for a screen", "page_look", "cycles", "Good", "1920 × 1080 (HD)"],
	["Print", "Photoreal, in 4K for paper", "image", "cycles", "High", "3840 × 2160 (4K)"],
]

## "All the settings" was pressed.
signal more

var page: Control                  # the Render page

var _engine := "cycles"
var _times: Array[Label] = []


func _init() -> void:
	name = "RenderMenu"
	transparent_bg = true
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())


## Opens under `button`, its right edges lined up.
func open_under(button: Control) -> void:
	_build()
	var r := button.get_global_rect()
	var w := get_contents_minimum_size()
	popup(Rect2i(Vector2i(Vector2(r.end.x - w.x, r.end.y + 10)), Vector2i.ZERO))
	position = Vector2i(int(r.end.x) - size.x, int(r.end.y) + 10)


func _build() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.custom_minimum_size.x = 372
	var room := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		room.add_theme_constant_override("margin_" + side, 8)
	room.add_child(col)
	var card := PanelContainer.new()
	card.theme_type_variation = &"Popover"
	card.add_child(room)
	add_child(card)
	var head := Label.new()
	head.text = "Render what the 3D view shows"
	head.theme_type_variation = &"SectionLabel"
	col.add_child(head)
	var ready := str(GnBlender.engine().get("kind", "")) != ""
	for c in CHOICES:
		col.add_child(_choice(c, c[3] == "godot" or ready))
	if ready:
		# Cycles is the truest; Eevee is for a computer without a strong graphics card.
		var how := HBoxContainer.new()
		var l := Label.new()
		l.text = "Photoreal with"
		l.theme_type_variation = &"SmallLabel"
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		how.add_child(l)
		var seat := PanelContainer.new()
		seat.theme_type_variation = &"Segment"
		how.add_child(seat)
		var two := HBoxContainer.new()
		two.add_theme_constant_override("separation", 2)
		seat.add_child(two)
		var group := ButtonGroup.new()
		_engine = str(GnHost.get_setting("photoreal_engine", "cycles"))
		for e in [["cycles", "Cycles", "Light bounces as it does in life: the most real, and slower"],
				["eevee", "Eevee", "Much faster, on any computer; reflections and light in rooms are less exact"]]:
			var b := Button.new()
			b.text = e[1]
			b.tooltip_text = e[2]
			b.theme_type_variation = &"SegmentButton"
			b.toggle_mode = true
			b.button_group = group
			b.button_pressed = e[0] == _engine
			b.pressed.connect(func():
				_engine = e[0]
				GnHost.set_setting("photoreal_engine", _engine)
				_fill_times())
			two.add_child(b)
		col.add_child(how)
	else:
		var none := Label.new()
		none.text = "The photoreal engines were not found; they come with the program. See Tools > What Oriel Uses."
		none.theme_type_variation = &"SmallLabel"
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.custom_minimum_size.x = 360
		col.add_child(none)
	col.add_child(HSeparator.new())
	var foot := HBoxContainer.new()
	var views := GnCameras.cameras().size()
	var all := Button.new()
	all.text = "Every saved view (%d)" % views
	all.icon = GnIcons.get_icon("layers", 16)
	all.theme_type_variation = &"ToolButton"
	all.disabled = views < 2 or page.is_working()
	all.tooltip_text = "Renders all the saved views, one after another, with the settings on the Render page"
	all.pressed.connect(func():
		hide()
		page._render_all())
	foot.add_child(all)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(gap)
	var link := Button.new()
	link.text = "All the settings…"
	link.theme_type_variation = &"TextButton"
	link.pressed.connect(func():
		hide()
		more.emit())
	foot.add_child(link)
	col.add_child(foot)
	_fill_times()
	popup_hide.connect(queue_free)


func _choice(c: Array, can: bool) -> Button:
	var b := Button.new()
	b.name = str(c[0]).replace(" ", "")
	b.theme_type_variation = &"CardButton"
	b.custom_minimum_size = Vector2(0, 66)
	b.disabled = not can or page.is_working()
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var pic := TextureRect.new()
	pic.texture = GnIcons.tinted(c[2], 26, P.BRAND_TEXT if can else P.OFF)
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pic)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 1)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(words)
	for line in [[c[0], &"SectionLabel"], [c[1], &"SmallLabel"]]:
		var l := Label.new()
		l.text = line[0]
		l.theme_type_variation = line[1]
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_child(l)
	var t := Label.new()
	t.theme_type_variation = &"ValueLabel"
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.set_meta("choice", c)
	row.add_child(t)
	_times.append(t)
	b.pressed.connect(_render.bind(c))
	return b


func _fill_times() -> void:
	for t in _times:
		var c: Array = t.get_meta("choice")
		if c[3] == "godot":
			t.text = "seconds"
			continue
		var s: float = page.seconds_for(_engine, str(c[4]), GnRender.SIZES[c[5]])
		t.text = "about " + GnBlender.duration_text(int(s)) if s > 0.0 else ""


func _render(c: Array) -> void:
	hide()
	var cam := view_of_the_moment()
	if cam:
		page.quick(cam, "godot" if c[3] == "godot" else _engine, c[4], c[5])


## The saved view the 3D view is looking through, or a new one of what it shows.
static func view_of_the_moment() -> Camera3D:
	var view := GnHost.viewport_3d()
	var eye := view.get_camera_3d() if view else null
	if eye == null:
		return null
	for cam in GnCameras.cameras():
		if cam.global_transform.is_equal_approx(eye.global_transform) and is_equal_approx(cam.fov, eye.fov):
			return cam
	var made := GnCameras.save_view()
	if made:
		App.notify.info("Kept this view as %s, to render again." % made.name)
	return made
