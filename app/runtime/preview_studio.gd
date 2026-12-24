extends Node

# Small pictures of models, set pieces and materials, for the tray. The Godot
# editor drew these; here a tiny studio (a camera, three lights and a sky that
# only reflections see, in a world of its own) draws them on request, on
# nothing, so they sit on any palette, and keeps each picture on disk so it is
# drawn once, not every time the program starts.
#
# Without a graphics card (headless runs) there is nothing to draw with, and
# every request answers "no picture"; the browsers show names instead.

const GnPaths := preload("res://addons/genesis/core/gn_paths.gd")

var _vp: SubViewport
var _cam: Camera3D
var _subject: Node3D
var _sphere: MeshInstance3D


func _init() -> void:
	name = "PreviewStudio"


func _ready() -> void:
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.msaa_3d = Viewport.MSAA_4X
	# A thumbnail is small: at the usual level of detail a tree's canopy is
	# simplified away. Always the full model.
	_vp.mesh_lod_threshold = 0.0
	add_child(_vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	var sky := Sky.new()
	var room := ProceduralSkyMaterial.new()
	room.sky_top_color = Color(0.95, 0.97, 1.0)
	room.sky_horizon_color = Color(0.62, 0.66, 0.72)
	room.ground_horizon_color = Color(0.42, 0.44, 0.48)
	room.ground_bottom_color = Color(0.12, 0.12, 0.14)
	room.sun_angle_max = 0.0
	sky.sky_material = room
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = 1.0
	e.ambient_light_energy = 0.75
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 1.6
	env.environment = e
	_vp.add_child(env)
	# A warm main light from the front left, a cool one from the other side, and one from behind for the edge.
	for l in [[Vector3(-38, 38, 0), 1.25, Color(1.0, 0.96, 0.9)], [Vector3(-12, -65, 0), 0.4, Color(0.82, 0.9, 1.0)], [Vector3(-30, -165, 0), 0.7, Color.WHITE]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = l[0]
		light.light_energy = l[1]
		light.light_color = l[2]
		_vp.add_child(light)
	_cam = Camera3D.new()
	_cam.fov = 30.0
	_vp.add_child(_cam)
	_subject = Node3D.new()
	_vp.add_child(_subject)
	_sphere = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radial_segments = 48
	s.rings = 24
	_sphere.mesh = s


func _exit_tree() -> void:
	# The sphere is only in the studio while it poses; free it either way.
	if is_instance_valid(_sphere) and _sphere.get_parent() == null:
		_sphere.free()


static func can_draw() -> bool:
	return DisplayServer.get_name() != "headless"


## Goes up when the studio changes, so older pictures are drawn again.
const LOOK := 3


func _cache_file(key: String, size: int) -> String:
	return GnPaths.cache_dir("thumbs").path_join("%s_%d.png" % [("%d:%s" % [LOOK, key]).md5_text(), size])


func _cached(key: String, size: int) -> Texture2D:
	var f := _cache_file(key, size)
	if FileAccess.file_exists(f):
		var img := Image.load_from_file(f)
		if img and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


# One picture at a time: they share the studio.
var _busy := false


func _begin() -> void:
	while _busy:
		await get_tree().process_frame
	_busy = true


func _draw_now(size: int) -> Image:
	_vp.size = Vector2i(size, size)
	# Drawn with the program's own frames: what was just put in the studio is
	# only there once a frame has gone by, and a material seen for the first
	# time may need another while its shader is made.
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	# The program's frames, counted by the scene tree rather than the renderer:
	# a picture still waiting when the program closes is then let go with the
	# tree, instead of holding the model it was drawing (and the program's
	# undo history, through the callers waiting on it) past the end. A frame
	# is drawn after its process step, so one more step than frames.
	for i in FRAMES + 1:
		await get_tree().process_frame
	var img := _vp.get_texture().get_image()
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	return img


const FRAMES := 3


# Only the backdrop: nothing was drawn (yet). Not kept, so it is tried again.
static func _blank(img: Image) -> bool:
	if img == null or img.is_empty():
		return true
	var first := img.get_pixel(0, 0)
	for y in range(2, img.get_height(), maxi(img.get_height() / 12, 1)):
		for x in range(2, img.get_width(), maxi(img.get_width() / 12, 1)):
			if not img.get_pixel(x, y).is_equal_approx(first):
				return false
	return true


func _frame(box: AABB) -> void:
	var c := box.get_center()
	var r := maxf(box.size.length() * 0.5, 0.01)
	var d := r / sin(deg_to_rad(_cam.fov) * 0.5) * 1.05
	_cam.position = c + Vector3(1.0, 0.75, 1.3).normalized() * d
	_cam.near = d * 0.02
	_cam.far = d * 4.0
	_cam.look_at(c)


## A picture of a whole model (a tree with its leaves, a person with their
## clothes), `size` pixels square, or null.
func model(path: String, size: int) -> Texture2D:
	if not can_draw() or not ResourceLoader.exists(path):
		return null
	var key := "model:%s" % path
	var hit := _cached(key, size)
	if hit:
		return hit
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	# Made only once it is this picture's turn: a model made while waiting
	# would be left over if the program closed in the meantime.
	await _begin()
	var inst := packed.instantiate() as Node3D
	if inst == null:
		_busy = false
		return null
	return await _pose(inst, key, size)


## A picture of something made in the program (an LED wall, a plinth): `make`
## makes it, `key` names it on the disk.
func piece(key: String, make: Callable, size: int) -> Texture2D:
	if not can_draw():
		return null
	key = "piece:" + key
	var hit := _cached(key, size)
	if hit:
		return hit
	await _begin()
	var inst := make.call() as Node3D
	if inst == null:
		_busy = false
		return null
	return await _pose(inst, key, size)


# Puts `inst` in the studio, draws it and lets it go. (The studio is taken already.)
func _pose(inst: Node3D, key: String, size: int) -> Texture2D:
	_subject.add_child(inst)
	# Pieces build themselves a moment after they come in.
	await get_tree().process_frame
	await get_tree().process_frame
	var box := AABB()
	var first := true
	for g in inst.find_children("*", "GeometryInstance3D", true, false) + ([inst] if inst is GeometryInstance3D else []):
		var vi := g as GeometryInstance3D
		var b: AABB = vi.global_transform * vi.get_aabb()
		if b.size == Vector3.ZERO:
			continue
		box = b if first else box.merge(b)
		first = false
	if first:
		_subject.remove_child(inst)
		inst.free()
		_busy = false
		return null
	_frame(box)
	var img := await _draw_now(size)
	_subject.remove_child(inst)
	inst.free()
	_busy = false
	if _blank(img):
		return null
	img.save_png(_cache_file(key, size))
	return ImageTexture.create_from_image(img)


## Pictures of meshes, `size` pixels square, one per mesh (null where it failed).
func meshes(list: Array, size: int) -> Array:
	var out: Array = []
	for mesh in list:
		out.append(await _mesh_picture(mesh, size) if mesh is Mesh else null)
	return out


func _mesh_picture(mesh: Mesh, size: int) -> Texture2D:
	if not can_draw():
		return null
	var key := "mesh:%s:%d" % [mesh.resource_path, mesh.get_surface_count()] if mesh.resource_path != "" else ""
	if key != "":
		var hit := _cached(key, size)
		if hit:
			return hit
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	await _begin()
	_subject.add_child(mi)
	_frame(mesh.get_aabb())
	var img := await _draw_now(size)
	_subject.remove_child(mi)
	mi.free()
	_busy = false
	if _blank(img):
		return null
	if key != "":
		img.save_png(_cache_file(key, size))
	return ImageTexture.create_from_image(img)


## A material on a sphere, answered the way the editor's previewer answers:
## receiver.method(path, picture, small picture, userdata).
func material(path: String, receiver: Object, method: StringName, userdata: Variant, size := 128) -> void:
	var tex: Texture2D = null
	if can_draw() and ResourceLoader.exists(path):
		var key := "mat:%s" % path
		tex = _cached(key, size)
		if tex == null:
			var mat := load(path) as Material
			if mat:
				await _begin()
				_sphere.material_override = mat
				_subject.add_child(_sphere)
				_frame(_sphere.mesh.get_aabb().grow(-0.18))   # (a ball, not a box: it nearly fills the picture)
				var img := await _draw_now(size)
				_subject.remove_child(_sphere)
				_busy = false
				if not _blank(img):
					img.save_png(_cache_file(key, size))
					tex = ImageTexture.create_from_image(img)
	if is_instance_valid(receiver):
		receiver.call_deferred(method, path, tex, tex, userdata)
