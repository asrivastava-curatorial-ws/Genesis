extends AcceptDialog

# The graphics check: what the card is, what each part of the program uses it
# for, how much faster it is than the processor, and what to do when
# something is not as it could be.

const App := preload("res://app/core/app.gd")
const Graphics := preload("res://app/runtime/graphics.gd")
const GnIcons := preload("res://addons/genesis/ui/gn_icons.gd")
const P := preload("res://addons/genesis/ui/gn_palette.gd")

const ENCODERS := [["auto", "The graphics card, when it can"], ["processor", "The processor"]]
const DEVICES := [["auto", "Choose for me"], ["gpu", "Graphics card"], ["cpu", "Processor"]]
const QUALITIES := [["auto", "Choose for me"], ["fast", "Fast"], ["balanced", "Balanced"], ["best", "Best"]]

## What was found has changed (the status bar and the start page show it).
signal found

var _rows: VBoxContainer
var _advice: VBoxContainer
var _bars: VBoxContainer
var _time: Button
var _say: Label
var _name: Label
var _kind: Label
var _device: OptionButton
var _quality: OptionButton
var _films: OptionButton


func _init() -> void:
	title = "Graphics card"
	ok_button_text = "Close"
	min_size = Vector2i(620, 0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	col.add_child(head)
	var pic := TextureRect.new()
	pic.texture = GnIcons.tinted("cpu", 34, P.BRAND_TEXT)
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	head.add_child(pic)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	head.add_child(words)
	_name = Label.new()
	_name.theme_type_variation = &"HeadingLabel"
	words.add_child(_name)
	_kind = Label.new()
	_kind.theme_type_variation = &"SmallLabel"
	words.add_child(_kind)
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	col.add_child(card)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 9)
	card.add_child(_rows)
	_advice = VBoxContainer.new()
	_advice.add_theme_constant_override("separation", 8)
	col.add_child(_advice)
	var test := HBoxContainer.new()
	test.add_theme_constant_override("separation", 12)
	col.add_child(test)
	_time = Button.new()
	_time.text = "Time it"
	_time.icon = GnIcons.get_icon("gauge", 16)
	_time.tooltip_text = "Renders the same small picture on the graphics card and on the processor"
	_time.pressed.connect(_run.bind(true))
	test.add_child(_time)
	_say = Label.new()
	_say.theme_type_variation = &"SmallLabel"
	_say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_say.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_say.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_say.custom_minimum_size.x = 300
	test.add_child(_say)
	_bars = VBoxContainer.new()
	_bars.add_theme_constant_override("separation", 6)
	col.add_child(_bars)
	col.add_child(HSeparator.new())
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 8)
	col.add_child(grid)
	_device = _choice(grid, "Render pictures on", DEVICES, "render_device")
	_films = _choice(grid, "Encode films on", ENCODERS, "film_encoder")
	_films.tooltip_text = "NVIDIA's, AMD's and Intel's cards encode video themselves, several times as fast; the processor makes slightly smaller files."
	_quality = _choice(grid, "3D view quality", QUALITIES, "view_quality")
	_quality.tooltip_text = "Only the view while you work. Pictures and films always use their own quality."


func _choice(grid: Control, label: String, options: Array, key: String) -> OptionButton:
	var l := Label.new()
	l.text = label
	l.custom_minimum_size.x = 190
	grid.add_child(l)
	var o := OptionButton.new()
	for c in options:
		o.add_item(c[1])
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.item_selected.connect(func(i):
		App.settings.set_value(key, options[i][0])
		App.settings.save()
		_show()
		found.emit())
	grid.add_child(o)
	return o


func ask() -> void:
	for pair in [[_device, DEVICES, "render_device"], [_films, ENCODERS, "film_encoder"], [_quality, QUALITIES, "view_quality"]]:
		var now := str(App.settings.get_value(pair[2], "auto"))
		for i in (pair[1] as Array).size():
			if pair[1][i][0] == now:
				(pair[0] as OptionButton).select(i)
	_show()
	popup_centered()
	_ask_driver()
	if Graphics.known().is_empty():
		_run(false)


var _driver := {}

# The driver is asked on a thread: some are slow to answer.
func _ask_driver() -> void:
	if not _driver.is_empty():
		return
	var task := WorkerThreadPool.add_task(func(): _driver = Graphics.driver())
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	if is_inside_tree() and visible:
		_show()


func _run(timed: bool) -> void:
	_time.disabled = true
	_say.text = "Asking the render engine…"
	var r: Dictionary = await Graphics.check(self, timed, func(words): _say.text = words)
	if not is_inside_tree():
		return
	_time.disabled = false
	_say.text = str(r.get("error", ""))
	_show()
	found.emit()


func _show() -> void:
	var c := Graphics.card()
	var k := Graphics.known()
	_name.text = c.short
	_kind.text = {"discrete": "A graphics card of its own", "integrated": "Graphics built into the processor",
		"software": "The processor draws the picture"}.get(c.kind, "Graphics")
	if c.short != c.name and c.name != "":
		_kind.text += "  ·  %s" % c.name.get_slice("/", 0)
	for box in [_rows, _advice, _bars]:
		for n in box.get_children():
			box.remove_child(n)
			n.queue_free()
	_row("The 3D view", "%s, %s" % [c.way, "everything on" if c.full else "simple mode"] if c.way != "" else "Off", c.full and c.kind != "software")
	var on := Graphics.cycles_on_card()
	_row("Cycles renders on", Graphics.cycles_device() if on >= 0 else "looking…", on == 1)
	_row("Eevee renders on", "the graphics card (Vulkan)" if c.kind != "software" else "the processor", c.kind != "software")
	if str(_driver.get("driver", "")) != "":
		_row("Driver", str(_driver.driver) + ("   ·   %.0f GB of memory" % (_driver.memory_mb / 1024.0) if int(_driver.memory_mb) > 0 else ""), true)
	for a in Graphics.advice(c, k):
		_note(a[0], a[1])
	var g := float(k.get("gpu_s", -1.0))
	var p := float(k.get("cpu_s", -1.0))
	if p > 0.0:
		var most := maxf(g, p)
		if g > 0.0:
			_bar("Graphics card", g, most, P.BRAND)
		_bar("Processor", p, most, P.ACCENT)
		if g > 0.0 and g < p:
			_say.text = "The graphics card is %s times as fast as the processor." % ("%.0f" % (p / g) if p / g >= 10.0 else "%.1f" % (p / g))
	reset_size.call_deferred()


func _row(what: String, words: String, good: bool) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var mark := TextureRect.new()
	mark.texture = GnIcons.tinted("success" if good else "warning", 16, P.GOOD if good else P.WARN)
	mark.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(mark)
	var l := Label.new()
	l.text = what
	l.theme_type_variation = &"MutedLabel"
	l.custom_minimum_size.x = 170
	row.add_child(l)
	var v := Label.new()
	v.text = words
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(v)
	_rows.add_child(row)


func _note(level: String, words: String) -> void:
	if level == "good":
		return
	var card := PanelContainer.new()
	card.theme_type_variation = &"Notice"
	var l := Label.new()
	l.text = words
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 540
	card.add_child(l)
	_advice.add_child(card)


func _bar(what: String, seconds: float, most: float, colour: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var l := Label.new()
	l.text = what
	l.theme_type_variation = &"SmallLabel"
	l.custom_minimum_size.x = 110
	row.add_child(l)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = most
	bar.value = seconds
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill := StyleBoxFlat.new()
	fill.bg_color = colour
	fill.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("fill", fill)
	row.add_child(bar)
	var t := Label.new()
	t.text = "%.1f s" % seconds
	t.theme_type_variation = &"ValueLabel"
	t.custom_minimum_size.x = 64
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(t)
	_bars.add_child(row)
