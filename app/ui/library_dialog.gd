extends AcceptDialog

# The free library in one click: how much of it, where it goes, and Get it.
# It is fetched in the background; this window may be closed meanwhile.

const App := preload("res://app/core/app.gd")
const LibraryService := preload("res://app/runtime/library_service.gd")
const GnOnline := preload("res://addons/genesis/core/gn_online.gd")
const GnBlender := preload("res://addons/genesis/core/gn_blender.gd")
const GnHost := preload("res://addons/genesis/core/gn_host.gd")
const GnPathField := preload("res://addons/genesis/ui/gn_path_field.gd")
const GnIcons := preload("res://addons/genesis/ui/gn_icons.gd")
const P := preload("res://addons/genesis/ui/gn_palette.gd")

## Where the ready-made packs are.
const RELEASES := "https://github.com/asrivastava-curatorial-ws/Genesis/releases"

var _size := "standard"
var _cards := {}
var _go: Button
var _bar: ProgressBar
var _line: Label
var _place: GnPathField
var _room: Label
var _state: Label
var _add_pack: Button
var _save_pack: Button


func _init() -> void:
	title = "Asset library"
	ok_button_text = "Close"
	min_size = Vector2i(760, 0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	add_child(col)
	var about := Label.new()
	about.text = "Photographed materials, skies and models, chosen by hand and free for any use (CC0). They come into your own library, where every project can use them. Powered by Poly Haven and ambientCG."
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.custom_minimum_size.x = 700
	col.add_child(about)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	var group := ButtonGroup.new()
	for s in LibraryService.SIZES:
		row.add_child(_card(s, group))
	# Where it goes, and how much room there is.
	var where := HBoxContainer.new()
	where.add_theme_constant_override("separation", 12)
	col.add_child(where)
	var l := Label.new()
	l.text = "Keep it in"
	where.add_child(l)
	_place = GnPathField.new()
	_place.folder = true
	_place.must_exist = false
	_place.purpose = "library"
	_place.title = "Where should the library be kept?"
	_place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_place.tooltip_text = "A folder that has a library in it already is used as it is. Nothing is moved from the folder used so far."
	_place.path_changed.connect(_change_place)
	where.add_child(_place)
	_room = Label.new()
	_room.theme_type_variation = &"SmallLabel"
	col.add_child(_room)
	# How far it is.
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.visible = false
	col.add_child(_bar)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	col.add_child(foot)
	_go = Button.new()
	_go.theme_type_variation = &"PrimaryButton"
	_go.custom_minimum_size = Vector2(190, 42)
	_go.pressed.connect(_press)
	foot.add_child(_go)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(words)
	_state = Label.new()
	_state.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(_state)
	_line = Label.new()
	_line.theme_type_variation = &"SmallLabel"
	_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(_line)
	# From one computer to another.
	var line := HSeparator.new()
	col.add_child(line)
	var packs := HBoxContainer.new()
	packs.add_theme_constant_override("separation", 10)
	col.add_child(packs)
	var without := Label.new()
	without.text = "Without internet: a library in one file"
	without.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	packs.add_child(without)
	var ready_made := LinkButton.new()
	ready_made.text = "Ready-made packs"
	ready_made.tooltip_text = "On Oriel's release page: five packs with 266 models, 223 materials and 16 skies, all CC0 (1.6 GB). Download them on any computer, then “Add a pack”."
	ready_made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ready_made.pressed.connect(func(): OS.shell_open(RELEASES))
	packs.add_child(ready_made)
	_add_pack = Button.new()
	_add_pack.text = "Add a pack…"
	_add_pack.icon = GnIcons.get_icon("add", 16)
	_add_pack.tooltip_text = "One or more .zip files made with “Save as a pack”, or downloaded from Oriel's release page"
	_add_pack.pressed.connect(_choose_pack.bind(false))
	packs.add_child(_add_pack)
	_save_pack = Button.new()
	_save_pack.text = "Save as a pack…"
	_save_pack.icon = GnIcons.get_icon("save", 16)
	_save_pack.tooltip_text = "Your library as a single .zip, for other computers. What may not be passed on (BlendKit's models) stays out."
	_save_pack.pressed.connect(_choose_pack.bind(true))
	packs.add_child(_save_pack)
	var more := Label.new()
	more.text = "One thing at a time instead, or BlendKit's furniture and trees: Objects > Get more."
	more.theme_type_variation = &"HintLabel"
	col.add_child(more)


func _card(s: String, group: ButtonGroup) -> Button:
	var spec: Array = LibraryService.described(s)
	var b := Button.new()
	b.name = s.capitalize()
	b.theme_type_variation = &"CardButton"
	b.toggle_mode = true
	b.button_group = group
	b.custom_minimum_size = Vector2(172, 128)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 13)
	col.add_theme_constant_override("separation", 3)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(col)
	for line in [[spec[0], &"SectionLabel"], [spec[1], &"BrandLabel"], [spec[2], &"SmallLabel"]]:
		var l := Label.new()
		l.text = line[0]
		l.theme_type_variation = line[1]
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if line[1] == &"SmallLabel":
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 140
		col.add_child(l)
	b.pressed.connect(func():
		_size = s
		_show())
	_cards[s] = b
	return b


func ask() -> void:
	var before := LibraryService.so_far()
	if App.library.is_busy():
		_size = App.library.size
	elif LibraryService.SIZES.has(str(before.get("size", ""))):
		_size = str(before.size)
	_place.path = App.host.user_library_dir()
	App.library.changed.connect(_show)
	_show()
	popup_centered()


func _exit_tree() -> void:
	if App.library and App.library.changed.is_connected(_show):
		App.library.changed.disconnect(_show)


func _change_place(path: String) -> void:
	if path.strip_edges() == "" or App.library.is_busy():
		return
	var usual := ProjectSettings.globalize_path("user://library")
	App.settings.set_value("library_dir", "" if path.simplify_path() == usual.simplify_path() else path.simplify_path())
	App.settings.save()
	App.main.library_changed()
	_show()


## Asks for the pack to bring in, or where to put the one to be made.
func _choose_pack(save: bool) -> void:
	var d: Node = GnHost.make_file_dialog("Save the library as a pack" if save else "Add a pack to the library")
	if "purpose" in d:
		d.purpose = "pack"
	d.file_mode = FileDialog.FILE_MODE_SAVE_FILE if save else FileDialog.FILE_MODE_OPEN_FILES
	d.add_filter("*.zip", "Packs of Oriel's")
	if save:
		d.current_file = "Oriel-library.zip"
	d.file_selected.connect(func(f: String):
		if save:
			App.library.save_pack(f if f.get_extension().to_lower() == "zip" else f + ".zip")
		else:
			App.library.add_pack(f))
	d.files_selected.connect(func(f: PackedStringArray): App.library.add_packs(f))
	d.visibility_changed.connect(func(): if not d.visible: d.queue_free())
	GnHost.dialog_parent().add_child(d)
	d.show_picker()


func _press() -> void:
	if App.library.is_busy():
		App.library.pause()
	else:
		App.library.start(_size)


func _show() -> void:
	var lib := App.library
	var before := LibraryService.so_far()
	var busy: bool = lib.is_busy()
	for s in _cards:
		(_cards[s] as Button).set_pressed_no_signal(s == _size)
		(_cards[s] as Button).disabled = busy and s != lib.size
	_place.editable = not busy
	_add_pack.disabled = busy
	_save_pack.disabled = busy
	var folder: String = App.host.user_library_dir()
	var there := folder
	while there != "" and not DirAccess.dir_exists_absolute(there) and there.get_base_dir() != there:
		there = there.get_base_dir()
	var d := DirAccess.open(there)
	var left := d.get_space_left() / 1048576.0 if d else 0.0
	var need := float(GnOnline.pack_size(_size).disk_mb)
	var tight := left > 0.0 and left < need * 1.1
	_room.text = "This size takes about %s on the disk; %s is free there%s." % [LibraryService.big(need), LibraryService.big(left),
		", which is not enough" if tight else ""] if left > 0.0 else ""
	_room.theme_type_variation = &"WarningLabel" if tight else &"SmallLabel"
	_bar.visible = busy
	if busy:
		_bar.indeterminate = lib.total == 0
		_bar.max_value = maxf(lib.total, 1.0)
		_bar.value = lib.done
	_go.icon = GnIcons.get_icon("stop" if lib.state in ["adding", "saving"] else ("pause" if busy else "download"), 16)
	_go.disabled = lib.state == "stopping" or (tight and not busy)
	if busy:
		_go.text = "Stop" if lib.state in ["adding", "saving"] else "Pause"
		var secs: float = lib.seconds_left()
		_state.text = "%d of %d%s%s" % [lib.done, lib.total, "   ·   %s so far" % LibraryService.big(lib.megabytes) if lib.megabytes > 1.0 else "",
			"   ·   about %s left" % GnBlender.duration_text(int(secs)) if secs > 0.0 else ""] if lib.total > 0 else lib.line
		_line.text = lib.line if lib.total > 0 else ""
		return
	var same := str(before.get("size", "")) == _size
	if same and bool(before.get("finished", false)):
		_go.text = "Look for new things"
		_state.text = "This is in your library: %d things." % int(before.get("done", 0))
	elif same and int(before.get("done", 0)) > 0:
		_go.text = "Carry on"
		_state.text = "%d of %d are here." % [int(before.done), int(before.total)]
	else:
		_go.text = "Get it"
		_state.text = "Go on working meanwhile; it can be paused at any time."
	_line.text = lib.line
