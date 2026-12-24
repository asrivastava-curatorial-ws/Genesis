@tool
extends RefCounted

# FFmpeg, which encodes films and takes live video into screens. One comes
# with Oriel (gn_tools.gd); in the Godot editor, or where that one is missing,
# it is looked for on the PATH and where the usual installers put it.

const URL := "https://ffmpeg.org/download.html"
const GnTools := preload("res://addons/genesis/core/gn_tools.gd")
const GnPaths := preload("res://addons/genesis/core/gn_paths.gd")
const GnHost := preload("res://addons/genesis/core/gn_host.gd")


## The ffmpeg program, or "" if there is none.
static func find(program := "ffmpeg") -> String:
	var own := GnTools.program("ffmpeg/" + program)
	if own != "":
		return own
	var sep := ";" if OS.get_name() == "Windows" else ":"
	var exe := ".exe" if OS.get_name() == "Windows" else ""
	var dirs: Array = Array(OS.get_environment("PATH").split(sep, false))
	match OS.get_name():
		"Windows":
			dirs.append_array(["C:/ffmpeg/bin", OS.get_environment("ProgramFiles").path_join("ffmpeg/bin"),
				OS.get_environment("LOCALAPPDATA").path_join("Microsoft/WinGet/Links"),
				OS.get_environment("USERPROFILE").path_join("scoop/shims")])
		"macOS":
			dirs.append_array(["/opt/homebrew/bin", "/usr/local/bin", "/opt/local/bin"])
		_:
			dirs.append_array(["/usr/bin", "/usr/local/bin", "/snap/bin"])
	for d in dirs:
		var p: String = str(d).path_join(program + exe)
		if FileAccess.file_exists(p):
			return p
	return ""


## Whether the FFmpeg found here has a filter (asked once per name).
static func has_filter(name: String) -> bool:
	if not _filters.has(name):
		var out: Array = []
		var ffmpeg := find()
		if ffmpeg != "":
			GnPaths.run(ffmpeg, ["-hide_banner", "-filters"], out, true)
		_filters[name] = " %s " % name in "\n".join(out).replace("\t", " ")
	return _filters[name]


static var _filters := {}


static func missing_text() -> String:
	return "This needs FFmpeg, which is free: %s. Install it and start again." % URL


# ---------------------------------------------------------------- encoding

## The processor's encoder: the best picture for its size, and it works everywhere.
const PROCESSOR := ["-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "17", "-preset", "slow"]
## Graphics cards' own encoders, at about the same quality: several times as
## fast in 4K. The first that really works on this computer is used.
const CARDS := {
	"NVIDIA": ["-c:v", "h264_nvenc", "-pix_fmt", "yuv420p", "-preset", "p7", "-tune", "hq", "-rc", "vbr", "-cq", "17", "-b:v", "0", "-spatial-aq", "1", "-profile:v", "high"],
	"AMD": ["-c:v", "h264_amf", "-pix_fmt", "yuv420p", "-quality", "quality", "-rc", "cqp", "-qp_i", "16", "-qp_p", "18", "-profile:v", "high"],
	"Intel": ["-c:v", "h264_qsv", "-pix_fmt", "nv12", "-preset", "veryslow", "-global_quality", "17"],
}
## The largest picture their H.264 can hold.
const CARD_MAX := 4096

static var _card := {}               # {"name", "args"} once it has been tried; name "" when none works


## The card whose encoder works here, tried once with a few small frames: {"name", "args"}.
static func card_encoder() -> Dictionary:
	if not _card.is_empty():
		return _card
	_card = {"name": "", "args": []}
	var ffmpeg := find()
	if ffmpeg == "" or OS.get_name() == "macOS":
		return _card
	for name in CARDS:
		var args: Array = ["-hide_banner", "-loglevel", "error", "-f", "lavfi", "-i", "color=c=gray:s=640x360:r=30:d=0.2"] + CARDS[name] + ["-f", "null", "-"]
		if GnPaths.run(ffmpeg, args, [], true) == 0:
			_card = {"name": name, "args": CARDS[name]}
			break
	return _card


## How to encode a film of this size: on the graphics card when it has an
## encoder that works, unless the settings say otherwise.
static func encoder_for(size: Vector2i) -> Array:
	if str(GnHost.get_setting("film_encoder", "auto")) == "processor" or maxi(size.x, size.y) > CARD_MAX:
		return PROCESSOR
	var card := card_encoder()
	return card.args if card.name != "" else PROCESSOR


## Runs FFmpeg beside the program, which goes on drawing meanwhile. `progress`
## gets how many frames are done. Returns its exit code (-1: it did not start).
static func run(args: Array, host: Node, progress := Callable()) -> int:
	var ffmpeg := find()
	if ffmpeg == "":
		return -1
	var note := GnPaths.cache_dir("films").path_join("progress_%d.txt" % Time.get_ticks_usec())
	var all: Array = ["-hide_banner", "-loglevel", "error", "-nostdin", "-progress", note] + args
	var strings := PackedStringArray()
	for a in all:
		strings.append(str(a))
	var pid := OS.create_process(ffmpeg, strings)
	if pid <= 0:
		return -1
	while OS.is_process_running(pid):
		await host.get_tree().create_timer(0.2).timeout
		if progress.is_valid():
			progress.call(_frames_done(note))
	var code := OS.get_process_exit_code(pid)
	if FileAccess.file_exists(note):
		DirAccess.remove_absolute(note)
	return code


static func _frames_done(note: String) -> int:
	if not FileAccess.file_exists(note):
		return 0
	var text := FileAccess.get_file_as_string(note)
	var at := text.rfind("frame=")
	return text.substr(at + 6, 12).get_slice("\n", 0).to_int() if at >= 0 else 0
