@tool
extends VBoxContainer

# Pieces for exhibitions and events, made to size: plinths, cases and panels;
# LED walls from cabinet specs, truss at standard sizes, stage decks from
# standard modules; lights, sound, effects and people. Each is a parametric
# object: select it and change it in the Properties.

const GnUi := preload("res://addons/genesis/ui/gn_ui.gd")
const GnScene := preload("res://addons/genesis/core/gn_scene.gd")
const GnPlacement := preload("res://addons/genesis/core/gn_placement.gd")
const LedWall := preload("res://addons/genesis/set/gn_led_wall.gd")
const Truss := preload("res://addons/genesis/set/gn_truss.gd")
const StageDeck := preload("res://addons/genesis/set/gn_stage_deck.gd")
const Fixture := preload("res://addons/genesis/set/gn_light_fixture.gd")
const GnAssets := preload("res://addons/genesis/core/gn_assets.gd")
const Crowd := preload("res://addons/genesis/set/gn_crowd.gd")
const LineArray := preload("res://addons/genesis/set/gn_line_array.gd")
const Effect := preload("res://addons/genesis/set/gn_effect.gd")
const FlyingScreen := preload("res://addons/genesis/set/gn_flying_screen.gd")
const AreaLight := preload("res://addons/genesis/set/gn_area_light.gd")
const GnHost := preload("res://addons/genesis/core/gn_host.gd")
const GnPaths := preload("res://addons/genesis/core/gn_paths.gd")
const GnIcons := preload("res://addons/genesis/ui/gn_icons.gd")
const P := preload("res://addons/genesis/ui/gn_palette.gd")
const Exhibit := preload("res://addons/genesis/set/gn_exhibit.gd")

var _report: Label
var _export: Button
var _message: Label


func _init() -> void:
	name = "Set"
	# In the program the pieces are pictures in the tray and the page has their
	# kinds; in the Godot editor's dock they are buttons, under folds.
	for group in GROUPS:
		var fold := GnUi.section(self, group, GROUPS[group][1], group == GROUPS.keys()[0])
		_folds.append(fold.get_parent())
		for p in pieces():
			if p.group == group:
				GnUi.button(fold, p.label, _add_piece.bind(p), p.icon)
	var sel := GnUi.section(self, "What is selected", "What is selected, in numbers", true)
	_report = GnUi.note(sel, "")
	_export = GnUi.button(sel, "Save pixel map for the processor…", _save_map, "save")
	_message = GnUi.note(self, "")


## The kinds of piece: an icon and what is in it.
const GROUPS := {
	"Exhibition": ["kind_dimension", "Plinths, glass cases, panels, kiosks, barriers, benches"],
	"Stage": ["kind_stage", "LED walls, decks and truss at their real sizes"],
	"Lights": ["kind_spot", "Moving heads, washes, lamps, panels and strips of light"],
	"Sound": ["kind_speaker", "Line arrays"],
	"Effects": ["kind_effect", "Fire, smoke, confetti, water, sparks"],
	"People": ["kind_crowd", "Crowds: standing, seated, milling about"],
}
const NOTES := {
	"Exhibition": "Made to size: change width, height and colour in the %s. A panel or a kiosk can show a picture of yours.",
	"Stage": "At real sizes, from makers' specifications. Rows, columns and lengths are in the %s.",
	"Lights": "Beams show in the air with Stage haze on (Light > Strength and haze). Aim and colour are in the %s.",
	"Sound": "Boxes and splay are in the %s.",
	"Effects": "Warmed up, so a still shows them in full. Size and amount are in the %s.",
	"People": "A crowd faces its forward: turn it to face the stage. How many and how close is in the %s.",
}

var _folds: Array = []
var _group := "Exhibition"
var _group_note: Label
var _group_buttons := {}
var _pictures: ItemList
var _shown: Array = []


## Everything this page can add: {"group", "label", "icon", "make": returns a
## new one, "offset": from the spot it is put, "role", "on_wall"}.
func pieces() -> Array:
	var out: Array = []
	var add := func(group: String, label: String, icon: String, make: Callable, offset := Vector3.ZERO, role := "", on_wall := false):
		out.append({"group": group, "label": label, "icon": icon, "make": make, "offset": offset, "role": role, "on_wall": on_wall})
	for k in Exhibit.KINDS:
		# (What hangs on a wall is held by its middle.)
		add.call("Exhibition", k, "kind_dimension", Exhibit.make.bind(k), Vector3(0, -Exhibit.SIZES[k].y * 0.5, 0) if k == "Wall panel" else Vector3.ZERO, "", k == "Wall panel")
	add.call("Stage", "LED wall", "kind_screen", _named.bind(LedWall, "LED wall"), Vector3.ZERO, "led_wall")
	add.call("Stage", "Stage deck", "kind_stage", _named.bind(StageDeck, "Stage"), Vector3.ZERO, "stage")
	add.call("Stage", "Truss span", "kind_truss", _named.bind(Truss, "Truss"), Vector3(-3, 5, 0), "truss")
	add.call("Stage", "Goalpost", "kind_truss", _goalpost, Vector3.ZERO, "truss")
	add.call("Stage", "Circle truss", "kind_truss", _circle, Vector3(0, 7, -4), "truss")
	add.call("Stage", "Flying screen", "kind_aircraft", _named.bind(FlyingScreen, "Flying screen"), Vector3(0, 40, 0), "flying_screen")
	for k in [["Moving head", "Beam (moving head)", "", "kind_spot", 6.0], ["Wash light", "Wash", "", "kind_lighting", 6.0], ["Downlight", "Downlight", "", "kind_area_light", 2.7],
			["Bulb", "Bulb", "", "kind_light", 2.7], ["Moving spot", "Beam (moving head)", "spot_gigapointe", "kind_spot", 6.0], ["LED wash", "Wash", "wash_aurora", "kind_lighting", 6.0]]:
		add.call("Lights", k[0], k[3], _light.bind(k[1], k[2]), Vector3(0, k[4], 0), "light")
	for k in [["Area light", "Rectangle", Vector2(1.2, 0.6)], ["Light strip", "Strip", Vector2(2.4, 0.05)], ["Round panel", "Disc", Vector2(0.6, 0.6)]]:
		add.call("Lights", k[0], "kind_area_light", _area.bind(k[0], k[1], k[2]), Vector3(0, 3, 0), "light")
	add.call("Sound", "Line array", "kind_speaker", _named.bind(LineArray, "Line array"), Vector3(0, 9, 0), "speakers")
	for k in Effect.KINDS:
		add.call("Effects", k, "kind_effect", _effect.bind(k), Vector3.ZERO, "effect")
	for k in [["Concert crowd", "Concert"], ["Seated audience", "Seated"], ["Milling about", "Milling about"], ["Frustrated queue", "Frustrated"]]:
		add.call("People", k[0], "kind_crowd", _crowd.bind(k[1]), Vector3.ZERO, "people")
	return out


## The pieces as pictures, for the tray under the 3D view; the page keeps their kinds.
func lend_tray() -> Dictionary:
	for f in _folds:
		f.visible = false
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 3)
	var buttons := ButtonGroup.new()
	for g in GROUPS:
		var b := Button.new()
		b.text = g
		b.icon = GnIcons.tinted(GROUPS[g][0], 16, P.of_kind(GROUPS[g][0]))
		b.tooltip_text = GROUPS[g][1]
		b.theme_type_variation = &"SegmentButton"
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.button_group = buttons
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func():
			_group = g
			_fill_pictures())
		grid.add_child(b)
		_group_buttons[g] = b
	add_child(grid)
	move_child(grid, 0)
	_group_note = GnUi.note(self, " ")
	move_child(_group_note, 1)
	_pictures = ItemList.new()
	_pictures.icon_mode = ItemList.ICON_MODE_TOP
	_pictures.fixed_icon_size = Vector2i(88, 88)
	_pictures.fixed_column_width = 124
	_pictures.max_columns = 0
	_pictures.same_column_width = true
	_pictures.max_text_lines = 1
	_pictures.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_pictures.item_clicked.connect(func(i, _at, button): if button == MOUSE_BUTTON_LEFT and i < _shown.size(): _add_piece(_shown[i]))
	add_child(_pictures)
	var tip := Label.new()
	tip.text = "Click one, then click where it goes"
	tip.theme_type_variation = &"SmallLabel"
	_fill_pictures()
	return {"title": "Pieces", "list": _pictures, "head": [tip]}


var _filling := 0

func _fill_pictures() -> void:
	_filling += 1
	var mine := _filling
	for g in _group_buttons:
		(_group_buttons[g] as Button).set_pressed_no_signal(g == _group)
	_group_note.text = NOTES[_group] % GnHost.properties_panel()
	_shown = pieces().filter(func(p): return p.group == _group)
	_pictures.clear()
	for p in _shown:
		_pictures.add_item(p.label, GnIcons.tinted(p.icon, 48, P.of_kind(p.icon)))
	for i in _shown.size():
		var pic: Texture2D = await GnHost.piece_preview(_shown[i].label if i < _shown.size() else "", _shown[i].make if i < _shown.size() else Callable(), 176)
		if mine != _filling or not is_inside_tree():
			return
		if pic and i < _pictures.item_count:
			_pictures.set_item_icon(i, pic)


# Puts a piece in: it follows the mouse until it is put down, where the host can; else in front of the view.
func _add_piece(p: Dictionary) -> void:
	if GnScene.root() == null:
		_message.text = "Open or make a scene first."
		return
	if p.label == "Line array" and LineArray.elements().is_empty():
		_message.text = "No line array boxes in the library: run the program's setup (tools/setup.py)."
		return
	if p.label == "Flying screen" and FlyingScreen.lifters().is_empty():
		_message.text = "No heavy-lift helicopter in the library: run the program's setup (tools/setup.py)."
		return
	if GnHost.start_piece(p.make, p.label, {"offset": p.offset, "role": p.role, "on_wall": p.on_wall}):
		return
	var node: Node3D = p.make.call()
	node.position = GnPlacement.drop_point() + p.offset
	GnScene.add_node(node, GnScene.root(), "Genesis: add %s" % str(p.label).to_lower(), p.role)
	GnScene.select(node)
	refresh()


func refresh() -> void:
	var wall := _wall()
	_export.visible = wall != null
	_report.text = "Select an LED wall, flying screen, line array or crowd to see its numbers."
	if wall:
		_report.text = wall.report_text()
	for n in GnHost.selected_nodes():
		if n.get_script() == LineArray or n.get_script() == FlyingScreen or n.get_script() == AreaLight:
			_report.text = n.report_text()
		elif n.get_script() == Crowd:
			_report.text = "%d people on %.0f m²" % [n.headcount(), n.width * n.depth]


func _wall() -> Node:
	var picked := GnHost.selected_nodes()
	for n in picked:
		if n.get_script() == LedWall:
			return n
	return null


static func _named(script: Script, called: String) -> Node3D:
	var n: Node3D = script.new()
	n.name = called
	return n


static func _circle() -> Node3D:
	var t := Truss.new()
	t.name = "Circle truss"
	t.section = "400 mm triangle"
	t.make_circle(4.0)
	return t


# Two 6 m towers and an 8 m span across their tops: the commonest rig there is.
static func _goalpost() -> Node3D:
	var group := Node3D.new()
	group.name = "Goalpost"
	var span := 8.0
	var height := 6.0
	for x in [-span * 0.5, span * 0.5]:
		var tower := Truss.new()
		tower.name = "Tower"
		tower.length = height
		tower.rotation_degrees = Vector3(0, 0, 90)
		tower.position = Vector3(x, 0, 0)
		group.add_child(tower)
	var top := Truss.new()
	top.name = "Span"
	top.length = span + 0.29
	top.position = Vector3(-span * 0.5 - 0.145, height, 0)
	group.add_child(top)
	return group


# A soft light from a surface, facing down.
static func _area(called: String, shape: String, size: Vector2) -> Node3D:
	var a := AreaLight.new()
	a.name = called
	a.shape = shape
	a.size = size
	a.lumens = {"Rectangle": 4000.0, "Strip": 2400.0, "Disc": 1800.0}[shape]
	a.rotation_degrees = Vector3(-90, 0, 0)
	return a


static func _crowd(mood: String) -> Node3D:
	var c := Crowd.new()
	c.name = "%s crowd" % mood
	c.mood = mood
	match mood:
		"Seated":
			c.width = 10.0
			c.depth = 9.0
		"Frustrated":
			c.width = 2.0
			c.depth = 10.0
			c.density = 1.5
			c.turn_spread = 40.0
		"Milling about":
			c.density = 0.8
			c.turn_spread = 180.0
	return c


static func _light(kind: String, model := "") -> Node3D:
	var f := Fixture.new()
	f.kind = kind
	if model != "":
		f.model = GnAssets.find("lighting", model)
	f.name = kind.get_slice(" ", 0)
	match kind:
		"Wash":
			f.lumens = 8000.0
			f.beam_degrees = 40.0
		"Downlight":
			f.lumens = 700.0
			f.beam_degrees = 60.0
			f.tilt = -90.0
		"Bulb":
			f.lumens = 400.0
	return f


static func _effect(kind: String) -> Node3D:
	var e := Effect.new()
	e.kind = kind
	e.name = kind
	return e


func _save_map() -> void:
	var wall := _wall()
	if wall == null:
		return
	DirAccess.make_dir_recursive_absolute(GnPaths.at("res://renders"))
	var r: Dictionary = wall.report()
	var path := GnPaths.at("res://renders").path_join("%s_pixel_map_%dx%d.png") % [str(wall.name).to_snake_case(), r.resolution.x, r.resolution.y]
	var img: Image = wall.pixel_map()
	# The processor wants the true native resolution.
	if img.get_size() != Vector2i(r.resolution):
		img.resize(r.resolution.x, r.resolution.y, Image.INTERPOLATE_NEAREST)
	img.save_png(path)
	_message.text = "Saved %s" % GnUi.shown(path)
