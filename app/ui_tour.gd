extends RefCounted

# Pictures of every screen, page and dialog: for checking how the program
# looks after a change, and for the documentation.
#
#   Oriel --resolution 1600x940 -- --ui-tour <project folder> <out folder> [--only <parts>]
#
# Parts, with commas between them: start, workspace, pages, folds, dialogs,
# tools, render, live, palettes. It needs a display (a real one or Xvfb); it
# changes nothing in the project.

const App := preload("res://app/core/app.gd")
const GnFileDialog := preload("res://addons/genesis/core/gn_file_dialog.gd")
const GnAssets := preload("res://addons/genesis/core/gn_assets.gd")
const GnCameras := preload("res://addons/genesis/core/gn_cameras.gd")
const GnEnvironment := preload("res://addons/genesis/core/gn_environment.gd")
const GnMoods := preload("res://addons/genesis/core/gn_moods.gd")
const GnPanel := preload("res://addons/genesis/ui/gn_panel.gd")
const GnUi := preload("res://addons/genesis/ui/gn_ui.gd")
const CommandSearch := preload("res://app/ui/command_search.gd")
const PARTS := ["start", "workspace", "pages", "folds", "dialogs", "tools", "render", "live", "palettes"]
## A folded section, the page it is on, and the picture's name.
const FOLDS := [["Scene", "Make a heavy scene lighter", "fold_heavy_scene"], ["Scene", "The real neighbourhood", "fold_neighbourhood"],
	["Scene", "Layers", "fold_layers"], ["Environment", "Weather and season", "fold_weather"], ["Environment", "The real sun of a place", "fold_real_sun"],
	["Landscape", "Rows and fills", "fold_rows"], ["Materials", "Layers of material", "fold_material_layers"], ["Materials", "Tiles and grout", "fold_tiles"],
	["Cameras", "Put it in a photo of the site", "fold_photo_match"], ["Look", "Drawn and painted", "fold_drawn"], ["Render", "All the way round (360°)", "fold_360"],
	["Render", "Light mixer", "fold_light_mixer"], ["Movie", "Transitions and music", "fold_transitions"], ["Movie", "People and traffic on the move", "fold_traffic"],
	["Web", "Hotspots", "fold_hotspots"], ["Web", "Alternatives", "fold_alternatives"], ["Assets", "Place many along a line", "fold_along_a_line"]]


## `parts`: what to photograph; everything when it is empty.
static func run(main: Node, project: String, out: String, parts := []) -> int:
	DirAccess.make_dir_recursive_absolute(out)
	var want := func(p: String) -> bool: return parts.is_empty() or p in parts
	await _settle(main, 40)
	if want.call("start"):
		await shot(main, out, "01_start")
	await main.open_project_at(project)
	await _settle(main, 150)
	var ws: Node = main.screen
	if not ws.has_method("toggle_panel"):
		push_error("The project did not open: %s" % project)
		return 1
	# The view through the project's first saved camera, with the first model
	# in the scene selected, so the properties show.
	var cams: Array = GnCameras.cameras()
	if not cams.is_empty():
		ws.viewport_panel.look_through(cams[0])
	var guide_was: bool = ws.guide.visible
	if guide_was:
		ws.guide.put_away()
	var root: Node = App.scenes.root
	var picked: Node = null
	for c in root.get_children():
		if c is Node3D and c.scene_file_path != "":
			picked = c
			break
	if want.call("workspace"):
		await _settle(main, 40)
		await shot(main, out, "02_workspace")
		if picked:
			App.host.selection().set_nodes([picked])
			await _settle(main, 40)
			await shot(main, out, "03_selected")
			App.host.selection().clear()
	if want.call("pages"):
		await _pages(main, ws, out)
	if want.call("folds"):
		await _folds(main, ws, out, picked)
	if want.call("dialogs"):
		await _dialogs(main, ws, out)
	if want.call("tools"):
		await _tools(main, ws, out, picked)
	if want.call("render"):
		await _render(main, ws, out)
	if want.call("live"):
		await _live(main, ws, out)
	if want.call("palettes"):
		var was := str(App.settings.get_value("palette", "night"))
		for p in ["day", "contrast", "night"]:
			App.settings.set_value("palette", p)
			await _settle(main, 40)
			ws = main.screen
			ws.go("Build", "Light")
			if not cams.is_empty():
				ws.viewport_panel.look_through(GnCameras.cameras()[0])
			await _settle(main, 60)
			await shot(main, out, "palette_%s" % p)
		App.settings.set_value("palette", was)
		await _settle(main, 20)
	return 0


# Every mode and every step along the left, each with its tray.
static func _pages(main: Node, ws: Node, out: String) -> void:
	for step in GnPanel.STEPS:
		for tab in GnPanel.STEPS[step][1]:
			ws.show_page(tab[1])
			await _settle(main, 45)
			await shot(main, out, "page_%s" % str(tab[1]).to_lower())


# What is folded away, opened.
static func _folds(main: Node, ws: Node, out: String, picked: Node) -> void:
	for f in FOLDS:
		# Some are only there while something is selected: a surface to paint, a view to match.
		App.host.selection().clear()
		if f[0] == "Materials" and picked:
			App.host.selection().set_nodes([picked])
		elif f[0] == "Cameras" and not GnCameras.cameras().is_empty():
			App.host.selection().set_nodes([GnCameras.cameras()[0]])
		ws.show_page(f[0])
		await _settle(main, 15)
		var page: Control = ws.genesis_panel.page_named(f[0])
		if f[0] == "Scene" and page and page.has_method("_count_scene"):
			page.call("_count_scene")
		for fold in page.find_children("*", "FoldableContainer", true, false):
			if fold.title == f[1]:
				var was: bool = fold.folded
				GnUi.unfold_to(fold)
				await _settle(main, 4)
				var scroll := page.get_parent() as ScrollContainer
				if scroll:
					scroll.scroll_vertical = int(maxf(fold.global_position.y - page.global_position.y - 6.0, 0.0))
				await _settle(main, 12)
				await shot(main, out, f[2])
				fold.folded = was
				if scroll:
					scroll.scroll_vertical = 0
	App.host.selection().clear()
	ws.show_page("Scene")


static func _dialogs(main: Node, ws: Node, out: String) -> void:
	for d in [["new_project", "dialog_new_project"], ["library", "dialog_library"], ["graphics", "dialog_graphics"], ["preferences", "dialog_preferences"],
			["about", "dialog_about"], ["dependencies", "dialog_dependencies"], ["import_model", "dialog_import"]]:
		main.call(d[0])
		await _settle(main, 25)
		await shot(main, out, d[1])
		_close_dialogs(main)
		await _settle(main, 5)
	# A menu open.
	var file_menu: PopupMenu = ws.menu_bar.get_menu_popup(0)
	file_menu.popup(Rect2i(Vector2i(8, 42), Vector2i(10, 10)))
	await _settle(main, 15)
	await shot(main, out, "menu_file")
	file_menu.hide()
	# The keyboard and mouse card (Help, F1) and the search (Ctrl+K).
	App.actions.run("help.shortcuts")
	await _settle(main, 20)
	await shot(main, out, "dialog_shortcuts")
	_close_dialogs(main)
	await _settle(main, 5)
	ws.open_search()
	var line: LineEdit = ws.search.find_children("*", "LineEdit", true, false)[0]
	line.text = "fog"
	line.text_changed.emit("fog")
	await _settle(main, 10)
	await shot(main, out, "search")
	ws.search.close()
	# The file picker Oriel shows where the system has none of its own.
	var picker := GnFileDialog.new()
	picker.title = "Bring in a model"
	picker.purpose = "model"
	picker.add_filter("*.glb, *.gltf, *.fbx, *.obj, *.blend, *.ifc, *.usd, *.usdz, *.dae, *.3ds, *.stl, *.ply, *.abc", "Models")
	picker.use_native_dialog = false
	main.add_child(picker)
	var system := GnFileDialog.system_dialogs
	GnFileDialog.system_dialogs = false
	picker.show_picker()
	await _settle(main, 20)
	await shot(main, out, "dialog_file_picker")
	picker.hide()
	picker.queue_free()
	GnFileDialog.system_dialogs = system
	ws.guide.toggle()
	await _settle(main, 15)
	await shot(main, out, "guide")
	ws.guide.put_away()


# Placing a model, the timeline, the console, a heavy thing shown as a box, moods, light that bounces.
static func _tools(main: Node, ws: Node, out: String, picked: Node) -> void:
	ws.show_page("Assets")
	await _settle(main, 60)
	var chair := ""
	for a in GnAssets.scan().assets:
		if a.category == "furniture":
			chair = a.path
			break
	if chair != "" and App.modules.placer.start(chair, "furniture", "Chair"):
		var vp: Control = ws.viewport_panel
		App.modules.placer.hover(vp.camera, vp.size * Vector2(0.55, 0.6))
		vp._mouse = vp.size * Vector2(0.55, 0.6)
		vp._redraw()
		await _settle(main, 20)
		await shot(main, out, "placing")
		App.modules.placer.stop()
	ws.go("Film", "Film")
	App.actions.run("view.timeline")
	await _settle(main, 40)
	await shot(main, out, "timeline")
	App.actions.run("view.timeline")
	ws.toggle_console()
	await _settle(main, 20)
	await shot(main, out, "console")
	ws.toggle_console()
	ws.toggle_only_view()
	await _settle(main, 20)
	await shot(main, out, "only_the_view")
	ws.toggle_only_view()
	ws.go("Build", "Import")
	var GnBig = load("res://addons/genesis/core/gn_big.gd")
	if picked and is_instance_valid(picked):
		App.host.selection().set_nodes([picked])
		GnBig.set_stand_in([picked], true)
		await _settle(main, 25)
		await shot(main, out, "shown_as_box")
		App.host.undo_redo().undo()
		App.host.selection().clear()
	ws.show_page("Environment")
	for m in GnMoods.MOODS:
		GnMoods.apply(m)
		await _settle(main, 20)
		await shot(main, out, "mood_%s" % str(m).to_lower().replace(" ", "_"))
		App.host.undo_redo().undo()
	var before := bool(GnEnvironment.value("bounce"))
	for on in [false, true]:
		GnEnvironment.apply("bounce", on, false)
		await _settle(main, 30)
		await shot(main, out, "view_light_bounces" if on else "view_light_as_before")
	GnEnvironment.apply("bounce", before, false)
	await _settle(main, 10)


# The Render button's menu, a picture being made, and the picture.
static func _render(main: Node, ws: Node, out: String) -> void:
	App.actions.run("render.quick")
	await _settle(main, 12)
	await shot(main, out, "render_menu")
	_close_dialogs(main)
	for w in main.find_children("*", "Popup", true, false):
		w.hide()
	var page: Control = ws.genesis_panel.page_named("Render")
	var RenderMenu = load("res://app/ui/render_menu.gd")
	page.quick(RenderMenu.view_of_the_moment(), "godot", -1, "1280 × 720 (HD)")
	await _settle(main, 4)
	await shot(main, out, "rendering")
	var until := Time.get_ticks_msec() + 180000
	while not ws.picture.visible and Time.get_ticks_msec() < until:
		await _settle(main, 5)
	await _settle(main, 8)
	await shot(main, out, "picture")
	ws.picture.close()


# Cycles in the 3D view: its picture of the view, once it has had time to refine.
static func _live(main: Node, ws: Node, out: String) -> void:
	var GnLiveRender = load("res://addons/genesis/core/gn_live_render.gd")
	var GnBlender = load("res://addons/genesis/core/gn_blender.gd")
	if str(GnBlender.engine().get("kind", "")) == "":
		return
	App.actions.run("view.live")
	var deadline := Time.get_ticks_msec() + 300000
	while Time.get_ticks_msec() < deadline:
		await main.get_tree().create_timer(1.0).timeout
		var shown: Dictionary = GnLiveRender.get("_shown")
		if GnLiveRender.state == "failed" or (ws.viewport_panel.get_node("LiveView") as Control).visible and int(shown.get("step", -1)) >= 2:
			break
	await _settle(main, 5)
	await shot(main, out, "photoreal_in_the_view")
	if ws.viewport_panel.is_live():
		App.actions.run("view.live")
	await _settle(main, 20)


static func shot(main: Node, out: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := main.get_viewport().get_texture().get_image()
	img.save_png(out.path_join(name + ".png"))
	print("UI_TOUR %s" % name)


# Lets that many frames go by; fewer where each takes long (drawn by the processor).
static func _settle(main: Node, frames: int) -> void:
	var began := Time.get_ticks_msec()
	for i in frames:
		await main.get_tree().process_frame
		if i >= 5 and Time.get_ticks_msec() - began > frames * 50:
			return


static func _close_dialogs(main: Node) -> void:
	for n in main.find_children("*", "Window", true, false):
		if n is AcceptDialog and n.visible:
			n.hide()
