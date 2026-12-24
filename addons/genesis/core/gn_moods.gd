@tool
extends RefCounted

# Light, in one click: a time of day, a sky and a weather that go together,
# set as one undo step. Everything a mood sets is an ordinary setting on the
# Light page, to be changed afterwards.
#
# A room lit through its windows (Light bounces) wants the exposure a few
# stops higher than a street; a mood knows both.

const GnScene := preload("res://addons/genesis/core/gn_scene.gd")
const GnEnvironment := preload("res://addons/genesis/core/gn_environment.gd")
const GnWeather := preload("res://addons/genesis/core/gn_weather.gd")

## name: what it sets; "room" is the exposure where light bounces; "weather" what
## lies and falls; "art" how its picture is drawn (sky from top to bottom, ground, sun x y size colour).
const MOODS := {
	"Morning": {"time_of_day": 7.75, "sky": "Clear", "cloudiness": 0.25, "sun_strength": 1.3, "exposure": 0.0, "fog": 0.3, "ambient": 0.75, "room": 2.6,
		"art": ["#6fb4f2", "#fbe3bd", "#86a26b", [30, 50, 9, "#fff3c4"]]},
	"Midday": {"time_of_day": 12.0, "sky": "Clear", "cloudiness": 0.15, "sun_strength": 1.4, "exposure": -0.25, "fog": 0.1, "ambient": 0.7, "room": 2.2,
		"art": ["#2f86e8", "#bfe0fb", "#7fae5f", [74, 18, 10, "#fffbe6"]]},
	"Golden hour": {"time_of_day": 16.9, "sky": "Hazy", "cloudiness": 0.35, "sun_strength": 1.6, "exposure": 0.15, "fog": 0.35, "ambient": 0.6, "room": 2.8,
		"art": ["#6d7fc4", "#ffb35c", "#8a7a4b", [112, 48, 12, "#ffe08a"]]},
	"Soft light": {"time_of_day": 11.0, "sky": "Overcast", "cloudiness": 0.9, "sun_strength": 0.35, "exposure": 0.2, "fog": 0.25, "ambient": 1.1, "room": 3.0,
		"art": ["#aeb9c6", "#e3e8ee", "#8c9a86", [72, 26, 0, "#ffffff"]]},
	"After rain": {"time_of_day": 9.5, "sky": "Overcast", "cloudiness": 0.85, "sun_strength": 0.6, "exposure": 0.2, "fog": 0.35, "ambient": 1.0, "room": 3.0,
		"weather": {"wet": 0.9, "puddles": 0.5}, "art": ["#7d8ea3", "#cfd9e4", "#5d6f7d", [104, 22, 8, "#f5f7fa"]]},
	"Rain": {"time_of_day": 12.0, "sky": "Overcast", "cloudiness": 1.0, "sun_strength": 0.2, "exposure": 0.25, "fog": 0.5, "ambient": 1.0, "room": 3.2,
		"weather": {"kind": "Rain", "amount": 0.55, "wet": 1.0, "puddles": 0.7}, "art": ["#566579", "#9aa8b8", "#46545f", [0, 0, 0, "#ffffff"], "rain"]},
	"Snow": {"time_of_day": 10.5, "sky": "Overcast", "cloudiness": 0.7, "sun_strength": 0.7, "exposure": -0.1, "fog": 0.35, "ambient": 0.95, "room": 2.6,
		"weather": {"snow": 0.95, "season": "Winter"}, "art": ["#9db6d3", "#eef4fa", "#f4f8fc", [36, 26, 8, "#ffffff"], "snow"]},
	"Mist": {"time_of_day": 7.0, "sky": "Hazy", "cloudiness": 0.6, "sun_strength": 0.8, "exposure": 0.2, "fog": 1.0, "ambient": 1.0, "room": 3.0,
		"art": ["#b9c4cf", "#eae6df", "#c3cbc6", [48, 36, 11, "#fff6e0"], "mist"]},
	"Blue hour": {"time_of_day": 18.45, "sky": "Clear", "cloudiness": 0.35, "sun_strength": 1.0, "exposure": 1.7, "fog": 0.25, "ambient": 1.0, "room": 2.4,
		"art": ["#1d3270", "#7f8fd0", "#2b3550", [0, 0, 0, "#ffffff"], "lit"]},
	"Night": {"time_of_day": 21.0, "sky": "Clear", "cloudiness": 0.2, "sun_strength": 1.0, "exposure": 1.3, "fog": 0.15, "ambient": 0.8, "room": 1.2,
		"art": ["#070b1c", "#1b2750", "#121a2b", [116, 18, 7, "#e8eefc"], "lit"]},
}


static func names() -> Array:
	return MOODS.keys()


## Sets the mood called `mood` on the open scene (adding sun, sky and ground
## where there are none). Returns whether there was a scene to set it on.
static func apply(mood: String) -> bool:
	if not MOODS.has(mood) or GnScene.root() == null:
		return false
	if not GnEnvironment.is_set_up():
		GnEnvironment.set_up()
	var m: Dictionary = MOODS[mood]
	var values := {"real_sun": false, "volumetric_clouds": bool(GnEnvironment.value("volumetric_clouds"))}
	for k in ["time_of_day", "sky", "cloudiness", "sun_strength", "exposure", "fog", "ambient"]:
		values[k] = m[k]
	if bool(GnEnvironment.value("bounce")):
		# Indoors: the exposure a room wants, and the little the walls let through of the sky.
		values["exposure"] = m.room
		values.erase("ambient")
		values.erase("fog")
	# The weather is part of the same step. (Dry and clear, unless the mood says otherwise; the wind stays.)
	var also: Array = []
	var fresh: Array = []
	var node := GnWeather.node()
	var wanted: Dictionary = m.get("weather", {})
	if node or not wanted.is_empty():
		if node == null:
			node = Node3D.new()
			node.name = "Weather"
			node.set_meta(GnWeather.META, {})
			node.set_meta(GnScene.ROLE, "weather")
			fresh.append(node)
		var state: Dictionary = node.get_meta(GnWeather.META, {}).duplicate()
		state.merge({"kind": "Clear", "wet": 0.0, "puddles": 0.0, "snow": 0.0}, true)
		if str(state.get("season", "Summer")) == "Winter":
			state["season"] = "Summer"
		state.merge(wanted, true)
		also.append([node, "metadata/" + GnWeather.META, state])
	GnEnvironment.apply_many(values, "Genesis: %s" % (mood.to_lower() if mood.ends_with("light") else mood.to_lower() + " light"), also, fresh)
	GnWeather.apply()
	return true


## The mood the scene has now, or "" (its time, sky and exposure are the user's own).
static func current() -> String:
	if not GnEnvironment.is_set_up():
		return ""
	var room := bool(GnEnvironment.value("bounce"))
	var w := GnWeather.state()
	for mood in MOODS:
		var m: Dictionary = MOODS[mood]
		var weather: Dictionary = m.get("weather", {})
		if is_equal_approx(float(GnEnvironment.value("time_of_day")), m.time_of_day) and str(GnEnvironment.value("sky")) == m.sky \
				and is_equal_approx(float(GnEnvironment.value("exposure")), m.room if room else m.exposure) \
				and is_equal_approx(float(GnEnvironment.value("cloudiness")), m.cloudiness) \
				and str(w.kind) == str(weather.get("kind", "Clear")) and is_equal_approx(float(w.get("wet", 0.0)), float(weather.get("wet", 0.0))) \
				and is_equal_approx(float(w.get("snow", 0.0)), float(weather.get("snow", 0.0))):
			return mood
	return ""


## A small picture of the mood: its sky, its sun, a house in it. `size` is the width in pixels.
static func picture(mood: String, size := 144) -> Texture2D:
	var art: Array = MOODS[mood].art
	var kind := str(art[4]) if art.size() > 4 else ""
	var sun: Array = art[3]
	var s := '<svg xmlns="http://www.w3.org/2000/svg" width="144" height="88" viewBox="0 0 144 88">'
	s += '<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient></defs>' % [art[0], art[1]]
	s += '<rect width="144" height="88" fill="url(#g)"/>'
	if float(sun[2]) > 0.0:
		s += '<circle cx="%d" cy="%d" r="%f" fill="%s" fill-opacity="0.28"/>' % [sun[0], sun[1], float(sun[2]) * 2.1, sun[3]]
		s += '<circle cx="%d" cy="%d" r="%d" fill="%s"/>' % [sun[0], sun[1], sun[2], sun[3]]
	s += '<path d="M0 66 Q36 58 72 63 T144 60 V88 H0 Z" fill="%s"/>' % art[2]
	# A low house with a wide roof and a bay window: lit after dark.
	var night := kind == "lit"
	var wall := "#2b3446" if night else ("#5a6572" if kind == "rain" else "#f3efe7")
	var roof := "#161c28" if night else ("#ffffff" if kind == "snow" else "#4a5563")
	var pane := "#ffc861" if night else "#7fa3c4"
	s += '<rect x="48" y="46" width="52" height="24" fill="%s"/><path d="M42 46 L52 38 H98 L106 46 Z" fill="%s"/>' % [wall, roof]
	for x in [54, 66, 78]:
		s += '<rect x="%d" y="51" width="9" height="13" fill="%s"/>' % [x, pane]
	s += '<rect x="91" y="54" width="6" height="16" fill="%s"/>' % ("#1a2130" if night else "#8d6e52")
	match kind:
		"rain":
			for i in 16:
				var x := (i * 37) % 144
				var y := (i * 23) % 70
				s += '<path d="M%d %d l-3 11" stroke="#dfe8f2" stroke-opacity="0.75" stroke-width="1.4" stroke-linecap="round"/>' % [x, y]
		"snow":
			for i in 22:
				s += '<circle cx="%d" cy="%d" r="1.7" fill="#ffffff"/>' % [(i * 41) % 144, (i * 19) % 80]
		"mist":
			s += '<rect y="42" width="144" height="12" fill="#f3f1ec" fill-opacity="0.55"/><rect y="58" width="144" height="16" fill="#f3f1ec" fill-opacity="0.6"/>'
		"lit":
			for i in 9:
				s += '<circle cx="%d" cy="%d" r="0.9" fill="#ffffff" fill-opacity="0.9"/>' % [(i * 53 + 11) % 144, (i * 17 + 5) % 34]
	s += '</svg>'
	return DPITexture.create_from_string(s, size / 144.0)
