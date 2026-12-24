extends Node

# Small pictures of saved views, drawn from the open scene by one small
# off-screen view, one after another, and kept until the scene changes.

const GnHost := preload("res://addons/genesis/core/gn_host.gd")
const GnLook := preload("res://addons/genesis/core/gn_look.gd")

const SIZE := Vector2i(320, 180)
## Frames for a picture to settle before it is taken.
const FRAMES := 4

var _made := {}                    # camera's instance id -> {"texture", "mark"}
var _waiting: Array = []           # [camera, TextureRect that wants it]
var _vp: SubViewport
var _cam: Camera3D
var _busy := false


func _init() -> void:
	name = "ViewPictures"


func _ready() -> void:
	_vp = SubViewport.new()
	_vp.size = SIZE
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_cam = Camera3D.new()
	_cam.set_cull_mask_value(GnHost.VIEW_ONLY_LAYER, false)
	_vp.add_child(_cam)
	add_child(_vp)


## Forgets every picture (another scene is open).
func forget() -> void:
	_made.clear()
	_waiting.clear()


## The picture of `cam` made last, however old, or null.
func get_picture(cam: Camera3D) -> Texture2D:
	var had: Dictionary = _made.get(cam.get_instance_id(), {})
	return had.get("texture")


## A picture kept from elsewhere (the start page's picture of a project is its first view).
func newest() -> Texture2D:
	for id in _made:
		return _made[id].texture
	return null


## Draws `cam` when its picture is missing or out of date, and puts it in `into`.
func want(cam: Camera3D, into: TextureRect) -> void:
	var had: Dictionary = _made.get(cam.get_instance_id(), {})
	if had.get("mark") == _mark(cam) or DisplayServer.get_name() == "headless":
		return
	_waiting.append([cam, into])
	if not _busy:
		_work()


# What a picture was made of: where the camera stands, its lens, and how often the scene had changed.
func _mark(cam: Camera3D) -> String:
	return "%s %s %s %d" % [cam.global_transform, cam.fov, GnLook.get_look(cam).get("two_point"), GnHost.undo_redo().steps_done()]


func _work() -> void:
	_busy = true
	while not _waiting.is_empty():
		var job: Array = _waiting.pop_front()
		var cam: Variant = job[0]
		if not is_instance_valid(cam) or not (cam as Node).is_inside_tree():
			continue
		var id: int = cam.get_instance_id()
		var mark := _mark(cam)
		if _made.get(id, {}).get("mark") != mark:
			var view := GnHost.viewport_3d()
			if view == null:
				break
			_vp.world_3d = view.find_world_3d()
			GnLook.apply_lens(_cam, cam, GnLook.get_look(cam))
			_cam.make_current()
			_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			for i in FRAMES:
				await get_tree().process_frame
				if not is_inside_tree():
					return
			var img := _vp.get_texture().get_image()
			_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			if img and not img.is_empty() and is_instance_valid(cam):
				_made[id] = {"texture": ImageTexture.create_from_image(img), "mark": mark}
		if is_instance_valid(job[1]) and _made.has(id):
			(job[1] as TextureRect).texture = _made[id].texture
	_vp.world_3d = null
	_busy = false
