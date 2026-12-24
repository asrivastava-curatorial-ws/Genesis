extends Control

# Notifications as small cards in the bottom right corner. Information fades
# by itself; an error stays until it is dismissed, so it cannot be missed.

const App := preload("res://app/core/app.gd")
const NotifyService := preload("res://app/core/notify_service.gd")
const GnIcons := preload("res://addons/genesis/ui/gn_icons.gd")
const GnUi := preload("res://addons/genesis/ui/gn_ui.gd")

const SHOW_SECONDS := 5.0
const MAX_SHOWN := 5
const P := preload("res://addons/genesis/ui/gn_palette.gd")

var _column: VBoxContainer


func _init() -> void:
	name = "ToastHost"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column = VBoxContainer.new()
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.alignment = BoxContainer.ALIGNMENT_END
	_column.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE)
	_column.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_column.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_column.offset_right = -16
	_column.offset_bottom = -42
	add_child(_column)


func _ready() -> void:
	App.notify.posted.connect(show_note)


func _exit_tree() -> void:
	if App.notify and App.notify.posted.is_connected(show_note):
		App.notify.posted.disconnect(show_note)


func show_note(note: Dictionary) -> void:
	var card := PanelContainer.new()
	var look := _look_of(note.kind)
	var style := StyleBoxFlat.new()
	style.bg_color = P.RAISED
	style.border_color = look[1]
	style.border_width_left = 3
	style.set_corner_radius_all(9)
	style.content_margin_left = 14
	style.content_margin_right = 6
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	style.shadow_color = Color(P.SHADOW, 0.5)
	style.shadow_size = 12
	style.shadow_offset = Vector2(0, 4)
	card.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var mark := TextureRect.new()
	mark.texture = GnIcons.tinted(look[0], 18, look[1])
	mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mark.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	mark.custom_minimum_size = Vector2(18, 20)
	row.add_child(mark)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 4)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	var label := Label.new()
	label.text = _readable(note.text)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(320, 0)
	words.add_child(label)
	if note.details != "":
		var more := Label.new()
		more.text = _readable(note.details)
		more.theme_type_variation = &"SmallLabel"
		more.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		more.custom_minimum_size = Vector2(320, 0)
		words.add_child(more)
	var close := Button.new()
	close.icon = GnIcons.get_icon("close", 14)
	close.theme_type_variation = &"ToolButton"
	close.tooltip_text = "Dismiss"
	close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close.pressed.connect(_dismiss.bind(card))
	row.add_child(close)
	_column.add_child(card)
	while _column.get_child_count() > MAX_SHOWN:
		var old := _column.get_child(0)
		_column.remove_child(old)
		old.queue_free()
	if note.kind != NotifyService.Kind.ERROR:
		get_tree().create_timer(SHOW_SECONDS).timeout.connect(_dismiss.bind(card))


# Each kind's icon and colour.
static func _look_of(kind: int) -> Array:
	match kind:
		NotifyService.Kind.SUCCESS:
			return ["success", P.GOOD]
		NotifyService.Kind.WARNING:
			return ["warning", P.WARN]
		NotifyService.Kind.ERROR:
			return ["error", P.BAD]
	return ["info", P.ACCENT]


# Paths in a message read relative to the project, or to the home folder.
static func _readable(s: String) -> String:
	var project: String = App.projects.folder if App.projects and App.projects.is_open() else ""
	if project != "":
		s = s.replace(project.simplify_path() + "/", "")
	var home := OS.get_environment("USERPROFILE" if OS.get_name() == "Windows" else "HOME").replace("\\", "/")
	if home != "":
		s = s.replace(home + "/", "~/")
	return s


func _dismiss(card: Control) -> void:
	if not is_instance_valid(card) or card.is_queued_for_deletion():
		return
	var tween := card.create_tween()
	tween.tween_property(card, "modulate:a", 0.0, 0.25)
	tween.tween_callback(card.queue_free)


func shown_count() -> int:
	return _column.get_children().filter(func(c): return not c.is_queued_for_deletion()).size()
