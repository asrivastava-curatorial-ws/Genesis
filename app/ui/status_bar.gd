extends PanelContainer

# Along the bottom of the window: what is open and whether it is saved, what
# is selected, what the mouse does here, what draws the pictures, how the
# library is coming along, and the messages. Each is a button that does what
# you would expect: the saved state saves, the graphics card opens its check.

const App := preload("res://app/core/app.gd")
const GnHost := preload("res://addons/genesis/core/gn_host.gd")
const GnIcons := preload("res://addons/genesis/ui/gn_icons.gd")
const P := preload("res://addons/genesis/ui/gn_palette.gd")

var _items := {}
var _working: Label
var _hint: Label


func _init() -> void:
	name = "StatusBar"
	theme_type_variation = &"StatusBar"


## `messages` shows and hides the console.
func build(messages: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	add_child(row)
	item(row, "scene", "page_scene", "The open project and scene", Callable())
	item(row, "saved", "check", "Save  (Ctrl+S)", App.actions.run.bind("project.save"))
	item(row, "picked", "select", "What is selected: click to bring it into view  (F)", App.actions.run.bind("view.frame_selection"))
	# A job that holds the program still for a moment says so here first.
	_working = Label.new()
	_working.theme_type_variation = &"StatusLabel"
	_working.add_theme_color_override("font_color", P.BRAND_TEXT)
	_working.visible = false
	row.add_child(_working)
	App.modules.busy.connect(_on_busy)
	# What the mouse does over the 3D view just now.
	_hint = Label.new()
	_hint.theme_type_variation = &"StatusLabel"
	_hint.add_theme_color_override("font_color", P.DIM)
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.clip_text = true
	_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_hint)
	item(row, "job", "download", "", Callable()).visible = false
	item(row, "gpu", "gauge", "What draws the 3D view and renders the pictures: click to check it", App.actions.run.bind("tools.graphics"))
	item(row, "messages", "terminal", "Warnings and errors: click to show or hide the console  (Ctrl+J)", messages)
	var version := Label.new()
	version.text = "%s %s" % [App.NAME, App.VERSION]
	version.theme_type_variation = &"StatusLabel"
	version.add_theme_color_override("font_color", P.DIM)
	row.add_child(version)
	var pad := Control.new()
	pad.custom_minimum_size.x = 10
	row.add_child(pad)


func item(row: Control, key: String, icon_name: String, tip: String, action: Callable) -> Button:
	var b := Button.new()
	b.name = key
	b.theme_type_variation = &"StatusButton"
	b.icon = GnIcons.get_icon(icon_name, 14)
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	if action.is_valid():
		b.pressed.connect(action)
	else:
		b.mouse_default_cursor_shape = Control.CURSOR_ARROW
	row.add_child(b)
	_items[key] = b
	return b


func _exit_tree() -> void:
	if App.modules and App.modules.busy.is_connected(_on_busy):
		App.modules.busy.disconnect(_on_busy)


func _on_busy(what: String) -> void:
	_working.text = "   " + what
	_working.visible = what != ""
	_hint.visible = what == ""


func text_of(key: String) -> String:
	return (_items[key] as Button).text if _items.has(key) else ""


func show_scene(scene_name: String, dirty: bool, picked: String) -> void:
	_items.scene.text = _short(scene_name) if scene_name != "" else "No scene open"
	_items.scene.tooltip_text = "The open project and scene: %s" % scene_name
	for k in ["saved", "picked"]:
		_items[k].visible = scene_name != ""
	var saved: Button = _items.saved
	saved.text = "Unsaved changes" if dirty else "Saved"
	saved.icon = GnIcons.get_icon("dot" if dirty else "check", 14)
	saved.add_theme_color_override("icon_normal_color", P.WARN if dirty else P.GOOD)
	_items.picked.text = _short(picked)


static func _short(text: String, most := 30) -> String:
	return text if text.length() <= most else text.substr(0, most - 1) + "…"


func say_hint(text: String) -> void:
	_hint.text = text


## The graphics card's short name; `good` when it does the work, not the processor.
func show_gpu(text: String, good: bool, tip := "") -> void:
	_items.gpu.text = text
	_items.gpu.add_theme_color_override("icon_normal_color", P.GOOD if good else P.WARN)
	if tip != "":
		_items.gpu.tooltip_text = tip


## Something going on in the background (the library being fetched): its words, or "" when done.
func show_job(text: String, pressed := Callable()) -> void:
	var b: Button = _items.job
	b.visible = text != ""
	b.text = text
	for c in b.pressed.get_connections():
		b.pressed.disconnect(c.callable)
	if pressed.is_valid():
		b.pressed.connect(pressed)


func show_messages(errors: int, warnings: int) -> void:
	var b: Button = _items.messages
	b.text = "No problems" if errors + warnings == 0 else " · ".join(PackedStringArray(
		([_count(errors, "error")] if errors > 0 else []) + ([_count(warnings, "warning")] if warnings > 0 else [])))
	b.icon = GnIcons.get_icon("error" if errors > 0 else "terminal", 14)
	b.add_theme_color_override("icon_normal_color", P.BAD if errors > 0 else P.SOFT)


static func _count(n: int, what: String) -> String:
	return "%d %s%s" % [n, what, "" if n == 1 else "s"]
