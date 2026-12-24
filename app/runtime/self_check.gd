extends RefCounted

# Tries everything that comes with Oriel, on this computer: the graphics card,
# Cycles and Eevee, a film, an enlargement, a PDF and a DWG. For the button in
# Tools > What Oriel Uses, and from a terminal:
#
#   Oriel -- --check [file for the report]
#
# It says what works, how fast, and why the rest does not; nothing is changed.
# From a terminal it also makes a new project and renders a picture of it.

const App := preload("res://app/core/app.gd")
const Graphics := preload("res://app/runtime/graphics.gd")
const Dependencies := preload("res://app/runtime/dependencies.gd")
const AboutDialog := preload("res://app/ui/about_dialog.gd")
const PdfFile := preload("res://app/pdf_file.gd")
const GnBlender := preload("res://addons/genesis/core/gn_blender.gd")
const GnCameras := preload("res://addons/genesis/core/gn_cameras.gd")
const GnCadImport := preload("res://addons/genesis/cad/gn_cad_import.gd")
const GnDxf := preload("res://addons/genesis/cad/gn_dxf.gd")
const GnFfmpeg := preload("res://addons/genesis/core/gn_ffmpeg.gd")
const GnPaths := preload("res://addons/genesis/core/gn_paths.gd")
const GnPhotoreal := preload("res://addons/genesis/core/gn_photoreal.gd")
const GnUpscale := preload("res://addons/genesis/core/gn_upscale.gd")

## A room of 6 × 4 m with a round column, drawn for this, as a DWG (AutoCAD 2000).
const DWG := "QUMxMDE1AAAAAAAPAdwAAAAXFx4ABgAAAABhAAAAPgEAAAGfAQAAJgAAAAI/AwAAIAAAAAMAAAAAAAAAAARfAwAABAAAAAVjAwAAewAAAJyWlaBOKJmCGuVeQeBfnTpNAM97HyP93jipX3xouE5tM18YAQAAqqpGJQAAAKqqqqqqqkEkySamZmZmZnJP6qqqqoAAAAAAAA4D+aqqoCAQZQUFBQUKqqoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAKqqpQUJQqqqqqqqqqAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACqqqUFCUKqqqqqqqqqAqArXo3A9Csc/oZmZmZmZmOUBmkFVVVVFUlBQUFBQoxATEgMDAwMDBQMDELUFBQQFRqUFBQkEkmezAwMDAwMDAwLTAwMDAtMDAwMC0wMDAwLTAwMDAwMDAwMDAwMH1JntERTZBOTVDMy0yRDAxLTRBNzctQUMyOC0zQzQyRkNGRkY2NTd9UFEfUFBQqsgIMITg3AIhx1agg5dHsZLMoI2hxLjEqfjFwNz0X+fPtooAAAAAPcByXjtHO1YHOj8jC6AYMEl1yg0AAA0ATBAAAAAAQGpAMDEfMD2MCgBRkAAAAABC6kAw4EMmAExxQAAAAEfpDCpNb2RlbF9TcGFjZcBVAFIICYKBghAIAhAIIYKAIWsPAEySAAAAAEgpAkAwISEhIoBiFwBM5AAAAABIaQVXQUxMU8PADQdAMFBQUNSqGQBM6AAAAABIqQdDT0xVTU5Tw8ANAUAwUFBQ7OoqAETIwEAAAIBAJTQh2AAAAAAAAAAGAAAAAADhboAAAAAAAAAAAGYIDAokIE08KABEyMBAAACAQGV0IdgAAAAAA4W6AAAAAAAAAAABgAAAAAAgV6BmCiQgsTooAETIwEAAAIBApXQh2AAAAAADhboGAAAAAACBHoAAAAAAAIFegGYKJCAqiCgARMjAQAAAgEDldCHYAAAAAAAAAAAAAAAAAIFegYAAAAAAAAAAZgokIFcPKgBEiYBAAACAQSU0IdAAAAAAAcKdAAAAAAAAQJ9AgAAAAAAMBiQMwgEBRIi70hPqABoByQMKERQOASoBEwEb3gEdAS4BLAEsASx2TQACAdAAAAAA/3cBFwAXAAAAAAD/////AAAAAAAAAAAXABcAFwAXAAQAZQUAAAAAAgABAAAAAAAAAAAAAAAAAAABAAACAAYAAAAAAAAAAAAAAAAAAAAAAAcBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA"


## Put into the names of the folders and files it works with, as somebody here
## might name theirs: "check", in Devanagari and in Kannada.
const LETTERS := "जाँच ಪರೀಕ್ಷೆ"


## Returns a row for each: {"name", "ok", "words", "seconds", "card": whether it
## needs a graphics card}. `said` gets each row as it is known, and before it
## {"name", "now": true}.
static func run(host: Node, said := Callable()) -> Array:
	var rows: Array = []
	var dir := GnPaths.cache_dir("check").path_join("%s %d" % [LETTERS, Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(dir)
	var begin := func(name: String): if said.is_valid(): said.call({"name": name, "now": true})
	var put := func(name: String, ok: bool, words: String, since: int, card := false):
		var row := {"name": name, "ok": ok, "words": words, "seconds": (Time.get_ticks_msec() - since) / 1000.0, "card": card}
		rows.append(row)
		if said.is_valid():
			said.call(row)
	# The 3D view.
	var t := Time.get_ticks_msec()
	var card := Graphics.card()
	put.call("Graphics card", card.kind in ["discrete", "integrated", "other"], "%s%s" % [card.name if card.name != "" else "no window, so not looked at",
		", %s" % card.way if card.way != "" else ""], t, true)
	# The render engines.
	begin.call("Cycles")
	t = Time.get_ticks_msec()
	var g: Dictionary = await Graphics.check(host, true, Callable(), true)
	if g.has("error"):
		put.call("Cycles", false, str(g.error), t)
		put.call("Eevee", false, str(g.error), t, true)
	else:
		var gpu := float(g.get("gpu_s", -1.0))
		var cpu := float(g.get("cpu_s", -1.0))
		put.call("Cycles", cpu > 0.0, ("the test picture takes %.1f s on %s, %.1f s on the processor" % [gpu, Graphics.cycles_device(), cpu]) if gpu > 0.0
			else ("the test picture takes %.1f s on the processor; no card it can use was found" % cpu if cpu > 0.0 else "nothing was rendered"), t)
		var ee := float(g.get("eevee_s", -1.0))
		put.call("Eevee", ee > 0.0, "its test picture takes %.1f s" % ee if ee > 0.0 else str(g.get("eevee_note", "nothing was rendered")), t, true)
	# A film of one second.
	begin.call("FFmpeg")
	t = Time.get_ticks_msec()
	var film := dir.path_join("film.mp4")
	var size := Vector2i(1280, 720)
	var how: Array = GnFfmpeg.encoder_for(size)
	var code: int = await GnFfmpeg.run(["-y", "-f", "lavfi", "-i", "testsrc2=s=%dx%d:r=30:d=1" % [size.x, size.y]] + how + [film], host)
	var made := FileAccess.file_exists(film) and FileAccess.get_size(film) > 1000
	put.call("FFmpeg", code == 0 and made, ("a film, encoded on %s" % ("the %s card" % GnFfmpeg.card_encoder().name if how != GnFfmpeg.PROCESSOR else "the processor")) if made
		else ("it was not found" if GnFfmpeg.find() == "" else "no film came of it (exit %d)" % code), t)
	# A picture made larger.
	begin.call("Real-ESRGAN")
	t = Time.get_ticks_msec()
	if GnUpscale.installed():
		var small := dir.path_join("small.png")
		var img := Image.create_empty(96, 64, false, Image.FORMAT_RGB8)
		for y in 64:
			for x in 96:
				img.set_pixel(x, y, Color(x / 96.0, y / 64.0, 0.5 if (x / 8 + y / 8) % 2 else 0.2))
		img.save_png(small)
		var up: Dictionary = await GnUpscale.upscale(small, 2, host)
		put.call("Real-ESRGAN", str(up.error) == "", "a picture made twice as large" if str(up.error) == "" else str(up.error), t, true)
	else:
		put.call("Real-ESRGAN", false, "it is not here; the first enlargement fetches it", t, true)
	# A page of a PDF, and a DWG.
	begin.call("PDF pages")
	t = Time.get_ticks_msec()
	var pdf := dir.path_join("plan.pdf")
	PdfFile.test_plan(pdf)
	var why := GnCadImport.pdf_page(pdf, dir.path_join("plan.png"), 1, 72)
	put.call("PDF pages", why == "", "a plan drawn" if why == "" else why, t)
	begin.call("DWG drawings")
	t = Time.get_ticks_msec()
	var dwg := dir.path_join("room.dwg")
	var f := FileAccess.open(dwg, FileAccess.WRITE)
	f.store_buffer(Marshalls.base64_to_raw(DWG))
	f.close()
	why = GnCadImport.dwg_to_dxf(dwg, dir.path_join("room.dxf"))
	if why == "" and not GnDxf.read(dir.path_join("room.dxf")).layers.has("WALLS"):
		why = "the drawing came out without its walls"
	put.call("DWG drawings", why == "", "a drawing read" if why == "" else why, t)
	GnPaths.remove_tree(dir)
	return rows


## The whole way from a new project to a picture: a room, rendered by Cycles as
## the Render button does it. For a terminal: it opens a project of its own, and
## closes it again. Returns a row, as above.
static func picture(main: Node) -> Dictionary:
	var row := {"name": "A new picture", "ok": false, "words": "", "seconds": 0.0, "card": false}
	var t := Time.get_ticks_msec()
	var parent := GnPaths.cache_dir("check").path_join("%s %d" % [LETTERS, Time.get_ticks_usec()])
	var why: String = main.make_project(parent, LETTERS, "Room")
	if why == "":
		var cams := GnCameras.cameras()
		var r: Dictionary = await GnPhotoreal.render_stills([cams[0]], Vector2i(320, 180), "cycles", "Draft", main) if not cams.is_empty() \
			else {"paths": [], "error": "the room has no view"}
		why = str(r.error)
		if why == "" and r.paths.is_empty():
			why = "no picture came of it"
		if why == "":
			var img := Image.load_from_file(str(r.paths[0]))
			img.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
			var middle := img.get_pixel(0, 0).get_luminance()
			row.ok = middle > 0.05 and middle < 0.95
			why = "a room rendered, from a new project to the finished picture" if row.ok else "the picture came out %s" % ("black" if middle < 0.5 else "white")
		App.projects.close()
	App.settings.remove_recent(parent.path_join(LETTERS))
	GnPaths.remove_tree(parent)
	row.words = why
	row.seconds = (Time.get_ticks_msec() - t) / 1000.0
	return row


## All of it as text, for a bug report: the computer, the parts, and what each did.
static func report(rows: Array) -> String:
	var lines := PackedStringArray([AboutDialog.diagnostics(), "", Dependencies.report(), ""])
	for r in rows:
		lines.append("%-14s %-13s %s (%.1f s)" % [r.name, "works" if r.ok else ("does not work" if not r.card else "not here"), r.words, r.seconds])
	return "\n".join(lines)


## How many of those that need no graphics card do not work.
static func failures(rows: Array) -> int:
	return rows.filter(func(r): return not r.ok and not r.card).size()
