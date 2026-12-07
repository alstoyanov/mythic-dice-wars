class_name WorldPanel
extends PanelContainer
## The world of a war with ages or omens (docs/MECHANICS.md §4, §7), in a corner of the map. The age
## that rules (its emblem, name and rule) over the calendar: the ages as coloured stretches of rounds,
## the round now, the flood and the end. Under it this round's omen (its emblem, name and rule). Opened
## from the age's and the omen's chips in the top bar; a tap closes it (closed). tint(): the light the age and the omen cast
## over the land (RealmView.set_world_tint).

## Each age's colour on the calendar, and its light over the land.
const AGE_COLORS: Array[Color] = [Color(0.95, 0.78, 0.35), Color(0.62, 0.8, 0.98), Color(0.88, 0.56, 0.3),
	Color(0.78, 0.38, 0.38)]
const AGE_TINTS: Array[Color] = [Color(1.0, 0.96, 0.86), Color(0.9, 0.95, 1.0), Color(1.0, 0.91, 0.84),
	Color(0.84, 0.84, 0.92)]
## The light of the omens that change the sky.
const OMEN_TINTS := {"blood_moon": Color(1.0, 0.8, 0.78), "eclipse": Color(0.7, 0.7, 0.82),
	"bountiful_year": Color(1.0, 1.0, 0.9), "lean_year": Color(0.95, 0.92, 0.86)}

signal closed

var state: MatchState
var folded := false
var docked := false
var _emblems: Dictionary = {}  ## path -> Texture2D: loaded before drawing (a texture made during _draw shows white)

var _k := 1.0
var _box: VBoxContainer
var _age_row: HBoxContainer
var _age_icon: TextureRect
var _age_title: Label
var _age_rule: Label
var _age_next: Label
var _calendar: _Calendar
var _omen_row: HBoxContainer
var _omen_icon: TextureRect
var _omen_title: Label
var _omen_rule: Label


## The calendar: a strip of the war's rounds in the ages' colours (past ones bright, coming ones dim),
## the ages' emblems at their first rounds, the flood's and the end's, and a marker on the round now.
class _Calendar extends Control:
	var panel: WorldPanel

	func _draw() -> void:
		var st := panel.state
		var p := st.age_plan
		if p.is_empty():
			return
		var starts: Array = p["starts"]
		var last := int(p["last"])
		var rounds := int(p["end"])
		var k := panel._k
		var pad := 9.0 * k
		var icon := 18.0 * k
		var bar := Rect2(pad, icon + 4.0 * k, size.x - 2.0 * pad, 9.0 * k)
		var x_of := func(r: float) -> float: return bar.position.x + (r - 1.0) / rounds * bar.size.x
		for i in last + 1:
			var a := float(starts[i])
			var b := float(starts[i + 1]) if i < last else rounds + 1.0
			var x0: float = x_of.call(a)
			var x1: float = x_of.call(b)
			var on := st.age >= i
			draw_rect(Rect2(x0, bar.position.y, maxf(1.0, x1 - x0 - 1.5), bar.size.y), Color(AGE_COLORS[i], 1.0 if on else 0.35))
			_emblem(panel.age_art(i + 1), Vector2(x0 + icon * 0.5, icon * 0.5 + 1.0), icon, 1.0 if on else 0.55)
		if last >= Ages.TWINS:  # the flood, when the second age ends
			var xf: float = x_of.call(float(starts[Ages.TWINS]))
			draw_line(Vector2(xf, bar.position.y - 2.0), Vector2(xf, bar.end.y + 2.0), Color(0.55, 0.8, 1.0), 2.0 * k)
		if p.get("long_count", false):
			_emblem(panel.age_art(6), Vector2(bar.end.x, icon * 0.5 + 1.0), icon, 1.0)
		# the round now
		var xn: float = x_of.call(clampf(st.round_number + 0.5, 1.0, rounds + 1.0))
		var tip := Vector2(xn, bar.end.y + 1.0)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-5.0, 8.0) * k, tip + Vector2(5.0, 8.0) * k]), Color.WHITE)
		draw_line(Vector2(xn, bar.position.y - 2.0), Vector2(xn, bar.end.y), Color.WHITE, 2.0 * k)

	func _emblem(path: String, at: Vector2, side: float, alpha: float) -> void:
		var tex: Texture2D = panel._emblems.get(path)
		if tex != null:
			draw_texture_rect(tex, Rect2(at - Vector2(side, side) / 2.0, Vector2(side, side)), false, Color(1, 1, 1, alpha))


func _init(match_state: MatchState) -> void:
	state = match_state
	_k = UiTheme.ui_scale()
	mouse_filter = Control.MOUSE_FILTER_STOP
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.05, 0.04, 0.03, 0.78)
	box.border_color = Color(1, 1, 1, 0.14)
	box.set_border_width_all(1)
	box.set_corner_radius_all(int(8 * _k))
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		box.set_content_margin(side, 8.0 * _k)
	add_theme_stylebox_override("panel", box)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", int(4 * _k))
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	if state.age >= 0:
		_age_row = _row()
		_age_icon = _icon(_age_row)
		var text := _column(_age_row)
		_age_title = _label(text, "", 15, Color.WHITE)
		_age_rule = _label(text, "", 13, Color(1.0, 0.92, 0.7))
		_age_next = _label(text, "", 12, Color(1, 1, 1, 0.65))
		_calendar = _Calendar.new()
		_calendar.panel = self
		_calendar.custom_minimum_size = Vector2(0.0, 38.0 * _k)
		_calendar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_box.add_child(_calendar)
	if state.has_rule(Mechanics.OMENS):
		_omen_row = _row()
		_omen_icon = _icon(_omen_row)
		var text := _column(_omen_row)
		_omen_title = _label(text, "", 14, Color.WHITE)
		_omen_rule = _label(text, "", 13, Color(0.85, 0.92, 1.0))
	refresh()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Sound.play("toggle")
		closed.emit()
		accept_event()


## Shows the age and the omen as they are now.
func refresh() -> void:
	if state.age >= 0 and _emblems.is_empty():
		for n in range(1, 7):
			_emblems[age_art(n)] = _tex(age_art(n))
	custom_minimum_size.x = 0.0 if docked or folded else 300.0 * _k
	size_flags_horizontal = Control.SIZE_EXPAND_FILL if docked else Control.SIZE_SHRINK_BEGIN
	if _age_row != null:
		var a := maxi(0, state.age)
		_age_icon.texture = _tex(age_art(a + 1))
		_age_title.text = Ages.age_name(a, state.look)
		var rule := tr(Ages.RULES[a])
		_age_rule.text = rule[0].to_upper() + rule.substr(1)
		var next := state.next_age_round()
		var parts: Array[String] = []
		if next > 0:
			var left := next - state.round_number
			var what := Ages.flood_name(state.look) if a == Ages.WOOD else Ages.age_name(a + 1, state.look)
			parts.append(tr("%s in %d") % [what, left])
		var end := state.rounds_to_calendar_end()
		if end >= 0:
			parts.append(tr("the end in %d") % end)
		_age_next.text = tr("Round %d · %s") % [state.round_number, ", ".join(parts)] if not parts.is_empty() else tr("Round %d") % state.round_number
		_age_next.visible = not folded
		_age_title.visible = not folded
		_age_rule.visible = not folded
		_calendar.visible = not folded
		_calendar.queue_redraw()
		_age_row.tooltip_text = _calendar_tip()
	if _omen_row != null:
		var o := Omens.omen(state.omen)
		_omen_row.visible = not o.is_empty()
		if not o.is_empty():
			_omen_icon.texture = _tex("res://assets/omens/%s.png" % o["id"])
			_omen_title.text = tr("Omen: %s") % tr(o["name"])
			var omen_text := tr(str(o["text"]))
			_omen_rule.text = tr("A quiet sky: no omen this round") if o["id"] == "clear" else 				omen_text[0].to_upper() + omen_text.substr(1) + tr(" (this round)")
			_omen_title.visible = not folded
			_omen_rule.visible = not folded
			_omen_row.tooltip_text = tr("Every round the sky gives one rule to everyone. %s: %s.") % [tr(o["name"]), omen_text]
	tooltip_text = tr("Tap to close.")
	if not docked:
		reset_size()


## The light over the land: the age's, coloured by the omen's.
func tint() -> Color:
	var c := AGE_TINTS[state.age] if state.age >= 0 else Color.WHITE
	return c * OMEN_TINTS.get(state.omen, Color.WHITE)


## An age's emblem (docs/art_prompts/14): 1-4 the ages, 5 the flood, 6 the end, in the realm's names.
func age_art(n: int) -> String:
	return "res://assets/ages/%s/%d.png" % [state.look if Ages.NAMES.has(state.look) else "mayan", n]


## The whole calendar in words (the age row's tooltip).
func _calendar_tip() -> String:
	var p := state.age_plan
	var lines: Array[String] = [tr("The ages of the war (every player lives under the same age):")]
	var starts: Array = p["starts"]
	for i in int(p["last"]) + 1:
		var from := int(starts[i])
		lines.append("%s " % ("▶" if state.age == i else "·") + tr("%s (from round %d): %s") % [Ages.age_name(i, state.look), from, tr(Ages.RULES[i])])
		if i == Ages.WOOD and int(p["last"]) >= Ages.TWINS:
			lines.append("· " + tr("%s (round %d): every stack of %d or more dice loses %d") % [Ages.flood_name(state.look),
				int(starts[Ages.TWINS]), Ages.FLOOD_MIN, Ages.FLOOD_LOSS])
	if p.get("long_count", false):
		lines.append("· " + tr("%s (after round %d): the player with the most territories wins") % [Ages.end_name(state.look), int(p["end"])])
	return "\n".join(lines)


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(8 * _k))
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	_box.add_child(row)
	return row


func _column(row: HBoxContainer) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	return col


func _icon(row: HBoxContainer) -> TextureRect:
	var r := TextureRect.new()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2.ONE * 46.0 * _k
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(r)
	return r


func _label(parent: Control, text: String = "", font_size: int = 14, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", roundi(font_size * _k))
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


static func _tex(path: String) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else null
