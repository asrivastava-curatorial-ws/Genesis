extends PanelContainer

# While a picture is being rendered: a card over the foot of the 3D view with
# how far it is, and a button to stop. You can go on working meanwhile.

const GnIcons := preload("res://addons/genesis/ui/gn_icons.gd")
const GnPhotoreal := preload("res://addons/genesis/core/gn_photoreal.gd")

## The Render page, whose progress this shows.
var page: Control:
	set(p):
		page = p
		page.working.connect(_on_working)
		page.progressed.connect(_say)

var _words: Label
var _bar: ProgressBar
var _stop: Button


func _init() -> void:
	name = "RenderCard"
	theme_type_variation = &"Overlay"
	visible = false
	custom_minimum_size.x = 400
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_bottom = -14
	z_index = 1
	var room := MarginContainer.new()
	for side in [["left", 10], ["right", 4], ["top", 5], ["bottom", 6]]:
		room.add_theme_constant_override("margin_" + side[0], side[1])
	add_child(room)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	room.add_child(row)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 7)
	row.add_child(col)
	_words = Label.new()
	_words.clip_text = true
	_words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(_words)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.max_value = 100.0
	col.add_child(_bar)
	_stop = Button.new()
	_stop.text = "Stop"
	_stop.icon = GnIcons.get_icon("stop", 14)
	_stop.focus_mode = Control.FOCUS_NONE
	_stop.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_stop.pressed.connect(func(): GnPhotoreal.stop())
	row.add_child(_stop)


func _on_working(on: bool) -> void:
	visible = on
	if on:
		_words.text = "Starting…"
		_bar.value = 0.0
		_stop.visible = page._photoreal()


# "Cycles · Rendering Camera 1 · 35% · about 2 min left"
func _say(text: String) -> void:
	_words.text = text
	var re := RegEx.create_from_string("(\\d+)%")
	var m := re.search(text)
	_bar.indeterminate = m == null
	if m:
		_bar.value = float(m.get_string(1))
