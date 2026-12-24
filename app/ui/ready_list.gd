extends VBoxContainer

# What the program needs, each with a tick when it is there: a graphics card,
# the photoreal engines, a library of things to place. Each opens what deals
# with it.

const App := preload("res://app/core/app.gd")
const Graphics := preload("res://app/runtime/graphics.gd")
const GnBlender := preload("res://addons/genesis/core/gn_blender.gd")
const GnAssets := preload("res://addons/genesis/core/gn_assets.gd")
const GnMaterials := preload("res://addons/genesis/core/gn_materials.gd")
const GnIcons := preload("res://addons/genesis/ui/gn_icons.gd")
const P := preload("res://addons/genesis/ui/gn_palette.gd")

var _items := {}


func _init() -> void:
	name = "Ready"
	add_theme_constant_override("separation", 6)
	for spec in [["gpu", "Graphics card", "tools.graphics"], ["engine", "Photoreal engines", "tools.dependencies"], ["library", "Asset library", "tools.library"]]:
		_items[spec[0]] = _item(spec[1], spec[2])


func _ready() -> void:
	refresh()
	App.settings.changed.connect(_on_setting)
	# Once, a moment after the window is up: can Cycles use the card?
	if Graphics.known().is_empty() and DisplayServer.get_name() != "headless" and GnBlender.at_hand() != "" and not "--smoke" in OS.get_cmdline_user_args():
		await get_tree().create_timer(1.5).timeout
		if is_inside_tree() and Graphics.known().is_empty() and not Graphics.is_busy():
			await Graphics.check(self)
			if is_inside_tree():
				refresh()


func _exit_tree() -> void:
	if App.settings and App.settings.changed.is_connected(_on_setting):
		App.settings.changed.disconnect(_on_setting)


func _on_setting(key: String) -> void:
	if key in ["graphics", "library", "render_device"]:
		refresh()


func _item(title: String, action: String) -> Dictionary:
	var b := Button.new()
	b.name = title.to_pascal_case()
	b.theme_type_variation = &"CardButton"
	b.custom_minimum_size.y = 58
	b.pressed.connect(App.actions.run.bind(action))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 11)
	row.add_theme_constant_override("separation", 11)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var mark := TextureRect.new()
	mark.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(mark)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", -1)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(words)
	var t := Label.new()
	t.text = title
	t.theme_type_variation = &"SectionLabel"
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(t)
	var l := Label.new()
	l.theme_type_variation = &"SmallLabel"
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(l)
	var go := TextureRect.new()
	go.texture = GnIcons.tinted("chevron_right", 16, P.DIM)
	go.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	go.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(go)
	add_child(b)
	return {"button": b, "mark": mark, "words": l}


func _show(key: String, state: String, words: String, tip := "") -> void:
	var it: Dictionary = _items[key]
	it.mark.texture = {"good": GnIcons.tinted("success", 20, P.GOOD), "warn": GnIcons.tinted("warning", 20, P.WARN),
		"more": GnIcons.tinted("download", 20, P.BRAND_TEXT)}[state]
	it.words.text = words
	it.button.tooltip_text = tip


func refresh() -> void:
	var c := Graphics.card()
	var on := Graphics.cycles_on_card()
	if c.kind == "software":
		_show("gpu", "warn", "None found: the processor works", "The 3D view is drawn by the processor. Click to see what can be done.")
	else:
		_show("gpu", "good" if on != 0 else "warn", c.short + ("" if on != 0 else ", not for Cycles"), "%s. Click for a check, and how fast it is." % c.name)
	var at := GnBlender.at_hand()
	_show("engine", "good" if at != "" else "warn", "Cycles and Eevee, built in" if at != "" else "Not found", "Blender's own render engines, inside the program")
	var models: int = GnAssets.scan().assets.size()
	var materials: int = GnMaterials.presets().size()
	var got: Dictionary = App.settings.get_value("library", {})
	_show("library", "good" if str(got.get("size", "")) != "" else "more", "%d models, %d materials" % [models, materials],
		"What came with the program and what has been fetched. Click for the free library: thousands more, in one go.")
