extends Control
## How to play: short pages, each a looping animation (HelpStage) and a line or two, in three chapters
## (the war, the mythic rules, online wars). Arrows, the dots, a swipe or the arrow keys turn the pages;
## nothing scrolls. The gods' own powers are in the Book of the Gods, not here.

const CHAPTERS := ["The war", "Mythic", "Online"]
const MENU := "res://presentation/main_menu.tscn"

var _pages: Array[Dictionary] = []  ## {chapter, title, text, kind, slides}
var _page := 0
var _col: VBoxContainer
var _tabs: Array[Button] = []
var _stage: HelpStage
var _heading: Label
var _text: Label
var _dots: HBoxContainer
var _nav: HBoxContainer
var _body: BoxContainer
var _words: VBoxContainer
var _prev: IconButton
var _next: IconButton
var _book: IconButton
var _dot_size := Vector2(14, 14)
var _press := Vector2.ZERO
var _pressing := false


func _ready() -> void:
	Ui.setup_screen(self)
	_pages = _build_pages()
	_col = Ui.centered_column(self, 8)
	WarSetup.title(_col, "How to play")

	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 8)
	_col.add_child(tabs)
	var group := ButtonGroup.new()
	for c in CHAPTERS.size():
		var b := Button.new()
		b.text = tr(CHAPTERS[c])
		b.custom_minimum_size.x = 96
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func() -> void: _show(_first_of(c)))
		Ui.hover_effect(b)
		tabs.add_child(b)
		_tabs.append(b)

	# The picture, and its words under it (or beside it, on a short screen).
	_body = BoxContainer.new()
	_body.alignment = BoxContainer.ALIGNMENT_CENTER
	_body.add_theme_constant_override("separation", 10)
	_col.add_child(_body)
	_stage = HelpStage.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_STOP
	_stage.gui_input.connect(_on_stage_input)
	_body.add_child(_stage)
	_words = VBoxContainer.new()
	_words.alignment = BoxContainer.ALIGNMENT_CENTER
	_words.add_theme_constant_override("separation", 6)
	_body.add_child(_words)
	_heading = Label.new()
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_heading.add_theme_color_override("font_color", UiTheme.current_palette()["accent"])
	_words.add_child(_heading)
	_text = Label.new()
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.add_child(_text)

	_dots = HBoxContainer.new()
	_dots.alignment = BoxContainer.ALIGNMENT_CENTER
	_dots.add_theme_constant_override("separation", 8)
	_col.add_child(_dots)
	# Leave, the pages, and on the gods' page the Book of the Gods.
	_nav = HBoxContainer.new()
	_nav.alignment = BoxContainer.ALIGNMENT_CENTER
	_nav.add_theme_constant_override("separation", 14)
	_col.add_child(_nav)
	var close := IconButton.new(IconButton.Icon.CLOSE, false, "Back to the menu")
	close.pressed.connect(_leave)
	_nav.add_child(close)
	_prev = IconButton.new(IconButton.Icon.BACK, false, "Previous")
	_prev.pressed.connect(func() -> void: _turn(-1))
	_nav.add_child(_prev)
	_next = IconButton.new(IconButton.Icon.NEXT, false, "Next")
	_next.pressed.connect(func() -> void: _turn(1))
	_nav.add_child(_next)
	_book = IconButton.new(IconButton.Icon.BOOK, false, "The Book of the Gods: every god's powers")
	_book.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://presentation/god_book.tscn"))
	_nav.add_child(_book)

	_show(0)
	Ui.on_resize(_col, func() -> void: _fit.call_deferred())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_right"):
		_turn(1)
	elif event.is_action_pressed("ui_left"):
		_turn(-1)
	elif event.is_action_pressed("ui_cancel"):
		_leave()
	else:
		return
	get_viewport().set_input_as_handled()


## A swipe across the picture turns the page.
func _on_stage_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press = event.position
			_pressing = true
		elif _pressing:
			_pressing = false
			var d: Vector2 = event.position - _press
			if absf(d.x) > 50.0 and absf(d.x) > absf(d.y):
				_turn(-1 if d.x > 0.0 else 1)


func _leave() -> void:
	get_tree().change_scene_to_file(MENU)


func _turn(step: int) -> void:
	var to := clampi(_page + step, 0, _pages.size() - 1)
	if to != _page:
		Sound.play("click")
		_show(to)


func _first_of(chapter: int) -> int:
	for i in _pages.size():
		if _pages[i]["chapter"] == chapter:
			return i
	return 0


func _show(i: int) -> void:
	_page = i
	var p := _pages[i]
	var chapter: int = p["chapter"]
	_stage.show_kind(p["kind"], p.get("slides", []))
	_heading.text = p["title"]
	_text.text = p["text"]
	for c in _tabs.size():
		_tabs[c].set_pressed_no_signal(c == chapter)
	_prev.disabled = i == 0
	_next.disabled = i == _pages.size() - 1
	var book: bool = p.get("book", false)
	_book.visible = book
	for d in _dots.get_children():
		_dots.remove_child(d)
		d.queue_free()
	var accent: Color = UiTheme.current_palette()["accent"]
	for k in _pages.size():
		if _pages[k]["chapter"] != chapter:
			continue
		var dot := Panel.new()
		dot.custom_minimum_size = _dot_size
		dot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(int(_dot_size.x / 2.0))
		box.bg_color = accent if k == i else Color(1, 1, 1, 0.22)
		dot.add_theme_stylebox_override("panel", box)
		dot.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				Sound.play("click")
				_show(k))
		_dots.add_child(dot)


## A short screen may put the words beside the picture; whichever lets the picture be larger.
func _fit() -> void:
	WarSetup.fit(_col, ["side", "column"] if Ui.is_short() else ["column"], _arrange, 1.45)


## The picture at `s` of its 640 × 360; the words keep room for the longest page, so nothing moves.
func _arrange(layout: Variant, s: float) -> void:
	var side: bool = layout == "side"
	_body.vertical = not side
	var w := 640.0 * s
	_stage.custom_minimum_size = Vector2(w, 360.0 * s)
	var words_w := clampf(320.0 * s, 230.0, 420.0) if side else w
	var heading_size := clampi(roundi(28.0 * s), 18, 36)
	var text_size := clampi(roundi(19.0 * s), 14, 24)
	_heading.add_theme_font_size_override("font_size", heading_size)
	_text.add_theme_font_size_override("font_size", text_size)
	var font := _text.get_theme_font("font")
	var tallest := 0.0
	for p in _pages:
		tallest = maxf(tallest, font.get_multiline_string_size(str(p["text"]), HORIZONTAL_ALIGNMENT_CENTER, words_w, text_size).y)
	_text.custom_minimum_size = Vector2(words_w, tallest + 4.0)
	_heading.custom_minimum_size.x = words_w
	# The buttons shrink with the picture, down to what a finger can still press.
	var button := clampf(60.0 * s, 44.0, 60.0)
	for b in _nav.get_children():
		(b as Control).custom_minimum_size = Vector2(button, button)
	_nav.add_theme_constant_override("separation", roundi(clampf(14.0 * s, 8.0, 14.0)))
	for b in _tabs:
		b.add_theme_font_size_override("font_size", clampi(roundi(19.0 * s), 15, 20))
		b.custom_minimum_size.x = clampf(96.0 * s, 72.0, 110.0)
	_dot_size = Vector2.ONE * roundf(clampf(14.0 * s, 10.0, 14.0))
	for d in _dots.get_children():
		(d as Control).custom_minimum_size = _dot_size


func _build_pages() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var page := func(chapter: int, kind: HelpStage.Kind, title: String, text: String, extra: Dictionary = {}) -> void:
		var p := {"chapter": chapter, "kind": kind, "title": tr(title), "text": tr(text)}
		p.merge(extra)
		out.append(p)
	page.call(0, HelpStage.Kind.GOAL, "Conquer the realm", "Take every land to win the war.")
	page.call(0, HelpStage.Kind.ATTACK, "Attack", "Pick your land with 2 or more dice, then an enemy land next to it.\nAttack as often as you like, then end your turn.")
	page.call(0, HelpStage.Kind.ROLL, "Roll", "Both sides roll all their dice. The higher total wins;\na tie goes to the defender.")
	page.call(0, HelpStage.Kind.CONQUER, "Win or lose", "Win: all your dice but one move in.\nLose: your land keeps only 1 die.")
	page.call(0, HelpStage.Kind.REINFORCE, "Reinforcements", tr("End your turn: a die for each land in your largest connected group.\nUp to %d on a land; the rest waits in your reserve.") % MatchState.BASE_MAX_DICE)
	page.call(0, HelpStage.Kind.TURN_ORDER, "Turn order", "Moving first is a big edge, so the later you move, the more dice you start with.\nThe Classic turn order (in New War) turns it off.")
	page.call(0, HelpStage.Kind.FOG, "Fog of war", "With fog of war on, you see only your lands and their neighbours.\nConquer to see further.")
	page.call(0, HelpStage.Kind.MAP, "The map", "Zoom with the wheel or a pinch, and drag to look around.\nPoint at a target to see your chance to win.")

	var pan := GameSettings.pantheon
	page.call(1, HelpStage.Kind.GODS, "Gods and favour", tr("Your first god helps from the start; the second wakes after %d conquests.\nBattles earn favour for miracles. Each god's powers: the Book of the Gods.") \
		% MatchState.AWAKEN_CONQUESTS, {"book": true})
	for id in Mechanics.available():
		page.call(1, HelpStage.Kind.SLIDES, Mechanics.NAMES[id], Mechanics.SUMMARY[id], {"slides": _slides(id, pan)})
	if Mechanics.EPIC_AVAILABLE:
		page.call(1, HelpStage.Kind.EPIC, "Epic realms", "64 lands, more than the screen shows: the map starts on your capital.")

	page.call(2, HelpStage.Kind.ONLINE, "Online wars", "Wars of 2 to 6 players on the Mytholore server, with a free account.\nQuick ranked wars, or open your own: rated, friendly, or a day per turn.")
	page.call(2, HelpStage.Kind.POINTS, "Ranking points", "3 points for every player who finishes below you, and 3 more for the winner.\nOnly rated wars count, and points never go down.")
	return out


## A mythic rule's pictures, each with its name and what it does.
func _slides(id: String, pan: String) -> Array:
	var out: Array = []
	match id:
		Mechanics.SITES:
			out.append({"path": HolySites.emblem_path(HolySites.TEMPLE, pan), "title": "Temple",
				"text": tr("%d favour: +%d dice every turn") % [HolySites.BUILD_COST[HolySites.TEMPLE], HolySites.TEMPLE_REINFORCE]})
			out.append({"path": HolySites.emblem_path(HolySites.ORACLE, pan), "title": "The Oracle",
				"text": "under fog of war: its holder sees the whole map"})
		Mechanics.OMENS:
			for o in Omens.OMENS:
				out.append({"path": "res://assets/omens/%s.png" % o["id"], "title": o["name"], "text": o["text"]})
		Mechanics.HEROES:
			var path := Heroes.portrait_path(pan)
			out.append({"path": path, "title": Heroes.hero_name(pan), "text": "level 1: +1 to its stack's rolls"})
			for k in Heroes.LEVEL_XP.size():
				out.append({"path": path, "title": tr("Level %d") % (k + 2),
					"text": tr("after %d victories: +%d") % [Heroes.LEVEL_XP[k], k + 2]})
		Mechanics.RITES:
			for r in Rites.RITES:
				out.append({"path": "res://assets/rites/%s/%d.png" % [r["branch"], RitesOverlay.ICON_INDEX.get(str(r["id"]).get_slice("_", 1), 1)],
					"title": r["name"], "text": tr("%d favour: %s") % [Rites.cost(r["id"]), tr(r["text"])]})
		Mechanics.AGES:
			var names: Array = Ages.NAMES.get(pan, Ages.NAMES["greek"])
			var rules: Array = Array(Ages.RULES) + [tr("stacks of %d or more lose %d") % [Ages.FLOOD_MIN, Ages.FLOOD_LOSS],
				"the calendar ends: the most land wins"]
			for k in 6:
				out.append({"path": "res://assets/ages/%s/%d.png" % [pan, k + 1], "title": names[k], "text": rules[k]})
		Mechanics.FORGE:
			for kind in Forge.KINDS:
				out.append({"path": RealmView.forged_die_path(pan, kind), "title": Forge.NAMES[kind],
					"text": tr("%d favour: %s") % [Forge.COST, tr(Forge.TEXT[kind])]})
	return out
