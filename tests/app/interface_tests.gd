extends RefCounted

# The interface as a person meets it, in the whole program: colours that can
# be read, every menu entry there, every step with its page and its tray, the
# first steps ticking themselves, templates, moods, exhibits, the search, and
# settings that last. No display is needed.
#
#   Oriel --headless -- --script <this file>

const App := preload("res://app/core/app.gd")
const Workspace := preload("res://app/ui/workspace.gd")
const ProjectManager := preload("res://app/ui/project_manager.gd")
const PictureViewer := preload("res://app/ui/picture_viewer.gd")
const Templates := preload("res://app/templates.gd")
const SettingsService := preload("res://app/core/settings_service.gd")
const GnPress := preload("res://addons/genesis/core/gn_press.gd")
const P := preload("res://addons/genesis/ui/gn_palette.gd")
const GnPanel := preload("res://addons/genesis/ui/gn_panel.gd")
const GnUi := preload("res://addons/genesis/ui/gn_ui.gd")
const GnHost := preload("res://addons/genesis/core/gn_host.gd")
const GnScene := preload("res://addons/genesis/core/gn_scene.gd")
const GnMoods := preload("res://addons/genesis/core/gn_moods.gd")
const GnEnvironment := preload("res://addons/genesis/core/gn_environment.gd")
const GnCameras := preload("res://addons/genesis/core/gn_cameras.gd")
const Exhibit := preload("res://addons/genesis/set/gn_exhibit.gd")

static var _checks := 0
static var _fails := 0


static func check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("INTERFACE_TEST %s %s" % ["ok  " if ok else "FAIL", what])


static func _frames(main: Node, n: int) -> void:
	for i in n:
		await main.get_tree().process_frame


static func run(main: Node, _args: PackedStringArray) -> int:
	_checks = 0
	_fails = 0
	_colours()
	await _start_page(main)
	var parent := ProjectSettings.globalize_path("user://interface_tests_%d" % Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(parent)
	await _templates(main, parent)
	App.settings.set_value("guide/done", [])
	App.settings.set_value("guide/hidden", false)
	var err: String = main.make_project(parent, "Interface", "Empty site")
	await _frames(main, 4)
	check(err == "" and main.screen is Workspace, "a project to try the interface in %s" % err)
	var ws: Control = main.screen
	if ws is Workspace:
		_menus(ws)
		await _guide(main, ws)
		await _steps(main, ws)
		await _moods(main, ws)
		await _exhibits(main, ws)
		await _search(main, ws)
		await _layout(main, ws)
	_pictures(parent)
	_settings(parent)
	App.scenes.save()
	main.close_project()
	await _frames(main, 3)
	GnHost.undo_redo()
	load("res://addons/genesis/core/gn_paths.gd").remove_tree(parent)
	print("INTERFACE_TEST RESULT %d checks, %d failed" % [_checks, _fails])
	return _fails


# Words that can be read: against what they stand on, by the measure of the
# web's accessibility rules (WCAG 2: 4.5 is enough for words, 7 is good).
static func _colours() -> void:
	var was: String = P.name
	for key in P.PALETTES:
		P.use(key)
		var least := {"words": 99.0, "quieter words": 99.0, "hints": 99.0}
		for ground in [P.BG, P.PANEL, P.RAISED, P.FIELD]:
			least["words"] = minf(least["words"], P.contrast(P.FG, ground))
			least["quieter words"] = minf(least["quieter words"], P.contrast(P.SOFT, ground))
			least["hints"] = minf(least["hints"], P.contrast(P.DIM, ground))
		check(least["words"] >= 11.0 and least["quieter words"] >= 7.0 and least["hints"] >= 4.5,
			"%s: words %.1f to 1, quieter words %.1f, hints %.1f" % [P.PALETTES[key].label, least["words"], least["quieter words"], least["hints"]])
		check(P.contrast(P.ON_BRAND, P.BRAND) >= 7.0, "%s: the amber button's words %.1f to 1" % [P.PALETTES[key].label, P.contrast(P.ON_BRAND, P.BRAND)])
	P.use(was)


static func _start_page(main: Node) -> void:
	check(main.screen is ProjectManager, "it opens on the start page")
	for key in ["day", "contrast", "night"]:
		App.settings.set_value("palette", key)
		await _frames(main, 2)
		check(P.name == key and main.screen is ProjectManager, "its colours change at once (%s)" % P.PALETTES[key].label)


static func _templates(main: Node, parent: String) -> void:
	for t in Templates.ALL:
		var err: String = main.make_project(parent, "From " + str(t.name), t.name)
		await _frames(main, 3)
		var root: Node = App.scenes.root
		var meshes := root.find_children("*", "MeshInstance3D", true, false).size() if root else 0
		var cams := GnCameras.cameras().size() if root else 0
		check(err == "" and root != null and GnEnvironment.is_set_up() and (meshes > 5 or t.name == "Empty site") and cams >= (0 if t.name == "Empty site" else 1),
			"a project that begins with %s (%d parts, %d views) %s" % [t.name, meshes, cams, err])
		check(FileAccess.file_exists(t.picture) or ResourceLoader.exists(t.picture), "and it has a picture to choose it by")
		App.scenes.save()
		main.close_project()
		await _frames(main, 2)
	await main.open_project_at(parent.path_join("From Room"))
	await _frames(main, 3)
	var view: Camera3D = main.screen.viewport_panel.camera
	check(view.global_position.distance_to(GnCameras.cameras()[0].global_position) < 0.01, "a project with saved views opens on the first of them, not outside the room (%s)" % view.global_position)
	main.close_project()
	await _frames(main, 2)


static func _menus(ws: Control) -> void:
	var missing: Array = []
	for m in Workspace.MENUS:
		for id in m[1]:
			if id != "-" and not App.actions.has(id):
				missing.append(id)
	check(missing.is_empty(), "every entry of the menus does something %s" % [missing])
	var keys := {}
	var twice: Array = []
	for id in App.actions.ids():
		var short: Shortcut = App.actions.get_action(id).shortcut
		for k in (short.events if short else []):
			var name: String = k.as_text()
			if keys.has(name):
				twice.append("%s: %s and %s" % [name, keys[name], id])
			keys[name] = id
	check(twice.is_empty(), "no key does two things %s" % [twice])


static func _steps(main: Node, ws: Control) -> void:
	var all := {}
	for m in GnPanel.MODES:
		ws.go(m[0])
		await _frames(main, 2)
		check(ws.mode == m[0] and ws.step in m[3], "%s opens at a step of its own (%s)" % [m[0], ws.step])
		for s in m[3]:
			all[s] = true
	check(all.size() == GnPanel.STEPS.size(), "every step is in a mode")
	var wide: Array = []
	var odd: Array = []
	var panel: Control = ws.genesis_panel
	var width := -1.0
	for s in GnPanel.STEPS:
		for tab in GnPanel.STEPS[s][1]:
			ws.show_page(tab[1])
			await _frames(main, 3)
			var page: Control = panel.page_named(tab[1])
			if panel.current_section() != tab[1] or page == null or not page.is_visible_in_tree():
				odd.append(tab[1])
				continue
			if width < 0.0:
				width = panel.size.x
			if absf(panel.size.x - width) > 0.5 or page.get_combined_minimum_size().x > page.get_parent().size.x + 0.5:
				wide.append("%s (%d in %d)" % [tab[1], int(page.get_combined_minimum_size().x), int(page.get_parent().size.x)])
	check(odd.is_empty(), "every page opens %s" % [odd])
	check(wide.is_empty(), "the pages keep one width, and nothing in them is cut off %s" % [wide])
	for section in ["Assets", "Materials", "Environment", "Set", "Cameras", "Look"]:
		ws.show_page(section)
		await _frames(main, 2)
		check(ws.tray.visible, "%s has its tray of pictures" % GnPanel.ABOUT[section][2])


static func _moods(main: Node, ws: Control) -> void:
	ws.show_page("Environment")
	var time := float(GnEnvironment.value("time_of_day"))
	var before: String = GnHost.undo_redo().undo_name()
	var wrong: Array = []
	for m in GnMoods.names():
		if GnMoods.current() == m:
			continue                  # (nothing would change, so there would be nothing to undo)
		var ok := GnMoods.apply(m)
		if not ok or GnMoods.current() != m:
			wrong.append(m)
		GnHost.undo_redo().undo()
		if not is_equal_approx(float(GnEnvironment.value("time_of_day")), time):
			wrong.append(m + " (undo)")
	check(wrong.is_empty(), "%d moods, each one step to undo %s" % [GnMoods.names().size(), wrong])
	check(GnHost.undo_redo().undo_name() == before, "and nothing is left over (%s)" % before)
	await _frames(main, 2)


static func _exhibits(main: Node, ws: Control) -> void:
	var made: Array = []
	for k in Exhibit.KINDS:
		var n: Node3D = Exhibit.make(k)
		GnScene.add_node(n, GnScene.root(), "Genesis: add " + k, "exhibit")
		made.append(n)
	await _frames(main, 3)
	var bad: Array = []
	for i in made.size():
		var box: AABB = ws.viewport_panel.bounds_of([made[i]])
		if made[i].find_children("*", "MeshInstance3D", true, false).is_empty() or box.size.y < 0.05:
			bad.append(Exhibit.KINDS[i])
	check(bad.is_empty(), "%d kinds of exhibition furniture are really there %s" % [made.size(), bad])
	var page: Control = ws.genesis_panel.page_named("Set")
	var pieces: Array = page.pieces()
	var broken: Array = []
	for p in pieces:
		var n: Variant = p.make.call()
		if not n is Node3D:
			broken.append(p.label)
		else:
			n.free()
	check(pieces.size() >= 30 and broken.is_empty(), "%d pieces in the catalogue, and each can be made %s" % [pieces.size(), broken])
	for i in made.size():
		GnHost.undo_redo().undo()
	await _frames(main, 2)
	check(made.all(func(n): return not n.is_inside_tree()), "and each can be taken back")


static func _guide(main: Node, ws: Control) -> void:
	check(ws.guide.visible and ws.guide.done().is_empty(), "the first steps show by themselves in a new project")
	ws.viewport_panel.looked_around.emit()
	check("look" in ws.guide.done(), "looking around ticks its step")
	GnMoods.apply("Golden hour")
	await _frames(main, 2)
	check("light" in ws.guide.done(), "choosing the light ticks its step")
	App.actions.run("edit.save_view") if App.actions.has("edit.save_view") else GnCameras.save_view()
	await _frames(main, 2)
	check("view" in ws.guide.done(), "keeping a view ticks its step (%s)" % [ws.guide.done()])
	App.modules.measure.active = true
	check(not ws.guide.visible, "the card steps aside while a tool has the mouse")
	App.modules.measure.active = false
	await _frames(main, 1)
	check(ws.guide.visible, "and comes back")
	ws.guide.put_away()
	check(not ws.guide.visible, "it can be put away")
	ws.guide.toggle()
	check(ws.guide.visible, "and Guide brings it back")


static func _search(main: Node, ws: Control) -> void:
	for ask in [["render", "Render"], ["fog", "haze"], ["undo", "Undo"], ["plinth", "Plinth"], ["snow", "Snow"], ["dwg", "DWG"], ["palette", "Preferences"]]:
		ws.open_search()
		var line: LineEdit = ws.search.find_children("*", "LineEdit", true, false)[0]
		line.text = ask[0]
		line.text_changed.emit(ask[0])
		var words: Array = ws.search._shown.map(func(a): return "%s %s" % [a.text, a.sub])
		check(words.any(func(w): return str(w).to_lower().contains(str(ask[1]).to_lower())), "typing \"%s\" finds %s" % [ask[0], words.slice(0, 3)])
		ws.search.close()
	await _frames(main, 1)


static func _layout(main: Node, ws: Control) -> void:
	for t in [["toggle_panel", "genesis_panel", "layout/pages_visible"], ["toggle_console", "console", "layout/console_visible"], ["toggle_timeline", "timeline", "layout/timeline_visible"]]:
		var node: Control = ws.get(t[1])
		var was := node.is_visible_in_tree()
		ws.call(t[0])
		await _frames(main, 1)
		var turned: bool = node.is_visible_in_tree() != was and bool(App.settings.get_value(t[2])) == node.is_visible_in_tree()
		ws.call(t[0])
		await _frames(main, 1)
		check(turned and node.is_visible_in_tree() == was, "%s: shown and hidden, and remembered" % t[1])
	ws.toggle_only_view()
	await _frames(main, 2)
	check(not ws.genesis_panel.is_visible_in_tree() and not ws.scene_tree.is_visible_in_tree() and ws.viewport_panel.is_visible_in_tree(), "only the view, with nothing round it")
	ws.toggle_only_view()
	await _frames(main, 2)
	check(ws.genesis_panel.is_visible_in_tree() and ws.scene_tree.is_visible_in_tree(), "and everything back")
	App.settings.set_value("show_everything", true)
	GnUi.show_everything = true
	GnUi.apply_folds(ws.genesis_panel)
	check(ws.genesis_panel.find_children("*", "FoldableContainer", true, false).all(func(f): return not f.folded or not f.has_meta(&"folded_at_first")), "every setting can be shown, with nothing folded")
	App.settings.set_value("show_everything", false)
	GnUi.show_everything = false
	GnUi.apply_folds(ws.genesis_panel)
	# The colours change while a project is open, and it stays open.
	var scene: Node = App.scenes.root
	App.settings.set_value("palette", "day")
	await _frames(main, 3)
	check(main.screen is Workspace and App.scenes.root == scene and P.name == "day", "the colours change with a project open")
	App.settings.set_value("palette", "night")
	await _frames(main, 3)


static func _pictures(parent: String) -> void:
	for f in ["Main_Exterior_20261224_101500.png", "Main_Exterior_20261224_110000.png", "Main_Exterior_20261224_120000_cycles.png", "Main_Interior_20261224_115900.png"]:
		var img := Image.create_empty(8, 8, false, Image.FORMAT_RGB8)
		img.save_png(parent.path_join(f))
	check(PictureViewer.earlier_of(parent.path_join("Main_Exterior_20261224_120000_cycles.png")).get_file() == "Main_Exterior_20261224_110000.png",
		"before and after: the picture of the same view before this one")
	check(PictureViewer.earlier_of(parent.path_join("Main_Exterior_20261224_101500.png")) == "", "and none before the first")
	var press := GnPress.new()
	var plain := Image.create_empty(64, 64, false, Image.FORMAT_RGB8)
	check(press.ready() or press.squeeze(plain) == plain, "without a graphics card, pictures stay as they are")


# What is chosen lasts: every setting the program asks for is one it keeps.
static func _settings(parent: String) -> void:
	var file := parent.path_join("settings.json")
	var s := SettingsService.new(file)
	var kept := {"palette": "day", "typeface": "Inter", "view_quality": "fast", "render_device": "cpu", "film_encoder": "processor", "render_engine_path": "/tmp/engine",
		"system_file_dialogs": false, "layout/tray_visible": false, "guide/done": ["look"]}
	for k in kept:
		s.set_value(k, kept[k])
	s.save()
	var again := SettingsService.new(file)
	again.load_from_disk()
	var lost: Array = kept.keys().filter(func(k): return again.get_value(k) != kept[k])
	check(lost.is_empty(), "settings last from one start to the next %s" % [lost])
	var unknown: Array = kept.keys().filter(func(k): return not again.knows(k))
	check(unknown.is_empty(), "and each is one the program knows %s" % [unknown])
