extends PanelContainer

# Along the top of the window: the menus on the left, what you are doing in
# the middle (Build, Photo, Film, Share), and what you reach for at any time
# on the right: undo, redo, save, the search, and the one big button, Render.

const App := preload("res://app/core/app.gd")
const GnIcons := preload("res://addons/genesis/ui/gn_icons.gd")
const GnPanel := preload("res://addons/genesis/ui/gn_panel.gd")

signal mode_picked(mode: String)
signal render_pressed(button: Control)

var menu_bar: MenuBar
var render_button: Button

var _menus := {}
var _modes := {}
var _quick := {}
var _search: Button


## `menus` is [[title, [command ids, "-" for a divider]]...].
func _init(menus: Array) -> void:
	name = "TopBar"
	theme_type_variation = &"TopBar"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	# Both sides are given the same room, so the modes stand in the middle of the window.
	var left := HBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 6)
	row.add_child(left)
	var logo := TextureRect.new()
	logo.texture = logo_picture(24)
	logo.custom_minimum_size = Vector2(24, 24)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(logo)
	menu_bar = MenuBar.new()
	menu_bar.name = "MenuBar"
	menu_bar.prefer_global_menu = true
	menu_bar.flat = true
	menu_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left.add_child(menu_bar)
	_build_menus(menus)
	_build_modes(row)
	_build_quick(row)


## The program's own mark at `size` pixels.
static func logo_picture(size: float) -> Texture2D:
	var svg := FileAccess.get_file_as_string("res://app/assets/icon.svg")
	return DPITexture.create_from_string(svg, size / 128.0) if svg != "" else null


# ------------------------------------------------------------- the menus
func _build_menus(menus: Array) -> void:
	for entry in menus:
		var popup := PopupMenu.new()
		popup.name = entry[0]
		menu_bar.add_child(popup)
		var ids: Array = []
		for id in entry[1]:
			if id == "-":
				popup.add_separator()
				ids.append("-")
				continue
			var index := popup.item_count
			popup.add_item(App.actions.label_of(id), index)
			var action: Variant = App.actions.get_action(id)
			if action and action.shortcut:
				popup.set_item_shortcut(index, action.shortcut)
				popup.set_item_shortcut_disabled(index, true)
			ids.append(id)
		popup.id_pressed.connect(func(item: int): App.actions.run(ids[item]))
		popup.about_to_popup.connect(refresh)
		_menus[entry[0]] = {"popup": popup, "ids": ids}


## Which commands are switches, and whether each is on: {id: bool}. The workspace says.
var switches := {}


# ------------------------------------------------------------- the modes
func _build_modes(row: Control) -> void:
	var seat := PanelContainer.new()
	seat.name = "Modes"
	seat.theme_type_variation = &"Segment"
	seat.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(seat)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 2)
	seat.add_child(bar)
	var group := ButtonGroup.new()
	for m in GnPanel.MODES:
		var b := Button.new()
		b.name = m[0]
		b.text = m[0]
		b.icon = GnIcons.get_icon(m[1], 16)
		b.theme_type_variation = &"ModeButton"
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = m[2]
		b.pressed.connect(func(): mode_picked.emit(m[0]))
		bar.add_child(b)
		_modes[m[0]] = b


## Shows which mode the program is in.
func show_mode(mode: String) -> void:
	for m in _modes:
		(_modes[m] as Button).set_pressed_no_signal(m == mode)


# ------------------------------------------------------------- at any time
func _build_quick(row: Control) -> void:
	var right := HBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_END
	right.add_theme_constant_override("separation", 2)
	row.add_child(right)
	for t in [["undo", "edit.undo"], ["redo", "edit.redo"], ["save", "project.save"]]:
		var b := Button.new()
		b.theme_type_variation = &"ToolButton"
		b.icon = GnIcons.get_icon(t[0], 18)
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(App.actions.run.bind(t[1]))
		right.add_child(b)
		_quick[t[1]] = b
	_search = Button.new()
	_search.name = "Search"
	_search.theme_type_variation = &"ToolButton"
	_search.icon = GnIcons.get_icon("search", 18)
	_search.focus_mode = Control.FOCUS_NONE
	_search.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_search.tooltip_text = "Find any setting, command, object or model  (Ctrl+K)"
	_search.pressed.connect(App.actions.run.bind("view.search"))
	right.add_child(_search)
	var gap := Control.new()
	gap.custom_minimum_size.x = 8
	right.add_child(gap)
	render_button = Button.new()
	render_button.name = "Render"
	render_button.text = "Render"
	render_button.icon = GnIcons.get_icon("camera", 18)
	render_button.theme_type_variation = &"PrimaryButton"
	render_button.focus_mode = Control.FOCUS_NONE
	render_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	render_button.tooltip_text = "Make a picture of what the 3D view shows  (F12)"
	render_button.pressed.connect(func(): render_pressed.emit(render_button))
	right.add_child(render_button)


## Words, ticks and what can be used now, from the commands themselves.
func refresh() -> void:
	for title in _menus:
		var popup: PopupMenu = _menus[title].popup
		var ids: Array = _menus[title].ids
		for i in ids.size():
			var id: String = ids[i]
			if id == "-":
				continue
			popup.set_item_text(i, App.actions.label_of(id))
			popup.set_item_disabled(i, not App.actions.is_enabled(id))
			if switches.has(id):
				popup.set_item_as_checkable(i, true)
				popup.set_item_checked(i, bool(switches[id]))
	for id in _quick:
		var b: Button = _quick[id]
		b.disabled = not App.actions.is_enabled(id)
		var a: Variant = App.actions.get_action(id)
		b.tooltip_text = App.actions.label_of(id) + ("  (%s)" % a.shortcut.get_as_text() if a and a.shortcut else "")
	render_button.disabled = not App.scenes.has_scene()
