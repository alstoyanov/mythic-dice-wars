class_name CampaignPages
extends RefCounted
## The pages shown over the campaign screen: a story page (the opening, a battle won, the ending) and the
## board of a battle with its starting lands.


## A page of the story: its picture (assets/campaigns/<id>/scene.jpg, else the two pantheons' dice facing
## each other), a title and the text, and Continue.
class Story extends ScreenOverlay:
	var campaign_id: String
	var heading: String
	var body: String

	func _init(id: String, title_text: String, text: String) -> void:
		super._init()
		campaign_id = id
		heading = title_text
		body = text

	func _build() -> void:
		var c := CampaignCatalog.campaign(campaign_id)
		GodView.title(col, heading, fit)
		var width := minf(room(), 680.0 * k())
		var path := "res://assets/campaigns/%s/scene.jpg" % campaign_id
		if ResourceLoader.exists(path):
			var pic := TextureRect.new()
			pic.texture = load(path)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			pic.custom_minimum_size = Vector2(width, width * 0.42)
			pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			col.add_child(pic)
		else:
			var row := HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			row.add_theme_constant_override("separation", 18)
			col.add_child(row)
			for side in ["player", "enemy"]:
				var die := TextureRect.new()
				die.texture = DiceArt.face(GodCatalog.pantheon(c[side])["dice"], 6)
				die.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				die.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				die.custom_minimum_size = Vector2.ONE * 64.0 * k()
				row.add_child(die)
		GodView.text(col, body, 17, k(), Color.WHITE, width, room())
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_child(row)
		var go := IconButton.new(IconButton.Icon.NEXT, true, "Continue")
		go.pressed.connect(close)
		row.add_child(go)


## A battle's board as the war will start (the starting lands and dice; the gods last chosen).
class Board extends ScreenOverlay:
	var campaign_id: String
	var battle: int
	var state: MatchState

	func _init(id: String, i: int, match_state: MatchState) -> void:
		super._init()
		campaign_id = id
		battle = i
		state = match_state

	func _build() -> void:
		GodView.title(col, tr(CampaignCatalog.battle(campaign_id, battle)["name"]), fit)
		var view := RealmView.new()
		view.interactive = false
		var screen := Ui.usable_size()
		var w := minf(room(), 900.0 * k())
		view.custom_minimum_size = Vector2(w, minf(w * 0.62, screen.y - 220.0 * k()))
		col.add_child(view)
		var enemy: String = CampaignCatalog.campaign(campaign_id)["enemy"]
		view.setup(state, Looks.TERRAIN.get(enemy, Looks.TERRAIN["greek"]), enemy)
		var note := tr("Your lands are red.") + " " + (tr("Each side starts in its own region.") if CampaignCatalog.battle_regions(battle)
			else tr("The lands are dealt again each time the battle starts."))
		GodView.text(col, note, 15, k(), Color(1, 1, 1, 0.75), w, room(), HORIZONTAL_ALIGNMENT_CENTER)
		back_row()
