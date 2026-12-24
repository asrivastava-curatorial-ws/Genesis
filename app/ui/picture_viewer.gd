extends PanelContainer

# A finished picture, over the 3D view: the wheel zooms, a drag moves it, and
# with an earlier picture of the same view beside it a handle wipes between
# the two. From here it can be saved elsewhere, enlarged, or found on the disk.

const App := preload("res://app/core/app.gd")
const GnHost := preload("res://addons/genesis/core/gn_host.gd")
const GnIcons := preload("res://addons/genesis/ui/gn_icons.gd")
const GnUi := preload("res://addons/genesis/ui/gn_ui.gd")
const GnUpscale := preload("res://addons/genesis/core/gn_upscale.gd")
const GnBlender := preload("res://addons/genesis/core/gn_blender.gd")
const P := preload("res://addons/genesis/ui/gn_palette.gd")

var page: Control                  # the Render page (for enlarging)

var _path := ""
var _before_path := ""
var _now: Texture2D
var _before: Texture2D
var _comparing := false
var _split := 0.5
var _zoom := 1.0
var _offset := Vector2.ZERO
var _drag := ""
var _canvas: Control
var _title: Label
var _sub: Label
var _compare: Button
var _larger: Button


func _init() -> void:
	name = "Picture"
	theme_type_variation = &"Backdrop"
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	add_child(col)
	var bar := PanelContainer.new()
	bar.theme_type_variation = &"ToolBar"
	col.add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	bar.add_child(row)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	_title = Label.new()
	_title.theme_type_variation = &"SectionLabel"
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(_title)
	_sub = Label.new()
	_sub.theme_type_variation = &"SmallLabel"
	_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(_sub)
	_compare = _button(row, "Before / after", "panel_left", "Wipe between this picture and the one before it, of the same view", _toggle_compare)
	_compare.toggle_mode = true
	_larger = _button(row, "Enlarge ×2", "wand", "Twice the size in seconds (AI)", _enlarge)
	_button(row, "Save a copy…", "save", "Where you like, as PNG or JPG", _save_copy)
	_button(row, "", "folder_open", "Show it in its folder", func(): OS.shell_show_in_file_manager(ProjectSettings.globalize_path(_path)))
	_button(row, "", "close", "Back to the 3D view  (Esc)", close)
	_canvas = Control.new()
	_canvas.name = "Canvas"
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.clip_contents = true
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_draw_picture)
	_canvas.gui_input.connect(_on_input)
	_canvas.resized.connect(_canvas.queue_redraw)
	col.add_child(_canvas)


func _button(row: Control, text: String, icon: String, tip: String, pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.icon = GnIcons.get_icon(icon, 16)
	b.theme_type_variation = &"ToolButton"
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(pressed)
	row.add_child(b)
	return b


## Shows a picture; `seconds` is how long it took, when that is known.
func open(path: String, seconds := -1.0) -> void:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null or img.is_empty():
		return
	_path = path
	_now = ImageTexture.create_from_image(img)
	_before_path = earlier_of(path)
	_before = null
	_comparing = false
	_zoom = 1.0
	_offset = Vector2.ZERO
	_split = 0.5
	_title.text = path.get_file().get_basename().replace("_", " ")
	_sub.text = "%d × %d%s   ·   %s" % [img.get_width(), img.get_height(),
		"   ·   made in %s" % GnBlender.duration_text(maxi(int(seconds), 1)) if seconds >= 0.0 else "", GnUi.shown(path)]
	_compare.visible = _before_path != ""
	_compare.set_pressed_no_signal(false)
	_larger.visible = GnUpscale.available() and path.get_extension().to_lower() == "png" and maxi(img.get_width(), img.get_height()) <= 4096
	_larger.disabled = false
	visible = true
	_canvas.queue_redraw()


func close() -> void:
	visible = false
	_now = null
	_before = null


## The picture of the same view made before this one, or "". Pictures are named
## <scene>_<view>_<date>_<time>..., so it is the one just before it in the folder.
static func earlier_of(path: String) -> String:
	var re := RegEx.create_from_string("^(.*)_(\\d{8}_\\d{6})(.*)\\.png$")
	var m := re.search(path.get_file())
	if m == null:
		return ""
	var best := ""
	var best_time := ""
	for f in DirAccess.get_files_at(path.get_base_dir()):
		var o := re.search(f)
		if o and o.get_string(1) == m.get_string(1) and o.get_string(2) < m.get_string(2) and o.get_string(2) > best_time \
				and not o.get_string(3).contains("passes") and not o.get_string(3).contains("mix"):
			best = path.get_base_dir().path_join(f)
			best_time = o.get_string(2)
	return best


func _toggle_compare() -> void:
	_comparing = _compare.button_pressed
	if _comparing and _before == null:
		var img := Image.load_from_file(ProjectSettings.globalize_path(_before_path))
		if img and not img.is_empty():
			_before = ImageTexture.create_from_image(img)
	_canvas.queue_redraw()


# Where the picture is drawn: whole in the space there is, times the zoom.
func _place() -> Rect2:
	var room := _canvas.size - Vector2(24, 24)
	var s := _now.get_size()
	var scale := minf(room.x / s.x, room.y / s.y) * _zoom
	var drawn := s * scale
	return Rect2((_canvas.size - drawn) * 0.5 + _offset, drawn)


func _draw_picture() -> void:
	if _now == null:
		return
	var r := _place()
	_canvas.draw_texture_rect(_now, r, false)
	if not _comparing or _before == null:
		return
	# The one before on the left of the handle.
	var x := r.position.x + r.size.x * _split
	var share := Rect2(Vector2.ZERO, Vector2(_before.get_size().x * _split, _before.get_size().y))
	_canvas.draw_texture_rect_region(_before, Rect2(r.position, Vector2(r.size.x * _split, r.size.y)), share)
	_canvas.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color.WHITE, 2.0)
	var mid := Vector2(x, clampf(r.get_center().y, 30.0, _canvas.size.y - 30.0))
	_canvas.draw_circle(mid, 15.0, Color.WHITE)
	for side in [-1.0, 1.0]:
		_canvas.draw_polyline(PackedVector2Array([mid + Vector2(side * 4, -4), mid + Vector2(side * 8, 0), mid + Vector2(side * 4, 4)]), Color("#1b1202"), 2.0, true)
	var font := _canvas.get_theme_default_font()
	for tag in [["Before", Vector2(maxf(r.position.x, 0.0) + 12, maxf(r.position.y, 0.0) + 14)], ["After", Vector2(minf(r.end.x, _canvas.size.x) - 70, maxf(r.position.y, 0.0) + 14)]]:
		var w := font.get_string_size(tag[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		_canvas.draw_rect(Rect2(tag[1], Vector2(w + 16, 24)), Color(0, 0, 0, 0.65))
		_canvas.draw_string(font, tag[1] + Vector2(8, 17), tag[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)


func _on_input(e: InputEvent) -> void:
	if _now == null:
		return
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and e.pressed:
			var before := _zoom
			_zoom = clampf(_zoom * (1.15 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15), 1.0, 12.0)
			# About the point under the mouse.
			var from_middle: Vector2 = e.position - _canvas.size * 0.5
			_offset = from_middle - (from_middle - _offset) * (_zoom / before) if _zoom > 1.0 else Vector2.ZERO
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				var r := _place()
				_drag = "split" if _comparing and absf(e.position.x - (r.position.x + r.size.x * _split)) < 22.0 else "move"
				if e.double_click:
					_zoom = 1.0
					_offset = Vector2.ZERO
			else:
				_drag = ""
		_canvas.queue_redraw()
		_canvas.accept_event()
	elif e is InputEventMouseMotion:
		var r := _place()
		if _drag == "split":
			_split = clampf((e.position.x - r.position.x) / r.size.x, 0.0, 1.0)
			_canvas.queue_redraw()
		elif _drag == "move" and _zoom > 1.0:
			_offset += e.relative
			_canvas.queue_redraw()
		_canvas.mouse_default_cursor_shape = Control.CURSOR_HSIZE if _comparing and absf(e.position.x - (r.position.x + r.size.x * _split)) < 22.0 else \
			(Control.CURSOR_DRAG if _zoom > 1.0 else Control.CURSOR_ARROW)


func _shortcut_input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


func _save_copy() -> void:
	var d := FileDialog.new()
	d.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	d.access = FileDialog.ACCESS_FILESYSTEM
	d.use_native_dialog = bool(App.settings.get_value("system_file_dialogs", true))
	d.title = "Save a copy of the picture"
	d.add_filter("*.png", "PNG picture")
	d.add_filter("*.jpg, *.jpeg", "JPG picture")
	d.current_file = _path.get_file()
	var last := str(App.settings.get_value("files/last/picture_copy", ""))
	d.current_dir = last if last != "" and DirAccess.dir_exists_absolute(last) else OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	d.file_selected.connect(func(to: String):
		App.host.set_setting("files/last/picture_copy", to.get_base_dir())
		var err := save_as(_path, to)
		if err == "":
			App.notify.success("Saved %s." % GnUi.friendly_path(to))
		else:
			App.notify.error("The copy could not be saved.", err))
	d.visibility_changed.connect(func(): if not d.visible: d.queue_free())
	add_child(d)
	d.popup_file_dialog()


## Writes the picture `from` as `to`, in the format its name asks for (PNG when it says none).
static func save_as(from: String, to: String) -> String:
	var ext := to.get_extension().to_lower()
	if ext in ["jpg", "jpeg"]:
		var img := Image.load_from_file(ProjectSettings.globalize_path(from))
		if img == null:
			return "The picture could not be read."
		img.convert(Image.FORMAT_RGB8)
		return "" if img.save_jpg(to, 0.94) == OK else "Could not write %s." % to
	if ext != "png":
		to += ".png"
	return "" if DirAccess.copy_absolute(ProjectSettings.globalize_path(from), to) == OK else "Could not write %s." % to


func _enlarge() -> void:
	_larger.disabled = true
	_sub.text = "Enlarging…"
	var err := ""
	if not GnUpscale.installed():
		err = await GnUpscale.install(self, func(got, total): _sub.text = "Fetching the free Real-ESRGAN enlarger: %d of %d MB…" % [roundi(got / 1e6), roundi(total / 1e6)])
	var out := {"error": err}
	if err == "":
		_sub.text = "Enlarging…"
		out = await GnUpscale.upscale(_path, 2, self)
	if not is_inside_tree():
		return
	_larger.disabled = false
	if str(out.error) != "":
		_sub.text = str(out.error)
		return
	open(str(out.path))
