extends Node
## Opens every screen and saves a picture of each (needs a window, not --headless):
##   godot --path . res://tests/screenshots.tscn -- --out=<folder> [--size=1280x800] [--pantheon=norse] [--grid=hex] [--fog=on|off]
##     [--screens=new_war,god_book] (only these; a list without game_screen skips the war's pictures) [--players=8]
##     [--campaign=long_winter[:<battle 1-6>]] (the campaign screen shows it, opened in memory; the war is its battle)
##     [--rules=classic|gods|mythic|sites,heroes,...] (Classic: no gods; gods: Mythic without mechanics) [--map=small|medium|large|epic]
##     [--lang=de] (a code of Localization.LANGUAGES; not saved to the settings) [--edition=play] (the free part, locked)
##     [--scale=2.35] (everything that much larger, as AppWindow scales a phone: 2.35 for a 1080x1920 one)
## Also a smoke test: a script error on any screen shows in the output.

const SCREENS := ["splash", "main_menu", "new_war", "new_war_rules", "new_war_pantheon", "god_select", "god_book", "account", "settings", "help", "campaigns",
	"campaign_screen", "game_screen"]


var root: Window


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	# Stay alive while the screens replace each other: leave the current scene's place.
	root = get_tree().root
	get_parent().remove_child(self)
	root.add_child(self)
	get_tree().current_scene = null
	var out := "user://screenshots"
	var win_size := Vector2i(1280, 800)
	var scale := 1.0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.get_slice("=", 1)
		elif arg.begins_with("--size="):
			var parts := arg.get_slice("=", 1).split("x")
			win_size = Vector2i(int(parts[0]), int(parts[1]))
		elif arg.begins_with("--scale="):
			scale = float(arg.get_slice("=", 1))
		elif arg.begins_with("--grid="):
			GameSettings.ensure_loaded()
			GameSettings.grid = arg.get_slice("=", 1)
		elif arg.begins_with("--fog="):
			GameSettings.ensure_loaded()
			GameSettings.fog = arg.get_slice("=", 1) == "on"
		elif arg.begins_with("--players="):
			GameSettings.ensure_loaded()
			GameSettings.players = int(arg.get_slice("=", 1))
		elif arg.begins_with("--pantheon="):
			GameSettings.ensure_loaded()
			GameSettings.set_pantheon(arg.get_slice("=", 1))
		elif arg.begins_with("--rules="):
			GameSettings.ensure_loaded()
			var rules := arg.get_slice("=", 1)
			GameSettings.mode = "classic" if rules == "classic" else "mythic"
			GameSettings.mythic_rules = Array(Mechanics.available()) if rules == "mythic" 				else ([] if rules in ["classic", "gods"] else Array(rules.split(",")))
		elif arg.begins_with("--map="):
			GameSettings.ensure_loaded()
			GameSettings.map_size = arg.get_slice("=", 1)
		elif arg.begins_with("--lang="):
			GameSettings.ensure_loaded()
			GameSettings.language = arg.get_slice("=", 1)
			Localization.apply(GameSettings.language)
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.ensure_loaded()
	GameSettings.battle_hold = 1  # results shown for a moment, never waiting (except below)
	GameSettings.awakening = "start"  # both gods awake, so their bonuses show in the battles
	GameSettings.show_tips = false  # no pages over the war (and nothing saved to the settings); one is shown below
	get_window().min_size = Vector2i.ZERO  # phone sizes are smaller than a computer's window may be
	get_window().content_scale_factor = scale
	root.size = win_size
	DisplayServer.window_set_size(win_size)
	await get_tree().process_frame
	var suffix := "_%dx%d" % [win_size.x, win_size.y]
	var screens: Array = SCREENS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screens="):
			screens = Array(arg.get_slice("=", 1).split(","))
	var campaign := ""
	var battle := 0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--campaign="):
			var parts := arg.get_slice("=", 1).split(":")
			campaign = parts[0]
			battle = int(parts[1]) - 1 if parts.size() > 1 else 0
	if campaign != "":  # open it and its battle, in memory only: its opening counts as seen, so nothing is saved
		CampaignProgress.ensure_loaded()
		for c in CampaignCatalog.CAMPAIGNS.slice(0, CampaignCatalog.index_of(campaign)):
			CampaignProgress.won[c["id"]] = CampaignCatalog.BATTLES
		CampaignProgress.won[campaign] = maxi(CampaignProgress.won_in(campaign), battle)
		CampaignProgress.seen[campaign] = true
	for screen in screens:
		if screen == "campaign_screen" or (screen == "game_screen" and campaign != ""):
			CampaignProgress.campaign = campaign if campaign != "" else "long_winter"
			CampaignProgress.battle = battle
		get_tree().change_scene_to_file("res://presentation/%s.tscn" % screen)
		for i in 40:
			await get_tree().process_frame
		await get_tree().create_timer(0.6).timeout
		_save(out, screen + suffix)
		if screen == "main_menu" and Edition.is_limited():  # the offer of the full game (--edition=play)
			var offer := UnlockOffer.open(get_tree().current_scene)
			await get_tree().create_timer(0.8).timeout
			_save(out, "unlock_offer" + suffix)
			offer.close()
		if screen == "campaign_screen":  # a story page: the campaign's ending, with its picture
			get_tree().current_scene._show_ending()
			await get_tree().create_timer(0.6).timeout
			_save(out, "campaign_story" + suffix)
		if screen == "help":  # every page, its animation caught at a telling moment (--help_at=<seconds>)
			var help := get_tree().current_scene
			var at := 3.4
			for arg in OS.get_cmdline_user_args():
				if arg.begins_with("--help_at="):
					at = float(arg.get_slice("=", 1))
			for i in help._pages.size():
				help._show(i)
				help._stage._t = at
				await get_tree().create_timer(0.15).timeout
				_save(out, "help_%02d%s" % [i, suffix])
		if screen == "god_book":  # its other pages: a realm's gods, and the god with the longest story
			var book: GodBook = get_tree().current_scene
			book._show("gods")
			await get_tree().create_timer(0.6).timeout
			_save(out, "god_book_gods" + suffix)
			var longest := ""
			for g in GodCatalog.gods_of(book._pantheon, GodCatalog.PRIMARY) + GodCatalog.gods_of(book._pantheon, GodCatalog.SECONDARY):
				var lore := GodLore.god(g["id"])
				if longest == "" or str(lore.get("lore", "")).length() + str(lore.get("did_you_know", "")).length() \
						> str(GodLore.god(longest).get("lore", "")).length() + str(GodLore.god(longest).get("did_you_know", "")).length():
					longest = g["id"]
			book._god = longest
			book._show("god")
			await get_tree().create_timer(0.6).timeout
			_save(out, "god_book_god" + suffix)
		if screen == "game_screen":  # the players full-screen, and a rival's god opened from it
			var war := get_tree().current_scene
			war._show_players()
			await get_tree().create_timer(0.6).timeout
			_save(out, "game_players" + suffix)
			if war.state.players[1].secondary != "":  # (a Classic war has no gods)
				war.add_child(GodOverlay.new(war.state.players[1].secondary))
				await get_tree().create_timer(0.6).timeout
				_save(out, "game_god" + suffix)
				war.go_back()
			war.go_back()
			await get_tree().create_timer(0.3).timeout
	# A battle in progress and a later state of the war: play a few computer turns.
	var game := get_tree().current_scene
	if game != null and game.get("state") != null:
		var state: MatchState = game.state
		var view: RealmView = game._view
		var mine := state.territories_of(game.human)
		for t in mine:
			if state.can_attack_from(t):
				game._select(t)
				break
		await get_tree().create_timer(0.3).timeout
		_save(out, "game_selected" + suffix)
		view._zoom_at(view.size / 2.0, 2.2)
		await get_tree().create_timer(0.3).timeout
		_save(out, "game_zoomed" + suffix)
		view.reset_view()
		game._cancel()
		GameSettings.anim_speed = 0
		var waited := 0.0
		while (state.current != game.human or game._busy) and waited < 30.0 and not game._over:
			await get_tree().create_timer(0.25).timeout
			waited += 0.25
		var best := []
		var best_p := -1.0
		for t in state.territories_of(game.human):
			for nb in state.map.neighbors(t):
				if state.can_attack(t, nb) and DiceOdds.attack_chance(state, t, nb) > best_p:
					best_p = DiceOdds.attack_chance(state, t, nb)
					best = [t, nb]
		if not best.is_empty() and not game._over:
			game._on_territory_clicked(best[0])
			game._on_hovered(best[1])
			await get_tree().create_timer(0.3).timeout
			_save(out, "game_human_turn" + suffix)
			GameSettings.battle_hold = GameSettings.HOLDS.find(GameSettings.WAIT)  # this one waits for Continue
			game._on_territory_clicked(best[1])
			await get_tree().create_timer(0.75).timeout
			_save(out, "game_battle" + suffix)
			await get_tree().create_timer(2.8).timeout  # (the bonuses count in one by one)
			_save(out, "game_battle_end" + suffix)
			game._battle.accept()
			GameSettings.battle_hold = 1
		await get_tree().create_timer(2.0).timeout
		_save(out, "game_later" + suffix)
		# The mythic mechanics on the map: the player's hero up close, with its card.
		if not game._over and game._world != null:  # the age, the calendar and the omen, opened from their chips
			game._toggle_world()
			await get_tree().create_timer(0.3).timeout
			_save(out, "game_world" + suffix)
			game._toggle_world()
		if not game._over and state.age >= 0:  # a new age announced: its emblem and what it does
			game._show_banner(Ages.age_name(Ages.WOOD, state.look), 1.0, 2.0, game._age_art(2), "A new age for everyone: " + Ages.RULES[Ages.WOOD])
			await get_tree().create_timer(0.6).timeout
			_save(out, "game_banner" + suffix)
			await get_tree().create_timer(2.0).timeout
		if not game._over and state.hero_at(game.human) >= 0:
			view.focus(state.hero_at(game.human), 2.6)
			game._show_card(state.hero_at(game.human))
			await get_tree().create_timer(0.3).timeout
			_save(out, "game_hero" + suffix)
			view.reset_view()
		var ground := -1  # the player's own sacred ground, empty: its foundation and card; then built
		for t: int in state.sites:
			if state.owners[t] == game.human and not state.built.has(t):
				ground = t
		if not game._over and ground >= 0 and state.current == game.human:
			state.players[game.human].favor = maxi(state.players[game.human].favor, HolySites.BUILD_COST[state.sites[ground]])
			view.focus(ground, 2.4)
			view.selected = ground
			game._show_card(ground)
			game._update_hud()
			await get_tree().create_timer(0.3).timeout
			_save(out, "game_site" + suffix)
			game._build(ground)
			await get_tree().create_timer(0.7).timeout
			_save(out, "game_built" + suffix)
			await get_tree().create_timer(2.0).timeout
			view.selected = -1
			game._card.visible = false
			view.reset_view()
		# The map's effects: lightning, golden motes, dust and a ward, zoomed in on four territories.
		if not game._over:
			view._zoom_at(view.size / 2.0, 1.8)
			var some: Array = range(state.map.count())
			some.sort_custom(func(x: int, y: int) -> bool:
				return view.territory_screen_pos(x).distance_to(view.size / 2.0) < view.territory_screen_pos(y).distance_to(view.size / 2.0))
			state.wards[some[3]] = {"player": state.owners[some[3]], "bonus": 5}
			view.refresh()
			view.play_fx("lightning", some[0], 3.0, 80.0, 34.0)
			view.play_fx("motes", some[1], 3.0, 60.0, 18.0)
			view.play_fx("dust", some[2], 3.0, 60.0, 10.0)
			await get_tree().create_timer(0.5).timeout
			_save(out, "game_fx" + suffix)
			view.reset_view()
		# The mythic mechanics' pages: the rites, a forged die's choice, a tip.
		if not game._over and state.has_rule(Mechanics.RITES):
			game._show_rites()
			await get_tree().create_timer(0.6).timeout
			_save(out, "game_rites" + suffix)
			game.go_back()
		if not game._over and not state.rules.is_empty():
			var id: String = state.rules.keys()[0]
			game.add_child(TipOverlay.new(Mechanics.NAMES[id], Mechanics.TEXT[id]))
			await get_tree().create_timer(0.6).timeout
			_save(out, "game_tip" + suffix)
			game.go_back()
	get_tree().quit()


func _save(out: String, name: String) -> void:
	var img := root.get_texture().get_image()
	var path := "%s/%s.png" % [out, name]
	img.save_png(path)
	print("saved ", path)
