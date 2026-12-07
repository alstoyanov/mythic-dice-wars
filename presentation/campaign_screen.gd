extends Control
## A campaign (docs/CAMPAIGNS.md §6), in the look of the enemy's realm: its map with the six battles, and
## the chosen battle's briefing (board, rivals, what is special, the story) with Start (on to the choice of
## gods, then the war). The story pages open over it: the opening the first time, a battle's outcome when
## the player returns from a victory, the ending after the last.

var _id: String
var _selected := 0
var _col: VBoxContainer
var _map: CampaignMap
var _brief: VBoxContainer
var _built_for := Vector2.ZERO


func _ready() -> void:
	CampaignProgress.ensure_loaded()
	_id = CampaignProgress.campaign
	if _id == "" or not CampaignProgress.is_playable(_id):
		get_tree().change_scene_to_file.call_deferred("res://presentation/campaigns.tscn")
		return
	var c := CampaignCatalog.campaign(_id)
	Looks.realm_override = c["enemy"]
	Ui.setup_screen(self)
	_selected = CampaignProgress.next_battle(_id)
	if CampaignProgress.pending == "" and CampaignProgress.battle >= 0 and CampaignProgress.is_battle_open(_id, CampaignProgress.battle):
		_selected = CampaignProgress.battle  # back from a defeat, or from the choice of gods
	_col = Ui.centered_column(self, 8)
	Ui.on_resize(_col, func() -> void:
		if Ui.usable_size() != _built_for:
			_build())
	_story_on_arrival.call_deferred()


## Back: to the list of campaigns (a phone's back gesture too, via AppWindow; it closes a page first).
func go_back() -> void:
	if ScreenOverlay.close_top(self) != null:
		return
	CampaignProgress.campaign = ""
	Looks.realm_override = ""
	get_tree().change_scene_to_file("res://presentation/campaigns.tscn")


func _build() -> void:
	_built_for = Ui.usable_size()
	for child in _col.get_children():
		_col.remove_child(child)
		child.queue_free()
	var c := CampaignCatalog.campaign(_id)
	var k := UiTheme.ui_scale()
	Ui.title(_col, tr(c["title"]))
	var sub := Label.new()
	sub.text = tr("%s against %s") % [tr(GodCatalog.pantheon(c["player"])["name"]), tr(GodCatalog.pantheon(c["enemy"])["name"])] \
		+ " · " + tr(GodCatalog.pantheon(c["enemy"])["realm"])
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.modulate = Color(1, 1, 1, 0.75)
	_col.add_child(sub)
	Ui.wrap_to_screen(sub)
	var room := Ui.panel_content_width()
	var narrow := Ui.is_narrow()
	var body := BoxContainer.new()
	body.vertical = narrow
	body.add_theme_constant_override("separation", 10 if narrow else 22)
	_col.add_child(body)
	_map = CampaignMap.new(_id)
	_map.selected = _selected
	var map_w := room if narrow else minf(room * 0.55, 640.0 * k)
	var map_h := map_w * 0.6
	if Ui.is_short():  # a phone held sideways: the map as tall as the screen allows
		map_h = minf(map_h, Ui.usable_size().y - 150.0)
		map_w = map_h / 0.6
	_map.custom_minimum_size = Vector2(map_w, map_h)
	_map.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_map.picked.connect(func(i: int) -> void:
		_selected = i
		_fill_brief())
	body.add_child(_map)
	_brief = VBoxContainer.new()
	_brief.add_theme_constant_override("separation", 5)
	_brief.custom_minimum_size.x = room if narrow else clampf(room - map_w - 22.0, 260.0, 460.0 * k)
	body.add_child(_brief)
	_fill_brief()

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	_col.add_child(row)
	var back := IconButton.new(IconButton.Icon.BACK, false, "Campaigns")
	back.pressed.connect(go_back)
	row.add_child(back)
	var story := IconButton.new(IconButton.Icon.BOOK, false, "The story so far")
	story.pressed.connect(_show_story_so_far)
	row.add_child(story)
	var start := IconButton.new(IconButton.Icon.PLAY, true, "Start: choose your gods")
	start.pressed.connect(_start)
	row.add_child(start)


## The chosen battle: its name, board, rivals, what is special about it and its story.
func _fill_brief() -> void:
	if _brief == null:
		return
	for child in _brief.get_children():
		_brief.remove_child(child)
		child.queue_free()
	_map.selected = _selected
	_map.queue_redraw()
	var b := CampaignCatalog.battle(_id, _selected)
	var k := UiTheme.ui_scale()
	var w := _brief.custom_minimum_size.x
	var accent: Color = UiTheme.current_palette()["accent"]
	var name_label := _text(tr("Battle %d · %s") % [_selected + 1, tr(b["name"])], 20, accent, w)
	name_label.add_theme_font_override("font", UiTheme.title_font())
	var size_name := CampaignCatalog.size_of(_id, _selected)
	var n: int = b["rivals"].size()
	var facts := tr("%s board (%d territories), %s") % [tr(size_name.capitalize()), MapGenerator.SIZES[size_name],
		tr("hexagons") if CampaignCatalog.battle_grid(_selected) == RealmMap.GRID_HEX else tr("squares")] + " · " \
		+ (tr("1 rival") if n == 1 else tr("%d rivals") % n) + " · " \
		+ tr(AiPlayer.LEVEL_NAMES[CampaignCatalog.rival_level(b, CampaignProgress.difficulty)])
	_text(facts, 14, Color(1, 1, 1, 0.8), w)
	# The rivals' portraits.
	var rivals := HBoxContainer.new()
	rivals.add_theme_constant_override("separation", 6)
	_brief.add_child(rivals)
	for r: Array in b["rivals"]:
		for god_id: String in r:
			var pic := TextureRect.new()
			var path := GodCatalog.portrait_path(god_id)
			pic.texture = load(path) if ResourceLoader.exists(path) else null
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			pic.custom_minimum_size = Vector2.ONE * minf(40.0 * k, (w - 5 * 6.0) / 6.0)
			pic.tooltip_text = "%s, %s" % [tr(GodCatalog.god(god_id)["name"]), tr(GodCatalog.god(god_id)["title"])]
			rivals.add_child(pic)
		if r != b["rivals"][-1]:
			rivals.add_child(VSeparator.new())
	var special: Array[String] = []
	var kinds := CampaignCatalog.obstacle_kinds(b)
	if not kinds.is_empty() and not CampaignStory.briefing(_id, _selected).contains("cannot be crossed"):
		var names := kinds.map(func(kind: String) -> String: return tr(OBSTACLE_NAMES[kind]))
		special.append(tr("%s cannot be crossed.") % _sentence(_join(names)))
	if CampaignCatalog.battle_regions(_selected):
		special.append(tr("Each side starts in its own region."))
	if CampaignCatalog.battle_fog(_selected):
		special.append(tr("Fog of war: you see only your lands and their neighbours."))
	_text(" ".join(special), 14, Color(0.85, 0.95, 1.0), w)
	# The mythic mechanics (docs/MECHANICS.md §12): those of this campaign and the ones before it.
	var rules := Mechanics.rules_for_campaign(_id)
	if not rules.is_empty():
		var fresh := Mechanics.introduced_by(_id)
		var line := tr("Rules: %s.") % _sentence(Mechanics.describe(rules))
		if fresh != "":
			line += " " + tr("New in this campaign: %s — %s") % [tr(Mechanics.NAMES[fresh]), tr(Mechanics.SUMMARY[fresh])]
		var ages: Dictionary = b.get("ages", {})
		if rules.has(Mechanics.AGES) and not ages.is_empty():
			var plan := Ages.plan(MapGenerator.SIZES[size_name], ages)
			var last := Ages.age_name(plan["last"], CampaignCatalog.campaign(_id)["enemy"])
			line += " " + (tr("Here the calendar runs only to %s.") % last if plan["long_count"] else
				tr("Here the calendar runs only to %s, and the war is won by conquest alone.") % last)
		_text(line, 14, Color(1.0, 0.92, 0.7), w)
	_text(tr(CampaignStory.briefing(_id, _selected)), 15, Color.WHITE, w)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_brief.add_child(row)
	var board := Button.new()
	board.text = tr("See the board")
	board.pressed.connect(_show_board)
	Ui.hover_effect(board)
	row.add_child(board)
	var level := OptionButton.new()
	for d in CampaignCatalog.DIFFICULTIES:
		level.add_item(tr("Difficulty: %s") % tr(d))
	level.selected = CampaignProgress.difficulty
	level.tooltip_text = tr("Easy: every rival one level weaker. Hard: one level stronger. For every campaign.")
	level.item_selected.connect(func(i: int) -> void:
		Sound.play("toggle")
		CampaignProgress.difficulty = i
		CampaignProgress.save()
		_fill_brief())
	row.add_child(level)


const OBSTACLE_NAMES := {"mountains": "mountains", "forest": "forests", "river": "rivers", "swamp": "swamps",
	"canyon": "canyons", "lava": "lava", "dunes": "dunes"}


static func _join(names: Array) -> String:
	if names.size() == 1:
		return names[0]
	return TranslationServer.translate("%s and %s") % [", ".join(names.slice(0, names.size() - 1)), names[-1]]


static func _sentence(t: String) -> String:
	return t.substr(0, 1).to_upper() + t.substr(1)


func _text(t: String, font_size: int, color: Color, width: float) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	l.add_theme_font_size_override("font_size", roundi(font_size * UiTheme.ui_scale()))
	if color != Color.WHITE:
		l.add_theme_color_override("font_color", color)
	_brief.add_child(l)
	return l


func _start() -> void:
	CampaignProgress.battle = _selected
	CampaignProgress.pending = ""
	get_tree().change_scene_to_file("res://presentation/god_select.tscn")


func _show_board() -> void:
	var gods := CampaignProgress.gods_for(CampaignCatalog.campaign(_id)["player"])
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var state := CampaignCatalog.create_match(_id, _selected, Ui.usable_size().x < Ui.usable_size().y, gods[0], gods[1],
		CampaignProgress.difficulty, rng)
	if state != null:
		_open(CampaignPages.Board.new(_id, _selected, state))


## The opening (first visit), or what a won battle led to (and the ending after the last).
func _story_on_arrival() -> void:
	var c := CampaignCatalog.campaign(_id)
	if CampaignProgress.pending == "victory" and CampaignProgress.battle >= 0:
		var i := CampaignProgress.battle
		CampaignProgress.pending = ""
		var page := _open(CampaignPages.Story.new(_id, tr(CampaignCatalog.battle(_id, i)["name"]), tr(CampaignStory.victory(_id, i))))
		if i == CampaignCatalog.BATTLES - 1:
			await page.closed
			_show_ending()
		return
	if not CampaignProgress.seen.get(_id, false):
		CampaignProgress.mark_seen(_id)
		_open(CampaignPages.Story.new(_id, tr(c["title"]), tr(CampaignStory.intro(_id))))


func _show_ending() -> void:
	var c := CampaignCatalog.campaign(_id)
	var text := tr(CampaignStory.outro(_id))
	var next := CampaignCatalog.index_of(_id) + 1
	var locked := next < CampaignCatalog.CAMPAIGNS.size() and Edition.is_campaign_locked(CampaignCatalog.CAMPAIGNS[next]["id"])
	if locked:
		text += "\n\n" + tr("The journey goes on in the full game: %s.") % tr(CampaignCatalog.CAMPAIGNS[next]["title"])
	elif next < CampaignCatalog.CAMPAIGNS.size():
		text += "\n\n" + tr("The next campaign is open: %s.") % tr(CampaignCatalog.CAMPAIGNS[next]["title"])
	else:
		text += "\n\n" + tr("Every campaign is won.")
	var page := _open(CampaignPages.Story.new(_id, tr(c["title"]), text))
	if locked:  # the last free campaign is won: the offer of the full game, once the story is read
		await page.closed
		if is_inside_tree():
			UnlockOffer.open(self)


## The story so far: the opening, every battle won, and the ending once it is won.
func _show_story_so_far() -> void:
	var c := CampaignCatalog.campaign(_id)
	var text := tr(CampaignStory.intro(_id))
	for i in CampaignProgress.won_in(_id):
		text += "\n\n%s. %s" % [tr(CampaignCatalog.battle(_id, i)["name"]), tr(CampaignStory.victory(_id, i))]
	if CampaignProgress.is_complete(_id):
		text += "\n\n" + tr(CampaignStory.outro(_id))
	_open(CampaignPages.Story.new(_id, tr(c["title"]), text))


func _open(page: ScreenOverlay) -> ScreenOverlay:
	add_child(page)
	return page
