@tool
extends RefCounted

# Packs: the user's own library, or part of it, as a single .zip file: to put
# on computers without internet, to give to colleagues, to offer for download.
#
# Inside are the library's own folders, so a pack may as well be unpacked into
# the library folder by hand; Oriel takes it up when it opens next:
#
#   furniture/ plants/ ...   the models, as they are, each with its licence
#   skies/                   the skies, each with its licence
#   online/packs/<name>/     the materials' pictures (every computer makes
#                            presets of them that suit its own graphics card)
#   online/packs/<name>.json what is in it
#
# Only what may be passed on goes in: what is CC0, under a Creative Commons
# licence that allows it, or the user's own work. BlendKit's models stay out.
# And from a pack only what a library is made of comes out: a model that
# carries a program inside it does not.

const GnAssets := preload("res://addons/genesis/core/gn_assets.gd")
const GnOnline := preload("res://addons/genesis/core/gn_online.gd")

const LISTS := "online/packs/"
const KINDS := ["models", "materials", "skies"]
## The largest a pack may be: beyond it, some programs cannot unpack a .zip.
const MOST_BYTES := 3900000000


## Whether something under this licence may be handed to others.
static func may_pass_on(licence: String) -> bool:
	var l := licence.strip_edges().to_upper()
	return l.begins_with("CC0") or l.begins_with("CC-BY-4") or l.begins_with("CC-BY-3") or l.begins_with("CC-BY-SA") or l.begins_with("CC BY") \
		or l == "OWN WORK" or l.begins_with("MIT")


# ------------------------------------------------------------------ making one

## Writes the library (`kinds` of it, and of models only these `categories`
## when some are given) as a pack. `progress` gets (done, total, name).
## Returns {"error": "", "models", "materials", "skies", "left_out": [names], "bytes"}.
static func make(dest: String, kinds: Array, host: Node, progress := Callable(), cancelled := Callable(), categories := []) -> Dictionary:
	var out := {"error": "", "models": 0, "materials": 0, "skies": 0, "left_out": [], "bytes": 0}
	var lib := GnOnline.library()
	var name := dest.get_file().get_basename().validate_filename().replace(" ", "-")
	var by_result := {}
	var known: Dictionary = GnOnline.manifest().assets
	for k in known:
		for p in [known[k].get("result", "")] + known[k].get("results", []):
			by_result[_short(str(p))] = k
	# What goes in: [kind, its file, its name].
	var jobs: Array = []
	if "models" in kinds:
		for a in GnAssets.scan().assets:
			if a.user and (categories.is_empty() or a.category in categories):
				if may_pass_on(str(a.license.get("license", ""))):
					jobs.append(["models", a.path, a.label()])
				else:
					out.left_out.append(a.label())
	if "materials" in kinds:
		for p in GnOnline.user_materials():
			var l := _licence_of(p)
			if may_pass_on(str(l.get("license", ""))):
				jobs.append(["materials", p, p.get_file().get_basename()])
			else:
				out.left_out.append(p.get_file().get_basename())
	var skies := lib.path_join("skies")
	if "skies" in kinds and DirAccess.dir_exists_absolute(skies):
		for f in DirAccess.get_files_at(skies):
			if f.get_extension().to_lower() in ["hdr", "exr"]:
				if may_pass_on(str(_licence_of(skies.path_join(f)).get("license", ""))):
					jobs.append(["skies", skies.path_join(f), f.get_basename()])
				else:
					out.left_out.append(f.get_basename())
	if jobs.is_empty():
		out.error = "There is nothing in your library that may be passed on yet." if not out.left_out.is_empty() else "Your library is empty."
		return out
	var tmp := dest + ".part"
	DirAccess.make_dir_recursive_absolute(dest.get_base_dir())
	var zip := ZIPPacker.new()
	if zip.open(tmp) != OK:
		out.error = "%s could not be written." % dest
		return out
	var list := {"schema": 1, "name": name, "made": Time.get_date_string_from_system(), "assets": {}}
	for i in jobs.size():
		var kind: String = jobs[i][0]
		var file: String = jobs[i][1]
		if progress.is_valid():
			progress.call(i, jobs.size(), str(jobs[i][2]))
		if cancelled.is_valid() and cancelled.call():
			out.error = "Stopped."
			break
		var key: String = by_result.get(_short(file), "own:%s" % file.trim_prefix(lib + "/").get_basename())
		var entry: Dictionary = known.get(key, {}).duplicate(true)
		if kind == "materials":
			var got: Dictionary = await GnOnline._aside(_pictures_of.bind(file))
			if got.maps.is_empty() and not got.has("colour"):
				out.left_out.append(str(jobs[i][2]))
				continue
			var l := _licence_of(file)
			var maps := {}
			for w in got.maps:
				var at := "%s%s/%s_%s.webp" % [LISTS, name, file.get_file().get_basename(), w]
				if not _put(zip, at, got.maps[w], out):
					break
				maps[w] = at
			if got.has("colour"):
				maps["color"] = got.colour
			entry.merge({"source": "own", "name": got.name, "license": l.get("license", ""), "author": l.get("author", ""), "url": l.get("source", "")})
			entry.merge({"id": file.get_file().get_basename(), "kind": "materials", "state": "downloaded",
				"pending": {"maps": maps, "tile": got.tile}, "files": maps.values().filter(func(v): return v is String)}, true)
			entry.erase("result")
			entry.erase("results")
			list.assets[key] = entry
		else:
			for f in [file, file.get_basename() + ".license.json"]:
				if FileAccess.file_exists(f):
					_put(zip, f.trim_prefix(lib + "/"), FileAccess.get_file_as_bytes(f), out)
			if known.has(key) and not list.assets.has(key):
				entry["result"] = file.trim_prefix(lib + "/")
				entry["results"] = entry.get("results", []).map(func(p): return _short(str(p)))
				entry["files"] = []
				list.assets[key] = entry
		out[kind] += 1
		if out.error != "":
			break
		if out.bytes > MOST_BYTES:
			out.error = "That is more than a pack can hold. Make one of the models and one of the materials."
			break
		await host.get_tree().process_frame
	if out.error == "":
		_put(zip, "%s%s.json" % [LISTS, name], JSON.stringify(list, " ").to_utf8_buffer(), out, true)
	zip.close()
	if out.error == "":
		if FileAccess.file_exists(dest):
			DirAccess.remove_absolute(dest)
		if DirAccess.rename_absolute(tmp, dest) != OK:
			out.error = "%s could not be written." % dest
	if out.error != "" and FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(tmp)
	return out


# A thing in the library by its folder and name: a library that was moved, or
# came in a pack, may say in its records where it used to be.
static func _short(path: String) -> String:
	return path.get_base_dir().get_file().path_join(path.get_file())


static func _put(zip: ZIPPacker, at: String, data: PackedByteArray, out: Dictionary, squeeze := false) -> bool:
	# (Models and pictures are squeezed already.)
	zip.compression_level = ZIPPacker.COMPRESSION_DEFAULT if squeeze or at.get_extension() in ["hdr", "json"] else ZIPPacker.COMPRESSION_NONE
	if zip.start_file(at) != OK or zip.write_file(data) != OK or zip.close_file() != OK:
		out.error = "The pack could not be written. Is the disk full?"
		return false
	out.bytes += data.size()
	return true


static func _licence_of(file: String) -> Dictionary:
	var side := file.get_basename() + ".license.json"
	var d = JSON.parse_string(FileAccess.get_file_as_string(side)) if FileAccess.file_exists(side) else null
	return d if d is Dictionary else {}


# A material preset's pictures as WebP: {"name", "tile": metres, "maps":
# {albedo, normal, ...: bytes}, "colour": [r, g, b] when it is a flat colour}.
static func _pictures_of(file: String) -> Dictionary:
	var out := {"name": file.get_file().get_basename(), "tile": 2.0, "maps": {}}
	var m := ResourceLoader.load(file, "", ResourceLoader.CACHE_MODE_IGNORE) as BaseMaterial3D
	if m == null:
		return out
	if m.resource_name != "":
		out.name = m.resource_name
	out.tile = 1.0 / maxf(m.uv1_scale.x, 0.001)
	for w in [["albedo", m.albedo_texture], ["normal", m.normal_texture], ["roughness", m.roughness_texture], ["ao", m.ao_texture], ["height", m.heightmap_texture]]:
		var img: Image = (w[1] as Texture2D).get_image() if w[1] is Texture2D else null
		if img == null or img.is_empty():
			continue
		img = img.duplicate()
		if img.is_compressed() and img.decompress() != OK:
			continue
		img.clear_mipmaps()
		# (A normal map is read with care by every light; the others less so.)
		out.maps[w[0]] = img.save_webp_to_buffer(true, 0.9 if w[0] == "normal" else 0.85)
	if not out.maps.has("albedo"):
		var c := m.albedo_color.srgb_to_linear()
		out["colour"] = [c.r, c.g, c.b]
	return out


# ------------------------------------------------------------------ taking one in

## Unpacks a pack into the library; what the library has already is left as it
## is. (GnOnline.import_pending then makes presets of its materials.)
## Returns {"error": "", "new": files, "kept": files, "left_out": [names]}.
static func unpack(file: String, host: Node, progress := Callable(), cancelled := Callable()) -> Dictionary:
	var out := {"error": "", "new": 0, "kept": 0, "left_out": []}
	var zip := ZIPReader.new()
	if zip.open(file) != OK:
		out.error = "%s could not be opened. Is it whole? A pack that came in parts has to be joined first." % file.get_file()
		return out
	var names := zip.get_files()
	var top := ""
	var lists: Array = []
	for n in names:
		var at := n.find(LISTS)
		if at >= 0 and n.get_extension() == "json" and n.count("/", at) == 2:
			top = n.substr(0, at)
			lists.append(n)
	if lists.is_empty():
		zip.close()
		out.error = "%s is not a pack of Oriel's. (To bring in models, use Objects > Add a model.)" % file.get_file()
		return out
	var lib := GnOnline.library()
	# The list goes last: a pack that stops halfway is not taken for a whole one.
	var order: Array = Array(names).filter(func(n): return not n in lists and not str(n).ends_with("/")) + lists
	for i in order.size():
		if cancelled.is_valid() and cancelled.call():
			out.error = "Stopped."
			break
		var n: String = order[i]
		var rel := n.trim_prefix(top)
		if progress.is_valid() and i % 5 == 0:
			progress.call(i, order.size(), rel.get_file().get_basename().trim_suffix(".license").replace("_", " "))
		if not n.begins_with(top) or not _belongs(rel):
			out.left_out.append(rel)
			continue
		var dest := lib.path_join(rel)
		if FileAccess.file_exists(dest) and not n in lists:
			out.kept += 1
			continue
		var data := zip.read_file(n)
		if data.is_empty():
			out.error = "%s is damaged: %s could not be read." % [file.get_file(), rel.get_file()]
			break
		if rel.get_extension() == "scn" and not is_only_a_model(data):
			out.left_out.append(rel)
			continue
		DirAccess.make_dir_recursive_absolute(dest.get_base_dir())
		var f := FileAccess.open(dest + ".part", FileAccess.WRITE)
		if f == null or not f.store_buffer(data):
			out.error = "%s could not be written. Is the disk full?" % dest
			if f:
				f.close()
				DirAccess.remove_absolute(dest + ".part")
			break
		f.close()
		if FileAccess.file_exists(dest):
			DirAccess.remove_absolute(dest)
		DirAccess.rename_absolute(dest + ".part", dest)
		out.new += 1
		if i % 4 == 0:
			await host.get_tree().process_frame
	zip.close()
	return out


## Whether a file in a pack is something a library has, in a place a library has it.
static func _belongs(rel: String) -> bool:
	if rel.contains("..") or rel.contains("\\") or rel.contains(":") or rel.is_absolute_path() or rel.simplify_path() != rel:
		return false
	var ext := rel.get_extension().to_lower()
	var folder := rel.get_slice("/", 0)
	if rel.begins_with(LISTS):
		return ext in ["webp", "jpg", "jpeg", "png", "json"]
	if rel.count("/") != 1:
		return false
	if folder == "skies":
		return ext in ["hdr", "exr"] or rel.ends_with(".license.json")
	return folder in GnAssets.CATEGORIES and (ext == "scn" or rel.ends_with(".license.json"))


## Whether a scene file holds a model and no program: a script in it would run
## as soon as it is opened. (Read from the file itself, without opening it.)
static func is_only_a_model(data: PackedByteArray) -> bool:
	var plain := data
	if data.size() < 24:
		return false
	var magic := data.slice(0, 4).get_string_from_ascii()
	if magic == "RSCC":
		plain = _unsqueezed(data)
	elif magic != "RSRC":
		return false
	if plain.is_empty():
		return false
	# "Script", wherever it is written: every kind of script has it in its name.
	var word := "Script".to_ascii_buffer()
	var at := plain.find(word[0])
	while at >= 0 and at <= plain.size() - word.size():
		var same := true
		for i in range(1, word.size()):
			if plain[at + i] != word[i]:
				same = false
				break
		if same:
			return false
		at = plain.find(word[0], at + 1)
	return true


# The engine's squeezed resource files: a header, the size of each block, the blocks.
static func _unsqueezed(data: PackedByteArray) -> PackedByteArray:
	var mode := data.decode_u32(4)
	var block := data.decode_u32(8)
	var total := data.decode_u32(12)
	if block <= 0 or block > 1 << 26 or total > 1 << 30:
		return PackedByteArray()
	var blocks := total / block + 1
	var at := 16 + blocks * 4
	var out := PackedByteArray()
	if at > data.size():
		return out
	for i in blocks:
		var size := data.decode_u32(16 + i * 4)
		var want := block if i < blocks - 1 else total % block
		if at + size > data.size():
			return PackedByteArray()
		if want > 0:
			out.append_array(data.slice(at, at + size).decompress(want, mode))
		at += size
	return out if out.size() == total else PackedByteArray()
