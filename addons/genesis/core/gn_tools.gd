@tool
extends RefCounted

# The free programs that come with Oriel, in tools/ beside it: FFmpeg (films
# and live video), Real-ESRGAN (making pictures larger) and LibreDWG's
# dwg2dxf (DWG drawings). Each runs as a program of its own, and each has its
# licence beside it. tools/build_tools.sh puts them there.

## The full path of `rel` ("ffmpeg/ffmpeg"; ".exe" is added on Windows), or "" when it did not come along.
static func program(rel: String) -> String:
	var p := folder(rel.get_base_dir())
	if p == "":
		return ""
	p = p.path_join(rel.get_file() + (".exe" if OS.get_name() == "Windows" else ""))
	return p if FileAccess.file_exists(p) else ""


## The folder of one of them, or "".
static func folder(which: String) -> String:
	for base in _bases():
		var d: String = str(base).path_join(which)
		if DirAccess.dir_exists_absolute(d):
			return d
	return ""


## Whether a program is one of those that came along.
static func is_own(path: String) -> bool:
	return _bases().any(func(b): return path.begins_with(str(b).path_join("")))


static func _bases() -> Array:
	var out: Array = []
	var told := OS.get_environment("ORIEL_TOOLS")
	if told != "":
		out.append(told)
	out.append(OS.get_executable_path().get_base_dir().path_join("tools"))
	if not OS.has_feature("template"):
		# Run from the source: where tools/build_tools.sh leaves them.
		out.append(ProjectSettings.globalize_path("res://build").path_join("tools-windows" if OS.get_name() == "Windows" else "tools"))
	return out
