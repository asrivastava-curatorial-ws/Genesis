extends PanelContainer

# Down the left edge: the steps of what you are doing, each an icon over its
# name, in the order people work. Pressing the one that is open folds its
# page away, for more room to see; pressing it again brings it back.

const GnIcons := preload("res://addons/genesis/ui/gn_icons.gd")
const GnPanel := preload("res://addons/genesis/ui/gn_panel.gd")
const WIDTH := 92

## A step was pressed; `again` when it was open already.
signal step_picked(step: String, again: bool)

var mode := ""
var step := ""

var _steps: VBoxContainer
var _foot: VBoxContainer
var _buttons := {}


func _init() -> void:
	name = "Rail"
	theme_type_variation = &"Rail"
	custom_minimum_size.x = WIDTH
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	add_child(col)
	# In a very short window the steps scroll (with the wheel), rather than make the window taller.
	var scroll := ScrollContainer.new()
	scroll.name = "Steps"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_steps = VBoxContainer.new()
	_steps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_steps.add_theme_constant_override("separation", 4)
	scroll.add_child(_steps)
	_foot = VBoxContainer.new()
	_foot.add_theme_constant_override("separation", 4)
	col.add_child(_foot)


## Lists the steps of a mode.
func show_mode(which: String) -> void:
	if which == mode:
		return
	mode = which
	for c in _steps.get_children():
		_steps.remove_child(c)
		c.queue_free()
	_buttons.clear()
	for m in GnPanel.MODES:
		if m[0] != which:
			continue
		for s in m[3]:
			var pages: Array = GnPanel.STEPS[s][1]
			var b := make_button(s, GnPanel.STEPS[s][0], str(GnPanel.ABOUT[pages[0][1]][1]))
			b.toggle_mode = true
			b.pressed.connect(func():
				var again: bool = step == s
				step_picked.emit(s, again)
				show_step(step))
			_steps.add_child(b)
			_buttons[s] = b


## Lights the step that is open.
func show_step(which: String) -> void:
	step = which
	for s in _buttons:
		(_buttons[s] as Button).set_pressed_no_signal(s == which)


## Something at the foot of the rail that is there in every mode.
func add_foot(text: String, icon: String, tip: String, pressed: Callable) -> Button:
	var b := make_button(text, icon, tip)
	b.pressed.connect(pressed)
	_foot.add_child(b)
	return b


static func make_button(text: String, icon: String, tip: String) -> Button:
	var b := Button.new()
	b.name = text
	b.text = text
	b.icon = GnIcons.get_icon(icon, 24)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.theme_type_variation = &"RailButton"
	b.custom_minimum_size = Vector2(82, 60)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	return b
