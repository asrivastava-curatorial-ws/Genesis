extends Control

# What floats over the 3D view: the tools the mouse uses on the left, how the
# view is shown on the right. When the view is too narrow for both on one
# line, the second goes under the first.

const App := preload("res://app/core/app.gd")
const GnHost := preload("res://addons/genesis/core/gn_host.gd")
const GnIcons := preload("res://addons/genesis/ui/gn_icons.gd")
const GnLiveRender := preload("res://addons/genesis/core/gn_live_render.gd")
const TransformGizmo := preload("res://app/runtime/transform_gizmo.gd")

const MARGIN := 10.0

var view: Control                  # the 3D view (viewport_panel.gd)
var tools: PanelContainer
var looks: PanelContainer

var _tool_buttons := {}
var _toggles := {}
var _live: Button
var _photoreal: Button
var _angle: MenuButton
var _angle_ids: Array = []


## `add_ids`: the commands in the "+" menu.
func _init(add_ids: Array) -> void:
	name = "ViewBar"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tools = PanelContainer.new()
	tools.name = "Tools"
	tools.theme_type_variation = &"Overlay"
	add_child(tools)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 1)
	tools.add_child(bar)
	var group := ButtonGroup.new()
	for t in [[TransformGizmo.Mode.SELECT, "tool.select", "select"], [TransformGizmo.Mode.MOVE, "tool.move", "move"],
			[TransformGizmo.Mode.ROTATE, "tool.rotate", "rotate"], [TransformGizmo.Mode.SCALE, "tool.scale", "scale"]]:
		var b := _button(bar, t[2], t[1])
		b.toggle_mode = true
		b.button_group = group
		_tool_buttons[t[0]] = b
	_divider(bar)
	for t in [["snap", "tool.snap"], ["local", "tool.local"], ["grid", "view.grid"]]:
		var b := _button(bar, t[0], t[1])
		b.toggle_mode = true
		_toggles[t[1]] = b
	_button(bar, "frame", "view.frame_selection")
	_divider(bar)
	var add := MenuButton.new()
	add.icon = GnIcons.get_icon("add", 18)
	add.flat = false
	add.theme_type_variation = &"ToolMenuButton"
	add.focus_mode = Control.FOCUS_NONE
	add.tooltip_text = "Add a light, a camera or a simple shape"
	_fill_menu(add.get_popup(), add_ids)
	bar.add_child(add)
	looks = PanelContainer.new()
	looks.name = "Looks"
	looks.theme_type_variation = &"Overlay"
	add_child(looks)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 1)
	looks.add_child(row)
	# How it is drawn: at once, or as the finished picture will be.
	var how := ButtonGroup.new()
	_live = _word(row, "Fast", "zap", "Drawn at once, to build and to look around")
	_live.button_group = how
	_live.pressed.connect(func():
		if GnLiveRender.is_on():
			App.actions.run("view.live" if GnLiveRender.engine == "cycles" else "view.live_eevee")
		refresh.call_deferred())
	_photoreal = _word(row, "Photoreal", "page_look", "The finished picture, by Cycles, in the 3D view. It sharpens while you look; it goes on as you work.  (F10)")
	_photoreal.button_group = how
	_photoreal.pressed.connect(func():
		if not (GnLiveRender.is_on() and GnLiveRender.engine == "cycles"):
			App.actions.run("view.live")
		refresh.call_deferred())
	_divider(row)
	_angle = MenuButton.new()
	_angle.icon = GnIcons.get_icon("ortho", 18)
	_angle.flat = false
	_angle.theme_type_variation = &"ToolMenuButton"
	_angle.focus_mode = Control.FOCUS_NONE
	_angle.tooltip_text = "Look from above, the front, the side; or walk through"
	_angle_ids = ["view.top", "view.front", "view.right", "-", "view.ortho", "view.look_through", "view.frame", "-", "view.walk", "view.walk_vr", "-", "view.only"]
	_fill_menu(_angle.get_popup(), _angle_ids)
	_angle.about_to_popup.connect(_refresh_angles)
	row.add_child(_angle)
	resized.connect(_arrange)
	tools.minimum_size_changed.connect(_arrange)
	looks.minimum_size_changed.connect(_arrange)


func _ready() -> void:
	_arrange()


func _arrange() -> void:
	var a := tools.get_combined_minimum_size()
	var b := looks.get_combined_minimum_size()
	tools.position = Vector2(MARGIN, MARGIN)
	tools.size = a
	var one_line := a.x + b.x + MARGIN * 3.0 <= size.x
	looks.position = Vector2(size.x - b.x - MARGIN, MARGIN) if one_line else Vector2(MARGIN, MARGIN * 1.6 + a.y)
	looks.size = b
	# What a tool has to say in the 3D view goes under them.
	if view:
		view.top_room = foot() + 8.0


## How far down the bars reach: what else floats over the view starts below.
func foot() -> float:
	return maxf(tools.position.y + tools.size.y, looks.position.y + looks.size.y)


func _button(bar: Control, icon: String, action: String) -> Button:
	var b := Button.new()
	b.theme_type_variation = &"ToolButton"
	b.icon = GnIcons.get_icon(icon, 18)
	b.focus_mode = Control.FOCUS_NONE
	var a: Variant = App.actions.get_action(action)
	var keys: String = a.shortcut.get_as_text() if a and a.shortcut else ""
	b.tooltip_text = App.actions.label_of(action) + ("  (%s)" % keys if keys != "" else "")
	b.pressed.connect(func():
		App.actions.run(action)
		refresh.call_deferred())
	bar.add_child(b)
	return b


func _word(bar: Control, text: String, icon: String, tip: String) -> Button:
	var b := Button.new()
	b.theme_type_variation = &"SegmentButton"
	b.text = text
	b.icon = GnIcons.get_icon(icon, 16)
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	bar.add_child(b)
	return b


func _divider(bar: Control) -> void:
	var v := VSeparator.new()
	v.add_theme_constant_override("separation", 9)
	bar.add_child(v)


func _fill_menu(popup: PopupMenu, ids: Array) -> void:
	for id in ids:
		if id == "-":
			popup.add_separator()
			continue
		var i := popup.item_count
		popup.add_item(App.actions.label_of(id), i)
		var a: Variant = App.actions.get_action(id)
		if a and a.shortcut:
			popup.set_item_shortcut(i, a.shortcut)
			popup.set_item_shortcut_disabled(i, true)
	popup.id_pressed.connect(func(item: int): App.actions.run(ids[item]))


func _refresh_angles() -> void:
	var popup := _angle.get_popup()
	for i in _angle_ids.size():
		if _angle_ids[i] != "-":
			popup.set_item_text(i, App.actions.label_of(_angle_ids[i]))
			popup.set_item_disabled(i, not App.actions.is_enabled(_angle_ids[i]))


## Which tool, which switches, which way of drawing.
func refresh() -> void:
	if view == null:
		return
	for m in _tool_buttons:
		_tool_buttons[m].set_pressed_no_signal(m == view.gizmo.mode)
	_toggles["tool.snap"].set_pressed_no_signal(view.gizmo.snap)
	_toggles["tool.local"].set_pressed_no_signal(view.gizmo.local)
	_toggles["view.grid"].set_pressed_no_signal(view.show_grid)
	var on: bool = view.is_live()
	_live.set_pressed_no_signal(not on)
	_photoreal.set_pressed_no_signal(on)
	_photoreal.text = "Eevee" if on and GnLiveRender.engine == "eevee" else "Photoreal"
	visible = App.scenes.has_scene()
