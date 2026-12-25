@tool
extends RefCounted

# The pictures on a scene's materials, on their way to Eevee and Cycles.
#
# Godot's own glTF writer holds every picture as plain colours until the
# whole file is written, 22 MB for each at 2K, and packs all of them again
# for every render: a room furnished from the library then takes many
# gigabytes of memory, and minutes, before a render so much as starts. So the
# large ones go another way. Each is packed by itself (WebP), a few at a time,
# and kept from one render to the next; something tiny goes through Godot's
# writer in its place, and put_in() puts the pictures into the finished file.
#
#   var pictures := GnPictures.new(exact)
#   pictures.hold_back(material)          # for every material (a copy: its pictures are changed)
#   ...the glTF file is written...
#   pictures.put_in(glb)
#
# What cannot go this way (a roughness and a metalness that are pictures of
# their own and have to be made one, a picture of more than eight bits) is
# left in the material for Godot to write, as before.

const GnPaths := preload("res://addons/genesis/core/gn_paths.gd")

## Smaller than this, a picture is no trouble to Godot's writer.
const LEAST := 256
## The packed pictures kept from one render to the next, in bytes.
const KEPT := 3 * 1024 * 1024 * 1024
## How good the packed pictures are when they need not be exact.
const QUALITY := 0.92

## How many had to be packed this time, and how many were there from before.
var packed := 0
var reused := 0

var _dir := ""
var _exact := false
var _file_of := {}             # a texture's id -> its packed file ("" : left to Godot)
var _roles := {}               # a material -> {"color": file, "normal": file, "orm": file, "glow": file}
var _waiting: Array = []       # [image, file] still to be packed
var _stand_ins := {}
var _at_once := 4


func _init(exact := false) -> void:
	_exact = exact
	_dir = GnPaths.cache_dir("render_pictures")
	DirAccess.make_dir_recursive_absolute(_dir)
	_at_once = clampi(OS.get_processor_count(), 2, 8)


## Takes the large pictures out of a material and remembers which they were.
func hold_back(m: BaseMaterial3D) -> void:
	var roles := {}
	if m.albedo_texture:
		var f := _take(m.albedo_texture)
		if f != "":
			roles["color"] = f
			m.albedo_texture = _stand_in("color")
	if m.normal_enabled and m.normal_texture:
		var f := _take(m.normal_texture)
		if f != "":
			roles["normal"] = f
			m.normal_texture = _stand_in("normal")
	if m.emission_enabled and m.emission_texture:
		var f := _take(m.emission_texture)
		if f != "":
			roles["glow"] = f
			m.emission_texture = _stand_in("color")
	var one := _in_one(m)
	if one:
		var f := _take(one)
		if f != "":
			roles["orm"] = f
			for slot in [BaseMaterial3D.TEXTURE_AMBIENT_OCCLUSION, BaseMaterial3D.TEXTURE_ROUGHNESS, BaseMaterial3D.TEXTURE_METALLIC]:
				if m.get_texture(slot) == one:
					m.set_texture(slot, _stand_in("orm"))
	if not roles.is_empty():
		_roles[m] = roles


# The one picture that holds shadow, roughness and metalness the way glTF
# wants them (red, green, blue), or null when they are not in one.
static func _in_one(m: BaseMaterial3D) -> Texture2D:
	var t := m.roughness_texture
	if t == null or m.roughness_texture_channel != BaseMaterial3D.TEXTURE_CHANNEL_GREEN:
		return null
	if m.metallic_texture:
		if m.metallic_texture != t or m.metallic_texture_channel != BaseMaterial3D.TEXTURE_CHANNEL_BLUE:
			return null
	elif m.metallic > 0.0:
		return null
	if m.ao_enabled and m.ao_texture and (m.ao_texture != t or m.ao_texture_channel != BaseMaterial3D.TEXTURE_CHANNEL_RED):
		return null
	return t


func _stand_in(role: String) -> Texture2D:
	if not _stand_ins.has(role):
		var img := Image.create(8, 8, false, Image.FORMAT_RGB8)
		img.fill({"normal": Color(0.5, 0.5, 1.0), "orm": Color(1.0, 0.5, 0.25)}.get(role, Color.WHITE))
		_stand_ins[role] = ImageTexture.create_from_image(img)
	return _stand_ins[role]


# The file a texture's picture is packed in (or will be, by the time put_in()
# wants it); "" for one that is better left to Godot.
func _take(t: Texture2D) -> String:
	var id := t.get_instance_id()
	if _file_of.has(id):
		return _file_of[id]
	_file_of[id] = ""
	if not (t is ImageTexture or t is CompressedTexture2D or t is PortableCompressedTexture2D):
		return ""
	if t.get_width() < LEAST or t.get_height() < LEAST or t.get_width() > 16383 or t.get_height() > 16383:
		return ""
	var how := "exact" if _exact else "%d" % roundi(QUALITY * 100)
	var img: Image = null
	# Known by where it lives and when that was written, so that it need not be read back to be recognized.
	var key := ""
	if t.resource_path != "":
		var written := FileAccess.get_modified_time(t.resource_path.get_slice("::", 0))
		if written > 0:
			key = ("%s|%d|%dx%d|%s" % [t.resource_path, written, t.get_width(), t.get_height(), how]).md5_text()
	if key == "":
		img = _plain(t)
		if img == null:
			return ""
		var h := HashingContext.new()
		h.start(HashingContext.HASH_MD5)
		h.update(img.get_data())
		h.update(("%dx%d|%d|%s" % [img.get_width(), img.get_height(), img.get_format(), how]).to_utf8_buffer())
		key = h.finish().hex_encode()
	var file := _dir.path_join(key + ".webp")
	if FileAccess.file_exists(file):
		reused += 1
	else:
		if img == null:
			img = _plain(t)
		if img == null:
			return ""
		_waiting.append([img, file])
		packed += 1
		if _waiting.size() >= _at_once:
			_pack_waiting()
	_file_of[id] = file
	return file


# The picture as WebP takes it; null for one that would lose by it.
static func _plain(t: Texture2D) -> Image:
	var img := t.get_image()
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		# (Two channels of a normal map are for Godot to complete.)
		if img.get_format() in [Image.FORMAT_RGTC_RG, Image.FORMAT_RGTC_R, Image.FORMAT_DXT5_RA_AS_RG, Image.FORMAT_BPTC_RGBF, Image.FORMAT_BPTC_RGBFU] \
				or img.decompress() != OK:
			return null
	img.clear_mipmaps()
	match img.get_format():
		Image.FORMAT_RGB8:
			pass
		Image.FORMAT_RGBA8:
			if img.detect_alpha() == Image.ALPHA_NONE:
				img.convert(Image.FORMAT_RGB8)
		Image.FORMAT_L8:
			img.convert(Image.FORMAT_RGB8)
		Image.FORMAT_LA8:
			img.convert(Image.FORMAT_RGBA8)
		_:
			return null
	return img


# Packs what is waiting, each on a thread of its own.
func _pack_waiting() -> void:
	var threads: Array[Thread] = []
	for w in _waiting:
		var th := Thread.new()
		th.start(_pack.bind(w[0], w[1], _exact))
		threads.append(th)
	for th in threads:
		th.wait_to_finish()
	_waiting.clear()


static func _pack(img: Image, file: String, exact: bool) -> void:
	var data := img.save_webp_to_buffer(not exact, QUALITY)
	var f := FileAccess.open(file + ".part", FileAccess.WRITE)
	if f == null:
		return
	f.store_buffer(data)
	f.close()
	DirAccess.rename_absolute(file + ".part", file)


## Puts the pictures into the glTF file the materials were written to, each
## picture once. Returns how many, or -1 when it could not.
func put_in(glb: String) -> int:
	_pack_waiting()
	if _roles.is_empty():
		return 0
	var f := FileAccess.open(glb, FileAccess.READ)
	if f == null or f.get_length() < 28 or f.get_32() != 0x46546C67:
		return -1
	f.get_32()
	f.get_32()
	var json_len := f.get_32()
	f.get_32()
	var j = JSON.parse_string(f.get_buffer(json_len).get_string_from_utf8())
	var bin_len := f.get_32()
	f.get_32()
	if not j is Dictionary or not j.get("materials") is Array:
		return -1
	var bin_at := f.get_position()
	for k in ["images", "textures", "bufferViews"]:
		if not j.get(k) is Array:
			j[k] = []
	var wanted := {}
	for m: BaseMaterial3D in _roles:
		wanted[str(m.resource_name)] = _roles[m]
	var end := bin_len + (4 - bin_len % 4) % 4
	var parts: Array = []          # the packed files, in the order they go in
	var image_of := {}             # a packed file -> its place among the images
	var by_content := {}
	var texture_of := {}
	for mat: Dictionary in j.materials:
		var roles: Dictionary = wanted.get(str(mat.get("name", "")), {})
		for role in roles:
			var file: String = roles[role]
			if not image_of.has(file):
				# (Two models' pictures can be the same one.)
				var same := FileAccess.get_md5(file)
				if same == "":
					return -1
				if not by_content.has(same):
					var size := FileAccess.get_file_as_bytes(file).size()
					j.bufferViews.append({"buffer": 0, "byteOffset": end, "byteLength": size})
					j.images.append({"bufferView": j.bufferViews.size() - 1, "mimeType": "image/webp", "name": "%s_%s" % [mat.name, role]})
					by_content[same] = j.images.size() - 1
					parts.append(file)
					end += size + (4 - size % 4) % 4
				image_of[file] = by_content[same]
			for info: Dictionary in _where(mat, role):
				var old: Dictionary = j.textures[int(info.index)]
				var key := "%d:%d" % [image_of[file], int(old.get("sampler", -1))]
				if not texture_of.has(key):
					var fresh := {"extensions": {"EXT_texture_webp": {"source": image_of[file]}}}
					if old.has("sampler"):
						fresh["sampler"] = old.sampler
					j.textures.append(fresh)
					texture_of[key] = j.textures.size() - 1
				info["index"] = texture_of[key]
	for k in ["extensionsUsed", "extensionsRequired"]:
		var names: Array = j.get(k, [])
		if not "EXT_texture_webp" in names:
			names.append("EXT_texture_webp")
		j[k] = names
	(j.buffers[0] as Dictionary)["byteLength"] = end
	var json := JSON.stringify(_whole(j)).to_utf8_buffer()
	while json.size() % 4 != 0:
		json.append(0x20)
	var w := FileAccess.open(glb + ".new", FileAccess.WRITE)
	if w == null:
		return -1
	for n in [0x46546C67, 2, 12 + 8 + json.size() + 8 + end, json.size(), 0x4E4F534A]:
		w.store_32(n)
	w.store_buffer(json)
	w.store_32(end)
	w.store_32(0x004E4942)
	f.seek(bin_at)
	var left := bin_len
	while left > 0:
		var piece := f.get_buffer(mini(left, 1 << 24))
		if piece.is_empty():
			return -1
		w.store_buffer(piece)
		left -= piece.size()
	f.close()
	_fill(w, bin_len)
	for file in parts:
		var data := FileAccess.get_file_as_bytes(file)
		w.store_buffer(data)
		_fill(w, data.size())
	var ok := w.get_error() == OK
	w.close()
	if not ok or DirAccess.rename_absolute(glb + ".new", glb) != OK:
		return -1
	_tidy(image_of)
	return parts.size()


static func _fill(w: FileAccess, size: int) -> void:
	for i in (4 - size % 4) % 4:
		w.store_8(0)


# Where a material names the picture for a role.
static func _where(mat: Dictionary, role: String) -> Array:
	var pbr: Dictionary = mat.get("pbrMetallicRoughness", {})
	var at: Array = {"color": [pbr.get("baseColorTexture")], "normal": [mat.get("normalTexture")], "glow": [mat.get("emissiveTexture")],
		"orm": [pbr.get("metallicRoughnessTexture"), mat.get("occlusionTexture")]}[role]
	return at.filter(func(i): return i is Dictionary and i.has("index"))


# Reading JSON makes every number a decimal; glTF's places and counts are whole.
static func _whole(v: Variant) -> Variant:
	if v is float:
		return int(v) if v == floorf(v) and absf(v) < 9.0e15 else v
	if v is Dictionary:
		for k in v:
			v[k] = _whole(v[k])
	elif v is Array:
		for i in v.size():
			v[i] = _whole(v[i])
	return v


# Lets go of the pictures packed longest ago when there are too many of them.
func _tidy(in_use: Dictionary) -> void:
	var all: Array = []
	var total := 0
	for name in DirAccess.get_files_at(_dir):
		var path := _dir.path_join(name)
		var f := FileAccess.open(path, FileAccess.READ)
		var size := f.get_length() if f else 0
		total += size
		if not in_use.has(path):
			all.append([FileAccess.get_modified_time(path), path, size])
	if total <= KEPT:
		return
	all.sort()
	for a in all:
		if total <= KEPT * 3 / 4:
			break
		DirAccess.remove_absolute(a[1])
		total -= int(a[2])
