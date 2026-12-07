class_name WarSetup
extends RefCounted
## What New War's steps share: the steps' bar, the choices as picture tiles in headed groups, the row of
## Back / Next buttons, and fitting a step to the screen without scrolling.
##
## The steps: 1 Battlefield (new_war), 2 Rules (new_war_rules), and in a Mythic war 3 Pantheon
## (new_war_pantheon) and 4 Gods (god_select). Every choice is kept in GameSettings as it is made; Quick War
## plays the last ones.

const STEPS := ["Battlefield", "Rules", "Pantheon", "Gods"]
const SCENES := ["res://presentation/new_war.tscn", "res://presentation/new_war_rules.tscn",
	"res://presentation/new_war_pantheon.tscn", "res://presentation/god_select.tscn"]
const TILE_GAP := 8.0
const CAPTION := 16.0  ## a tile's caption at scale 1


## Moves to step `i` (0-based), keeping the choices.
static func go(tree: SceneTree, i: int) -> void:
	GameSettings.save()
	tree.change_scene_to_file(SCENES[i] if i >= 0 else "res://presentation/main_menu.tscn")


static func start_war(tree: SceneTree) -> void:
	GameSettings.online_match_id = ""
	GameSettings.save()
	tree.change_scene_to_file("res://presentation/game_screen.tscn")


## The step's title; hidden on a short screen (a phone held sideways), where the steps' bar names it.
static func title(col: Control, text: String) -> void:
	Ui.title(col, text)
	var l := col.get_child(-1) as Control
	Ui.on_resize(l, func() -> void: l.visible = not Ui.is_short())


## The steps in a row, the current one (0-based) in the accent colour: two of them in a Classic war.
static func step_bar(col: Control, current: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	col.add_child(row)
	var accent: Color = UiTheme.current_palette()["accent"]
	var count := STEPS.size() if GameSettings.gods_on() else 2
	for i in count:
		if i > 0:
			var line := ColorRect.new()
			line.custom_minimum_size = Vector2(18, 2)
			line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.color = Color(accent, 0.8) if i <= current else Color(1, 1, 1, 0.25)
			row.add_child(line)
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(22, 22)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(11)
		box.bg_color = accent if i == current else (Color(accent, 0.25) if i < current else Color(0, 0, 0, 0.3))
		box.border_color = accent if i <= current else Color(1, 1, 1, 0.35)
		box.set_border_width_all(2)
		dot.add_theme_stylebox_override("panel", box)
		row.add_child(dot)
		var number := Label.new()
		number.text = str(i + 1)
		number.set_anchors_preset(Control.PRESET_FULL_RECT)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		number.add_theme_font_size_override("font_size", 13)
		number.add_theme_color_override("font_color", Color("1d1712") if i == current else Color.WHITE)
		dot.add_child(number)
		var name_label := Label.new()
		name_label.text = TranslationServer.translate(STEPS[i])
		name_label.add_theme_font_size_override("font_size", 14)
		name_label.modulate = Color.WHITE if i == current else Color(1, 1, 1, 0.55)
		if i == current:
			name_label.add_theme_color_override("font_color", accent)
		row.add_child(name_label)
		name_label.set_meta("current", i == current)
	# On a narrow screen only the current step keeps its name.
	Ui.on_resize(row, func() -> void:
		for c in row.get_children():
			if c is Label and not c.get_meta("current", false):
				c.visible = not Ui.is_narrow())
	return row


## Back, the Book of the Gods (with `book_return`: the scene it returns to) and Next, or Start when `start`.
static func nav_row(col: Control, on_back: Callable, on_next: Callable, start: bool, book_return: String = "") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 28)
	col.add_child(row)
	var back := IconButton.new(IconButton.Icon.BACK, false, "Back")
	back.pressed.connect(on_back)
	row.add_child(back)
	if book_return != "":
		var book := IconButton.new(IconButton.Icon.BOOK, false, "Book of the Gods: every pantheon's gods, their powers and stories")
		book.pressed.connect(func() -> void:
			GameSettings.save()
			GodBook.open(col.get_tree(), book_return))
		row.add_child(book)
	var next := IconButton.new(IconButton.Icon.PLAY if start else IconButton.Icon.NEXT, true, "Start the war" if start else "Next")
	next.pressed.connect(on_next)
	row.add_child(next)
	return row


## A group of choices: its heading over rows of tiles. The tiles go in with add_tile.
static func group(heading_text: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var heading := Label.new()
	heading.text = TranslationServer.translate(heading_text)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_color_override("font_color", UiTheme.current_palette()["accent"])
	heading.set_meta("accent", true)  # recoloured by Ui.retheme
	box.add_child(heading)
	box.set_meta("heading", heading)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", int(TILE_GAP))
	box.add_child(rows)
	box.set_meta("rows", rows)
	box.set_meta("tiles", [])
	return box


## A choice: `picture` over `caption`, `base` its size at scale 1. In a ButtonGroup `group` (one of them chosen),
## `on_pick` is called with no argument when it is chosen; without one it is a switch, called with on/off.
static func add_tile(box: VBoxContainer, picture: Control, caption: String, tip: String, base: Vector2,
		group: ButtonGroup, pressed: bool, on_pick: Callable) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_group = group
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = TranslationServer.translate(tip)
	b.button_pressed = pressed
	b.set_meta("base", base)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(margin)
	b.set_meta("margin", margin)
	var inner := VBoxContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_constant_override("separation", 2)
	margin.add_child(inner)
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	picture.size_flags_horizontal = Control.SIZE_FILL
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(picture)
	if caption != "":
		var label := Label.new()
		label.text = TranslationServer.translate(caption)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(label)
		b.set_meta("caption", label)
	Ui.hover_effect(b, "toggle")
	Ui.mark_choice(b)
	b.toggled.connect(func(on: bool) -> void:
		if group == null:
			on_pick.call(on)
		elif on:
			on_pick.call())
	(box.get_meta("tiles") as Array).append(b)
	return b


## Lays a group's tiles out `per_row` to a row (0: all in one), each at its base size times `s`, and
## `tall` times as high (taller on a phone held upright, where height is to spare).
static func arrange_group(box: VBoxContainer, s: float, per_row: int = 0, tall: float = 1.0) -> void:
	var rows: VBoxContainer = box.get_meta("rows")
	var tiles: Array = box.get_meta("tiles")
	per_row = tiles.size() if per_row <= 0 else per_row
	var needed := ceili(tiles.size() / float(per_row))
	while rows.get_child_count() < needed:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", int(TILE_GAP))
		rows.add_child(row)
	for i in tiles.size():
		var b: Button = tiles[i]
		var row: Control = rows.get_child(i / per_row)
		if b.get_parent() != row:
			if b.get_parent() != null:
				b.get_parent().remove_child(b)
			row.add_child(b)
		size_tile(b, s, tall)
	for i in rows.get_child_count():
		rows.get_child(i).visible = i < needed
	var heading: Label = box.get_meta("heading")
	heading.add_theme_font_size_override("font_size", clampi(roundi(17.0 * s), 12, 22))


## A tile at its base size times `s`, its caption as large as fits.
static func size_tile(b: Button, s: float, tall: float = 1.0) -> void:
	var base: Vector2 = b.get_meta("base")
	b.custom_minimum_size = (base * s * Vector2(1.0, tall)).round()
	var m := clampf(10.0 * s, 6.0, 13.0)  # clear of the realms' button frames
	var margin: MarginContainer = b.get_meta("margin")
	for side in ["left", "right", "top"]:
		margin.add_theme_constant_override("margin_" + side, int(m))
	margin.add_theme_constant_override("margin_bottom", int(m * 0.7))
	if b.has_meta("caption"):
		var label: Label = b.get_meta("caption")
		var font := label.get_theme_font("font")
		var fs := clampi(roundi(CAPTION * s), 10, 21)
		var room := base.x * s - 2.0 * m
		var full := fs
		while fs > 9 and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
			fs -= 1
		# Too long even so (a long name in another language): on two lines, as large as its longest word fits.
		var wrap := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room and label.text.contains(" ")
		if wrap:
			fs = roundi(full * 0.85)
			var longest := ""
			for word in label.text.split(" "):
				longest = word if word.length() > longest.length() else longest
			while fs > 9 and font.get_string_size(longest, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
				fs -= 1
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
		label.max_lines_visible = 2 if wrap else -1
		label.clip_text = not wrap  # (clipped, a wrapping label asks for no height and the picture takes it all)
		label.add_theme_font_size_override("font_size", fs)


## A line of text under the tiles (what the chosen or pointed-at choice does): at most `lines` lines.
static func note(col: Control, lines: int = 2) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.max_lines_visible = lines
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.modulate = Color(1, 1, 1, 0.8)
	col.add_child(l)
	return l


## Sizes a note for scale `s` and `width`, keeping room for its lines so the step does not jump.
static func size_note(l: Label, s: float, width: float, lines: int = 2) -> void:
	var fs := clampi(roundi(15.0 * s), 12, 18)
	l.add_theme_font_size_override("font_size", fs)
	var gap := l.get_theme_constant("line_spacing") * (lines - 1)  # a wrapped note is as tall as one that fits on a line
	l.custom_minimum_size = Vector2(width, ceilf(l.get_theme_font("font").get_height(fs) * lines + gap + 2.0))


## Fits a step to the screen: for each layout in `layouts`, the largest scale (up to `most`) at which
## `arrange(layout, scale)` leaves the panel around `col` inside the screen; then lays it out the way that
## gives the largest scale (the earlier one when they are about the same).
static func fit(col: Control, layouts: Array, arrange: Callable, most: float = 1.3) -> void:
	var panel := col.get_parent() as Control
	var room := Ui.usable_size() - Vector2(10, 10)
	most *= maxf(1.0, UiTheme.ui_scale())
	var best := -1.0
	var best_layout: Variant = layouts[0]
	for layout: Variant in layouts:
		var s := most
		while s > 0.32:
			arrange.call(layout, s)
			var need := panel.get_combined_minimum_size()
			if need.x <= room.x and need.y <= room.y:
				break
			s *= 0.94
		if s > best * 1.04:
			best = s
			best_layout = layout
	arrange.call(best_layout, maxf(best, 0.32))
