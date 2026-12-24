extends RefCounted

# What a new project can begin with: an empty site, a room to furnish, an
# exhibition hall, a stage. Each is put together here from the same parts a
# user has, so everything in it can be moved, changed and taken away.

const App := preload("res://app/core/app.gd")
const GnHost := preload("res://addons/genesis/core/gn_host.gd")
const GnScene := preload("res://addons/genesis/core/gn_scene.gd")
const GnMaterials := preload("res://addons/genesis/core/gn_materials.gd")
const GnEnvironment := preload("res://addons/genesis/core/gn_environment.gd")
const GnCameras := preload("res://addons/genesis/core/gn_cameras.gd")
const GnAssets := preload("res://addons/genesis/core/gn_assets.gd")
const GnPlacement := preload("res://addons/genesis/core/gn_placement.gd")
const Exhibit := preload("res://addons/genesis/set/gn_exhibit.gd")
const Fixture := preload("res://addons/genesis/set/gn_light_fixture.gd")
const AreaLight := preload("res://addons/genesis/set/gn_area_light.gd")
const LedWall := preload("res://addons/genesis/set/gn_led_wall.gd")
const Truss := preload("res://addons/genesis/set/gn_truss.gd")
const StageDeck := preload("res://addons/genesis/set/gn_stage_deck.gd")
const Crowd := preload("res://addons/genesis/set/gn_crowd.gd")

const ALL := [
	{"name": "Empty site", "about": "Sun, sky and ground", "icon": "page_scene", "picture": "res://app/assets/templates/empty.jpg",
		"more": "An open site under a blue sky, for a building you bring in."},
	{"name": "Room", "about": "5 × 4 m, to furnish", "icon": "kind_furniture", "picture": "res://app/assets/templates/room.jpg",
		"more": "A room with a window, a door and a wooden floor, lit by daylight. Every wall is an object of its own."},
	{"name": "Exhibition hall", "about": "Plinths, cases, panels", "icon": "kind_stage", "picture": "res://app/assets/templates/hall.jpg",
		"more": "A museum gallery, 16 × 10 m, with plinths, glass cases, panels and spotlights to move about."},
	{"name": "Stage", "about": "LED wall, truss, lights", "icon": "page_set", "picture": "res://app/assets/templates/stage.jpg",
		"more": "A concert stage at night: deck, LED wall, truss and moving heads."},
]


static func named(name: String) -> Dictionary:
	for t in ALL:
		if t.name == name:
			return t
	return ALL[0]


## Puts the template into the open scene (new, with sun, sky and ground in).
static func fill(name: String) -> void:
	match name:
		"Room":
			_room()
		"Exhibition hall":
			_hall()
		"Stage":
			_stage()
		_:
			_empty()


# ------------------------------------------------------------- parts
static func _root() -> Node:
	return GnScene.root()


# A box of a material, as an object of the scene.
static func _slab(into: Node3D, called: String, size: Vector3, at: Vector3, material: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = called
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = at
	var file := "res://genesis_data/materials/%s.tres" % material
	if ResourceLoader.exists(file):
		mi.material_override = null
		mi.set_surface_override_material(0, (load(file) as Material).duplicate())
	into.add_child(mi)
	return mi


static func _group(called: String) -> Node3D:
	var g := Node3D.new()
	g.name = called
	return g


static func _add(n: Node, what: String) -> void:
	GnScene.add_nodes([n], _root(), "Genesis: add %s" % what)


# A wall along X at `z` from x0 to x1, with one opening, made of pieces: under, over, left and right of it.
static func _wall_with_opening(into: Node3D, called: String, x0: float, x1: float, z: float, tall: float, thick: float,
		opening: Rect2, material: String, along_z := false) -> void:
	var piece := func(suffix: String, a: float, b: float, low: float, high: float):
		if b - a < 0.01 or high - low < 0.01:
			return
		var size := Vector3(b - a, high - low, thick)
		var at := Vector3((a + b) * 0.5, (low + high) * 0.5, z)
		if along_z:
			size = Vector3(thick, size.y, size.x)
			at = Vector3(z, at.y, at.x)
		_slab(into, called + suffix, size, at, material)
	piece.call(" left", x0, opening.position.x, 0.0, tall)
	piece.call(" right", opening.end.x, x1, 0.0, tall)
	piece.call(" under", opening.position.x, opening.end.x, 0.0, opening.position.y)
	piece.call(" over", opening.position.x, opening.end.x, opening.end.y, tall)


static func _view(called: String, from: Vector3, to: Vector3, fov := 60.0) -> Camera3D:
	var cam := Camera3D.new()
	cam.name = called
	cam.transform = Transform3D(Basis.looking_at(to - from), from)
	cam.fov = fov
	cam.near = 0.05
	cam.far = 2000.0
	GnCameras.add(cam)
	return cam


# The library's model whose name has all of `words`, placed; nothing when there is none.
static func _place(words: String, category: String, at: Vector3, turn := 0.0) -> Node3D:
	for a in GnAssets.scan().assets:
		if a.category != category:
			continue
		var called := str(a.label()).to_lower()
		if Array(words.split(" ")).all(func(w): return called.contains(w)):
			var n: Node3D = GnPlacement.place(a.path, a.category, at)
			if n:
				n.rotation_degrees.y = turn
			return n
	return null


# ------------------------------------------------------------- an empty site
static func _empty() -> void:
	_view("Eye level", Vector3(12, 1.7, 14), Vector3(0, 2.5, 0), 55.0)


# ------------------------------------------------------------- a room
static func _room() -> void:
	var w := 5.0
	var d := 4.0
	var h := 2.7
	var t := 0.12
	var room := _group("Room")
	_slab(room, "Floor", Vector3(w, 0.1, d), Vector3(0, -0.02, 0), "wood_floor")
	_slab(room, "Ceiling", Vector3(w + t * 2.0, 0.1, d + t * 2.0), Vector3(0, h + 0.05, 0), "plaster")
	_wall_with_opening(room, "Window wall", -w * 0.5 - t, w * 0.5 + t, -d * 0.5 - t * 0.5, h, t, Rect2(-1.1, 0.75, 2.2, 1.5), "plaster")
	_slab(room, "Left wall", Vector3(t, h, d), Vector3(-w * 0.5 - t * 0.5, h * 0.5, 0), "plaster")
	_wall_with_opening(room, "Door wall", -d * 0.5, d * 0.5, w * 0.5 + t * 0.5, h, t, Rect2(0.6, 0.0, 0.9, 2.05), "plaster", true)
	_slab(room, "Back wall", Vector3(w + t * 2.0, h, t), Vector3(0, h * 0.5, d * 0.5 + t * 0.5), "plaster")
	var sill := _slab(room, "Window sill", Vector3(2.3, 0.04, 0.26), Vector3(0, 0.76, -d * 0.5 - 0.01), "wood")
	sill.mesh.size = Vector3(2.3, 0.04, 0.26)
	for x in [-1.08, 0.0, 1.08]:
		_slab(room, "Frame", Vector3(0.05, 1.5, 0.06), Vector3(x, 1.5, -d * 0.5 - t * 0.5), "wood")
	for y in [0.78, 2.22]:
		_slab(room, "Frame", Vector3(2.2, 0.05, 0.06), Vector3(0, y, -d * 0.5 - t * 0.5), "wood")
	_add(room, "a room")
	# Daylight through the window, as a photographer's soft light just inside it: a room lit by the
	# sky alone is as dark as in life, and this lights it the same in the 3D view, Eevee and Cycles.
	var day := AreaLight.new()
	day.name = "Daylight"
	day.shape = "Rectangle"
	day.size = Vector2(2.1, 1.4)
	day.lumens = 2600.0
	day.kelvin = 6000.0
	day.show_panel = false
	day.reach = 14.0
	day.position = Vector3(0, 1.5, -d * 0.5 + 0.03)
	day.rotation_degrees = Vector3(0, 180, 0)
	_add(day, "daylight")
	_view("The room", Vector3(1.9, 1.5, 1.7), Vector3(-1.0, 1.05, -1.6), 68.0)
	_view("From the window", Vector3(-1.4, 1.5, -1.6), Vector3(1.4, 1.0, 1.6), 68.0)
	# Morning sun through the window; a room lit by its window wants the exposure of one.
	GnEnvironment.apply_many({"time_of_day": 10.0, "heading": 150.0, "sky": "Hazy", "ambient": 0.3, "fog": 0.0, "bounce": true, "exposure": 0.35}, "Genesis: light for the room")


# ------------------------------------------------------------- an exhibition hall
static func _hall() -> void:
	var w := 16.0
	var d := 10.0
	var h := 4.2
	var t := 0.2
	var hall := _group("Hall")
	_slab(hall, "Floor", Vector3(w, 0.1, d), Vector3(0, -0.02, 0), "concrete")
	_slab(hall, "Ceiling", Vector3(w + t * 2.0, 0.1, d + t * 2.0), Vector3(0, h + 0.05, 0), "plaster")
	_slab(hall, "Far wall", Vector3(w + t * 2.0, h, t), Vector3(0, h * 0.5, -d * 0.5 - t * 0.5), "plaster")
	_slab(hall, "Near wall", Vector3(w + t * 2.0, h, t), Vector3(0, h * 0.5, d * 0.5 + t * 0.5), "plaster")
	_slab(hall, "Left wall", Vector3(t, h, d), Vector3(-w * 0.5 - t * 0.5, h * 0.5, 0), "plaster")
	_wall_with_opening(hall, "Right wall", -d * 0.5, d * 0.5, w * 0.5 + t * 0.5, h, t, Rect2(0.8, 0.0, 2.4, 2.6), "plaster", true)
	_add(hall, "a hall")
	var parts: Array = []
	var put := func(what: String, called: String, at: Vector3, turn := 0.0, change := {}):
		var n := Exhibit.make(what)
		n.name = called
		for k in change:
			n.set(k, change[k])
		n.position = at
		n.rotation_degrees.y = turn
		parts.append(n)
	# On the far wall a row of panels; cases down the middle; plinths near the end; a kiosk by the door.
	var tints := [Color(0.80, 0.27, 0.18), Color(0.94, 0.70, 0.25), Color(0.18, 0.45, 0.52), Color(0.28, 0.33, 0.55)]
	for i in 4:
		put.call("Wall panel", "Panel %d" % (i + 1), Vector3(-5.4 + i * 3.6, 0.95, -d * 0.5), 0.0, {"width": 2.2, "height": 1.5, "colour": tints[i]})
	for i in 3:
		put.call("Glass case", "Case %d" % (i + 1), Vector3(-3.6 + i * 3.6, 0.03, -0.6), 0.0, {"width": 1.2, "depth": 0.7})
	put.call("Plinth", "Plinth 1", Vector3(-6.4, 0.03, 0.8))
	put.call("Plinth", "Plinth 2", Vector3(-6.4, 0.03, 2.6), 0.0, {"height": 0.7, "width": 0.6, "depth": 0.6})
	put.call("Kiosk", "Kiosk", Vector3(6.2, 0.03, -1.6), -60.0)
	put.call("Bench", "Bench", Vector3(0.0, 0.03, 2.8))
	GnScene.add_nodes(parts, _root(), "Genesis: add the exhibits")
	# Track spots on the wall panels and the cases, and soft light from the ceiling.
	var lamps := _group("Lights")
	for i in 4:
		_spot(lamps, "Panel spot %d" % (i + 1), Vector3(-5.4 + i * 3.6, h - 0.15, -d * 0.5 + 2.6), Vector3(-5.4 + i * 3.6, 1.65, -d * 0.5), 30.0, 2.2)
	for i in 3:
		_spot(lamps, "Case spot %d" % (i + 1), Vector3(-3.6 + i * 3.6, h - 0.15, 0.9), Vector3(-3.6 + i * 3.6, 1.1, -0.6), 20.0, 1.6)
	_spot(lamps, "Plinth spot", Vector3(-6.4, h - 0.15, 3.4), Vector3(-6.4, 0.9, 1.5), 30.0, 1.8)
	_add(lamps, "the lights")
	for x in [-4.0, 4.0]:
		var soft := AreaLight.new()
		soft.name = "Ceiling light"
		soft.shape = "Rectangle"
		soft.size = Vector2(4.0, 1.2)
		soft.lumens = 1700.0
		soft.kelvin = 4000.0
		soft.position = Vector3(x, h - 0.03, 1.2)
		soft.rotation_degrees = Vector3(-90, 0, 0)
		_add(soft, "a ceiling light")
	_view("The hall", Vector3(6.8, 1.65, 4.2), Vector3(-2.0, 1.3, -2.6), 62.0)
	_view("Along the cases", Vector3(-6.9, 1.6, -2.6), Vector3(3.0, 1.1, -0.9), 58.0)
	GnEnvironment.apply_many({"time_of_day": 14.0, "sky": "Hazy", "ambient": 0.05, "fog": 0.0, "bounce": true, "exposure": 0.55}, "Genesis: light for the hall")


static func _spot(into: Node3D, called: String, from: Vector3, to: Vector3, angle: float, energy: float) -> void:
	var s := SpotLight3D.new()
	s.name = called
	s.transform = Transform3D(Basis.looking_at(to - from), from)
	s.spot_angle = angle
	s.spot_range = from.distance_to(to) * 2.0
	s.light_energy = energy
	s.light_color = Color(1.0, 0.93, 0.83)
	s.shadow_enabled = true
	into.add_child(s)


# ------------------------------------------------------------- a stage
static func _stage() -> void:
	var parts: Array = []
	var deck := StageDeck.new()
	deck.name = "Stage"
	deck.width = 14.0
	deck.depth = 7.0
	deck.height = 1.2
	parts.append(deck)
	var wall := LedWall.new()
	wall.name = "LED wall"
	wall.columns = 20
	wall.rows = 9
	wall.position = Vector3(0, 1.3, -2.6)
	wall.content = _stage_picture()
	parts.append(wall)
	for side in [-1, 1]:
		var tower := Truss.new()
		tower.name = "Tower %s" % ("left" if side < 0 else "right")
		tower.length = 8.0
		tower.position = Vector3(side * 7.6, 0, 1.6)
		tower.rotation_degrees = Vector3(0, 0, 90)
		parts.append(tower)
	var span := Truss.new()
	span.name = "Front truss"
	span.length = 15.2
	span.position = Vector3(-7.6, 8.0, 1.6)
	parts.append(span)
	# Beams that fan up behind the band, and washes that light the deck.
	for i in 6:
		var f := Fixture.new()
		f.name = "Moving head %d" % (i + 1)
		f.position = Vector3(-6.25 + i * 2.5, 7.8, 1.6)
		f.pan = 50.0 - i * 20.0
		f.tilt = 28.0
		f.beam_degrees = 11.0
		f.lumens = 30000.0
		f.colour = Color(0.30, 0.55, 1.0) if i % 2 == 0 else Color(1.0, 0.35, 0.75)
		parts.append(f)
	for i in 3:
		var w := Fixture.new()
		w.kind = "Wash"
		w.name = "Wash %d" % (i + 1)
		w.position = Vector3(-4.5 + i * 4.5, 7.8, 1.9)
		w.tilt = -72.0
		w.beam_degrees = 62.0
		w.lumens = 14000.0
		w.beam_in_haze = 0.2
		w.colour = Color(1.0, 0.82, 0.62)
		parts.append(w)
	var people := Crowd.new()
	people.name = "Audience"
	people.width = 14.0
	people.depth = 7.0
	people.position = Vector3(0, 0, 12.5)
	parts.append(people)
	GnScene.add_nodes(parts, _root(), "Genesis: add a stage")
	_view("From the side", Vector3(9.5, 3.4, 19.5), Vector3(-0.8, 3.7, -1.0), 52.0)
	_view("From the desk", Vector3(0.0, 4.6, 27.0), Vector3(0.0, 4.0, 0.0), 50.0)
	_view("From the pit", Vector3(5.0, 1.5, 7.5), Vector3(-0.5, 4.0, -2.0), 65.0)
	GnEnvironment.apply_many({"time_of_day": 21.0, "haze": 0.8, "exposure": 0.9}, "Genesis: light for the stage")


# Something for the LED wall to show: bands of colour in waves, drawn here and kept with the project.
static func _stage_picture() -> String:
	var file: String = App.projects.folder.path_join("assets/stage_screen.png")
	if FileAccess.file_exists(file):
		return file
	var w := 960
	var h := 432
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGB8)
	var bands := Gradient.new()
	bands.offsets = PackedFloat32Array([0.0, 0.22, 0.45, 0.66, 0.85, 1.0])
	bands.colors = PackedColorArray([Color("#070a24"), Color("#1c2f8f"), Color("#7a2cc0"), Color("#ff4f8b"), Color("#ffb340"), Color("#fff0c2")])
	for y in h:
		for x in w:
			var u := float(x) / w
			var v := float(y) / h
			var wave := sin(u * 5.2 + v * 2.0) * 0.13 + sin(u * 11.0 - v * 5.0) * 0.05
			var t := clampf(v + wave, 0.0, 1.0)
			var line := 0.82 + 0.18 * smoothstep(0.35, 0.5, absf(fposmod(t * 14.0, 1.0) - 0.5))
			img.set_pixel(x, y, bands.sample(t) * line)
	DirAccess.make_dir_recursive_absolute(file.get_base_dir())
	return file if img.save_png(file) == OK else ""
