@tool
extends VBoxContainer

# Every page of the program, one showing at a time, under its name and what it
# is for. The program (app/ui/workspace.gd) puts this beside the 3D view and
# goes between pages by its modes and steps (MODES, STEPS); the Godot editor's
# dock (gn_dock.gd) has a strip of icons, one a page. It reaches the
# application only through GnHost.

const GnHost := preload("res://addons/genesis/core/gn_host.gd")
const GnIcons := preload("res://addons/genesis/ui/gn_icons.gd")
const PageScene := preload("res://addons/genesis/ui/page_scene.gd")
const PageAssets := preload("res://addons/genesis/ui/page_assets.gd")
const PageEnvironment := preload("res://addons/genesis/ui/page_environment.gd")
const PageCameras := preload("res://addons/genesis/ui/page_cameras.gd")
const PageRender := preload("res://addons/genesis/ui/page_render.gd")
const PageLandscape := preload("res://addons/genesis/ui/page_landscape.gd")
const PageMaterials := preload("res://addons/genesis/ui/page_materials.gd")
const PageLook := preload("res://addons/genesis/ui/page_look.gd")
const PageMovie := preload("res://addons/genesis/ui/page_movie.gd")
const PageSet := preload("res://addons/genesis/ui/page_set.gd")
const PagePlans := preload("res://addons/genesis/ui/page_plans.gd")
const PageShow := preload("res://addons/genesis/ui/page_show.gd")
const PageOnline := preload("res://addons/genesis/ui/page_online.gd")
const PageWeb := preload("res://addons/genesis/ui/page_web.gd")
const GnBrush := preload("res://addons/genesis/core/gn_brush.gd")
const GnMeasure := preload("res://addons/genesis/core/gn_measure.gd")

## What a person sets out to do, in order: the modes along the top of the
## program. Each has a few steps, and a step is one page or two.
const MODES := [
	["Build", "kind_building", "Bring in the building, dress it and light it", ["Import", "Objects", "Materials", "Light", "Nature", "Exhibits"]],
	["Photo", "camera", "Frame views, give them a style, render pictures", ["Views", "Style", "Render"]],
	["Film", "film", "Fly-throughs, with people and traffic on the move", ["Views", "Film"]],
	["Share", "globe", "A walkthrough people open from a link, or in a headset", ["Views", "Walkthrough"]],
]
## Each step: its icon, and its pages as [words on the tab, page].
const STEPS := {
	"Import": ["page_scene", [["Building", "Scene"], ["Drawings", "Plans"]]],
	"Objects": ["page_assets", [["My library", "Assets"], ["Get more", "Online"]]],
	"Materials": ["page_materials", [["Materials", "Materials"]]],
	"Light": ["page_environment", [["Light", "Environment"]]],
	"Nature": ["kind_tree", [["Nature", "Landscape"]]],
	"Exhibits": ["page_set", [["Pieces", "Set"], ["Show", "Show"]]],
	"Views": ["page_cameras", [["Views", "Cameras"]]],
	"Style": ["page_look", [["Style", "Look"]]],
	"Render": ["page_render", [["Render", "Render"]]],
	"Film": ["page_movie", [["Film", "Movie"]]],
	"Walkthrough": ["walk", [["Walkthrough", "Web"]]],
}
## Each page's icon, its heading and what it is for.
const ABOUT := {
	"Scene": ["page_scene", "Bring in the building, its site and its surroundings.", "Building and site"],
	"Plans": ["page_plans", "Build on the real drawings: floor plans and CAD at true size.", "Drawings"],
	"Assets": ["page_assets", "Pick something below, then click where it goes.", "Objects"],
	"Online": ["page_online", "Free models, materials and skies, kept in your library.", "Get more"],
	"Environment": ["page_environment", "Pick a mood below, or set the sun, sky and weather yourself.", "Light and weather"],
	"Landscape": ["page_landscape", "Paint plants onto the ground, and shape the ground.", "Nature"],
	"Set": ["page_set", "Plinths, cases and panels; stages, screens and lights.", "Exhibits and events"],
	"Materials": ["page_materials", "Click a surface in the 3D view, then a material below.", "Materials"],
	"Cameras": ["page_cameras", "Move the 3D view until it looks right, then save it.", "Views"],
	"Look": ["page_look", "Light, colour and lens for each view.", "Style"],
	"Render": ["page_render", "Make the picture.", "Render"],
	"Movie": ["page_movie", "Join your views into a film.", "Film"],
	"Web": ["globe", "A walkthrough for browsers and VR headsets, opened from a link.", "Walkthrough"],
	"Show": ["page_show", "Run the event before it happens: live screens and cues.", "Show"],
}

## Another page is open now.
signal section_changed(section: String)

var brush: GnBrush:
	set(b):
		brush = b
		_landscape.brush = b
var measure: GnMeasure:
	set(m):
		measure = m
		_scene.measure = m
		_plans.measure = m
		_assets.measure = m

var _pages: Array[Control] = []
var _stack: VBoxContainer
var _nav := {}
var _title: Label
var _subtitle: Label
var _tabs: PanelContainer
var _tabs_row: HBoxContainer
var _bar: Control
var _shown := ""
var _assets: Control
var _landscape: Control
var _scene: Control
var _plans: Control
# What this panel is connected to, kept so the same objects are disconnected.
var _sel: Object
var _files: Object


func _init() -> void:
	custom_minimum_size = Vector2(326, 0)
	add_theme_constant_override("separation", 0)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 0)
	add_child(body)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 0)
	body.add_child(content)
	# The open page's name, what it is for, and its neighbour in the same step.
	var header := PanelContainer.new()
	header.theme_type_variation = &"PanelHeader"
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 5)
	header.add_child(words)
	_title = Label.new()
	_title.theme_type_variation = &"PageTitle"
	words.add_child(_title)
	_subtitle = Label.new()
	_subtitle.theme_type_variation = &"SmallLabel"
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle.custom_minimum_size.x = 120
	words.add_child(_subtitle)
	_tabs = PanelContainer.new()
	_tabs.name = "Tabs"
	_tabs.theme_type_variation = &"Segment"
	_tabs.visible = false
	_tabs_row = HBoxContainer.new()
	_tabs_row.add_theme_constant_override("separation", 2)
	_tabs.add_child(_tabs_row)
	var gap := MarginContainer.new()
	gap.add_theme_constant_override("margin_top", 7)
	gap.add_child(_tabs)
	words.add_child(gap)
	content.add_child(header)
	_stack = VBoxContainer.new()
	_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stack.add_theme_constant_override("separation", 0)
	content.add_child(_stack)
	# The pages, one icon each, down the outer edge.
	var bar := PanelContainer.new()
	bar.name = "ActivityBar"
	bar.theme_type_variation = &"ActivityBar"
	var nav := VBoxContainer.new()
	nav.add_theme_constant_override("separation", 0)
	# Fourteen icons are taller than a short window: the strip scrolls (with the wheel) rather
	# than making the whole window taller than the screen.
	var strip := ScrollContainer.new()
	strip.name = "Icons"
	strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	strip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	strip.add_child(nav)
	bar.add_child(strip)
	body.add_child(bar)
	_bar = bar
	var group := ButtonGroup.new()
	_assets = PageAssets.new()
	_landscape = PageLandscape.new()
	_scene = PageScene.new()
	_plans = PagePlans.new()
	# In the order a user works: model in, surroundings, look, then output.
	for page in [_scene, _plans, _assets, PageOnline.new(), PageEnvironment.new(),
			_landscape, PageSet.new(),
			PageMaterials.new(),
			PageCameras.new(), PageLook.new(), PageRender.new(), PageMovie.new(), PageWeb.new(), PageShow.new()]:
		# Tall pages scroll rather than stretching the panel.
		var scroll := ScrollContainer.new()
		scroll.name = page.name
		scroll.theme_type_variation = &"PageScroll"
		# (A page never makes the panel wider: the 3D view beside it would jump from page to page.)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(page)
		_stack.add_child(scroll)
		_pages.append(page)
		var b := Button.new()
		b.name = page.name
		b.theme_type_variation = &"ActivityButton"
		var about: Array = ABOUT.get(page.name, ["page_scene", ""])
		b.icon = GnIcons.get_icon(about[0], 22)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size = Vector2(46, 44)
		b.tooltip_text = "%s\n%s" % [page.name, about[1]]
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(show_section.bind(page.name))
		nav.add_child(b)
		_nav[page.name] = b
	show_section("Scene")


func _enter_tree() -> void:
	_sel = GnHost.selection()
	_files = GnHost.filesystem()
	if not _sel.selection_changed.is_connected(refresh):
		_sel.selection_changed.connect(refresh)
	if not _files.filesystem_changed.is_connected(_assets.refresh):
		_files.filesystem_changed.connect(_assets.refresh)
	_steps_done = GnHost.undo_redo()
	if _steps_done and _steps_done.has_signal("changed") and not _steps_done.changed.is_connected(_on_change):
		_steps_done.changed.connect(_on_change)


func _ready() -> void:
	_assets.refresh()
	refresh()


func _exit_tree() -> void:
	# The selection and filesystem objects outlive this panel, so connections
	# are cut by hand; otherwise a closed panel keeps getting called.
	if _sel and _sel.selection_changed.is_connected(refresh):
		_sel.selection_changed.disconnect(refresh)
	if _files and _files.filesystem_changed.is_connected(_assets.refresh):
		_files.filesystem_changed.disconnect(_assets.refresh)
	if _steps_done and _steps_done.has_signal("changed") and _steps_done.changed.is_connected(_on_change):
		_steps_done.changed.disconnect(_on_change)
	_sel = null
	_files = null
	_steps_done = null


## The program has its own way between pages (modes and steps): the strip of
## icons is for the Godot editor's dock.
func hide_strip() -> void:
	_bar.visible = false


## The step a page belongs to ("Assets" is in "Objects"), and that step's pages.
static func step_of(section: String) -> String:
	for step in STEPS:
		for page in STEPS[step][1]:
			if page[1] == section:
				return step
	return ""


## The modes a page is in ("Cameras" is in Photo, Film and Share).
static func modes_of(section: String) -> Array:
	var step := step_of(section)
	return MODES.filter(func(m): return step in m[3]).map(func(m): return m[0])


# The open page's lines for messages: shown while they have something to say.
var _messages: Array[Label] = []
var _look_again := 0.0
var _steps_done: Object             # the undo history
var _stale := false


# Something has been changed, or taken back: the open page shows it, once the mouse is let go.
func _on_change() -> void:
	_stale = true


func _process(delta: float) -> void:
	if _stale and is_visible_in_tree() and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_stale = false
		var open := page_named(current_section())
		var focus := get_viewport().gui_get_focus_owner()
		if open and open != _assets and open.has_method("refresh") and not (focus is LineEdit and open.is_ancestor_of(focus)):
			open.refresh()
	_look_again -= delta
	if _look_again > 0.0 or not is_visible_in_tree():
		return
	_look_again = 0.1
	_show_messages()


func _show_messages() -> void:
	for l in _messages:
		if is_instance_valid(l) and l.visible != (l.text != ""):
			l.visible = l.text != ""


func show_section(section: String) -> void:
	for scroll in _stack.get_children():
		scroll.visible = scroll.name == section
	if _nav.has(section):
		_nav[section].button_pressed = true
	var about: Array = ABOUT.get(section, ["", "", section])
	_title.text = about[2]
	_subtitle.text = about[1]
	_fill_tabs(section)
	var page := page_named(section)
	if page and page.has_method("refresh"):
		page.refresh()
	_messages.clear()
	if page:
		_tame(page)
		for l in page.find_children("*", "Label", true, false):
			if l.has_meta(&"message"):
				_messages.append(l)
		_show_messages()
	if section != _shown:
		_shown = section
		section_changed.emit(section)


# The step's other page, as tabs under the heading.
func _fill_tabs(section: String) -> void:
	var step := step_of(section)
	var pages: Array = STEPS[step][1] if step != "" else []
	_tabs.visible = pages.size() > 1
	(_tabs.get_parent() as Control).visible = _tabs.visible
	if _tabs_row.get_meta("step", "") != step:
		_tabs_row.set_meta("step", step)
		for c in _tabs_row.get_children():
			_tabs_row.remove_child(c)
			c.queue_free()
		var group := ButtonGroup.new()
		for p in pages:
			var b := Button.new()
			b.name = p[1]
			b.text = p[0]
			b.theme_type_variation = &"SegmentButton"
			b.toggle_mode = true
			b.button_group = group
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.focus_mode = Control.FOCUS_NONE
			b.pressed.connect(show_section.bind(p[1]))
			_tabs_row.add_child(b)
	for b in _tabs_row.get_children():
		(b as Button).set_pressed_no_signal(b.name == section)


## The page called `section` ("Scene", "Render"...), or null.
func page_named(section: String) -> Control:
	var scroll := _stack.get_node_or_null(section)
	return scroll.get_child(0) as Control if scroll and scroll.get_child_count() > 0 else null


## The page showing now.
func current_section() -> String:
	for scroll in _stack.get_children():
		if scroll.visible:
			return str(scroll.name)
	return ""


# Pages re-read the scene. The asset library is left out: it follows the
# filesystem, not the selection, and rescanning it on every click is waste.
# Two that take a moment wait until they are opened.
func refresh() -> void:
	for page in _pages:
		if page != _assets and page.has_method("refresh") and (page.is_visible_in_tree() or not str(page.name) in ["Landscape", "Movie"]):
			page.refresh()
	var shown := page_named(current_section())
	if shown:
		_tame(shown)
	_show_messages()


# Long words on buttons and tick boxes wrap, and drop-downs shorten what they
# show, rather than widening the panel: it keeps its width from page to page.
static func _tame(node: Node) -> void:
	for c in node.find_children("*", "BaseButton", true, false):
		if c is OptionButton:
			(c as OptionButton).clip_text = true
			(c as OptionButton).fit_to_longest_item = false
		elif c is Button and (c as Button).text.length() > 22 and (c as Button).autowrap_mode == TextServer.AUTOWRAP_OFF \
				and not c.get_parent() is FlowContainer:
			# (Not in a row that flows: there a button that may break its words is given no width at all.)
			(c as Button).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
