extends Control
## A war: the map, the players, the battle dice and the turn buttons. Runs the turns: waits for the
## human's clicks, plays the computer players' turns, animates battles and reinforcements, and shows
## the end. The rules are MatchState's; this screen only asks and shows.
##
## Online (GameSettings.online_match_id set by the online lobby) the server runs the rules: an
## OnlineWar mirrors its state into `state`, the player's clicks become actions sent to it, and every
## action it announces (the player's own and the other players') is shown here one after another,
## with the same animations as a local war.
##
## A campaign battle (CampaignProgress.campaign set by the campaign screen): its designed board, rivals,
## starting lands and fog (CampaignCatalog.create_match); the result leads back to the campaign.
##
## The mythic mechanics (docs/MECHANICS.md), when the war has them: the age and the omen under the gods,
## the Rites, Forge and Hero buttons, the marks on the map, the banners of what happened, and a tip the
## first time a mechanic is met.

const EPIC_ZOOM := 1.8  ## how close the camera starts on an Epic realm (MECHANICS.md §11)

var state: MatchState
var human: int = -1  ## the human's player index in turn order (online: their seat)
var rng := RandomNumberGenerator.new()
var online: OnlineWar  ## the online war, or null for a local one

var _layout: GameLayout
var _view: RealmView
var _battle: BattlePanel
var _players: PlayerPanel
var _players_view: PlayersOverlay  ## the players full-screen, while open
var _end: EndOverlay
var _status: Label
var _gods_line: Label
var _clock: Label  ## online: the time left in the player's turn
var _banner: Label
var _banner_icon: TextureRect
var _end_turn: Button
var _miracle_buttons: Dictionary = {}  ## god id -> Button
var _busy := false
var _miracle := ""  ## the god whose miracle is being aimed, "" when none
var _forging := ""  ## the forged die being placed ("bronze", "fury"), "" when none
var _marching := false  ## the hero's march being aimed
var _mythic_line: Label  ## the age, the calendar, the omen, the hero (wars with mythic mechanics)
var _rites_button: Button
var _forge_button: Button
var _hero_button: Button
var _recenter: Button
var _epic := false  ## a realm larger than the screen shows: the camera follows the player
var _tips: Array[String] = []  ## mechanics still to explain, one page after another
var _over := false
var _pumping := false  ## online: showing the actions the server announced
var _waiting: Control  ## online: the panel shown until the war begins
var _wait_text: Label
var _clock_wait := 0.0


func _ready() -> void:
	if GameSettings.online_match_id == "" and CampaignProgress.campaign != "":
		Looks.realm_override = CampaignCatalog.campaign(CampaignProgress.campaign)["enemy"]  # fought in the enemy's realm
	Ui.setup_screen(self, false)
	rng.randomize()
	if GameSettings.online_match_id != "":
		_start_online(GameSettings.online_match_id)
		return
	_new_match()
	_build_ui()
	_view.viewer = human  # under fog of war the map and the player list show what the player sees
	_players.viewer = human
	_view.setup(state, Looks.current()["terrain"], Looks.current_id())
	_update_hud()
	if _epic:
		_start_camera.call_deferred()
	_begin_turn.call_deferred()


## An Epic realm: the map starts on the player's capital, zoomed in (Re-centre shows the whole island).
func _start_camera() -> void:
	await get_tree().process_frame
	await get_tree().process_frame  # (laid out)
	_view.focus(state.capital(human), EPIC_ZOOM)


func _new_match() -> void:
	var room := Ui.usable_size()
	if CampaignProgress.campaign != "":
		var c := CampaignCatalog.campaign(CampaignProgress.campaign)
		var gods := CampaignProgress.gods_for(c["player"])
		state = CampaignCatalog.create_match(c["id"], CampaignProgress.battle, room.x < room.y, gods[0], gods[1],
			CampaignProgress.difficulty, rng)
		if state != null:
			state.set_look(Looks.current_id())
			for p in state.players:
				if not p.is_ai:
					human = p.index
			return
		push_error("campaign board missing: %s %d" % [c["id"], CampaignProgress.battle + 1])
		CampaignProgress.campaign = ""
	var aspect := 0.85 if room.x < room.y else 1.7
	var realm := MapGenerator.generate(rng.randi(), MapGenerator.SIZES[GameSettings.map_size], aspect, GameSettings.grid)
	var defs: Array = [{"name": "You", "pantheon": GameSettings.pantheon, "primary": GameSettings.primary,
		"secondary": GameSettings.secondary, "is_ai": false}]
	# Opponents: other pantheons first, every god at most once.
	var pantheons: Array = []
	for p in GodCatalog.PANTHEONS:
		if p["id"] != GameSettings.pantheon:
			pantheons.append(p["id"])
	pantheons.shuffle()
	var used := {GameSettings.primary: true, GameSettings.secondary: true}
	for i in GameSettings.players - 1:
		var pan: String = pantheons[i % pantheons.size()] if i < pantheons.size() else GodCatalog.PANTHEONS[rng.randi_range(0, GodCatalog.PANTHEONS.size() - 1)]["id"]
		var prim := _pick_god(pan, GodCatalog.PRIMARY, used)
		var sec := _pick_god(pan, GodCatalog.SECONDARY, used)
		defs.append({"name": GodCatalog.god(prim)["name"], "pantheon": pan, "primary": prim, "secondary": sec,
			"is_ai": true, "ai_level": GameSettings.ai_level})
	state = MatchState.create(realm, defs, rng, GameSettings.awakening, GameSettings.head_start, PackedInt32Array(),
		GameSettings.war_rules(), GameSettings.fog)
	state.set_look(Looks.current_id())
	for p in state.players:
		if not p.is_ai:
			human = p.index


func _pick_god(pantheon: String, role: String, used: Dictionary) -> String:
	var options := GodCatalog.gods_of(pantheon, role).filter(func(g: Dictionary) -> bool: return not used.has(g["id"]))
	if options.is_empty():
		options = GodCatalog.gods_of(pantheon, role)
	var id: String = options[rng.randi_range(0, options.size() - 1)]["id"]
	used[id] = true
	return id


func _build_ui() -> void:
	var board := Control.new()
	board.clip_contents = true
	_view = RealmView.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	board.add_child(_view)
	_view.territory_clicked.connect(_on_territory_clicked)
	_view.cancelled.connect(_cancel)
	_view.hovered.connect(_on_hovered)


	_banner = Label.new()
	_banner.theme_type_variation = "TitleLabel"
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.offset_top = 10.0
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.modulate.a = 0.0
	board.add_child(_banner)
	_banner_icon = TextureRect.new()  # an age's or omen's emblem under the banner's text, when it has one
	_banner_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_banner_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_banner_icon.custom_minimum_size = Vector2(72, 72)
	_banner_icon.size = Vector2(72, 72)
	_banner_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_child(_banner_icon)

	_end = EndOverlay.new()
	board.add_child(_end)

	_players = PlayerPanel.new()
	_layout = GameLayout.new(board, _players, true)
	add_child(_layout)
	_status = _layout.add_text(17)
	_gods_line = _layout.add_text(13, 0.8)
	if not state.rules.is_empty():
		_mythic_line = _layout.add_text(13, 0.85)
	_epic = state.map.count() > MapGenerator.SIZES["large"]
	if online != null:
		_clock = _layout.add_text(13, 0.9)
	_battle = BattlePanel.new()  # over the whole screen, above the layout
	add_child(_battle)
	Looks.warm_towers(state.players.map(func(p: MatchState.PlayerState) -> String: return p.pantheon))
	var me := state.players[human]
	_gods_line.text = "%s — %s   ·   %s — %s" % [GodCatalog.god(me.primary)["name"], GodCatalog.god(me.primary)["boon_name"],
		GodCatalog.god(me.secondary)["name"], GodCatalog.god(me.secondary)["boon_name"]]

	for god_id in [me.primary, me.secondary]:
		if not GodCatalog.god(god_id).get("boon", {}).get("miracle", {}).is_empty():
			_add_miracle_button(god_id)
	if state.has_rule(Mechanics.RITES):
		_rites_button = _layout.add_button("Rites", _show_rites)
		_rites_button.tooltip_text = "The rites: permanent powers bought with favour"
	if state.has_rule(Mechanics.FORGE):
		_forge_button = _layout.add_button("Forge", _on_forge)
		_forge_button.tooltip_text = "Forge a champion die onto one of your stacks"
	if state.has_rule(Mechanics.HEROES):
		_hero_button = _layout.add_button("Hero", _on_march)
		var portrait := Heroes.portrait_path(me.pantheon)
		if ResourceLoader.exists(portrait):
			_hero_button.icon = load(portrait)
			_hero_button.expand_icon = true
			_hero_button.add_theme_constant_override("icon_max_width", 26)
		_hero_button.tooltip_text = "%s takes command of a neighbouring stack (once a turn)" % Heroes.hero_name(me.pantheon)
	# On a phone the player list does not fit beside the board: it opens full-screen instead.
	var players := _layout.add_button("Players", _show_players)
	players.tooltip_text = "Every player, their lands, dice and gods"
	Ui.on_resize(players, func() -> void: players.visible = not _layout.side_panel_shown())
	_players.god_pressed.connect(_show_god)
	_recenter = _layout.add_button("Re-centre", _on_recenter)
	_recenter.tooltip_text = "Zoom: mouse wheel or pinch. Pan: drag." + (" Switches between the whole island and your capital." if _epic else "")
	_layout.add_button("Leave", _leave)
	_end_turn = _layout.add_button("End turn", _on_end_turn)
	_icon(_end_turn, "end_turn")
	_end_turn.custom_minimum_size.x = 150


# --- Turns --------------------------------------------------------------------------------------

func _begin_turn() -> void:
	if _over:
		return
	_update_hud()
	if _check_end():
		return
	var p := state.players[state.current]
	if p.is_ai:
		_run_ai_turn()
	else:
		var left := state.attacks_left(human)
		_say(_head_start_note() + "Your turn. Choose one of your territories with 2 or more dice, then a neighbour to attack."
			+ (" (%d attacks this turn.)" % left if left >= 0 else ""))
		_offer_tips()


## On the player's first turn: where they stand in the turn order and the head start that makes up for it.
func _head_start_note() -> String:
	if state.round_number != 1:
		return ""
	var n := state.players.size()
	var given := 0
	for p in state.players:
		given += p.head_start
	if given == 0:
		return "You move %s of %d (classic order, no head start). " % [_ordinal(human + 1), n]
	if human == 0:
		return "You move first, so your rivals got a head start of extra dice. "
	return "You move %s of %d, so you got a head start of %d dice. " % [_ordinal(human + 1), n, state.players[human].head_start]


static func _ordinal(k: int) -> String:
	if k % 100 in [11, 12, 13]:
		return "%dth" % k
	return "%d%s" % [k, {1: "st", 2: "nd", 3: "rd"}.get(k % 10, "th")]


func _run_ai_turn() -> void:
	_busy = true
	_update_hud()
	var speed := maxf(GameSettings.animation_factor(), 2.0)
	var p := state.players[state.current]
	_say("%s is moving…" % p.name)
	await get_tree().create_timer(0.35 / speed).timeout
	var guard := 0
	while guard < 240 and not _over:
		guard += 1
		var action := AiPlayer.choose_action(state, rng)
		if action.is_empty():
			break
		match str(action["kind"]):
			"miracle":
				await _cast(action["god"], action["target"], speed)
			"rite":
				await _show_rite(state.buy_rite(action["rite"]), speed)
			"forge":
				await _show_forge(state.forge(action["die"], action["target"]), speed)
			"march":
				await _show_march(state.march(action["to"]), speed)
			"attack":
				await _attack(action["from"], action["to"], speed)
				if _check_end():
					_busy = false
					return
	await _finish_turn(speed)
	_busy = false
	_begin_turn()


func _attack(from: int, to: int, speed: float) -> void:
	# Under fog of war a battle is shown only if the player sees at least one of the two territories.
	var seen := _view.is_seen(from) or _view.is_seen(to)
	var result := state.attack(from, to, rng)
	await _show_battle(result, speed, seen)


## Shows a battle that has been fought (`state` is already after it): the battle screen for the
## player's own attacks (or every battle, if chosen in Settings), else the arrow on the map; then the
## outcome on the map.
func _show_battle(result: Dictionary, speed: float, seen: bool) -> void:
	var from: int = result["from"]
	var to: int = result["to"]
	if seen:
		_view.selected = from if _view.is_seen(from) else -1
		_view.arrow = Vector2i(from, to)
	_view.targets.clear()
	var involves_player: bool = result["attacker"] == human or result["defender"] == human
	if _epic and seen and involves_player and not _view.is_on_screen(to):
		_view.focus(to, -1.0)  # an attack on the player out of sight: the camera goes there
	if not seen:  # a battle somewhere in the fog: nothing to show
		pass
	elif result["attacker"] == human or GameSettings.show_ai_battles:
		await _battle.play(result, state, speed)
		var hold := GameSettings.result_hold()
		if hold != GameSettings.WAIT and not involves_player:
			hold /= speed  # battles between rivals follow the animation speed
		if hold == GameSettings.WAIT and involves_player:
			_say("Press Continue (or click anywhere, Enter or Space).")
		elif hold == GameSettings.WAIT:
			hold = GameSettings.HOLDS[0] / speed  # no waiting on battles between rivals
		await _battle.hold(hold)
		await _battle.hide_panel(speed)
	else:  # another player's attack: only the arrow on the map for a second, then the outcome
		await get_tree().create_timer(GameSettings.MAP_BATTLE).timeout
	_view.arrow = Vector2i(-1, -1)
	_view.selected = -1
	_view.refresh()
	if not seen:
		pass
	elif result["won"]:
		Sound.play("conquer")
		_view.play_fx("dust", to, 0.8 / speed, 60.0, 10.0)
		_view.flash(to, Color(1.0, 0.9, 0.5), 0.7 / speed)
	else:
		Sound.play("repelled")
		_view.play_fx("dust", from, 0.6 / speed, 40.0, 8.0)
		_view.flash(from, Color(0.1, 0.1, 0.1), 0.6 / speed)
		for t in result["gains"]:
			_view.float_text(t, "+%d" % result["gains"][t], Color(0.7, 1.0, 0.7))
	for t in result["losses"]:
		_view.float_text(t, "-%d" % result["losses"][t], Color(1.0, 0.55, 0.5))
		_view.play_fx("crumble", t, 0.6, 30.0, 12.0)
	_update_hud()
	if result["awakened"]:  # the gods are no secret, even in the fog
		var a := state.players[result["attacker"]]
		_view.play_fx("motes", to, 1.2, 80.0, 20.0)
		await _show_banner("%s awakens for %s!" % [GodCatalog.god(a.secondary)["name"], a.name], speed)
	await _show_events(result.get("events", []), seen or involves_player, to, speed)
	if result["eliminated"] >= 0:
		var fallen := state.players[result["eliminated"]]
		await _show_banner("%s has fallen" % fallen.name, speed)


## What a battle did to the mythic mechanics: a hero's level or fall, a forged die lost, a wonder or
## a holy site taken (`seen`: the player sees the battle).
func _show_events(events: Array, seen: bool, at: int, speed: float) -> void:
	for e: Dictionary in events:
		var who := state.players[int(e["player"])]
		match str(e["type"]):
			"hero_level":
				var t := state.hero_at(who.index)
				if seen and t >= 0:
					_view.float_text(t, "%s: level %d" % [Heroes.hero_name(who.pantheon), e["level"]], Color(1.0, 0.85, 0.4), 1.6)
					_view.play_fx("motes", t, 1.0, 60.0, 18.0)
			"hero_fell":
				if seen:
					await _show_banner("%s falls" % Heroes.hero_name(who.pantheon), speed)
			"forged_lost":
				if seen:
					_view.float_text(at, "%s destroyed" % Forge.NAMES[e["kind"]], Color(1.0, 0.6, 0.5), 1.4)
			"wonder_taken":
				if seen or who.index == human or int(e["from_player"]) == human:
					await _show_banner("%s takes %s" % [who.name, Wonders.wonder(e["pantheon"])["name"]], speed)
			"site_taken":
				if seen:
					_view.float_text(at, HolySites.site_name(e["kind"], state.look), Color(1.0, 0.9, 0.6), 1.6)


func _cast(god_id: String, target: int, speed: float) -> void:
	var caster := state.current
	var r := state.cast_miracle(god_id, target)
	await _show_cast(r, caster, speed)


## Shows a miracle that has been cast (`state` is already after it).
func _show_cast(r: Dictionary, caster: int, speed: float) -> void:
	var target: int = r["target"]
	Sound.play("miracle")
	var g := GodCatalog.god(r["god"])
	var colors := {"smite": Color(0.75, 0.85, 1.0), "bless": Color(0.6, 1.0, 0.6), "ward": Color(0.7, 0.9, 1.0)}
	_view.flash(target, colors[r["kind"]], 0.9 / speed)
	match r["kind"]:
		"smite":
			_view.play_fx("lightning", target, 0.7, 80.0, 34.0)
			_view.play_fx("dust", target, 0.8, 50.0, 8.0)
		"bless":
			_view.play_fx("motes", target, 1.0, 60.0, 18.0)
		"ward":
			_view.play_fx("ward_dome", target, 0.9, 46.0, 12.0)
	_view.refresh()
	var text: String = ("%+d" % r["change"]) if r["kind"] != "ward" else "Ward"
	_view.float_text(target, text, colors[r["kind"]])
	_say("%s calls on %s: %s." % [state.players[caster].name, g["name"], g["boon_name"]])
	_update_hud()
	await get_tree().create_timer(0.8 / speed).timeout


## An age's emblem (docs/art_prompts/14): 1-4 the ages, 5 the flood, 6 the end, of the realm's names.
func _age_art(n: int) -> String:
	return "res://assets/ages/%s/%d.png" % [state.look if Ages.NAMES.has(state.look) else "mayan", n]


## A rite bought (`state` is already after it).
func _show_rite(r: Dictionary, speed: float) -> void:
	var p := state.players[r["player"]]
	var rite := Rites.rite(r["rite"])
	Sound.play("miracle")
	_say("%s performs a rite: %s (%s)." % [p.name, rite["name"], rite["text"]])
	_update_hud()
	if r.get("awakened", false):
		await _show_banner("%s awakens for %s!" % [GodCatalog.god(p.secondary)["name"], p.name], speed)
	await get_tree().create_timer(0.7 / speed).timeout


## A forged die placed (`state` is already after it).
func _show_forge(r: Dictionary, speed: float) -> void:
	var t: int = r["target"]
	var p := state.players[r["player"]]
	if _view.is_seen(t):
		Sound.play("miracle")
		_view.flash(t, _forge_color(r["kind"]), 0.8 / speed)
		_view.play_fx("motes", t, 0.9, 50.0, 14.0)
		_view.float_text(t, Forge.NAMES[r["kind"]], _forge_color(r["kind"]), 1.3)
	_say("%s forges a %s." % [p.name, Forge.NAMES[r["kind"]].to_lower()])
	_view.refresh()
	_update_hud()
	await get_tree().create_timer(0.6 / speed).timeout


static func _forge_color(kind: String) -> Color:
	return RealmView.CHAMPION_COLORS.get(kind, Color.WHITE).lightened(0.2)


## A hero's march (`state` is already after it).
func _show_march(r: Dictionary, speed: float) -> void:
	var to: int = r["to"]
	var p := state.players[r["player"]]
	if _view.is_seen(to):
		Sound.play("select")
		if _view.is_seen(r["from"]):
			_view.arrow = Vector2i(r["from"], to)
		_view.flash(to, Color(1.0, 0.85, 0.4), 0.6 / speed)
		_view.float_text(to, Heroes.hero_name(p.pantheon), Color(1.0, 0.85, 0.4), 1.1)
	_view.refresh()
	await get_tree().create_timer(0.45 / speed).timeout
	_view.arrow = Vector2i(-1, -1)
	_view.queue_redraw()


func _finish_turn(speed: float) -> void:
	var r := state.end_turn(rng)
	await _show_end_turn(r, speed)


## Shows the end of a turn (`state` is already after it): tribute and reinforcements.
func _show_end_turn(r: Dictionary, speed: float) -> void:
	for t in r["tribute"]:
		_view.float_text(t, "-%d tribute" % r["tribute"][t], Color(1.0, 0.55, 0.5))
		_view.play_fx("crumble", t, 0.6, 30.0, 12.0)
	for t in r["placed"]:
		_view.float_text(t, "+%d" % r["placed"][t], Color(0.75, 1.0, 0.7), 1.0)
	if not r["placed"].is_empty() and (r["player"] == human or not state.fog):
		Sound.play("reinforce")
	var back: int = r.get("hero_returned", -1)
	if back >= 0 and _view.is_seen(back):
		_view.float_text(back, "%s returns" % Heroes.hero_name(state.players[r["player"]].pantheon), Color(1.0, 0.85, 0.4), 1.6)
	_view.refresh()
	await get_tree().create_timer(0.6 / speed).timeout
	for e: Dictionary in r.get("events", []):
		match str(e["type"]):
			"age":
				for p in e["poured"]:
					for t in e["poured"][p]:
						if _view.is_seen(t):
							_view.float_text(t, "+%d" % e["poured"][p][t], Color(0.75, 1.0, 0.7), 1.0)
				_view.refresh()
				_say("%s: %s." % [Ages.age_name(e["age"], state.look), Ages.RULES[e["age"]]])
				await _show_banner(Ages.age_name(e["age"], state.look), speed, 1.8, _age_art(int(e["age"]) + 1))
			"flood":
				for t in e["losses"]:
					if _view.is_seen(t):
						_view.float_text(t, "-%d" % e["losses"][t], Color(0.55, 0.75, 1.0), 1.4)
						_view.play_fx("crumble", t, 0.6, 30.0, 12.0)
				_view.refresh()
				_say("%s: every stack of %d dice or more loses %d." % [Ages.flood_name(state.look), Ages.FLOOD_MIN, Ages.FLOOD_LOSS])
				await _show_banner(Ages.flood_name(state.look), speed, 1.8, _age_art(5))
			"omen":
				var o := Omens.omen(e["omen"])
				_update_hud()
				await _show_banner("%s: %s" % [o["name"], o["text"]], speed, 1.0, "res://assets/omens/%s.png" % o["id"])
			"calendar_end":
				await _show_banner(Ages.end_name(state.look), speed, 1.8, _age_art(6))
	if not r.get("events", []).is_empty():
		_update_hud()


func _check_end() -> bool:
	if online != null:
		return _over  # an online war ends when the server says so (_online_end)
	if _over:
		return true
	var w := state.winner()
	var human_out := state.players[human].eliminated
	if w < 0 and not human_out:
		return false
	_over = true
	_busy = true
	_view.interactive = false
	for b in _layout.buttons.get_children():
		b.queue_free()
	if CampaignProgress.campaign != "":
		_campaign_end(w == human)
		return true
	_layout.add_button("New war", func() -> void: get_tree().change_scene_to_file("res://presentation/game_screen.tscn"))
	_layout.add_button("Main menu", _leave)
	var calendar := state.decided_winner >= 0
	if w == human:
		Sound.play_later("win", 0.4)
		if calendar:
			_end.play_win("Victory!", "%s: you hold the most land." % Ages.end_name(state.look))
			_say("The calendar ended after %d rounds with you ahead." % (state.round_number - 1))
		else:
			_end.play_win("Victory!", "The realm kneels before %s." % GodCatalog.god(state.players[human].primary)["name"])
			_say("You conquered the realm in %d rounds." % state.round_number)
	else:
		Sound.play_later("lose", 0.4)
		var by := state.players[w].name if w >= 0 else "your rivals"
		if calendar and not human_out:
			_end.play_lose("Defeat", "%s crowns %s, who holds the most land." % [Ages.end_name(state.look), by])
			_say("The calendar ended with %s ahead." % by)
		else:
			_end.play_lose("Defeat", "Your pantheon has fallen to %s." % by)
			_say("Your last territory has fallen.")
	return true


## The end of a campaign battle: a victory is recorded and leads back to the campaign (which tells what
## followed); a defeat offers the same battle again (a new deal on the same board).
func _campaign_end(won: bool) -> void:
	var b := CampaignCatalog.battle(CampaignProgress.campaign, CampaignProgress.battle)
	if won:
		CampaignProgress.record_victory()
		Sound.play_later("win", 0.4)
		_end.play_win("Victory!", b["name"])
		if state.decided_winner >= 0:
			_say("%s: you held the most land, and %s is won." % [Ages.end_name(state.look), b["name"]])
		else:
			_say("You won %s in %d rounds." % [b["name"], state.round_number])
		var go := _layout.add_button("Continue", _to_campaign)
		go.custom_minimum_size.x = 150
	else:
		Sound.play_later("lose", 0.4)
		_end.play_lose("Defeat", b["name"])
		if state.decided_winner >= 0 and not state.players[human].eliminated:
			_say("%s crowned %s. The board stays the same; the lands and dice are dealt again." % [
				Ages.end_name(state.look), state.players[state.decided_winner].name])
		else:
			_say("Your last territory has fallen. The board stays the same; the lands and dice are dealt again.")
		_layout.add_button("Try again", func() -> void: get_tree().change_scene_to_file("res://presentation/game_screen.tscn"))
		_layout.add_button("Campaign", _to_campaign)


func _to_campaign() -> void:
	get_tree().change_scene_to_file("res://presentation/campaign_screen.tscn")


# --- Human input --------------------------------------------------------------------------------

func _human_turn() -> bool:
	if online != null:
		return not _busy and not _over and not _pumping and online.can_act()
	return not _busy and not _over and state.current == human


func _on_territory_clicked(t: int) -> void:
	if not _human_turn():
		return
	if _forging != "" or _marching:
		if t < 0:
			_cancel()
			return
		var why := state.forge_block_reason(_forging, t) if _forging != "" else state.march_block_reason(t)
		if why != "":
			_say(why)
			return
		var kind := _forging
		_cancel()
		_busy = true
		if kind != "":
			await _show_forge(state.forge(kind, t), GameSettings.animation_factor())
		else:
			await _show_march(state.march(t), GameSettings.animation_factor())
		_busy = false
		_update_hud()
		_say(_turn_hint())
		return
	if _miracle != "":
		if t < 0:
			_cancel()
			return
		var reason := state.miracle_block_reason(_miracle, t)
		if reason != "":
			_say(reason)
			return
		var god_id := _miracle
		_miracle = ""
		_view.targets.clear()
		if online != null:
			online.cast(god_id, t)
			_update_hud()
			return
		_busy = true
		await _cast(god_id, t, GameSettings.animation_factor())
		_busy = false
		_update_hud()
		_say("Your turn.")
		return
	if t < 0:
		_cancel()
		return
	var sel := _view.selected
	if state.owners[t] == human:
		if t == sel:
			_cancel()
		elif state.dice[t] < 2:
			_say("A territory needs at least 2 dice to attack.")
		elif not state.can_attack_from(t):
			_say(_why_not_from(t))
		else:
			_select(t)
		return
	if sel < 0:
		_say("First choose one of your territories to attack from.")
		return
	var reason := state.attack_block_reason(sel, t)
	if reason != "":
		_say(reason)
		return
	if online != null:  # the server fights the battle; it comes back as an announced action
		_view.arrow = Vector2i(sel, t)
		_view.targets.clear()
		_view.queue_redraw()
		online.attack(sel, t)
		_update_hud()
		return
	_busy = true
	await _attack(sel, t, GameSettings.animation_factor())
	_busy = false
	_update_hud()
	if not _check_end():
		_say(_turn_hint())


## Why no attack can start from territory `t` (it has 2+ dice): the first rule that stops it.
func _why_not_from(t: int) -> String:
	for nb in state.targets_from(t):
		if state.owners[nb] != human:
			return state.attack_block_reason(t, nb)
	return "All its neighbours are already yours."


## What to do now, on the human's turn: attack (and how many attacks are left), or end the turn.
func _turn_hint() -> String:
	var left := state.attacks_left(human)
	if left == 0:
		return "%s: no attacks left this turn. End your turn." % state._limit_name(human)
	var can_any := false
	for t in state.territories_of(human):
		if state.can_attack_from(t):
			can_any = true
			break
	if not can_any:
		return "No attack is possible now. End your turn."
	if left > 0:
		return "Attack again (%d left this turn), or end your turn." % left
	return "Attack again, or end your turn."


func _select(t: int) -> void:
	Sound.play("select")
	_view.selected = t
	_view.targets.clear()
	for nb in state.targets_from(t):
		if state.can_attack(t, nb):
			_view.targets.append(nb)
	_view.target_color = Color(1.0, 0.5, 0.35)
	_view.queue_redraw()
	var left := state.attacks_left(human)
	_say("Attack a highlighted neighbour (or choose another territory)."
		+ (" %d attacks left this turn." % left if left >= 0 else ""))


func _cancel() -> void:
	if _view == null:
		return
	_view.selected = -1
	_view.targets.clear()
	_view.aura.clear()
	_miracle = ""
	_forging = ""
	_marching = false
	_view.queue_redraw()


func _on_hovered(t: int) -> void:
	if not _human_turn() or t < 0:
		return
	if not _view.is_seen(t):
		_say("Hidden by the fog of war: you see only your own land and its neighbours.")
		return
	if _view.selected < 0 or _miracle != "" or _forging != "" or _marching:
		_show_aura(t if _view.selected < 0 and _miracle == "" and _forging == "" and not _marching else -1)
		var info := _place_info(t) if _view.selected < 0 and _miracle == "" and _forging == "" and not _marching else ""
		if info != "":
			_say(info)
		return
	if _view.targets.has(t):
		var chance := DiceOdds.attack_chance(state, _view.selected, t)
		var percent := ">99%" if chance > 0.995 else ("<1%" if chance < 0.005 else "%d%%" % roundi(chance * 100.0))
		var text := "%d dice against %d — %s chance to win." % [state.dice[_view.selected], state.dice[t], percent]
		# What the gods add to this fight, both sides.
		var mods := state.attack_modifiers(_view.selected, t)
		var parts: Array[String] = []
		for m in mods["attack"]:
			parts.append("you %+d %s" % [m[1], m[0]])
		for m in mods["defense"]:
			parts.append("they %+d %s" % [m[1], m[0]])
		if not parts.is_empty():
			text += "  (" + "; ".join(parts) + ")"
		_say(text)


## What stands on territory `t`, said on hover: its holy site, wonder and champion die ("" if none).
func _place_info(t: int) -> String:
	var parts: Array[String] = []
	if state.sites.has(t):
		var kind: String = state.sites[t]
		parts.append("%s (%s): %s." % [HolySites.site_name(kind, state.look), HolySites.KIND_NAMES[kind], HolySites.RULES[kind]])
	if state.wonders.has(t):
		var w := Wonders.wonder(state.wonders[t])
		parts.append("%s, a wonder: %s for its holder; +%d defence here." % [w["name"], w["text"], Wonders.DEFENSE])
	var champ := state.champion_at(t)
	if champ == Forge.HERO:
		var p := state.players[state.owners[t]]
		parts.append("%s %s, level %d: +%d in this stack's battles." % [Heroes.hero_name(p.pantheon),
			Heroes.hero(p.pantheon).get("title", ""), p.hero_level, p.hero_level])
	elif champ != "":
		parts.append("%s: %s." % [Forge.NAMES[champ], Forge.TEXT[champ]])
	return "  ".join(parts)


## Tints the lands a hovered Forge or Sanctuary serves (its territory and its holder's next to it).
func _show_aura(t: int) -> void:
	var was := _view.aura.size()
	_view.aura.clear()
	if t >= 0 and state.sites.get(t, "") in [HolySites.FORGE, HolySites.SANCTUARY]:
		var kind: String = state.sites[t]
		for x in state.owners.size():
			if state.owners[x] == state.owners[t] and (x == t or state.map.are_adjacent(x, t)) and state.in_aura(x, kind):
				_view.aura.append(x)
	if was > 0 or not _view.aura.is_empty():
		_view.queue_redraw()


func _on_miracle(god_id: String) -> void:
	if not _human_turn():
		return
	var reason := state.miracle_block_reason(god_id)
	if reason != "":
		_say(reason)
		return
	_cancel()
	_miracle = god_id
	var kind: String = state.miracle_of(god_id)["kind"]
	for t in state.owners.size():
		if state.miracle_block_reason(god_id, t) == "":
			_view.targets.append(t)
	_view.target_color = Color(0.6, 0.85, 1.0)
	_view.queue_redraw()
	_say("Choose an enemy territory to strike." if kind == "smite" else "Choose one of your territories.")


## The rites' tree over the war (a rite bought there is bought at once).
func _show_rites() -> void:
	var page := RitesOverlay.new(state, human, _human_turn())
	add_child(page)
	page.chosen.connect(func(id: String) -> void:
		if not _human_turn() or state.rite_block_reason(id) != "":
			return
		_cancel()
		_busy = true
		await _show_rite(state.buy_rite(id), GameSettings.animation_factor())
		_busy = false
		_update_hud()
		_say(_turn_hint()))


## Forge: choose the die, then the stack it goes on.
func _on_forge() -> void:
	if not _human_turn():
		return
	var reason := state.forge_block_reason(Forge.BRONZE)
	if reason != "":
		_say(reason)
		return
	_cancel()
	var cost := state.forge_cost(human)
	var page := ChoiceOverlay.new("Forge a die", "A champion die replaces one die of a stack and is rolled in its place. It costs %d favour (you have %d)%s." % [
			cost, state.players[human].favor, "" if cost == Forge.COST else ", less while you hold a Forge"],
		[{"label": Forge.NAMES[Forge.BRONZE], "text": Forge.TEXT[Forge.BRONZE]},
		{"label": Forge.NAMES[Forge.FURY], "text": Forge.TEXT[Forge.FURY]}])
	add_child(page)
	page.chosen.connect(func(i: int) -> void:
		if not _human_turn():
			return
		_forging = [Forge.BRONZE, Forge.FURY][i]
		for t in state.owners.size():
			if state.forge_block_reason(_forging, t) == "":
				_view.targets.append(t)
		_view.target_color = RealmView.CHAMPION_COLORS[_forging]
		_view.queue_redraw()
		_say("Choose one of your stacks for the %s." % Forge.NAMES[_forging].to_lower()))


## The hero's march: choose a neighbouring stack of the player's.
func _on_march() -> void:
	if not _human_turn():
		return
	var reason := state.march_block_reason()
	if reason != "":
		_say(reason)
		return
	_cancel()
	_marching = true
	for t in state.map.neighbors(state.hero_at(human)):
		if state.march_block_reason(t) == "":
			_view.targets.append(t)
	if _view.targets.is_empty():
		_marching = false
		_say("No stack of yours next to your hero is free.")
		return
	_view.target_color = Color(1.0, 0.85, 0.4)
	_view.selected = state.hero_at(human)
	_view.queue_redraw()
	_say("Choose a stack next to %s to take command of." % Heroes.hero_name(state.players[human].pantheon))


## Re-centre: the whole island; on an Epic realm, between the whole island and the player's capital.
func _on_recenter() -> void:
	if _epic and not _view.is_zoomed() and not state.players[human].eliminated:
		_view.focus(state.capital(human), EPIC_ZOOM)
	else:
		_view.reset_view()


## A miracle's button (a god's or a rite's), in front of the other buttons.
func _add_miracle_button(id: String) -> void:
	var m := state.miracle_of(id)
	var b := _layout.add_button(_miracle_label(id), _on_miracle.bind(id))
	_icon(b, {"smite": "smite", "bless": "bless", "ward": "ward"}[m["kind"]])
	b.tooltip_text = Rites.rite(id.trim_prefix(Rites.MIRACLE_PREFIX))["text"] if id.begins_with(Rites.MIRACLE_PREFIX) \
		else GodCatalog.god(id)["boon_text"]
	_layout.buttons.move_child(b, _miracle_buttons.size())
	_miracle_buttons[id] = b


func _miracle_label(id: String) -> String:
	if id.begins_with(Rites.MIRACLE_PREFIX):
		return Rites.rite(id.trim_prefix(Rites.MIRACLE_PREFIX))["name"]
	return GodCatalog.god(id)["boon_name"]


## The mechanics this war has that the player has not met yet, one page each (Settings: tips).
func _offer_tips() -> void:
	if not GameSettings.show_tips or online != null:
		return
	for id in Mechanics.ALL:
		if state.has_rule(id) and not GameSettings.seen_tips.has(id) and not _tips.has(id):
			_tips.append(id)
	if _epic and not GameSettings.seen_tips.has("epic") and not _tips.has("epic"):
		_tips.append("epic")
	_next_tip()


func _next_tip() -> void:
	if _tips.is_empty() or not GameSettings.show_tips:
		_tips.clear()
		return
	var id: String = _tips.pop_front()
	GameSettings.seen_tips.append(id)
	GameSettings.save()
	var page := TipOverlay.new("An Epic realm" if id == "epic" else Mechanics.NAMES[id],
		Mechanics.EPIC_TEXT if id == "epic" else Mechanics.TEXT[id])
	add_child(page)
	page.closed.connect(_next_tip)


func _on_end_turn() -> void:
	if not _human_turn():
		return
	_cancel()
	if online != null:
		online.end_turn()
		_update_hud()
		return
	_busy = true
	await _finish_turn(GameSettings.animation_factor())
	_busy = false
	_begin_turn()


## Puts a HUD icon (Looks.icon) at the front of a button, if the icon exists.
static func _icon(b: Button, icon_name: String) -> void:
	var tex := Looks.icon(icon_name)
	if tex == null:
		return
	b.icon = tex
	b.expand_icon = false
	b.add_theme_constant_override("icon_max_width", 26)
	b.add_theme_constant_override("h_separation", 8)


func _unhandled_input(event: InputEvent) -> void:
	if _battle != null and _battle.waiting and event is InputEventKey and event.pressed and not event.echo \
			and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		_battle.accept()
		get_viewport().set_input_as_handled()


## Every player full-screen (the Players button).
func _show_players() -> void:
	_players_view = PlayersOverlay.new(state, human)
	add_child(_players_view)


## A god's page over the war (a portrait in the player list clicked).
func _show_god(god_id: String) -> void:
	add_child(GodOverlay.new(god_id))


## A phone's back gesture (AppWindow): closes the page open over the war, else leaves the war.
func go_back() -> void:
	if ScreenOverlay.close_top(self) == null:
		_leave()


func _leave() -> void:
	if online != null:
		_leave_online()
		return
	if CampaignProgress.campaign != "":
		_to_campaign()
		return
	get_tree().change_scene_to_file("res://presentation/main_menu.tscn")


# --- HUD ----------------------------------------------------------------------------------------

func _say(text: String) -> void:
	if _status != null:
		_status.text = text
	elif _wait_text != null:
		_wait_text.text = text


func _update_hud() -> void:
	if _players == null:
		return
	_players.update(state)
	if is_instance_valid(_players_view):
		_players_view.refresh()
	var mine := _human_turn()
	if _end_turn != null and is_instance_valid(_end_turn):
		_end_turn.disabled = not mine
		_end_turn.text = "End turn (+%d)" % state.reinforcement_preview(human) if not state.players[human].eliminated else "End turn"
	if not _over:
		for id in state.miracle_gods(human):
			if not _miracle_buttons.has(id):
				_add_miracle_button(id)  # a rite's miracle, once bought
	for god_id in _miracle_buttons:
		var b: Button = _miracle_buttons[god_id]
		if not is_instance_valid(b):
			continue
		var awake := state.miracle_gods(human).has(god_id)
		b.visible = awake
		b.disabled = not mine or state.miracle_block_reason(god_id) != "" if state.current == human else true
		b.text = "%s (%d / %d favour)" % [_miracle_label(god_id), state.miracle_of(god_id)["cost"], state.players[human].favor]
	var me := state.players[human]
	if is_instance_valid(_rites_button):
		_rites_button.text = "Rites (%d)" % me.rites.size()
	if is_instance_valid(_forge_button):
		_forge_button.text = "Forge (%d)" % state.forge_cost(human)
		_forge_button.disabled = not mine or (state.current == human and state.forge_block_reason(Forge.BRONZE) != "")
	if is_instance_valid(_hero_button):
		var down := state.hero_at(human) < 0
		_hero_button.text = "%s (fallen)" % Heroes.hero_name(me.pantheon) if down else "%s (level %d)" % [Heroes.hero_name(me.pantheon), me.hero_level]
		_hero_button.disabled = not mine or (state.current == human and state.march_block_reason() != "")
	if _mythic_line != null:
		_mythic_line.text = _mythic_text()


## The line under the gods: the age (its rule, the rounds left), the calendar's end, the omen, the Oracle.
## (The hero's level is on its button.)
func _mythic_text() -> String:
	var parts: Array[String] = []
	if state.age >= 0:
		var a := "%s: %s" % [Ages.age_name(state.age, state.look), Ages.RULES[state.age]]
		var next := state.next_age_round()
		if next > 0:
			var left := next - state.round_number
			a += " (%s in %d)" % [Ages.flood_name(state.look) if state.age == Ages.WOOD else "next age", left]
		parts.append(a)
		var end := state.rounds_to_calendar_end()
		if end >= 0:
			parts.append("%s in %d round%s" % [Ages.end_name(state.look), end, "" if end == 1 else "s"])
	if state.omen != "":
		var o := Omens.omen(state.omen)
		parts.append("%s: %s" % [o["name"], o["text"]])
	if state.fog and state.holds_site(human, HolySites.ORACLE):
		parts.append("%s: no fog for you" % HolySites.site_name(HolySites.ORACLE, state.look))
	return "  ·  ".join(parts)


func _show_banner(text: String, speed: float, hold: float = 1.0, icon_path: String = "") -> void:
	_banner.text = text
	_banner_icon.texture = load(icon_path) if icon_path != "" and ResourceLoader.exists(icon_path) else null
	_banner_icon.position = Vector2((_banner.size.x - _banner_icon.size.x) / 2.0, _banner.size.y + 4.0)
	var tw := create_tween()
	tw.tween_property(_banner, "modulate:a", 1.0, 0.2 / speed)
	tw.tween_interval(hold / speed)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.3 / speed)
	await tw.finished


# --- Online -------------------------------------------------------------------------------------

func _start_online(match_id: String) -> void:
	_waiting = Control.new()
	_waiting.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_waiting)
	var col := Ui.centered_column(_waiting, 14)
	Ui.title(col, "Online war")
	_wait_text = Label.new()
	_wait_text.text = "Connecting…"
	_wait_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_wait_text)
	Ui.wrap_to_screen(_wait_text)
	var gods := Label.new()
	gods.text = "You: %s — %s and %s" % [GodCatalog.pantheon(GameSettings.pantheon)["name"],
		GodCatalog.god(GameSettings.primary).get("name", ""), GodCatalog.god(GameSettings.secondary).get("name", "")]
	gods.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gods.modulate = Color(1, 1, 1, 0.75)
	col.add_child(gods)
	Ui.button(col, "Leave", _leave_online)
	online = OnlineWar.new(match_id)
	add_child(online)
	online.waiting.connect(func(text: String) -> void:
		if _wait_text != null:
			_wait_text.text = text)
	online.war_ready.connect(_online_begin)
	online.step_arrived.connect(_pump)
	online.resynced.connect(func() -> void:
		if _view != null and not _pumping:
			_cancel()
			_view.refresh()
			_update_hud()
			_online_prompt())
	online.notice.connect(func(text: String) -> void:
		if text != "":
			_say(text))
	online.finished.connect(func() -> void:
		if not _pumping:
			_online_end())
	online.failed.connect(_online_failed)


## The war has begun: the screen is built from the server's realm and state.
func _online_begin() -> void:
	state = online.state
	human = online.seat
	if _waiting != null:
		_waiting.queue_free()
		_waiting = null
		_wait_text = null
	_build_ui()
	_view.setup(state, Looks.current()["terrain"], Looks.current_id())
	_update_hud()
	_online_prompt()
	_pump()


## Shows the actions the server announced, one after another (the other players' and the player's own).
func _pump() -> void:
	if _pumping or online == null or _view == null:
		return
	_pumping = true
	_update_hud()
	while online.has_steps():
		var step := online.next_step()
		var mine: bool = step["seat"] == human
		var speed := GameSettings.animation_factor() if mine else maxf(GameSettings.animation_factor(), 2.0)
		match str(step["kind"]):
			"attack":
				await _show_battle(step["result"], speed, true)
			"miracle":
				await _show_cast(step["result"], step["seat"], speed)
			"end":
				if bool(step.get("timeout", false)) and not mine:
					_say("%s ran out of time." % state.players[step["seat"]].name)
				await _show_end_turn(step["result"], speed)
			"left":
				_view.refresh()
				var why: String = {"resigned": "has left the war", "disconnected": "lost the connection and left the war",
					"timeout": "missed the deadline and left the war"}.get(str(step.get("why", "")), "has left the war")
				await _show_banner("%s %s" % [state.players[step["seat"]].name, why], speed)
			_:
				_view.refresh()
		_update_hud()
	_pumping = false
	_update_hud()
	if online.stage == OnlineWar.Stage.OVER:
		_online_end()
	else:
		_online_prompt()


## What to do now: the player's turn (and its time), or whose turn it is.
func _online_prompt() -> void:
	if _over or state == null:
		return
	if state.players[human].eliminated:
		_say("Your pantheon has fallen. You can watch the war to its end, or leave.")
	elif online.can_act():
		var left := state.attacks_left(human)
		_say(_head_start_note() + "Your turn. Choose one of your territories with 2 or more dice, then a neighbour to attack."
			+ (" (%d attacks this turn.)" % left if left >= 0 else ""))
	else:
		_say("%s is moving…" % state.players[state.current].name)


func _process(delta: float) -> void:
	if online == null or _clock == null:
		return
	_clock_wait -= delta
	if _clock_wait > 0.0:
		return
	_clock_wait = 0.5
	var left := online.seconds_left()
	if left < 0 or _over:
		_clock.text = ""
	elif state.current == human and not state.players[human].eliminated:
		_clock.text = "Your time: %s" % _duration(left)
		_clock.modulate = Color(1, 0.6, 0.5) if left <= 10 else Color(1, 1, 1, 0.9)
	else:
		_clock.text = "%s's time: %s" % [state.players[state.current].name, _duration(left)]
		_clock.modulate = Color(1, 1, 1, 0.7)


static func _duration(s: int) -> String:
	if s >= 3600:
		return "%d h %02d min" % [s / 3600, (s % 3600) / 60]
	if s >= 60:
		return "%d:%02d" % [s / 60, s % 60]
	return "%d s" % s


## The war is over: the player's place, the points and the rating it brought.
func _online_end() -> void:
	if _over:
		return
	_over = true
	_busy = true
	if _view == null:  # it ended before it began (everyone else left while choosing)
		_online_failed("The war ended before it began.")
		return
	_view.interactive = false
	for b in _layout.buttons.get_children():
		b.queue_free()
	_layout.add_button("Online wars", func() -> void: _to_lobby())
	_layout.add_button("Replay on the website", func() -> void:
		OS.shell_open(Online.web_url("/account/matches/%s/%s" % [Online.GAME_ID, online.match_id])))
	_layout.add_button("Main menu", func() -> void:
		GameSettings.online_match_id = ""
		get_tree().change_scene_to_file("res://presentation/main_menu.tscn"))
	var r := online.my_result()
	var place: int = r.get("place", 0)
	var n: int = r.get("players", state.players.size())
	var parts: Array[String] = []
	if r.get("rated", false):
		parts.append("+%d ranking points" % r.get("points", 0))
		if r.has("rating_after"):
			parts.append("rating %d → %d (%+d)" % [r["rating_before"], r["rating_after"], r["rating_after"] - r["rating_before"]])
	else:
		parts.append("a friendly war: no points or rating")
	var detail := " · ".join(parts)
	if place == 1:
		Sound.play_later("win", 0.4)
		_end.play_win("Victory!", "You won a war of %d. %s" % [n, detail])
		_say("You conquered the realm in %d rounds." % state.round_number)
	elif place > 0:
		Sound.play_later("lose", 0.4)
		_end.play_lose("%s of %d" % [_ordinal(place), n], detail)
		_say("The war is over: you finished %s of %d." % [_ordinal(place), n])
	else:
		_end.play_lose("The war was cancelled", "No result was recorded.")
		_say("The war was cancelled.")


func _online_failed(message: String) -> void:
	_over = true
	if _waiting == null:
		_waiting = Control.new()
		_waiting.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(_waiting)
		var col := Ui.centered_column(_waiting, 14)
		Ui.title(col, "Online war")
		_wait_text = Label.new()
		_wait_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(_wait_text)
		Ui.wrap_to_screen(_wait_text)
		Ui.button(col, "Online wars", _to_lobby)
	_wait_text.text = message


## Leaving a war in progress: confirm, then resign (the player is placed below everyone still fighting).
func _leave_online() -> void:
	var playing := online != null and online.stage in [OnlineWar.Stage.PLAYING, OnlineWar.Stage.CHOOSING] \
		and not _over and (state == null or not state.players[human].eliminated)
	if not playing:
		_to_lobby()
		return
	var ask := ConfirmationDialog.new()
	ask.title = "Leave the war?"
	ask.dialog_text = "If you leave, you resign: you are placed below everyone still fighting, and your land stays for the others to take."
	ask.ok_button_text = "Resign and leave"
	ask.cancel_button_text = "Stay"
	add_child(ask)
	ask.confirmed.connect(func() -> void:
		online.resign()
		await get_tree().create_timer(0.3).timeout
		_to_lobby())
	ask.popup_centered()


func _to_lobby() -> void:
	GameSettings.online_match_id = ""
	get_tree().change_scene_to_file("res://presentation/online_lobby.tscn")
