extends Node

# Fetches the free asset library in the background, a few things at a time,
# while the person works: any dialog may close, and the status bar says how
# far it is. It can be paused, and carries on where it stopped, now or the
# next time the program runs; nothing is fetched twice (gn_online.gd keeps
# the record and gn_download.gd the half-finished files).

const App := preload("res://app/core/app.gd")
const GnOnline := preload("res://addons/genesis/core/gn_online.gd")
const GnMaterials := preload("res://addons/genesis/core/gn_materials.gd")
const GnPack := preload("res://addons/genesis/core/gn_pack.gd")
const GnAssets := preload("res://addons/genesis/core/gn_assets.gd")

## How many things are fetched at once.
const AT_ONCE := 4
const SIZES := ["small", "standard", "large", "everything"]
const NAMES := {"small": "A taste", "standard": "Standard", "large": "Large", "everything": "Everything"}


## A size in words: [its name, how much there is to fetch, what is in it].
static func described(which: String) -> Array:
	var d: Dictionary = GnOnline.pack_size(which)
	if which == "everything":
		return [NAMES[which], "%s or more" % big(d.fetch_mb), "All of Poly Haven and ambientCG: thousands"]
	return [NAMES[which], "About %s" % big(d.fetch_mb), "%d skies, %d materials and %d models%s" % [d.skies, d.materials, d.models,
		", finer" if which == "large" else ""]]


## Megabytes in words.
static func big(mb: float) -> String:
	if mb >= 9950.0:
		return "%d GB" % roundi(mb / 1000.0)
	return "%.1f GB" % (mb / 1000.0) if mb >= 950.0 else "%d MB" % int(maxf(snappedf(mb, 10.0), 10.0))


## Something has moved on; read `state`, `done`, `total`, `line`.
signal changed

## "" (nothing going on), "planning", "running", "stopping"; "adding" while a
## pack comes in, "saving" while one is made.
var state := ""
var size := ""
var done := 0
var total := 0
var megabytes := 0.0
var line := ""
var failed: Array = []

var _queue: Array = []
var _workers := 0
var _stop := false
var _down := {}
var _missing: Array = []           # what could not even be listed: a source that is away
var _began := 0
var _done_at_start := 0


func _init() -> void:
	name = "Library"


## Takes up what was fetched by the script, or unpacked into the library's
## folder by hand, while the program was closed.
func look_after() -> void:
	await get_tree().create_timer(3.0).timeout
	if not is_busy() and GnOnline.has_pending():
		await _take_up("")


## Puts the work by, so that the program can close.
func put_by() -> void:
	_stop = true
	await GnOnline.put_by(get_tree())


func is_busy() -> bool:
	return state != ""


## What has been fetched so far, as the settings remember it:
## {"size", "done", "total", "finished": bool}.
static func so_far() -> Dictionary:
	var k: Variant = App.settings.get_value("library", {})
	return k if k is Dictionary else {}


## Starts fetching a pack, or carries on with it.
func start(which: String) -> void:
	if is_busy() or not SIZES.has(which):
		return
	size = which
	state = "planning"
	line = "Asking Poly Haven and ambientCG what they have…"
	done = 0
	total = 0
	megabytes = 0.0
	failed.clear()
	_down.clear()
	_stop = false
	changed.emit()
	var plan: Dictionary = await GnOnline.plan_pack(which, self, func(): return _stop)
	if _stop or not is_inside_tree():
		_finish()
		return
	_queue = plan.items
	_missing = plan.errors
	total = _queue.size()
	if total == 0:
		var why := " ".join(PackedStringArray(plan.errors)) if not plan.errors.is_empty() else "There was nothing to fetch."
		state = ""
		line = why
		App.notify.warning("The library could not be fetched.", why)
		changed.emit()
		return
	# What is here already is counted, not fetched.
	_queue = _queue.filter(func(p): return not GnOnline.have(str(p[0].source), str(p[0].id)))
	done = total - _queue.size()
	_done_at_start = done
	_began = Time.get_ticks_msec()
	state = "running"
	_remember(false)
	changed.emit()
	for i in mini(AT_ONCE, maxi(_queue.size(), 1)):
		_work()


## Stops after what is being fetched now has been put by; start() carries on.
func pause() -> void:
	if state in ["running", "planning", "adding", "saving"]:
		_stop = true
		state = "stopping"
		line = "Stopping…"
		changed.emit()


func _work() -> void:
	_workers += 1
	while not _queue.is_empty() and not _stop and is_inside_tree():
		var job: Array = _queue.pop_front()
		var it: Dictionary = job[0]
		if _down.has(it.source):
			failed.append(str(it.name))
			continue
		line = str(it.name)
		changed.emit()
		var r: Dictionary = await GnOnline.get_asset(it, str(job[1]), self, func(_g, _t, note): if note != "":
			line = note
			changed.emit(), func(): return _stop)
		if not is_inside_tree():
			return
		if str(r.error) == "":
			done += 1
			megabytes += int(r.get("bytes", 0)) / 1048576.0
			if done % 5 == 0:
				_remember(false)
		elif not _stop:
			failed.append(str(it.name))
			print("Oriel library: %s: %s" % [it.name, r.error])
			if GnOnline.is_unreachable(str(r.error)):
				_down[it.source] = true
		changed.emit()
		await get_tree().process_frame
	_workers -= 1
	if _workers == 0:
		_finish()


func _finish() -> void:
	var whole := total > 0 and done + failed.size() >= total and not _stop
	var was := state
	state = ""
	_stop = false
	if total > 0:
		_remember(whole and _down.is_empty() and _missing.is_empty())
		if App.main and done > _done_at_start:
			App.main.library_changed()
	if whole and _down.is_empty() and not _missing.is_empty():
		line = " ".join(PackedStringArray(_missing))
		App.notify.warning("%d things are ready, but not the whole library." % done, line + " Carry on later to get the rest.")
	elif whole and _down.is_empty():
		line = ""
		App.notify.success("The library is ready: %d things to use." % done,
			"Models are under Objects, materials under Materials, skies under Light." + (" %d could not be fetched; get it again to try those." % failed.size() if not failed.is_empty() else ""))
	elif not _down.is_empty():
		line = "%s could not be reached." % " and ".join(PackedStringArray(_down.keys().map(func(k): return GnOnline.SOURCES.get(k, k))))
		App.notify.warning("The library is not whole yet: %d of %d." % [done, total], line + " Check the internet connection, then carry on.")
	elif was != "":
		line = "Paused at %d of %d. Carry on whenever you like." % [done, total] if total > 0 else "Stopped."
	changed.emit()


func _remember(finished: bool) -> void:
	App.settings.set_value("library", {"size": size, "done": done, "total": total, "finished": finished})
	App.settings.save()


# ------------------------------------------------------------------ packs (gn_pack.gd)

## Brings a pack (a .zip) into the library, in the background.
func add_pack(file: String) -> void:
	await add_packs([file])


## Brings in several, one after the other.
func add_packs(files: PackedStringArray) -> void:
	if is_busy() or files.is_empty():
		return
	var came := PackedStringArray()
	var fresh := 0
	var left_out := 0
	var trouble := ""
	for file in files:
		_begin("adding", "Opening %s…" % file.get_file())
		var r: Dictionary = await GnPack.unpack(file, self, _step, func(): return _stop)
		for n in r.left_out:
			print("Oriel library: left out of %s: %s" % [file.get_file(), n])
		fresh += int(r.new)
		left_out += r.left_out.size()
		if r.error == "":
			came.append(file.get_file().get_basename())
			continue
		trouble = r.error
		if _stop:
			break
		App.notify.warning("The pack did not come in." if files.size() == 1 else "%s did not come in." % file.get_file(), r.error)
	if _stop or came.is_empty():
		_end(trouble)
		_stop = false
		return
	state = ""
	await _take_up(" and ".join(came) if came.size() < 3 else "%d packs" % came.size(), fresh, left_out)


# Makes library items of what waits in the library's folder.
func _take_up(pack: String, files := 0, left_out := 0) -> void:
	_begin("adding", "Getting things ready…")
	var n: int = await GnOnline.import_pending(self, _step, func(): return _stop)
	var now := _counts()
	var stopped := _stop
	_end("Stopped. The rest is done when Oriel opens next." if stopped else "")
	_stop = false
	if App.main:
		App.main.library_changed()
	if stopped:
		return
	if pack != "":
		App.notify.success("In your library: %s." % pack if files > 0 else "Your library has all of this already: %s." % pack,
			"In all you have %d models, %d materials and %d skies." % [now.models, now.materials, now.skies]
			+ (" %d things in it were left out: they are not what a library is made of." % left_out if left_out > 0 else ""))
	elif n > 0:
		App.notify.success("%d new things are in your library." % n, "You have %d models, %d materials and %d skies." % [now.models, now.materials, now.skies])


static func _counts() -> Dictionary:
	var skies := GnOnline.library().path_join("skies")
	return {"models": GnAssets.scan().assets.filter(func(a): return a.user).size(), "materials": GnOnline.user_materials().size(),
		"skies": Array(DirAccess.get_files_at(skies)).filter(func(f): return str(f).get_extension() in ["hdr", "exr"]).size() if DirAccess.dir_exists_absolute(skies) else 0}


## Writes the library as a pack (a .zip) for other computers.
func save_pack(file: String) -> void:
	if is_busy():
		return
	_begin("saving", "Looking through the library…")
	var r: Dictionary = await GnPack.make(file, GnPack.KINDS, self, _step, func(): return _stop)
	var stopped := _stop
	_end("Stopped; no pack was made." if stopped else "")
	_stop = false
	if stopped:
		return
	if r.error != "":
		App.notify.warning("The pack was not made.", r.error)
		return
	App.notify.success("The pack is ready: %s." % file.get_file(), "%d models, %d materials and %d skies, %s.%s" % [r.models, r.materials, r.skies,
		big(r.bytes / 1000000.0), " %d were left out: their licence does not let you pass them on." % r.left_out.size() if not r.left_out.is_empty() else ""])


func _begin(what: String, words_: String) -> void:
	state = what
	line = words_
	done = 0
	total = 0
	megabytes = 0.0
	_stop = false
	_done_at_start = 0
	_began = Time.get_ticks_msec()
	changed.emit()


func _step(i: int, all: int, name_: String) -> void:
	done = i
	total = all
	line = name_
	changed.emit()


func _end(words_: String) -> void:
	state = ""
	line = words_
	changed.emit()


## How far it is, in a few words; "" when nothing is going on.
func words() -> String:
	match state:
		"planning":
			return "Library: looking…"
		"adding":
			return "Library: adding %d of %d" % [done, total] if total > 0 else "Library: adding…"
		"saving":
			return "Library: saving %d of %d" % [done, total] if total > 0 else "Library: saving…"
		"running", "stopping":
			return "Library %d of %d" % [done, total]
	return ""


## About how long it will take still, in seconds, or -1 when that cannot be said yet.
func seconds_left() -> float:
	var here := done - _done_at_start
	if not state in ["running", "adding", "saving"] or here < 3:
		return -1.0
	return (Time.get_ticks_msec() - _began) / 1000.0 / here * (total - done)
