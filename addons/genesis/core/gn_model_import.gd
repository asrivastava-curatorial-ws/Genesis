@tool
extends RefCounted

# Bringing a model into a project without the Godot editor.
#
# The editor imports a model once and keeps the result in its hidden .godot
# folder; a standalone program has no such importer. So here a model file is
# read with the engine's own runtime readers, turned into a Godot scene (.scn)
# with its textures packed inside, and saved in the project's assets folder.
# That scene is what the project uses from then on: it opens without the
# original file, on any computer.
#
#   .glb / .gltf   the engine's glTF reader (a .gltf may have .bin and image
#                  files beside it; they are found there)
#   .fbx           the engine's FBX reader (ufbx)
#   .obj           read here: geometry, normals, texture coordinates, groups,
#                  and the colours and pictures of its .mtl
#   .blend         Blender, run in the background, writes a .glb first
#   .usd .usda .usdc .usdz, .abc, .ply, .stl
#                  the built-in Blender engine reads them and writes a .glb
#   .ifc           buildings from Revit, Archicad, Allplan...: the built-in
#                  engine with IfcOpenShell; every element its own object,
#                  under its storey, in the model's colours
#   .dae .3ds and the other formats Assimp reads: the built-in engine with Assimp
#
# Options: a uniform scale (centimetre models are common) and which way is up.

const GnPaths := preload("res://addons/genesis/core/gn_paths.gd")
const GnHost := preload("res://addons/genesis/core/gn_host.gd")

const EXTENSIONS := ["glb", "gltf", "fbx", "obj", "blend", "ifc", "usd", "usda", "usdc", "usdz", "dae", "3ds",
	"stl", "ply", "abc", "3mf", "lwo", "ase", "x", "off", "ac", "ms3d"]
## Read by the built-in engine (oriel_convert.py), which writes a .glb.
const ENGINE_EXTENSIONS := ["ifc", "usd", "usda", "usdc", "usdz", "dae", "3ds", "stl", "ply", "abc", "3mf", "lwo",
	"ase", "x", "off", "ac", "ms3d"]
## The formats for a message, the common ones first.
const EXTENSIONS_TEXT := "GLB, glTF, FBX, OBJ, IFC, USD, Collada (DAE), 3DS, STL, PLY, Alembic or .blend"
const OPTIONS_META := &"gn_import_options"
## `grows`: it is a plant, whose leaves let light through. `longest`: how long
## its longest side is, in metres, where its source says so (0: it does not).
const DEFAULT_OPTIONS := {"scale": 1.0, "up": "y", "name": "", "grows": false, "longest": 0.0}


## Turns `source` into a scene in `dest_dir`. Returns {"path": the .scn,
## "error": ""} or {"path": "", "error": a sentence for the user}.
static func convert_file(source: String, dest_dir: String, options := {}) -> Dictionary:
	var opts := DEFAULT_OPTIONS.duplicate()
	opts.merge(options, true)
	var r := _open(source, opts)
	if r.error != "":
		return _fail(r.error)
	return _save(r.node, str(opts.name) if str(opts.name) != "" else source.get_file().get_basename(), dest_dir, opts)


## The same for a file that may hold several versions of one thing lying side
## by side (five ferns, a bin both new and rusty): each becomes a model of its
## own, standing where it grows. Returns {"models": [{"path", "version"}, ...],
## "error"}; `version` is "" for the only or plain one, else "A", "B"... or "aged".
static func convert_each(source: String, dest_dir: String, options := {}) -> Dictionary:
	var opts := DEFAULT_OPTIONS.duplicate()
	opts.merge(options, true)
	var r := _open(source, opts)
	if r.error != "":
		return {"models": [], "error": r.error}
	var base: String = str(opts.name) if str(opts.name) != "" else source.get_file().get_basename()
	var out: Array = []
	var each := versions(r.node)
	if each.is_empty():
		each = [["", r.node]]
	else:
		(r.node as Node).free()
	var error := ""
	for v in each:
		if error != "":
			(v[1] as Node).free()
			continue
		var word := str(v[0])
		var saved := _save(v[1], base if word == "" else "%s_%s" % [base, word.to_lower()], dest_dir, opts)
		error = saved.error
		if error == "":
			out.append({"path": saved.path, "version": word, "held": saved.held})
	return {"models": out, "error": error}


static func _open(source: String, opts: Dictionary) -> Dictionary:
	var ext := source.get_extension().to_lower()
	if not ext in EXTENSIONS:
		return _unread("Oriel can bring in %s files." % EXTENSIONS_TEXT)
	if not FileAccess.file_exists(source):
		return _unread("%s does not exist." % source)
	var root: Node3D
	var err := ""
	match ext:
		"glb", "gltf":
			var r := _read_gltf(source, GLTFDocument.new(), GLTFState.new())
			root = r.node
			err = r.error
		"fbx":
			if not ClassDB.class_exists("FBXDocument"):
				return _unread("This build of Oriel cannot read FBX files. Export the model as GLB instead.")
			var r := _read_gltf(source, ClassDB.instantiate("FBXDocument"), ClassDB.instantiate("FBXState"))
			root = r.node
			err = r.error
		"obj":
			var r := read_obj(source)
			root = r.node
			err = r.error
		"blend":
			var glb := blend_to_glb(source)
			if glb.error != "":
				return _unread(glb.error)
			var r := _read_gltf(glb.path, GLTFDocument.new(), GLTFState.new())
			root = r.node
			err = r.error
			DirAccess.remove_absolute(glb.path)
		_:
			# Everything else goes through the built-in engine. STL and PLY
			# are stood up there (they do not say which way is up).
			var glb := engine_to_glb(source, str(opts.up))
			if glb.error != "":
				return _unread(glb.error)
			var r := _read_gltf(glb.path, GLTFDocument.new(), GLTFState.new())
			root = r.node
			err = r.error
			DirAccess.remove_absolute(glb.path)
	if err != "" or root == null:
		return _unread(err if err != "" else "%s could not be read." % source.get_file())
	# Some files are ten or a hundred times too large or small (made in
	# another unit): put right when the source says how large the thing is.
	var said := float(opts.get("longest", 0.0))
	if said > 0.0:
		var is_so := _box_of_all(root).get_longest_axis_size()
		if is_so > 0.0 and (said / is_so > 5.0 or said / is_so < 0.2):
			var by := Transform3D(Basis.from_scale(Vector3.ONE * (said / is_so)), Vector3.ZERO)
			for part: Node in ([root] if root is VisualInstance3D else root.get_children()):
				if part is Node3D:
					part.transform = by * part.transform
	# A file of one thing that is itself sized or turned: in a node of its own,
	# so that what is put in a scene has the size 1, and changing that is safe.
	if not root.transform.is_equal_approx(Transform3D.IDENTITY):
		var holder := Node3D.new()
		holder.name = root.name
		holder.add_child(root)
		root = holder
	# A file that says which way is up (IFC, USD, Collada, a .blend) or was
	# stood up by the engine (STL, PLY) is not turned again.
	var turned := opts.duplicate()
	if ext in ENGINE_EXTENSIONS or ext == "blend":
		turned["up"] = "y"
	_apply_options(root, turned)
	return {"node": root, "error": ""}


# Saves a model that was read as the scene `base` in `dest_dir`, and lets it go.
static func _save(root: Node3D, base: String, dest_dir: String, opts: Dictionary) -> Dictionary:
	root.set_meta(OPTIONS_META, opts)
	root.name = base.validate_node_name().to_pascal_case() if base.validate_node_name() != "" else "Model"
	_cut_out_leaves(root, bool(opts.get("grows", false)))
	_pack_textures(root)
	# Heavy meshes get lighter versions of themselves for when they are small on the screen.
	load("res://addons/genesis/core/gn_big.gd").add_lods(root)
	var held: Array = _materials_of(root)
	for n in root.find_children("*", "", true, false):
		n.owner = root
	var packed := PackedScene.new()
	var pack_err := packed.pack(root)
	root.free()
	if pack_err != OK:
		return _fail("The model could not be prepared for saving (error %d)." % pack_err)
	DirAccess.make_dir_recursive_absolute(dest_dir)
	var dest := dest_dir.path_join(base.validate_filename() + ".scn")
	var save_err := ResourceSaver.save(packed, dest, ResourceSaver.FLAG_COMPRESS)
	if save_err != OK:
		return _fail("Could not write %s (error %d)." % [dest.get_file(), save_err])
	# "held": its materials, for whoever had this done on a thread of its own to let go on the program's (see gn_online.gd).
	return {"path": dest, "error": "", "held": held}


static func _materials_of(root: Node) -> Array:
	var out := {}
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false) + ([root] if root is MeshInstance3D else []):
		for i in mi.mesh.get_surface_count() if mi.mesh else 0:
			for m in [mi.mesh.surface_get_material(i), mi.get_surface_override_material(i)]:
				if m != null:
					out[m] = true
	return out.keys()


static func _fail(text: String) -> Dictionary:
	return {"path": "", "error": text}


static func _unread(text: String) -> Dictionary:
	return {"node": null, "error": text}


## Words that tell another version of a thing from the plain one beside it.
const WORN := ["rusted", "rusty", "rust", "aged", "damaged", "dirty", "graffiti"]
## Parts of one thing, however their names end.
const PARTS := "(?i)(door|drawer|panel|wheel|leg|hinge|handle|lid|shelf|part|piece|book|button|knob|blade|hand)s?[0-9_]*(_[a-z])?$"


## The versions of one thing that a file shows side by side, each on a node of
## its own with its foot (or where it is held) at the middle: [[word, Node3D],
## ...], or [] when the file is one thing. Taken for versions only when every
## top part's name ends the way they do ("..._a", "..._02", or the same names
## again with "rusted" in them) and they stand apart. The parts are moved
## out of `root` when there are any.
static func versions(root: Node3D) -> Array:
	var tops: Array = root.get_children().filter(func(n): return n is Node3D)
	if tops.size() < 2 or tops.size() > 60:
		return []
	# The plain one and the worn one.
	for word in WORN:
		var worn := tops.filter(func(n): return ("_" + str(n.name).to_lower() + "_").contains("_%s_" % word))
		if worn.is_empty() or worn.size() * 3 < tops.size() or worn.size() == tops.size():
			continue
		var plain := tops.filter(func(n): return not n in worn)
		if _apart(_box_of(root, plain), _box_of(root, worn)):
			return [["", _own_root(root, plain)], [word, _own_root(root, worn)]]
	# One letter or number each.
	var ending := RegEx.create_from_string("(?i)_([a-z]|[0-9]{2})(_LOD0)?$")
	var part := RegEx.create_from_string(PARTS)
	var spots := {}
	for n: Node3D in tops:
		var called := str(n.name).trim_suffix("_LOD0")
		if ending.search(called) == null or part.search(called) != null:
			return []
		spots[Vector2i(roundi(n.position.x * 20.0), roundi(n.position.z * 20.0))] = true
	# What stands on the same spot is one of them (a trunk and its leaves);
	# where all are drawn from one spot, what overlaps is.
	var piles: Array = []
	for n: Node3D in tops:
		var mine := [n]
		var box := _box_of(root, mine)
		for i in range(piles.size() - 1, -1, -1):
			var near: Vector3 = (piles[i][0][0] as Node3D).position - n.position
			var same := Vector2(near.x, near.z).length() < 0.05 if spots.size() > 1 else not _apart(piles[i][1], box)
			if same:
				mine.append_array(piles[i][0])
				box = box.merge(piles[i][1])
				piles.remove_at(i)
		piles.append([mine, box])
	if piles.size() < 2 or piles.size() > 12:
		return []
	for i in piles.size():
		for j in i:
			if not _apart(piles[i][1], piles[j][1], 0.4):
				return []
	piles.sort_custom(func(a, b): return _least_name(a[0]) < _least_name(b[0]))
	var out: Array = []
	for i in piles.size():
		out.append([char(65 + i), _own_root(root, piles[i][0])])
	return out


static func _least_name(nodes: Array) -> String:
	var names := nodes.map(func(n): return str(n.name))
	names.sort()
	return names[0]


# The box round some of `root`'s children, in `root`'s own space.
static func _box_of(root: Node3D, nodes: Array) -> AABB:
	var box := AABB()
	var first := true
	for n: Node3D in nodes:
		var parts: Array = n.find_children("*", "VisualInstance3D", true, false)
		if n is VisualInstance3D:
			parts.append(n)
		for v: VisualInstance3D in parts:
			var t := v.transform
			var up: Node = v
			while up != n:
				up = up.get_parent()
				t = (up as Node3D).transform * t
			var b := t * v.get_aabb()
			box = b if first else box.merge(b)
			first = false
	return box


static func _box_of_all(root: Node3D) -> AABB:
	var holder := Node3D.new()
	holder.add_child(root)
	var box := _box_of(holder, [root])
	holder.remove_child(root)
	holder.free()
	return box


# Whether two things stand clear of each other on the ground (their edges may
# reach over a little, as leaves do: `share` of the smaller one).
static func _apart(a: AABB, b: AABB, share := 0.12) -> bool:
	for axis in [0, 2]:
		var over := minf(a.end[axis], b.end[axis]) - maxf(a.position[axis], b.position[axis])
		if over < share * minf(a.size[axis], b.size[axis]):
			return true
	return false


# A node of their own for some of `root`'s children, which stand at its middle.
static func _own_root(root: Node3D, nodes: Array) -> Node3D:
	var own := Node3D.new()
	own.transform = root.transform
	var box := _box_of(root, nodes)
	# Where it was made to stand, when that is under it; else the middle of it.
	var foot := (nodes[0] as Node3D).position
	if nodes.size() > 1 and nodes.any(func(n): return Vector2(n.position.x, n.position.z).distance_to(Vector2(foot.x, foot.z)) > 0.02):
		foot = box.get_center()
	elif foot.x < box.position.x or foot.x > box.end.x or foot.z < box.position.z or foot.z > box.end.z:
		foot = box.get_center()
	for n: Node3D in nodes:
		n.owner = null
		root.remove_child(n)
		own.add_child(n)
		n.position -= Vector3(foot.x, 0.0, foot.z)
	return own


# Leaves and blades of grass are pictures cut out along their edge. Some files
# call that "see-through", which is drawn without depth: leaves show through
# each other and throw no shadow. A picture that is nearly all either there or
# not there is cut out instead; glass is not such a picture.
# Light comes through a leaf from behind: that is what makes a crown glow
# against the sun rather than stand black before it.
static func _cut_out_leaves(root: Node, grows: bool) -> void:
	var done := {}
	var shapes: Array = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		shapes.append(root)
	for mi: MeshInstance3D in shapes:
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if mat == null or done.has(mat.get_instance_id()):
				continue
			done[mat.get_instance_id()] = true
			if mat.transparency in [BaseMaterial3D.TRANSPARENCY_ALPHA, BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS] \
					and mat.albedo_color.a > 0.99 and _is_cut_out(mat.albedo_texture):
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mat.alpha_scissor_threshold = 0.5
			if grows and mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR and not mat.backlight_enabled:
				mat.backlight_enabled = true
				mat.backlight = LEAF_LIGHT


## How much light, and of what colour, comes through a leaf (its own colour is multiplied in).
const LEAF_LIGHT := Color(0.45, 0.48, 0.28)


# The smaller copies of a cut-out picture, kept as full as the picture itself.
# Averaged down, thin leaves fade below the line where the cut is made, and a
# tree seen from a distance would lose them: a bare tree in full summer.
static func _keep_outline(img: Image) -> Image:
	if img.get_format() != Image.FORMAT_RGBA8 or not img.has_mipmaps():
		return img
	var data := img.get_data()
	var first := img.get_width() * img.get_height()
	var there := 0
	for i in range(3, first * 4, 4 * 7):      # (a sample of it is enough)
		if data[i] >= 128:
			there += 1
	var share := float(there) / maxf(ceilf(first / 7.0), 1.0)
	if share <= 0.0 or share >= 0.999:
		return img
	for level in range(1, img.get_mipmap_count() + 1):
		var from := img.get_mipmap_offset(level)
		var to := img.get_mipmap_offset(level + 1) if level < img.get_mipmap_count() else data.size()
		var bins := PackedInt32Array()
		bins.resize(256)
		for i in range(from + 3, to, 4):
			bins[data[i]] += 1
		# The value that as many dots of this copy reach as reach the cut in the whole picture.
		var want := share * (to - from) / 4.0
		var sum := 0.0
		var at := 255
		while at > 1:
			sum += bins[at]
			if sum >= want:
				break
			at -= 1
		if at >= 128:
			continue
		var more := 128.0 / at
		var out := PackedByteArray()
		out.resize(256)
		for v in 256:
			out[v] = mini(roundi(v * more), 255)
		for i in range(from + 3, to, 4):
			data[i] = out[data[i]]
	return Image.create_from_data(img.get_width(), img.get_height(), true, Image.FORMAT_RGBA8, data)


static func _is_cut_out(tex: Texture2D) -> bool:
	var img := tex.get_image() if tex else null
	if img == null or img.is_empty() or img.detect_alpha() == Image.ALPHA_NONE:
		return false
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.resize(mini(img.get_width(), 160), mini(img.get_height(), 160), Image.INTERPOLATE_NEAREST)
	img.convert(Image.FORMAT_RGBA8)
	var data := img.get_data()
	var none := 0
	var between := 0
	var all := data.size() / 4
	for i in range(3, data.size(), 4):
		if data[i] < 26:
			none += 1
		elif data[i] < 230:
			between += 1
	return none > all * 0.05 and none < all * 0.98 and between < all * 0.15


static func _read_gltf(source: String, doc: GLTFDocument, state: GLTFState) -> Dictionary:
	var err := doc.append_from_file(source, state, 0, source.get_base_dir())
	if err != OK:
		return {"node": null, "error": "%s could not be read (error %d). Is it a complete %s file?" % [source.get_file(), err, source.get_extension().to_upper()]}
	var scene := doc.generate_scene(state)
	if scene == null:
		return {"node": null, "error": "%s has nothing in it to show." % source.get_file()}
	_finish_materials(state)
	if not scene is Node3D:
		var holder := Node3D.new()
		holder.add_child(scene)
		scene = holder
	return {"node": scene, "error": ""}


# What the engine's glTF reader leaves out of a material: a clear coat, and
# glass. Glass is said in two ways: "transmission", or "see-through" with a
# photograph that has no see-through in it (a JPEG cannot), which would be a
# black pane.
static func _finish_materials(state: GLTFState) -> void:
	var said: Variant = state.json.get("materials", []) if state.json is Dictionary else []
	var made := state.get_materials()
	if not said is Array:
		return
	for i in mini(said.size(), made.size()):
		var mat := made[i] as BaseMaterial3D
		if mat == null or not said[i] is Dictionary:
			continue
		var s: Dictionary = said[i]
		var more: Dictionary = s.get("extensions", {}) if s.get("extensions") is Dictionary else {}
		var pbr: Dictionary = s.get("pbrMetallicRoughness", {}) if s.get("pbrMetallicRoughness") is Dictionary else {}
		var coat: Variant = more.get("KHR_materials_clearcoat", {})
		if coat is Dictionary and float(coat.get("clearcoatFactor", 0.0)) > 0.0 and not mat.clearcoat_enabled:
			mat.clearcoat_enabled = true
			mat.clearcoat = clampf(float(coat.clearcoatFactor), 0.0, 1.0)
			mat.clearcoat_roughness = clampf(float(coat.get("clearcoatRoughnessFactor", 0.0)), 0.0, 1.0)
		var blend := str(s.get("alphaMode", "")) == "BLEND"
		var called := str(s.get("name", "")).to_lower()
		var named := called.contains("glass") or called.contains("lens")
		var through: Variant = more.get("KHR_materials_transmission", {})
		var glass: bool = through is Dictionary and float(through.get("transmissionFactor", 0.0)) >= 0.4 and not through.has("transmissionTexture") \
			and (blend or named or float(pbr.get("metallicFactor", 1.0)) < 0.5)
		if blend and not glass and mat.albedo_color.a > 0.95 and not _has_alpha(mat.albedo_texture):
			glass = named
			if not glass:
				# Nothing in it is see-through: drawn as the solid thing it is.
				mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		if glass:
			_make_glass(mat, pbr)


static func _has_alpha(tex: Texture2D) -> bool:
	var img := tex.get_image() if tex else null
	return img != null and not img.is_empty() and img.detect_alpha() != Image.ALPHA_NONE


# Clear glass is nearly all see-through; the darker its colour, the less.
static func _make_glass(mat: BaseMaterial3D, pbr: Dictionary) -> void:
	var tint := mat.albedo_color
	var picture := _average(mat.albedo_texture)
	if picture.a > 0.0:
		tint = Color(tint.r * picture.r, tint.g * picture.g, tint.b * picture.b)
	if tint.get_luminance() < 0.02:
		tint = Color.WHITE
	tint.a = clampf(1.0 - tint.v * 0.9, 0.1, 0.7)
	var rough := float(pbr.get("roughnessFactor", 1.0))
	if mat.roughness_texture:
		rough *= _average(mat.roughness_texture).g
	mat.albedo_texture = null
	mat.albedo_color = tint
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.metallic = 0.0
	mat.metallic_texture = null
	mat.roughness = clampf(rough, 0.02, 0.6)
	mat.roughness_texture = null


# The colour a picture is on the whole, or Color(0, 0, 0, 0) without one.
static func _average(tex: Texture2D) -> Color:
	var img := tex.get_image() if tex else null
	if img == null or img.is_empty():
		return Color(0, 0, 0, 0)
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.resize(8, 8, Image.INTERPOLATE_LANCZOS)
	var sum := Color(0, 0, 0, 0)
	for y in 8:
		for x in 8:
			sum += img.get_pixel(x, y)
	sum /= 64.0
	return Color(sum.r, sum.g, sum.b, 1.0)


static func _apply_options(root: Node3D, opts: Dictionary) -> void:
	var s := float(opts.get("scale", 1.0))
	if not is_equal_approx(s, 1.0) and s > 0.0:
		root.scale *= s
	match str(opts.get("up", "y")):
		"z":
			# Z-up models (most CAD and SketchUp exports) stood up.
			root.rotate_x(-PI * 0.5)
	root.set_meta(OPTIONS_META, opts)


# Every texture in the model, kept inside the scene so it opens anywhere.
# Very large images are brought down to 4K. They are kept as WebP (a
# photograph kept raw is a dozen megabytes a time, and a furnished room has
# dozens): with a little loss for pictures, without any for small swatches
# of flat colour, where a neighbour's colour must not run in.
static func _pack_textures(root: Node) -> void:
	var done := {}
	# (A model that is one shape is its own top node.)
	var shapes: Array = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		shapes.append(root)
	for mi in shapes:
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var mat := mesh.surface_get_material(i)
			if mat is BaseMaterial3D:
				# (A material worn by many parts is packed once: packing what
				# was packed already would lose a little more each time.)
				if done.has(mat.get_instance_id()):
					continue
				done[mat.get_instance_id()] = mat
				for p in ["albedo_texture", "normal_texture", "roughness_texture", "metallic_texture", "emission_texture", "ao_texture"]:
					var tex: Variant = mat.get(p)
					if tex is Texture2D and tex.resource_path == "":
						var key: int = tex.get_instance_id()
						if not done.has(key):
							var small := _inline(tex, p == "normal_texture", p == "albedo_texture" and mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR)
							done[key] = small
							done[small.get_instance_id()] = small
						mat.set(p, done[key])


## Pictures of no more pixels than this are kept without loss.
const SWATCH_PIXELS := 16384


static func _inline(tex: Texture2D, normal_map := false, cut_out := false) -> Texture2D:
	var img := tex.get_image()
	if img == null or img.is_empty():
		return tex
	if img.is_compressed():
		img.decompress()
	if img.get_width() > 4096 or img.get_height() > 4096:
		var s := 4096.0 / maxf(img.get_width(), img.get_height())
		img.resize(roundi(img.get_width() * s), roundi(img.get_height() * s), Image.INTERPOLATE_LANCZOS)
	if not img.has_mipmaps():
		img.generate_mipmaps()
	if cut_out:
		img = img.duplicate()
		img.convert(Image.FORMAT_RGBA8)
		img = _keep_outline(img)
	var packed := PortableCompressedTexture2D.new()
	# (Outside the editor the WebP is let go once the picture is on the
	# graphics card, and the scene would be saved without it: it is kept.)
	packed.keep_compressed_buffer = true
	var swatch := img.get_width() * img.get_height() <= SWATCH_PIXELS
	packed.create_from_image(img, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS if swatch else PortableCompressedTexture2D.COMPRESSION_MODE_LOSSY,
		normal_map, 0.95 if normal_map else 0.9)
	if packed.get_width() != img.get_width():
		# (Should the picture not take: as it was kept before.)
		return ImageTexture.create_from_image(img)
	return packed


# ------------------------------------------------------------------- Blender
## Where Blender is: the user's setting, then the PATH, then the usual places.
static func find_blender() -> String:
	var set_path := str(GnHost.get_setting("blender_path", ""))
	if set_path != "" and FileAccess.file_exists(set_path):
		return set_path
	var candidates := []
	if OS.get_name() == "Windows":
		var pf := OS.get_environment("ProgramFiles")
		if pf != "" and DirAccess.dir_exists_absolute(pf.path_join("Blender Foundation")):
			for d in DirAccess.get_directories_at(pf.path_join("Blender Foundation")):
				candidates.append(pf.path_join("Blender Foundation").path_join(d).path_join("blender.exe"))
	else:
		candidates.append_array(["/usr/bin/blender", "/usr/local/bin/blender", "/snap/bin/blender",
			OS.get_environment("HOME").path_join("Applications/blender/blender")])
	for c in candidates:
		if FileAccess.file_exists(c):
			return c
	var out := []
	var finder := "where" if OS.get_name() == "Windows" else "which"
	if GnPaths.run(finder, ["blender"], out) == 0 and not out.is_empty():
		var first := str(out[0]).strip_edges().get_slice("\n", 0).strip_edges()
		if first != "" and FileAccess.file_exists(first):
			return first
	return ""


## Writes `source` (.blend) as a .glb, with an installed Blender if there is
## one, otherwise (or if that Blender fails) with the program's own Blender
## engine, the module that renders Eevee and Cycles.
## Returns {"path": the .glb, "error": ""}.
static func blend_to_glb(source: String) -> Dictionary:
	var blender := find_blender()
	var out := GnPaths.cache_dir("blend").path_join("%s_%d.glb" % [source.get_file().get_basename().validate_filename(), Time.get_ticks_msec()])
	# One small script does the work for either; the paths travel inside it,
	# as Python strings, rather than on a command line.
	var script := out.get_basename() + ".py"
	var f := FileAccess.open(script, FileAccess.WRITE)
	if f == null:
		return _fail("Could not write to %s." % script.get_base_dir())
	f.store_string("import bpy\nbpy.ops.wm.open_mainfile(filepath=%s)\nbpy.ops.export_scene.gltf(filepath=%s, export_format='GLB', export_apply=True)\n" % [
		JSON.stringify(source), JSON.stringify(out)])
	f.close()
	var problem := ""
	if blender != "":
		var output := []
		var code := GnPaths.run(blender, ["-b", "--factory-startup", "--python-exit-code", "1", "--python", script], output, true)
		if code == 0 and FileAccess.file_exists(out):
			DirAccess.remove_absolute(script)
			return {"path": out, "error": ""}
		var said := "\n".join(output)
		# Ubuntu's own Blender package leaves out numpy, which Blender's glTF
		# exporter needs; say so rather than show a Python traceback.
		if said.contains("No module named 'numpy'"):
			problem = "Blender could not export %s: it is missing numpy, as Ubuntu's own Blender package is. Install it (sudo apt install python3-numpy) or use Blender from blender.org." % source.get_file()
		else:
			problem = "Blender could not export %s (exit %d). %s" % [source.get_file(), code, said.right(400)]
	# The program's own Blender engine reads .blend files too.
	var GnBlender = load("res://addons/genesis/core/gn_blender.gd")
	var eng: Dictionary = GnBlender.engine()
	if eng.kind != "module":
		DirAccess.remove_absolute(script)
		return _fail(problem if problem != "" else "A .blend file needs Blender (free, blender.org). Install it, or set where it is in Tools > Dependencies.")
	if problem != "":
		push_warning(problem + " Trying the built-in engine.")
	var heard := []
	var c := GnPaths.run(str(eng.path), GnPaths.PYTHON + [script], heard, true)
	DirAccess.remove_absolute(script)
	if c != 0 or not FileAccess.file_exists(out):
		return _fail("The built-in Blender engine could not read %s (exit %d). %s" % [source.get_file(), c, "\n".join(heard).right(400)])
	return {"path": out, "error": ""}


## Writes `source` as a .glb with the built-in engine: USD, Alembic, PLY and
## STL through Blender's readers, IFC through IfcOpenShell, Collada, 3DS and
## others through Assimp. `up` ("y" or "z") is for files that do not say.
## Returns {"path": the .glb, "error": ""}.
static func engine_to_glb(source: String, up := "y") -> Dictionary:
	var GnBlender = load("res://addons/genesis/core/gn_blender.gd")
	var eng: Dictionary = GnBlender.engine()
	var ext := source.get_extension().to_lower()
	if eng.kind == "":
		return _fail("%s files are read by Oriel's built-in Blender engine, which was not found. Reinstall Oriel, or export the model as GLB." % ext.to_upper())
	var blender_reads := ext in ["usd", "usda", "usdc", "usdz", "abc", "ply", "stl"]
	if eng.kind != "module" and not blender_reads:
		return _fail("%s files need Oriel's built-in engine (this copy of Oriel is using a Blender on the computer instead). Export the model as GLB, FBX or USD." % ext.to_upper())
	var dir := GnPaths.cache_dir("blend")
	var stem := "%s_%d" % [source.get_file().get_basename().validate_filename(), Time.get_ticks_msec()]
	var out := dir.path_join(stem + ".glb")
	var script := dir.path_join(stem + "_convert.py")
	var params := dir.path_join(stem + "_params.json")
	var result := dir.path_join(stem + "_result.json")
	var sf := FileAccess.open(script, FileAccess.WRITE)
	var pf := FileAccess.open(params, FileAccess.WRITE)
	if sf == null or pf == null:
		return _fail("Could not write to %s." % dir)
	sf.store_string(FileAccess.get_file_as_string(GnBlender.CONVERT))
	sf.close()
	pf.store_string(JSON.stringify({"mode": "model", "input": source, "output": out, "up": up, "result": result}))
	pf.close()
	var heard := []
	var args: Array = GnPaths.PYTHON + [script, "--", params] if eng.kind == "module" \
		else ["-b", "--factory-startup", "--python", script, "--", params]
	var code := GnPaths.run(str(eng.path), args, heard, true)
	var res: Variant = JSON.parse_string(FileAccess.get_file_as_string(result)) if FileAccess.file_exists(result) else null
	for f in [script, params, result]:
		DirAccess.remove_absolute(f)
	if res is Dictionary and str(res.get("error", "")) == "" and FileAccess.file_exists(out):
		return {"path": out, "error": "", "info": res}
	var why := str((res as Dictionary).get("error", "")) if res is Dictionary else ""
	if why == "":
		why = "\n".join(heard).strip_edges().right(300)
	return _fail("%s could not be read (%s)." % [source.get_file(), why if why != "" else "exit %d" % code])


# --------------------------------------------------------------------- OBJ
## Reads a Wavefront OBJ file: {"node": Node3D, "error": ""}. Faces of any size
## are fanned into triangles; each material becomes one surface.
static func read_obj(source: String) -> Dictionary:
	var f := FileAccess.open(source, FileAccess.READ)
	if f == null:
		return {"node": null, "error": "%s could not be opened." % source.get_file()}
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var normals := PackedVector3Array()
	var materials := {}
	var surfaces := {}       # material name -> SurfaceTool
	var order: Array = []
	var current := ""
	var dir := source.get_base_dir()
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		var parts := line.split(" ", false)
		match parts[0]:
			"v":
				if parts.size() >= 4:
					verts.append(Vector3(float(parts[1]), float(parts[2]), float(parts[3])))
			"vt":
				if parts.size() >= 3:
					uvs.append(Vector2(float(parts[1]), 1.0 - float(parts[2])))
			"vn":
				if parts.size() >= 4:
					normals.append(Vector3(float(parts[1]), float(parts[2]), float(parts[3])))
			"mtllib":
				materials.merge(_read_mtl(dir.path_join(line.substr(7).strip_edges())), true)
			"usemtl":
				current = line.substr(7).strip_edges()
			"f":
				if not surfaces.has(current):
					var st := SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					surfaces[current] = st
					order.append(current)
				var corners: Array = []
				for i in range(1, parts.size()):
					corners.append(_obj_corner(parts[i], verts.size(), uvs.size(), normals.size()))
				for i in range(1, corners.size() - 1):
					# Godot faces turn clockwise; OBJ faces turn counter-clockwise.
					for c in [corners[0], corners[i + 1], corners[i]]:
						_obj_vertex(surfaces[current], c, verts, uvs, normals)
	if order.is_empty():
		return {"node": null, "error": "%s has no faces in it." % source.get_file()}
	var mesh := ArrayMesh.new()
	for m in order:
		var st: SurfaceTool = surfaces[m]
		if normals.is_empty():
			st.generate_normals()
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, materials.get(m, _plain_material(m)))
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = mesh
	var root := Node3D.new()
	root.add_child(mi)
	return {"node": root, "error": ""}


# "v", "v/vt", "v//vn" or "v/vt/vn", 1-based or negative from the end.
static func _obj_corner(token: String, nv: int, nt: int, nn: int) -> Vector3i:
	var bits := token.split("/")
	var idx := func(s: String, count: int) -> int:
		if s == "":
			return -1
		var i := int(s)
		return i - 1 if i > 0 else count + i
	return Vector3i(idx.call(bits[0], nv), idx.call(bits[1], nt) if bits.size() > 1 else -1, idx.call(bits[2], nn) if bits.size() > 2 else -1)


static func _obj_vertex(st: SurfaceTool, c: Vector3i, verts: PackedVector3Array, uvs: PackedVector2Array, normals: PackedVector3Array) -> void:
	if c.z >= 0 and c.z < normals.size():
		st.set_normal(normals[c.z])
	if c.y >= 0 and c.y < uvs.size():
		st.set_uv(uvs[c.y])
	if c.x >= 0 and c.x < verts.size():
		st.add_vertex(verts[c.x])


static func _read_mtl(path: String) -> Dictionary:
	var out := {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	var mat: StandardMaterial3D = null
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		var parts := line.split(" ", false)
		if parts.is_empty():
			continue
		var word := parts[0]
		if word.to_lower() in ["map_bump", "bump", "norm", "map_kn", "map_pr", "map_ns"]:
			word = "relief or finish"
		match word:
			"newmtl":
				mat = _plain_material(line.substr(7).strip_edges())
				out[mat.resource_name] = mat
			"Kd":
				if mat and parts.size() >= 4:
					mat.albedo_color = Color(float(parts[1]), float(parts[2]), float(parts[3]), mat.albedo_color.a)
			"d":
				if mat and parts.size() >= 2 and float(parts[1]) < 1.0:
					mat.albedo_color.a = float(parts[1])
					mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			"Ns":
				if mat and parts.size() >= 2:
					mat.roughness = clampf(1.0 - sqrt(float(parts[1]) / 1000.0), 0.05, 1.0)
			"map_Kd":
				if mat:
					var img_path := path.get_base_dir().path_join(parts[-1])
					var img := Image.load_from_file(img_path)
					if img and not img.is_empty():
						mat.albedo_texture = ImageTexture.create_from_image(img)
			"relief or finish":
				# Many programs put a normal map where the format wants a height
				# map, and a roughness map where it wants a shininess map. What
				# they are, their names say; the other kinds are left out.
				var called := parts[-1].get_file().get_basename().to_lower()
				var normal := called.contains("normal") or called.contains("_nor") or called.contains("_nrm")
				if mat == null or not (normal or called.contains("rough")):
					continue
				var img := Image.load_from_file(path.get_base_dir().path_join(parts[-1]))
				if img == null or img.is_empty():
					continue
				if normal:
					mat.normal_enabled = true
					mat.normal_texture = ImageTexture.create_from_image(img)
				else:
					mat.roughness = 1.0
					mat.roughness_texture = ImageTexture.create_from_image(img)
					mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	return out


static func _plain_material(material_name: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = material_name if material_name != "" else "Default"
	m.albedo_color = Color(0.8, 0.8, 0.8)
	m.roughness = 0.8
	return m
