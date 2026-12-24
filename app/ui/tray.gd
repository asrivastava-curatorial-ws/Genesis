extends PanelContainer

# The tray under the 3D view: pictures to choose from, for the step you are
# on. Objects to place, materials to put on, a mood of light, the views you
# have saved, the styles a view can have. Pages with nothing to choose from
# have no tray.
#
# The lists of objects, materials and online results are the pages' own,
# lent to the tray (a page's `lend_tray()`), so they behave the same in both
# places; moods, views and styles are drawn here as cards.

const App := preload("res://app/core/app.gd")
const GnHost := preload("res://addons/genesis/core/gn_host.gd")
const GnScene := preload("res://addons/genesis/core/gn_scene.gd")
const GnIcons := preload("res://addons/genesis/ui/gn_icons.gd")
const GnMoods := preload("res://addons/genesis/core/gn_moods.gd")
const GnCameras := preload("res://addons/genesis/core/gn_cameras.gd")
const GnLook := preload("res://addons/genesis/core/gn_look.gd")
const ViewPictures := preload("res://app/ui/view_pictures.gd")

const CARD := Vector2(156, 122)
const PICTURE := Vector2(144, 81)
## Which page shows what: "lent" is the page's own list.
const KINDS := {
	"Assets": "lent", "Online": "lent", "Materials": "lent", "Landscape": "lent", "Set": "lent",
	"Environment": "moods", "Look": "looks",
	"Cameras": "views", "Render": "views", "Movie": "views", "Web": "views",
}

var panel: Control                 # the pages (GnPanel)
var pictures: ViewPictures
var kind := ""

var _head: HBoxContainer
var _title: Label
var _head_room: Control            # what a page lends for the heading: search, chips
var _body: Control
var _cards: HBoxContainer
var _card_scroll: ScrollContainer
var _lent := {}                    # page -> {"list", "head": [controls]}
var _section := ""
var _group := ButtonGroup.new()
var _refresh_queued := false


func _init() -> void:
	name = "Tray"
	theme_type_variation = &"SideBar"
	custom_minimum_size = Vector2(320, 172)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	add_child(col)
	var top := MarginContainer.new()
	for side in [["left", 14], ["right", 10], ["top", 8], ["bottom", 6]]:
		top.add_theme_constant_override("margin_" + side[0], side[1])
	col.add_child(top)
	_head = HBoxContainer.new()
	_head.add_theme_constant_override("separation", 12)
	top.add_child(_head)
	_title = Label.new()
	_title.theme_type_variation = &"SectionLabel"
	_head.add_child(_title)
	_head_room = HBoxContainer.new()
	_head_room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.add_child(_head_room)
	var room := MarginContainer.new()
	for side in [["left", 10], ["right", 10], ["top", 0], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + side[0], side[1])
	room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(room)
	_body = room
	_card_scroll = ScrollContainer.new()
	_card_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	room.add_child(_card_scroll)
	_cards = HBoxContainer.new()
	_cards.add_theme_constant_override("separation", 10)
	_card_scroll.add_child(_cards)
	pictures = ViewPictures.new()
	add_child(pictures)


func _ready() -> void:
	GnHost.undo_redo().changed.connect(_queue_refresh)
	GnHost.selection().selection_changed.connect(_queue_refresh)
	App.scenes.opened.connect(_on_scene)


func _exit_tree() -> void:
	if App.scenes and App.scenes.opened.is_connected(_on_scene):
		App.scenes.opened.disconnect(_on_scene)
	if App.host:
		for pair in [[GnHost.undo_redo().changed, _queue_refresh], [GnHost.selection().selection_changed, _queue_refresh]]:
			if pair[0].is_connected(pair[1]):
				pair[0].disconnect(pair[1])


## Whether the page called `section` has anything for the tray.
func has_for(section: String) -> bool:
	return KINDS.has(section)


## Shows what goes with the page called `section`. Returns whether there is anything.
func show_for(section: String) -> bool:
	_section = section
	kind = str(KINDS.get(section, ""))
	for page in _lent:
		_lent[page].list.visible = page == section
		for c in _lent[page].head:
			c.visible = page == section
	_card_scroll.visible = kind != "lent"
	if kind == "":
		return false
	if kind == "lent":
		if not _borrow(section):
			return false
		_title.text = str(_lent[section].title)
	else:
		var page: Control = panel.page_named(section)
		if page and page.has_method("leave_to_tray") and not page.has_meta(&"left_to_tray"):
			page.set_meta(&"left_to_tray", true)
			page.leave_to_tray()
		_title.text = {"moods": "Light in one click", "looks": "Styles", "views": "Saved views"}[kind]
		_fill()
	return true


# A page's own list, put in the tray the first time it is wanted.
func _borrow(section: String) -> bool:
	if _lent.has(section):
		return true
	var page: Control = panel.page_named(section)
	if page == null or not page.has_method("lend_tray"):
		return false
	var got: Dictionary = page.lend_tray()
	for c: Control in got.head:
		if c.get_parent():
			c.get_parent().remove_child(c)
		_head_room.add_child(c)
	var list: Control = got.list
	list.get_parent().remove_child(list)
	list.custom_minimum_size.y = 0
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(list)
	_lent[section] = got
	return true


func _on_scene(_root: Node) -> void:
	pictures.forget()
	_queue_refresh()


func _queue_refresh() -> void:
	if _refresh_queued or not is_visible_in_tree() or kind in ["", "lent"]:
		return
	_refresh_queued = true
	_refresh.call_deferred()


func _refresh() -> void:
	_refresh_queued = false
	if kind != "" and kind != "lent":
		_fill()


# ------------------------------------------------------------- cards
func _fill() -> void:
	var at := _card_scroll.scroll_horizontal
	for c in _cards.get_children():
		_cards.remove_child(c)
		c.queue_free()
	_group = ButtonGroup.new()
	_group.allow_unpress = true
	match kind:
		"moods":
			var now := GnMoods.current()
			for mood in GnMoods.names():
				_card(mood, GnMoods.picture(mood, 288), mood == now, _set_mood.bind(mood), "One click sets the time, the sky and the weather. Undo takes it back.")
		"views":
			_views()
		"looks":
			_looks()
	_card_scroll.set_deferred("scroll_horizontal", at)


# A card: a picture over a name. Returns [the button, the picture].
func _card(text: String, picture: Texture2D, on: bool, pressed: Callable, tip := "", fresh := false) -> Array:
	var b := Button.new()
	b.theme_type_variation = &"CardButton"
	b.custom_minimum_size = CARD
	b.toggle_mode = true
	b.button_group = _group
	b.set_pressed_no_signal(on)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	b.pressed.connect(pressed)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	col.add_theme_constant_override("separation", 5)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(col)
	var view := TextureRect.new()
	view.texture = picture
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED if fresh else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	view.clip_contents = true
	view.custom_minimum_size = PICTURE
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(view)
	var l := Label.new()
	l.text = text
	l.theme_type_variation = &"SmallLabel"
	l.add_theme_color_override("font_color", get_theme_color("font_color", "Label"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(l)
	_cards.add_child(b)
	return [b, view]


func _set_mood(mood: String) -> void:
	if GnMoods.apply(mood):
		panel.refresh()
		_queue_refresh()


# The views saved so far, each as it is now, and a card that saves another.
func _views() -> void:
	_card("Save this view", GnIcons.tinted("add", 34, get_theme_color("font_color", "BrandLabel")), false, _save_view,
		"Keeps what the 3D view shows now, to render or to come back to", true)
	var cams := GnCameras.cameras()
	var picked := GnHost.selected_nodes()
	for cam in cams:
		var made := _card(str(cam.name), pictures.get_picture(cam), picked.size() == 1 and picked[0] == cam, _go_to.bind(cam),
			"Click: the 3D view looks through it. Double-click its name in the scene list to rename it.")
		pictures.want(cam, made[1])


func _save_view() -> void:
	App.actions.run("add.camera")
	_queue_refresh()


func _go_to(cam: Camera3D) -> void:
	if not is_instance_valid(cam):
		return
	GnHost.select(cam)
	App.actions.run("view.look_through")


# Every style on a picture of the view it would be put on: the finishing
# pass itself, on the graphics card, over one small picture.
func _looks() -> void:
	var page: Control = panel.page_named("Look")
	var cam: Camera3D = page.camera() if page and page.has_method("camera") else null
	if cam == null:
		_card("Save a view first", GnIcons.tinted("camera", 34, get_theme_color("font_color", "BrandLabel")), false, _save_view,
			"A style belongs to a saved view: this saves what the 3D view shows now", true)
		return
	var look := GnLook.get_look(cam)
	var all: Dictionary = GnLook.PRESETS.duplicate()
	all.merge(GnLook.saved_looks())
	for name in all:
		var preset: Dictionary = GnLook.DEFAULTS.duplicate()
		preset.merge(all[name], true)
		var on := preset.keys().all(func(k): return k in ["title", "title_size", "logo", "logo_size", "logo_corner", "logo_opacity"] or look.get(k) == preset[k])
		var made := _card(name, pictures.get_picture(cam), on, _set_look.bind(name), "Puts this style on %s" % cam.name)
		(made[1] as TextureRect).material = GnLook.post_material(preset)
		pictures.want(cam, made[1])


func _set_look(name: String) -> void:
	var page: Control = panel.page_named("Look")
	if page and page.has_method("apply_named"):
		page.apply_named(name)
	_queue_refresh()
