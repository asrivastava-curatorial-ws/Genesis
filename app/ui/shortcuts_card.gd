extends AcceptDialog

# What the mouse and keys do, as a reference card: one row per action, the
# keys drawn as keys. "a | b" is two ways of doing the same thing. The
# commands are read from the commands themselves, so this card can never
# disagree with the menus.

const App := preload("res://app/core/app.gd")

const MOUSE_HELP := [
	["Moving around the 3D view", [
		["Look around", "Right drag"],
		["Walk or fly while looking around", "W A S D"],
		["Go down or up while looking around", "Q E"],
		["Faster while flying", "Shift"],
		["Circle round", "Middle drag | Alt + Left drag"],
		["Slide sideways", "Shift + Middle drag | Alt + Shift + Left drag"],
		["Nearer or further", "Wheel"],
	]],
	["Selecting and changing", [
		["Select", "Click"],
		["Add to or take from the selection", "Ctrl + Click"],
		["Select in a box", "Drag on empty space"],
		["Move, turn or resize", "Drag a handle"],
		["Snap while dragging a handle", "Ctrl"],
		["Cancel while dragging", "Esc | Right click"],
	]],
	["Placing from the library", [
		["Place", "Click"],
		["Place another after this one", "Shift + Click"],
		["Turn it before placing", "R"],
		["Stop placing", "Esc"],
	]],
]


## `menus` as the top bar has them: the commands are listed in that order.
func _init(menus: Array) -> void:
	title = "Keyboard and mouse"
	ok_button_text = "Close"
	min_size = Vector2i(720, 600)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(680, 520)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	scroll.add_child(col)
	add_child(scroll)
	var sections: Array = MOUSE_HELP.duplicate(true)
	var commands: Array = []
	for entry in menus:
		for id in entry[1]:
			var a: Variant = App.actions.get_action(id) if id != "-" else null
			if a and a.shortcut:
				commands.append([App.actions.label_of(id).trim_suffix("…"), a.shortcut.get_as_text()])
	sections.append(["Commands", commands])
	for section in sections:
		var heading := Label.new()
		heading.text = str(section[0])
		heading.theme_type_variation = &"SectionLabel"
		if col.get_child_count() > 0:
			var gap := Control.new()
			gap.custom_minimum_size.y = 10
			col.add_child(gap)
		col.add_child(heading)
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 16)
		grid.add_theme_constant_override("v_separation", 7)
		col.add_child(grid)
		for row in section[1]:
			var what := Label.new()
			what.text = row[0]
			# One width for every section, so the keys line up down the card.
			what.custom_minimum_size.x = 320
			grid.add_child(what)
			grid.add_child(keys(str(row[1])))
	visibility_changed.connect(func(): if not visible: queue_free())


## "Ctrl + Click | Esc" drawn as keys: each key a cap, "+" between keys
## pressed together, "or" between alternatives.
static func keys(spec: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var ways := spec.split(" | ")
	for w in ways.size():
		if w > 0:
			row.add_child(_word("or"))
		# Godot writes shortcuts as "Ctrl+Shift+S"; the card writes "Ctrl + S".
		var parts: Array = []
		for p in ways[w].replace(" + ", "+").split("+"):
			parts.append(p.strip_edges())
		# Keys pressed one after another ("W A S D") are separate caps too.
		if parts.size() == 1 and ways[w].length() <= 7 and ways[w].contains(" "):
			parts = Array(ways[w].split(" "))
		for i in parts.size():
			if i > 0 and not (parts.size() > 1 and ways[w].contains(" ") and not ways[w].contains("+")):
				row.add_child(_word("+"))
			var cap := PanelContainer.new()
			cap.theme_type_variation = &"Kbd"
			var l := Label.new()
			l.text = str(parts[i])
			l.theme_type_variation = &"KbdLabel"
			cap.add_child(l)
			row.add_child(cap)
	return row


static func _word(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = &"MutedLabel"
	return l
