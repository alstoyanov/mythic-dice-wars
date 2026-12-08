extends Control
## The campaigns (docs/CAMPAIGNS.md §6): the eight as cards, the two pantheons' dice facing each other,
## the title and the progress, or a lock until the one before is won. An open card leads to its campaign.

const TILE := Vector2(230, 150)
const GAP := 10

var _flow: HFlowContainer
var _cards: Array[Button] = []


func _ready() -> void:
	Looks.realm_override = ""
	CampaignProgress.campaign = ""
	CampaignProgress.ensure_loaded()
	CloudSave.restored.connect(func() -> void: get_tree().reload_current_scene())  # another device's progress came in
	Ui.setup_screen(self)
	var col := Ui.centered_column(self, 10)
	Ui.title(col, "Campaigns")
	var note := Label.new()
	note.text = tr("Each campaign is fought in the enemy's realm. Win it, and the defeated pantheon takes up the journey.")
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.modulate = Color(1, 1, 1, 0.75)
	col.add_child(note)
	Ui.wrap_to_screen(note)
	Ui.on_resize(note, func() -> void: note.visible = not Ui.is_short())  # a phone held sideways: room for the cards
	_flow = HFlowContainer.new()
	_flow.alignment = FlowContainer.ALIGNMENT_CENTER
	_flow.add_theme_constant_override("h_separation", GAP)
	_flow.add_theme_constant_override("v_separation", GAP)
	_flow.size_flags_horizontal = Control.SIZE_SHRINK_CENTER  # not as wide as the note above: a third card would fit
	col.add_child(_flow)
	for c in CampaignCatalog.CAMPAIGNS:
		_flow.add_child(_card(c))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	var back := IconButton.new(IconButton.Icon.BACK, false, "Back")
	back.pressed.connect(go_back)
	row.add_child(back)
	Ui.on_resize(_flow, _layout)


func go_back() -> void:
	get_tree().change_scene_to_file("res://presentation/main_menu.tscn")


## Four cards to a row where they fit, and on a phone held sideways (narrower cards, two rows: four rows
## would not fit its height); else two (a phone held upright: smaller cards). 8 cards: never a short last row.
func _layout() -> void:
	var room := Ui.panel_content_width()
	var k := UiTheme.ui_scale()
	var w := TILE.x * k
	var columns := 4 if 4 * (w + GAP) - GAP <= room or Ui.is_sideways() else 2
	w = minf(w, (room - (columns - 1) * GAP) / columns)
	var h := w * TILE.y / TILE.x
	if Ui.is_short():
		h = minf(h, (Ui.usable_size().y - 170.0) / (8.0 / columns) - GAP)
	var s := minf(k, minf(w / TILE.x * 1.1, h / TILE.y * 1.25))  # the card's contents fit its width and height
	for b in _cards:
		b.custom_minimum_size = Vector2(w, h)
		var face := minf(h * 0.3, 52.0 * k)
		for die: TextureRect in b.get_meta("dice"):
			die.custom_minimum_size = Vector2(face, face)
		Ui.fit_font(b.get_meta("title"), roundi(17.0 * s), w - 24.0, 11)
		for l: Label in b.get_meta("small"):
			l.add_theme_font_size_override("font_size", maxi(10, roundi(13.0 * s)))
	_flow.custom_minimum_size.x = columns * (w + GAP) - GAP + 1.0  # exactly `columns` to a row (it is not stretched)


func _card(c: Dictionary) -> Button:
	var id: String = c["id"]
	var paid := Edition.is_campaign_locked(id)  # the full game unlocks it: the card opens the offer
	var open := CampaignProgress.is_open(id) and not paid
	var won := CampaignProgress.won_in(id)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not open and not paid
	b.tooltip_text = tr(c["title"]) if open or paid else tr("Win \"%s\" to open this campaign.") % tr(CampaignCatalog.CAMPAIGNS[CampaignCatalog.index_of(id) - 1]["title"])
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 12.0
	box.offset_right = -12.0
	box.offset_top = 10.0
	box.offset_bottom = -8.0
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	var dice_row := HBoxContainer.new()
	dice_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dice_row.add_theme_constant_override("separation", 8)
	dice_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(dice_row)
	var dice: Array[TextureRect] = []
	for side in ["player", "enemy"]:
		var die := TextureRect.new()
		die.texture = DiceArt.face(GodCatalog.pantheon(c[side])["dice"], 6 if side == "player" else 5)
		die.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		die.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		die.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		die.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dice.append(die)
		dice_row.add_child(die)
		if side == "player":
			var vs := Label.new()
			vs.text = "vs"
			vs.modulate = Color(1, 1, 1, 0.7)
			vs.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dice_row.add_child(vs)
	var title := _label(box, tr(c["title"]))
	title.add_theme_color_override("font_color", UiTheme.current_palette()["accent"])
	var who := _label(box, tr("%s against %s") % [tr(GodCatalog.pantheon(c["player"])["name"]), tr(GodCatalog.pantheon(c["enemy"])["name"])])
	var status := "Full game" if paid else "Locked"
	if open:
		status = "Won" if won >= CampaignCatalog.BATTLES else (tr("%d / %d battles") % [won, CampaignCatalog.BATTLES] if won > 0 else "New")
	var state := _label(box, status)
	state.modulate = Color(1, 1, 1, 0.75)
	b.set_meta("dice", dice)
	b.set_meta("title", title)
	b.set_meta("small", [who, state])
	_cards.append(b)
	Ui.hover_effect(b)
	if paid:
		UnlockOffer.lock(b)
		return b
	if not open:
		b.modulate = Color(0.55, 0.55, 0.55)
	b.pressed.connect(func() -> void:
		CampaignProgress.campaign = id
		CampaignProgress.battle = -1
		CampaignProgress.pending = ""
		get_tree().change_scene_to_file("res://presentation/campaign_screen.tscn"))
	return b


func _label(parent: Control, t: String) -> Label:
	var l := Label.new()
	l.text = tr(t)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(l)
	return l
