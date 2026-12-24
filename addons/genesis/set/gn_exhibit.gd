@tool
extends Node3D

# Furniture for exhibitions, made to size: plinths, glass cases, panels on the
# wall and on feet, touch kiosks, rope barriers, benches. It stands on the
# floor at its own origin and faces +Z (a wall panel has its back at z = 0).

const KINDS := ["Plinth", "Glass case", "Wall panel", "Standing panel", "Kiosk", "Rope barrier", "Bench"]
## Sizes that suit each kind: width, depth, height, in metres.
const SIZES := {
	"Plinth": Vector3(0.4, 0.4, 1.0), "Glass case": Vector3(0.6, 0.6, 1.5), "Wall panel": Vector3(1.2, 0.03, 1.8),
	"Standing panel": Vector3(1.0, 0.45, 2.1), "Kiosk": Vector3(0.7, 0.4, 1.05), "Rope barrier": Vector3(4.0, 0.32, 0.95),
	"Bench": Vector3(1.6, 0.45, 0.44),
}

@export_enum("Plinth", "Glass case", "Wall panel", "Standing panel", "Kiosk", "Rope barrier", "Bench") var kind: String = "Plinth":
	set(v): kind = v; _queue()
@export_range(0.1, 20.0, 0.01) var width: float = 0.4:
	set(v): width = v; _queue()
@export_range(0.01, 5.0, 0.01) var depth: float = 0.4:
	set(v): depth = v; _queue()
@export_range(0.1, 5.0, 0.01) var height: float = 1.0:
	set(v): height = v; _queue()
@export var colour: Color = Color(0.93, 0.93, 0.92):
	set(v): colour = v; _queue()
## A picture for a panel or a kiosk's screen.
@export_global_file("*.png", "*.jpg", "*.jpeg", "*.webp") var picture: String = "":
	set(v): picture = v; _queue()
## A lit rim in a case; a kiosk's screen switched on.
@export var lit: bool = true:
	set(v): lit = v; _queue()

var _pending := false


## A new piece of `what`, at the size that suits it.
static func make(what: String) -> Node3D:
	var n: Node3D = load("res://addons/genesis/set/gn_exhibit.gd").new()
	var s: Vector3 = SIZES.get(what, SIZES.Plinth)
	n.kind = what
	n.width = s.x
	n.depth = s.y
	n.height = s.z
	n.name = what.to_pascal_case()
	if what == "Kiosk":
		n.colour = Color(0.12, 0.13, 0.15)
	elif what == "Bench":
		n.colour = Color(0.55, 0.38, 0.24)
	return n


func _ready() -> void:
	_rebuild()


func _queue() -> void:
	if not _pending and is_inside_tree():
		_pending = true
		_rebuild.call_deferred()


func _rebuild() -> void:
	_pending = false
	for c in get_children():
		if c.has_meta(&"gn_generated"):
			remove_child(c)
			c.queue_free()
	var paint := _paint(colour, 0.55)
	match kind:
		"Plinth":
			_box(Vector3(width, height, depth), Vector3(0, height * 0.5, 0), paint)
			# A shadow gap at the floor, as a joiner makes it.
			_box(Vector3(width - 0.04, 0.03, depth - 0.04), Vector3(0, 0.0, 0), _paint(Color(0.03, 0.03, 0.03), 0.9))
		"Glass case":
			_case(paint)
		"Wall panel":
			_box(Vector3(width, height, depth), Vector3(0, height * 0.5, depth * 0.5 + 0.02), paint)
			_picture(Vector2(width, height), Vector3(0, height * 0.5, depth + 0.022), Vector3.ZERO, paint)
		"Standing panel":
			var foot := _paint(Color(0.14, 0.14, 0.15), 0.4, 0.8)
			var board := height - 0.12
			_box(Vector3(width, board, 0.03), Vector3(0, 0.12 + board * 0.5, 0), paint)
			for side in [-1.0, 1.0]:
				_box(Vector3(0.05, 0.012, depth), Vector3(side * (width * 0.5 - 0.12), 0.006, 0), foot)
				_box(Vector3(0.05, 0.13, 0.012), Vector3(side * (width * 0.5 - 0.12), 0.07, 0), foot)
			_picture(Vector2(width, board), Vector3(0, 0.12 + board * 0.5, 0.0165), Vector3.ZERO, paint)
			_picture(Vector2(width, board), Vector3(0, 0.12 + board * 0.5, -0.0165), Vector3(0, 180, 0), paint)
		"Kiosk":
			_kiosk(paint)
		"Rope barrier":
			_barrier()
		"Bench":
			_box(Vector3(width, 0.06, depth), Vector3(0, height - 0.03, 0), paint)
			for side in [-1.0, 1.0]:
				_box(Vector3(0.04, height - 0.06, depth - 0.06), Vector3(side * (width * 0.5 - 0.16), (height - 0.06) * 0.5, 0), _paint(Color(0.12, 0.12, 0.13), 0.45, 0.7))


# A base to just under half the height (never above the hip), glass on it, a cap, and a thin line of light.
func _case(paint: Material) -> void:
	var base := minf(height * 0.6, 0.95)
	var glass_h := height - base - 0.04
	_box(Vector3(width, base, depth), Vector3(0, base * 0.5, 0), paint)
	_box(Vector3(width, 0.04, depth), Vector3(0, height - 0.02, 0), paint)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.92, 0.97, 0.98, 0.10)
	glass.roughness = 0.02
	glass.metallic_specular = 0.6
	var pane := 0.008
	var y := base + glass_h * 0.5
	for side in [-1.0, 1.0]:
		_box(Vector3(width - 0.01, glass_h, pane), Vector3(0, y, side * (depth * 0.5 - pane)), glass, false)
		_box(Vector3(pane, glass_h, depth - 0.01), Vector3(side * (width * 0.5 - pane), y, 0), glass, false)
	if lit:
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color.WHITE
		glow.emission_enabled = true
		glow.emission = Color(1.0, 0.94, 0.84)
		glow.emission_energy_multiplier = 5.0
		_box(Vector3(width - 0.06, 0.006, 0.02), Vector3(0, height - 0.044, depth * 0.5 - 0.04), glow, false)
		var lamp := SpotLight3D.new()
		lamp.position = Vector3(0, height - 0.06, depth * 0.32)
		lamp.rotation_degrees = Vector3(-72, 0, 0)
		lamp.light_color = Color(1.0, 0.94, 0.84)
		lamp.light_energy = 1.6
		lamp.spot_range = glass_h * 2.2
		lamp.spot_angle = 58.0
		lamp.set_meta(&"gn_generated", true)
		add_child(lamp)


# A sloping screen on a stand, for hands: its middle at `height`.
func _kiosk(paint: Material) -> void:
	var stand := height - 0.12
	_box(Vector3(width * 0.55, stand, depth * 0.42), Vector3(0, stand * 0.5, -depth * 0.1), paint)
	_box(Vector3(width * 0.8, 0.02, depth), Vector3(0, 0.01, 0), paint)
	var tilt := Vector3(-62, 0, 0)
	var head := Basis.from_euler(Vector3(deg_to_rad(tilt.x), 0, 0))
	var at := Vector3(0, height, 0.02)
	var slab := _box(Vector3(width, width * 0.62, 0.05), at, paint)
	slab.basis = head
	var screen := StandardMaterial3D.new()
	var tex := _load_picture()
	screen.albedo_color = Color(0.02, 0.02, 0.025)
	screen.roughness = 0.12
	if lit:
		screen.emission_enabled = true
		screen.emission = Color.WHITE if tex else Color(0.12, 0.32, 0.55)
		screen.emission_energy_multiplier = 1.0
		if tex:
			screen.emission_texture = tex
	elif tex:
		screen.albedo_color = Color.WHITE
		screen.albedo_texture = tex
	var q := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(width - 0.05, width * 0.62 - 0.05)
	quad.material = screen
	q.mesh = quad
	q.basis = head
	q.position = at + head * Vector3(0, 0, 0.0265)
	q.set_meta(&"gn_generated", true)
	add_child(q)


# Posts not more than 1.8 m apart, with a rope that hangs between them.
func _barrier() -> void:
	var brass := _paint(Color(0.78, 0.62, 0.34), 0.25, 1.0)
	var rope := _paint(Color(0.45, 0.05, 0.08) if colour == Color(0.93, 0.93, 0.92) else colour, 0.85)
	var gaps := maxi(int(ceil(width / 1.8)), 1)
	var step := width / gaps
	for i in gaps + 1:
		var x := -width * 0.5 + i * step
		_tube(0.022, height, Vector3(x, height * 0.5, 0), brass)
		_tube(0.16, 0.02, Vector3(x, 0.01, 0), brass)
		var knob := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.035
		ball.height = 0.07
		ball.radial_segments = 20
		ball.rings = 10
		ball.material = brass
		knob.mesh = ball
		knob.position = Vector3(x, height + 0.02, 0)
		knob.set_meta(&"gn_generated", true)
		add_child(knob)
		if i < gaps:
			_rope(Vector3(x, height - 0.08, 0), Vector3(x + step, height - 0.08, 0), step * 0.12, rope)


func _rope(a: Vector3, b: Vector3, sag: float, mat: Material) -> void:
	var sides := 10
	var steps := 18
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	var ring := func(i: int) -> Array:
		var t := float(i) / steps
		var c := a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		var slope := Vector3(b.x - a.x, -sag * 4.0 * (1.0 - 2.0 * t), 0).normalized()
		var up := Vector3(-slope.y, slope.x, 0)
		var out: Array = []
		for k in sides:
			var ang := TAU * k / sides
			var n := up * cos(ang) + Vector3.BACK * sin(ang)
			out.append([c + n * 0.017, n])
		return out
	var before: Array = ring.call(0)
	for i in range(1, steps + 1):
		var now: Array = ring.call(i)
		for k in sides:
			var j := (k + 1) % sides
			for v in [before[k], now[k], now[j], before[k], now[j], before[j]]:
				st.set_normal(v[1])
				st.add_vertex(v[0])
		before = now
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.set_meta(&"gn_generated", true)
	add_child(mi)


# --------------------------------------------------------------- parts
static func _paint(c: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _box(size: Vector3, at: Vector3, mat: Material, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	b.material = mat
	mi.mesh = b
	mi.position = at
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta(&"gn_generated", true)
	add_child(mi)
	return mi


func _tube(radius: float, tall: float, at: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = tall
	c.radial_segments = 24
	c.rings = 1
	c.material = mat
	mi.mesh = c
	mi.position = at
	mi.set_meta(&"gn_generated", true)
	add_child(mi)


# The picture over a panel's face, or nothing: the panel's own colour shows.
func _picture(size: Vector2, at: Vector3, turned: Vector3, _behind: Material) -> void:
	var tex := _load_picture()
	if tex == null:
		return
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = 0.5
	var q := QuadMesh.new()
	q.size = size
	q.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.position = at
	mi.rotation_degrees = turned
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta(&"gn_generated", true)
	add_child(mi)


func _load_picture() -> Texture2D:
	if picture == "" or not FileAccess.file_exists(picture):
		return null
	var img := Image.load_from_file(ProjectSettings.globalize_path(picture))
	if img == null or img.is_empty():
		return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
