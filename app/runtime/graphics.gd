extends RefCounted

# The graphics card: what it is, what draws the 3D view with it, and whether
# Cycles can render on it. What was found is kept in the settings, so it is
# looked for once, and again when the card, its driver or the engine change.

const App := preload("res://app/core/app.gd")
const GnBlender := preload("res://addons/genesis/core/gn_blender.gd")
const GnPaths := preload("res://addons/genesis/core/gn_paths.gd")

const SCRIPT := "res://addons/genesis/blender/oriel_check.py"
## Names of things that draw without a graphics card.
const SOFTWARE := ["llvmpipe", "softpipe", "swrast", "swiftshader", "basic render", "lavapipe", "software"]
const DISCRETE := ["geforce", "rtx", "gtx", "quadro", "tesla", "nvidia", "radeon rx", "radeon pro", "arc a", "arc b", "arc(tm)"]
const BUILT_IN := ["intel", "uhd", "iris", "vega", "radeon graphics", "radeon(tm) graphics", "adreno", "apple"]
## How Cycles reaches a card, in words.
const WAYS := {"OPTIX": "OptiX", "CUDA": "CUDA", "HIP": "HIP", "ONEAPI": "oneAPI", "METAL": "Metal"}

static var _busy := false


## {"name": as the driver says it, "short": as a person says it, "kind":
## "discrete" | "integrated" | "software" | "other", "way": "Vulkan 1.3" or
## "OpenGL", "full": whether the full renderer is in use}.
static func card() -> Dictionary:
	if DisplayServer.get_name() == "headless":
		return {"name": "", "short": "None", "kind": "software", "way": "", "full": false}
	var name := RenderingServer.get_video_adapter_name()
	var method := RenderingServer.get_current_rendering_method()
	var driver := RenderingServer.get_current_rendering_driver_name()
	var way := "OpenGL"
	if driver == "vulkan":
		way = "Vulkan %s" % RenderingServer.get_video_adapter_api_version().get_slice(".", 0) + "." + RenderingServer.get_video_adapter_api_version().get_slice(".", 1)
	elif driver == "d3d12":
		way = "Direct3D 12"
	elif driver == "metal":
		way = "Metal"
	return {"name": name, "short": short_name(name), "kind": kind_of(name, RenderingServer.get_video_adapter_type()), "way": way,
		"full": method == "forward_plus"}


static func kind_of(name: String, type := RenderingDevice.DEVICE_TYPE_OTHER) -> String:
	var n := name.to_lower()
	if type == RenderingDevice.DEVICE_TYPE_CPU or SOFTWARE.any(func(w): return n.contains(w)):
		return "software"
	if type == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU:
		return "discrete"
	if type == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
		return "integrated"
	if DISCRETE.any(func(w): return n.contains(w)):
		return "discrete"
	if BUILT_IN.any(func(w): return n.contains(w)):
		return "integrated"
	return "other"


## "NVIDIA GeForce RTX 4070 Laptop GPU/PCIe/SSE2" is "RTX 4070 Laptop" to a person.
static func short_name(name: String) -> String:
	var n := name.get_slice("/", 0).get_slice(" (", 0) if not name.to_lower().begins_with("intel") else name.get_slice("/", 0)
	if SOFTWARE.any(func(w): return name.to_lower().contains(w)):
		return "No graphics card"
	for w in ["NVIDIA ", "GeForce ", "AMD ", "ATI ", "Mesa ", "(R)", "(TM)", " GPU", " Graphics", "Corporation "]:
		n = n.replace(w, "" if w != " Graphics" else " graphics")
	n = n.strip_edges()
	return n if n != "" else name


## How hard the 3D view should work on this card.
static func quality_for(kind: String) -> String:
	return {"discrete": "best", "integrated": "balanced", "software": "fast"}.get(kind, "balanced")


## The 3D view's quality as set, or as suits the card when that is left to the program.
static func view_quality() -> String:
	var q := str(App.settings.get_value("view_quality", "auto"))
	return q if q in ["fast", "balanced", "best"] else quality_for(card().kind)


# ------------------------------------------------------------- Cycles
## What was found last: {"devices", "best", "gpu_s", "cpu_s", "key", ...}; empty when nothing is known.
static func known() -> Dictionary:
	var k: Variant = App.settings.get_value("graphics", {})
	return k if k is Dictionary and str(k.get("key", "")) == _key() else {}


# What the findings hold for: this card, and this engine.
static func _key() -> String:
	return "%s|%s" % [RenderingServer.get_video_adapter_name(), GnBlender.at_hand()]


## Whether Cycles renders on a graphics card here, as far as is known: 1 yes, 0 no, -1 not looked yet.
static func cycles_on_card() -> int:
	var k := known()
	if k.is_empty():
		return -1
	return 0 if str(k.get("best", "")) == "" or str(App.settings.get_value("render_device", "auto")) == "cpu" else 1


## The device Cycles uses, in words: "RTX 4070 (OptiX)" or "the processor (15 threads)".
static func cycles_device() -> String:
	var k := known()
	var best := str(k.get("best", ""))
	if best != "" and str(App.settings.get_value("render_device", "auto")) != "cpu":
		for d in k.get("devices", []):
			if str(d.type) == best:
				return "%s (%s)" % [short_name(str(d.name)), WAYS.get(best, best)]
	var threads := maxi(OS.get_processor_count() - 1, 1)
	return "the processor (%d thread%s)" % [threads, "" if threads == 1 else "s"]


static func is_busy() -> bool:
	return _busy


## Asks the engine what it can render on; with `timed`, also how fast each
## is, and with `eevee` whether Eevee draws. Takes a few seconds (longer when timed), in a program of its own.
## `progress` gets a line of words. Returns what known() returns from then on,
## with "error" when it could not be done.
static func check(host: Node, timed := false, progress := Callable(), eevee := false) -> Dictionary:
	if _busy:
		return {"error": "The check is running already."}
	var program := GnBlender.at_hand()
	if program == "":
		program = str(GnBlender.engine().get("path", ""))
	if program == "":
		return {"error": "The photoreal engines were not found. They come with the program."}
	_busy = true
	var dir: String = GnBlender.new_job_dir("check")
	var script := dir.path_join("oriel_check.py")
	var f := FileAccess.open(script, FileAccess.WRITE)
	f.store_string(FileAccess.get_file_as_string(SCRIPT))
	f.close()
	var result := dir.path_join("result.json")
	var args := PackedStringArray(GnPaths.PYTHON + ["-u", script, "--", result] if program.get_file().to_lower().begins_with("python")
		else ["-b", "--factory-startup", "--python", script, "--", result])
	if timed:
		args.append("--time")
	if eevee:
		args.append("--eevee")
	var pid := OS.create_process(program, args)
	var r := {}
	if pid > 0:
		var until := Time.get_ticks_msec() + (240000 if timed else 60000)
		while OS.is_process_running(pid) and Time.get_ticks_msec() < until:
			await host.get_tree().create_timer(0.3).timeout
			r = _read(result)
			if progress.is_valid() and str(r.get("note", "")) != "":
				progress.call(str(r.note))
		if OS.is_process_running(pid):
			OS.kill(pid)
	r = _read(result)
	_busy = false
	if r.is_empty() or str(r.get("state", "")) == "failed":
		return {"error": "The engine could not be asked: %s" % str(r.get("note", "it did not start."))}
	var keep: Dictionary = known().duplicate(true)
	for k in ["devices", "best", "blender"]:
		keep[k] = r.get(k)
	if timed:
		keep["gpu_s"] = float(r.get("gpu_s", -1.0))
		keep["cpu_s"] = float(r.get("cpu_s", -1.0))
	if eevee:
		keep["eevee_s"] = float(r.get("eevee_s", -1.0))
		keep["eevee_note"] = str(r.get("eevee_note", ""))
	keep["key"] = _key()
	App.settings.set_value("graphics", keep)
	App.settings.save()
	return keep


static func _read(file: String) -> Dictionary:
	if not FileAccess.file_exists(file):
		return {}
	var j := JSON.new()
	return j.data if j.parse(FileAccess.get_file_as_string(file)) == OK and j.data is Dictionary else {}


## The driver's version and the card's memory, from the driver itself; slow
## to ask on some computers, so call it on a thread. {"driver", "memory_mb"}.
static func driver() -> Dictionary:
	var out := {"driver": "", "memory_mb": 0}
	var info := OS.get_video_adapter_driver_info()
	if info.size() >= 2:
		out.driver = info[1]
	if RenderingServer.get_video_adapter_name().to_lower().contains("nvidia") or RenderingServer.get_video_adapter_vendor().to_lower().contains("nvidia"):
		var said: Array = []
		if GnPaths.run("nvidia-smi", PackedStringArray(["--query-gpu=driver_version,memory.total", "--format=csv,noheader,nounits"]), said, false) == 0 and not said.is_empty():
			var parts := str(said[0]).strip_edges().get_slice("\n", 0).split(",")
			if parts.size() >= 2:
				out.driver = parts[0].strip_edges()
				out.memory_mb = int(parts[1].strip_edges())
	return out


## What to do about what was found, most important first: [["good" | "warn", words]...].
static func advice(c: Dictionary, k: Dictionary) -> Array:
	var out: Array = []
	var linux := OS.get_name() == "Linux"
	if c.kind == "software":
		out.append(["warn", "The 3D view is drawn by the processor, which is slow. If this computer has a graphics card, install its driver%s and start Oriel again." % (
			" (on Ubuntu: sudo ubuntu-drivers install)" if linux else " from its maker's page")])
	elif not c.full:
		out.append(["warn", "The 3D view is in its simple mode (%s): no soft shadows, no reflections in it. A newer driver with Vulkan brings the full one. Pictures by Cycles and Eevee are not affected." % c.way])
	if not k.is_empty():
		var best := str(k.get("best", ""))
		if best == "" and c.kind == "discrete":
			var nvidia: bool = str(c.name).to_lower().contains("nvidia") or str(c.name).to_lower().contains("geforce")
			out.append(["warn", ("Cycles does not see the card, so the processor renders. It needs NVIDIA's own driver, 535 or newer%s." % (" (nouveau will not do)" if linux else "")) if nvidia
				else "Cycles does not see the card, so the processor renders. An AMD card needs %s; an Intel Arc card a recent driver." % ("the ROCm/HIP runtime (package hip-runtime-amd)" if linux else "a driver from 2024 or newer")])
		elif best == "":
			out.append(["info", "Cycles renders on the processor here. Eevee is much faster on this computer: choose it under Render."])
		else:
			out.append(["good", "Cycles renders on the graphics card."])
		var g := float(k.get("gpu_s", -1.0))
		var p := float(k.get("cpu_s", -1.0))
		if g > 0.0 and p > 0.0 and g > p:
			out.append(["info", "The processor is faster than the graphics card here: choose Processor below."])
	return out
