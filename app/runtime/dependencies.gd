extends RefCounted

# The free programs Oriel uses for what it does not do itself, whether each is
# here, and which version. They come with it, in engine/ and tools/ beside the
# program; one that is missing takes only its own feature with it.

const GnFfmpeg := preload("res://addons/genesis/core/gn_ffmpeg.gd")
const GnModelImport := preload("res://addons/genesis/core/gn_model_import.gd")
const GnUpscale := preload("res://addons/genesis/core/gn_upscale.gd")
const GnCadImport := preload("res://addons/genesis/cad/gn_cad_import.gd")
const GnBlender := preload("res://addons/genesis/core/gn_blender.gd")
const GnPaths := preload("res://addons/genesis/core/gn_paths.gd")
const GnTools := preload("res://addons/genesis/core/gn_tools.gd")


## One row per program: name, what it is for, where it was found ("" if not),
## its version text, how to get it, whether it came with Oriel, and whether it
## is only a choice (nothing is lost without it). With `quick`, none of them is
## started to ask for its version: for the beginning, when nobody should wait.
static func check(quick := false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var eng: Dictionary = GnBlender.engine()
	out.append(_row("Eevee and Cycles", "Photoreal pictures and films, .blend files, and IFC, USD, Collada, Alembic, STL and PLY models", str(eng.path),
		str(eng.label), "They come with Oriel, in engine/ beside it: install it again."))
	var ff := GnFfmpeg.find()
	out.append(_row("FFmpeg", "Films (MP4) and live video on screens", ff, _version(ff, ["-version"], quick),
		"It comes with Oriel, in tools/ beside it. Your own: sudo apt install ffmpeg, or winget install Gyan.FFmpeg."))
	var esr := GnUpscale.exe() if GnUpscale.installed() else ""
	out.append(_row("Real-ESRGAN", "Making a finished picture two or four times larger, on this computer", esr,
		"realesrgan-ncnn-vulkan %s, model %s" % [GnUpscale.VERSION, GnUpscale.MODEL] if esr != "" else "",
		"The first enlargement fetches it (about %d MB) and checks its fingerprint." % GnUpscale.download_mb()))
	var pdf := GnCadImport.pdf_reader()
	out.append(_row("PDF pages", "Floor plans that come as PDFs", GnBlender.at_hand() if pdf == "engine" else pdf,
		"PDFium" if pdf == "engine" else _version(pdf, ["-v"], quick), "It comes with the render engines. Your own: sudo apt install poppler-utils."))
	var oda := GnCadImport.find_oda()
	var libre := GnCadImport.libredwg()
	out.append(_row("DWG drawings", "CAD drawings as DWG (DXF needs nothing)", oda if oda != "" else libre,
		"ODA File Converter" if oda != "" else ("LibreDWG" + _version(libre, ["--version"], quick).trim_prefix("dwg2dxf")) if libre != "" else "",
		"LibreDWG comes with Oriel, in tools/ beside it."))
	if oda == "":
		out.append(_row("ODA File Converter", "Reads more of the newest DWG files than LibreDWG does", "", "",
			"Free to download, not open source: opendesign.com/guestfiles/oda_file_converter", true))
	var bl := GnModelImport.find_blender()
	out.append(_row("Blender", "Your own Blender for .blend files, instead of the engine inside Oriel", bl, _version(bl, ["--version"], quick),
		"Not needed. blender.org/download if you want one.", true))
	return out


static func _row(name: String, purpose: String, path: String, version: String, how: String, choice := false) -> Dictionary:
	var beside := OS.get_executable_path().get_base_dir()
	return {"name": name, "purpose": purpose, "path": path, "found": path != "", "version": version, "how": how, "choice": choice,
		"inside": path != "" and (path.begins_with(beside + "/") or GnTools.is_own(path))}


## The first line a program prints about its version, or "".
static func _version(program: String, args: Array, quick := false) -> String:
	if program == "" or quick:
		return ""
	var out := []
	if GnPaths.run(program, args, out, true) != 0 and out.is_empty():
		return ""
	var text := "\n".join(out).strip_edges()
	return text.get_slice("\n", 0).strip_edges().left(120)


## Just the version number from a program's version line ("ffmpeg version
## 6.1.1-3ubuntu5 Copyright (c)..." gives "6.1.1"), or the line if it has none.
static func short_version(line: String) -> String:
	var rx := RegEx.create_from_string("\\d+\\.\\d+(\\.\\d+)?")
	var m := rx.search(line)
	return m.get_string() if m else line


## The table as text, for the log and bug reports.
static func report(quick := false) -> String:
	var lines := PackedStringArray()
	for r in check(quick):
		lines.append("%-20s %s  %s" % [r.name, ("comes with it" if r.inside else "found") if r.found else ("not here (a choice)" if r.choice else "missing"),
			r.version if r.version != "" else r.path])
	return "\n".join(lines)
