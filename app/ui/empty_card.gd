extends PanelContainer

# In the middle of the 3D view while there is nothing on the site yet: the
# three ways to begin.

const App := preload("res://app/core/app.gd")
const GnHost := preload("res://addons/genesis/core/gn_host.gd")
const GnScene := preload("res://addons/genesis/core/gn_scene.gd")
const GnIcons := preload("res://addons/genesis/ui/gn_icons.gd")
const P := preload("res://addons/genesis/ui/gn_palette.gd")
const Templates := preload("res://app/templates.gd")

var ws: Control

var _put_away := false


func _init() -> void:
	name = "Empty"
	theme_type_variation = &"Popover"
	visible = false
	var room := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		room.add_theme_constant_override("margin_" + side, 12)
	add_child(room)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	room.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var title := Label.new()
	title.text = "An empty site"
	title.theme_type_variation = &"PageTitle"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := Button.new()
	close.icon = GnIcons.get_icon("close", 16)
	close.theme_type_variation = &"ToolButton"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func():
		_put_away = true
		visible = false)
	head.add_child(close)
	for c in [["Bring in a building…", "download", "A model from Revit, SketchUp, Blender, Rhino, CAD… or drop its file here", &"PrimaryButton", func(): App.actions.run("file.import_model")],
			["Put up a room", "kind_furniture", "Four walls, a window and a floor, to furnish", &"", func(): Templates.fill("Room")],
			["Place something from the library", "page_assets", "Furniture, people, trees, cars", &"", func(): ws.show_page("Assets")]]:
		var b := Button.new()
		b.text = c[0]
		b.icon = GnIcons.get_icon(c[1], 16)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.tooltip_text = c[2]
		b.custom_minimum_size = Vector2(310, 40)
		if c[3] != &"":
			b.theme_type_variation = c[3]
		b.pressed.connect(c[4])
		col.add_child(b)


func _ready() -> void:
	App.scenes.opened.connect(_on_scene)
	App.scenes.closed.connect(look)
	GnHost.undo_redo().changed.connect(look)
	for tool in _tools():
		tool.changed.connect(look)
	get_parent().resized.connect(look)
	ws.guide_moved.connect(look)
	look()


func _exit_tree() -> void:
	if App.scenes:
		App.scenes.opened.disconnect(_on_scene)
		App.scenes.closed.disconnect(look)
	if App.host:
		GnHost.undo_redo().changed.disconnect(look)
	if App.modules:
		for tool in _tools():
			tool.changed.disconnect(look)


static func _tools() -> Array:
	return [App.modules.placer, App.modules.brush, App.modules.measure, App.modules.paths]


func _on_scene(_root: Node) -> void:
	_put_away = false
	look()


## Shows the card when there is nothing in the scene but sun, sky, ground and views.
func look() -> void:
	visible = not _put_away and App.scenes.has_scene() and not App.modules.tool_in_hand() and is_empty(App.scenes.root)
	if visible:
		_place()


# In the middle of what the guide leaves free; above it, where there is no room beside it.
func _place() -> void:
	var room: Vector2 = (get_parent() as Control).size
	var own := get_combined_minimum_size()
	var guide: Control = ws.guide
	var taken := guide.size.x + 12.0 if guide and guide.visible else 0.0
	size = own
	if room.x - taken >= own.x + 24.0:
		position = Vector2((room.x - taken - own.x) * 0.5, (room.y - own.y) * 0.5).round()
	else:
		position = Vector2((room.x - own.x) * 0.5, ws.view_bar.foot() + 12.0).round()
		if guide and guide.visible and position.y + own.y > guide.position.y:
			visible = false


static func is_empty(root: Node) -> bool:
	for c in root.get_children():
		if not c is Node3D or c is Camera3D or c is Light3D:
			continue
		if str(c.get_meta(GnScene.ROLE, "")) in ["ground", "sun", "environment", "cameras", "weather"]:
			continue
		return false
	return true
