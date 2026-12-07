extends Control
## New War, step 2 (WarSetup): the kind of war. Classic, the dice game alone (no gods, no favour), or Mythic:
## every player has two gods, and any of the mythic mechanics (docs/MECHANICS.md) can be switched on, as can
## waking the secondary gods from the start. Classic shows the themes in the rules' place instead: the realm
## the war is fought in, each tile its border (all a Classic war shows of a realm, with its colours and its
## music, heard here as it is chosen). Next: the pantheon (Mythic), or the war itself (Classic).

const MODE := Vector2(236, 150)  ## a kind of war's tile at scale 1
const RULE := Vector2(112, 116)  ## a rule's switch at scale 1
const THEME := Vector2(100, 96)  ## a theme's tile at scale 1
const CAPTIONS := {Mechanics.AGES: "Ages", Mechanics.FORGE: "Forge"}  ## shorter than Mechanics.NAMES, for the tiles

var _col: VBoxContainer
var _steps: Control
var _body: BoxContainer  ## the kinds of war, and the rules beside or under them
var _modes: VBoxContainer
var _rules: VBoxContainer
var _themes: VBoxContainer
var _backdrop: MenuBackdrop
var _note: Label
var _nav: Control
var _switches: Array[Button] = []


func _ready() -> void:
	_backdrop = Ui.setup_screen(self)
	_col = Ui.centered_column(self, 10)
	WarSetup.title(_col, "Rules")
	_steps = WarSetup.step_bar(_col, 1)
	_body = BoxContainer.new()
	_body.alignment = BoxContainer.ALIGNMENT_CENTER
	_col.add_child(_body)

	_modes = WarSetup.group("Kind of war")
	_body.add_child(_modes)
	var group := ButtonGroup.new()
	var classic := WarSetup.add_tile(_modes, MiniRealm.new(GameSettings.grid, 9, 7, false, 21), "Classic",
		"Classic: the dice game alone. Land and dice, no gods and no favour.", MODE, group,
		not GameSettings.gods_on(), func() -> void: _set_mode("classic"))
	var mythic := WarSetup.add_tile(_modes, WarPicture.new(WarPicture.Kind.PICTURE, 0, "res://assets/branding/key_art.jpg"), "Mythic",
		"Mythic: every player has two gods of their pantheon, and the mythic rules you switch on.", MODE, group,
		GameSettings.gods_on(), func() -> void: _set_mode("mythic"))
	for b in [classic, mythic]:
		_explain_on_hover(b)

	_rules = WarSetup.group("Mythic rules")
	_body.add_child(_rules)
	var pantheon := GameSettings.pantheon
	var pictures := {
		Mechanics.SITES: HolySites.emblem_path(HolySites.TEMPLE, pantheon),
		Mechanics.OMENS: "res://assets/omens/blood_moon.png",
		Mechanics.HEROES: Heroes.portrait_path(pantheon),
		Mechanics.RITES: "res://assets/rites/war/1.png",
		Mechanics.AGES: "res://assets/ages/%s/1.png" % pantheon,
		Mechanics.FORGE: RealmView.forged_die_path(pantheon, Forge.BRONZE),
	}
	for id in Mechanics.available():
		var b := WarSetup.add_tile(_rules, WarPicture.new(WarPicture.Kind.PICTURE, 1, str(pictures.get(id, ""))),
			CAPTIONS.get(id, Mechanics.NAMES[id]), "%s: %s" % [tr(Mechanics.NAMES[id]), tr(Mechanics.SUMMARY[id])], RULE, null,
			GameSettings.mythic_rules.has(id), func(on: bool) -> void:
				GameSettings.mythic_rules.erase(id)
				if on:
					GameSettings.mythic_rules.append(id)
				_show_note())
		_switches.append(b)
	var awake := WarSetup.add_tile(_rules, WarPicture.new(WarPicture.Kind.PICTURE, 1, "res://assets/ui/icons/awaken.png"),
		"Gods awake", tr("Gods awake: every secondary god is awake from the start, instead of waking after %d conquests.") \
			% MatchState.AWAKEN_CONQUESTS, RULE, null, GameSettings.awakening == "start", func(on: bool) -> void:
				GameSettings.awakening = "start" if on else "milestone"
				_show_note())
	_switches.append(awake)
	for b in _switches:
		_explain_on_hover(b)

	_themes = WarSetup.group("Theme")
	_body.add_child(_themes)
	group = ButtonGroup.new()
	for p in GodCatalog.PANTHEONS:
		var id: String = p["id"]
		var b := WarSetup.add_tile(_themes, _frame(id), p["name"], _theme_text(id), THEME, group,
			GameSettings.pantheon == id, func() -> void:
				if GameSettings.pantheon != id:
					GameSettings.set_pantheon(id)
					Ui.retheme(self, _backdrop)
					_show_mode()
					Music.play(music_track()))
		if Edition.is_pantheon_locked(id):
			UnlockOffer.lock(b)
		_explain_on_hover(b)

	_note = WarSetup.note(_col)
	_show_mode()
	Ui.on_resize(_body, func() -> void: _fit.call_deferred())


func _set_mode(mode: String) -> void:
	GameSettings.mode = mode
	_show_mode()
	Music.play(music_track())


## Classic: the chosen realm's war track, heard as it is chosen (Music asks for it when the screen opens).
func music_track() -> String:
	return Music.MENU if GameSettings.gods_on() else Looks.current_id() + "_war"


## A realm's border, the small panel frame of its menus and its war.
static func _frame(pantheon: String) -> Panel:
	var ui: Dictionary = Looks.of(pantheon)["ui"]
	var box := StyleBoxTexture.new()
	box.texture = load(ui["panel_small"]) if ResourceLoader.exists(ui["panel_small"]) else null
	box.set_texture_margin_all(ui["panel_small_margin"])
	box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	box.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", box)
	return frame


static func _theme_text(pantheon: String) -> String:
	return TranslationServer.translate("%s: the war is fought in this realm, with its borders, colours and music.") 		% TranslationServer.translate(GodCatalog.pantheon(pantheon)["realm"])


## The rules' switches in a Mythic war, the themes in a Classic one; the steps and the last button follow the
## kind of war.
func _show_mode() -> void:
	var mythic := GameSettings.gods_on()
	_rules.visible = mythic
	_themes.visible = not mythic
	var at := _steps.get_index()
	_steps.queue_free()
	_col.remove_child(_steps)
	_steps = WarSetup.step_bar(_col, 1)
	_col.move_child(_steps, at)
	if _nav != null:
		_col.remove_child(_nav)
		_nav.queue_free()
	var forward := func() -> void:
		if GameSettings.gods_on():
			WarSetup.go(get_tree(), 2)
		else:
			WarSetup.start_war(get_tree())
	_nav = WarSetup.nav_row(_col, func() -> void: WarSetup.go(get_tree(), 0), forward, not mythic)
	_show_note()


## What the kind of war holds (or, under the pointer, what a choice does).
func _show_note(text: String = "") -> void:
	if text == "":
		if GameSettings.gods_on():
			var n := Mechanics.rules_from(GameSettings.mythic_rules).size()
			var all := Mechanics.available().size()
			var which := tr("Mythic: two gods for every player, and none of the mythic rules.") if n == 0 else \
				(tr("Mythic: two gods for every player, and all %d mythic rules.") % all if n == all else
				tr("Mythic: two gods for every player, and %d of the %d mythic rules.") % [n, all])
			text = which + " " + (tr("Tap a rule to switch it and read it.") if AppWindow.is_mobile() else tr("Point at a rule to read it."))
		else:
			text = tr("Classic: the dice game alone, with no gods and no favour.") + " " + _theme_text(GameSettings.pantheon)
	_note.text = text


func _explain_on_hover(b: Button) -> void:
	b.mouse_entered.connect(func() -> void: _show_note(b.tooltip_text))
	b.mouse_exited.connect(func() -> void: _show_note())


## One layout for both kinds of war, so switching between them moves nothing: the rules and the themes in
## the same number of rows, each group as large as the larger of the two.
func _fit() -> void:
	WarSetup.fit(_col, [[false, 0], [false, 5, 1.3], [false, 5], [true, 5], [true, 3], [true, 5, 1.0, 2]], _arrange)


## `layout`: [the rules or themes beside the kinds of war (else under them), themes per row (0: all in one;
## the rules take as many rows), and optionally how much taller the tiles are (a phone held upright) and the
## kinds of war per row (beside the rules: 1, one over the other, unless given; 2 suits a phone held sideways)].
func _arrange(layout: Array, s: float) -> void:
	var side: bool = layout[0]
	var tall: float = layout[2] if layout.size() > 2 else 1.0
	_body.vertical = not side
	_body.add_theme_constant_override("separation", int(clampf((30.0 if side else 12.0) * s, 6.0, 40.0)))
	WarSetup.arrange_group(_modes, s, layout[3] if layout.size() > 3 else (1 if side else 0), tall)
	var themes := _themes.get_meta("tiles").size() as int
	var rows := 1 if layout[1] <= 0 else ceili(themes / float(layout[1]))
	WarSetup.arrange_group(_themes, s, layout[1], tall)
	WarSetup.arrange_group(_rules, s, ceili(_switches.size() / float(rows)), tall)
	var shown := [_rules.visible, _themes.visible]
	for g in [_rules, _themes]:
		g.custom_minimum_size = Vector2.ZERO
		g.visible = true  # a hidden group measures nothing
	var both := _rules.get_combined_minimum_size().max(_themes.get_combined_minimum_size())
	for i in 2:
		var g: Control = [_rules, _themes][i]
		g.custom_minimum_size = both
		g.visible = shown[i]
	WarSetup.size_note(_note, s, maxf(both.x, 260.0))
