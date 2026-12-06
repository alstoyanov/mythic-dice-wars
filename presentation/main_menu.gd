extends Control


func _ready() -> void:
	Looks.realm_override = ""  # back from a campaign: the player's own realm again
	CampaignProgress.campaign = ""
	Ui.setup_screen(self)
	var col := Ui.centered_column(self, 14)
	Ui.title(col, "Mythic Dice Wars")
	var realm := Label.new()
	if GameSettings.gods_on():
		realm.text = "%s — %s and %s" % [GodCatalog.pantheon(GameSettings.pantheon)["realm"],
			GodCatalog.god(GameSettings.primary)["name"], GodCatalog.god(GameSettings.secondary)["name"]]
	else:
		realm.text = "%s — Classic wars, no gods" % GodCatalog.pantheon(GameSettings.pantheon)["realm"]
	realm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	realm.modulate = Color(1, 1, 1, 0.75)
	col.add_child(realm)
	var campaigns := Ui.button(col, "Campaigns", func() -> void: get_tree().change_scene_to_file("res://presentation/campaigns.tscn"))
	campaigns.tooltip_text = "Eight campaigns in a chain, from Greece to the Great Ocean, on designed boards."
	Ui.button(col, "New War", func() -> void: get_tree().change_scene_to_file("res://presentation/new_war.tscn"))
	var quick := Ui.button(col, "Quick War", func() -> void:
		GameSettings.online_match_id = ""
		get_tree().change_scene_to_file("res://presentation/game_screen.tscn"))
	quick.tooltip_text = "Straight into a war with your last choices."
	var wars := Ui.button(col, "Online Wars", func() -> void:
		get_tree().change_scene_to_file("res://presentation/online_lobby.tscn" if Online.is_logged_in() else "res://presentation/account.tscn"))
	wars.tooltip_text = "Wars of 2 to 6 players on the Mytholore server, with ratings and ranking points."
	var book := Ui.button(col, "Book of the Gods", func() -> void:
		GodBook.open(get_tree(), "res://presentation/main_menu.tscn"))
	book.tooltip_text = "Every pantheon and its gods: their powers and their stories."

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	col.add_child(row)
	_icon(row, IconButton.Icon.SETTINGS, "Settings",
		func() -> void: get_tree().change_scene_to_file("res://presentation/settings.tscn"))
	_icon(row, IconButton.Icon.HELP, "How to play",
		func() -> void: get_tree().change_scene_to_file("res://presentation/help.tscn"))
	_icon(row, IconButton.Icon.INFO, "Credits",
		func() -> void: get_tree().change_scene_to_file("res://presentation/credits.tscn"))
	if not (OS.has_feature("web") or OS.has_feature("mobile")):
		_icon(row, IconButton.Icon.QUIT, "Quit", func() -> void: get_tree().quit())


func _icon(row: Control, kind: IconButton.Icon, tip: String, on_press: Callable) -> void:
	var b := IconButton.new(kind, false, tip)
	b.pressed.connect(on_press)
	row.add_child(b)
