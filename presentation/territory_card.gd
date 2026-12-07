class_name TerritoryCard
extends PanelContainer
## What stands on a territory, over the map's lower left corner while it is hovered or selected: its
## holder and dice, then one row per thing on it, each with its picture and what it does: its sacred
## ground and the site standing on it (or what may be built there), its hero or forged die, a ward. Hidden for a
## plain territory (the map itself stays clear of labels).

const PICTURE := 46.0
const WIDTH := 330.0

var viewer: int = -1  ## under fog of war, whose eyes (the dice of a territory they do not see are not shown)

var _k := 1.0
var _box: VBoxContainer


func _init() -> void:
	_k = UiTheme.ui_scale()
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0.05, 0.04, 0.03, 0.86)
	frame.border_color = Color(1, 1, 1, 0.16)
	frame.set_border_width_all(1)
	frame.set_corner_radius_all(int(8 * _k))
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		frame.set_content_margin(side, 8.0 * _k)
	add_theme_stylebox_override("panel", frame)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", int(6 * _k))
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)


## Describes territory `t` of `state` (-1, or nothing on it: hidden). `look`: the realm whose names and
## pictures are used.
func show_for(state: MatchState, t: int, look: String) -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var hidden := t >= 0 and state.fog and not state.can_see(viewer, t)
	var rows := _rows(state, t, look, hidden) if t >= 0 else []
	visible = not rows.is_empty()
	if not visible:
		return
	var holder := state.players[state.owners[t]]
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", int(6 * _k))
	_box.add_child(head)
	var swatch := ColorRect.new()
	swatch.color = Color(0.5, 0.5, 0.5) if hidden else Looks.player_color(holder.color_index)
	swatch.custom_minimum_size = Vector2.ONE * 12.0 * _k
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(swatch)
	var head_text := tr("Unseen land: its holder and dice are hidden") if hidden else 		tr("%s · %d dice (holds up to %d)") % [holder.name, state.dice[t], state.cap_of(t)]
	_label(head, head_text, 14, Color(1, 1, 1, 0.85))
	for r in rows:
		_row(r[0], r[1], r[2], r.size() > 3)
	custom_minimum_size.x = WIDTH * _k
	reset_size()
	_place.call_deferred()


## [picture, title, what it does] for each thing on territory `t`. `hidden` (under fog): only what stands
## there for all to see, its holy site.
static func _rows(state: MatchState, t: int, look: String, hidden := false) -> Array:
	var rows: Array = []
	var owner := state.owners[t]
	if state.sites.has(t):
		var kind: String = state.sites[t]
		var site := HolySites.site_name(kind, look)
		if state.built.has(t):
			var kind_name := Localization.t(HolySites.KIND_NAMES[kind])
			rows.append([site_art(look, kind), site if site.ends_with(kind_name) else "%s — %s" % [site, kind_name],
				"%s. %s" % [_cap(Localization.t(HolySites.RULES[kind])), Localization.t("It passes to whoever takes the land.") if HolySites.STANDING.has(kind) else Localization.t("Razed if the land is taken.")]])
		else:
			rows.append([site_art(look, kind), Localization.t("Sacred ground of %s") % site,
				Localization.t("Nothing stands here yet. Its holder may build the %s for %d favour: %s.") % [Localization.t(HolySites.KIND_NAMES[kind]),
				HolySites.BUILD_COST[kind], Localization.t(HolySites.RULES[kind])], true])
	if hidden:
		return rows
	var champ := state.champion_at(t)
	if champ == Forge.HERO:
		var p := state.players[owner]
		var next := ""
		if p.hero_level < Heroes.MAX_LEVEL:
			next = " " + Localization.t("Battles won: %d; level %d at %d.") % [p.hero_xp, p.hero_level + 1, Heroes.LEVEL_XP[p.hero_level - 1]]
		rows.append([RealmView.hero_token(p.pantheon), Localization.t("%s — level %d") % [Heroes.hero_name(p.pantheon), p.hero_level],
			Localization.t("%s %s leads this stack: +%d to its battles, attacking or defending.") % [Heroes.hero_name(p.pantheon),
			Localization.t(Heroes.hero(p.pantheon).get("title", "")), p.hero_level] + next])
	elif champ != "":
		rows.append([_tex(RealmView.forged_die_path(state.players[owner].pantheon, champ)), Localization.t(Forge.NAMES[champ]),
			_cap(Localization.t(Forge.TEXT[champ])) + "."])
	if state.wards.has(t) and state.wards[t]["player"] == owner:
		rows.append([Looks.icon("ward"), Localization.t("Warded"), Localization.t("+%d defence until %s's next turn.") % [state.wards[t]["bonus"],
			state.players[owner].name]])
	return rows


## One row; `empty`: a ground with nothing on it yet (its picture faded).
func _row(picture: Texture2D, title: String, text: String, empty := false) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(8 * _k))
	_box.add_child(row)
	var pic := TextureRect.new()
	pic.texture = picture
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2.ONE * PICTURE * _k
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if empty:
		pic.modulate = Color(1, 1, 1, 0.4)
	row.add_child(pic)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	_label(col, title, 15, Color(1.0, 0.9, 0.62))
	_label(col, text, 13, Color(1, 1, 1, 0.88))


func _label(parent: Control, text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", roundi(font_size * _k))
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


## In the lower left corner of the map.
func _place() -> void:
	reset_size()
	var room: Vector2 = (get_parent() as Control).size if get_parent() is Control else Vector2.ZERO
	position = Vector2(8.0, room.y - size.y - 8.0)


## A site's emblem in a realm (docs/art_prompts/11), or null.
static func site_art(look: String, kind: String) -> Texture2D:
	return _tex(HolySites.emblem_path(kind, look))


static func _tex(path: String) -> Texture2D:
	return load(path) as Texture2D if path != "" and ResourceLoader.exists(path) else null


static func _cap(text: String) -> String:
	return text.substr(0, 1).to_upper() + text.substr(1) if text != "" else text
