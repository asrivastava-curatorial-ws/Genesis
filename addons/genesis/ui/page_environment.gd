@tool
extends VBoxContainer

# One slider, and the building immediately looks better. Everything here
# writes through GnEnvironment, which owns the mapping to Godot.

const GnUi := preload("res://addons/genesis/ui/gn_ui.gd")
const GnEnvironment := preload("res://addons/genesis/core/gn_environment.gd")
const GnSun := preload("res://addons/genesis/core/gn_sun.gd")
const GnWeather := preload("res://addons/genesis/core/gn_weather.gd")
const GnSky := preload("res://addons/genesis/core/gn_sky.gd")
const GnHost := preload("res://addons/genesis/core/gn_host.gd")
const GnMoods := preload("res://addons/genesis/core/gn_moods.gd")

var _controls := {}
var _moods: OptionButton
var _real: CheckBox
var _volumetric: CheckBox
var _bounce: CheckBox
var _soft: CheckBox
var _real_box: VBoxContainer
var _place: OptionButton
var _weather: OptionButton
var _weather_amount: HSlider
var _wet: HSlider
var _puddles: HSlider
var _snow: HSlider
var _wind: HSlider
var _wind_heading: HSlider
var _season: OptionButton
var _hint: Label
var _body: VBoxContainer


func _init() -> void:
	name = "Environment"
	_hint = GnUi.note(self, "This scene has no sun and sky yet: pick a mood of light, or add them on Import.")
	_body = VBoxContainer.new()
	add_child(_body)
	# The Godot editor's dock has no tray to show the moods in.
	if GnHost.supports("editor"):
		_moods = GnUi.option(_body, "Mood", ["Choose…"] + GnMoods.names(), func(t): GnMoods.apply(t); refresh())
	_controls.time_of_day = GnUi.slider(_body, "Time of day", 5.0, 21.0, 0.25,
		func(v): GnEnvironment.apply("time_of_day", v), _clock)
	_controls.heading = GnUi.slider(_body, "Sun direction", -180.0, 180.0, 1.0,
		func(v): GnEnvironment.apply("heading", v), func(v): return "%+d°" % int(v))
	_controls.exposure = GnUi.slider(_body, "Brightness of the picture", -2.0, 5.0, 0.05,
		func(v): GnEnvironment.apply("exposure", v), func(v): return "%+.1f EV" % v)
	_controls.exposure.tooltip_text = "Exposure. A room lit through its windows wants about +3 EV when light bounces (below)."
	_soft = CheckBox.new()
	_soft.text = "Soft highlights"
	_soft.tooltip_text = "Very bright things keep their colour and shape in place of turning plain white, as on film: the view through a window seen from inside, a lamp, sun on a pale wall. The picture is a little less contrasty."
	_soft.toggled.connect(func(on):
		if bool(GnEnvironment.value("soft_highlights")) != on:
			GnEnvironment.apply("soft_highlights", on))
	_body.add_child(_soft)
	_bounce = CheckBox.new()
	_bounce.text = "Light bounces (for rooms)"
	_bounce.tooltip_text = "The sun and the sky light a surface only where they can reach it, and light goes on from surface to surface: a room is lit by its windows, by its lamps and by whatever glows in it, as in Eevee, Cycles and a baked web walkthrough. A room lit by daylight alone is as dark as in life: raise the exposure. In a scene up to some 40 m across the light is worked out again a moment after the scene has changed (the program stands still for a second or a few); a wider scene is lit a simpler way, which glowing surfaces take no part in. Asks more of the graphics card."
	_bounce.toggled.connect(func(on):
		if bool(GnEnvironment.value("bounce")) != on:
			GnEnvironment.apply("bounce", on))
	_body.add_child(_bounce)

	var sky := GnUi.section(_body, "Sky and clouds", "Which sky, how cloudy, and a sky of your own", true)
	_controls.sky = GnUi.option(sky, "Sky", GnEnvironment.sky_choices(),
		func(t): GnEnvironment.apply("sky", t))
	_controls.cloudiness = GnUi.slider(sky, "Clouds", 0.0, 1.0, 0.01,
		func(v): GnEnvironment.apply("cloudiness", v), func(v): return "clear" if v < 0.05 else "%d%%" % int(v * 100))
	_volumetric = CheckBox.new()
	_volumetric.text = "Clouds with depth"
	_volumetric.tooltip_text = "Volumetric clouds, lit from where the sun is and carried by the wind, in place of clouds painted on the sky. Asks more of the graphics card. Eevee and Cycles show the same clouds."
	_volumetric.toggled.connect(func(on):
		if bool(GnEnvironment.value("volumetric_clouds")) != on:
			GnEnvironment.apply("volumetric_clouds", on))
	sky.add_child(_volumetric)
	if GnHost.user_library_dir() != "":
		GnUi.button(sky, "Add a sky image…", _add_sky, "image").tooltip_text = "Your own sky: a 360° panorama, twice as wide as high (HDR is best; JPG or PNG work too). The sun goes where the photo's sun is."
		_sky_note = GnUi.note(sky, "")

	var weather := GnUi.section(_body, "Weather and season", "Rain, snow, wet ground, puddles, wind, the season")
	_weather = GnUi.option(weather, "Weather", GnWeather.KINDS, func(t): GnWeather.set_value("kind", t))
	_weather_amount = GnUi.slider(weather, "Heaviness", 0.05, 1.0, 0.01,
		func(v): GnWeather.set_value("amount", v), func(v): return "%d%%" % int(v * 100))
	_wet = GnUi.slider(weather, "Wet surfaces", 0.0, 1.0, 0.01,
		func(v): GnWeather.set_value("wet", v), func(v): return "dry" if v <= 0.0 else "%d%%" % int(v * 100))
	_wet.tooltip_text = "Everything that faces the sky goes darker and glossy: paving, roofs, cars, a little of the walls"
	_puddles = GnUi.slider(weather, "Puddles", 0.0, 1.0, 0.01,
		func(v): GnWeather.set_value("puddles", v), func(v): return "none" if v <= 0.0 else "%d%%" % int(v * 100))
	_puddles.tooltip_text = "Standing water on whatever is flat, at any height"
	_snow = GnUi.slider(weather, "Snow lying", 0.0, 1.0, 0.01,
		func(v): GnWeather.set_value("snow", v), func(v): return "none" if v <= 0.0 else ("patches, %d%%" % int(v * 100) if v < 0.99 else "everywhere"))
	_snow.tooltip_text = "Snow on the ground, the roofs and the tops of things. Heavy snowfall lays it by itself."
	_wind = GnUi.slider(weather, "Wind", 0.0, 1.0, 0.01,
		func(v): GnWeather.set_value("wind", v), func(v): return "still" if v <= 0.0 else ("a breeze" if v < 0.35 else ("windy" if v < 0.7 else "a strong wind")))
	_wind.tooltip_text = "Trees, plants and grass sway in the view and in films"
	_wind_heading = GnUi.slider(weather, "Wind from", 0.0, 360.0, 5.0,
		func(v): GnWeather.set_value("wind_heading", v), func(v): return ["N", "NE", "E", "SE", "S", "SW", "W", "NW"][int(round(v / 45.0)) % 8])
	_season = GnUi.option(weather, "Season", GnWeather.SEASONS, func(t): GnWeather.set_value("season", t))

	var place := GnUi.section(_body, "The real sun of a place", "Where the sun really stands, by place, date and hour")
	_real = CheckBox.new()
	_real.text = "Real sun for a place and date"
	_real.toggled.connect(func(on): GnEnvironment.apply("real_sun", on); refresh())
	place.add_child(_real)
	_real_box = VBoxContainer.new()
	place.add_child(_real_box)
	_place = GnUi.option(_real_box, "Place", ["(custom)"] + GnSun.PLACES.keys(), func(t): _pick_place(t))
	_controls.latitude = GnUi.slider(_real_box, "Latitude", -66.0, 66.0, 0.001,
		func(v): GnEnvironment.apply("latitude", v), func(v): return "%.3f°" % v)
	_controls.longitude = GnUi.slider(_real_box, "Longitude", -180.0, 180.0, 0.001,
		func(v): GnEnvironment.apply("longitude", v), func(v): return "%.3f°" % v)
	_controls.utc_offset = GnUi.slider(_real_box, "Clock (UTC offset)", -12.0, 14.0, 0.5,
		func(v): GnEnvironment.apply("utc_offset", v), func(v): return "UTC%+.1f" % v)
	_controls.day_of_year = GnUi.slider(_real_box, "Date", 1.0, 365.0, 1.0,
		func(v): GnEnvironment.apply("day_of_year", int(v)), func(v): return GnSun.date_label(int(v)))

	var fine := GnUi.section(_body, "Strength and haze", "How strong the sun and the sky are, and how hazy the air is")
	_controls.sun_strength = GnUi.slider(fine, "Sun strength", 0.0, 3.0, 0.05,
		func(v): GnEnvironment.apply("sun_strength", v), func(v): return "%.2f" % v)
	_controls.ambient = GnUi.slider(fine, "Sky light", 0.0, 2.0, 0.05,
		func(v): GnEnvironment.apply("ambient", v), func(v): return "%.2f" % v)
	_controls.ambient.tooltip_text = "How much light the sky gives. In a closed room lit by lamps or by panes that glow, turn it down: with light that bounces, some of the sky comes through thin walls."
	_controls.fog = GnUi.slider(fine, "Distance haze", 0.0, 1.0, 0.01,
		func(v): GnEnvironment.apply("fog", v), func(v): return "%d%%" % int(v * 100))
	_controls.haze = GnUi.slider(fine, "Stage haze (shows beams)", 0.0, 2.0, 0.01,
		func(v): GnEnvironment.apply("haze", v), func(v): return "off" if v <= 0.0 else "%d%%" % int(v * 100))

## The library has new things in it: skies among them.
func library_changed() -> void:
	var o: OptionButton = _controls.sky
	var keep := o.get_item_text(o.selected) if o.selected >= 0 else ""
	o.clear()
	for c in GnEnvironment.sky_choices():
		o.add_item(c)
	GnUi.select_text(o, keep)


func refresh() -> void:
	var ready := GnEnvironment.is_set_up()
	_hint.visible = not ready
	_body.visible = ready
	if not ready:
		return
	for key in _controls:
		var c = _controls[key]
		if c is HSlider:
			GnUi.show_value(c, GnEnvironment.value(key))
		elif c is OptionButton:
			GnUi.select_text(c, GnEnvironment.value(key))
	var w := GnWeather.state()
	GnUi.select_text(_weather, w.kind)
	GnUi.show_value(_weather_amount, float(w.amount))
	GnUi.show_value(_wet, float(w.wet))
	GnUi.show_value(_puddles, float(w.get("puddles", 0.0)))
	GnUi.show_value(_snow, float(w.get("snow", 0.0)))
	GnUi.show_value(_wind, float(w.get("wind", 0.25)))
	GnUi.show_value(_wind_heading, float(w.get("wind_heading", 0.0)))
	GnUi.select_text(_season, w.season)
	_volumetric.set_pressed_no_signal(bool(GnEnvironment.value("volumetric_clouds")))
	_bounce.set_pressed_no_signal(bool(GnEnvironment.value("bounce")))
	_soft.set_pressed_no_signal(bool(GnEnvironment.value("soft_highlights")))
	var real := bool(GnEnvironment.value("real_sun"))
	_real.set_pressed_no_signal(real)
	_real_box.visible = real
	# A photo sky fixes the time of day: the sun is where the photo's sun is.
	var photo := GnEnvironment.is_photo_sky()
	_volumetric.disabled = photo
	_controls.time_of_day.get_parent().modulate.a = 0.4 if photo else 1.0
	_controls.time_of_day.editable = not photo


func _pick_place(place: String) -> void:
	if not GnSun.PLACES.has(place):
		return
	var p: Array = GnSun.PLACES[place]
	GnEnvironment.apply("latitude", p[0])
	GnEnvironment.apply("longitude", p[1])
	GnEnvironment.apply("utc_offset", p[2])
	refresh()


static func _clock(hours: float) -> String:
	return "%d:%02d" % [int(hours), int(round(fmod(hours, 1.0) * 60.0))]


# ------------------------------------------------------------ your own skies
var _sky_dialog: Node
var _sky_note: Label


func _add_sky() -> void:
	if _sky_dialog == null:
		_sky_dialog = GnHost.make_file_dialog("Add a sky image")
		for ext in GnSky.EXTENSIONS:
			_sky_dialog.add_filter("*.%s" % ext)
		_sky_dialog.file_selected.connect(use_sky_file)
		add_child(_sky_dialog)
	GnUi.pick(_sky_dialog)


## Adds a panorama to the user's skies and puts it in this scene's sky.
## Returns "" or what went wrong.
func use_sky_file(file: String) -> String:
	var r := GnSky.add_user_sky(file)
	if r.error != "":
		if _sky_note:
			_sky_note.text = r.error
		return r.error
	var label := GnSky.label(r.name)
	var sky: OptionButton = _controls.sky
	sky.clear()
	for c in GnEnvironment.sky_choices():
		sky.add_item(c)
	GnEnvironment.apply("sky", label)
	refresh()
	if _sky_note:
		_sky_note.text = "Added %s to your skies; it is this scene's sky now." % r.name
	return ""
