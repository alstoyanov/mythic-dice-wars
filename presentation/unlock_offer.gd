class_name UnlockOffer
extends ScreenOverlay
## The offer of the full game (the Play edition, see Edition and Store), a page over the screen it is
## opened from: what the purchase unlocks (the locked pantheons with their dice, the locked campaigns),
## the price on the Unlock button, Not now, and Restore purchase. Store does the buying; once the full
## game is owned the screen underneath is opened again, unlocked. Opened by tapping anything locked
## (lock() marks it), from the main menu's padlock, and at the end of the last free campaign.

const DIE := 54.0  ## a pantheon's die, times k()

var _note: Label
var _buy: Button


## Opens the offer over `host` (the current screen).
static func open(host: Node) -> UnlockOffer:
	var page := UnlockOffer.new()
	host.add_child(page)
	return page


## Marks a button as locked: dimmed, a padlock in its corner, and pressing it opens the offer instead
## (a New War tile leaves its group, so it is never chosen).
static func lock(b: Button) -> void:
	b.button_group = null
	b.toggle_mode = false
	b.button_pressed = false
	for c in b.get_children():
		if c is Control:
			(c as Control).modulate = Color(0.5, 0.5, 0.5)
	var pad := IconButton.glyph(IconButton.Icon.LOCK, 30.0)
	pad.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pad.offset_left = -34.0
	pad.offset_right = -4.0
	pad.offset_top = 4.0
	pad.offset_bottom = 34.0
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pad)
	b.tooltip_text = (b.tooltip_text + "\n" if b.tooltip_text != "" else "") + TranslationServer.translate("In the full game")
	b.pressed.connect(func() -> void: open(b.get_tree().current_scene))


func _ready() -> void:
	super._ready()
	Store.message.connect(_on_message)
	Store.price_known.connect(_on_price)
	Store.owned_changed.connect(_on_owned)


func _exit_tree() -> void:
	Store.message.disconnect(_on_message)
	Store.price_known.disconnect(_on_price)
	Store.owned_changed.disconnect(_on_owned)


func _build() -> void:
	var k := k()
	var width := minf(room(), 620.0 * k)
	var title := _line(tr("The Full Game"), 30.0, width)
	title.add_theme_font_override("font", UiTheme.title_font())
	title.add_theme_color_override("font_color", UiTheme.current_palette()["accent"])
	_line(tr("One purchase unlocks the whole game, for good:"), 16.0, width)

	var pantheons := GodCatalog.PANTHEONS.filter(func(p: Dictionary) -> bool: return Edition.is_pantheon_locked(p["id"]))
	if not pantheons.is_empty():
		_heading(tr("%d more pantheons to lead, with their gods") % pantheons.size())
		var flow := HFlowContainer.new()
		flow.alignment = FlowContainer.ALIGNMENT_CENTER
		flow.add_theme_constant_override("h_separation", roundi(10 * k))
		flow.add_theme_constant_override("v_separation", roundi(6 * k))
		flow.custom_minimum_size.x = width
		col.add_child(flow)
		for p: Dictionary in pantheons:
			var item := VBoxContainer.new()
			item.add_theme_constant_override("separation", 2)
			item.custom_minimum_size.x = roundf(92.0 * k)
			flow.add_child(item)
			var die := TextureRect.new()
			die.texture = DiceArt.face(p["dice"], 6)
			die.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			die.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			die.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			die.custom_minimum_size = Vector2.ONE * roundf(DIE * k)
			die.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			item.add_child(die)
			var name := Label.new()
			name.text = tr(p["name"])
			name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name.add_theme_font_size_override("font_size", roundi(14 * k))
			item.add_child(name)

	var campaigns := CampaignCatalog.CAMPAIGNS.filter(func(c: Dictionary) -> bool: return Edition.is_campaign_locked(c["id"]))
	if not campaigns.is_empty():
		_heading(tr("%d more campaigns, %d battles") % [campaigns.size(), campaigns.size() * CampaignCatalog.BATTLES])
		var titles: Array[String] = []
		for c: Dictionary in campaigns:
			titles.append(tr(c["title"]))
		_line(" · ".join(titles), 14.0, width).modulate = Color(1, 1, 1, 0.8)
	_line(tr("No ads, no subscriptions."), 14.0, width).modulate = Color(1, 1, 1, 0.65)

	_note = _line("", 15.0, width)
	_note.add_theme_color_override("font_color", UiTheme.current_palette()["accent"])
	_note.visible = false
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", roundi(16 * k))
	col.add_child(row)
	var later := Button.new()
	later.text = tr("Not now")
	later.add_theme_font_size_override("font_size", roundi(16 * k))
	later.custom_minimum_size = Vector2(130.0, 46.0) * k
	later.pressed.connect(close)
	Ui.hover_effect(later)
	row.add_child(later)
	_buy = Button.new()
	_buy.text = _buy_text()
	_buy.add_theme_color_override("font_color", UiTheme.current_palette()["accent"])
	_buy.add_theme_font_size_override("font_size", roundi(18 * k))
	_buy.custom_minimum_size = Vector2(210.0, 46.0) * k
	_buy.pressed.connect(func() -> void: Store.buy())
	Ui.hover_effect(_buy)
	row.add_child(_buy)
	var restore := LinkButton.new()
	restore.text = tr("Restore purchase")
	restore.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
	restore.modulate = Color(1, 1, 1, 0.7)
	restore.add_theme_font_size_override("font_size", roundi(14 * k))
	restore.pressed.connect(func() -> void: Store.restore())
	var holder := CenterContainer.new()
	holder.add_child(restore)
	col.add_child(holder)


func _line(text: String, font_size: float, width: float) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	l.add_theme_font_size_override("font_size", roundi(font_size * k()))
	col.add_child(l)
	return l


func _heading(text: String) -> void:
	var l := _line(text, 18.0, minf(room(), 620.0 * k()))
	l.add_theme_color_override("font_color", UiTheme.current_palette()["accent"])


func _buy_text() -> String:
	return tr("Unlock for %s") % Store.price_text()


func _on_message(text: String) -> void:
	if _note == null or not is_instance_valid(_note):
		return
	_note.text = text
	_note.visible = text != ""


func _on_price() -> void:
	if _buy != null and is_instance_valid(_buy):
		_buy.text = _buy_text()


func _on_owned() -> void:
	if Edition.full_game_owned() and is_inside_tree():
		get_tree().reload_current_scene.call_deferred()  # the screen again, unlocked
