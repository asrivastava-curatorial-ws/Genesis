extends SceneTree

# The whole library in one click (app/runtime/library_service.gd) against
# local stand-ins for Poly Haven and ambientCG (tests/mock_server.py with
# tests/make_online_fixtures.py ... many): what a pack is made of, pausing,
# carrying on, nothing fetched twice, a source that is away, and everything
# there is, page after page.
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
	print("LIBRARY_TEST RESULT %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
