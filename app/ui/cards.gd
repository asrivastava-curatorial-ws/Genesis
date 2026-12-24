extends RefCounted

# Cards that are buttons: a picture with a name under it, and maybe a line
# about it. The start page, the library and the pictures made use them.

const GnIcons := preload("res://addons/genesis/ui/gn_icons.gd")
const P := preload("res://addons/genesis/ui/gn_palette.gd")


## A picture card `width` wide; its picture is 16 : 9. `mark` is an icon drawn
## in the picture's place when there is none.
static func picture(title: String, about: String, tex: Texture2D, width: float, pressed: Callable, tip := "", mark := "image") -> Button:
	var b := Button.new()
	b.name = title.validate_node_name()
	b.theme_type_variation = &"CardButton"
	b.tooltip_text = tip
	b.pressed.connect(pressed)
	var inner := width - 16.0
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	col.add_theme_constant_override("separation", 3)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(col)
	var view := TextureRect.new()
	view.name = "Picture"
	view.texture = tex if tex else GnIcons.tinted(mark, 40, P.OFF)
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if tex else TextureRect.STRETCH_KEEP_CENTERED
	view.clip_contents = true
	view.custom_minimum_size = Vector2(inner, roundf(inner * 9.0 / 16.0))
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(view)
	var room := MarginContainer.new()
	for side in [["left", 4], ["right", 4], ["top", 5], ["bottom", 1]]:
		room.add_theme_constant_override("margin_" + side[0], side[1])
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(room)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 1)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.add_child(words)
	var name_label := Label.new()
	name_label.name = "Title"
	name_label.text = title
	name_label.theme_type_variation = &"SectionLabel"
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(name_label)
	var lines := 0
	if about != "":
		var l := Label.new()
		l.name = "About"
		l.text = about
		l.theme_type_variation = &"SmallLabel"
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_child(l)
		lines = 1
	b.custom_minimum_size = Vector2(width, view.custom_minimum_size.y + 52.0 + lines * 21.0)
	return b


## A picture file made small enough for a card, or null.
static func load_picture(file: String, width := 480) -> Texture2D:
	# (One of the program's own: in a built program only the imported picture is there, not the file.)
	if file.begins_with("res://"):
		return load(file) as Texture2D if ResourceLoader.exists(file) else null
	if not FileAccess.file_exists(file):
		return null
	var img := Image.load_from_file(file)
	if img == null or img.is_empty():
		return null
	if img.get_width() > width:
		img.resize(width, maxi(roundi(float(img.get_height()) * width / img.get_width()), 1), Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(img)
