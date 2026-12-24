extends PanelContainer

# First steps: five things to do, one after another, on a card over the 3D
# view. Each ticks itself when it has been done, however it was done, and
# "Show me" opens the right page and lights up what to press. It shows by
# itself until it has been finished or put away; Guide on the rail brings it
# back.

const App := preload("res://app/core/app.gd")
const GnHost := preload("res://addons/genesis/core/gn_host.gd")
const GnCameras := preload("res://addons/genesis/core/gn_cameras.gd")
const GnMoods := preload("res://addons/genesis/core/gn_moods.gd")
const GnIcons := preload("res://addons/genesis/ui/gn_icons.gd")
const P := preload("res://addons/genesis/ui/gn_palette.gd")
const CommandSearch := preload("res://app/ui/command_search.gd")

## Key, what to do, how, and the words on its button ("" when there is nothing to open).
const STEPS := [
	["look", "Look around", "Hold the right mouse button in the 3D view and move the mouse. Press W A S D meanwhile to walk.", ""],
	["place", "Put something in", "Pick a picture from the tray, then click where it goes.", "Show me"],
	["light", "Choose the light", "Click a mood: golden hour, mist, snow, night…", "Show me"],
	["view", "Save a view", "When the picture in the 3D view looks right, keep it.", "Show me"],
	["render", "Make the picture", "Render turns what you see into a finished picture.", "Show me"],
]

var ws: Control                    # the workspace
## Something else is changing the scene (a template being put in): that is not the person doing a step.
var holding := false:
	set(on):
		holding = on
		if not on:
			_on_scene(null)

var _wanted := false
var _room := 0                     # 0 the whole list, 1 only the next step, 2 only its name
var _rows := {}
var _count: Label
var _bar: ProgressBar
var _began_mood := ""
var _began_views := 0


func _init() -> void:
	name = "Guide"
	theme_type_variation = &"Popover"
	visible = false
	custom_minimum_size.x = 330
	minimum_size_changed.connect(_place, CONNECT_DEFERRED)
	var room := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		room.add_theme_constant_override("margin_" + side, 8)
	add_child(room)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	room.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var title := Label.new()
	title.text = "First steps"
	title.theme_type_variation = &"PageTitle"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_count = Label.new()
	_count.theme_type_variation = &"SmallLabel"
	head.add_child(_count)
	var close := Button.new()
	close.icon = GnIcons.get_icon("close", 16)
	close.theme_type_variation = &"ToolButton"
	close.focus_mode = Control.FOCUS_NONE
	close.tooltip_text = "Put the guide away. Guide, on the left, brings it back."
	close.pressed.connect(put_away)
	head.add_child(close)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.max_value = STEPS.size()
	col.add_child(_bar)
	for s in STEPS:
		col.add_child(_row(s))


func _row(s: Array) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 9)
	top.custom_minimum_size.y = 28
	col.add_child(top)
	var mark := TextureRect.new()
	mark.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	mark.custom_minimum_size = Vector2(20, 20)
	top.add_child(mark)
	var l := Label.new()
	l.text = s[1]
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(l)
	var go: Button = null
	if s[3] != "":
		go = Button.new()
		go.text = s[3]
		go.theme_type_variation = &"ChipButton"
		go.focus_mode = Control.FOCUS_NONE
		go.pressed.connect(show_me.bind(s[0]))
		top.add_child(go)
	var how := Label.new()
	how.text = s[2]
	how.theme_type_variation = &"SmallLabel"
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	how.custom_minimum_size.x = 240
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 29)
	pad.add_theme_constant_override("margin_bottom", 4)
	pad.add_child(how)
	col.add_child(pad)
	_rows[s[0]] = {"all": col, "mark": mark, "label": l, "go": go, "how": pad}
	return col


func _ready() -> void:
	ws.viewport_panel.looked_around.connect(tick.bind("look"))
	App.modules.placer.placed.connect(_on_placed)
	GnHost.undo_redo().changed.connect(_on_changed)
	App.scenes.opened.connect(_on_scene)
	var page: Control = ws.genesis_panel.page_named("Render")
	page.rendered.connect(func(_path, _seconds): tick("render"))
	_on_scene(null)
	get_parent_control().resized.connect(func():
		_make_room()
		_place())
	_make_room()
	_show()
	_wanted = not bool(App.settings.get_value("guide/hidden", false)) and not finished()
	for tool in [App.modules.placer, App.modules.brush, App.modules.measure, App.modules.paths]:
		tool.changed.connect(_step_aside)
	_step_aside()


# A small 3D view gets only the step that is next; a very low one, without how it is done.
func _make_room() -> void:
	var space := get_parent_control().size
	if space.x <= 0.0:
		return
	var now := 0 if space.x >= 640.0 and space.y >= 460.0 else (1 if space.y >= 330.0 else 2)
	if now != _room:
		_room = now
		_show()


# In the lower right corner, no larger than its words.
func _place() -> void:
	if not is_inside_tree():
		return
	size = Vector2.ZERO            # (at least its smallest size, which is what it gets)
	position = get_parent_control().size - size - Vector2(12, 12)


# Out of the way while a tool has the mouse: a click meant for the scene must not land on the card.
func _step_aside() -> void:
	visible = _wanted and not App.modules.tool_in_hand()


func _exit_tree() -> void:
	if App.modules:
		if App.modules.placer.placed.is_connected(_on_placed):
			App.modules.placer.placed.disconnect(_on_placed)
		for tool in [App.modules.placer, App.modules.brush, App.modules.measure, App.modules.paths]:
			if tool.changed.is_connected(_step_aside):
				tool.changed.disconnect(_step_aside)
	if App.host and GnHost.undo_redo().changed.is_connected(_on_changed):
		GnHost.undo_redo().changed.disconnect(_on_changed)
	if App.scenes and App.scenes.opened.is_connected(_on_scene):
		App.scenes.opened.disconnect(_on_scene)


static func done() -> Array:
	var d: Variant = App.settings.get_value("guide/done", [])
	return d if d is Array else []


static func finished() -> bool:
	return STEPS.all(func(s): return s[0] in done())


# What the scene was like when it opened: a mood or a view is new when it differs from that.
func _on_scene(_root: Node) -> void:
	_began_mood = GnMoods.current() if App.scenes.has_scene() else ""
	_began_views = GnCameras.cameras().size() if App.scenes.has_scene() else 0


func _on_placed(_node: Node3D) -> void:
	tick("place")


func _on_changed() -> void:
	if holding or not App.scenes.has_scene():
		return
	if not "light" in done() and GnMoods.current() not in ["", _began_mood]:
		tick("light")
	if not "view" in done() and GnCameras.cameras().size() > _began_views:
		tick("view")


## A step has been done.
func tick(step: String) -> void:
	var d := done().duplicate()
	if step in d:
		return
	d.append(step)
	App.settings.set_value("guide/done", d)
	App.settings.save()
	_show()
	if finished() and visible:
		App.notify.success("That is the whole way, from an empty site to a finished picture.", "Film and Share, along the top, make films and walkthroughs of the same scene.")
		await get_tree().create_timer(1.5).timeout
		_wanted = false
		visible = false


func _show() -> void:
	var d := done()
	var first := ""
	for s in STEPS:
		var row: Dictionary = _rows[s[0]]
		var is_done: bool = s[0] in d
		if first == "" and not is_done:
			first = s[0]
		var now: bool = first == s[0]
		row.mark.texture = GnIcons.tinted("success" if is_done else "dot", 18, P.GOOD if is_done else (P.BRAND_TEXT if now else P.OFF))
		row.label.theme_type_variation = &"SectionLabel" if now else (&"MutedLabel" if is_done else &"")
		row.how.visible = now and _room < 2
		row.all.visible = now or _room == 0
		if row.go:
			row.go.visible = not is_done
	_count.text = "%d of %d  " % [STEPS.filter(func(s): return s[0] in d).size(), STEPS.size()]
	_bar.value = STEPS.filter(func(s): return s[0] in d).size()
	custom_minimum_size.x = 330 if _room == 0 else 300
	_place()


## Opens what a step needs and lights up what to press.
func show_me(step: String) -> void:
	match step:
		"place":
			ws.show_page("Assets")
			await get_tree().process_frame
			CommandSearch.point_at(ws.tray)
		"light":
			ws.show_page("Environment")
			await get_tree().process_frame
			CommandSearch.point_at(ws.tray)
		"view":
			ws.go("Photo", "Views")
			await get_tree().process_frame
			CommandSearch.point_at(ws.genesis_panel.page_named("Cameras").get_child(0))
		"render":
			CommandSearch.point_at(ws.top_bar.render_button)


func put_away() -> void:
	_wanted = false
	visible = false
	App.settings.set_value("guide/hidden", true)
	App.settings.save()


## Guide on the rail, or Help > First Steps: shows it (from the beginning when it was finished), or puts it away.
func toggle() -> void:
	if visible:
		put_away()
		return
	if finished():
		App.settings.set_value("guide/done", [])
	App.settings.set_value("guide/hidden", false)
	App.settings.save()
	_on_scene(null)
	_show()
	_wanted = true
	_step_aside()
