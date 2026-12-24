extends ConfirmationDialog

# Asks what to begin with, for a name and a place, and makes the project.
# Everything is filled in, so Enter is enough. Mistakes are explained in the
# dialog, which stays open until the project exists.

const App := preload("res://app/core/app.gd")
const ProjectService := preload("res://app/core/project_service.gd")
const GnPathField := preload("res://addons/genesis/ui/gn_path_field.gd")
const GnUi := preload("res://addons/genesis/ui/gn_ui.gd")
const Templates := preload("res://app/templates.gd")
const Cards := preload("res://app/ui/cards.gd")

var _name: LineEdit
var _where: GnPathField
var _preview: Label
var _error: Label
var _cards := {}
var _template := ""
var _named_by_hand := false


func _init() -> void:
	title = "New project"
	ok_button_text = "Create project"
	dialog_hide_on_ok = false
	min_size = Vector2i(720, 0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	col.add_child(_label("Begin with"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	var group := ButtonGroup.new()
	for t in Templates.ALL:
		var c := Cards.picture(t.name, "", Cards.load_picture(t.picture), 168.0, _pick.bind(t.name), t.more, t.icon)
		c.toggle_mode = true
		c.button_group = group
		row.add_child(c)
		_cards[t.name] = c
	_gap(col)
	col.add_child(_label("Name"))
	_name = LineEdit.new()
	_name.placeholder_text = "Museum hall"
	_name.text_changed.connect(func(_t):
		_named_by_hand = true
		_validate())
	_name.text_submitted.connect(func(_t): _create())
	col.add_child(_name)
	_gap(col)
	col.add_child(_label("Location"))
	_where = GnPathField.new()
	_where.folder = true
	_where.must_exist = false
	_where.purpose = "projects"
	_where.title = "Where should the project be made?"
	_where.path_changed.connect(func(_p): _validate())
	col.add_child(_where)
	_preview = Label.new()
	_preview.theme_type_variation = &"SmallLabel"
	_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# A wrapping label is measured at its minimum width: without one, a
	# word to a line, and the dialog would grow to the height of the screen.
	_preview.custom_minimum_size.x = 660
	col.add_child(_preview)
	_error = Label.new()
	_error.theme_type_variation = &"ErrorLabel"
	_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error.custom_minimum_size.x = 660
	col.add_child(_error)
	confirmed.connect(_create)


static func _label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = &"SectionLabel"
	return l


static func _gap(col: Control) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	col.add_child(gap)


## Shows the dialog with a template picked, a name that is free and the usual folder.
func ask(template := "") -> void:
	var dir: String = App.settings.get_value("projects_dir", "")
	if dir == "":
		dir = ProjectService.default_projects_dir()
	_where.path = dir
	_error.text = ""
	_named_by_hand = false
	_pick(template if _cards.has(template) else str(Templates.ALL[0].name))
	popup_centered()
	_name.grab_focus()
	_name.select_all()


func _pick(template: String) -> void:
	_template = template
	for t in _cards:
		(_cards[t] as Button).set_pressed_no_signal(t == template)
	if not _named_by_hand:
		_name.text = free_name(_where.path.strip_edges(), "My project" if template == str(Templates.ALL[0].name) else template)
	_validate()


## `wanted`, or `wanted 2`, `wanted 3`... whichever has no folder yet in `parent`.
static func free_name(parent: String, wanted: String) -> String:
	var name := wanted
	var n := 2
	while DirAccess.dir_exists_absolute(parent.path_join(name)):
		name = "%s %d" % [wanted, n]
		n += 1
	return name


func _validate() -> void:
	var problem := ProjectService.check_name(_name.text)
	get_ok_button().disabled = problem != "" or _where.path.strip_edges() == ""
	_error.text = "" if _name.text == "" else problem
	var folder := _where.path.strip_edges()
	_preview.text = "It will be made in %s" % GnUi.friendly_path(folder.path_join(_name.text.strip_edges())) \
		if problem == "" and folder != "" else "A folder named after the project is made there."


func _create() -> void:
	var err := ProjectService.check_name(_name.text)
	var folder := _where.path.strip_edges()
	if err == "":
		err = App.main.make_project(folder, _name.text, _template)
	if err != "":
		_error.text = err
		return
	App.settings.set_value("projects_dir", folder)
	App.settings.save()
	hide()
