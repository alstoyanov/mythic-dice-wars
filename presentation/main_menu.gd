extends Control
## The main menu: the title, the campaigns as a wide banner (the current campaign's painting), the three kinds
## of war side by side as cards with icons (New War, Quick War, Online War), and a row of small round buttons:
## Settings, the Book of the Gods, How to play, Credits, Quit (and first, in the Play edition before the full
## game is bought, a padlock that opens its offer: UnlockOffer). Fitted to the screen like New War (WarSetup.fit).
##
## The cards' icons are assets/ui/menu/<name>.png (docs/art_prompts/17_main_menu.md); until they are painted,
## HUD icons or a drawn glyph stand in (FALLBACK).

const CARD := Vector2(176, 168)  ## a kind of war's card at scale 1
const BANNER_HEIGHT := 150.0  ## the campaigns' banner at scale 1 (as wide as the three cards)
const GAP := 12.0
const MENU_ICONS := "res://assets/ui/menu/%s.png"
const FALLBACK := {"new_war": "res://assets/ui/icons/attack.png", "quick_war": "res://assets/ui/icons/smite.png",
	"campaign": ""}

var _col: VBoxContainer
var _subtitle: Label
var _banner: Button
var _cards: Array[Button] = []
var _wars: HBoxContainer
var _buttons: HBoxContainer  ## the small round buttons


func _ready() -> void:
	Looks.realm_override = ""  # back from a campaign: the player's own realm again
	CampaignProgress.campaign = ""
	Ui.setup_screen(self)
	_col = Ui.centered_column(self, 12)
	Ui.title(_col, "Mythic Dice Wars")
	_subtitle = Label.new()
	if GameSettings.gods_on():
		_subtitle.text = tr("%s — %s and %s") % [tr(GodCatalog.pantheon(GameSettings.pantheon)["realm"]),
			tr(GodCatalog.god(GameSettings.primary)["name"]), tr(GodCatalog.god(GameSettings.secondary)["name"])]
	else:
		_subtitle.text = tr("%s — Classic wars, no gods") % tr(GodCatalog.pantheon(GameSettings.pantheon)["realm"])
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.modulate = Color(1, 1, 1, 0.75)
	_col.add_child(_subtitle)

	var current := _current_campaign()
	var won := CampaignProgress.won_in(current["id"])
	var progress := tr("All eight campaigns won") if CampaignProgress.is_complete(current["id"]) \
		else tr("%s — battle %d of %d") % [tr(current["title"]), won + 1, CampaignCatalog.BATTLES]
	if Edition.is_campaign_locked(current["id"]):
		progress = tr("%s — in the full game") % tr(current["title"])
	_banner = _card(_banner_picture(current["id"]), "Campaigns", progress,
		"Eight campaigns in a chain, from Greece to the Great Ocean, on designed boards.",
		func() -> void: get_tree().change_scene_to_file("res://presentation/campaigns.tscn"))
	_col.add_child(_banner)

	_wars = HBoxContainer.new()
	_wars.alignment = BoxContainer.ALIGNMENT_CENTER
	_col.add_child(_wars)
	_cards.append(_card(_icon("new_war"), "New War", "Choose everything",
		"A war against the computer: choose the battlefield, the rules, your pantheon and gods.",
		func() -> void: get_tree().change_scene_to_file("res://presentation/new_war.tscn")))
	_cards.append(_card(_icon("quick_war"), "Quick War", _quick_text(),
		"Straight into a war with your last New War choices.", func() -> void:
			GameSettings.online_match_id = ""
			get_tree().change_scene_to_file("res://presentation/game_screen.tscn")))
	_cards.append(_card(_icon("online_war"), "Online War", "Ranked and with friends" if Online.is_logged_in() else "Sign in to play",
		"Wars of 2 to 6 players on the Mytholore server, with ratings and ranking points.", func() -> void:
			get_tree().change_scene_to_file("res://presentation/online_lobby.tscn" if Online.is_logged_in() else "res://presentation/account.tscn")))
	for c in _cards:
		_wars.add_child(c)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_col.add_child(row)
	_buttons = row
	if Edition.is_limited():
		_round(row, IconButton.Icon.LOCK, "Unlock the full game", func() -> void: UnlockOffer.open(self))
	_round(row, IconButton.Icon.SETTINGS, "Settings",
		func() -> void: get_tree().change_scene_to_file("res://presentation/settings.tscn"))
	_round(row, IconButton.Icon.BOOK, "Book of the Gods: every pantheon and its gods, their powers and their stories",
		func() -> void: GodBook.open(get_tree(), "res://presentation/main_menu.tscn"))
	_round(row, IconButton.Icon.HELP, "How to play",
		func() -> void: get_tree().change_scene_to_file("res://presentation/help.tscn"))
	_round(row, IconButton.Icon.INFO, "Credits",
		func() -> void: get_tree().change_scene_to_file("res://presentation/credits.tscn"))
	if not (OS.has_feature("web") or OS.has_feature("mobile")):
		_round(row, IconButton.Icon.QUIT, "Quit", func() -> void: get_tree().quit())
	Ui.on_resize(_wars, func() -> void: _fit.call_deferred())


## The campaign to go on with: the first open one not yet won, else the last.
static func _current_campaign() -> Dictionary:
	for c in CampaignCatalog.CAMPAIGNS:
		if CampaignProgress.is_open(c["id"]) and not CampaignProgress.is_complete(c["id"]):
			return c
	return CampaignCatalog.CAMPAIGNS[-1]


## "Mythic · 4 players · Medium"
static func _quick_text() -> String:
	var t := func(key: String) -> String: return TranslationServer.translate(key)
	return t.call("%s · %d players · %s") % [t.call("Mythic" if GameSettings.gods_on() else "Classic"), GameSettings.players,
		t.call(GameSettings.map_size.capitalize())]


## The campaign's painting, with the campaigns' icon at its left once painted.
func _banner_picture(campaign_id: String) -> Control:
	var path := "res://assets/campaigns/%s/map.jpg" % campaign_id
	var painting := WarPicture.new(WarPicture.Kind.PICTURE, 0, path)
	var icon_path := MENU_ICONS % "campaign"
	if ResourceLoader.exists(icon_path):
		var icon := TextureRect.new()
		icon.texture = load(icon_path)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.set_anchors_preset(Control.PRESET_LEFT_WIDE)
		icon.anchor_right = 0.28
		icon.offset_top = 6.0
		icon.offset_bottom = -6.0
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		painting.add_child(icon)
	return painting


## A kind of war's icon: its own (assets/ui/menu), else a stand-in.
func _icon(icon_name: String) -> Control:
	var path := MENU_ICONS % icon_name
	if not ResourceLoader.exists(path):
		path = FALLBACK.get(icon_name, "")
	if path != "" and ResourceLoader.exists(path):
		return WarPicture.new(WarPicture.Kind.PICTURE, 1, path)
	var g := IconButton.Glyph.new()  # the online globe, drawn
	g.kind = IconButton.Icon.ONLINE
	return g


## A card: the picture over the title and a line under it.
func _card(picture: Control, title_text: String, sub: String, tip: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tr(tip)
	b.pressed.connect(on_press)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(margin)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 0)
	margin.add_child(box)
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(picture)
	for t in [title_text, sub]:
		var l := Label.new()
		l.text = tr(t)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if t == sub:
			l.modulate = Color(1, 1, 1, 0.7)
		else:
			l.add_theme_color_override("font_color", UiTheme.current_palette()["accent"])
		box.add_child(l)
	b.set_meta("margin", margin)
	b.set_meta("labels", [box.get_child(1), box.get_child(2)])
	Ui.hover_effect(b)
	return b


func _fit() -> void:
	WarSetup.fit(_col, [1.25, 1.0], _arrange, 1.25)


## Everything at scale `s`; `tall` makes the cards taller (a phone held upright, where height is to spare).
func _arrange(tall: float, s: float) -> void:
	var gap := roundf(GAP * s)
	_wars.add_theme_constant_override("separation", int(gap))
	var card := (CARD * s * Vector2(1.0, tall)).round()
	for c in _cards:
		_size_card(c, card, s)
	_size_card(_banner, Vector2(card.x * 3.0 + gap * 2.0, roundf(BANNER_HEIGHT * s * tall)), s)
	_subtitle.visible = not Ui.is_short()
	_buttons.add_theme_constant_override("separation", 8 if Ui.is_narrow() else 22)
	var side := clampf(60.0 * s, 44.0, 60.0)
	for b in _buttons.get_children():
		(b as Control).custom_minimum_size = Vector2(side, side)


func _size_card(b: Button, size_now: Vector2, s: float) -> void:
	b.custom_minimum_size = size_now
	var m := int(clampf(11.0 * s, 7.0, 14.0))
	var margin: MarginContainer = b.get_meta("margin")
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, m)
	var labels: Array = b.get_meta("labels")
	for i in labels.size():
		var l: Label = labels[i]
		var fs := clampi(roundi((21.0 if i == 0 else 13.5) * s), 11 if i == 0 else 10, 26 if i == 0 else 16)
		var font := l.get_theme_font("font")
		while fs > 10 and font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size_now.x - 2.0 * m:
			fs -= 1
		l.add_theme_font_size_override("font_size", fs)


func _round(row: Control, kind: IconButton.Icon, tip: String, on_press: Callable) -> void:
	var b := IconButton.new(kind, false, tip)
	b.pressed.connect(on_press)
	row.add_child(b)
