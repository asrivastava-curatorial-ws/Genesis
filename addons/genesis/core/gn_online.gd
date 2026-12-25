@tool
extends RefCounted

# Assets from the internet, into the user's own library, where every project
# can use them and where they stay: models, materials and skies from
#   BlendKit    (see gn_blendkit.gd)              free and paid, royalty-free or CC0
#   Poly Haven  api.polyhaven.com                 CC0 (powered by Poly Haven)
#   ambientCG   ambientcg.com                     CC0
#
# Everything downloaded is kept: the original files under library/online/,
# and what the program uses (a library model, a material preset, a sky) in
# the library beside the user's own. A record of each asset, with its source,
# author and licence, is library/online/manifest.json, written after every
# asset (never half-written, see _save_manifest). Downloads resume after a
# stop, wait out a server's limits, and are checked against the checksums the
# sources publish (gn_download.gd), so nothing is lost and nothing is fetched
# twice. The starter pack downloads the most useful skies, materials and
# models in one go; tools/oriel_assets.py does the same from a terminal.

const GnDownload := preload("res://addons/genesis/core/gn_download.gd")
const GnHost := preload("res://addons/genesis/core/gn_host.gd")
const GnPaths := preload("res://addons/genesis/core/gn_paths.gd")
const GnPress := preload("res://addons/genesis/core/gn_press.gd")
const GnAssets := preload("res://addons/genesis/core/gn_assets.gd")
const GnBlender := preload("res://addons/genesis/core/gn_blender.gd")

const PH_API := "https://api.polyhaven.com"
const PH_THUMB := "https://cdn.polyhaven.com/asset_img/thumbs/%s.png?width=256&height=256"
const ACG_API := "https://ambientcg.com/api/v3/assets"
const ACG_GET := "https://ambientcg.com/get?file=%s_%s.zip"
const STARTER := "res://addons/genesis/data/starter_pack.json"
const KINDS := ["models", "materials", "skies"]
const SOURCES := {"blendkit": "BlendKit", "polyhaven": "Poly Haven", "ambientcg": "ambientCG"}

# Where a model of Poly Haven's belongs in the library: by its place in Poly
# Haven's own tree when it has one ("Furniture/Seating/Sofas & Couches"),
# else by the words it is filed under, the telling ones first.
# (tools/oriel_assets.py has the same.)
const PH_TREE := [["Nature/Trees", "trees"], ["Nature/", "plants"], ["Furniture", "furniture"], ["Lighting", "lighting"],
	["Vehicles & Transport/Road", "vehicles"], ["Vehicles & Transport/Watercraft/Sailing", "boats"], ["Architecture", "architecture"]]
const PH_WORDS := [["trees", "trees"], ["lighting", "lighting"], ["furniture", "furniture"], ["seating", "furniture"], ["table", "furniture"],
	["shelves", "furniture"], ["bed", "furniture"], ["vehicle", "vehicles"], ["ships", "boats"], ["buildings", "architecture"],
	["building", "architecture"], ["architecture", "architecture"], ["plants", "plants"], ["flowers", "plants"], ["nature", "plants"]]


static func ph_category(words: Array, place := "") -> String:
	for t in PH_TREE:
		if place.begins_with(t[0]):
			return t[1]
	if place == "":
		for t in PH_WORDS:
			if t[0] in words:
				return t[1]
	return "props"


static func library() -> String:
	return GnHost.user_library_dir()


## Poly Haven's addresses (tests point them at a local stand-in).
static func _ph_api() -> String:
	var e := OS.get_environment("ORIEL_POLYHAVEN_API")
	return e if e != "" else PH_API


static func _ph_thumb(id: String) -> String:
	var e := OS.get_environment("ORIEL_POLYHAVEN_THUMBS")
	return (e + "/%s.png" % id) if e != "" else PH_THUMB % id


static func online_dir() -> String:
	return library().path_join("online")


# ------------------------------------------------------------------ the record

# The record as it was read last, and what file that was: with thousands of
# assets in it, it is not read again for every question.
static var _read := {}
static var _read_from := ""


static func manifest() -> Dictionary:
	var p := online_dir().path_join("manifest.json")
	if FileAccess.file_exists(p):
		var stamp := "%s|%d|%d" % [p, FileAccess.get_modified_time(p), FileAccess.get_size(p)]
		if stamp == _read_from:
			return _read
		var d = JSON.parse_string(FileAccess.get_file_as_string(p))
		if d is Dictionary and d.get("assets") is Dictionary:
			_read = d
			_read_from = stamp
			return d
	return {"schema": 1, "assets": {}}


static func key(source: String, id: String) -> String:
	return "%s:%s" % [source, id]


static func have(source: String, id: String) -> bool:
	var e: Dictionary = manifest().assets.get(key(source, id), {})
	return str(e.get("state", "")) == "complete" and e.has("result")


static func _record(entry: Dictionary) -> void:
	var m := manifest()
	m.assets[key(str(entry.source), str(entry.id))] = entry
	_save_manifest(m)


## Written to a new file and then moved over the old one, with the old one
## kept as .bak: a crash, a full disk or a stop never leaves a broken record.
static func _save_manifest(m: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(online_dir())
	var p := online_dir().path_join("manifest.json")
	var tmp := p + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(m, "  "))
	f.close()
	if FileAccess.file_exists(p):
		DirAccess.copy_absolute(p, p + ".bak")
		DirAccess.remove_absolute(p)
	DirAccess.rename_absolute(tmp, p)
	_read = m
	_read_from = "%s|%d|%d" % [p, FileAccess.get_modified_time(p), FileAccess.get_size(p)]


# ------------------------------------------------------------------ searching

## Searches one source. Returns {"error": "", "items": [{source, id, name,
## kind, author, license, thumb_url, ...}]}.
static func search(source: String, kind: String, text: String, host: Node, free_only := true, everything := false) -> Dictionary:
	match source:
		"polyhaven":
			return await _ph_search(kind, text, host, 100000 if everything else 120)
		"ambientcg":
			return await _acg_all(kind, host) if everything else await _acg_search(kind, text, host)
		"blendkit":
			var Bk = load("res://addons/genesis/core/gn_blendkit.gd")
			return await Bk.search(host, kind, text, free_only)
	return {"error": "Unknown source.", "items": []}


static func _ph_type(kind: String) -> String:
	return {"skies": "hdris", "materials": "textures", "models": "models"}.get(kind, "hdris")


## Poly Haven's list of every asset of a type, kept for a day.
static func _ph_list(kind: String, host: Node) -> Dictionary:
	var cache := GnPaths.cache_dir("polyhaven").path_join("%s.json" % _ph_type(kind))
	if FileAccess.file_exists(cache) and Time.get_unix_time_from_system() - FileAccess.get_modified_time(cache) < 86400:
		var d = JSON.parse_string(FileAccess.get_file_as_string(cache))
		if d is Dictionary:
			return d
	var data = await GnDownload.get_json("%s/assets?t=%s" % [_ph_api(), _ph_type(kind)], host)
	if data is Dictionary:
		DirAccess.make_dir_recursive_absolute(cache.get_base_dir())
		var f := FileAccess.open(cache, FileAccess.WRITE)
		f.store_string(JSON.stringify(data))
		f.close()
		return data
	return {}


static func _ph_search(kind: String, text: String, host: Node, most := 120) -> Dictionary:
	var all := await _ph_list(kind, host)
	if all.is_empty():
		return {"error": "Poly Haven could not be reached. Check the internet connection.", "items": []}
	var words := text.to_lower().split(" ", false)
	var items: Array = []
	for id in all:
		var a: Dictionary = all[id]
		var hay := ("%s %s %s %s" % [id, a.get("name", ""), " ".join(a.get("tags", [])), " ".join(a.get("categories", []))]).to_lower()
		var ok := true
		for w in words:
			ok = ok and hay.contains(w)
		if not ok:
			continue
		var authors: Dictionary = a.get("authors", {}) if a.get("authors") is Dictionary else {}
		items.append({"source": "polyhaven", "id": id, "name": str(a.get("name", id)), "kind": kind,
			"author": ", ".join(authors.keys()), "license": "CC0-1.0", "free": true,
			"thumb_url": _ph_thumb(id), "categories": a.get("categories", []), "place": str(a.get("category", "")), "tags": a.get("tags", []),
			"dimensions": a.get("dimensions", []), "popularity": int(a.get("download_count", 0))})
	items.sort_custom(func(x, y): return x.popularity > y.popularity)
	return {"error": "", "items": items.slice(0, most)}


static func _acg_type(kind: String) -> String:
	return {"skies": "hdri", "materials": "material", "models": "3d-model"}.get(kind, "material")


## Everything ambientCG has of a kind, a hundred at a time.
static func _acg_all(kind: String, host: Node) -> Dictionary:
	var items: Array = []
	var seen := {}
	for page in 60:
		var r: Dictionary = await _acg_search(kind, "", host, page * 100)
		if str(r.error) != "":
			return {"error": "" if not items.is_empty() else r.error, "items": items}
		var fresh := 0
		for it in r.items:
			if not seen.has(it.id):
				seen[it.id] = true
				items.append(it)
				fresh += 1
		if fresh == 0 or r.items.size() < 100:
			break
	return {"error": "", "items": items}


static func _acg_api() -> String:
	var e := OS.get_environment("ORIEL_AMBIENTCG_API")
	return e if e != "" else ACG_API


## Particular ones of ambientCG's, by their names.
static func _acg_these(kind: String, ids: Array, host: Node) -> Dictionary:
	var items: Array = []
	for at_ in range(0, ids.size(), 50):
		var r: Dictionary = await _acg_ask("id=" + ",".join(PackedStringArray(ids.slice(at_, at_ + 50))), kind, host)
		if str(r.error) != "":
			return r
		items.append_array(r.items)
	return {"error": "", "items": items}


static func _acg_search(kind: String, text: String, host: Node, from := 0) -> Dictionary:
	var q := "type=%s&sort=popular" % _acg_type(kind)
	if from > 0:
		q += "&offset=%d" % from
	if text.strip_edges() != "":
		q += "&q=" + text.strip_edges().uri_encode()
	return await _acg_ask(q, kind, host)


static func _acg_ask(question: String, kind: String, host: Node) -> Dictionary:
	var data = await GnDownload.get_json("%s?%s&limit=100&include=title,thumbnails,downloads,dimensions,tags" % [_acg_api(), question], host)
	if data == null:
		return {"error": "ambientCG could not be reached. Check the internet connection.", "items": []}
	var list: Array = []
	if data is Dictionary:
		for k in ["assets", "foundAssets", "results"]:
			if data.get(k) is Array:
				list = data[k]
				break
	elif data is Array:
		list = data
	var items: Array = []
	for a in list:
		if not a is Dictionary:
			continue
		var id := str(a.get("id", a.get("assetId", "")))
		if id == "":
			continue
		items.append({"source": "ambientcg", "id": id, "name": str(a.get("title", a.get("displayName", id))), "kind": kind,
			"author": "ambientCG", "license": "CC0-1.0", "free": true, "thumb_url": _first_image(a.get("thumbnails", a.get("previewImage", {}))),
			"downloads": a.get("downloads", null), "dimensions": a.get("dimensions", null)})
	return {"error": "", "items": items}


static func _first_image(v: Variant) -> String:
	if v is String and (v.ends_with(".png") or v.ends_with(".jpg") or v.contains(".png?") or v.contains(".jpg?")):
		return v
	if v is Dictionary:
		for k in v:
			var s := _first_image(v[k])
			if s != "":
				return s
	if v is Array:
		for x in v:
			var s := _first_image(x)
			if s != "":
				return s
	return ""


## A thumbnail as a texture, fetched once and kept in the cache.
static func thumbnail(item: Dictionary, host: Node) -> Texture2D:
	var path := ""
	if item.source == "blendkit":
		var Bk = load("res://addons/genesis/core/gn_blendkit.gd")
		path = Bk.thumbnail(str(item.get("base_id", "")))
	if path == "" and str(item.get("thumb_url", "")) != "":
		path = GnPaths.cache_dir("thumbs_online").path_join("%s_%s.img" % [item.source, str(item.id).validate_filename()])
		if not FileAccess.file_exists(path):
			var r: Dictionary = await GnDownload.fetch(str(item.thumb_url), path, host, {})
			if not r.ok:
				return null
	if path == "" or not FileAccess.file_exists(path):
		return null
	var img := Image.new()
	var bytes := FileAccess.get_file_as_bytes(path)
	var err := img.load_png_from_buffer(bytes)
	if err != OK:
		err = img.load_jpg_from_buffer(bytes)
	if err != OK:
		err = img.load_webp_from_buffer(bytes)
	if err != OK:
		return null
	if img.get_width() > 256:
		img.resize(256, int(256.0 * img.get_height() / img.get_width()))
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------------------ downloading

## Downloads an asset and puts it in the library. `res`: "1k", "2k", "4k".
## Returns {"error": "", "result": what the library got, "label": its name}.
static func get_asset(item: Dictionary, res: String, host: Node, progress := Callable(), cancelled := Callable()) -> Dictionary:
	if have(str(item.source), str(item.id)):
		var e: Dictionary = manifest().assets[key(str(item.source), str(item.id))]
		return {"error": "", "result": e.result, "label": e.get("name", item.name), "already": true}
	_record({"source": item.source, "id": item.id, "name": item.name, "kind": item.kind, "state": "downloading",
		"license": item.get("license", ""), "author": item.get("author", ""), "started": Time.get_datetime_string_from_system()})
	var r: Dictionary
	match str(item.source):
		"polyhaven":
			r = await _ph_get(item, res, host, progress, cancelled)
		"ambientcg":
			r = await _acg_get(item, res, host, progress, cancelled)
		"blendkit":
			r = await _bk_get(item, host, progress)
		_:
			r = {"error": "Unknown source."}
	if leaving and str(r.get("error", "")) == "" and str(r.get("result", "")) == "":
		r = {"error": "Stopped."}
	if str(r.get("error", "")) != "":
		var m := manifest()
		var e: Dictionary = m.assets.get(key(str(item.source), str(item.id)), {})
		e["state"] = "partial"
		e["last_error"] = r.error
		m.assets[key(str(item.source), str(item.id))] = e
		_save_manifest(m)
		return {"error": r.error, "result": "", "label": item.name}
	var bytes := 0
	for f in r.get("files", []):
		bytes += FileAccess.get_size(str(f))
	var whole := {"source": item.source, "id": item.id, "name": item.name, "kind": item.kind, "state": "complete",
		"license": item.get("license", ""), "author": item.get("author", ""), "result": r.result, "results": r.get("results", []),
		"files": r.get("files", []), "added": Time.get_datetime_string_from_system(), "url": _page(item)}
	_let_go(whole)
	_record(whole)
	return {"error": "", "result": r.result, "label": item.name, "bytes": bytes}


static func _page(item: Dictionary) -> String:
	if str(item.get("page", "")) != "":
		return str(item.page)
	match str(item.source):
		"polyhaven":
			return "https://polyhaven.com/a/" + str(item.id)
		"ambientcg":
			return "https://ambientcg.com/view?id=" + str(item.id)
		"blendkit":
			return "https://www.blendkit.com/asset-gallery-detail/%s/" % str(item.get("id", ""))
	return ""


static func _licence_record(item: Dictionary) -> Dictionary:
	var r := {"license": str(item.get("license", "CC0-1.0")), "author": str(item.get("author", "")),
		"source": _page(item), "attribution": "" if str(item.get("license", "CC0-1.0")) == "CC0-1.0" else
		"%s by %s, from %s (%s)" % [item.name, item.get("author", "its author"), SOURCES.get(item.source, item.source), item.get("license", "")]}
	# What it is, for the library's search and order.
	if str(item.get("place", "")) != "":
		r["group"] = str(item.place).get_slice("/", item.place.get_slice_count("/") - 1)
	if item.get("tags") is Array and not (item.tags as Array).is_empty():
		r["tags"] = (item.tags as Array).slice(0, 24)
	return r


static func _write_licence(path: String, item: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_licence_record(item), "  "))
		f.close()


static func _ph_get(item: Dictionary, res: String, host: Node, progress: Callable, cancelled: Callable) -> Dictionary:
	var files = await GnDownload.get_json("%s/files/%s" % [_ph_api(), item.id], host)
	if not files is Dictionary:
		return {"error": "Poly Haven did not list the files of %s." % item.name}
	var src := online_dir().path_join("polyhaven").path_join(str(item.id))
	var opts := {"progress": progress, "cancelled": cancelled}
	match str(item.kind):
		"skies":
			var f := _pick(files.get("hdri", {}), res, ["hdr", "exr"])
			if f.is_empty():
				return {"error": "No sky file at %s." % res}
			var dest := library().path_join("skies").path_join("%s.hdr" % str(item.id))
			opts.merge({"md5": f.get("md5", ""), "size": f.get("size", 0)}, true)
			var r: Dictionary = await GnDownload.fetch(str(f.url), dest, host, opts)
			if not r.ok:
				return {"error": r.error}
			_write_licence(dest.get_basename() + ".license.json", item)
			return {"result": dest, "files": [dest]}
		"materials":
			var maps := {}
			for m in [["albedo", ["Diffuse", "diff"]], ["normal", ["nor_gl"]], ["roughness", ["Rough", "rough"]], ["ao", ["AO", "ao"]],
					["height", ["Displacement", "disp"]]]:
				for name in m[1]:
					var f := _pick(files.get(name, {}), res, ["jpg", "png"])
					if f.is_empty():
						continue
					var dest := src.path_join("%s_%s.%s" % [item.id, m[0], str(f.url).get_extension()])
					opts.merge({"md5": f.get("md5", ""), "size": f.get("size", 0)}, true)
					var r: Dictionary = await GnDownload.fetch(str(f.url), dest, host, opts)
					if not r.ok:
						return {"error": r.error}
					maps[m[0]] = dest
					break
			if not maps.has("albedo"):
				return {"error": "No colour map at %s." % res}
			var tile := 2.0
			var dims = item.get("dimensions", [])
			if dims is Array and dims.size() >= 1 and float(dims[0]) > 0.0:
				tile = float(dims[0]) / 1000.0
			return {"result": await _aside(make_material.bind(str(item.id), maps, tile, item)), "files": maps.values()}
		"models":
			var g: Dictionary = files.get("gltf", {})
			var f := _pick(g, res, ["gltf"])
			if f.is_empty():
				return {"error": "No glTF at %s." % res}
			var main := src.path_join(str(f.url).get_file().get_slice("?", 0))
			opts.merge({"md5": f.get("md5", ""), "size": f.get("size", 0)}, true)
			var r: Dictionary = await GnDownload.fetch(str(f.url), main, host, opts)
			if not r.ok:
				return {"error": r.error}
			var got := [main]
			var inc: Dictionary = f.get("include", {}) if f.get("include") is Dictionary else {}
			for rel in inc:
				var part: Dictionary = inc[rel]
				var dest := src.path_join(str(rel))
				var r2: Dictionary = await GnDownload.fetch(str(part.url), dest, host,
					{"md5": part.get("md5", ""), "size": part.get("size", 0), "progress": progress, "cancelled": cancelled})
				if not r2.ok:
					return {"error": r2.error}
				got.append(dest)
			# Leaves and grilles are pictures cut out along an outline, which comes as a picture of its own.
			var outlines := {}
			var cut := _outlines(files, res, inc)
			for rel in cut:
				var dest := src.path_join(str(rel)).get_base_dir().path_join(str(cut[rel].url).get_file().get_slice("?", 0))
				var r3: Dictionary = await GnDownload.fetch(str(cut[rel].url), dest, host,
					{"md5": cut[rel].get("md5", ""), "size": cut[rel].get("size", 0), "progress": progress, "cancelled": cancelled})
				if not r3.ok:
					return {"error": r3.error}
				got.append(dest)
				outlines[str(rel)] = dest.trim_prefix(src + "/")
			var cat := ph_category(item.get("categories", []), str(item.get("place", "")))
			var add := await _add_model(main, cat, item, host, progress, outlines)
			if str(add.error) != "" and not str(add.error).contains("already has"):
				return {"error": add.error}
			return {"result": add.path, "results": add.get("paths", []), "files": got}
	return {"error": "Unknown kind."}


## A model of more triangles than this that grows is made light first.
const HEAVY := 500000


# How many triangles there are in a .gltf, from its own tables (what a
# source's list says of it is not to be relied on).
static func _triangles_in(file: String) -> int:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(file)) if file.get_extension().to_lower() == "gltf" else null
	if not d is Dictionary:
		return 0
	var tables: Array = d.get("accessors", [])
	var in_mesh: Array = []
	for m in d.get("meshes", []):
		var n := 0
		for p in m.get("primitives", []):
			var i := int(p.get("indices", p.get("attributes", {}).get("POSITION", -1)))
			if i >= 0 and i < tables.size() and int(p.get("mode", 4)) == 4:
				n += int(tables[i].get("count", 0)) / 3
		in_mesh.append(n)
	var all := 0
	for node in d.get("nodes", []):
		var m := int(node.get("mesh", -1))
		if m >= 0 and m < in_mesh.size():
			all += in_mesh[m]
	return all


## The outlines of a Poly Haven model's cut-out pictures: {its colour picture's
## place in the model's folder: the file that has the outline}. (Its glTF comes
## with JPEGs, which cannot hold one: without it a leaf is a card.)
static func _outlines(files: Dictionary, res: String, pictures: Dictionary) -> Dictionary:
	var out := {}
	for at_ in pictures:
		var name := str(at_).get_file().get_basename().to_lower()
		var i := name.rfind("_diff_")
		if i < 0:
			continue
		for word in ["alpha", "opacity"]:
			for k in files:
				if out.has(at_) or not str(k).to_lower().ends_with(word):
					continue
				var f := _pick(files[k], res, ["jpg", "png"])
				if not f.is_empty() and str(f.url).get_file().to_lower().begins_with("%s_%s_" % [name.left(i), word]):
					out[at_] = f
	return out


# Reading JSON makes every number a fraction ("mesh": 0.0), which others who
# read the file do not take for a place in a list: whole ones made whole again.
static func _whole(v: Variant) -> Variant:
	if v is float and v == floorf(v) and absf(v) < 1e15:
		return int(v)
	if v is Array:
		return (v as Array).map(_whole)
	if v is Dictionary:
		var out := {}
		for k in v:
			out[k] = _whole(v[k])
		return out
	return v


# A .gltf with the outlines put into the colour pictures they belong to:
# {"file": the .gltf to read, "made": files that may go afterwards}.
static func _cut_out(gltf: String, outlines: Dictionary) -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(gltf)) if not outlines.is_empty() else null
	var made: Array = []
	if not d is Dictionary:
		return {"file": gltf, "made": made}
	var dir := gltf.get_base_dir()
	for im in d.get("images", []):
		var uri := str(im.get("uri", "")).uri_decode()
		if not outlines.has(uri):
			continue
		var colour := Image.load_from_file(dir.path_join(uri))
		var line := Image.load_from_file(dir.path_join(str(outlines[uri])))
		if colour == null or line == null or colour.is_empty() or line.is_empty():
			continue
		colour.clear_mipmaps()
		line.clear_mipmaps()
		if line.get_size() != colour.get_size():
			line.resize(colour.get_width(), colour.get_height(), Image.INTERPOLATE_LANCZOS)
		colour.convert(Image.FORMAT_RGBA8)
		line.convert(Image.FORMAT_L8)
		var dots := colour.get_data()
		var there := line.get_data()
		for i in there.size():
			dots[i * 4 + 3] = there[i]
		var png := dir.path_join(uri.get_basename() + "_cut.png")
		if Image.create_from_data(colour.get_width(), colour.get_height(), false, Image.FORMAT_RGBA8, dots).save_png(png) == OK:
			made.append(png)
			im["uri"] = png.trim_prefix(dir + "/").uri_encode().replace("%2F", "/")
			im["mimeType"] = "image/png"
	if made.is_empty():
		return {"file": gltf, "made": made}
	var out := gltf.get_basename() + "_cut.gltf"
	var f := FileAccess.open(out, FileAccess.WRITE)
	if f == null:
		return {"file": gltf, "made": made}
	f.store_string(JSON.stringify(_whole(d)))
	f.close()
	made.append(out)
	return {"file": out, "made": made}


# A downloaded model as library items: each version of it one, with its leaves
# cut out, and a tree of millions of triangles made light first (by the
# built-in engine), so that a scene can have dozens of them.
static func _add_model(file: String, cat: String, item: Dictionary, host: Node, progress := Callable(), outlines := {}) -> Dictionary:
	var cut: Dictionary = await _aside(_cut_out.bind(file, outlines))
	file = cut.file
	var light := ""
	var longest := 0.0
	for d in item.get("dimensions", []) if item.get("dimensions") is Array else []:
		longest = maxf(longest, float(d) / 1000.0)
	if cat in ["trees", "plants"] and _triangles_in(file) > HEAVY:
		if progress.is_valid():
			progress.call(0, 0, "Making %s light enough to use often" % item.name)
		light = GnPaths.cache_dir("blend").path_join("%s_light.glb" % str(item.id).validate_filename())
		DirAccess.make_dir_recursive_absolute(light.get_base_dir())
		var r: Dictionary = await GnBlender.convert(host, {"mode": "tree", "input": file, "output": light, "triangles": 300000 if longest < 9.0 else 700000})
		if str(r.get("error", "")) != "" or not FileAccess.file_exists(light):
			print("Oriel library: %s stays as it is: %s" % [item.name, r.get("error", "")])
			light = ""
	var add: Dictionary = await _aside(GnAssets.add_to_user_library.bind(light if light != "" else file, cat, str(item.name), _licence_record(item), {"each": true, "longest": longest}))
	for f in cut.made + ([light] if light != "" else []):
		DirAccess.remove_absolute(f)
	# Its materials were made beside the program; the program itself lets them
	# go, a few frames later, when the engine is done with them (see make_material).
	for i in 6:
		await host.get_tree().process_frame
	add.erase("held")
	return add


# Does a slow piece of work (reading large pictures, converting a model) beside
# the program rather than in it, so the 3D view keeps moving meanwhile.
static func _aside(job: Callable) -> Variant:
	var got := []
	var task := WorkerThreadPool.add_task(func(): got.append(job.call()), false, "Oriel library")
	_going[task] = true
	while not WorkerThreadPool.is_task_completed(task):
		await (Engine.get_main_loop() as SceneTree).process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	_going.erase(task)
	return got[0]


static var _going := {}
## The program is closing: what is being made is not made to the end.
static var leaving := false


## Waits for what goes on beside the program, before it closes: a moment, as
## nothing new is begun. (Work of that kind asks the engine for things, which a
## closing program answers no more: each would wait for the other for ever.)
static func put_by(tree: SceneTree) -> void:
	leaving = true
	GnBlender.stop_converting()
	while not _going.is_empty():
		await tree.process_frame
	leaving = false


## The file of a resolution and format from Poly Haven's file tree,
## falling back to the nearest resolution there is.
static func _pick(tree: Variant, res: String, formats: Array) -> Dictionary:
	if not tree is Dictionary or tree.is_empty():
		return {}
	var order := [res, "2k", "1k", "4k", "8k"]
	for r in order:
		if tree.has(r) and tree[r] is Dictionary:
			for fmt in formats:
				if tree[r].has(fmt) and tree[r][fmt] is Dictionary and tree[r][fmt].has("url"):
					return tree[r][fmt]
	return {}


# How wide a material's picture is in life, in metres: as ambientCG says (in
# centimetres; it does for about half of them), else as the pack's list has it
# for this one or for its kind ("Bricks" of "Bricks097").
static func _acg_width(id: String, dims: Variant) -> float:
	var known: Dictionary = starter_pack().get("widths", {})
	if (known.get("these", {}) as Dictionary).has(id):
		return float(known.these[id])
	if dims is Dictionary and float(dims.get("width", 0)) > 0.0:
		return float(dims.width) / 100.0
	var kind := RegEx.create_from_string("^[A-Za-z]+").search(id)
	return float((known.get("kinds", {}) as Dictionary).get(kind.get_string() if kind else "", 2.0))


# What ambientCG calls the download of a size, and where it is: a material
# "2K-JPG", a sky "2K", a model "SQ-2K-JPG" (there is a coarser "LQ" too).
static func _acg_link(item: Dictionary, size: String) -> Array:
	var names: Array = {"skies": [size], "models": ["SQ-%s-JPG" % size, "LQ-%s-JPG" % size]}.get(str(item.kind), ["%s-JPG" % size])
	var there: Variant = item.get("downloads")
	for name in names:
		for d in there if there is Array else []:
			if d is Dictionary and str(d.get("attributes", d.get("attribute", ""))).to_upper() == name:
				for k in ["url", "downloadLink", "link"]:
					if str(d.get(k, "")).begins_with("http"):
						return [name, str(d[k])]
	return [names[0], ACG_GET % [item.id, names[0]]]


static func _acg_get(item: Dictionary, res: String, host: Node, progress: Callable, cancelled: Callable) -> Dictionary:
	var link := _acg_link(item, res.to_upper())
	var src := online_dir().path_join("ambientcg").path_join(str(item.id))
	var zip := src.path_join("%s_%s.zip" % [item.id, link[0]])
	var r: Dictionary = await GnDownload.fetch(link[1], zip, host, {"progress": progress, "cancelled": cancelled})
	if not r.ok:
		return {"error": r.error}
	var reader := ZIPReader.new()
	if reader.open(zip) != OK:
		DirAccess.remove_absolute(zip)
		return {"error": "The download of %s was not a zip file; it was removed so the next try fetches it again." % item.name}
	var maps := {}
	var out_files: Array = []
	for f in reader.get_files():
		var lower := f.to_lower()
		var dest := src.path_join(f.get_file())
		var which := ""
		if item.kind == "models":
			# (An .obj with its .mtl, and the pictures that names.)
			which = "file" if lower.get_extension() in ["obj", "mtl", "jpg", "gltf", "glb", "bin"] else ""
		elif lower.ends_with("_color.jpg") or lower.ends_with("_color.png"):
			which = "albedo"
		elif lower.contains("_normalgl."):
			which = "normal"
		elif lower.contains("_roughness."):
			which = "roughness"
		elif lower.contains("_ambientocclusion."):
			which = "ao"
		elif lower.contains("_displacement."):
			which = "height"
		elif lower.ends_with(".hdr") or lower.ends_with(".exr"):
			which = "file"
		if which == "":
			continue
		var w := FileAccess.open(dest, FileAccess.WRITE)
		w.store_buffer(reader.read_file(f))
		w.close()
		out_files.append(dest)
		if which != "file":
			maps[which] = dest
	reader.close()
	out_files.append(zip)
	match str(item.kind):
		"materials":
			if not maps.has("albedo"):
				return {"error": "The download of %s had no colour map." % item.name}
			return {"result": await _aside(make_material.bind(str(item.id), maps, _acg_width(str(item.id), item.get("dimensions")), item)), "files": out_files}
		"skies":
			var dest := library().path_join("skies").path_join("%s.hdr" % item.id)
			DirAccess.make_dir_recursive_absolute(dest.get_base_dir())
			for f in out_files:
				if str(f).ends_with(".hdr"):
					DirAccess.copy_absolute(f, dest)
				elif str(f).ends_with(".exr"):
					# (Oriel's skies are .hdr files; the engine that comes with it reads the other kind.)
					var c: Dictionary = await GnBlender.convert(host, {"mode": "hdr", "input": f, "output": dest})
					if str(c.get("error", "")) != "":
						return {"error": c.error}
				else:
					continue
				_write_licence(dest.get_basename() + ".license.json", item)
				return {"result": dest, "files": out_files}
			return {"error": "The sky of %s came without its picture." % item.name}
		"models":
			for f in out_files:
				if str(f).get_extension() in ["obj", "gltf", "glb"]:
					var add: Dictionary = await _aside(GnAssets.add_to_user_library.bind(f, "props", str(item.name).trim_prefix("3D "), _licence_record(item)))
					if str(add.error) != "" and not str(add.error).contains("already has"):
						return {"error": add.error}
					return {"result": add.path, "files": out_files}
			return {"error": "%s came without a model Oriel can read." % item.name}
	return {"error": "Unknown kind."}


static func _bk_get(item: Dictionary, host: Node, progress: Callable) -> Dictionary:
	var Bk = load("res://addons/genesis/core/gn_blendkit.gd")
	var r: Dictionary = await Bk.download(host, item, func(p, msg): if progress.is_valid(): progress.call(p, 100, msg))
	if str(r.error) != "":
		return {"error": r.error}
	var file := str(r.file)
	match str(item.kind):
		"models":
			if file.get_extension().to_lower() in ["glb", "gltf"]:
				var add := GnAssets.add_to_user_library(file, "props", str(item.name), _licence_record(item))
				if str(add.error) != "" and not str(add.error).contains("already has"):
					return {"error": add.error}
				return {"result": add.path, "files": [file]}
			return {"error": "BlendKit sent %s, not a glTF model." % file.get_file()}
		"skies":
			var dest := library().path_join("skies").path_join("%s.hdr" % GnAssets.file_name_for(str(item.name)))
			var c: Dictionary = await GnBlender.convert(host, {"mode": "hdr", "input": file, "output": dest})
			if str(c.get("error", "")) != "":
				return {"error": c.error}
			_write_licence(dest.get_basename() + ".license.json", item)
			return {"result": dest, "files": [file, dest]}
		"materials":
			var outdir := online_dir().path_join("blendkit").path_join("materials").path_join(str(item.base_id)).path_join("maps")
			var c: Dictionary = await GnBlender.convert(host, {"mode": "material", "input": file, "output": outdir})
			if str(c.get("error", "")) != "":
				return {"error": c.error}
			var maps := {}
			for k in ["albedo", "normal", "roughness", "ao", "height"]:
				if str(c.get(k, "")) != "":
					maps[k] = str(c[k])
			if maps.is_empty() and c.get("color") is Array:
				maps["color"] = c.color
			return {"result": await _aside(make_material.bind(GnAssets.file_name_for(str(item.name)), maps, float(c.get("tile", 2.0)), item)), "files": [file]}
	return {"error": "Unknown kind."}


## A material preset in the library from texture maps (paths) or a colour:
## projected in world space, tiling every `tile_m` metres, as the bundled
## presets are. Returns the preset's path.
static func make_material(id: String, maps: Dictionary, tile_m: float, item: Dictionary) -> String:
	var dir := library().path_join("materials")
	var tex_dir := dir.path_join(id)
	DirAccess.make_dir_recursive_absolute(tex_dir)
	var times := Vector2i.ZERO
	var press := GnPress.new()
	var pictures: Array = []
	var lines := PackedStringArray(["resource_name = %s" % var_to_str(str(item.get("name", id)))])
	if maps.get("color") is Array:
		var c: Array = maps.color
		lines.append("albedo_color = %s" % var_to_str(Color(float(c[0]), float(c[1]), float(c[2])).linear_to_srgb()))
	# (The height is for the Relief slider on the Materials page; flat until that is raised.)
	for k in [["albedo", "albedo_texture"], ["normal", "normal_texture"], ["roughness", "roughness_texture"], ["ao", "ao_texture"], ["height", "heightmap_texture"]]:
		if leaving:
			return ""
		if not maps.has(k[0]) or not maps[k[0]] is String:
			continue
		var img := Image.load_from_file(maps[k[0]])
		if img == null or img.is_empty():
			continue
		if times == Vector2i.ZERO:
			times = _to_square(img.get_width(), img.get_height())
		img = _side_by_side(img, times, 1024 if k[0] in ["ao", "height"] else 2048)
		# (One number a dot, in one channel: a third of the size, here and on the graphics card.
		# Hollows and heights are broad things: half as fine is as good.)
		if k[0] in ["roughness", "ao", "height"]:
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_L8)
		if not GnPaths.keep_texture(img, tex_dir.path_join("%s.res" % k[0]), 1024 if k[0] in ["ao", "height"] else 2048, press):
			continue
		pictures.append("[ext_resource type=\"Texture2D\" path=\"%s/%s.res\" id=\"%d\"]" % [id, k[0], pictures.size() + 1])
		if k[0] == "normal":
			lines.append("normal_enabled = true")
		elif k[0] == "ao":
			lines.append("ao_enabled = true")
		lines.append("%s = ExtResource(\"%d\")" % [k[1], pictures.size()])
	var s := 1.0 / maxf(tile_m * maxi(times.x, 1), 0.05)
	lines.append("uv1_scale = %s" % var_to_str(Vector3(s, s, s)))
	lines.append_array(["uv1_triplanar = true", "uv1_world_triplanar = true",
		"texture_filter = %d" % BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC])
	# Written as it is on the disk, not made and saved: this runs beside the
	# program, and a material made there can stop the whole of it (the engine
	# readies a material's shader on one thread while another lets it go, each
	# holding what the other waits for).
	var path := dir.path_join("%s.tres" % id)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string("[gd_resource type=\"StandardMaterial3D\" format=3]\n\n%s\n\n[resource]\n%s\n" % ["\n".join(pictures), "\n".join(lines)])
	f.close()
	_write_licence(dir.path_join("%s.license.json" % id), item)
	return path


# How often a picture has to be laid side by side, across and down, to make a
# square. A material is laid on from every side at one scale, so a picture
# twice as wide as high (many are: walls, planks) would come out squashed.
static func _to_square(w: int, h: int) -> Vector2i:
	var best := Vector2i.ONE
	var off := maxf(w, h) / minf(w, h) - 1.0
	for all in range(2, 26):
		if off < 0.05:
			break
		for n in range(1, 6):
			if all % n != 0 or all / n > 5:
				continue
			var wide := float(n * w)
			var high := float(all / n * h)
			var e := maxf(wide, high) / minf(wide, high) - 1.0
			if e < off - 0.02:
				off = e
				best = Vector2i(n, all / n)
	return best


static func _side_by_side(img: Image, times: Vector2i, most: int) -> Image:
	if times == Vector2i.ONE:
		return img
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	var side := mini(most, maxi(img.get_width() * times.x, img.get_height() * times.y))
	var piece := Vector2i(ceili(float(side) / times.x), ceili(float(side) / times.y))
	if img.get_size() != piece:
		img.resize(piece.x, piece.y, Image.INTERPOLATE_LANCZOS)
	var out := Image.create(piece.x * times.x, piece.y * times.y, false, img.get_format())
	for x in times.x:
		for y in times.y:
			out.blit_rect(img, Rect2i(Vector2i.ZERO, piece), Vector2i(x * piece.x, y * piece.y))
	if out.get_width() != side or out.get_height() != side:
		out.resize(side, side, Image.INTERPOLATE_LANCZOS)
	return out


## The user's own material presets (from the online library).
static func user_materials() -> Array[String]:
	var out: Array[String] = []
	var dir := library().path_join("materials")
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			if f.get_extension() == "tres":
				out.append(dir.path_join(f))
	out.sort()
	return out


# ------------------------------------------------------------------ the starter pack

static func starter_pack() -> Dictionary:
	# (Tests have one of their own, for the stand-in servers.)
	var e := OS.get_environment("ORIEL_STARTER_PACK")
	var d = JSON.parse_string(FileAccess.get_file_as_string(e if e != "" else STARTER))
	return d if d is Dictionary else {}


## What a size is, in numbers: {"fetch_mb", "disk_mb", "skies", "materials", "models"}.
static func pack_size(size: String) -> Dictionary:
	var d: Variant = starter_pack().get("sizes", {}).get(size, {})
	var out := {"fetch_mb": 0, "disk_mb": 0, "skies": 0, "materials": 0, "models": 0}
	if d is Dictionary:
		out.merge(d, true)
	return out


const ORDER := ["small", "standard", "large"]


## The chosen ones of a group up to a size: each size has what the smaller ones have, and more.
static func _chosen(group: Dictionary, size: String) -> Array:
	var out: Array = []
	for s in ORDER:
		if group.get(s) is Array:
			out.append_array(group[s])
		if s == size:
			break
	return out


## What a pack (small, standard, large, everything) is made of, asked of the
## sources: {"items": [[item, resolution]...], "errors": [words...]}.
static func plan_pack(size: String, host: Node, cancelled := Callable()) -> Dictionary:
	var plan: Array = []
	var errors: Array = []
	if size == "everything":
		# Every sky, material and model there is, at the size that suits work on a screen;
		# the chosen ones of the standard pack come first, so they are there soonest.
		var first := await plan_pack("standard", host, cancelled)
		plan.append_array(first.items)
		errors.append_array(first.errors)
		var in_plan := {}
		for p in plan:
			in_plan[key(str(p[0].source), str(p[0].id))] = true
		for g in [["polyhaven", "models", "1k"], ["polyhaven", "materials", "1k"], ["ambientcg", "materials", "1k"], ["polyhaven", "skies", "2k"]]:
			if cancelled.is_valid() and cancelled.call():
				break
			var r: Dictionary = await search(g[0], g[1], "", host, true, true)
			if str(r.error) != "" and not str(r.error) in errors:
				errors.append(str(r.error))
			for it in r.items:
				if not in_plan.has(key(str(it.source), str(it.id))):
					plan.append([it, g[2]])
		return {"items": plan, "errors": errors}
	for group in starter_pack().get("groups", []):
		var chosen := _chosen(group, size)
		var count: int = maxi(int(group.get("count", {}).get(size, 0)), chosen.size())
		if count <= 0 or (cancelled.is_valid() and cancelled.call()):
			continue
		var res: String = str(group.get("resolution", {}).get(size, "2k"))
		if str(group.get("requires", "")) == "login":
			var Bk = load("res://addons/genesis/core/gn_blendkit.gd")
			if not Bk.logged_in() or Bk.port == "":
				continue
		if group.has("queries"):
			# BlendKit: the best few free ones for each thing a project needs.
			var per: int = int(group.get("per_query", {}).get(size, 2))
			var taken := 0
			for q in group.queries:
				var rq: Dictionary = await search(str(group.source), str(group.kind), str(q), host, true)
				for it in rq.get("items", []).slice(0, per):
					if taken < count and it.get("can_download", true):
						plan.append([it, res])
						taken += 1
			continue
		var r: Dictionary
		if not chosen.is_empty() and str(group.source) == "ambientcg":
			r = await _acg_these(str(group.kind), chosen, host)
		else:
			r = await search(str(group.source), str(group.kind), "", host, true, not chosen.is_empty())
		if str(r.error) != "":
			if not str(r.error) in errors:
				errors.append(str(r.error))
			continue
		var wanted: Array = []
		var by_id := {}
		for it in r.items:
			by_id[str(it.id)] = it
		for id in chosen + group.get("prefer", []):
			if by_id.has(str(id)) and wanted.size() < count and not by_id[str(id)] in wanted:
				wanted.append(by_id[str(id)])
		if chosen.is_empty():
			# Topped up with the source's most fetched, of the useful kinds.
			var cats: Array = group.get("categories", [])
			for it in r.items:
				if wanted.size() >= count:
					break
				if it in wanted:
					continue
				if not cats.is_empty() and not it.get("categories", []).any(func(c): return str(c) in cats):
					continue
				wanted.append(it)
		for it in wanted:
			plan.append([it, _fitting(it) if res == "fit" else res])
	return {"items": plan, "errors": errors}


## How fine a model's pictures need to be: on a thing longer than 60 cm 2k, on
## a smaller one 1k is as fine; a plant's are a sheet of its leaves.
static func _fitting(item: Dictionary) -> String:
	if str(item.get("place", "")).begins_with("Nature/Plants"):
		return "1k"
	var longest := 0.0
	for d in item.get("dimensions", []) if item.get("dimensions") is Array else []:
		longest = maxf(longest, float(d))
	return "2k" if longest > 600.0 else "1k"


## Whether an error means the source itself cannot be reached (so the rest of it need not be tried now).
static func is_unreachable(error: String) -> bool:
	return error.contains("Could not reach") or error.contains("Could not connect") or error.contains("did not answer") or error.contains("No answer")


## Downloads a pack, asset by asset; what is already here is kept.
## `progress` gets (done, total, line).
## Returns {"done": n, "failed": [...], "stopped": bool, "total": n}.
static func get_starter_pack(size: String, host: Node, progress := Callable(), cancelled := Callable()) -> Dictionary:
	var planned := await plan_pack(size, host, cancelled)
	var plan: Array = planned.items
	if cancelled.is_valid() and cancelled.call():
		return {"done": 0, "failed": [], "stopped": true, "total": plan.size()}
	if progress.is_valid():
		for e in planned.errors:
			progress.call(0, 0, e)
	var done := 0
	var failed: Array = []
	var down := {}      # sources that could not be reached this time
	for i in plan.size():
		if cancelled.is_valid() and cancelled.call():
			return {"done": done, "failed": failed, "stopped": true, "total": plan.size()}
		var it: Dictionary = plan[i][0]
		if down.has(it.source):
			failed.append("%s: %s could not be reached" % [it.name, SOURCES.get(it.source, it.source)])
			continue
		if progress.is_valid():
			progress.call(i, plan.size(), "%s (%s, %s)" % [it.name, SOURCES.get(it.source, it.source), it.kind])
		var r: Dictionary = await get_asset(it, plan[i][1], host,
			func(g, t, note): if progress.is_valid() and note != "": progress.call(i, plan.size(), note), cancelled)
		if str(r.error) == "":
			done += 1
		else:
			failed.append("%s: %s" % [it.name, r.error])
			if is_unreachable(str(r.error)):
				down[it.source] = true
	return {"done": done, "failed": failed, "stopped": false, "total": plan.size()}


## Whether something is waiting for import_pending: what the script
## (tools/oriel_assets.py) fetched, or a pack unpacked into the library folder.
static func has_pending() -> bool:
	if library() == "":
		return false
	if not pack_lists().is_empty():
		return true
	for e in manifest().assets.values():
		if str(e.get("state", "")) == "downloaded" and e.get("pending") is Dictionary:
			return true
	return false


## The lists of packs that were unpacked into the library folder and not taken up yet (gn_pack.gd).
static func pack_lists() -> Array:
	var dir := online_dir().path_join("packs")
	if not DirAccess.dir_exists_absolute(dir):
		return []
	return Array(DirAccess.get_files_at(dir)).filter(func(f): return str(f).ends_with(".json")).map(func(f): return dir.path_join(f))


## Assets that were downloaded while Oriel was closed (tools/oriel_assets.py)
## or came in a pack: their materials become presets and their models library
## items. `progress` gets (done, total, name). Returns how many were added.
static func import_pending(host: Node, progress := Callable(), cancelled := Callable()) -> int:
	# Asked from two places at once (the program as it starts, the page as it
	# opens), it is done once.
	if _taking:
		while _taking:
			await host.get_tree().process_frame
		return 0
	_taking = true
	var n: int = await _take_all(host, progress, cancelled)
	_taking = false
	return n


static var _taking := false


static func _take_all(host: Node, progress: Callable, cancelled: Callable) -> int:
	var m := manifest()
	# A pack's list goes into the record; what the library has already stays as it is.
	for list in pack_lists():
		var d = JSON.parse_string(FileAccess.get_file_as_string(list))
		if d is Dictionary and d.get("assets") is Dictionary:
			for k in d.assets:
				var e = d.assets[k]
				if not e is Dictionary or str(m.assets.get(k, {}).get("state", "")) in ["complete", "downloaded"]:
					continue
				if str(e.get("state", "")) == "complete" and not FileAccess.file_exists(at(str(e.get("result", "")))):
					continue
				if str(e.get("state", "")) == "complete":
					e["result"] = at(str(e.result))
				m.assets[k] = e
		_save_manifest(m)
		DirAccess.remove_absolute(list)
	var waiting: Array = m.assets.keys().filter(func(k): return str(m.assets[k].get("state", "")) == "downloaded" and m.assets[k].get("pending") is Dictionary)
	var added := 0
	for i in waiting.size():
		if cancelled.is_valid() and cancelled.call():
			break
		var k: String = waiting[i]
		var e: Dictionary = m.assets[k]
		if progress.is_valid():
			progress.call(i, waiting.size(), str(e.get("name", k)))
		var p: Dictionary = e.pending
		var item := {"source": e.get("source", ""), "id": e.get("id", k), "name": e.get("name", e.get("id", k)), "kind": e.get("kind", ""),
			"license": e.get("license", "CC0-1.0"), "author": e.get("author", ""), "place": p.get("place", ""), "tags": p.get("tags", []), "page": e.get("url", ""),
			"dimensions": p.get("dimensions", [])}
		var result := ""
		var took := false
		if str(item.kind) == "materials" and p.get("maps") is Dictionary:
			var maps := {}
			for w in p.maps:
				maps[w] = at(str(p.maps[w])) if p.maps[w] is String else p.maps[w]
			var made := library().path_join("materials").path_join("%s.tres" % item.id)
			if maps.values().any(func(f): return f is String and not FileAccess.file_exists(f)):
				# Its pictures are gone: it was made already (and the program stopped before it could write that down), or it has to be fetched again.
				result = made if FileAccess.file_exists(made) else ""
			else:
				result = await _aside(make_material.bind(str(item.id), maps, float(p.get("tile", 2.0)), item))
			took = result != ""
		elif str(item.kind) == "models" and str(p.get("model", "")) != "":
			var add := await _add_model(at(str(p.model)), str(p.get("category", "props")), item, host, Callable(), p.get("outlines", {}))
			took = str(add.error) == "" or str(add.error).contains("already has")
			if took:
				result = str(add.path)
				e["results"] = add.get("paths", [])
		if leaving and not took:
			break
		if took:
			e["state"] = "complete"
			e["result"] = result
			e.erase("pending")
			added += 1
		else:
			print("Oriel library: %s has to be fetched again." % item.name)
			m.assets.erase(k)
		# (Written down first, then what it was made from is let go.)
		_save_manifest(m)
		if took:
			_let_go(e)
		await host.get_tree().process_frame
	if added > 0:
		_save_manifest(m)
	return added


## A path in the library's records: as it is, or from the library's folder.
static func at(path: String) -> String:
	return path if path == "" or path.is_absolute_path() else library().path_join(path)


# What a material or a model was made from is not needed once it is in the
# library: the files are as large again, and can be fetched again.
static func _let_go(entry: Dictionary) -> void:
	var home := online_dir()
	var dirs := {}
	for f in entry.get("files", []):
		var path := at(str(f)).simplify_path()
		if not path.begins_with(home + "/") or path == str(entry.get("result", "")):
			continue
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
		dirs[path.get_base_dir()] = true
	# The folders they lay in, when nothing else is in them (deepest first).
	var left: Array = dirs.keys()
	left.sort_custom(func(a, b): return a.length() > b.length())
	for d: String in left:
		while d.begins_with(home + "/") and d != home:
			if not DirAccess.dir_exists_absolute(d) or not DirAccess.get_files_at(d).is_empty() or not DirAccess.get_directories_at(d).is_empty():
				break
			DirAccess.remove_absolute(d)
			d = d.get_base_dir()
	entry["files"] = []
