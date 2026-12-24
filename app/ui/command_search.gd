extends PanelContainer

# Find anything (Ctrl+K): a setting by its name, a command, a page, an object
# of the scene, a model of the library. Type a few letters, Enter does it: a
# command runs, a setting is shown where it is and flashes, an object is
# selected and brought into view, a model is put in your hand to place.

const App := preload("res://app/core/app.gd")
const GnHost := preload("res://addons/genesis/core/gn_host.gd")
const GnIcons := preload("res://addons/genesis/ui/gn_icons.gd")
const GnPanel := preload("res://addons/genesis/ui/gn_panel.gd")
const GnUi := preload("res://addons/genesis/ui/gn_ui.gd")
const GnAssets := preload("res://addons/genesis/core/gn_assets.gd")
const GnMoods := preload("res://addons/genesis/core/gn_moods.gd")
const NodeKinds := preload("res://app/ui/node_kinds.gd")
const P := preload("res://addons/genesis/ui/gn_palette.gd")

const MOST := 60
## Other words people use for a thing, so "background" finds the sky.
const ALSO := {
	"hdri": "sky", "background": "sky", "fog": "haze", "blur": "depth", "bokeh": "depth", "zoom": "field", "fov": "field",
	"texture": "material", "paint": "material", "colour": "color", "color": "colour", "animation": "film", "video": "film", "movie": "film",
	"export": "render", "picture": "render", "image": "render", "photo": "render", "tour": "walkthrough", "vr": "walkthrough", "web": "walkthrough",
	"grass": "plant", "vegetation": "plant", "people": "person", "lamp": "light", "sunlight": "sun", "shadow": "sun", "delete": "remove", "copy": "duplicate",
	"import": "bring", "open": "bring", "4k": "size", "resolution": "size", "gpu": "graphics", "speed": "graphics", "slow": "graphics", "lag": "graphics",
	"preferences": "settings", "options": "preferences",
}

var panel: Control                 # the pages (GnPanel)
var show_page := Callable()        # opens a page by its name, wherever it is

var _field: LineEdit
var _list: Tree
var _all: Array = []               # {"text", "sub", "icon", "words", "do"}
var _shown: Array = []


func _init() -> void:
	name = "Search"
	theme_type_variation = &"Popover"
	visible = false
	custom_minimum_size = Vector2(580, 0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	var room := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		room.add_theme_constant_override("margin_" + side, 6)
	room.add_child(col)
	add_child(room)
	_field = LineEdit.new()
	_field.placeholder_text = "Find a setting, a command, an object or a model"
	_field.right_icon = GnIcons.tinted("search", 16, P.DIM)
	_field.custom_minimum_size.y = 40
	_field.text_changed.connect(func(_t): _filter())
	_field.gui_input.connect(_on_key)
	_field.focus_exited.connect(func(): close.call_deferred())
	col.add_child(_field)
	_list = Tree.new()
	_list.custom_minimum_size.y = 372
	_list.focus_mode = Control.FOCUS_NONE
	_list.columns = 2
	_list.hide_root = true
	_list.select_mode = Tree.SELECT_ROW
	_list.set_column_expand_ratio(0, 3)
	_list.set_column_expand_ratio(1, 2)
	_list.item_mouse_selected.connect(func(_at, button): if button == MOUSE_BUTTON_LEFT: _run(_index()))
	col.add_child(_list)


## Opens over the window, a little above the middle, ready to type in.
func open() -> void:
	_gather()
	visible = true
	size = get_combined_minimum_size()
	var room := (get_parent() as Control).size
	position = Vector2((room.x - size.x) * 0.5, maxf(room.y * 0.13, 60.0)).round()
	_field.text = ""
	_filter()
	_field.grab_focus()


func close() -> void:
	visible = false


func _on_key(e: InputEvent) -> void:
	if not e is InputEventKey or not e.pressed:
		return
	var i := _index()
	match e.keycode:
		KEY_DOWN, KEY_UP:
			if not _shown.is_empty():
				_pick(wrapi(i + (1 if e.keycode == KEY_DOWN else -1), 0, _shown.size()))
			accept_event()
		KEY_ENTER, KEY_KP_ENTER:
			if i >= 0:
				_run(i)
			accept_event()
		KEY_ESCAPE:
			close()
			accept_event()


# The row that is picked, or -1.
func _index() -> int:
	var item := _list.get_selected()
	return item.get_index() if item else -1


func _pick(i: int) -> void:
	var item := _list.get_root().get_child(i) if _list.get_root() and i < _list.get_root().get_child_count() else null
	if item:
		item.select(0)
		_list.scroll_to_item(item)


func _run(i: int) -> void:
	if i < 0 or i >= _shown.size():
		return
	var what: Dictionary = _shown[i]
	close()
	(what.do as Callable).call_deferred()


# ------------------------------------------------------------- what there is
func _gather() -> void:
	_all.clear()
	for m in GnPanel.MODES:
		for s in m[3]:
			for p in GnPanel.STEPS[s][1]:
				var about: Array = GnPanel.ABOUT[p[1]]
				if not _all.any(func(a): return a.key == "page:" + p[1]):
					_put("page:" + p[1], about[2], "%s › %s" % [m[0], s], about[0], show_page.bind(p[1]), about[1])
	for id in App.actions.ids():
		if App.actions.is_enabled(id) and id != "view.search":
			var a: Variant = App.actions.get_action(id)
			_put("do:" + id, App.actions.label_of(id).trim_suffix("…"), a.shortcut.get_as_text() if a.shortcut else "Command", "chevron_right", App.actions.run.bind(id))
	if App.scenes.has_scene():
		for mood in GnMoods.names():
			_put("mood:" + mood, "Mood: " + mood, "Light", "page_environment", func(): GnMoods.apply(mood); panel.refresh())
	# What is chosen in Preferences, under the words people look for it by.
	for l in [["Colours: night, day or high contrast", "palette theme dark light mode contrast bright dim"], ["Typeface", "font letters inter jetbrains"],
			["Interface size", "bigger larger smaller text words scale zoom hidpi"], ["Show every setting", "advanced expert unfold all"], ["3D view quality", "fast slow smooth shadows fps performance"]]:
		_put("do:prefs:" + l[0], l[0], "Preferences", "settings", App.actions.run.bind("app.preferences"), l[1])
	_gather_settings()
	_gather_things()


func _put(key: String, text: String, sub: String, icon: String, do: Callable, more := "") -> void:
	_all.append({"key": key, "text": text, "sub": sub, "icon": icon, "do": do, "words": ("%s %s %s" % [text, sub, more]).to_lower()})


# Every named control on every page, read from the pages themselves.
func _gather_settings() -> void:
	for section in GnPanel.ABOUT:
		var page: Control = panel.page_named(section)
		if page == null:
			continue
		var heading: String = GnPanel.ABOUT[section][2]
		var icon: String = GnPanel.ABOUT[section][0]
		var seen := {}
		for c in page.find_children("*", "Control", true, false):
			var text := ""
			if c is FoldableContainer:
				text = (c as FoldableContainer).title
			elif c is OptionButton or c is ColorPickerButton or c is LineEdit:
				continue
			elif c is BaseButton:
				text = str(c.get("text"))
			elif c is Label and c.theme_type_variation == &"" and not c.get_parent() is PanelContainer:
				text = (c as Label).text
			text = text.trim_suffix("…").strip_edges()
			if text.length() < 3 or text.length() > 48 or seen.has(text):
				continue
			seen[text] = true
			_put("set:%s:%s" % [section, text], text, heading, icon, _point_at.bind(section, c), c.tooltip_text)


# Opens the page a control is on, unfolds what it is in, brings it into view and lights it up a moment.
func _point_at(section: String, c: Control) -> void:
	show_page.call(section)
	if not is_instance_valid(c):
		return
	point_at(c)


## Shows where a control is: its section opened, scrolled to, and a ring round it that fades.
static func point_at(c: Control) -> void:
	GnUi.unfold_to(c)
	await c.get_tree().process_frame
	await c.get_tree().process_frame
	if not is_instance_valid(c) or not c.is_visible_in_tree():
		return
	var row: Control = c
	if c is Label and c.get_parent() is BoxContainer and not c.get_parent() is VBoxContainer:
		row = c.get_parent()
	var up := row.get_parent()
	while up:
		if up is ScrollContainer:
			(up as ScrollContainer).ensure_control_visible(row)
			break
		up = up.get_parent()
	await c.get_tree().process_frame
	if not is_instance_valid(row):
		return
	var ring := Panel.new()
	var look := StyleBoxFlat.new()
	look.draw_center = false
	look.border_color = P.BRAND
	look.set_border_width_all(2)
	look.set_corner_radius_all(8)
	look.set_expand_margin_all(5)
	ring.add_theme_stylebox_override("panel", look)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.top_level = true
	row.add_child(ring)
	var place := row.get_global_rect()
	ring.global_position = place.position
	ring.size = place.size
	var t := ring.create_tween()
	t.tween_interval(1.1)
	t.tween_property(ring, "modulate:a", 0.0, 0.7)
	t.tween_callback(ring.queue_free)


func _gather_things() -> void:
	var root := GnHost.edited_scene_root()
	if root:
		for n in root.get_children():
			if n is Node3D:
				_put("obj:%d" % n.get_instance_id(), str(n.name), "In the scene · %s" % NodeKinds.kind(n), NodeKinds.icon_name(n), func():
					if is_instance_valid(n):
						GnHost.select(n)
						App.actions.run("view.frame_selection"))
		for a in GnAssets.scan().assets:
			_put("asset:" + a.path, a.label(), "Place · %s" % str(a.category).capitalize(), "page_assets",
				func(): GnHost.start_placing(a.path, a.category, a.label()), a.name)


# ------------------------------------------------------------- finding
func _filter() -> void:
	var said := _field.text.strip_edges().to_lower()
	var words := Array(said.split(" ", false))
	var found: Array = []
	for a in _all:
		var score := _score(a, said, words)
		if score > 0.0:
			found.append([score, a])
	found.sort_custom(func(x, y): return x[0] > y[0])
	_shown = found.slice(0, MOST).map(func(f): return f[1])
	_list.clear()
	var top := _list.create_item()
	for a in _shown:
		var item := _list.create_item(top)
		item.set_text(0, a.text)
		item.set_icon(0, GnIcons.get_icon(a.icon, 18))
		item.set_icon_modulate(0, P.of_kind(a.icon))
		item.set_text(1, a.sub)
		item.set_custom_color(1, P.DIM)
		item.set_text_alignment(1, HORIZONTAL_ALIGNMENT_RIGHT)
	if not _shown.is_empty():
		_pick(0)


# How well an entry answers what was typed: 0 is not at all. Before anything is typed, the pages.
static func _score(a: Dictionary, said: String, words: Array) -> float:
	if said == "":
		return 1.0 if str(a.key).begins_with("page:") else 0.0
	var text := str(a.text).to_lower()
	var score := 0.0
	for w in words:
		var other := str(ALSO.get(w, ""))
		if text.begins_with(w):
			score += 10.0
		elif (" " + text).contains(" " + w):
			score += 7.0
		elif text.contains(w):
			score += 4.0
		elif other != "" and text.contains(other):
			score += 3.0
		elif str(a.words).contains(w):
			score += 2.0
		else:
			return 0.0
	if text == said:
		score += 12.0
	# Pages and commands before settings, and those before the many objects and models.
	var kind := str(a.key).get_slice(":", 0)
	score += {"page": 1.5, "do": 1.0, "mood": 0.8, "set": 0.6, "obj": 0.3}.get(kind, 0.0)
	return score - text.length() * 0.01
