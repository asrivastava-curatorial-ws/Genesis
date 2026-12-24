extends AcceptDialog

# Tools > What Oriel Uses: the free programs that come with it, whether each
# works, and the two more it can use. Blender's place can be set by hand.

const P := preload("res://addons/genesis/ui/gn_palette.gd")
const App := preload("res://app/core/app.gd")
const Dependencies := preload("res://app/runtime/dependencies.gd")
const GnIcons := preload("res://addons/genesis/ui/gn_icons.gd")
const GnUi := preload("res://addons/genesis/ui/gn_ui.gd")
const GnPathField := preload("res://addons/genesis/ui/gn_path_field.gd")

const SelfCheck := preload("res://app/runtime/self_check.gd")

var _rows: VBoxContainer
var _try: Button
var _said: Label
var _tried: Array = []
## What each check in self_check.gd says about which row here.
const TRIED := {"Eevee and Cycles": ["Cycles", "Eevee"], "FFmpeg": ["FFmpeg"], "Real-ESRGAN": ["Real-ESRGAN"], "PDF pages": ["PDF pages"], "DWG drawings": ["DWG drawings"]}
var _blender: GnPathField


func _init() -> void:
	title = "What Oriel uses"
	ok_button_text = "Close"
	min_size = Vector2i(820, 460)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	add_child(col)
	var intro := Label.new()
	intro.text = "All of these come with Oriel; there is nothing else to install. One that is missing takes only its own feature with it."
	intro.theme_type_variation = &"NoteLabel"
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Wrapping labels are measured at their minimum width (see below).
	intro.custom_minimum_size.x = 760
	col.add_child(intro)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 280
	col.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 6)
	scroll.add_child(_rows)
	var where := HBoxContainer.new()
	col.add_child(where)
	var l := Label.new()
	l.text = "Blender is at"
	where.add_child(l)
	_blender = GnPathField.new()
	_blender.purpose = "blender"
	_blender.title = "Where is Blender?"
	_blender.edit.placeholder_text = "Found by itself when installed"
	_blender.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_blender.path_changed.connect(func(p):
		App.settings.set_value("blender_path", p)
		App.settings.save()
		refresh())
	where.add_child(_blender)
	var row := HBoxContainer.new()
	col.add_child(row)
	_try = GnUi.button(row, "Try them all", _try_all, "play")
	_try.tooltip_text = "Renders, encodes, enlarges and reads a small thing with each: a minute or so"
	GnUi.button(row, "Copy as text", func():
		DisplayServer.clipboard_set(SelfCheck.report(_tried) if not _tried.is_empty() else Dependencies.report())
		App.notify.info("The list is on the clipboard."), "copy")
	_said = GnUi.note(row, "")
	_said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_said.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func ask() -> void:
	_blender.path = str(App.settings.get_value("blender_path", ""))
	refresh()
	popup_centered()


# Each does something small, for real, and says so in its row.
func _try_all() -> void:
	_try.disabled = true
	_tried = []
	refresh()
	_tried = await SelfCheck.run(self, func(r):
		if r.has("now"):
			_said.text = "Trying %s…" % r.name
		_said.visible = true)
	_said.text = ""
	_said.visible = false
	_try.disabled = false
	refresh()


func refresh() -> void:
	for c in _rows.get_children():
		c.queue_free()
	for r in Dependencies.check():
		var card := PanelContainer.new()
		card.theme_type_variation = &"Card"
		_rows.add_child(card)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		card.add_child(line)
		var mark := TextureRect.new()
		mark.texture = GnIcons.get_icon("success" if r.found else ("info" if r.choice else "warning"), 18)
		mark.modulate = P.GOOD if r.found else (P.DIM if r.choice else P.WARN)
		mark.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		mark.custom_minimum_size = Vector2(18, 20)
		line.add_child(mark)
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", 2)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(words)
		var head := HBoxContainer.new()
		words.add_child(head)
		var name := Label.new()
		name.text = r.name
		name.theme_type_variation = &"ValueLabel"
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(name)
		var state := Label.new()
		state.text = ("%s  %s" % ["Inside" if r.inside else "Found", Dependencies.short_version(r.version)]).strip_edges() if r.found else ("If you like" if r.choice else "Not found")
		state.theme_type_variation = &"SuccessLabel" if r.found else (&"MutedLabel" if r.choice else &"WarningLabel")
		state.tooltip_text = r.path
		head.add_child(state)
		var what := Label.new()
		what.text = r.purpose
		what.theme_type_variation = &"NoteLabel"
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		# Measured at this width, not a word to a line.
		what.custom_minimum_size.x = 520
		words.add_child(what)
		if r.found and r.path != "":
			var at := Label.new()
			at.text = GnUi.friendly_path(r.path)
			at.theme_type_variation = &"SmallLabel"
			at.clip_text = true
			words.add_child(at)
		for t in _tried:
			if t.name in TRIED.get(r.name, []):
				var did := Label.new()
				did.text = "%s: %s" % [t.name, t.words] if r.name == "Eevee and Cycles" else "Tried: %s" % t.words
				did.theme_type_variation = &"SuccessLabel" if t.ok else &"WarningLabel"
				did.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				did.custom_minimum_size.x = 520
				words.add_child(did)
		if not r.found:
			var how := Label.new()
			how.text = r.how
			how.theme_type_variation = &"SmallLabel"
			how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			how.custom_minimum_size.x = 520
			words.add_child(how)
