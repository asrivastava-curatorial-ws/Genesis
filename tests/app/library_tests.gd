extends SceneTree

# The whole library in one click (app/runtime/library_service.gd) against
# local stand-ins for Poly Haven and ambientCG (tests/mock_server.py with
# tests/make_online_fixtures.py ... many): what a pack is made of, pausing,
# carrying on, nothing fetched twice, a source that is away, and everything
# there is, page after page. Then what the program does with what it gets:
# several plants in one file, glass, trees of a million triangles; and packs,
# the library as one file for a computer without internet.
#   ORIEL_STARTER_PACK=tests/fixtures/starter_pack.json \
#   ORIEL_POLYHAVEN_API=.../ph ORIEL_AMBIENTCG_API=.../acg/assets godot --headless -s res://tests/app/library_tests.gd

const App := preload("res://app/core/app.gd")
const SettingsService := preload("res://app/core/settings_service.gd")
const NotifyService := preload("res://app/core/notify_service.gd")
const SceneService := preload("res://app/runtime/scene_service.gd")
const RuntimeHost := preload("res://app/runtime/runtime_host.gd")
const LibraryService := preload("res://app/runtime/library_service.gd")
const GnHost := preload("res://addons/genesis/core/gn_host.gd")
const GnOnline := preload("res://addons/genesis/core/gn_online.gd")
const GnMaterials := preload("res://addons/genesis/core/gn_materials.gd")
const GnAssets := preload("res://addons/genesis/core/gn_assets.gd")
const GnDownload := preload("res://addons/genesis/core/gn_download.gd")
const GnPaths := preload("res://addons/genesis/core/gn_paths.gd")
const GnPack := preload("res://addons/genesis/core/gn_pack.gd")
const GnModelImport := preload("res://addons/genesis/core/gn_model_import.gd")
const GnBlender := preload("res://addons/genesis/core/gn_blender.gd")
const GnBig := preload("res://addons/genesis/core/gn_big.gd")

var _checks := 0
var _fails := 0
var host: RefCounted


func check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("LIBRARY_TEST %s %s" % ["ok  " if ok else "FAIL", what])


func _initialize() -> void:
	var file := ProjectSettings.globalize_path("user://library_tests_settings.json")
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(file)
	App.settings = SettingsService.new(file)
	App.notify = NotifyService.new()
	host = RuntimeHost.new()
	host.scenes = SceneService.new(host)
	GnHost.backend = host
	App.host = host
	var lib := ProjectSettings.globalize_path("user://library_tests")
	_rm(lib)
	_rm(GnPaths.cache_dir("polyhaven"))
	host.library_dir = lib
	_run.call_deferred()


func _rm(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_rm(dir.path_join(d))
	DirAccess.remove_absolute(dir)


func _until(ok: Callable, seconds := 60.0) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while not ok.call():
		if Time.get_ticks_msec() > end:
			return false
		await process_frame
	return true


func _run() -> void:
	var service: Node = LibraryService.new()
	root.add_child(service)
	App.library = service
	var most_frame := [0.0]
	process_frame.connect(func(): most_frame[0] = maxf(most_frame[0], root.get_process_delta_time()))
	check(service.words() == "" and not service.is_busy(), "nothing goes on until it is asked for")
	service.start("small")
	check(service.is_busy() and service.words() != "", "a click starts it, and the status bar has words for it")
	service.start("large")
	check(service.size == "small", "a second click while it works changes nothing")
	check(await _until(func(): return service.done >= 5), "things arrive")
	check(service.total == 24, "a taste is six skies, twelve materials and six models (%d)" % service.total)
	service.pause()
	check(await _until(func(): return not service.is_busy(), 20.0), "it can be paused")
	var had: int = service.done
	var kept: Dictionary = LibraryService.so_far()
	var here: Array = GnOnline.manifest().assets.keys().filter(func(k): return GnOnline.manifest().assets[k].state == "complete").map(func(k): return str(k).get_slice(":", 1))
	check(had < 24 and int(kept.done) == had and not kept.finished and kept.size == "small", "and remembers how far it was (%d of 24)" % had)
	check(service.line.contains("Paused at"), "and says so")
	service.start(str(kept.size))
	check(await _until(func(): return not service.is_busy(), 60.0), "carrying on finishes it")
	check(service.done == 24 and service.failed.is_empty() and LibraryService.so_far().finished, "with everything there (%d, failed: %s)" % [service.done, service.failed])
	check(GnOnline.user_materials().size() == 12, "the materials are among the presets (%d)" % GnOnline.user_materials().size())
	var mine: Array = GnAssets.scan().assets.filter(func(a): return GnAssets.is_user_asset(a.path))
	check(mine.size() == 6, "the models are on the Objects page (%d)" % mine.size())
	check(DirAccess.get_files_at(GnOnline.library().path_join("skies")).size() >= 6, "the skies are in the library")
	var count: Dictionary = await GnDownload.get_json(OS.get_environment("ORIEL_POLYHAVEN_API").trim_suffix("/ph") + "/count", service)
	var twice: Array = count.keys().filter(func(k): return int(count[k]) > 1 and here.any(func(h): return str(k).begins_with("/files/" + str(h))) and not str(k).contains("test_chair"))
	check(here.size() == had and twice.is_empty(), "nothing that had arrived was fetched again (%s)" % [twice])
	check(most_frame[0] < 0.6, "the program went on drawing meanwhile (longest wait %.2f s)" % most_frame[0])
	# Doing it again fetches nothing.
	service.start("small")
	await _until(func(): return not service.is_busy(), 20.0)
	var after: Dictionary = await GnDownload.get_json(OS.get_environment("ORIEL_POLYHAVEN_API").trim_suffix("/ph") + "/count", service)
	check(after.keys().filter(func(k): return str(k).begins_with("/files/many_") and int(after[k]) != int(count.get(k, 0))).is_empty() and service.done == 24, "a second time, all of it is there already")
	await _packs(service)
	# Everything: ambientCG's list goes over two pages; most of its files are not on the stand-in.
	var plan: Dictionary = await GnOnline.plan_pack("everything", service)
	var acg: Array = plan.items.filter(func(p): return p[0].source == "ambientcg")
	check(acg.size() == 130 and plan.items.size() == 130 + 24, "everything is everything, page after page (%d of ambientCG, %d in all)" % [acg.size(), plan.items.size()])
	var ids := {}
	for p in plan.items:
		ids[GnOnline.key(p[0].source, p[0].id)] = true
	check(ids.size() == plan.items.size(), "and nothing is in it twice")
	# One of the sources is away: the rest still comes, and it says which.
	OS.set_environment("ORIEL_AMBIENTCG_API", "http://127.0.0.1:9/acg/assets")
	service.start("standard")
	await _until(func(): return not service.is_busy(), 60.0)
	check(service.total == 24 and service.done >= 22, "with ambientCG away, what Poly Haven has still comes (%d of %d)" % [service.done, service.total])
	check(not LibraryService.so_far().finished and service.line.contains("ambientCG"), "and it says what is missing (%s)" % service.line)
	_lists()
	_sizes()
	await _models(service)
	print("LIBRARY_TEST RESULT %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)


func _mine(kind := "") -> Array:
	return GnAssets.scan().assets.filter(func(a): return a.user and (kind == "" or a.category == kind))


# The library as one file, taken to another computer.
func _packs(service: Node) -> void:
	var first: String = host.library_dir
	var zip := ProjectSettings.globalize_path("user://library_tests_pack.zip")
	if FileAccess.file_exists(zip):
		DirAccess.remove_absolute(zip)
	service.save_pack(zip)
	check(service.words().begins_with("Library: saving"), "the library is saved as a pack in the background")
	await _until(func(): return not service.is_busy(), 60.0)
	var reader := ZIPReader.new()
	check(reader.open(zip) == OK and "online/packs/library_tests_pack.json" in reader.get_files(), "it is a .zip with a list of what is in it")
	reader.close()
	var second := ProjectSettings.globalize_path("user://library_tests_2")
	_rm(second)
	host.library_dir = second
	check(_mine().is_empty() and GnOnline.user_materials().is_empty(), "another computer's library is empty")
	service.add_pack(zip)
	await _until(func(): return not service.is_busy(), 60.0)
	check(_mine().size() == 6 and GnOnline.user_materials().size() == 12, "the pack brings the models and materials (%d, %d)" % [_mine().size(), GnOnline.user_materials().size()])
	check(DirAccess.get_files_at(second.path_join("skies")).size() >= 12, "and the skies, with their licences")
	var m := load(GnOnline.user_materials()[0]) as BaseMaterial3D
	check(m != null and m.albedo_texture != null and m.albedo_texture.get_image() != null, "a material has its pictures again")
	check(GnOnline.manifest().assets.size() == 24 and GnOnline.manifest().assets.keys().all(func(k): return GnOnline.have(k.get_slice(":", 0), k.get_slice(":", 1))), "and it knows what it has, so nothing of it is fetched")
	check(not DirAccess.dir_exists_absolute(second.path_join("online/packs/library_tests_pack")) and not GnOnline.has_pending(), "nothing is left lying about")
	var before := FileAccess.get_modified_time(_mine()[0].path)
	service.add_pack(zip)
	await _until(func(): return not service.is_busy(), 60.0)
	check(_mine().size() == 6 and FileAccess.get_modified_time(_mine()[0].path) == before, "added again, everything stays as it is")
	# A library whose folder was moved says in its records where things were; a pack of it is whole all the same.
	var third := ProjectSettings.globalize_path("user://library_tests_3")
	_rm(third)
	DirAccess.rename_absolute(second, third)
	host.library_dir = third
	var moved := zip.get_basename() + "_moved.zip"
	var made: Dictionary = await GnPack.make(moved, ["models", "materials", "skies"], service)
	reader.open(moved)
	var list = JSON.parse_string(reader.read_file("online/packs/library_tests_pack_moved.json").get_string_from_utf8())
	reader.close()
	check(str(made.error) == "" and list is Dictionary and list.assets.size() == 24 and list.assets.values().all(func(e): return not str(e.get("result", "")).is_absolute_path()),
		"a pack made of a library that was moved has its records too (%s)" % [list.assets.size() if list is Dictionary else made.error])
	# Two at once, one of which is not there.
	var fourth := ProjectSettings.globalize_path("user://library_tests_4")
	_rm(fourth)
	host.library_dir = fourth
	service.add_packs(PackedStringArray([zip.get_basename() + "_not_there.zip", moved]))
	await _until(func(): return not service.is_busy(), 60.0)
	check(_mine().size() == 6 and GnOnline.user_materials().size() == 12 and not GnOnline.has_pending(), "of several packs, the whole ones come in (%d, %d)" % [_mine().size(), GnOnline.user_materials().size()])
	_rm(fourth)
	DirAccess.remove_absolute(moved)
	DirAccess.rename_absolute(third, second)
	host.library_dir = second
	# Only what a library is made of comes out of a pack.
	var spy := GDScript.new()
	spy.source_code = "extends Node3D\nfunc _ready():\n\tprint(1)\n"
	spy.reload()
	var node := Node3D.new()
	var plain := PackedScene.new()
	plain.pack(node)
	node.set_script(spy)
	var scripted := PackedScene.new()
	scripted.pack(node)
	node.free()
	var tmp := ProjectSettings.globalize_path("user://library_tests_scene.scn")
	var bytes := []
	for how in [[plain, ResourceSaver.FLAG_COMPRESS], [scripted, ResourceSaver.FLAG_COMPRESS], [scripted, 0]]:
		ResourceSaver.save(how[0], tmp, how[1])
		bytes.append(FileAccess.get_file_as_bytes(tmp))
	check(GnPack.is_only_a_model(bytes[0]) and not GnPack.is_only_a_model(bytes[1]) and not GnPack.is_only_a_model(bytes[2]), "a model with a program in it is told from one without")
	var bad := ZIPPacker.new()
	bad.open(zip)
	for f in [["props/plain.scn", bytes[0]], ["props/plain.license.json", '{"license": "CC0-1.0"}'.to_utf8_buffer()], ["props/spy.scn", bytes[1]],
			["../outside.scn", bytes[0]], ["materials/own.tres", "x".to_utf8_buffer()], ["online/packs/bad.json", '{"schema": 1, "assets": {}}'.to_utf8_buffer()]]:
		bad.start_file(f[0])
		bad.write_file(f[1])
		bad.close_file()
	bad.close()
	var r: Dictionary = await GnPack.unpack(zip, service)
	check(r.error == "" and r.left_out.size() == 3 and FileAccess.file_exists(second.path_join("props/plain.scn")) and not FileAccess.file_exists(second.path_join("props/spy.scn"))
		and not FileAccess.file_exists(second.get_base_dir().path_join("outside.scn")), "a program, and a file for another folder, are left out (%s)" % [r.left_out])
	var other := ZIPPacker.new()
	other.open(zip)
	other.start_file("readme.txt")
	other.write_file("hello".to_utf8_buffer())
	other.close_file()
	other.close()
	check((await GnPack.unpack(zip, service)).error.contains("not a pack"), "another .zip is told from a pack")
	DirAccess.remove_absolute(zip)
	# A material used in a project goes with the project.
	var project := GnPaths.at("res://assets").path_join("library/materials")
	_rm(project)
	var its := GnMaterials.for_project(GnOnline.user_materials()[0])
	check(its.begins_with(project + "/") and FileAccess.file_exists(its.get_basename() + ".license.json"), "a material goes into the project that uses it (%s)" % its)
	_rm(second)
	var again := ResourceLoader.load(its, "", ResourceLoader.CACHE_MODE_IGNORE) as BaseMaterial3D
	check(again != null and again.albedo_texture != null and again.albedo_texture.resource_path.begins_with(project), "and is whole there without the library")
	host.library_dir = first


# The hand-picked lists themselves.
# Materials as large as they are in life, whatever the shape of their pictures.
func _sizes() -> void:
	var first := load(GnOnline.user_materials()[0]) as BaseMaterial3D
	var many: Array = GnOnline.user_materials().filter(func(p): return p.get_file().begins_with("Many"))
	check(many.is_empty() or is_equal_approx((load(many[0]) as BaseMaterial3D).uv1_scale.x, 1.0 / 1.5), "a material is as wide as its source says (%s)" % [first.uv1_scale if many.is_empty() else (load(many[0]) as BaseMaterial3D).uv1_scale])
	var none := {"width": 0, "height": 0, "depth": 0}
	check(is_equal_approx(GnOnline._acg_width("Bricks097", none), 2.6) and is_equal_approx(GnOnline._acg_width("Bricks001", none), 2.0)
		and is_equal_approx(GnOnline._acg_width("Fabric002A", {"width": 40, "height": 40}), 0.4) and is_equal_approx(GnOnline._acg_width("Unheard001", null), 2.0),
		"where it does not say, the list knows, or its kind does")
	check(GnOnline._to_square(2048, 1024) == Vector2i(1, 2) and GnOnline._to_square(1024, 2048) == Vector2i(2, 1) and GnOnline._to_square(2048, 512) == Vector2i(1, 4)
		and GnOnline._to_square(1350, 2048) == Vector2i(3, 2) and GnOnline._to_square(2048, 2018) == Vector2i.ONE, "a picture that is not square is laid side by side until it is")
	var at_ := OS.get_user_data_dir().path_join("library_tests_wall")
	DirAccess.make_dir_recursive_absolute(at_)
	for spec in [["wall_wide", 256, 128, 2.4, 2.4], ["wall_high", 128, 256, 1.25, 2.5]]:
		var img := Image.create(spec[1], spec[2], false, Image.FORMAT_RGB8)
		img.fill(Color(0.2, 0.2, 0.2))
		img.fill_rect(Rect2i(0, 0, 32, 32), Color(0.9, 0.3, 0.1))
		img.save_png(at_.path_join(spec[0] + ".png"))
		var m := load(GnOnline.make_material(spec[0], {"albedo": at_.path_join(spec[0] + ".png")}, spec[3], {"name": spec[0], "license": "CC0-1.0", "source": "own", "id": spec[0], "author": "", "url": ""})) as BaseMaterial3D
		var got := m.albedo_texture.get_image()
		if got.is_compressed():
			got.decompress()
		var again := Vector2i(16, 144) if spec[1] > spec[2] else Vector2i(144, 16)
		check(got.get_size() == Vector2i(256, 256) and is_equal_approx(m.uv1_scale.x, 1.0 / spec[4]) and got.get_pixel(16, 16).r > 0.8 and got.get_pixelv(again).r > 0.8 and got.get_pixel(100, 100).r < 0.3,
			"%s: bricks stay as wide as they are (%s, %.2f m)" % [spec[0], got.get_size(), 1.0 / m.uv1_scale.x])
	# ambientCG names a sky, a model and a material each its own way.
	var offers := [{"attributes": "1K", "url": "http://x/sky"}, {"attributes": "LQ-1K-JPG", "url": "http://x/coarse"}, {"attributes": "1K-JPG", "url": "http://x/jpg"}]
	check(GnOnline._acg_link({"kind": "skies", "id": "Day1", "downloads": offers}, "1K") == ["1K", "http://x/sky"]
		and GnOnline._acg_link({"kind": "models", "id": "3DPear1", "downloads": offers}, "1K") == ["LQ-1K-JPG", "http://x/coarse"]
		and GnOnline._acg_link({"kind": "materials", "id": "Wood1", "downloads": offers}, "1K") == ["1K-JPG", "http://x/jpg"]
		and GnOnline._acg_link({"kind": "materials", "id": "Wood1"}, "2K") == ["2K-JPG", "https://ambientcg.com/get?file=Wood1_2K-JPG.zip"], "a download is asked for by the name it has there")
	# The pictures an .obj file's .mtl names: colour, and what is a normal or a roughness map by its name.
	Image.create(8, 8, false, Image.FORMAT_RGB8).save_jpg(at_.path_join("pear_NormalGL.jpg"))
	Image.create(8, 8, false, Image.FORMAT_RGB8).save_jpg(at_.path_join("pear_Roughness.jpg"))
	Image.create(8, 8, false, Image.FORMAT_RGB8).save_jpg(at_.path_join("pear_height.jpg"))
	var mtl := FileAccess.open(at_.path_join("pear.mtl"), FileAccess.WRITE)
	mtl.store_string("newmtl a\nmap_bump -bm 1 pear_NormalGL.jpg\nmap_Ns pear_Roughness.jpg\nnewmtl b\nmap_Bump pear_height.jpg\n")
	mtl.close()
	var worn: Dictionary = load("res://addons/genesis/core/gn_model_import.gd")._read_mtl(at_.path_join("pear.mtl"))
	check(worn.a.normal_enabled and worn.a.normal_texture != null and worn.a.roughness_texture != null and worn.a.roughness == 1.0 and not worn.b.normal_enabled, "an .obj file brings its normal and roughness maps, and a height map is not taken for one")
	_rm(at_)


func _lists() -> void:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(GnOnline.STARTER))
	check(d is Dictionary and d.groups.size() >= 4, "the program's own list of assets can be read")
	var wrong: Array = []
	for size in GnOnline.ORDER:
		var n := {"skies": 0, "materials": 0, "models": 0}
		for g in d.groups:
			var ids: Array = GnOnline._chosen(g, size)
			n[g.kind] += ids.size()
			for id in ids:
				if ids.count(id) > 1:
					wrong.append(id)
		for k in n:
			if n[k] != int(d.sizes[size][k]):
				wrong.append("%s %s: %d, not %d" % [size, k, n[k], d.sizes[size][k]])
		if float(d.sizes[size].fetch_mb) <= 0.0 or float(d.sizes[size].disk_mb) <= 0.0:
			wrong.append("%s has no size" % size)
	check(wrong.is_empty(), "nothing is in it twice, and it says how much there is (%s)" % [wrong])


func _leaf(at: Vector3, size: float, col := Color.GREEN) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := BoxMesh.new()
	q.size = Vector3(size, size, size)
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q.get_mesh_arrays())
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	am.surface_set_material(0, m)
	mi.mesh = am
	mi.position = at
	return mi


func _write(parts: Dictionary, file: String) -> String:
	var top := Node3D.new()
	for k in parts:
		parts[k].name = k
		top.add_child(parts[k])
		parts[k].owner = top
	var path := ProjectSettings.globalize_path("user://library_tests_in").path_join(file)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	doc.append_from_scene(top, state)
	doc.write_to_filesystem(state, path)
	top.free()
	return path


# What the program makes of the models it gets.
func _models(service: Node) -> void:
	var licence := {"license": "CC0-1.0", "group": "Ferns", "tags": ["shade", "forest"]}
	var ferns := _write({"fern_9_a": _leaf(Vector3(-2, 0.5, 0), 0.8), "fern_9_b": _leaf(Vector3(0, 0.5, 0), 0.8), "fern_9_c": _leaf(Vector3(2, 0.5, 1), 0.8)}, "fern_9.gltf")
	var r: Dictionary = GnAssets.add_to_user_library(ferns, "plants", "Fern 9", licence, {"each": true})
	check(r.error == "" and r.paths.size() == 3, "three ferns in one file are three plants (%s)" % [r.get("paths", r.error)])
	var c: Node3D = (load(r.paths[2]) as PackedScene).instantiate()
	var spot: Vector3 = (c.get_child(0) as Node3D).position
	check(Vector2(spot.x, spot.z).length() < 0.01 and absf(spot.y - 0.5) < 0.01, "each stands where it is put (%s)" % spot)
	c.free()
	var found: Array = GnAssets.scan().assets.filter(func(a): return a.answers("forest fern"))
	check(found.size() == 3 and found[0].label() == "Fern 9 A", "and is found by what it is said to be")
	check(GnAssets.siblings(r.paths[1]).size() == 3 and GnAssets.siblings(r.paths[1])[0] == r.paths[1], "and is painted with the other kinds of it")
	var cupboard := _write({"cupboard": _leaf(Vector3(0, 1, 0), 2.0), "cupboard_door_01": _leaf(Vector3(-3, 1, 0), 0.5), "cupboard_door_02": _leaf(Vector3(3, 1, 0), 0.5)}, "cupboard.gltf")
	check(GnAssets.add_to_user_library(cupboard, "furniture", "Cupboard", licence, {"each": true}).paths.size() == 1, "a cupboard keeps its doors")
	var bins := _write({"bin": _leaf(Vector3(1, 0.5, 0), 1.0), "bin_lid": _leaf(Vector3(1.2, 1, 0), 0.8), "bin_rust": _leaf(Vector3(-1, 0.5, 0), 1.0), "bin_rust_lid": _leaf(Vector3(-0.9, 1, 0), 0.8)}, "bin.gltf")
	r = GnAssets.add_to_user_library(bins, "props", "Bin", licence, {"each": true})
	check(r.paths.size() == 2 and str(GnAssets.info(r.paths[1]).label) == "Bin, rusted", "a new bin and a rusty one are two (%s)" % [r.get("paths", r.error)])
	var shelf := _write({"shelf": _leaf(Vector3(0, 10, 0), 20.0)}, "shelf.gltf")
	r = GnAssets.add_to_user_library(shelf, "furniture", "Shelf", licence, {"each": true, "longest": 2.0})
	var sh: Node3D = (load(r.path) as PackedScene).instantiate()
	var size := GnModelImport._box_of_all(sh).size
	check(sh.scale.is_equal_approx(Vector3.ONE) and absf(size.y - 2.0) < 0.01, "a shelf of 20 m that is said to be 2 m high is (%s)" % size)
	sh.free()
	# Glass, as files say it.
	var pane := _write({"pane": _leaf(Vector3.ZERO, 1.0, Color(0.9, 1.0, 0.95))}, "pane.gltf")
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(pane))
	j.materials[0]["pbrMetallicRoughness"]["metallicFactor"] = 0.0
	j.materials[0]["extensions"] = {"KHR_materials_transmission": {"transmissionFactor": 1.0}}
	var f := FileAccess.open(pane, FileAccess.WRITE)
	f.store_string(JSON.stringify(GnOnline._whole(j)))
	f.close()
	r = GnAssets.add_to_user_library(pane, "props", "Pane", licence)
	var g: Node = (load(r.path) as PackedScene).instantiate()
	var gm: BaseMaterial3D = null
	for mi in g.find_children("*", "MeshInstance3D", true, false) + ([g] if g is MeshInstance3D else []):
		gm = mi.mesh.surface_get_material(0)
	check(gm != null and gm.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and gm.albedo_color.a < 0.3 and gm.albedo_color.a > 0.05, "glass is seen through (%s)" % (gm.albedo_color if gm else "nothing"))
	g.free()
	# A leaf whose outline comes as a picture of its own, beside a JPEG that cannot hold it.
	var leaf := _write({"leaf": _leaf(Vector3.ZERO, 1.0)}, "leaf/leaf.gltf")
	var dir := leaf.get_base_dir()
	var green := Image.create(64, 64, false, Image.FORMAT_RGB8)
	green.fill(Color(0.2, 0.6, 0.1))
	green.save_jpg(dir.path_join("leaf_diff_1k.jpg"))
	var line := Image.create(64, 64, false, Image.FORMAT_L8)
	line.fill_rect(Rect2i(16, 0, 32, 64), Color.WHITE)
	line.save_jpg(dir.path_join("leaf_alpha_1k.jpg"))
	var given := {"Alpha": {"1k": {"jpg": {"url": "https://x/leaf_alpha_1k.jpg"}}}, "Mask": {"1k": {"jpg": {"url": "https://x/leaf_mask_1k.jpg"}}}, "bark_alpha": {"1k": {"jpg": {"url": "https://x/leaf_bark_alpha_1k.jpg"}}}}
	var lines: Dictionary = GnOnline._outlines(given, "1k", {"leaf_diff_1k.jpg": {}, "leaf_nor_1k.jpg": {}})
	check(lines.size() == 1 and str(lines["leaf_diff_1k.jpg"].url).ends_with("/leaf_alpha_1k.jpg"), "a leaf's outline is found among a model's files (%s)" % lines)
	j = JSON.parse_string(FileAccess.get_file_as_string(leaf))
	j["images"] = [{"uri": "leaf_diff_1k.jpg", "mimeType": "image/jpeg"}]
	j["textures"] = [{"source": 0}]
	j.materials[0] = {"name": "leaf", "alphaMode": "BLEND", "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0}}
	f = FileAccess.open(leaf, FileAccess.WRITE)
	f.store_string(JSON.stringify(GnOnline._whole(j)))
	f.close()
	var cut: Dictionary = await GnOnline._add_model(leaf, "plants", {"source": "polyhaven", "id": "leaf", "name": "Leaf", "license": "CC0-1.0"}, service, Callable(), {"leaf_diff_1k.jpg": "leaf_alpha_1k.jpg"})
	var lt: Node = (load(cut.path) as PackedScene).instantiate() if str(cut.error) == "" else null
	var lm2: BaseMaterial3D = null
	for mi in (lt.find_children("*", "MeshInstance3D", true, false) + ([lt] if lt is MeshInstance3D else [])) if lt else []:
		lm2 = mi.mesh.surface_get_material(0)
	var seen: Image = lm2.albedo_texture.get_image() if lm2 and lm2.albedo_texture else null
	check(lm2 != null and lm2.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR and seen != null and seen.get_pixel(4, 30).a < 0.2 and seen.get_pixel(32, 30).a > 0.8, "and it is cut out along it (%s)" % [[cut.error, lm2.transparency if lm2 else -1, seen.get_pixel(4, 30) if seen else "no picture", seen.get_pixel(32, 30) if seen else ""]])
	check(DirAccess.get_files_at(dir).size() == 4 and not FileAccess.file_exists(dir.path_join("leaf_diff_1k_cut.png")), "leaving nothing behind (%s)" % [DirAccess.get_files_at(dir)])
	if lt:
		lt.free()
	# A tree of too many triangles, made light by the built-in engine.
	if str(GnBlender.engine().kind) == "":
		print("LIBRARY_TEST note: no engine here, so no tree was made light")
		return
	var leaves := SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var one := PlaneMesh.new()
	one.size = Vector2(0.1, 0.1)
	one.subdivide_width = 2
	one.subdivide_depth = 3
	for i in 1500:
		leaves.append_from(one, 0, Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf(), 0) * TAU), Vector3(rng.randf_range(-1, 1), rng.randf_range(2, 4), rng.randf_range(-1, 1))))
	var crown := MeshInstance3D.new()
	var lm := StandardMaterial3D.new()
	lm.resource_name = "oak_leaves"
	leaves.set_material(lm)
	crown.mesh = leaves.commit()
	var tree := _write({"oak": crown}, "oak.gltf")
	var had := GnBig.triangles(crown.mesh) if is_instance_valid(crown) else 1500 * 24
	check(GnOnline._triangles_in(tree) == had, "the triangles of a file are counted without opening it (%d)" % GnOnline._triangles_in(tree))
	# (Said to be of more triangles than it is: a real one would take a minute.)
	var said: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(tree))
	for n in 40:
		said.nodes.append({"name": "again", "mesh": 0})
	var big := tree.get_base_dir().path_join("oak_big.gltf")
	f = FileAccess.open(big, FileAccess.WRITE)
	f.store_string(JSON.stringify(GnOnline._whole(said)))
	f.close()
	tree = big
	var item := {"source": "polyhaven", "id": "oak", "name": "Oak", "license": "CC0-1.0", "dimensions": [2000.0, 2000.0, 4000.0]}
	var add: Dictionary = await GnOnline._add_model(tree, "trees", item, service)
	check(str(add.error) == "", "a heavy tree comes in (%s)" % add.error)
	if str(add.error) == "":
		var t: Node = (load(add.path) as PackedScene).instantiate()
		var n: int = GnBig.count(t).triangles if not t is MeshInstance3D else GnBig.triangles(t.mesh)
		check(n > 200000 and n < 380000, "of a million and a half triangles some 300 thousand are left (%d of %d)" % [n, had * 41])
		t.free()
