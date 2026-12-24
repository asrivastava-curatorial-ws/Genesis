extends Node

# Keeps the graphics card's memory free for the scene: the pictures of the
# models in it lie there as plain colours, 22 MB for each at 2K, until this
# has made them a quarter of that (gn_press.gd). It works while the scene is
# open, one picture at a time, on a thread of its own; what is drawn is the
# same, and neither the project nor its models are changed: only what the
# card holds. Without a graphics card it does nothing.

const App := preload("res://app/core/app.gd")
const GnPress := preload("res://addons/genesis/core/gn_press.gd")
const GnHost := preload("res://addons/genesis/core/gn_host.gd")

## Pictures smaller than this are not worth it.
const LEAST := 256
## The slots of a material that hold a picture.
const SLOTS := [BaseMaterial3D.TEXTURE_ALBEDO, BaseMaterial3D.TEXTURE_METALLIC, BaseMaterial3D.TEXTURE_ROUGHNESS, BaseMaterial3D.TEXTURE_EMISSION,
	BaseMaterial3D.TEXTURE_NORMAL, BaseMaterial3D.TEXTURE_AMBIENT_OCCLUSION, BaseMaterial3D.TEXTURE_DETAIL_ALBEDO, BaseMaterial3D.TEXTURE_CLEARCOAT]

## How many pictures have been made small in this run, and how much memory that gave back.
var pictures := 0
var megabytes := 0.0

var _seen := {}                    # a texture's id -> true
var _queue: Array = []             # the textures to do (weak)
var _look := 0.0                   # seconds until the scene is looked through again
var _thread: Thread
var _go := Semaphore.new()
var _lock := Mutex.new()
var _in: Array = []                # what the thread has to do: [id, image]
var _out: Array = []               # what it has done: [id, image, the bytes it was]
var _busy := false
var _stop := false


func _init() -> void:
	name = "Press"


func _ready() -> void:
	if not GnPress.wanted():
		set_process(false)
		return
	App.scenes.opened.connect(func(_r): _look = 1.5)
	App.scenes.closed.connect(_forget)
	GnHost.undo_redo().changed.connect(func(): if _look <= 0.0: _look = 1.5)
	_thread = Thread.new()
	_thread.start(_work)


func _exit_tree() -> void:
	if _thread:
		_stop = true
		_go.post()
		_thread.wait_to_finish()
		_thread = null


func is_done() -> bool:
	return _look <= 0.0 and _queue.is_empty() and not _busy


func _forget() -> void:
	_queue.clear()
	_seen.clear()
	_look = 0.0


func _process(delta: float) -> void:
	if _look > 0.0:
		_look -= delta
		if _look <= 0.0:
			_gather()
	_lock.lock()
	var done: Array = _out
	_out = []
	_lock.unlock()
	for d in done:
		_busy = false
		var tex := instance_from_id(d[0]) as Texture2D
		var img: Image = d[1]
		if tex and img and img.is_compressed():
			var before: int = d[2]
			RenderingServer.texture_replace(tex.get_rid(), RenderingServer.texture_2d_create(img))
			pictures += 1
			megabytes += maxf(before - img.get_data_size(), 0) / 1048576.0
	if _busy or _queue.is_empty() or not App.scenes.has_scene():
		return
	# (Not while something is being dragged: reading a picture back from the card takes it a moment.)
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		return
	var t := (_queue.pop_front() as WeakRef).get_ref() as Texture2D
	if t == null:
		return
	var img := t.get_image()
	if img == null or img.is_empty() or img.is_compressed():
		return
	_busy = true
	_lock.lock()
	_in.append([t.get_instance_id(), img])
	_lock.unlock()
	_go.post()


# On its own thread, with the card's compressor that belongs to it.
func _work() -> void:
	var press: GnPress = GnPress.new()
	while true:
		_go.wait()
		if _stop:
			break
		_lock.lock()
		var job: Array = _in.pop_front() if not _in.is_empty() else []
		_lock.unlock()
		if job.is_empty():
			continue
		var img: Image = job[1]
		# (On the card, three colours take the room of four.)
		var size := img.get_width() * img.get_height() * 4 * (4.0 / 3.0 if img.has_mipmaps() else 1.0)
		var small := press.squeeze(img)
		_lock.lock()
		_out.append([job[0], small, int(size)])
		_lock.unlock()
	press = null


# Every picture the scene's materials use and that is not small yet.
func _gather() -> void:
	var root: Node = App.scenes.root
	if root == null:
		return
	var materials := {}
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = null
		if n is MeshInstance3D:
			mesh = n.mesh
			if mesh:
				for i in mesh.get_surface_count():
					materials[n.get_active_material(i)] = true
		elif n is MultiMeshInstance3D and n.multimesh:
			mesh = n.multimesh.mesh
			if mesh:
				for i in mesh.get_surface_count():
					materials[mesh.surface_get_material(i)] = true
		if n.material_override:
			materials[n.material_override] = true
		if n.material_overlay:
			materials[n.material_overlay] = true
	for m in materials:
		if not m is BaseMaterial3D:
			continue
		for slot in SLOTS:
			var tex := (m as BaseMaterial3D).get_texture(slot)
			if tex == null or _seen.has(tex.get_instance_id()):
				continue
			# (A picture that lives inside the scene's own file would be saved as it is on the card: left alone.)
			if not (tex is PortableCompressedTexture2D or tex is ImageTexture and tex.resource_path != "" and not tex.resource_path.contains("::")):
				continue
			_seen[tex.get_instance_id()] = true
			if tex.get_width() >= LEAST and tex.get_height() >= LEAST:
				_queue.append(weakref(tex))
