class_name BattlePanel
extends Control
## A battle, shown over the whole screen. The map dims, the attacker slides in from the left and the
## defender from the right (on a tall screen: from the top and the bottom), each with their pantheon's
## dice tower (Looks.tower; a pantheon without one borrows another's). The dice tumble out of the
## tower's arch into the tray, their faces flicking through the skin's six pictures, and settle on what
## was rolled; both rolls stay in view. Each side's total is then taken apart: the dice, every god's
## bonus or penalty by name, and what the gods did to the dice themselves (a 1 rolled again is marked
## on the die). The outcome follows, with what the gods did after the battle. The result stays for a
## while (Settings) or until the player presses Continue (hold()); then everything fades back to the map.

signal accepted

## Sizes in "arena units"; the whole arena is scaled to the room on screen.
const ARENA := Vector2(236.0, 224.0)
const TOWER_H := 168.0
const TRAY_W := 206.0
const DIE_MAX := 52.0  ## a die in the tray when there are only a few (they shrink to fit up to ten)
const PLUS := Color(0.72, 1.0, 0.72)
const MINUS := Color(1.0, 0.62, 0.58)
const NOTE := Color(0.8, 0.88, 1.0)
const GOLD := Color(1.0, 0.86, 0.35)
const MARGIN := 24.0
const CHIP := 34.0  ## a bonus's emblem in the breakdown
## The room kept under every tower for its breakdown, the same whatever was rolled, so both towers (and every
## battle's) are the same size: the dice line, this many bonuses and this many notes. A longer breakdown is
## drawn smaller to fit it (down to BREAKDOWN_MIN of its size).
const BREAKDOWN_CHIPS := 3
const BREAKDOWN_NOTES := 1
const BREAKDOWN_MIN := 0.6

var waiting := false  ## showing a result until Continue is pressed

var _scrim: ColorRect
var _stage: Control  ## everything but the scrim; rebuilt for every battle (it depends on the screen's shape)
var _continue: Button
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP  # the map underneath is not clickable during a battle
	_rng.randomize()
	_scrim = ColorRect.new()
	_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scrim.color = Color(0.02, 0.02, 0.04, 0.94)
	_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_scrim)
	_stage = Control.new()
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)


func _gui_input(event: InputEvent) -> void:
	if waiting and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept()


## Plays the battle `result` (from MatchState.attack); `speed` divides every animation.
func play(result: Dictionary, state: MatchState, speed: float) -> void:
	for c in _stage.get_children():
		c.queue_free()
	var sides := [
		[result["attacker"], result["attack_rolls"], result["attack_total"], result["modifiers"]["attack"],
			result.get("attack_rerolled", []), result.get("notes", {}).get("attack", [])],
		[result["defender"], result["defense_rolls"], result["defense_total"], result["modifiers"]["defense"],
			result.get("defense_rerolled", []), result.get("notes", {}).get("defense", [])]]
	var room := size
	var tall := room.y > room.x * 1.1
	var bottom := 150.0 if not tall else 140.0  # the verdict, the after-effects and Continue
	var halves: Array[Rect2] = []
	if tall:
		var h := (room.y - bottom - MARGIN) / 2.0
		halves = [Rect2(MARGIN, MARGIN * 0.5, room.x - 2.0 * MARGIN, h), Rect2(MARGIN, MARGIN * 0.5 + h, room.x - 2.0 * MARGIN, h)]
	else:
		var w := (room.x - 3.0 * MARGIN) / 2.0
		halves = [Rect2(MARGIN, MARGIN, w, room.y - bottom - MARGIN), Rect2(2.0 * MARGIN + w, MARGIN, w, room.y - bottom - MARGIN)]

	var dice: Array = [[], []]
	var skins: Array[String] = []
	var totals: Array[Label] = []
	var breakdowns: Array[VBoxContainer] = []
	var side_nodes: Array[Control] = []
	var fits: Array[float] = []  ## how much smaller each side's breakdown is drawn to fit its room
	var big := 1.0 if not tall else 0.8  # text size
	for i in 2:
		var player := state.players[sides[i][0]]
		var skin := DiceArt.skin_of(state, player)  # plain dice in a Classic war
		skins.append(skin)
		var half := halves[i]
		var side := Control.new()
		side.position = half.position
		side.size = half.size
		side.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stage.add_child(side)
		side_nodes.append(side)
		# Header: name, sword or shield, total.
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 10)
		head.size = Vector2(half.size.x, 56.0 * big)
		head.alignment = BoxContainer.ALIGNMENT_CENTER
		side.add_child(head)
		var name_label := Label.new()
		name_label.text = player.name
		name_label.add_theme_font_size_override("font_size", roundi(28 * big))
		name_label.add_theme_color_override("font_color", Looks.player_color(player.color_index).lightened(0.3))
		name_label.add_theme_color_override("font_outline_color", Color.BLACK)
		name_label.add_theme_constant_override("outline_size", 6)
		head.add_child(name_label)
		var icon_tex := Looks.icon("attack" if i == 0 else "defence")
		if icon_tex != null:
			var icon := TextureRect.new()
			icon.texture = icon_tex
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.custom_minimum_size = Vector2(40, 40) * big
			head.add_child(icon)
		var total := Label.new()
		total.add_theme_font_size_override("font_size", roundi(52 * big))
		total.add_theme_color_override("font_outline_color", Color.BLACK)
		total.add_theme_constant_override("outline_size", 8)
		total.custom_minimum_size.x = 70 * big
		head.add_child(total)
		totals.append(total)
		# The arena (tower, tray, dice), as big as the half allows after the header and the room kept for the
		# breakdown: the same for both sides, whatever their bonuses.
		var text_h := _breakdown_height(BREAKDOWN_NOTES, BREAKDOWN_CHIPS, big)
		var needed := _breakdown_height(sides[i][5].size(), sides[i][3].size(), big)
		fits.append(clampf(text_h / needed, BREAKDOWN_MIN, 1.0))
		var avail := Vector2(half.size.x * 0.92, half.size.y - head.size.y - text_h)
		var art := Looks.tower(player.pantheon) if state.has_gods() else {}  # a Classic war: no towers, a plain tray
		var k := clampf(minf(avail.x / ARENA.x, avail.y / ARENA.y), 0.5, 3.2)
		var arena := Control.new()
		arena.mouse_filter = Control.MOUSE_FILTER_IGNORE
		side.add_child(arena)
		var arena_size: Vector2
		if art.is_empty():
			arena_size = ARENA * k
			arena.position = Vector2((half.size.x - arena_size.x) / 2.0, head.size.y)
			dice[i] = _build_plain_arena(arena, sides[i][1].size(), skin, k, Looks.player_color(player.color_index))
		else:
			arena_size = ARENA * k
			arena.position = Vector2((half.size.x - arena_size.x) / 2.0, head.size.y)
			dice[i] = _build_arena(arena, art, sides[i][1].size(), skin, k)
		var breakdown := VBoxContainer.new()
		breakdown.add_theme_constant_override("separation", 0)
		breakdown.position = Vector2(half.size.x * 0.1, head.size.y + arena_size.y + 6.0)
		breakdown.size = Vector2(half.size.x * 0.8, text_h)
		side.add_child(breakdown)
		breakdowns.append(breakdown)
	# "vs" between the two sides.
	var vs := Label.new()
	vs.text = "VS"
	vs.add_theme_font_size_override("font_size", roundi(40 * big))
	vs.add_theme_color_override("font_color", GOLD)
	vs.add_theme_color_override("font_outline_color", Color.BLACK)
	vs.add_theme_constant_override("outline_size", 8)
	vs.size = Vector2(120, 60)
	vs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vs.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vs.position = (Vector2(room.x - MARGIN - 50.0, halves[1].position.y) if tall else Vector2(room.x / 2.0, room.y * 0.4)) - vs.size / 2.0
	vs.pivot_offset = vs.size / 2.0
	_stage.add_child(vs)
	# Bottom: the verdict, what the gods did afterwards, Continue.
	var foot := VBoxContainer.new()
	foot.add_theme_constant_override("separation", 2)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.position = Vector2(MARGIN, room.y - bottom)
	foot.size = Vector2(room.x - 2.0 * MARGIN, bottom - 8.0)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(foot)
	var verdict := Label.new()
	verdict.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	verdict.add_theme_font_size_override("font_size", roundi(40 * big))
	verdict.add_theme_color_override("font_outline_color", Color.BLACK)
	verdict.add_theme_constant_override("outline_size", 8)
	foot.add_child(verdict)
	var after := VBoxContainer.new()
	after.add_theme_constant_override("separation", 0)
	foot.add_child(after)
	_continue = Button.new()
	_continue.text = tr("Continue")
	_continue.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_continue.custom_minimum_size = Vector2(180, 44)
	_continue.modulate.a = 0.0
	_continue.disabled = true
	_continue.pressed.connect(accept)
	Ui.hover_effect(_continue)
	foot.add_child(_continue)

	# Entrance: the map dims, the two sides slide in, "VS" pops.
	visible = true
	modulate.a = 1.0
	_scrim.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_scrim, "modulate:a", 1.0, 0.25 / speed)
	for i in 2:
		var s := side_nodes[i]
		var home := s.position
		s.position += (Vector2(0.0, -room.y * 0.5) if tall else Vector2(-room.x * 0.5, 0.0)) * (1.0 if i == 0 else -1.0)
		s.modulate.a = 0.0
		tw.tween_property(s, "position", home, 0.4 / speed).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "modulate:a", 1.0, 0.3 / speed)
	vs.scale = Vector2.ZERO
	tw.tween_property(vs, "scale", Vector2.ONE, 0.35 / speed).set_delay(0.2 / speed).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.3 / speed).timeout
	Sound.play("roll")
	for i in 2:
		_drop_dice(dice[i], i * 0.05 / speed, speed)

	# Tumble: faces flick and wobble while the dice drop into their trays.
	var tumble := 0.8 / speed
	var elapsed := 0.0
	while elapsed < tumble:
		for i in 2:
			for r: TextureRect in dice[i]:
				r.texture = DiceArt.face(skins[i], _rng.randi_range(1, 6))
				r.rotation = _rng.randf_range(-0.5, 0.5)
		await get_tree().create_timer(0.06).timeout
		elapsed += 0.06
	var champions := [str(result.get("attack_champion", "")), str(result.get("defense_champion", ""))]
	var chips: Array = [[], []]
	var running: Array[int] = [0, 0]
	for i in 2:
		var rerolled: Array = sides[i][4]
		for k in dice[i].size():
			var r: TextureRect = dice[i][k]
			var v: int = sides[i][1][k]
			r.texture = DiceArt.face(skins[i], clampi(v, 1, 6))  # a fury die's 8 shows a six, marked 8
			r.rotation = 0.0
			if k < rerolled.size() and rerolled[k]:
				_mark_reroll(r, sides[i][5])
			if champions[i] != "" and k == dice[i].size() - 1:  # the champion die is rolled last
				_mark_champion(r, champions[i], v, state.players[sides[i][0]])
		var notes: Array = sides[i][5].duplicate()
		if not rerolled.has(true):  # say so when a reroll rule had nothing to do
			var again := tr("%s: 1s rolled again").get_slice("%s", 1)  # the note's words after the source's name
			notes = notes.map(func(n: String) -> String: return n + tr(" (no 1s this time)") if n.ends_with(again) else n)
		chips[i] = _fill_breakdown(breakdowns[i], sides[i][1], sides[i][3], notes, big * fits[i], state, state.players[sides[i][0]])
		running[i] = _sum_rolls(sides[i][1])
		totals[i].text = str(running[i])
	# The bonuses count into the totals one by one, each with its emblem: the gods', the holy sites', the
	# heroes', the age's and the omen's part in this battle.
	for n in maxi(chips[0].size(), chips[1].size()):
		await get_tree().create_timer(0.34 / speed).timeout
		Sound.play("toggle")
		for i in 2:
			if n >= chips[i].size():
				continue
			var row: Control = chips[i][n][0]
			running[i] += int(chips[i][n][1])
			totals[i].text = str(running[i])
			row.pivot_offset = Vector2(0.0, row.size.y / 2.0)
			row.scale = Vector2(1.25, 1.25)
			var pop := create_tween().set_parallel(true)
			pop.tween_property(row, "modulate:a", 1.0, 0.15 / speed)
			pop.tween_property(row, "scale", Vector2.ONE, 0.22 / speed).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			totals[i].pivot_offset = totals[i].size / 2.0
			totals[i].scale = Vector2(1.3, 1.3)
			pop.tween_property(totals[i], "scale", Vector2.ONE, 0.25 / speed).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not (chips[0].is_empty() and chips[1].is_empty()):
		await get_tree().create_timer(0.3 / speed).timeout
	for i in 2:
		totals[i].text = str(sides[i][2])
	var won: bool = result["won"]
	var winner := 0 if won else 1
	totals[winner].add_theme_color_override("font_color", GOLD)
	totals[1 - winner].add_theme_color_override("font_color", Color(0.75, 0.75, 0.78))
	verdict.text = tr("Conquered!") if won else tr("Repelled!")
	verdict.add_theme_color_override("font_color", GOLD if won else Color(0.85, 0.9, 1.0))
	verdict.pivot_offset = Vector2(foot.size.x / 2.0, 24.0)
	verdict.scale = Vector2(0.6, 0.6)
	create_tween().tween_property(verdict, "scale", Vector2.ONE, 0.3 / speed).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var tie: String = result.get("tie", "")
	if tie != "":
		_line(after, tie, NOTE, roundi(17 * big), HORIZONTAL_ALIGNMENT_CENTER)
	for text: String in result.get("after", []):
		_line(after, text, PLUS if "+" in text else MINUS, roundi(17 * big), HORIZONTAL_ALIGNMENT_CENTER)


## Keeps the result on screen for `seconds`, or with GameSettings.WAIT until Continue is pressed
## (or accept() is called: a click anywhere, Enter or Space).
func hold(seconds: float) -> void:
	if seconds != GameSettings.WAIT:
		await get_tree().create_timer(seconds).timeout
		return
	waiting = true
	_continue.disabled = false
	create_tween().tween_property(_continue, "modulate:a", 1.0, 0.2)
	_continue.grab_focus.call_deferred()
	await accepted
	waiting = false


func accept() -> void:
	if waiting:
		accepted.emit()


## Fades back to the map.
func hide_panel(speed: float) -> void:
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.25 / speed)
	await tw.finished
	visible = false
	modulate.a = 1.0


## The height of a breakdown of `notes` notes and `chips` bonuses (with the dice line), at text size `big`.
static func _breakdown_height(notes: int, chips: int, big: float) -> float:
	return (22.0 * big) * (1 + notes) + (CHIP * big + 4.0) * chips + 10.0


## Where a side's total comes from: the dice, then each bonus or penalty as a chip (its emblem, its value,
## where it comes from; hidden, for play() to count in), then what the gods did to the dice themselves.
## Returns the chips: [[row, value], ...].
func _fill_breakdown(box: VBoxContainer, rolls: Array, mods: Array, notes: Array, big: float, state: MatchState,
		player: MatchState.PlayerState) -> Array:
	_line(box, tr("%d  from the dice") % _sum_rolls(rolls), Color(1, 1, 1, 0.9), roundi(18 * big))
	var out: Array = []
	for m in mods:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", roundi(8 * big))
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.modulate.a = 0.0
		var icon := _source_icon(str(m[0]), state, player)
		if icon != null:
			var r := TextureRect.new()
			r.texture = icon
			r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			r.custom_minimum_size = Vector2.ONE * CHIP * big
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(r)
		var value := Label.new()
		value.text = "%+d" % m[1]
		value.add_theme_font_size_override("font_size", roundi(26 * big))
		value.add_theme_color_override("font_color", PLUS if m[1] > 0 else MINUS)
		value.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		value.add_theme_constant_override("outline_size", 5)
		value.custom_minimum_size.x = 40.0 * big
		row.add_child(value)
		var what := Label.new()
		what.text = str(m[0])
		what.add_theme_font_size_override("font_size", roundi(18 * big))
		what.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		what.add_theme_constant_override("outline_size", 4)
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		what.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(what)
		box.add_child(row)
		out.append([row, int(m[1])])
	for n: String in notes:
		_line(box, n, NOTE, roundi(16 * big))
	return out


static func _sum_rolls(rolls: Array) -> int:
	var s := 0
	for v in rolls:
		s += int(v)
	return s


## The emblem of a bonus's source (MatchState.attack_modifiers' names): a god's portrait, an omen's, an age's, a rite's, the Sanctuary's, the hero's; null if it has none.
static func _source_icon(label: String, state: MatchState, player: MatchState.PlayerState) -> Texture2D:
	var t := func(key: String) -> String: return TranslationServer.translate(key)
	for o in Omens.OMENS:
		if label.begins_with(t.call("Omen · %s") % t.call(str(o["name"]))):
			return _tex("res://assets/omens/%s.png" % o["id"])
	for r in Rites.RITES:
		if label.begins_with(t.call("Rite · %s") % t.call(str(r["name"]))):
			return _tex("res://assets/rites/%s/%d.png" % [r["branch"], RitesOverlay.ICON_INDEX.get(str(r["id"]).get_slice("_", 1), 1)])
	if label == t.call("%s (hero, level %d)") % [Heroes.hero_name(player.pantheon), player.hero_level]:
		return RealmView.hero_token(player.pantheon)
	for i in 4:
		if label.begins_with(Ages.age_name(i, state.look)):
			return _tex("res://assets/ages/%s/%d.png" % [state.look if Ages.NAMES.has(state.look) else "mayan", i + 1])
	for god_id in [player.primary, player.secondary]:
		var g := GodCatalog.god(god_id)
		if not g.is_empty() and label.begins_with(t.call("%s · %s") % [t.call(str(g["name"])), ""]):
			return _tex(GodCatalog.portrait_path(god_id))
	return null


static func _tex(path: String) -> Texture2D:
	return load(path) as Texture2D if path != "" and ResourceLoader.exists(path) else null


func _line(box: Control, text: String, color: Color, font_size: int, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 4)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = align
	box.add_child(l)


## A die whose 1 a god had rolled again: a gold frame and a small "1→" in its corner.
func _mark_reroll(r: TextureRect, notes: Array) -> void:
	var frame := Panel.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = GOLD
	box.set_border_width_all(3)
	box.set_corner_radius_all(6)
	frame.add_theme_stylebox_override("panel", box)
	r.add_child(frame)
	var was := Label.new()
	was.text = "1→"
	was.add_theme_font_size_override("font_size", maxi(11, roundi(r.size.x * 0.28)))
	was.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
	was.add_theme_color_override("font_outline_color", Color.BLACK)
	was.add_theme_constant_override("outline_size", 5)
	was.position = Vector2(-6, -r.size.x * 0.32)
	was.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(was)
	r.tooltip_text = tr("Rolled a 1, rolled again.") + " " + " ".join(notes)


## The champion die (MECHANICS.md §8): a frame in its colour, and its value when its face cannot show
## it (a forged die's faces are not a d6's) or the hero's crown.
func _mark_champion(r: TextureRect, kind: String, value: int, owner: MatchState.PlayerState) -> void:
	var col: Color = RealmView.CHAMPION_COLORS.get(kind, GOLD)
	var path := RealmView.forged_die_path(owner.pantheon, kind)
	if Forge.is_forged(kind) and ResourceLoader.exists(path):
		r.texture = load(path)  # the forged die itself (its value is written on it below)
	var frame := Panel.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = col
	box.set_border_width_all(4)
	box.set_corner_radius_all(6)
	frame.add_theme_stylebox_override("panel", box)
	r.add_child(frame)
	var tag := Label.new()
	tag.text = ("♛ %d" % owner.hero_level) if kind == Forge.HERO else str(value)
	tag.add_theme_font_size_override("font_size", maxi(12, roundi(r.size.x * 0.34)))
	tag.add_theme_color_override("font_color", col.lightened(0.35))
	tag.add_theme_color_override("font_outline_color", Color.BLACK)
	tag.add_theme_constant_override("outline_size", 5)
	tag.position = Vector2(r.size.x * 0.62, -r.size.x * 0.36)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(tag)
	if kind == Forge.HERO:
		r.tooltip_text = tr("%s leads this stack: +%d to its total.") % [Heroes.hero_name(owner.pantheon), owner.hero_level]
	else:
		r.tooltip_text = tr("%s (%s): rolled %d.") % [tr(Forge.NAMES[kind]), tr(Forge.TEXT[kind]), value]


func _die(side: float, skin: String) -> TextureRect:
	var r := TextureRect.new()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(side, side)
	r.size = Vector2(side, side)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.texture = DiceArt.face(skin, _rng.randi_range(1, 6))
	r.pivot_offset = Vector2(side, side) / 2.0
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	return r


## Lays out one side's tower, tray, dice and the tray's rim at scale `k`. The dice wait in the tower's
## arch (see _drop_dice) and remember their places in the tray. Returns the dice.
func _build_arena(arena: Control, art: Dictionary, count: int, skin: String, k: float) -> Array:
	var area := ARENA * k
	arena.custom_minimum_size = area
	arena.size = area
	var tower: Texture2D = art["tower"]
	var tray: Texture2D = art["tray"]
	var layout: Dictionary = art.get("layout", Looks.TOWER_LAYOUT)  # how this tower's pieces fit together
	var tray_w: float = TRAY_W * float(layout["tray_width"])
	var tower_size := Vector2(TOWER_H * tower.get_width() / float(tower.get_height()), TOWER_H) * k
	var tray_size := Vector2(tray_w, tray_w * tray.get_height() / float(tray.get_width())) * k
	var tray_pos := Vector2((area.x - tray_size.x) / 2.0, area.y - tray_size.y)
	_picture(arena, tower, Rect2(Vector2((area.x - tower_size.x) / 2.0, 0.0), tower_size))
	_picture(arena, tray, Rect2(tray_pos, tray_size))
	var dice_layer := Control.new()
	dice_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arena.add_child(dice_layer)
	if art.has("tray_front"):
		var front: Texture2D = art["tray_front"]
		var front_size := Vector2(tray_size.x, tray_size.x * front.get_height() / float(front.get_width()))
		_picture(arena, front, Rect2(Vector2(tray_pos.x, area.y - front_size.y), front_size))
	# Places in the tray: one row for up to five dice; more go in two staggered rows (the back row a
	# little smaller and higher). The dice are as big as the spacing allows.
	var centre := tray_pos + Vector2(tray_size.x / 2.0, tray_size.y * float(layout["floor"]))
	var reach := tray_size.x * float(layout["reach"])
	var two_rows := count > 5
	var back := ceili(count / 2.0) if two_rows else count
	var front := count - back
	var step := 0.0
	if two_rows:
		step = 2.0 * reach / (back - 0.5 if front == back else back - 1.0)
	elif count > 1:
		step = 2.0 * reach / (count - 1.0)
	var die := DIE_MAX * k if step == 0.0 else minf(DIE_MAX * k, step * 0.94)
	if not two_rows and count > 1:
		reach = step * (count - 1) / 2.0
	var spawn := Vector2(area.x / 2.0, tower_size.y * 0.86)
	var out: Array = []
	for i in count:
		var in_back := i < back
		var j := i if in_back else i - back
		var x := centre.x - reach + j * step + (0.0 if in_back else step / 2.0)
		if count == 1:
			x = centre.x
		var y := centre.y
		if two_rows:
			y += -tray_size.y * 0.15 if in_back else tray_size.y * 0.1
		var side := die * (0.92 if in_back and two_rows else 1.0)
		var r := _die(side, skin)
		dice_layer.add_child(r)
		r.position = spawn - Vector2(side, side) / 2.0
		r.scale = Vector2(0.4, 0.4)
		r.modulate.a = 0.0
		r.set_meta("goal", Vector2(x, y) - Vector2(side, side) / 2.0)
		r.set_meta("hop", 26.0 * k)
		out.append(r)
	return out


## A Classic war's arena at scale `k`, as large as a tower's: a plain tray with a rim in the player's colour,
## the dice dropping into it from above in one row (up to four) or two. Returns the dice.
func _build_plain_arena(arena: Control, count: int, skin: String, k: float, colour: Color) -> Array:
	var area := ARENA * k
	arena.custom_minimum_size = area
	arena.size = area
	var tray := Panel.new()
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.1, 0.09, 0.08, 0.9)
	box.border_color = colour.darkened(0.2)
	box.set_border_width_all(maxi(2, roundi(3.0 * k)))
	box.set_corner_radius_all(roundi(14.0 * k))
	box.shadow_color = Color(0, 0, 0, 0.5)
	box.shadow_size = roundi(8.0 * k)
	tray.add_theme_stylebox_override("panel", box)
	var tray_rect := Rect2(area.x * 0.04, area.y * 0.3, area.x * 0.92, area.y * 0.66)
	tray.position = tray_rect.position
	tray.size = tray_rect.size
	arena.add_child(tray)
	var rows := 1 if count <= 4 else 2
	var per_row := ceili(count / float(rows))
	var side := minf(DIE_MAX * k * 1.2, minf(tray_rect.size.x / (per_row * 1.18 + 0.2), tray_rect.size.y / (rows * 1.18 + 0.2)))
	var gap := side * 0.18
	var out: Array = []
	for i in count:
		var row := i / per_row
		var in_row := mini(per_row, count - row * per_row)
		var width := in_row * side + (in_row - 1) * gap
		var height := rows * side + (rows - 1) * gap
		var goal := tray_rect.position + Vector2((tray_rect.size.x - width) / 2.0 + (i - row * per_row) * (side + gap),
			(tray_rect.size.y - height) / 2.0 + row * (side + gap))
		var r := _die(side, skin)
		arena.add_child(r)
		r.position = Vector2((area.x - side) / 2.0, 0.0)
		r.scale = Vector2(0.4, 0.4)
		r.modulate.a = 0.0
		r.set_meta("goal", goal)
		r.set_meta("hop", 30.0 * k)
		out.append(r)
	return out


## Sends the dice from the tower's arch hopping into their places (one after another).
func _drop_dice(dice: Array, delay: float, speed: float) -> void:
	for i in dice.size():
		var r: TextureRect = dice[i]
		if not r.has_meta("goal"):
			continue
		var start := r.position
		var goal: Vector2 = r.get_meta("goal")
		var hop: float = r.get_meta("hop")
		var tw := r.create_tween()
		tw.tween_interval(delay + 0.05 * i / speed)
		tw.tween_callback(func() -> void: r.modulate.a = 1.0)
		tw.tween_method(func(t: float) -> void:
			r.position = start.lerp(goal, t) - Vector2(0.0, sin(t * PI) * hop)
			r.scale = Vector2.ONE * lerpf(0.4, 1.0, t), 0.0, 1.0, 0.45 / speed).set_ease(Tween.EASE_OUT)


func _picture(parent: Control, tex: Texture2D, rect: Rect2) -> void:
	var p := TextureRect.new()
	p.texture = tex
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_SCALE
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p.position = rect.position
	p.size = rect.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
