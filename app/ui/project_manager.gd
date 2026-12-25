extends PanelContainer

# The first screen: begin something new, go on with what you were doing, or
# look inside a finished scene; and what the program needs, with a tick for
# what is there already.

const App := preload("res://app/core/app.gd")
const ProjectService := preload("res://app/core/project_service.gd")
const GnIcons := preload("res://addons/genesis/ui/gn_icons.gd")
const GnUi := preload("res://addons/genesis/ui/gn_ui.gd")
const P := preload("res://addons/genesis/ui/gn_palette.gd")
const Cards := preload("res://app/ui/cards.gd")
const TopBar := preload("res://app/ui/top_bar.gd")
const Templates := preload("res://app/templates.gd")
const Ready := preload("res://app/ui/ready_list.gd")

const SIDE := 288.0
const GAP := 14

var _recent: HFlowContainer
var _recent_head: Control
var _more: Button
var _all_recent := false
var _main: VBoxContainer
var _rows: Array = []              # rows of cards, laid out again when the window changes size


func _init() -> void:
	name = "ProjectManager"
	theme_type_variation = &"EditorPanel"
	# In a window shorter than the page (a laptop's), the page scrolls rather than
	# making the window taller than the screen.
	var outer := ScrollContainer.new()
	outer.name = "Scroll"
	outer.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(outer)
	var centre := CenterContainer.new()
	centre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(centre)
	var room := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		room.add_theme_constant_override("margin_" + side, 28)
	centre.add_child(room)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 40)
	room.add_child(columns)
	_build_side(columns)
	_main = VBoxContainer.new()
	_main.name = "Main"
	_main.add_theme_constant_override("separation", GAP)
	columns.add_child(_main)
	_build_main()


func _ready() -> void:
	refresh()
	resized.connect(_fit)
	_fit()


# ------------------------------------------------------------- the left side
func _build_side(columns: Control) -> void:
	var side := VBoxContainer.new()
	side.name = "Side"
	side.custom_minimum_size.x = SIDE
	side.add_theme_constant_override("separation", 8)
	columns.add_child(side)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	side.add_child(head)
	var logo := TextureRect.new()
	logo.texture = TopBar.logo_picture(58)
	logo.custom_minimum_size = Vector2(58, 58)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(logo)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -2)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(words)
	var title := Label.new()
	title.text = App.NAME
	title.theme_type_variation = &"TitleLabel"
	words.add_child(title)
	var version := Label.new()
	version.text = App.VERSION
	version.theme_type_variation = &"HintLabel"
	words.add_child(version)
	var what := Label.new()
	what.text = "Bring in a building, furnish it, light it, and make pictures, films and walkthroughs."
	what.theme_type_variation = &"MutedLabel"
	what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	what.custom_minimum_size.x = SIDE
	side.add_child(what)
	_space(side, 6)
	var make := _command("project.new", "add", &"PrimaryButton")
	make.custom_minimum_size.y = 42
	side.add_child(make)
	side.add_child(_command("project.open", "folder_open", &""))
	_space(side, 10)
	# What the program needs.
	side.add_child(_heading("Ready to work"))
	side.add_child(Ready.new())
	_space(side, 10)
	for c in [["help.docs", "help"], ["app.preferences", "settings"], ["project.import_plugin", "download"], ["help.about", "info"], ["app.quit", "log_out"]]:
		side.add_child(_command(c[0], c[1], &"ToolButton"))


func _space(parent: Control, height: float) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = height
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(gap)


static func _heading(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = &"HeadingLabel"
	return l


func _command(id: String, icon: String, kind: StringName) -> Button:
	var b := Button.new()
	b.name = id.replace(".", "_")
	b.text = App.actions.label_of(id)
	b.icon = GnIcons.get_icon(icon, 16)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = 36 if kind != &"ToolButton" else 30
	if kind != &"":
		b.theme_type_variation = kind
	b.pressed.connect(App.actions.run.bind(id))
	return b


# ------------------------------------------------------------- the pictures
func _build_main() -> void:
	# What was open lately, when there is something.
	_recent_head = HBoxContainer.new()
	var on := _heading("Go on with")
	on.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_recent_head.add_child(on)
	_more = Button.new()
	_more.theme_type_variation = &"TextButton"
	_more.focus_mode = Control.FOCUS_NONE
	_more.pressed.connect(func():
		_all_recent = not _all_recent
		refresh())
	_recent_head.add_child(_more)
	_main.add_child(_recent_head)
	_recent = _row()
	_main.add_child(_recent)
	_space(_main, 6)
	_main.add_child(_heading("Begin with"))
	var begin := _row()
	_main.add_child(begin)
	for t in Templates.ALL:
		begin.add_child(Cards.picture(t.name, t.about, Cards.load_picture(t.picture), 200.0, App.main.new_project.bind(t.name),
			"%s\nAsks for a name, then opens it." % t.more, t.icon))
	# The demos that came with the program: a copy of one opens, to try things on.
	var demos := ProjectService.demos()
	if demos.is_empty():
		return
	_space(_main, 6)
	_main.add_child(_heading("Look inside a finished scene"))
	var row := _row()
	_main.add_child(row)
	var names: Array = demos.keys()
	# Rooms first, then buildings, then the rest: what shows most, soonest.
	names.sort_custom(func(a, b): return _demo_rank(a) < _demo_rank(b))
	for demo in names:
		var folder: String = demos[demo]
		var about := str(ProjectService.manifest_of(folder).get("about", ""))
		row.add_child(Cards.picture(str(demo).trim_suffix(" demo"), about.get_slice(":", 0).get_slice(",", 0) if about != "" else "A demo",
			Cards.load_picture(folder.path_join("thumbnail.jpg")), 270.0, _open_demo.bind(folder),
			"%s%sOpens a copy in your projects folder, to change as you like." % [about, "\n\n" if about != "" else ""],
			"kind_furniture" if _demo_rank(demo) < 2 else ("kind_building" if "rchitect" in str(demo) else "page_set")))


func _row() -> HFlowContainer:
	var r := HFlowContainer.new()
	r.add_theme_constant_override("h_separation", GAP)
	r.add_theme_constant_override("v_separation", GAP)
	_rows.append(r)
	return r


# As many cards side by side as the window has room for.
func _fit() -> void:
	var wide := clampf(size.x - SIDE - 40.0 - 56.0 - 14.0, 640.0, 1120.0)
	_main.custom_minimum_size.x = wide
	for r in _rows:
		var cards: Array = (r as Control).get_children()
		if cards.is_empty():
			continue
		# Cards share the row's width evenly: none is left with a gap at its side.
		var least := float(r.get_meta("least", 215.0 if r != _rows[-1] or _rows.size() < 3 else 250.0))
		var across := maxi(int((wide + GAP) / (least + GAP)), 1)
		across = mini(across, maxi(cards.size(), 3 if r == _rows[-1] and _rows.size() > 2 else 4))
		var w := floorf((wide - GAP * (across - 1)) / across)
		for c: Button in cards:
			var pic := c.find_child("Picture", true, false) as Control
			var old: Vector2 = pic.custom_minimum_size
			pic.custom_minimum_size = Vector2(w - 16.0, roundf((w - 16.0) * 9.0 / 16.0))
			c.custom_minimum_size = Vector2(w, c.custom_minimum_size.y + pic.custom_minimum_size.y - old.y)


static func _demo_rank(demo: String) -> int:
	return 0 if "eading" in demo else (1 if "nterior" in demo else (2 if "rchitect" in demo else 3))


func _open_demo(source: String) -> void:
	var parent: String = App.settings.get_value("projects_dir", "")
	if parent == "":
		parent = ProjectService.default_projects_dir()
	var copy := ProjectService.copy_demo(source, parent)
	if copy == "":
		App.notify.error("The demo could not be copied.", "Check that %s can be written to." % GnUi.friendly_path(parent))
		return
	App.main.open_project_at(copy)


# ------------------------------------------------------------- recent projects
## Lists the projects opened lately. A project whose folder has gone is
## shown, marked, so the user can see why it will not open and remove it.
func refresh() -> void:
	for c in _recent.get_children():
		_recent.remove_child(c)
		c.queue_free()
	var recent: Array[String] = App.settings.recent_projects()
	_recent_head.visible = not recent.is_empty()
	_recent.visible = not recent.is_empty()
	_more.visible = recent.size() > 4
	_more.text = "Show fewer" if _all_recent else "Show all %d" % recent.size()
	for dir in recent.slice(0, 12 if _all_recent else 4):
		_recent.add_child(_recent_card(dir))
	_fit()


func _recent_card(dir: String) -> Control:
	var manifest := ProjectService.manifest_of(dir)
	var present := not manifest.is_empty()
	var picture := Cards.load_picture(ProjectService.picture_of(dir))
	var card := Cards.picture(str(manifest.get("name", dir.get_file())), GnUi.friendly_path(dir) if present else "Not there any more",
		picture, 200.0, App.main.open_project_at.bind(dir),
		dir if present else "%s is not there any more. Take it off the list, or put the folder back." % dir, "folder" if present else "warning")
	card.disabled = not present
	# Take it off the list: a small cross in the corner, while the mouse is on the card.
	var remove := Button.new()
	remove.name = "Remove"
	remove.icon = GnIcons.get_icon("close", 14)
	remove.tooltip_text = "Take it off this list. The project's files are not touched."
	remove.custom_minimum_size = Vector2(28, 28)
	remove.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	remove.offset_left = -38
	remove.offset_right = -10
	remove.offset_top = 10
	remove.offset_bottom = 38
	remove.focus_mode = Control.FOCUS_NONE
	remove.add_theme_stylebox_override("normal", _small_box(P.VEIL))
	remove.add_theme_stylebox_override("hover", _small_box(P.HOVER))
	remove.add_theme_stylebox_override("pressed", _small_box(P.HOVER))
	remove.visible = not present
	remove.pressed.connect(_remove.bind(dir))
	card.add_child(remove)
	card.mouse_entered.connect(func(): remove.visible = true)
	card.mouse_exited.connect(func(): remove.visible = not present or remove.is_hovered())
	remove.mouse_exited.connect(func(): remove.visible = not present or card.is_hovered())
	return card


static func _small_box(colour: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = colour
	s.set_corner_radius_all(6)
	s.set_content_margin_all(5)
	return s


func _remove(dir: String) -> void:
	App.settings.remove_recent(dir)
	App.settings.save()
	refresh()
