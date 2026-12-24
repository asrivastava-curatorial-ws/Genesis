extends Node

# Fetches the free asset library in the background, a few things at a time,
# while the person works: any dialog may close, and the status bar says how
# far it is. It can be paused, and carries on where it stopped, now or the
# next time the program runs; nothing is fetched twice (gn_online.gd keeps
# the record and gn_download.gd the half-finished files).

const App := preload("res://app/core/app.gd")
const GnOnline := preload("res://addons/genesis/core/gn_online.gd")
const GnMaterials := preload("res://addons/genesis/core/gn_materials.gd")

## How many things are fetched at once.
const AT_ONCE := 4
const SIZES := {
	"small": ["A taste", "About 150 MB", "6 skies, 12 materials and 6 models"],
	"standard": ["Standard", "About 700 MB", "16 skies, 41 materials and 20 models"],
	"large": ["Large", "About 2.5 GB", "32 skies, 88 materials and 50 models, finer"],
	"everything": ["Everything", "20 GB or more", "All of Poly Haven and ambientCG: thousands"],
}

## Something has moved on; read `state`, `done`, `total`, `line`.
signal changed

## "" (nothing going on), "planning", "running", "stopping".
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
	if state in ["running", "planning"]:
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
			for f in GnOnline.manifest().assets.get(GnOnline.key(str(it.source), str(it.id)), {}).get("files", []):
				megabytes += FileAccess.get_size(str(f)) / 1048576.0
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


## How far it is, in a few words; "" when nothing is going on.
func words() -> String:
	match state:
		"planning":
			return "Library: looking…"
		"running", "stopping":
			return "Library %d of %d" % [done, total]
	return ""


## About how long it will take still, in seconds, or -1 when that cannot be said yet.
func seconds_left() -> float:
	var here := done - _done_at_start
	if state != "running" or here < 3:
		return -1.0
	return (Time.get_ticks_msec() - _began) / 1000.0 / here * (total - done)
