extends VBoxContainer

# The window once a project is open. Along the top, the menus, what you are
# doing (Build, Photo, Film, Share) and the big Render button. On the left the
# steps of what you are doing, and the page of the step that is open. In the
# middle the 3D view, as large as it can be, with its tools floating over it,
# and under it the tray: pictures to choose from. On the right the scene's
# objects and the properties of what is selected. Along the bottom, the status.
# Every panel can be resized and hidden, and the layout is remembered.

## The guide has come or gone.
signal guide_moved

const App := preload("res://app/core/app.gd")
const GnHost := preload("res://addons/genesis/core/gn_host.gd")
const GnPanel := preload("res://addons/genesis/ui/gn_panel.gd")
const GnCameras := preload("res://addons/genesis/core/gn_cameras.gd")
const GnUi := preload("res://addons/genesis/ui/gn_ui.gd")
const GnLiveRender := preload("res://addons/genesis/core/gn_live_render.gd")
const P := preload("res://addons/genesis/ui/gn_palette.gd")
const ViewportPanel := preload("res://app/ui/viewport_panel.gd")
const ConsolePanel := preload("res://app/ui/console_panel.gd")
const TimelinePanel := preload("res://app/ui/timeline_panel.gd")
const SceneTreePanel := preload("res://app/ui/scene_tree_panel.gd")
const InspectorPanel := preload("res://app/ui/inspector_panel.gd")
const TopBar := preload("res://app/ui/top_bar.gd")
const Rail := preload("res://app/ui/rail.gd")
const Tray := preload("res://app/ui/tray.gd")
const ViewBar := preload("res://app/ui/view_bar.gd")
const StatusBar := preload("res://app/ui/status_bar.gd")
const CommandSearch := preload("res://app/ui/command_search.gd")
const ShortcutsCard := preload("res://app/ui/shortcuts_card.gd")
const RenderMenu := preload("res://app/ui/render_menu.gd")
const RenderCard := preload("res://app/ui/render_card.gd")
const PictureViewer := preload("res://app/ui/picture_viewer.gd")
const Guide := preload("res://app/ui/guide.gd")
const EmptyCard := preload("res://app/ui/empty_card.gd")
const ActionRegistry := preload("res://app/core/action_registry.gd")
const EditOps := preload("res://app/runtime/edit_ops.gd")
const TransformGizmo := preload("res://app/runtime/transform_gizmo.gd")
const Graphics := preload("res://app/runtime/graphics.gd")

## Menu titles and the commands in them; "-" is a divider.
const MENUS := [
	["File", ["project.new", "project.open", "-", "project.save", "-", "file.import_model", "project.import_plugin", "project.relink", "-", "project.close", "app.quit"]],
	["Edit", ["edit.undo", "edit.redo", "-", "edit.duplicate", "edit.delete", "edit.rename", "-",
		"edit.select_all", "edit.select_none", "-", "edit.group", "edit.ungroup", "-",
		"edit.hide", "edit.show_all", "edit.lock", "-", "app.preferences"]],
	["Add", ["add.empty", "add.box", "add.plane", "add.sphere", "add.cylinder", "-", "add.point_light", "add.spot_light", "-", "add.camera"]],
	["Tools", ["view.search", "-", "tool.select", "tool.move", "tool.rotate", "tool.scale", "-", "tool.local", "tool.snap", "-", "render.quick", "-", "tools.library", "tools.graphics", "tools.dependencies"]],
	["View", ["view.frame_selection", "view.frame", "-", "view.top", "view.front", "view.right", "view.ortho", "-",
		"view.look_through", "-", "view.live", "view.live_eevee", "view.walk", "view.walk_vr", "-",
		"view.grid", "view.only", "view.fullscreen", "-", "view.panel", "view.outliner", "view.tray", "view.timeline", "view.console"]],
	["Help", ["help.guide", "help.docs", "help.shortcuts", "-", "help.logs", "help.about"]],
]
## Room between the panels, and round them.
const GAP := 6
## How far each divider starts from where the panels' smallest sizes would put it.
const DEFAULT_PAGES_OFFSET := 24
const DEFAULT_PANEL_OFFSET := -14
const DEFAULT_TRAY_OFFSET := -44
const TRAY_HEIGHT := 176
## Less room than this for the 3D view, and the tray makes way for the timeline or the console.
const VIEW_LEAST := 250

var menu_bar: MenuBar
var viewport_panel: Control
var genesis_panel: Control
var console: Control
var timeline: TimelinePanel
var scene_tree: Control
var inspector: Control
var top_bar: TopBar
var rail: Rail
var tray: Tray
var view_bar: ViewBar
var status_bar: StatusBar
var search: CommandSearch
var render_card: RenderCard
var picture: PictureViewer
var guide: Guide
var empty_card: EmptyCard
## Build, Photo, Film or Share, and the step of it that is open.
var mode := ""
var step := ""

var _outer: HSplitContainer        # the page | everything right of it
var _hsplit: HSplitContainer       # the view | the scene and properties
var _vsplit: VSplitContainer       # the view | what is under it
var _right_split: VSplitContainer  # the scene list | the properties
var _under: VSplitContainer
var _pages: Control
var _right: Control
var _view_area: Control
var _last_step := {}               # mode -> the step it was left on
var _last_page := {}               # step -> the page it was left on
var _only_view: Array = []         # what was showing before "only the 3D view"
var _float: Control                # what lies over the whole window: the search


func _init() -> void:
	name = "Workspace"
	add_theme_constant_override("separation", 0)


func _ready() -> void:
	_register_actions()
	top_bar = TopBar.new(MENUS)
	menu_bar = top_bar.menu_bar
	top_bar.mode_picked.connect(go)
	top_bar.render_pressed.connect(_open_render_menu)
	add_child(top_bar)
	_build_body()
	status_bar = StatusBar.new()
	status_bar.build(toggle_console)
	add_child(status_bar)
	_float = Control.new()
	_float.name = "Float"
	_float.top_level = true
	_float.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_float)
	search = CommandSearch.new()
	search.panel = genesis_panel
	search.show_page = show_page
	_float.add_child(search)
	_apply_layout()
	App.scenes.opened.connect(_on_opened)
	App.scenes.closed.connect(_refresh)
	App.scenes.dirty_changed.connect(_on_dirty)
	GnHost.undo_redo().changed.connect(_refresh_menus)
	GnHost.selection().selection_changed.connect(_refresh)
	App.modules.placer.changed.connect(_refresh_hint)
	App.modules.brush.changed.connect(_refresh_hint)
	App.logger.line_added.connect(_on_log_line)
	App.settings.changed.connect(_on_setting)
	App.library.changed.connect(_show_library)
	resized.connect(_fit)
	_set_tool(TransformGizmo.Mode.MOVE)
	viewport_panel.show_grid = bool(App.settings.get_value("layout/grid", false))
	_apply_view_quality()
	go("Build")
	_refresh()
	_refresh_messages()
	_show_graphics()
	_show_library()
	_fit.call_deferred()


func _on_setting(key: String) -> void:
	if key == "view_quality":
		_apply_view_quality()
	elif key in ["graphics", "render_device"]:
		_show_graphics()
	elif key == "show_everything":
		GnUi.show_everything = bool(App.settings.get_value("show_everything", false))
		GnUi.apply_folds(genesis_panel)


## How hard the 3D view works while you edit. Renders are not affected.
func _apply_view_quality() -> void:
	var vp: SubViewport = viewport_panel.viewport
	match Graphics.view_quality():
		"fast":
			vp.scaling_3d_scale = 0.6
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		"best":
			vp.scaling_3d_scale = 1.0
			vp.msaa_3d = Viewport.MSAA_4X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		_:
			vp.scaling_3d_scale = 0.85
			vp.msaa_3d = Viewport.MSAA_2X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED


# The status bar's word on what draws and renders.
func _show_graphics() -> void:
	var c := Graphics.card()
	var on := Graphics.cycles_on_card()
	status_bar.show_gpu(c.short, c.kind != "software" and on != 0,
		"3D view: %s. Photoreal pictures: %s. Click for the graphics check." % [c.way if c.way != "" else "off", Graphics.cycles_device() if on >= 0 else "not checked yet"])


# How far the library is, while it is being fetched.
func _show_library() -> void:
	status_bar.show_job(App.library.words(), App.actions.run.bind("tools.library"))


## New things in the library: the lists of models, materials and skies look again.
func library_changed() -> void:
	for section in ["Assets", "Materials", "Environment", "Landscape"]:
		var page: Control = genesis_panel.page_named(section)
		if page.has_method("library_changed"):
			page.library_changed()


func _exit_tree() -> void:
	for id in _own_actions():
		App.actions.remove(id)
	var held: Array = []
	if App.scenes:
		held.append_array([[App.scenes.opened, _on_opened], [App.scenes.closed, _refresh], [App.scenes.dirty_changed, _on_dirty]])
	if App.settings:
		held.append([App.settings.changed, _on_setting])
	if App.logger:
		held.append([App.logger.line_added, _on_log_line])
	if App.host:
		held.append_array([[GnHost.undo_redo().changed, _refresh_menus], [GnHost.selection().selection_changed, _refresh]])
	if App.library:
		held.append([App.library.changed, _show_library])
	if App.modules:
		held.append_array([[App.modules.placer.changed, _refresh_hint], [App.modules.brush.changed, _refresh_hint]])
	for pair in held:
		if pair[0].is_connected(pair[1]):
			pair[0].disconnect(pair[1])


func _on_opened(_root: Node) -> void:
	_refresh()


func _on_dirty(_dirty: bool) -> void:
	_refresh()


# ------------------------------------------------------------- commands
var _own: Array = []


func _own_actions() -> Array:
	return _own


func _add(id: String, label: String, run: Callable, keys: Array = [], enabled := Callable(), title := Callable()) -> void:
	App.actions.add(id, label, run, keys, enabled, title)
	_own.append(id)


func _register_actions() -> void:
	var K := ActionRegistry
	var has_sel := _has_selection
	var one := _has_one
	_add("edit.duplicate", "Duplicate", _duplicate, [K.key(KEY_D, true)], has_sel)
	_add("edit.delete", "Delete", _delete, [K.key(KEY_DELETE)], has_sel)
	_add("edit.rename", "Rename…", _rename, [K.key(KEY_F2)], one)
	_add("edit.select_all", "Select All", _select_all, [K.key(KEY_A, true)], _has_scene)
	_add("edit.select_none", "Select None", _select_none, [K.key(KEY_ESCAPE)], has_sel)
	_add("edit.group", "Group", _group, [K.key(KEY_G, true)], has_sel)
	_add("edit.ungroup", "Ungroup", _ungroup, [K.key(KEY_G, true, true)], one)
	_add("edit.hide", "Hide", _hide, [K.key(KEY_H)], has_sel)
	_add("edit.show_all", "Show Everything", _show_all, [K.key(KEY_H, false, false, true)], _has_scene)
	_add("edit.lock", "Lock", _lock, [K.key(KEY_L, true)], has_sel)
	for kind in ["Empty", "Box", "Plane", "Sphere", "Cylinder", "Point light", "Spot light"]:
		var id: String = "add." + kind.to_snake_case().replace(" ", "_")
		_add(id, kind if kind != "Empty" else "Empty Group", EditOps.create.bind(kind), [], _has_scene)
	_add("add.camera", "Save This View", _save_view, [K.key(KEY_C, true, false, true)], _has_scene)
	_add("tool.select", "Select", _set_tool.bind(TransformGizmo.Mode.SELECT), [K.key(KEY_Q)])
	_add("tool.move", "Move", _set_tool.bind(TransformGizmo.Mode.MOVE), [K.key(KEY_W)])
	_add("tool.rotate", "Turn", _set_tool.bind(TransformGizmo.Mode.ROTATE), [K.key(KEY_E)])
	_add("tool.scale", "Resize", _set_tool.bind(TransformGizmo.Mode.SCALE), [K.key(KEY_R)])
	_add("tool.local", "Handles Follow the Object", _toggle_local, [K.key(KEY_T)])
	_add("tool.snap", "Snap to Even Steps", _toggle_snap, [K.key(KEY_Y)])
	_add("view.frame_selection", "Frame Selection", _frame_selection, [K.key(KEY_F)])
	_add("view.frame", "Frame Everything", _frame_all, [K.key(KEY_HOME)])
	_add("view.top", "From Above", _view.bind("top"), [K.key(KEY_KP_7)])
	_add("view.front", "From the Front", _view.bind("front"), [K.key(KEY_KP_1)])
	_add("view.right", "From the Right", _view.bind("right"), [K.key(KEY_KP_3)])
	_add("view.ortho", "Perspective / Orthographic", _toggle_ortho, [K.key(KEY_KP_5)])
	_add("view.look_through", "Look Through the Selected View", _look_through, [K.key(KEY_KP_0)], _camera_selected)
	_add("view.live", "Photoreal in the View (Cycles)", toggle_live.bind("cycles"), [K.key(KEY_F10)], _has_scene)
	_add("view.live_eevee", "Photoreal in the View (Eevee)", toggle_live.bind("eevee"), [K.key(KEY_F10, false, true)], _has_scene)
	_add("view.walk", "Walk Through on This Screen", walk_through.bind(false), [K.key(KEY_F9)], _has_scene)
	_add("view.walk_vr", "Walk Through on a Headset (VR)", walk_through.bind(true), [K.key(KEY_F9, false, true)], _has_scene)
	_add("view.grid", "Grid", _toggle_grid, [K.key(KEY_NUMBERSIGN, true)])
	_add("view.only", "Only the 3D View", toggle_only_view, [K.key(KEY_TAB)])
	_add("view.search", "Find Anything…", open_search, [K.key(KEY_K, true)])
	_add("view.panel", "Pages", toggle_panel, [K.key(KEY_B, true)])
	_add("view.outliner", "Scene and Properties", toggle_scene, [K.key(KEY_E, true)])
	_add("view.tray", "Tray", toggle_tray, [K.key(KEY_T, true, true)])
	_add("view.timeline", "Timeline", toggle_timeline, [K.key(KEY_T, true)])
	_add("view.console", "Console", toggle_console, [K.key(KEY_J, true)])
	_add("render.quick", "Render This View…", _open_render_menu, [K.key(KEY_F12)], _has_scene)
	_add("help.guide", "First Steps", func(): guide.toggle(), [], _has_scene)
	_add("help.shortcuts", "Keyboard and Mouse", _show_shortcuts, [K.key(KEY_F1)])


func _has_scene() -> bool:
	return App.scenes.has_scene()


func _has_selection() -> bool:
	return not EditOps.top_selection().is_empty()


func _has_one() -> bool:
	return EditOps.top_selection().size() == 1


func _camera_selected() -> bool:
	var s := GnHost.selected_nodes()
	return s.size() == 1 and s[0] is Camera3D


func _duplicate() -> void:
	EditOps.duplicate_nodes(EditOps.top_selection())


func _delete() -> void:
	EditOps.delete(EditOps.top_selection())


func _rename() -> void:
	var n: Node = EditOps.top_selection()[0]
	var item: TreeItem = scene_tree.item_of(n)
	if item:
		if not _right.visible:
			toggle_scene()
		item.select(0)
		item.set_editable(0, true)
		scene_tree.tree.edit_selected(true)


func _select_all() -> void:
	var root := GnHost.edited_scene_root()
	GnHost.selection().set_nodes(root.get_children().filter(func(c): return c is Node3D))


func _select_none() -> void:
	GnHost.selection().clear()


func _group() -> void:
	EditOps.group(EditOps.top_selection())


func _ungroup() -> void:
	EditOps.ungroup(EditOps.top_selection()[0])


func _hide() -> void:
	EditOps.set_visible(EditOps.top_selection(), false)


func _show_all() -> void:
	var root := GnHost.edited_scene_root()
	EditOps.set_visible(root.find_children("*", "Node3D", true, false).filter(func(n): return n.owner == root and not n.visible), true)


func _lock() -> void:
	EditOps.set_locked(EditOps.top_selection(), true)


func _save_view() -> void:
	var cam := GnCameras.save_view()
	if cam:
		GnHost.select(cam)
		App.notify.success("Saved the view as %s." % cam.name)


func _set_tool(mode: int) -> void:
	viewport_panel.gizmo.mode = mode
	viewport_panel._redraw()
	_refresh()


func _toggle_local() -> void:
	viewport_panel.gizmo.local = not viewport_panel.gizmo.local
	viewport_panel._redraw()
	_refresh()


func _toggle_snap() -> void:
	viewport_panel.gizmo.snap = not viewport_panel.gizmo.snap
	_refresh()


func _frame_selection() -> void:
	viewport_panel.frame_selection()


func _frame_all() -> void:
	viewport_panel.frame_all()


func _view(which: String) -> void:
	viewport_panel.set_view(which)


func _toggle_ortho() -> void:
	viewport_panel.orthographic = not viewport_panel.orthographic
	_refresh()


func _look_through() -> void:
	viewport_panel.look_through(GnHost.selected_nodes()[0])


var _walk_pid := -1
var _walk_watch: Timer


## What starts a copy of the program that shows the project in `folder`
## from inside: [the program, its arguments].
static func walk_command(folder: String, vr: bool, from_camera := "") -> Array:
	var args := PackedStringArray()
	if OS.has_feature("editor"):
		# Run from the source: the same Godot, told where the program is.
		args.append_array(["--path", ProjectSettings.globalize_path("res://")])
	if vr:
		args.append_array(["--xr-mode", "on"])
	args.append_array(["--", "--walk", folder])
	if vr:
		args.append("--vr")
	if from_camera != "":
		args.append_array(["--from", from_camera])
	return [OS.get_executable_path(), args]


## The project from inside, in a window of its own (a second copy of the
## program, which only looks): on a headset, or on this screen. It starts
## at the selected camera, else the first saved one.
func walk_through(vr: bool) -> void:
	if not App.scenes.has_scene():
		return
	if _walk_pid > 0 and OS.is_process_running(_walk_pid):
		App.notify.info("The walkthrough is already open, in a window of its own.")
		return
	# The other copy reads the project from the disk: as it is now.
	if App.scenes.dirty:
		var err: String = App.scenes.save()
		if err != "":
			App.notify.error("The project could not be saved for the walkthrough.", err)
			return
	var from := ""
	for n in GnHost.selected_nodes():
		if n is Camera3D:
			from = str(n.name)
			break
	var Walkthrough = load("res://app/runtime/walkthrough.gd")
	var status := ProjectSettings.globalize_path(Walkthrough.STATUS_FILE)
	if FileAccess.file_exists(status):
		DirAccess.remove_absolute(status)
	var cmd := walk_command(App.projects.folder, vr, from)
	_walk_pid = OS.create_process(cmd[0], cmd[1])
	if _walk_pid <= 0:
		App.notify.error("The walkthrough could not be started.", "%s did not run." % cmd[0])
		return
	App.notify.info("The walkthrough is opening in a window of its own%s." % (", and on the headset" if vr else ""),
		"It shows the project as it was saved just now. Esc in that window leaves it.")
	if _walk_watch == null:
		_walk_watch = Timer.new()
		_walk_watch.wait_time = 1.5
		_walk_watch.timeout.connect(_watch_walk.bind(status, vr))
		add_child(_walk_watch)
	_walk_watch.set_meta("ticks", 0)
	_walk_watch.start()


# Once the other copy says how it started: no headset is worth a word here.
func _watch_walk(status: String, vr: bool) -> void:
	var ticks := int(_walk_watch.get_meta("ticks", 0)) + 1
	_walk_watch.set_meta("ticks", ticks)
	var said = JSON.parse_string(FileAccess.get_file_as_string(status)) if FileAccess.file_exists(status) else null
	if said is Dictionary:
		_walk_watch.stop()
		if str(said.get("state")) == "failed":
			App.notify.error("The walkthrough could not open the project.", str(said.get("message", "")))
		elif vr and not bool(said.get("vr", false)):
			App.notify.warning("No headset answered, so the walkthrough is on this screen.", str(said.get("message", "")))
	elif ticks > 60 or not OS.is_process_running(_walk_pid):
		_walk_watch.stop()
		if not OS.is_process_running(_walk_pid):
			App.notify.warning("The walkthrough closed before it opened the project.", "Help > Show the Log Folder has what it said.")


func _toggle_grid() -> void:
	viewport_panel.show_grid = not viewport_panel.show_grid
	App.settings.set_value("layout/grid", viewport_panel.show_grid)
	_refresh_menus()


func _show_shortcuts() -> void:
	var d := ShortcutsCard.new(MENUS)
	add_child(d)
	d.popup_centered()


## Every shortcut is handled here, once. Menus show the keys but do not act on
## them (they would act a second time). A key typed into a text field never
## reaches this, so typing "w" in a name does not switch tools.
func _shortcut_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	# A path being drawn takes Enter, Esc and Backspace before any shortcut,
	# and a model being placed takes R (turn) and Esc (stop).
	if App.modules and App.modules.paths.key(event):
		get_viewport().set_input_as_handled()
		return
	if App.modules and App.modules.placer.active and event.keycode in [KEY_R, KEY_ESCAPE]:
		App.modules.placer.handle(viewport_panel.camera, event)
		viewport_panel._redraw()
		get_viewport().set_input_as_handled()
		return
	# A brush that is painting is put down with Esc, as a model is.
	if App.modules and App.modules.brush.active and event.keycode == KEY_ESCAPE:
		var page: Control = genesis_panel.page_named("Landscape")
		page.stop_painting()
		get_viewport().set_input_as_handled()
		return
	for id in App.actions.ids():
		var a: Variant = App.actions.get_action(id)
		if a.shortcut and a.shortcut.matches_event(event):
			if App.actions.run(id):
				get_viewport().set_input_as_handled()
				_refresh_menus()
			return


# ------------------------------------------------------------- building
func _build_body() -> void:
	var back := PanelContainer.new()
	back.name = "Body"
	back.theme_type_variation = &"Backdrop"
	back.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(back)
	var room := MarginContainer.new()
	for side in ["right", "top", "bottom"]:
		room.add_theme_constant_override("margin_" + side, GAP)
	back.add_child(room)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	room.add_child(row)
	# The steps.
	rail = Rail.new()
	rail.step_picked.connect(_on_step)
	row.add_child(rail)
	rail.add_foot("Guide", "help", "First steps, one at a time; each shows you where", func(): App.actions.run("help.guide"))
	_outer = HSplitContainer.new()
	_outer.name = "OuterSplit"
	_outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_outer)
	# The page of the step that is open.
	_pages = PanelContainer.new()
	_pages.name = "Pages"
	_pages.theme_type_variation = &"SideBar"
	_outer.add_child(_pages)
	genesis_panel = GnPanel.new()
	genesis_panel.brush = App.modules.brush
	genesis_panel.measure = App.modules.measure
	genesis_panel.hide_strip()
	genesis_panel.section_changed.connect(_on_section)
	_hsplit = HSplitContainer.new()
	_hsplit.name = "MainSplit"
	_hsplit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_outer.add_child(_hsplit)
	# The 3D view, and what is under it.
	_vsplit = VSplitContainer.new()
	_vsplit.name = "ViewSplit"
	_vsplit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hsplit.add_child(_vsplit)
	_build_view()
	_under = VSplitContainer.new()
	_under.name = "Under"
	_vsplit.add_child(_under)
	tray = Tray.new()
	tray.panel = genesis_panel
	tray.custom_minimum_size.y = TRAY_HEIGHT
	tray.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_under.add_child(tray)
	timeline = TimelinePanel.new()
	timeline.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_under.add_child(timeline)
	console = ConsolePanel.new()
	console.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_under.add_child(console)
	# What is in the scene, and what is selected.
	_right_split = VSplitContainer.new()
	_right_split.name = "RightColumn"
	_right_split.custom_minimum_size = Vector2(296, 0)
	_hsplit.add_child(_right_split)
	_right = _right_split
	for part in [SceneTreePanel, InspectorPanel]:
		var card := PanelContainer.new()
		card.theme_type_variation = &"SideBar"
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_right_split.add_child(card)
		var inside: Control = part.new()
		card.add_child(inside)
		if part == SceneTreePanel:
			scene_tree = inside
			card.size_flags_stretch_ratio = 0.75
		else:
			inspector = inside
	# The pages last: they look at the scene as they come in, and it is in the 3D view by now.
	_pages.add_child(genesis_panel)
	for s in [_outer, _hsplit, _vsplit, _right_split]:
		s.drag_ended.connect(_remember_layout)


# The 3D view with what floats over it. Whatever floats is laid out over the
# view, never in its place, so nothing jumps when it comes and goes.
func _build_view() -> void:
	_view_area = Control.new()
	_view_area.name = "ViewArea"
	_view_area.custom_minimum_size = Vector2(320, 240)
	_view_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_view_area.clip_contents = true
	_vsplit.add_child(_view_area)
	viewport_panel = ViewportPanel.new()
	viewport_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport_panel.view_changed.connect(_refresh_status)
	viewport_panel.surface_clicked.connect(_on_surface)
	_view_area.add_child(viewport_panel)
	view_bar = ViewBar.new(MENUS[2][1])
	view_bar.view = viewport_panel
	_view_area.add_child(view_bar)
	render_card = RenderCard.new()
	render_card.page = genesis_panel.page_named("Render")
	_view_area.add_child(render_card)
	empty_card = EmptyCard.new()
	empty_card.ws = self
	_view_area.add_child(empty_card)
	guide = Guide.new()
	guide.ws = self
	_view_area.add_child(guide)
	guide.visibility_changed.connect(guide_moved.emit)
	guide.resized.connect(guide_moved.emit)
	guide_moved.emit.call_deferred()
	picture = PictureViewer.new()
	picture.page = render_card.page
	render_card.page.rendered.connect(picture.open)
	_view_area.add_child(picture)
	# Round corners like the panels', drawn over the picture's own square ones.
	var corners := Control.new()
	corners.name = "Corners"
	corners.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corners.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	corners.draw.connect(_draw_corners.bind(corners))
	_view_area.add_child(corners)


func _draw_corners(c: Control) -> void:
	var r := 12.0
	for i in 4:
		var at := Vector2(c.size.x if i in [1, 2] else 0.0, c.size.y if i in [2, 3] else 0.0)
		var inward := Vector2(-1.0 if i in [1, 2] else 1.0, -1.0 if i in [2, 3] else 1.0)
		var points := PackedVector2Array([at])
		for k in 9:
			var a := PI * 0.5 * k / 8.0
			points.append(at + inward * (Vector2(r, r) - Vector2(sin(a), cos(a)) * r))
		c.draw_colored_polygon(points, P.BG)
	var edge := StyleBoxFlat.new()
	edge.draw_center = false
	edge.border_color = P.LINE
	edge.set_border_width_all(1)
	edge.set_corner_radius_all(int(r))
	c.draw_style_box(edge, Rect2(Vector2.ZERO, c.size))


# ------------------------------------------------------------- where you are
## Goes to a mode, on the step it was left on (or its first), or on `to_step`.
func go(to_mode: String, to_step := "") -> void:
	var steps: Array = []
	for m in GnPanel.MODES:
		if m[0] == to_mode:
			steps = m[3]
	if steps.is_empty():
		return
	mode = to_mode
	rail.show_mode(mode)
	top_bar.show_mode(mode)
	var s: String = to_step if to_step in steps else str(_last_step.get(mode, steps[0]))
	_open_step(s)


func _open_step(s: String) -> void:
	var pages: Array = GnPanel.STEPS[s][1].map(func(p): return p[1])
	var page: String = _last_page.get(s, pages[0])
	if genesis_panel.current_section() == page:
		_on_section(page)
	else:
		genesis_panel.show_section(page)


func _on_step(s: String, again: bool) -> void:
	if again:
		toggle_panel()
		return
	if not _pages.visible:
		toggle_panel()
	_open_step(s)


## Opens a page wherever it is: its mode and its step come with it.
func show_page(section: String) -> void:
	if not _pages.visible:
		toggle_panel()
	genesis_panel.show_section(section)


# A page has been opened, from here or from anywhere: the bars follow it.
func _on_section(section: String) -> void:
	var s := GnPanel.step_of(section)
	var in_modes := GnPanel.modes_of(section)
	if not mode in in_modes and not in_modes.is_empty():
		mode = in_modes[0]
		rail.show_mode(mode)
	step = s
	_last_step[mode] = s
	_last_page[s] = section
	top_bar.show_mode(mode)
	rail.show_step(s)
	if tray:
		_tray_has = tray.show_for(section)
		_fit()
	# A brush left on would go on painting while something else is being done.
	if section != "Landscape" and App.modules.brush.active:
		genesis_panel.page_named("Landscape").stop_painting()
	_refresh_hint()


# A surface was clicked in the 3D view: the Materials page is about it from now on.
func _on_surface(shape: MeshInstance3D, surface: int) -> void:
	var page: Control = genesis_panel.page_named("Materials")
	if page and is_instance_valid(shape):
		page.pick_surface(shape, surface)


func open_search() -> void:
	_float.position = Vector2.ZERO
	_float.size = get_viewport_rect().size
	search.open()


func _open_render_menu(_button: Control = null) -> void:
	if not App.scenes.has_scene():
		return
	var m := RenderMenu.new()
	m.page = genesis_panel.page_named("Render")
	m.more.connect(func(): go("Photo", "Render"))
	add_child(m)
	m.open_under(top_bar.render_button)


# ------------------------------------------------------------- layout
var _tray_has := false


func _apply_layout() -> void:
	var L := func(key: String, or_else: Variant) -> Variant: return App.settings.get_value("layout/" + key, or_else)
	_pages.visible = bool(L.call("pages_visible", true))
	_right.visible = bool(L.call("scene_visible", true))
	console.visible = bool(L.call("console_visible", false))
	timeline.visible = bool(L.call("timeline_visible", false))
	_outer.split_offsets = PackedInt32Array([int(L.call("pages_offset", DEFAULT_PAGES_OFFSET))])
	_hsplit.split_offsets = PackedInt32Array([int(L.call("panel_offset", DEFAULT_PANEL_OFFSET))])
	_vsplit.split_offsets = PackedInt32Array([int(L.call("tray_offset", DEFAULT_TRAY_OFFSET))])
	_right_split.split_offsets = PackedInt32Array([int(L.call("scene_offset", 0))])
	_fit()


func _remember_layout() -> void:
	App.settings.set_value("layout/pages_offset", _outer.split_offsets[0])
	App.settings.set_value("layout/panel_offset", _hsplit.split_offsets[0])
	App.settings.set_value("layout/tray_offset", _vsplit.split_offsets[0])
	App.settings.set_value("layout/scene_offset", _right_split.split_offsets[0])
	App.settings.save()


func reset_layout() -> void:
	for k in ["pages_visible", "scene_visible", "tray_visible"]:
		App.settings.set_value("layout/" + k, true)
	App.settings.set_value("layout/console_visible", false)
	App.settings.set_value("layout/timeline_visible", false)
	App.settings.set_value("layout/pages_offset", DEFAULT_PAGES_OFFSET)
	App.settings.set_value("layout/panel_offset", DEFAULT_PANEL_OFFSET)
	App.settings.set_value("layout/tray_offset", DEFAULT_TRAY_OFFSET)
	App.settings.set_value("layout/scene_offset", 0)
	App.settings.save()
	_only_view.clear()
	_apply_layout()
	_refresh_menus()


# The tray shows when the page has something for it, the user wants it, and
# there is room: in a short window the timeline and the console come first.
func _fit() -> void:
	if tray == null or _view_area == null:
		return
	var wanted := _tray_has and bool(App.settings.get_value("layout/tray_visible", true)) and _only_view.is_empty()
	var others := 0.0
	for part in [timeline, console]:
		if part.visible:
			others += part.get_combined_minimum_size().y + GAP
	var room := size.y - top_bar.get_combined_minimum_size().y - status_bar.get_combined_minimum_size().y - GAP * 3.0 if status_bar else 0.0
	tray.visible = wanted and (room <= 0.0 or room - others - TRAY_HEIGHT >= VIEW_LEAST or others == 0.0)
	_under.visible = tray.visible or timeline.visible or console.visible


func _toggle(node: Control, key: String) -> void:
	node.visible = not node.visible
	App.settings.set_value("layout/" + key, node.visible)
	App.settings.save()
	_fit()
	_refresh_menus()


func toggle_scene() -> void:
	_toggle(_right, "scene_visible")


func toggle_panel() -> void:
	_toggle(_pages, "pages_visible")


func toggle_console() -> void:
	_toggle(console, "console_visible")


func toggle_timeline() -> void:
	_toggle(timeline, "timeline_visible")


func toggle_tray() -> void:
	App.settings.set_value("layout/tray_visible", not bool(App.settings.get_value("layout/tray_visible", true)))
	App.settings.save()
	_fit()
	_refresh_menus()


## Everything but the 3D view out of the way, and back again.
func toggle_only_view() -> void:
	if _only_view.is_empty():
		for part in [rail, _pages, _right, timeline, console]:
			if part.visible:
				_only_view.append(part)
				part.visible = false
		App.notify.info("Only the 3D view. Tab brings the panels back.")
	else:
		for part in _only_view:
			part.visible = true
		_only_view.clear()
	_fit()
	_refresh_menus()


## Cycles' (or Eevee's) own picture of the 3D view, laid over it and kept
## up: quick at first, finer the longer the view is left alone.
func toggle_live(engine: String) -> void:
	if viewport_panel.is_live() and GnLiveRender.engine == engine:
		viewport_panel.set_live(false)
		_refresh_menus()
		return
	var err: String = await viewport_panel.set_live(true, engine)
	if err != "":
		App.notify.warning("The photoreal view could not start.", err)
	_refresh_menus()


# ------------------------------------------------------------- status
func _refresh() -> void:
	_refresh_menus()
	_refresh_status()
	_refresh_hint()


func _refresh_status() -> void:
	if status_bar == null:
		return
	var scenes: RefCounted = App.scenes
	if not scenes.has_scene():
		status_bar.show_scene("", false, "")
		return
	var picked := EditOps.top_selection()
	var what := "Nothing selected" if picked.is_empty() else (str(picked[0].name) if picked.size() == 1 else "%d selected" % picked.size())
	var called: String = str(scenes.root.name)
	if App.projects.is_open() and str(App.projects.project_name) != "":
		called = "%s · %s" % [App.projects.project_name, called] if called.to_lower().replace(" ", "") != str(App.projects.project_name).to_lower().replace(" ", "") else str(App.projects.project_name)
	status_bar.show_scene(called, scenes.dirty, what)


# What the mouse does over the 3D view, in one line.
func _refresh_hint() -> void:
	if status_bar == null:
		return
	var text := ""
	if not App.scenes.has_scene():
		text = ""
	elif App.modules.placer.active:
		text = "Click to put it down · R turns it · Shift + click puts down another · Esc stops"
	elif App.modules.brush.active:
		text = "Drag on the ground to paint · Shift takes away · Esc stops"
	elif EditOps.top_selection().is_empty():
		text = "Right-drag to look around, with W A S D to walk · Wheel: nearer · Click to select"
	else:
		text = "Drag the handles · Q W E R change the tool · F brings it into view · Del removes it"
	status_bar.say_hint(text)


func _on_log_line(_entry: Dictionary) -> void:
	_refresh_messages()


func _refresh_messages() -> void:
	var warnings := 0
	var errors := 0
	for e in App.logger.lines:
		if int(e.level) == 1:
			warnings += 1
		elif int(e.level) == 2:
			errors += 1
	status_bar.show_messages(errors, warnings)


# Item text, ticks and what can be used follow the commands.
func _refresh_menus() -> void:
	if top_bar == null or viewport_panel == null:
		return
	top_bar.switches = {
		"view.panel": _pages.visible, "view.outliner": _right.visible, "view.console": console.visible, "view.timeline": timeline.visible,
		"view.tray": bool(App.settings.get_value("layout/tray_visible", true)), "view.only": not _only_view.is_empty(),
		"view.grid": viewport_panel.show_grid, "tool.local": viewport_panel.gizmo.local, "tool.snap": viewport_panel.gizmo.snap,
		"view.live": viewport_panel.is_live() and GnLiveRender.engine != "eevee", "view.live_eevee": viewport_panel.is_live() and GnLiveRender.engine == "eevee",
	}
	top_bar.refresh()
	view_bar.refresh()
