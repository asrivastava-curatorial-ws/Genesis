extends RefCounted

# The user's settings, kept as one JSON file in the user data folder. A file
# that cannot be read is set aside, never overwritten blindly, and the program
# starts with defaults.

signal changed(key: String)

const SCHEMA := 1
const MAX_RECENT := 12

var path: String
var _data := {}


func _init(file := "user://settings.json") -> void:
	path = file
	_data = defaults()


## Every setting there is, with its first value. A setting that is not here is
## forgotten when the program closes; one whose first value is an empty group
## keeps whatever was put in it.
static func defaults() -> Dictionary:
	return {
		"schema": SCHEMA,
		# How the program looks: night, contrast or day; its typeface; its size.
		"palette": "night",
		"typeface": "JetBrains Mono",
		"ui_scale": 1.0,
		"show_everything": false,
		"recent_projects": [],
		"projects_dir": "",
		"blender_path": "",
		"system_file_dialogs": true,
		"files": {},                 # the folder each kind of file was picked from last
		# Eevee and Cycles: which renderer the Render and Movie pages use, the
		# quality per engine, and the device Cycles renders on.
		"renderer": "godot",
		"photoreal_engine": "cycles",
		"render_quality": {"eevee": "Good", "cycles": "Good"},
		"render_caustics": false,
		"render_device": "auto",
		"film_encoder": "auto",      # "processor": never the graphics card's encoder
		"render_engine_path": "",
		"render_times": {},          # how long pictures take on this computer, by engine and quality
		"view_quality": "auto",
		"graphics": {},              # what the graphics check found last
		"recent_assets": [],
		"library_dir": "",
		"library": {},               # how far the asset library has been fetched
		"guide": {"done": [], "hidden": false, "seen": false},
		"osc_listen": false,
		"osc_port": 9000,
		"layout": {
			"pages_visible": true, "scene_visible": true, "tray_visible": true, "console_visible": false, "timeline_visible": false,
			"pages_offset": 0, "panel_offset": -14, "tray_offset": -44, "scene_offset": 0, "grid": false,
		},
		"window": {"maximized": false, "width": 0, "height": 0, "x": 0, "y": 0},
	}


## Whether there is such a setting ("files/last/model" is in the group "files").
func knows(key: String) -> bool:
	return defaults().has(key.get_slice("/", 0))


## A JSON file's contents, or null when it cannot be read. Quiet: a damaged
## file is the caller's to report, in words the user understands.
static func read_json(file: String) -> Variant:
	if not FileAccess.file_exists(file):
		return null
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(file)) != OK:
		return null
	return j.data


## Reads the file. Returns "" normally, or a sentence for the user when the file
## was unreadable and has been set aside.
func load_from_disk() -> String:
	if not FileAccess.file_exists(path):
		return ""
	var parsed: Variant = read_json(path)
	if not parsed is Dictionary:
		var aside := path + ".bad"
		if FileAccess.file_exists(aside):
			DirAccess.remove_absolute(aside)
		DirAccess.rename_absolute(path, aside)
		return "The settings file could not be read, so it was kept as %s and the defaults are in use." % aside.get_file()
	_data = defaults()
	_merge(_data, parsed)
	return ""


# Takes values from `from` where `into` already has the key with the same kind of
# value, so a hand-edited or old file cannot put the wrong type in a setting.
# (JSON has one number type, so whole numbers come back as floats.)
func _merge(into: Dictionary, from: Dictionary) -> void:
	for k in from:
		if not into.has(k):
			continue
		var have: Variant = into[k]
		var got: Variant = from[k]
		if have is Dictionary and got is Dictionary:
			if (have as Dictionary).is_empty():
				into[k] = got
			else:
				_merge(have, got)
		elif have is int and got is float and is_equal_approx(got, roundf(got)):
			into[k] = int(got)
		elif have is float and (got is float or got is int):
			into[k] = float(got)
		elif typeof(have) == typeof(got):
			into[k] = got
	_data["ui_scale"] = clampf(float(_data["ui_scale"]), 0.5, 3.0)


func save() -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(_data, "\t"))
	f.close()
	# Write beside, then swap: a crash mid-write leaves the old file intact.
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	return DirAccess.rename_absolute(tmp, path) == OK


## A value by name; "layout/panel_offset" reaches into a group.
func get_value(key: String, fallback: Variant = null) -> Variant:
	var d: Variant = _data
	for part in key.split("/"):
		if d is Dictionary and d.has(part):
			d = d[part]
		else:
			return fallback
	return d


func set_value(key: String, value: Variant) -> void:
	var parts := key.split("/")
	var d := _data
	for i in parts.size() - 1:
		if not d.get(parts[i]) is Dictionary:
			d[parts[i]] = {}
		d = d[parts[i]]
	if d.get(parts[-1]) == value:
		return
	d[parts[-1]] = value
	changed.emit(key)


func recent_projects() -> Array[String]:
	var out: Array[String] = []
	for p in get_value("recent_projects", []):
		out.append(str(p))
	return out


func push_recent(folder: String) -> void:
	var list := recent_projects()
	folder = folder.simplify_path()
	list.erase(folder)
	list.push_front(folder)
	set_value("recent_projects", list.slice(0, MAX_RECENT))
	# Written at once, so the list survives a crash or a killed program.
	save()


func remove_recent(folder: String) -> void:
	var list := recent_projects()
	list.erase(folder.simplify_path())
	set_value("recent_projects", list)
	save()
