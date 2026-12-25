extends SubViewportContainer

# The 3D view of the open scene, and everything you do in it with the mouse.
#
# The scene lives inside a SubViewport with a world of its own. The camera you
# look through belongs to the view, not to the scene, so it is never saved
# with it; a saved camera can be looked through, and the view can be saved as
# a camera.
#
# Mouse, in order of who gets it first:
#   placing a model from the library, while one follows the mouse;
#   the landscape brush or the tape measure, while one is switched on, and the
#       path tool while a moving-objects path is drawn or selected;
#   the move / turn / resize handles of what is selected;
#   the camera: middle drag orbits, Shift + middle drag pans, wheel zooms;
#       on a laptop Alt + left drag orbits and Alt + Shift + left drag pans;
#       right drag looks around, and W A S D Q E fly while it is held;
#   picking: a left click selects, Ctrl + click adds or removes, a left drag on
#       empty space selects everything inside the box.

const App := preload("res://app/core/app.gd")
const GnHost := preload("res://addons/genesis/core/gn_host.gd")
const GnScene := preload("res://addons/genesis/core/gn_scene.gd")
const Picker := preload("res://app/runtime/picker.gd")
const GnLiveRender := preload("res://addons/genesis/core/gn_live_render.gd")
const GnBig := preload("res://addons/genesis/core/gn_big.gd")
const GnSceneExport := preload("res://addons/genesis/core/gn_scene_export.gd")
const TransformGizmo := preload("res://app/runtime/transform_gizmo.gd")
const GnMaterials := preload("res://addons/genesis/core/gn_materials.gd")
const GnCameras := preload("res://addons/genesis/core/gn_cameras.gd")
const P := preload("res://addons/genesis/ui/gn_palette.gd")

signal view_changed
## A surface was clicked: the mesh it is on and its number there.
signal surface_clicked(shape: MeshInstance3D, surface: int)
## The person has turned, moved or walked the view with the mouse (when they let go).
signal looked_around

const DEFAULT_PIVOT := Vector3.ZERO
const DEFAULT_DISTANCE := 28.0
const DEFAULT_YAW := deg_to_rad(40.0)
const DEFAULT_PITCH := deg_to_rad(-28.0)
## Anything wider than this (a ground plane, terrain) does not count when
## deciding what "the scene" is, or framing would always show the whole ground.
const MAX_FRAMED_SIZE := 800.0
const CLICK_PIXELS := 4.0
const ORBIT_SPEED := 0.008
const FLY_SPEED := 8.0
const SELECTION_COLOUR := Color(1.0, 0.62, 0.15)
## Words over the 3D view, on their dark card: the same in every palette, as the scene behind them is.
const INK := Color("#f4f7fb")

var viewport: SubViewport
var camera: Camera3D
var gizmo := TransformGizmo.new()
## The grid shows when it is asked for, and by itself while something is being moved.
var show_grid := false:
	set(v):
		show_grid = v
		if _grid:
			_grid.visible = v

# The orbit camera: it looks at `pivot` from `distance` away.
var pivot := DEFAULT_PIVOT
var distance := DEFAULT_DISTANCE
var yaw := DEFAULT_YAW
var pitch := DEFAULT_PITCH
var orthographic := false:
	set(v):
		orthographic = v
		_apply_camera()

var _hint: Label
var _overlay: Control
# The live view (Cycles or Eevee laid over this one): its picture, its words.
var _live: TextureRect
var _live_words: Label
var _live_engine := "cycles"
var _live_seen := ""             # the view as it was last frame
var _live_sent := ""             # the view the engine was last given
var _live_still := 0.0           # how long the view has not moved
var _live_beat := 0.0
var _live_scene_wait := -1.0     # the scene changed: hand it over again in this many seconds
var _grid: MeshInstance3D
var _attached: Node
# What the mouse is doing: "", "orbit", "pan", "look", "gizmo", "box", "click".
var _drag := ""
var _press_at := Vector2.ZERO
var _look_from := Vector2.ZERO
var _mouse := Vector2.ZERO
var _fly := Vector3.ZERO
## How far down the bars that float along the top reach.
var top_room := 60.0
var _paint_on := {}              # what a material being dragged over the view would go on


func _init() -> void:
	name = "ViewportPanel"
	stretch = true
	focus_mode = Control.FOCUS_CLICK
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(320, 240)
	viewport = SubViewport.new()
	viewport.name = "View3D"
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.handle_input_locally = false
	add_child(viewport)
	camera = Camera3D.new()
	camera.name = "ViewCamera"
	camera.near = 0.05
	camera.far = 6000.0
	# What is shown as a stand-in box here is drawn in full by every other camera.
	camera.set_cull_mask_value(GnBig.RENDER_ONLY_LAYER, false)
	viewport.add_child(camera)
	_grid = _make_grid()
	viewport.add_child(_grid)
	_live = TextureRect.new()
	_live.name = "LiveView"
	_live.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_live.stretch_mode = TextureRect.STRETCH_SCALE
	_live.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_live.visible = false
	add_child(_live)
	_live_words = Label.new()
	_live_words.name = "LiveWords"
	_live_words.theme_type_variation = &"MutedLabel"
	_live_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live_words.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	# (Beside the axes in that corner.)
	_live_words.offset_left = 96
	_live_words.offset_top = -34
	_live_words.offset_bottom = -12
	_live_words.add_theme_color_override("font_color", INK)
	_live_words.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	_live_words.add_theme_constant_override("outline_size", 5)
	_live_words.visible = false
	add_child(_live_words)
	_overlay = Control.new()
	_overlay.name = "Overlay"
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Markers of lights and cameras just out of view would otherwise be drawn
	# over the panels around the 3D view.
	_overlay.clip_contents = true
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	_hint = Label.new()
	_hint.text = "No scene open"
	_hint.theme_type_variation = &"MutedLabel"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_hint)


func _ready() -> void:
	camera.make_current()
	_apply_camera()
	App.host.viewport = viewport
	App.scenes.opened.connect(attach)
	App.scenes.closed.connect(detach)
	GnHost.selection().selection_changed.connect(_on_selection)
	GnHost.undo_redo().changed.connect(_redraw)
	for tool in [App.modules.brush, App.modules.measure, App.modules.paths, App.modules.placer]:
		tool.changed.connect(_redraw)
	if App.scenes.has_scene():
		attach(App.scenes.root)


func _exit_tree() -> void:
	GnLiveRender.stop()
	if App.scenes:
		for pair in [[App.scenes.opened, attach], [App.scenes.closed, detach]]:
			if pair[0].is_connected(pair[1]):
				pair[0].disconnect(pair[1])
	if App.host:
		var sel := GnHost.selection()
		if sel.selection_changed.is_connected(_on_selection):
			sel.selection_changed.disconnect(_on_selection)
		var ur := GnHost.undo_redo()
		if ur.changed.is_connected(_redraw):
			ur.changed.disconnect(_redraw)
		if App.host.viewport == viewport:
			App.host.viewport = null
	if App.modules:
		for tool in [App.modules.brush, App.modules.measure, App.modules.paths, App.modules.placer]:
			if tool.changed.is_connected(_redraw):
				tool.changed.disconnect(_redraw)
	# The scene belongs to the scene service, not to this panel.
	detach()


# ------------------------------------------------------------------ scene
func attach(root: Node) -> void:
	detach()
	_attached = root
	viewport.add_child(root)
	_hint.visible = false
	_first_look()


func detach() -> void:
	if GnLiveRender.is_on():
		set_live(false)
	gizmo.set_nodes([])
	Picker.forget_cache()
	if is_instance_valid(_attached) and _attached.get_parent() == viewport:
		viewport.remove_child(_attached)
	_attached = null
	if is_instance_valid(_hint):
		_hint.visible = true
	_redraw()


func _on_selection() -> void:
	var picked: Array = []
	var root := GnHost.edited_scene_root()
	for n in GnHost.selected_nodes():
		if n is Node3D and root and root.is_ancestor_of(n) and not Picker.is_locked(n, root):
			picked.append(n)
	gizmo.set_nodes(picked)
	App.modules.paths.follow_selection(GnHost.selected_nodes())
	_redraw()


# ------------------------------------------------------------------ camera
func _apply_camera() -> void:
	if camera == null:
		return
	pitch = clampf(pitch, deg_to_rad(-89.9), deg_to_rad(89.9))
	distance = clampf(distance, 0.2, 5000.0)
	var b := Basis.from_euler(Vector3(pitch, yaw, 0.0), EULER_ORDER_YXZ)
	camera.global_transform = Transform3D(b, pivot + b.z * distance)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL if orthographic else Camera3D.PROJECTION_PERSPECTIVE
	camera.size = 2.0 * distance * tan(deg_to_rad(camera.fov) * 0.5)
	_redraw()
	view_changed.emit()


func reset_camera() -> void:
	pivot = DEFAULT_PIVOT
	distance = DEFAULT_DISTANCE
	yaw = DEFAULT_YAW
	pitch = DEFAULT_PITCH
	_apply_camera()


## Looks straight down, or from the front, back, left or right.
func set_view(view: String) -> void:
	match view:
		"top":
			yaw = 0.0
			pitch = deg_to_rad(-89.9)
		"bottom":
			yaw = 0.0
			pitch = deg_to_rad(89.9)
		"front":
			yaw = 0.0
			pitch = 0.0
		"back":
			yaw = PI
			pitch = 0.0
		"right":
			yaw = PI * 0.5
			pitch = 0.0
		"left":
			yaw = -PI * 0.5
			pitch = 0.0
	_apply_camera()


## Moves the view to look exactly through a saved camera, lens included.
func look_through(cam: Camera3D) -> void:
	if cam == null:
		return
	camera.fov = cam.fov
	var forward := -cam.global_basis.z
	distance = clampf(distance, 2.0, 60.0)
	pivot = cam.global_position + forward * distance
	var euler := cam.global_basis.get_euler(EULER_ORDER_YXZ)
	pitch = euler.x
	yaw = euler.y
	orthographic = cam.projection == Camera3D.PROJECTION_ORTHOGONAL
	_apply_camera()
	camera.global_transform = cam.global_transform
	camera.near = cam.near
	camera.far = maxf(cam.far, 100.0)


## The box around what the scene holds (or `nodes`), ignoring anything
## enormous. Size zero when there is nothing to frame.
static func bounds_of(nodes: Array) -> AABB:
	var box := AABB()
	var first := true
	for top in nodes:
		if not top is Node:
			continue
		var list: Array = top.find_children("*", "GeometryInstance3D", true, false)
		if top is GeometryInstance3D:
			list.append(top)
		for n in list:
			var g := n as GeometryInstance3D
			var b: AABB = g.global_transform * g.get_aabb()
			if b.size.length() > MAX_FRAMED_SIZE or b.size == Vector3.ZERO:
				continue
			box = b if first else box.merge(b)
			first = false
		if first and top is Node3D:
			box = AABB((top as Node3D).global_position - Vector3.ONE, Vector3.ONE * 2.0)
			first = false
	return box


## What "everything" means when framing: the design, not the ground or the
## terrain it stands on (a 400 m lawn would leave the building a speck).
## Only things with a shape count: a light, a camera or the environment has
## a place but nothing to frame. With no design yet (a new project), it is the
## whole scene, ground and all.
static func scene_bounds(root: Node) -> AABB:
	if root == null:
		return AABB()
	var parts := root.get_children().filter(func(c): return not str(c.get_meta(GnScene.ROLE, "")) in ["ground", "terrain"] \
		and _has_shape(c))
	var box := bounds_of(parts)
	return box if box.size != Vector3.ZERO else bounds_of(root.get_children())


## Whether a node, or something under it, is drawn in the picture (helpers
## drawn only in the view do not count).
static func _has_shape(n: Node) -> bool:
	var list: Array = n.find_children("*", "GeometryInstance3D", true, false)
	if n is GeometryInstance3D:
		list.append(n)
	for g in list:
		if (g as GeometryInstance3D).layers & ~(1 << (GnHost.VIEW_ONLY_LAYER - 1)) != 0:
			return true
	return false


func _frame_box(box: AABB) -> void:
	if box.size == Vector3.ZERO:
		reset_camera()
		return
	pivot = box.get_center()
	var radius := maxf(box.size.length() * 0.5, 0.5)
	distance = radius / sin(deg_to_rad(camera.fov) * 0.5) * 1.1
	_apply_camera()


# A scene opens on its first saved view, the way it was meant to be seen (a
# room from inside, not a box in a field); one without views is shown whole.
func _first_look() -> void:
	frame_all()
	var cams := GnCameras.cameras()
	if cams.is_empty():
		return
	# (What the view turns round: a few steps ahead in a room, else the middle of the scene.)
	var box := scene_bounds(_attached)
	var at := cams[0].global_position
	distance = 3.5 if box.has_point(at) else at.distance_to(box.get_center())
	look_through(cams[0])


func frame_all() -> void:
	_frame_box(scene_bounds(_attached) if is_instance_valid(_attached) else AABB())


## Frames what is selected, or the whole scene when nothing is.
func frame_selection() -> void:
	var picked := GnHost.selected_nodes()
	if picked.is_empty():
		frame_all()
	else:
		_frame_box(bounds_of(picked))


# ------------------------------------------------------------------ the live view
func is_live() -> bool:
	return GnLiveRender.is_on()


## Lays Cycles' (or Eevee's) picture of this view over it, kept up as the
## view and the scene change; or takes it off again. Returns "" or why not.
func set_live(on: bool, engine := "cycles") -> String:
	var ur := GnHost.undo_redo()
	if ur.changed.is_connected(_live_scene_changed):
		ur.changed.disconnect(_live_scene_changed)
	_live.visible = false
	_live_sent = ""
	_live_scene_wait = -1.0
	if not on:
		GnLiveRender.stop()
		_live_words.visible = false
		return ""
	_live_engine = engine
	_live_words.visible = true
	_live_words.text = "Handing the scene to the engine…"
	ur.changed.connect(_live_scene_changed)
	var err: String = await GnLiveRender.start(self, engine)
	if err != "":
		_live_words.text = err
	return err


func _live_scene_changed() -> void:
	# Not at every step of a drag: once things have been left alone a moment.
	_live_scene_wait = 1.2


## The view as the engine needs it.
func live_view() -> Dictionary:
	var spec := GnSceneExport.camera_spec_from(camera.global_transform, camera.fov, camera.near, camera.far, {}, 10.0)
	if camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		spec["projection"] = "ortho"
		spec["size"] = camera.size
	return spec


func _live_tick(delta: float) -> void:
	if GnLiveRender.state == "":
		if _live.visible or _live_words.visible:
			_live.visible = false
			_live_words.visible = false
		return
	_live_words.visible = true
	_live_words.text = GnLiveRender.note
	if GnLiveRender.state != "running":
		_live.visible = false
		return
	if _live_scene_wait >= 0.0:
		_live_scene_wait -= delta
		if _live_scene_wait < 0.0:
			_live.visible = false
			_live_sent = ""
			GnLiveRender.start(self, _live_engine)
			return
	var px := Vector2i(viewport.size)
	var spec := live_view()
	var key := "%s %s" % [var_to_str(spec), px]
	if key != _live_seen:
		# The view is moving: the 3D view itself shows, until it stops.
		_live_seen = key
		_live_still = 0.0
		_live.visible = false
	else:
		_live_still += delta
	if _live_still >= 0.25 and key != _live_sent:
		_live_sent = key
		GnLiveRender.set_view(spec, px)
	_live_beat += delta
	if _live_beat > 2.0:
		_live_beat = 0.0
		GnLiveRender.beat()
	var got := GnLiveRender.poll()
	if not got.is_empty() and key == _live_sent:
		_live.texture = ImageTexture.create_from_image(got.image)
		_live.visible = true


func _process(delta: float) -> void:
	_live_tick(delta)
	if _drag != "look" or _fly == Vector3.ZERO:
		return
	var speed := FLY_SPEED * delta * (4.0 if Input.is_key_pressed(KEY_SHIFT) else 1.0) * maxf(distance / DEFAULT_DISTANCE, 0.25)
	var b := camera.global_basis
	var move := b.x * _fly.x + Vector3.UP * _fly.y + -b.z * _fly.z
	pivot += move * speed
	_apply_camera()


# ------------------------------------------------------------------ input
func _gui_input(event: InputEvent) -> void:
	if not is_instance_valid(_attached):
		return
	if event is InputEventMouse:
		_mouse = event.position
	# 1. A library model being placed follows the mouse; a click puts it down.
	var placer = App.modules.placer
	if placer.active and _drag == "" and placer.handle(camera, event):
		accept_event()
		grab_focus()
		_redraw()
		return
	if placer.active and event is InputEventMouseMotion:
		_redraw()
	# 2. The brush, the tape measure and the path tool, while switched on.
	for tool in [App.modules.measure, App.modules.brush, App.modules.paths]:
		if tool.active and _drag == "" and tool.handle(camera, event):
			accept_event()
			_redraw()
			return
	if event is InputEventMouseButton:
		_on_button(event)
	elif event is InputEventMouseMotion:
		_on_motion(event)
	elif event is InputEventKey:
		_on_key(event)


func _on_button(e: InputEventMouseButton) -> void:
	accept_event()
	if e.pressed:
		grab_focus()
	match e.button_index:
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			if e.pressed:
				var f := 0.85 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 0.85
				distance *= pow(f, maxf(e.factor, 1.0))
				_apply_camera()
		MOUSE_BUTTON_MIDDLE:
			if not e.pressed and _drag in ["orbit", "pan"]:
				looked_around.emit()
			_drag = ("pan" if e.shift_pressed else "orbit") if e.pressed else ""
		MOUSE_BUTTON_RIGHT:
			if e.pressed and gizmo.dragging:
				gizmo.cancel()
				_grid.visible = show_grid
				_drag = ""
			else:
				if not e.pressed and _drag == "look" and e.position.distance_to(_look_from) > 12.0:
					looked_around.emit()
				_look_from = e.position
				_drag = "look" if e.pressed else ""
				if not e.pressed:
					_fly = Vector3.ZERO
		MOUSE_BUTTON_LEFT:
			if e.pressed:
				_press_at = e.position
				if e.alt_pressed:
					_drag = "pan" if e.shift_pressed else "orbit"
					return
				var h := gizmo.hit(camera, e.position)
				if h != "" and gizmo.begin(camera, e.position, h):
					_drag = "gizmo"
					_grid.visible = true
					return
				_drag = "click"
			else:
				match _drag:
					"gizmo":
						gizmo.finish()
						_grid.visible = show_grid
					"click":
						_click(e.position, e.ctrl_pressed or e.meta_pressed or e.shift_pressed)
					"box":
						_box_select(Rect2(_press_at, e.position - _press_at).abs(), e.ctrl_pressed or e.shift_pressed)
				_drag = ""
			_redraw()


func _on_motion(e: InputEventMouseMotion) -> void:
	match _drag:
		"orbit":
			yaw -= e.relative.x * ORBIT_SPEED
			pitch -= e.relative.y * ORBIT_SPEED
			_apply_camera()
		"pan":
			var scale := TransformGizmo.world_size(camera, pivot, 1.0)
			pivot += (-camera.global_basis.x * e.relative.x + camera.global_basis.y * e.relative.y) * scale
			_apply_camera()
		"look":
			# Turn about the eye, not the pivot: the pivot moves with the look.
			var eye := camera.global_position
			yaw -= e.relative.x * ORBIT_SPEED * 0.6
			pitch -= e.relative.y * ORBIT_SPEED * 0.6
			pitch = clampf(pitch, deg_to_rad(-89.9), deg_to_rad(89.9))
			var b := Basis.from_euler(Vector3(pitch, yaw, 0.0), EULER_ORDER_YXZ)
			pivot = eye - b.z * distance
			_apply_camera()
		"gizmo":
			gizmo.drag(camera, e.position, e.ctrl_pressed or e.meta_pressed)
			_redraw()
		"click":
			if e.position.distance_to(_press_at) > CLICK_PIXELS:
				_drag = "box"
			_redraw()
		"box":
			_redraw()
		"":
			var h := gizmo.hit(camera, e.position)
			if h != gizmo.hovered:
				gizmo.hovered = h
				_redraw()


func _on_key(e: InputEventKey) -> void:
	if _drag == "look":
		var keys := {KEY_W: Vector3(0, 0, 1), KEY_S: Vector3(0, 0, -1), KEY_A: Vector3(-1, 0, 0),
			KEY_D: Vector3(1, 0, 0), KEY_E: Vector3(0, 1, 0), KEY_Q: Vector3(0, -1, 0)}
		if keys.has(e.keycode):
			var v: Vector3 = keys[e.keycode]
			_fly = (_fly + v) if e.pressed and not e.echo else (_fly - v if not e.pressed else _fly)
			_fly = _fly.clamp(-Vector3.ONE, Vector3.ONE)
			accept_event()
			return
	if e.pressed and not e.echo and e.keycode == KEY_TAB:
		# (Here, before the interface takes Tab to mean "the next control".)
		App.actions.run("view.only")
		accept_event()
		return
	if e.pressed and e.keycode == KEY_ESCAPE and gizmo.dragging:
		gizmo.cancel()
		_grid.visible = show_grid
		_drag = ""
		accept_event()
		_redraw()


func _click(at: Vector2, add: bool) -> void:
	var root := GnHost.edited_scene_root()
	var sel := GnHost.selection()
	# A moving-objects path is a line with nothing to click: it is picked by
	# its line, which is drawn over everything else.
	var node: Node = App.modules.paths.route_at(camera, at, root)
	if node == null:
		var hit := Picker.pick(camera, at, root)
		if hit.is_empty():
			if not add:
				sel.clear()
			return
		node = hit.node
		if hit.get("shape") is MeshInstance3D and int(hit.surface) >= 0:
			surface_clicked.emit.call_deferred(hit.shape, int(hit.surface))
	if add:
		if sel.contains(node):
			sel.remove_node(node)
		else:
			sel.add_node(node)
	else:
		GnHost.select(node)


func _box_select(rect: Rect2, add: bool) -> void:
	var root := GnHost.edited_scene_root()
	var inside := Picker.in_rect(camera, rect, root)
	var sel := GnHost.selection()
	if add:
		for n in inside:
			sel.add_node(n)
	else:
		sel.set_nodes(inside)


## Mouse position over the view, for tests and status.
func mouse_position() -> Vector2:
	return _mouse


## The point in the scene under a place on the screen (in screen pixels, as
## DisplayServer gives the mouse), or null when that is not over the view.
func point_at_screen(screen_point: Vector2i) -> Variant:
	if not is_instance_valid(_attached):
		return null
	var w := get_window()
	var canvas := Vector2(screen_point - w.position) / maxf(w.content_scale_factor, 0.01)
	var local := canvas - get_global_rect().position
	if not Rect2(Vector2.ZERO, size).has_point(local):
		return null
	var hit := Picker.pick(camera, local, _attached)
	if not hit.is_empty():
		return hit.position
	var at = Plane(Vector3.UP, 0.0).intersects_ray(camera.project_ray_origin(local), camera.project_ray_normal(local))
	return at


# ------------------------------------------------------------------ dropping
# A model dragged from the asset grid: it follows the mouse over the view as it
# would when placed by clicking, and lands where it is let go.
func _can_drop_data(at: Vector2, data: Variant) -> bool:
	_mouse = at
	if data is Dictionary and data.has("genesis_material") and is_instance_valid(_attached):
		# A material goes on the surface under the mouse, which is marked meanwhile.
		var under := Picker.pick(camera, at, _attached)
		_paint_on = under if under.get("shape") is MeshInstance3D and int(under.get("surface", -1)) >= 0 else {}
		_redraw()
		return not _paint_on.is_empty()
	if not (data is Dictionary and data.has("genesis_asset")) or not is_instance_valid(_attached):
		return false
	var a: Dictionary = data.genesis_asset
	var placer = App.modules.placer
	if not placer.active or placer.asset.get("path", "") != a.path:
		if not placer.start(a.path, a.category, a.label):
			return false
		placer.by_drag = true
	placer.hover(camera, at)
	_mouse = at
	_redraw()
	return true


func _drop_data(at: Vector2, data: Variant) -> void:
	if data is Dictionary and data.has("genesis_material"):
		if not _paint_on.is_empty():
			var s := GnMaterials.Surface.new()
			s.mesh = _paint_on.shape
			s.index = int(_paint_on.surface)
			GnMaterials.apply_preset(s, str(data.genesis_material))
			GnHost.select(_paint_on.node)
			surface_clicked.emit.call_deferred(s.mesh, s.index)
		_paint_on = {}
		_redraw()
		return
	var placer = App.modules.placer
	placer.hover(camera, at)
	placer.place_here()
	placer.stop()
	grab_focus()
	_redraw()


func _notification(what: int) -> void:
	# Let go somewhere else: nothing is placed.
	if what == NOTIFICATION_DRAG_END and not _paint_on.is_empty():
		_paint_on = {}
		_redraw()
	if what == NOTIFICATION_DRAG_END and App.modules and App.modules.placer.by_drag:
		App.modules.placer.stop()
		_redraw()


# ------------------------------------------------------------------ drawing
func _redraw() -> void:
	if is_instance_valid(_overlay):
		_overlay.queue_redraw()


func _draw_overlay() -> void:
	if not is_instance_valid(_attached):
		return
	var root := _attached
	for n in GnHost.selected_nodes():
		# (Not round what the view is inside of: the saved view it looks through, the room it is in.)
		if n is Node3D and root.is_ancestor_of(n) and not _is_eye(n):
			var box := bounds_of([n])
			if not box.has_point(camera.global_position):
				_draw_box(box, SELECTION_COLOUR)
	if not _paint_on.is_empty() and is_instance_valid(_paint_on.shape):
		_draw_box(bounds_of([_paint_on.shape]), P.BRAND)
		_pill(_mouse + Vector2(18, -16), "Put it on %s" % (_paint_on.node as Node).name, INK, 14)
	_draw_markers(root)
	App.modules.paths.draw(_overlay, camera, root)
	if not (GnHost.selected_nodes().size() == 1 and _is_eye(GnHost.selected_nodes()[0])):
		gizmo.draw(_overlay, camera)
	if _drag == "box":
		var r := Rect2(_press_at, _mouse - _press_at).abs()
		_overlay.draw_rect(r, Color(0.4, 0.65, 1.0, 0.15))
		_overlay.draw_rect(r, Color(0.4, 0.65, 1.0, 0.9), false, 1.0)
	var measure = App.modules.measure
	if measure.active:
		var line: Dictionary = measure.preview(camera)
		if not line.is_empty():
			_overlay.draw_line(line.from, line.to, Color(1.0, 0.85, 0.2), 2.0, true)
			_pill((line.from + line.to) * 0.5 + Vector2(10, -14), line.text, Color(1.0, 0.85, 0.2), 14)
	var brush = App.modules.brush
	if brush.active:
		var ring: PackedVector2Array = brush.outline(camera)
		if ring.size() > 1:
			_overlay.draw_polyline(ring, Color(1, 1, 1, 0.85), 2.0, true)
	_draw_axes()
	var tool_note: String = App.modules.placer.status() if App.modules.placer.active else App.modules.paths.status()
	if tool_note != "":
		# Wrapped to the view, on a dark card so it reads over any scene.
		var font := _overlay.get_theme_default_font()
		var room := maxf(_overlay.size.x - 48.0, 120.0)
		var box := font.get_multiline_string_size(tool_note, HORIZONTAL_ALIGNMENT_LEFT, room, 13)
		# (Under the tools that float along the top.)
		_overlay.draw_style_box(_card_style(), Rect2(Vector2(10, top_room), box + Vector2(24, 16)))
		_overlay.draw_multiline_string(font, Vector2(22, top_room + 8 + font.get_ascent(13)), tool_note, HORIZONTAL_ALIGNMENT_LEFT, room, 13, -1, INK)
	var s := gizmo.status()
	if s != "":
		_pill(_mouse + Vector2(18, -16), s, INK, 13)


static var _card: StyleBoxFlat


# The dark card notes are drawn on over the 3D view.
static func _card_style() -> StyleBoxFlat:
	if _card == null:
		_card = StyleBoxFlat.new()
		_card.bg_color = Color("#0d1117e6")
		_card.border_color = Color("#3b4756")
		_card.set_border_width_all(1)
		_card.set_corner_radius_all(8)
		_card.anti_aliasing = true
	return _card


# A short label on a small dark card, its baseline at `at`.
func _pill(at: Vector2, text: String, colour: Color, font_size: int) -> void:
	var font := _overlay.get_theme_default_font()
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var h := font.get_height(font_size)
	_overlay.draw_style_box(_card_style(), Rect2(at + Vector2(-8, -font.get_ascent(font_size) - 5), Vector2(w + 16, h + 10)))
	_overlay.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)


func _draw_box(box: AABB, colour: Color) -> void:
	if box.size == Vector3.ZERO:
		return
	var c: Array[Vector3] = []
	for i in 8:
		c.append(box.get_endpoint(i))
	for e in [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]:
		if camera.is_position_behind(c[e[0]]) or camera.is_position_behind(c[e[1]]):
			continue
		_overlay.draw_line(camera.unproject_position(c[e[0]]), camera.unproject_position(c[e[1]]), colour, 1.5, true)


# Whether `n` is the saved view the 3D view is looking through just now.
func _is_eye(n: Node) -> bool:
	return n is Camera3D and (n as Camera3D).global_position.distance_to(camera.global_position) < 0.05


# Cameras, lights and empty groups have no surface to click; they get a marker.
func _draw_markers(root: Node) -> void:
	for n in root.find_children("*", "Node3D", true, false):
		if not (n is Camera3D or n is Light3D or Picker._is_empty_group(n)) or not n.is_visible_in_tree():
			continue
		# (Not the lamps inside a set piece: the piece itself can be seen and picked.)
		if n is DirectionalLight3D or camera.is_position_behind(n.global_position) or _is_eye(n) or not Picker.is_user_level(n, root):
			continue
		var p := camera.unproject_position(n.global_position)
		var col := SELECTION_COLOUR if GnHost.selection().contains(n) else Color(0.85, 0.9, 1.0, 0.8)
		if n is Camera3D:
			_overlay.draw_rect(Rect2(p - Vector2(7, 5), Vector2(14, 10)), col, false, 1.5)
			var ahead := camera.unproject_position(n.global_position - n.global_basis.z * 1.5)
			_overlay.draw_line(p, ahead, col, 1.5, true)
		elif n is Light3D:
			_overlay.draw_arc(p, 6.0, 0.0, TAU, 16, col, 1.5, true)
			for i in 8:
				var d := Vector2.from_angle(TAU * i / 8.0)
				_overlay.draw_line(p + d * 8.0, p + d * 11.0, col, 1.5)
		else:
			_overlay.draw_line(p - Vector2(6, 0), p + Vector2(6, 0), col, 1.5)
			_overlay.draw_line(p - Vector2(0, 6), p + Vector2(0, 6), col, 1.5)


# Which way is which, in the corner.
func _draw_axes() -> void:
	var origin := Vector2(46, _overlay.size.y - 46)
	var b := camera.global_basis.inverse()
	var labels := ["X", "Y", "Z"]
	for i in 3:
		var v: Vector3 = b * Vector3(1 if i == 0 else 0, 1 if i == 1 else 0, 1 if i == 2 else 0)
		var tip := origin + Vector2(v.x, -v.y) * 30.0
		_overlay.draw_line(origin, tip, TransformGizmo.AXIS_COLOURS[i], 2.0, true)
		_overlay.draw_string(_overlay.get_theme_default_font(), tip + Vector2(-4, 5), labels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, TransformGizmo.AXIS_COLOURS[i])


# A floor grid of the view, not the scene: a line every metre, a stronger one
# every ten, the X and Z axes in their colours. It fades with distance, and
# with how close the lines come to each other, so it never swims or glares.
const GRID_SHADER := """shader_type spatial;
render_mode unshaded, shadows_disabled, ambient_light_disabled, fog_disabled, depth_draw_never, cull_disabled;
uniform vec3 x_colour : source_color;
uniform vec3 z_colour : source_color;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float lines(vec2 p, float wide) {
	vec2 w = fwidth(p);
	vec2 d = abs(fract(p - 0.5) - 0.5) / max(w, vec2(1e-5));
	float far = clamp(1.0 - max(w.x, w.y) * 2.0, 0.0, 1.0);
	return clamp(wide + 0.5 - min(d.x, d.y), 0.0, 1.0) * far;
}
void fragment() {
	float ones = lines(at.xz, 0.5) * 0.16;
	float tens = lines(at.xz / 10.0, 0.7) * 0.30;
	vec2 w = fwidth(at.xz);
	float on_x = clamp(1.4 - abs(at.z) / max(w.y, 1e-5), 0.0, 1.0);
	float on_z = clamp(1.4 - abs(at.x) / max(w.x, 1e-5), 0.0, 1.0);
	vec3 c = mix(vec3(0.72), x_colour, on_x);
	c = mix(c, z_colour, on_z);
	float a = max(max(ones, tens), max(on_x, on_z) * 0.55);
	float away = length(at.xz - CAMERA_POSITION_WORLD.xz);
	ALBEDO = c;
	ALPHA = a * (1.0 - smoothstep(25.0, 90.0, away));
}
"""


static func _make_grid() -> MeshInstance3D:
	var shader := Shader.new()
	shader.code = GRID_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("x_colour", TransformGizmo.AXIS_COLOURS[0])
	mat.set_shader_parameter("z_colour", TransformGizmo.AXIS_COLOURS[2])
	var plane := PlaneMesh.new()
	plane.size = Vector2(400, 400)
	plane.material = mat
	var mi := MeshInstance3D.new()
	mi.name = "Grid"
	mi.mesh = plane
	mi.position.y = 0.012
	mi.visible = false
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# On the view-only layer, so renders leave it out.
	mi.layers = 1 << (GnHost.VIEW_ONLY_LAYER - 1)
	return mi
