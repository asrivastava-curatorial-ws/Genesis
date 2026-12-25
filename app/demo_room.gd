extends RefCounted

# Builds the "Reading room demo" (see demos.gd): one furnished room with a
# garden outside its window, by day and in the evening. Everything that can
# be seen in it, but for the walls and the window, comes from the asset
# library as Tools > Asset Library gets it (Poly Haven, all CC0): it shows
# what a scene made of the library looks like.
#
# It needs a library with the things named here. ORIEL_DEMO_LIBRARY says
# where it is; without one, the user's own library is looked in, and when
# anything is missing there the demo is left out.

const App := preload("res://app/core/app.gd")
const GnScene := preload("res://addons/genesis/core/gn_scene.gd")
const GnMaterials := preload("res://addons/genesis/core/gn_materials.gd")
const GnPlacement := preload("res://addons/genesis/core/gn_placement.gd")
const GnEnvironment := preload("res://addons/genesis/core/gn_environment.gd")
const GnCameras := preload("res://addons/genesis/core/gn_cameras.gd")
const GnSky := preload("res://addons/genesis/core/gn_sky.gd")

const NAME := "Reading room demo"
const SKY := "autumn_field_puresky"
## Where the sun stands, seen from above: low over the window, a little to the north.
const SUN_FROM := Vector2(-0.93, -0.36)

## Inside, in metres: along the window's axis, along the window, and up.
const WIDE := 6.2
const DEEP := 5.0
const HIGH := 3.0
const WALL := 0.2
## The window: from, to (along the wall), and how high its head is.
const WINDOW := [1.05, 3.75, 2.55]

const MATERIALS := ["herringbone_parquet", "beige_wall_001", "rough_linen", "curly_teddy_natural"]
const THINGS := {
	"furniture": ["sofa_02", "side_table_01", "steel_frame_shelves_01", "modern_coffee_table_01", "mid_century_lounge_chair", "modern_arm_chair_01"],
	"lighting": ["industrial_pipe_lamp", "modern_ceiling_lamp_01"],
	"props": ["alarm_clock_01", "wooden_bowl_01", "food_apple_01", "ceramic_vase_02", "binder_notebook", "hanging_picture_frame_02",
		"fancy_picture_frame_01", "hanging_picture_frame_03", "wicker_basket_01", "book_encyclopedia_set_01", "ceramic_vase_04", "camera_01",
		"brass_vase_03", "brass_vase_04", "wooden_bowl_02", "marble_bust_01", "antique_ceramic_vase_01", "ceramic_vase_01"],
	"plants": ["potted_plant_01", "potted_plant_04", "shrub_02_a", "shrub_02_b", "shrub_03_a"],
	"trees": ["jacaranda_tree", "island_tree_02"],
}
## The shelves' boards (heights in the model), and what stands on each: [what, along, forward, turned].
const BOARDS := [0.133, 0.639, 1.145, 1.651, 2.130]
const ON_BOARDS := [
	[["wicker_basket_01", 0.0, 0.0, 0]],
	[["book_encyclopedia_set_01", -0.18, 0.0, 0], ["ceramic_vase_04", 0.32, 0.0, 0]],
	[["camera_01", -0.25, 0.05, 25], ["brass_vase_03", 0.05, 0.0, 0], ["brass_vase_04", 0.17, 0.03, 0], ["wooden_bowl_02", 0.36, 0.0, 0]],
	[["marble_bust_01", 0.28, 0.0, -15], ["antique_ceramic_vase_01", -0.25, 0.0, 0]],
	[["potted_plant_04", -0.3, 0.0, 0], ["ceramic_vase_01", 0.3, 0.0, 0]],
]

static var _lib := ""


## The library to build it from, or "" when none here has all of it.
static func library() -> String:
	for dir in [OS.get_environment("ORIEL_DEMO_LIBRARY"), str(App.host.user_library_dir())]:
		if dir == "" or not DirAccess.dir_exists_absolute(dir):
			continue
		var whole := FileAccess.file_exists(dir.path_join("skies/%s.hdr" % SKY))
		for m in MATERIALS:
			whole = whole and FileAccess.file_exists(dir.path_join("materials/%s.tres" % m))
		for cat in THINGS:
			for t in THINGS[cat]:
				whole = whole and FileAccess.file_exists(dir.path_join("%s/%s.scn" % [cat, t]))
		if whole:
			return dir
	return ""


## Builds both scenes in the project that is open. "" when it went well.
static func build(main: Node, lib: String) -> String:
	_lib = lib
	App.host.library_dir = lib
	await _frames(main, 3)
	_shell()
	var lamps := _furnish()
	_garden()
	_camera("Reading room", Vector3(5.75, 1.45, 4.70), Vector3(2.35, 0.95, 0.9), 24.0)
	_camera("By the window", Vector3(3.9, 1.15, 4.2), Vector3(0.95, 0.85, 1.6), 32.0)
	_camera("Coffee table", Vector3(4.35, 1.05, 3.65), Vector3(3.05, 0.42, 1.9), 50.0)
	var stands: Vector3 = GnSky.sun(SKY).direction
	var heading := rad_to_deg(atan2(SUN_FROM.x, SUN_FROM.y) - atan2(stands.x, stands.z))
	GnEnvironment.apply_many({"sky": GnSky.label(SKY), "heading": heading, "sun_strength": 0.6, "exposure": 1.6, "soft_highlights": true,
		"bounce": true, "fog": 0.0, "ambient": 1.0}, "Afternoon light")
	await _frames(main, 5)
	var err: String = App.scenes.save()
	if err != "":
		return err
	# The same room in the evening: blue outside, and the lamps do the work.
	GnEnvironment.apply_many({"sky": "Clear", "time_of_day": 18.7, "cloudiness": 0.3, "sun_strength": 0.6, "exposure": 2.35}, "Evening light")
	(lamps[0] as OmniLight3D).light_energy = 0.9
	(lamps[1] as OmniLight3D).light_energy = 0.3
	await _frames(main, 5)
	err = App.scenes.save_as(App.projects.folder.path_join("scenes/evening.tscn"))
	return err


static func _frames(main: Node, n: int) -> void:
	for i in n:
		await main.get_tree().process_frame


static func _add(n: Node, parent: Node = null) -> Node:
	(parent if parent else GnScene.root()).add_child(n)
	n.owner = GnScene.root()
	return n


static func _group(name: String) -> Node3D:
	var g := Node3D.new()
	g.name = name
	return _add(g)


static func _box(name: String, size: Vector3, at: Vector3, parent: Node) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.name = name
	mi.position = at
	return _add(mi, parent)


# Puts a material of the library on something, with a few of its settings changed.
static func _wear(mi: Node, material: String, props := {}) -> void:
	for s in GnMaterials.surfaces(mi):
		GnMaterials.apply_preset(s, _lib.path_join("materials/%s.tres" % material))
		if not props.is_empty():
			GnMaterials.set_params(s, "tint", props)


# Painted plaster: the wall's relief, in one colour.
static func _paint(mi: Node, colour: Color) -> void:
	_wear(mi, "beige_wall_001", {"albedo_texture": null, "albedo_color": colour})


static func _lacquer(mi: MeshInstance3D, colour: Color, roughness: float, metallic := 0.0) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = roughness
	m.metallic = metallic
	mi.set_surface_override_material(0, m)


# Floor, walls, ceiling, skirting, the window and its curtains.
static func _shell() -> void:
	var ground := GnScene.find_role("ground") as Node3D
	if ground:
		ground.position.y = -0.35
	var room := _group("Room")
	var z0: float = WINDOW[0]
	var z1: float = WINDOW[1]
	var head: float = WINDOW[2]
	var mid := (z0 + z1) / 2.0
	_wear(_box("Floor", Vector3(WIDE, 0.1, DEEP), Vector3(WIDE / 2, -0.05, DEEP / 2), room), "herringbone_parquet", {"albedo_color": Color(0.92, 0.88, 0.84)})
	_paint(_box("Ceiling", Vector3(WIDE + 2 * WALL, 0.2, DEEP + 2 * WALL), Vector3(WIDE / 2, HIGH + 0.1, DEEP / 2), room), Color(0.92, 0.92, 0.91))
	_paint(_box("North wall", Vector3(WIDE + 2 * WALL, HIGH, WALL), Vector3(WIDE / 2, HIGH / 2, -WALL / 2), room), Color(0.66, 0.71, 0.63))
	for b in [["South wall", Vector3(WIDE + 2 * WALL, HIGH, WALL), Vector3(WIDE / 2, HIGH / 2, DEEP + WALL / 2)],
			["East wall", Vector3(WALL, HIGH, DEEP), Vector3(WIDE + WALL / 2, HIGH / 2, DEEP / 2)],
			["West wall, north part", Vector3(WALL, HIGH, z0), Vector3(-WALL / 2, HIGH / 2, z0 / 2)],
			["West wall, south part", Vector3(WALL, HIGH, DEEP - z1), Vector3(-WALL / 2, HIGH / 2, (DEEP + z1) / 2)],
			["West wall, over the window", Vector3(WALL, HIGH - head, z1 - z0), Vector3(-WALL / 2, (HIGH + head) / 2, mid)]]:
		_paint(_box(b[0], b[1], b[2], room), Color(0.86, 0.85, 0.82))
	var white := Color(0.88, 0.88, 0.86)
	for b in [["Skirting north", Vector3(WIDE, 0.12, 0.018), Vector3(WIDE / 2, 0.06, 0.009)],
			["Skirting east", Vector3(0.018, 0.12, DEEP), Vector3(WIDE - 0.009, 0.06, DEEP / 2)],
			["Skirting west 1", Vector3(0.018, 0.12, z0), Vector3(0.009, 0.06, z0 / 2)],
			["Skirting west 2", Vector3(0.018, 0.12, DEEP - z1), Vector3(0.009, 0.06, (DEEP + z1) / 2)]]:
		_lacquer(_box(b[0], b[1], b[2], room), white, 0.35)
	var frame := _group("Window")
	for b in [["Top", Vector3(0.08, 0.07, z1 - z0), Vector3(-0.1, head - 0.035, mid)], ["Bottom", Vector3(0.08, 0.09, z1 - z0), Vector3(-0.1, 0.045, mid)],
			["Left", Vector3(0.08, head, 0.07), Vector3(-0.1, head / 2, z0 + 0.035)], ["Right", Vector3(0.08, head, 0.07), Vector3(-0.1, head / 2, z1 - 0.035)],
			["Post 1", Vector3(0.07, head, 0.09), Vector3(-0.1, head / 2, lerpf(z0, z1, 0.333))],
			["Post 2", Vector3(0.07, head, 0.09), Vector3(-0.1, head / 2, lerpf(z0, z1, 0.667))]]:
		_lacquer(_box(b[0], b[1], b[2], frame), white, 0.3)
	var rail := MeshInstance3D.new()
	var rod := CylinderMesh.new()
	rod.top_radius = 0.012
	rod.bottom_radius = 0.012
	rod.height = 4.1
	rail.mesh = rod
	rail.name = "Curtain rail"
	rail.rotation_degrees.x = 90
	rail.position = Vector3(0.12, 2.74, mid)
	_add(rail, frame)
	_lacquer(rail, Color(0.72, 0.55, 0.32), 0.35, 1.0)
	_curtain("Curtain north", 0.42, 1.12)
	_curtain("Curtain south", 3.68, 4.42)
	_wear(_box("Rug", Vector3(3.3, 0.014, 2.2), Vector3(3.25, 0.007, 2.3), null), "curly_teddy_natural",
		{"albedo_color": Color(0.90, 0.88, 0.86), "normal_scale": 2.0})


# Cloth in six folds, none quite like the next, that lets some light through.
static func _curtain(name: String, from: float, to: float) -> void:
	const FOLDS := 6
	const ACROSS := FOLDS * 12
	const DOWN := 14
	const LOW := 0.02
	const TOP := 2.73
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var depth: Array[float] = []
	for f in FOLDS + 1:
		depth.append(rng.randf_range(0.7, 1.25))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in DOWN + 1:
		for i in ACROSS + 1:
			var t := float(i) / ACROSS
			var v := float(r) / DOWN
			var a := t * FOLDS * TAU
			var x := 0.12 + sin(a) * 0.045 * depth[int(t * FOLDS)] * lerpf(1.15, 0.75, v) + 0.012 * sin(t * 9.0 + v * 4.0)
			st.set_uv(Vector2(t * (to - from) * 1.8, v * (TOP - LOW)))
			st.add_vertex(Vector3(x, lerpf(LOW, TOP, v), lerpf(from, to, t) + 0.018 * sin(a * 2.0 + 1.0)))
	for r in DOWN:
		for i in ACROSS:
			var k := r * (ACROSS + 1) + i
			for q in [k, k + ACROSS + 1, k + 1, k + 1, k + ACROSS + 1, k + ACROSS + 2]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.name = name
	_add(mi)
	_wear(mi, "rough_linen", {"albedo_texture": null, "albedo_color": Color(0.88, 0.86, 0.80), "backlight_enabled": true,
		"backlight": Color(0.4, 0.39, 0.35), "cull_mode": BaseMaterial3D.CULL_DISABLED})


static func _put(id: String, cat: String, at: Vector3, turned := 0.0, size := 1.0) -> Node3D:
	var n: Node3D = GnPlacement.place(_lib.path_join("%s/%s.scn" % [cat, id]), cat, at, turned)
	if size != 1.0:
		n.scale *= size
	return n


static func _bounds(n: Node3D) -> AABB:
	var b := AABB()
	var first := true
	for v in n.find_children("*", "VisualInstance3D", true, false) + ([n] if n is VisualInstance3D else []):
		var x: AABB = v.global_transform * v.get_aabb()
		b = x if first else b.merge(x)
		first = false
	return b


# With its foot at a height.
static func _stand(id: String, cat: String, at: Vector3, turned := 0.0, size := 1.0) -> Node3D:
	var n := _put(id, cat, at, turned, size)
	n.position.y += at.y - _bounds(n).position.y
	return n


static func _on(under: Node3D, id: String, cat: String, dx: float, dz: float, turned := 0.0, size := 1.0) -> Node3D:
	var b := _bounds(under)
	return _stand(id, cat, Vector3(b.get_center().x + dx, b.end.y, b.get_center().z + dz), turned, size)


# On the north wall, its middle at x, y.
static func _hang(id: String, x: float, y: float) -> void:
	var n := _put(id, "props", Vector3(x, y, 0.02))
	var b := _bounds(n)
	n.position += Vector3(x - b.get_center().x, y - b.get_center().y, 0.004 - b.position.z)


# The furniture and what stands on it. Returns the two lamps' lights.
static func _furnish() -> Array:
	_put("sofa_02", "furniture", Vector3(3.2, 0, 0.62))
	var side := _put("side_table_01", "furniture", Vector3(1.85, 0, 0.45))
	var lamp := _on(side, "industrial_pipe_lamp", "lighting", -0.05, -0.03, 35)
	_on(side, "alarm_clock_01", "props", 0.14, 0.12, 20)
	var table := _put("modern_coffee_table_01", "furniture", Vector3(3.2, 0.014, 2.25))
	var bowl := _on(table, "wooden_bowl_01", "props", -0.3, 0.02)
	var foot := _bounds(bowl).position.y + 0.035
	for a in [[-0.05, 0.02, 0.0], [0.05, 0.03, 80.0], [0.0, -0.055, 200.0]]:
		_stand("food_apple_01", "props", Vector3(bowl.position.x + a[0], foot, bowl.position.z + a[1]), a[2], 0.85)
	_on(table, "ceramic_vase_02", "props", 0.33, -0.08, 0, 0.8)
	_on(table, "binder_notebook", "props", 0.08, 0.14, 12, 0.7)
	_put("mid_century_lounge_chair", "furniture", Vector3(1.35, 0, 3.35), 116)
	_put("modern_arm_chair_01", "furniture", Vector3(5.05, 0, 1.75), -74)
	_put("potted_plant_01", "plants", Vector3(0.62, 0, 0.62), 40)
	_put("steel_frame_shelves_01", "furniture", Vector3(5.3, 0, 0.32))
	for i in BOARDS.size():
		for t in ON_BOARDS[i]:
			_stand(t[0], "plants" if str(t[0]).begins_with("potted") else "props", Vector3(5.3 + t[1], BOARDS[i], 0.32 + t[2]), t[3])
	_hang("hanging_picture_frame_02", 2.62, 1.72)
	_hang("fancy_picture_frame_01", 3.55, 1.74)
	_hang("hanging_picture_frame_03", 4.2, 1.70)
	var hung := _put("modern_ceiling_lamp_01", "lighting", Vector3(3.2, 2.0, 2.25))
	hung.position.y += HIGH - _bounds(hung).end.y
	return [_light("Pendant", Vector3(3.2, _bounds(hung).position.y - 0.03, 2.25), 0.6, 7.0, Color(1.0, 0.80, 0.58), 0.18),
		_light("Side lamp", _bounds(lamp).get_center() + Vector3(0, 0.05, 0.03), 0.14, 3.0, Color(1.0, 0.74, 0.48), 0.04)]


static func _light(name: String, at: Vector3, energy: float, reach: float, colour: Color, size: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = name
	l.position = at
	l.light_energy = energy
	l.omni_range = reach
	l.light_color = colour
	l.light_size = size
	l.shadow_enabled = true
	return _add(l)


# What the window looks out on. (None stands where the sun comes in.)
static func _garden() -> void:
	_put("jacaranda_tree", "trees", Vector3(-24, 0, -8), 30, 0.6)
	_put("island_tree_02", "trees", Vector3(-22, 0, -4), 120)
	_put("island_tree_02", "trees", Vector3(-13, 0, -4.2), 250, 0.8)
	_put("island_tree_02", "trees", Vector3(-44, 0, -22), 20, 1.2)
	_put("island_tree_02", "trees", Vector3(-48, 0, -10), 70)
	_put("shrub_02_a", "plants", Vector3(-8.2, 0, -3.4), 20)
	_put("shrub_02_b", "plants", Vector3(-9.6, 0, -4.3), 110)
	_put("shrub_03_a", "plants", Vector3(-7.6, 0, -4.6), 70)


static func _camera(name: String, at: Vector3, to: Vector3, mm: float) -> void:
	var c := Camera3D.new()
	c.name = name
	c.position = at
	GnCameras.add(c)
	c.look_at_from_position(at, to)
	GnCameras.set_focal_length(c, mm)


## Once the project is closed: its materials' pictures as WebP in place of
## plain colours, a sixth of the size on the disk (a computer with a graphics
## card presses them again for itself when the scene opens).
static func pack_materials(project: String) -> void:
	var root := project.path_join("assets/library/materials")
	for m in DirAccess.get_directories_at(root):
		for f in DirAccess.get_files_at(root.path_join(m)):
			var path := root.path_join(m).path_join(f)
			var tex := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as ImageTexture if f.get_extension() == "res" else null
			if tex == null:
				continue
			var img := tex.get_image()
			if img.is_compressed() and img.decompress() != OK:
				continue
			if not img.has_mipmaps():
				img.generate_mipmaps()
			var small := PortableCompressedTexture2D.new()
			small.keep_compressed_buffer = true
			small.create_from_image(img, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSY, f.begins_with("normal"), 0.95 if f.begins_with("normal") else 0.9)
			if small.get_width() == img.get_width():
				ResourceSaver.save(small, path, ResourceSaver.FLAG_COMPRESS)
