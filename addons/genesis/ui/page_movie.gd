@tool
extends VBoxContainer

# Fly-throughs: string saved cameras into a gliding path, add orbits around
# the building, preview with play and scrub, render to video.

const GnUi := preload("res://addons/genesis/ui/gn_ui.gd")
const GnPaths := preload("res://addons/genesis/core/gn_paths.gd")
const GnCameras := preload("res://addons/genesis/core/gn_cameras.gd")
const GnMovie := preload("res://addons/genesis/core/gn_movie.gd")
const Mover := preload("res://addons/genesis/set/gn_mover.gd")
const GnPlacement := preload("res://addons/genesis/core/gn_placement.gd")
const GnLook := preload("res://addons/genesis/core/gn_look.gd")
const GnScene := preload("res://addons/genesis/core/gn_scene.gd")
const GnRender := preload("res://addons/genesis/core/gn_render.gd")
const ShotPreview := preload("res://addons/genesis/ui/gn_shot_preview.gd")
const GnPhasing := preload("res://addons/genesis/core/gn_phasing.gd")
const GnHost := preload("res://addons/genesis/core/gn_host.gd")
const GnPathTool := preload("res://addons/genesis/core/gn_path_tool.gd")
const GnPhotoreal := preload("res://addons/genesis/core/gn_photoreal.gd")
const GnBlender := preload("res://addons/genesis/core/gn_blender.gd")
const GnFilm := preload("res://addons/genesis/core/gn_film.gd")
const GnTimeline := preload("res://addons/genesis/core/gn_timeline.gd")

const SIZES := {"1920 × 1080 (HD)": Vector2i(1920, 1080), "2560 × 1440": Vector2i(2560, 1440),
	"3840 × 2160 (4K)": Vector2i(3840, 2160), "1280 × 720 (quick)": Vector2i(1280, 720)}

var _shots: ItemList
var _cams: ItemList
var _path_secs: HSlider
var _orbit_secs: HSlider
var _orbit_deg: HSlider
var _orbit_height: HSlider
var _preview: ShotPreview
var _proxy: Camera3D
var _scrub: HSlider
var _play: Button
var _playing := false
var _time := 0.0
var _size: OptionButton
var _render_button: Button
var _stop_button: Button
var _renderer_note: Label
var _status: Label
var _last := ""
var _lapse: CheckBox
var _lapse_from: HSlider
var _lapse_to: HSlider
var _phase_at: HSlider
var _phase_over: HSlider
var _phase_style: OptionButton
var _trans: OptionButton
var _trans_s: HSlider
var _fade_out: HSlider
var _sound_note: Label
var _sound_volume: HSlider
var _sound_dialog: Node
var _edit_note: Label


func _init() -> void:
	name = "Movie"
	_proxy = Camera3D.new()
	_proxy.name = "MoviePreview"
	add_child(_proxy)
	_preview = ShotPreview.new()
	_preview.camera = _proxy
	add_child(_preview)
	var transport := HBoxContainer.new()
	_play = GnUi.button(transport, "Play", _toggle_play)
	_scrub = HSlider.new()
	_scrub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scrub.step = 0.01
	_scrub.value_changed.connect(func(v): _time = v; GnMovie.now = v; _pose())
	transport.add_child(_scrub)
	add_child(transport)

	GnUi.heading(self, "Fly through your views")
	GnUi.note(self, "Pick two or more saved views: the camera glides through them in this order. With one, it holds still.")
	_cams = ItemList.new()
	_cams.select_mode = ItemList.SELECT_MULTI
	_cams.custom_minimum_size.y = 80
	add_child(_cams)
	_path_secs = GnUi.slider(self, "Length", 2.0, 60.0, 0.5, func(_v): pass, func(v): return "%.1f s" % v)
	GnUi.show_value(_path_secs, 8.0)
	GnUi.button(self, "Add this shot", _add_path, "add")

	GnUi.heading(self, "Shots")
	_shots = ItemList.new()
	_shots.custom_minimum_size.y = 90
	add_child(_shots)
	var edit := HFlowContainer.new()
	GnUi.button(edit, "Move up", _move_up)
	GnUi.button(edit, "Remove", _remove)
	add_child(edit)

	GnUi.heading(self, "Make the film")
	_size = GnUi.option(self, "Size", SIZES.keys(), func(_t): pass)
	_render_button = GnUi.primary(self, "Render the movie", _render, "film")
	_stop_button = GnUi.button(self, "Stop rendering", func(): GnPhotoreal.stop(), "stop")
	_stop_button.visible = false
	_renderer_note = GnUi.note(self, "")
	_status = GnUi.note(self, "")
	GnUi.button(self, "Show the renders folder", func():
		OS.shell_show_in_file_manager(ProjectSettings.globalize_path(GnPaths.at(GnRender.OUTPUT_DIR)) if _last == "" else _last), "folder_open")

	# The edit: how the shots join, what is written over them, the music.
	var join := GnUi.section(self, "Transitions and music", "How shots join, fades and music")
	_edit_note = GnUi.note(join, "")
	_trans = GnUi.option(join, "Selected shot comes in with", GnFilm.TRANSITIONS, func(_t): _save_transition())
	_trans_s = GnUi.slider(join, "Taking", 0.2, 5.0, 0.1, func(_v): _save_transition(), func(v): return "%.1f s" % v)
	GnUi.show_value(_trans_s, 1.0)
	_shots.item_selected.connect(func(_i): _show_transition())
	_fade_out = GnUi.slider(join, "Fade to black at the end", 0.0, 5.0, 0.1,
		func(v): GnFilm.set_value("fade_out", v), func(v): return "none" if v <= 0.0 else "%.1f s" % v)
	var srow := HFlowContainer.new()
	GnUi.button(srow, "Soundtrack…", _pick_sound, "music")
	GnUi.button(srow, "No soundtrack", func():
		GnFilm.set_value("sound", "")
		refresh())
	join.add_child(srow)
	_sound_note = GnUi.note(join, "")
	_sound_volume = GnUi.slider(join, "Its volume", 0.0, 2.0, 0.05,
		func(v): GnFilm.set_value("sound_volume", v), func(v): return "%d%%" % int(v * 100))

	var orbit := GnUi.section(self, "Circle round something", "Circle round what is selected")
	GnUi.note(orbit, "Circles whatever is selected in the scene (the building, usually).")
	_orbit_deg = GnUi.slider(orbit, "Turn", 30.0, 360.0, 5.0, func(_v): pass, func(v): return "%d°" % int(v))
	_orbit_height = GnUi.slider(orbit, "Height", 1.5, 60.0, 0.5, func(_v): pass, func(v): return "%.1f m" % v)
	_orbit_secs = GnUi.slider(orbit, "Length", 2.0, 60.0, 0.5, func(_v): pass, func(v): return "%.1f s" % v)
	GnUi.show_value(_orbit_deg, 120.0)
	GnUi.show_value(_orbit_height, 8.0)
	GnUi.show_value(_orbit_secs, 10.0)
	GnUi.button(orbit, "Add orbit", _add_orbit, "orbit")

	var lapse := GnUi.section(self, "Time-lapse of the sun", "The sun moves while the film runs")
	_lapse = CheckBox.new()
	_lapse.text = "The sun moves through the film"
	_lapse.toggled.connect(func(_on): _save_lapse())
	lapse.add_child(_lapse)
	_lapse_from = GnUi.slider(lapse, "From", 4.0, 22.0, 0.25, func(_v): _save_lapse(), _clock)
	_lapse_to = GnUi.slider(lapse, "To", 4.0, 22.0, 0.25, func(_v): _save_lapse(), _clock)
	GnUi.show_value(_lapse_from, 7.0)
	GnUi.show_value(_lapse_to, 19.0)

	var movers := GnUi.section(self, "People and traffic on the move", "People, traffic and boats on paths")
	var mrow := HFlowContainer.new()
	if GnHost.supports("editor"):
		GnUi.note(movers, "Traffic, people, boats. Add a path, shape it with Godot's path tool, put things on it; set the speed in the Inspector.")
		GnUi.button(mrow, "Add a path", _add_mover)
	else:
		GnUi.note(movers, "Traffic, people, boats. Draw a path: click points on the ground, a deck or a roof, then press Enter. Drag a point to move it, Ctrl + click the path to add one, right-click a point to remove it. Then select what should travel and put it on the path; speed, direction and round corners are in the Properties panel. The walkers (Assets, people) walk as they go.")
		GnUi.button(mrow, "Draw a path", func(): GnHost.start_tool("draw_path"), "route")
		GnUi.button(mrow, "Add points to it", _extend)
		var traffic := GnUi.button(mrow, "Draw traffic", func(): GnHost.start_tool("draw_traffic"), "car")
		traffic.tooltip_text = "A road's worth of cars, buses and lorries, or people walking, made and kept moving along the line you draw. What travels, how far apart, lanes and both ways are in Properties."
	movers.add_child(mrow)
	var rrow := HBoxContainer.new()
	GnUi.button(rrow, "Put selection on it", _ride)
	movers.add_child(rrow)

	var phases := GnUi.section(self, "Build it up in phases", "Things that arrive one after another")
	GnUi.note(phases, "Select objects (a floor, a stage, the trees) and say when they arrive in the film and how.")
	_phase_at = GnUi.slider(phases, "Arrive at", 0.0, 120.0, 0.5, func(_v): pass, func(v): return "%.1f s" % v)
	_phase_over = GnUi.slider(phases, "Taking", 0.0, 30.0, 0.5, func(_v): pass, func(v): return "%.1f s" % v)
	GnUi.show_value(_phase_over, 2.0)
	_phase_style = GnUi.option(phases, "How", GnPhasing.STYLES, func(_t): pass)
	var prow := HFlowContainer.new()
	GnUi.button(prow, "Phase the selection", _phase)
	GnUi.button(prow, "Clear its phasing", func():
		GnPhasing.clear(_selected3d())
		refresh())
	phases.add_child(prow)


func refresh() -> void:
	var eng := GnPhotoreal.renderer()
	_renderer_note.text = "Renderer: %s (choose it on the Render page)." % (
		"%s, %s quality" % [GnBlender.LABELS.get(eng, eng), GnPhotoreal.quality_of(eng)] if GnPhotoreal.is_photoreal(eng) else "Real-time")
	var list := GnMovie.shots()
	var film := GnFilm.settings()
	GnUi.show_value(_fade_out, float(film.fade_out))
	GnUi.show_value(_sound_volume, float(film.sound_volume))
	var sound := str(film.sound)
	_sound_note.text = "No soundtrack." if sound == "" else ("%s%s" % [sound.get_file(),
		"" if FileAccess.file_exists(sound) else " (the file is not there any more)"])
	var keyed := GnTimeline.tracks().size()
	var titled := (film.titles as Array).size()
	_edit_note.text = "Titles, and what moves by keys, are on the timeline under the 3D view (View > Timeline, Ctrl+T)%s." % (
		": %d title%s, %d keyed track%s" % [titled, "" if titled == 1 else "s", keyed, "" if keyed == 1 else "s"] if titled + keyed > 0 else "")
	var lapse := GnMovie.timelapse()
	_lapse.set_pressed_no_signal(not lapse.is_empty())
	if not lapse.is_empty():
		GnUi.show_value(_lapse_from, float(lapse.from))
		GnUi.show_value(_lapse_to, float(lapse.to))
	var shot_kept := _shots.get_selected_items()
	_shots.clear()
	for i in list.size():
		var tr := GnFilm.transition_of(list[i])
		_shots.add_item("%d. %s%s" % [i + 1, _describe(list[i]), "" if tr.kind == "Cut" else "  ·  %s" % str(tr.kind).to_lower()])
	if not shot_kept.is_empty() and shot_kept[0] < _shots.item_count:
		_shots.select(shot_kept[0])
	_show_transition()
	var keep := _cams.get_selected_items()
	_cams.clear()
	for cam in GnCameras.cameras():
		_cams.add_item(cam.name)
	for k in keep:
		if k < _cams.item_count:
			_cams.select(k, false)
	var total := GnMovie.duration(list)
	_scrub.max_value = maxf(total, 0.01)
	_render_button.disabled = total <= 0.0
	if total <= 0:
		_status.text = "Add a shot to start."
	else:
		var blocked := GnMovie.obstructions(list)
		var lines: Array = ["%d shots, %.1f seconds." % [list.size(), total]]
		for b in blocked:
			lines.append("Camera passes through %s at %.1f–%.1f s." % [b.what, b.from, b.to])
		var phased := GnPhasing.phased(GnScene.root()).size()
		if phased > 0:
			lines.append("%d object%s phased in, the last done at %.1f s." % [phased, "" if phased == 1 else "s", GnPhasing.last_end(GnScene.root())])
		_status.text = "\n".join(lines)
	_pose()


func _show_transition() -> void:
	var sel := _shots.get_selected_items()
	var list := GnMovie.shots()
	var on := not sel.is_empty() and sel[0] < list.size()
	_trans.disabled = not on
	_trans_s.editable = on
	if on:
		var tr := GnFilm.transition_of(list[sel[0]])
		GnUi.select_text(_trans, tr.kind)
		GnUi.show_value(_trans_s, float(tr.seconds))


func _save_transition() -> void:
	var sel := _shots.get_selected_items()
	var list := GnMovie.shots()
	if sel.is_empty() or sel[0] >= list.size():
		return
	var kind := _trans.get_item_text(maxi(_trans.selected, 0))
	if str(list[sel[0]].get("transition", "Cut")) == kind and is_equal_approx(float(list[sel[0]].get("transition_s", 1.0)), _trans_s.value):
		return
	list[sel[0]]["transition"] = kind
	list[sel[0]]["transition_s"] = _trans_s.value
	GnMovie.set_shots(list, "Genesis: %s" % kind.to_lower())
	refresh()


func _pick_sound() -> void:
	if _sound_dialog == null:
		_sound_dialog = GnHost.make_file_dialog("The film's soundtrack")
		for ext in GnFilm.SOUND_TYPES:
			_sound_dialog.add_filter("*.%s" % ext)
		_sound_dialog.file_selected.connect(func(path):
			GnFilm.set_value("sound", path)
			refresh())
		GnHost.dialog_parent().add_child(_sound_dialog)
	GnUi.pick(_sound_dialog)


func _describe(s: Dictionary) -> String:
	if s.type == "orbit":
		return "Orbit %d° (%.1f s)" % [int(s.degrees), float(s.seconds)]
	if s.cameras.size() == 1:
		return "Still from %s (%.1f s)" % [s.cameras[0], float(s.seconds)]
	return "Path %s (%.1f s)" % [" → ".join(s.cameras), float(s.seconds)]


func _process(delta: float) -> void:
	if not _playing:
		# The timeline moved through the film: this page's preview follows.
		if is_visible_in_tree() and not is_equal_approx(GnMovie.now, _time):
			_time = clampf(GnMovie.now, 0.0, _scrub.max_value)
			_scrub.set_value_no_signal(_time)
			_pose()
		return
	_time += delta
	if _time > _scrub.max_value:
		_time = 0.0
	GnMovie.now = _time
	_scrub.set_value_no_signal(_time)
	_pose()


func _pose() -> void:
	# The film's moment is shown only while this page is: elsewhere the scene
	# is as built (no half-risen phasing while editing).
	if not is_visible_in_tree():
		return
	GnMovie.show_time(_time, GnMovie.shots())
	var at := GnMovie.sample(GnMovie.shots(), _time)
	if at.is_empty():
		return
	_proxy.global_transform = at.transform
	_proxy.fov = at.fov
	_proxy.set_meta(GnLook.META, at.look)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree() and GnScene.root():
		GnPhasing.finish(GnScene.root())


func _selected3d() -> Array:
	return GnHost.selected_nodes().filter(func(n): return n is Node3D)


func _phase() -> void:
	var picked := _selected3d()
	if picked.is_empty():
		_status.text = "Select what should be built in the film first."
		return
	GnPhasing.finish(GnScene.root())
	GnPhasing.set_phase(picked, _phase_at.value, _phase_over.value, _phase_style.get_item_text(_phase_style.selected))
	_status.text = "%d object%s arrive at %.1f s. Scrub the film to see it." % [picked.size(), "" if picked.size() == 1 else "s", _phase_at.value]
	refresh()


func _toggle_play() -> void:
	_playing = not _playing
	_play.text = "Pause" if _playing else "Play"


func _add_path() -> void:
	var names: Array = []
	for i in _cams.get_selected_items():
		names.append(_cams.get_item_text(i))
	if names.is_empty():
		_status.text = "Pick a saved camera (two or more for a moving shot)."
		return
	var list := GnMovie.shots()
	list.append(GnMovie.path_shot(names, _path_secs.value))
	GnMovie.set_shots(list, "Genesis: add path")
	_status.text = ""
	refresh()


func _add_orbit() -> void:
	var picked := GnHost.selected_nodes()
	var box := AABB()
	var found := false
	for n in picked:
		if n is Node3D:
			for vi in ([n] if n is VisualInstance3D else []) + n.find_children("*", "VisualInstance3D", true, false):
				var b: AABB = vi.global_transform * vi.get_aabb()
				box = b if not found else box.merge(b)
				found = true
	var centre := box.get_center() if found else Vector3.ZERO
	var radius := maxf(box.size.length() * 0.9, 12.0) if found else 25.0
	var list := GnMovie.shots()
	list.append(GnMovie.orbit_shot(Vector3(centre.x, 0.0, centre.z), radius, _orbit_height.value,
		_orbit_deg.value, _orbit_secs.value))
	GnMovie.set_shots(list, "Genesis: add orbit")
	_status.text = ""
	refresh()


func _move_up() -> void:
	var sel := _shots.get_selected_items()
	if sel.is_empty() or sel[0] == 0:
		return
	var list := GnMovie.shots()
	var i: int = sel[0]
	var s = list[i]
	list.remove_at(i)
	list.insert(i - 1, s)
	GnMovie.set_shots(list, "Genesis: reorder shots")
	refresh()


func _remove() -> void:
	var sel := _shots.get_selected_items()
	if sel.is_empty():
		return
	var list := GnMovie.shots()
	list.remove_at(sel[0])
	GnMovie.set_shots(list, "Genesis: remove shot")
	refresh()


func _render() -> void:
	var list := GnMovie.shots()
	var scene := GnScene.root()
	var movie_name := "%s_movie" % (scene.name if scene else "scene")
	_render_button.disabled = true
	_playing = false
	var size: Vector2i = SIZES[_size.get_item_text(_size.selected)]
	# The renderer chosen on the Render page renders the film too.
	var eng := GnPhotoreal.renderer()
	if GnPhotoreal.is_photoreal(eng) and GnBlender.available():
		_stop_button.visible = true
		var film: String = await GnMovie.render_photoreal(list, size, self, movie_name, eng, GnPhotoreal.quality_of(eng),
			func(t): _status.text = t)
		_stop_button.visible = false
		_render_button.disabled = false
		if film != "":
			_last = film
			_status.text = "Saved %s" % GnUi.shown(film) if film.ends_with(".mp4") \
				else "Frames saved in %s (FFmpeg wasn't found to make a video)." % GnUi.shown(film)
		return
	var out: String = await GnMovie.render(list, size, self, movie_name,
		func(f, total): _status.text = "Rendering frame %d of %d…" % [f, total])
	_render_button.disabled = false
	_last = out
	_status.text = "Saved %s" % GnUi.shown(out) if out.ends_with(".mp4") \
		else ("Frames saved in %s (FFmpeg wasn't found to make a video)." % GnUi.shown(out) if out != "" else "Nothing to render.")


static func _clock(hours: float) -> String:
	return "%02d:%02d" % [int(hours), int(round(fmod(hours, 1.0) * 60.0)) % 60]


func _save_lapse() -> void:
	if GnScene.root() == null:
		return
	GnMovie.set_timelapse(_lapse_from.value, _lapse_to.value, _lapse.button_pressed)


func _add_mover() -> void:
	if GnScene.root() == null:
		return
	var m := Mover.new()
	m.name = "Moving objects"
	m.position = GnPlacement.drop_point()
	GnScene.add_node(m, GnScene.root(), "Genesis: add a moving-objects path", "mover")
	GnScene.select(m)


# Adds points to the end of the selected path (the standalone program's tool).
func _extend() -> void:
	if not GnHost.start_tool("extend_path"):
		_status.text = "Select a path first: click its line in the 3D view."


# Moves the selected objects onto the selected path, or the only one there is,
# or the one last drawn.
func _ride() -> void:
	var picked := GnHost.selected_nodes()
	var movers: Array = GnScene.root().get_tree().get_nodes_in_group(Mover.GROUP) if GnScene.root() else []
	var path: Node = null
	for n in picked:
		if n.get_script() == Mover:      # (not traffic or a spread: those make what is on them)
			path = n
	if path == null and movers.size() == 1:
		path = movers[0]
	if path == null and is_instance_valid(GnPathTool.last) and GnPathTool.last in movers:
		path = GnPathTool.last
	if path == null:
		_status.text = "Select the path too (or have just one)."
		return
	var ur := GnHost.undo_redo()
	ur.create_action("Genesis: put on the path", UndoRedo.MERGE_DISABLE, GnScene.root())
	for n in picked:
		if n == path or not n is Node3D:
			continue
		ur.add_do_method(n.get_parent(), "remove_child", n)
		ur.add_do_method(path, "add_child", n, true)
		ur.add_do_property(n, "owner", GnScene.root())
		ur.add_undo_method(path, "remove_child", n)
		ur.add_undo_method(n.get_parent(), "add_child", n, true)
		ur.add_undo_property(n, "owner", GnScene.root())
		ur.add_undo_property(n, "transform", n.transform)
	ur.add_do_method(path, "at_time", _time)
	ur.commit_action()
