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
var _banner_sub: Label  ## under the banner's emblem: what an age or omen does
var _world: WorldPanel  ## the age, the calendar and the omen, opened from their chips over the map
var _age_chip: ActionButton  ## the top bar's right corner: the age (the round in its corner)
var _omen_chip: ActionButton  ## and this round's omen
var _miracle_group: HBoxContainer
var _card: TerritoryCard  ## what stands on the hovered or selected territory, over the map's corner
var _board: Control  ## the map's area (the banner and, on a phone, the world panel lie over it)
var _end_turn: Button
var _miracle_buttons: Dictionary = {}  ## god id -> Button
var _busy := false
var _miracle := ""  ## the god whose miracle is being aimed, "" when none
var _forging := ""  ## the forged die being placed ("bronze", "fury"), "" when none
var _marching := false  ## the hero's march being aimed
var _building := false  ## the sacred ground to build on being chosen
var _gods_text := ""  ## the gods line without what changes during the war (the Oracle's sight)
var _armed := -1  ## on a touch screen: the target tapped once, its odds shown; a second tap attacks it
var _build_button: ActionButton
var _rites_button: ActionButton
var _forge_button: ActionButton
var _hero_button: ActionButton
var _recenter: ActionButton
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
	_card.viewer = human
	_players.viewer = human
	_view.me = human  # the player's own lands are outlined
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
	# Classic: no gods for anyone; the pantheons still give the dice and the rivals' names.
	var gods := GameSettings.gods_on()
	var defs: Array = [{"name": tr("You"), "pantheon": GameSettings.pantheon, "primary": GameSettings.primary if gods else "",
		"secondary": GameSettings.secondary if gods else "", "is_ai": false}]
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
		if not gods:
			var rival := tr(str(GodCatalog.pantheon(pan)["name"]))
			defs.append({"name": rival if i < pantheons.size() else "%s %d" % [rival, i / pantheons.size() + 1],
				"pantheon": pan, "primary": "", "secondary": "", "is_ai": true, "ai_level": GameSettings.ai_level})
			continue
		defs.append({"name": tr(GodCatalog.god(prim)["name"]), "pantheon": pan, "primary": prim, "secondary": sec,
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
	_board = board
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
	_banner_sub = Label.new()
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub.add_theme_font_size_override("font_size", 20)
	_banner_sub.add_theme_color_override("font_color", Color(1.0, 0.92, 0.7))
	_banner_sub.add_theme_color_override("font_outline_color", Color.BLACK)
	_banner_sub.add_theme_constant_override("outline_size", 6)
	_banner_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plate := StyleBoxFlat.new()  # a dark plate, so the line reads over any ground
	plate.bg_color = Color(0.03, 0.02, 0.02, 0.72)
	plate.set_corner_radius_all(8)
	plate.content_margin_left = 14.0
	plate.content_margin_right = 14.0
	plate.content_margin_top = 4.0
	plate.content_margin_bottom = 6.0
	_banner_sub.add_theme_stylebox_override("normal", plate)
	_banner.add_child(_banner_sub)
	if state.age >= 0 or state.has_rule(Mechanics.OMENS):
		_world = WorldPanel.new(state)

	_card = TerritoryCard.new()
	board.add_child(_card)
	_end = EndOverlay.new()
	board.add_child(_end)

	_players = PlayerPanel.new()
	_layout = GameLayout.new(board, _players, true)
	add_child(_layout)
	_status = _layout.add_text(17)
	_status.text = " "
	_gods_line = _layout.add_text(13, 0.8)
	_epic = state.map.count() > MapGenerator.SIZES["large"]
	if online != null:
		_clock = _layout.add_text(13, 0.9, 1, 1)
	_battle = BattlePanel.new()  # over the whole screen, above the layout
	add_child(_battle)
	Looks.warm_towers(state.players.map(func(p: MatchState.PlayerState) -> String: return p.pantheon))
	var me := state.players[human]
	if me.primary != "" and me.secondary != "":
		_gods_text = "%s — %s   ·   %s — %s" % [tr(GodCatalog.god(me.primary)["name"]), tr(GodCatalog.god(me.primary)["boon_name"]),
			tr(GodCatalog.god(me.secondary)["name"]), tr(GodCatalog.god(me.secondary)["boon_name"])]
	else:
		_gods_text = tr("Classic war: dice and land, no gods")
	_gods_line.text = _gods_text
	Ui.on_resize(_gods_line, func() -> void: _gods_line.visible = not _brief())  # a phone: the buttons show the gods

	# The buttons, as pictures in groups: the miracles; building, the rites, the forge and the hero; the views; then
	# End turn. Leave is in the top bar's left corner, the age and the omen in its right one.
	_miracle_group = _layout.add_group()
	for god_id in [me.primary, me.secondary]:
		if not GodCatalog.god(god_id).get("boon", {}).get("miracle", {}).is_empty():
			_add_miracle_button(god_id)
	if state.has_rule(Mechanics.SITES) or state.has_rule(Mechanics.RITES) or state.has_rule(Mechanics.FORGE) \
			or state.has_rule(Mechanics.HEROES):
		var myth := _layout.add_group()
		if state.has_rule(Mechanics.SITES):
			_build_button = _action(myth, tr("Build: raise a Temple on a sacred ground of yours (+%d reinforcement dice every turn). The number: its cost in favour.") % HolySites.TEMPLE_REINFORCE,
				_on_build, TerritoryCard.site_art(state.look, HolySites.TEMPLE))
		if state.has_rule(Mechanics.RITES):
			_rites_button = _action(myth, tr("Rites: permanent powers bought with favour"), _show_rites, Looks.icon("favour"))
		if state.has_rule(Mechanics.FORGE):
			_forge_button = _action(myth, tr("Forge: put a champion die on one of your stacks (the number: its cost in favour)"),
				_on_forge, load(RealmView.forged_die_path(me.pantheon, Forge.BRONZE)) if ResourceLoader.exists(RealmView.forged_die_path(me.pantheon, Forge.BRONZE)) else null)
		if state.has_rule(Mechanics.HEROES):
			_hero_button = _action(myth, tr("%s %s takes command of a neighbouring stack (once a turn; the number: the level)") % [
				Heroes.hero_name(me.pantheon), tr(Heroes.hero(me.pantheon).get("title", ""))], _on_march, RealmView.hero_token(me.pantheon))
	var views := _layout.add_group()
	# On a phone the player list does not fit beside the board: it opens full-screen instead.
	var players := _action(views, tr("Players: every player, their lands, dice and gods"), _show_players, null)
	players.set_glyph(IconButton.Icon.PLAYERS)
	_players.god_pressed.connect(_show_god)
	_recenter = _action(views, tr("Re-centre the map: between the whole island and your capital. Zoom: mouse wheel or pinch; pan: drag.")
		if _epic else tr("Re-centre the map. Zoom: mouse wheel or pinch; pan: drag."), _on_recenter, null)
	_recenter.set_glyph(IconButton.Icon.FOCUS)
	Ui.on_resize(players, func() -> void: players.visible = not _layout.side_panel_shown())
	_end_turn = _layout.add_button(tr("End turn"), _on_end_turn)
	_icon(_end_turn, "end_turn")
	_end_turn.custom_minimum_size = Vector2(150, 52)
	var leave := ActionButton.new(tr("Leave the war"), 40.0)
	leave.set_glyph(IconButton.Icon.BACK)
	leave.pressed.connect(_leave)
	_layout.corner_left.add_child(leave)
	if _world != null:
		if state.age >= 0:
			_age_chip = ActionButton.new("", 40.0)
			_age_chip.pressed.connect(_toggle_world)
			_layout.corner_right.add_child(_age_chip)
		if state.has_rule(Mechanics.OMENS):
			_omen_chip = ActionButton.new("", 40.0)
			_omen_chip.pressed.connect(_toggle_world)
			_layout.corner_right.add_child(_omen_chip)
		_world.visible = false
		_world.closed.connect(func() -> void: _world.visible = false)
		board.add_child(_world)
	_layout.balance_corners()


## A picture button in a group of the bar.
func _action(group: HBoxContainer, tip: String, on_press: Callable, picture: Texture2D) -> ActionButton:
	var b := ActionButton.new(tip)
	b.set_picture(picture)
	b.pressed.connect(on_press)
	group.add_child(b)
	return b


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
		_say_turn_start()
		_offer_tips()


## The start of the player's turn: on a phone just that (and the attacks left), else with how to attack.
func _say_turn_start() -> void:
	if _brief():
		_say(_turn_hint())
		return
	var left := state.attacks_left(human)
	_say(_head_start_note() + tr("Your turn. Choose one of your territories with 2 or more dice, then a neighbour to attack.")
		+ (" " + tr("(%d attacks this turn.)") % left if left >= 0 else ""))


## A phone held upright: the line over the map keeps to a few words, without instructions or the gods' powers.
func _brief() -> bool:
	return Ui.is_narrow()


## On the player's first turn: where they stand in the turn order and the head start that makes up for it.
func _head_start_note() -> String:
	if state.round_number != 1:
		return ""
	var n := state.players.size()
	var given := 0
	for p in state.players:
		given += p.head_start
	if given == 0:
		return tr("You move as number %d of %d (classic order, no head start).") % [human + 1, n] + " "
	if human == 0:
		return tr("You move first, so your rivals got a head start of extra dice.") + " "
	return tr("You move as number %d of %d, so you got a head start of %d dice.") % [human + 1, n, state.players[human].head_start] + " "


func _run_ai_turn() -> void:
	_busy = true
	_update_hud()
	var speed := maxf(GameSettings.animation_factor(), 2.0)
	var p := state.players[state.current]
	_say(tr("%s is moving…") % p.name)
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
			"build":
				await _show_build(state.build(action["target"]), speed)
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
			_say(tr("Tap to continue.") if AppWindow.is_mobile() else tr("Press Continue (or click anywhere, Enter or Space)."))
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
		await _show_banner(tr("%s awakens for %s!") % [tr(GodCatalog.god(a.secondary)["name"]), a.name], speed)
	await _show_events(result.get("events", []), seen or involves_player, to, speed)
	if result["eliminated"] >= 0:
		var fallen := state.players[result["eliminated"]]
		await _show_banner(tr("%s has fallen") % fallen.name, speed)


## What a battle did to the mythic mechanics: a hero's level or fall, a forged die lost, the Oracle taken or
## a Temple razed (`seen`: the player sees the battle).
func _show_events(events: Array, seen: bool, at: int, speed: float) -> void:
	for e: Dictionary in events:
		var who := state.players[int(e["player"])]
		match str(e["type"]):
			"hero_level":
				var t := state.hero_at(who.index)
				if seen and t >= 0:
					_view.float_text(t, tr("%s: level %d") % [Heroes.hero_name(who.pantheon), e["level"]], Color(1.0, 0.85, 0.4), 1.6)
					_view.play_fx("motes", t, 1.0, 60.0, 18.0)
			"hero_fell":
				if seen:
					await _show_banner(tr("%s falls") % Heroes.hero_name(who.pantheon), speed)
			"forged_lost":
				if seen:
					_view.float_text(at, tr("%s destroyed") % tr(Forge.NAMES[e["kind"]]), Color(1.0, 0.6, 0.5), 1.4)
			"site_taken":
				if seen or who.index == human or int(e["from_player"]) == human:
					var site := HolySites.site_name(e["kind"], state.look)
					await _show_banner(tr("You take %s") % site if who.index == human else tr("%s takes %s") % [who.name, site], speed, 1.0, "",
						_sentence(tr(HolySites.RULES[e["kind"]])))
			"site_razed":
				if seen:
					_view.play_fx("dust", at, 1.0, 70.0, 12.0)
					_view.float_text(at, tr("%s razed") % HolySites.site_name(e["kind"], state.look), Color(1.0, 0.75, 0.5), 1.6)
				if int(e["from_player"]) == human:
					_say((tr("%s razed %s.") if _brief() else tr("%s razed %s. Win the land back to build it again.")) % [who.name,
						HolySites.site_name(e["kind"], state.look)])


## "its holder sees the whole map" -> "Its holder sees the whole map."
static func _sentence(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1) + "."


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
	var text: String = ("%+d" % r["change"]) if r["kind"] != "ward" else tr("Ward")
	_view.float_text(target, text, colors[r["kind"]])
	if str(r["god"]).begins_with(Rites.MIRACLE_PREFIX):
		_say(tr("%s invokes the rite %s.") % [state.players[caster].name, _miracle_label(r["god"])])
	else:
		if _brief():
			_say(tr("%s calls on %s.") % [state.players[caster].name, tr(g["name"])])
		else:
			_say(tr("%s calls on %s: %s.") % [state.players[caster].name, tr(g["name"]), tr(g["boon_name"])])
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
	if _brief():
		_say(tr("%s performs a rite: %s.") % [p.name, tr(rite["name"])])
	else:
		_say(tr("%s performs a rite: %s (%s).") % [p.name, tr(rite["name"]), tr(rite["text"])])
	_update_hud()
	if r.get("awakened", false):
		await _show_banner(tr("%s awakens for %s!") % [tr(GodCatalog.god(p.secondary)["name"]), p.name], speed)
	await get_tree().create_timer(0.7 / speed).timeout


## A forged die placed (`state` is already after it).
func _show_forge(r: Dictionary, speed: float) -> void:
	var t: int = r["target"]
	var p := state.players[r["player"]]
	if _view.is_seen(t):
		Sound.play("miracle")
		_view.flash(t, _forge_color(r["kind"]), 0.8 / speed)
		_view.play_fx("motes", t, 0.9, 50.0, 14.0)
		_view.float_text(t, tr(Forge.NAMES[r["kind"]]), _forge_color(r["kind"]), 1.3)
	_say(tr("%s forges a die: %s.") % [p.name, tr(Forge.NAMES[r["kind"]])])
	_view.refresh()
	_update_hud()
	await get_tree().create_timer(0.6 / speed).timeout


static func _forge_color(kind: String) -> Color:
	return RealmView.CHAMPION_COLORS.get(kind, Color.WHITE).lightened(0.2)


## A site built on a sacred ground (`state` is already after it).
func _show_build(r: Dictionary, speed: float) -> void:
	var t: int = r["target"]
	var p := state.players[r["player"]]
	var site := HolySites.site_name(r["kind"], state.look)
	_view.refresh()
	_update_hud()
	if r["player"] == human:
		_card.show_for(state, t, state.look)
	_say(tr("You build %s.") % site if r["player"] == human else tr("%s builds %s.") % [p.name, site])
	if _view.is_seen(t) or r["player"] == human:
		Sound.play("miracle")
		_view.flash(t, Color(1.0, 0.88, 0.55), 0.9 / speed)
		_view.play_fx("motes", t, 1.2, 70.0, 22.0)
		await _show_banner(site, speed, 0.8, "", _sentence(tr(HolySites.RULES[r["kind"]])))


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
				_say(Ages.age_name(e["age"], state.look) if _brief() else "%s: %s." % [Ages.age_name(e["age"], state.look), tr(Ages.RULES[e["age"]])])
				_update_hud()
				await _show_banner(Ages.age_name(e["age"], state.look), speed, 2.4, _age_art(int(e["age"]) + 1),
					tr("A new age for everyone: %s") % tr(Ages.RULES[e["age"]]))
			"flood":
				for t in e["losses"]:
					if _view.is_seen(t):
						_view.flash(t, Color(0.35, 0.6, 1.0), 1.6 / speed)
						_view.float_text(t, "-%d" % e["losses"][t], Color(0.55, 0.75, 1.0), 1.6)
						_view.play_fx("crumble", t, 0.6, 30.0, 12.0)
				_view.refresh()
				_say(tr("%s: every stack of %d dice or more loses %d.") % [Ages.flood_name(state.look), Ages.FLOOD_MIN, Ages.FLOOD_LOSS])
				await _show_banner(Ages.flood_name(state.look), speed, 2.4, _age_art(5),
					tr("The waters rise: every stack of %d dice or more loses %d") % [Ages.FLOOD_MIN, Ages.FLOOD_LOSS])
			"omen":
				var o := Omens.omen(e["omen"])
				_update_hud()
				if o["id"] != "clear":
					await _show_banner(tr("Omen: %s") % tr(o["name"]), speed, 1.6, "res://assets/omens/%s.png" % o["id"],
						tr("This round, for everyone: %s") % tr(o["text"]))
			"calendar_end":
				await _show_banner(Ages.end_name(state.look), speed, 2.4, _age_art(6), tr("The calendar ends: the most territories wins"))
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
	_layout.add_button(tr("Main menu"), _leave)
	var calendar := state.decided_winner >= 0
	if w == human:
		Sound.play_later("win", 0.4)
		if calendar:
			_end.play_win(tr("Victory!"), tr("%s: you hold the most land.") % Ages.end_name(state.look))
			_say(tr("The calendar ended after %d rounds with you ahead.") % (state.round_number - 1))
		else:
			_end.play_win(tr("Victory!"), tr("The realm kneels before %s.") % tr(GodCatalog.god(state.players[human].primary)["name"])
				if state.players[human].primary != "" else tr("The whole realm is yours."))
			_say(tr("You conquered the realm in %d rounds.") % state.round_number)
	else:
		Sound.play_later("lose", 0.4)
		var by := state.players[w].name if w >= 0 else tr("your rivals")
		if calendar and not human_out:
			_end.play_lose(tr("Defeat"), tr("%s crowns %s, who holds the most land.") % [Ages.end_name(state.look), by])
			_say(tr("The calendar ended with %s ahead.") % by)
		else:
			_end.play_lose(tr("Defeat"), tr("Your pantheon has fallen to %s.") % by)
			_say(tr("Your last territory has fallen."))
	return true


## The end of a campaign battle: a victory is recorded and leads back to the campaign (which tells what
## followed); a defeat offers the same battle again (a new deal on the same board).
func _campaign_end(won: bool) -> void:
	var b := CampaignCatalog.battle(CampaignProgress.campaign, CampaignProgress.battle)
	if won:
		CampaignProgress.record_victory()
		Sound.play_later("win", 0.4)
		_end.play_win(tr("Victory!"), tr(b["name"]))
		if state.decided_winner >= 0:
			_say(tr("%s: you held the most land, and %s is won.") % [Ages.end_name(state.look), tr(b["name"])])
		else:
			_say(tr("You won %s in %d rounds.") % [tr(b["name"]), state.round_number])
		var go := _layout.add_button(tr("Continue"), _to_campaign)
		go.custom_minimum_size.x = 150
	else:
		Sound.play_later("lose", 0.4)
		_end.play_lose(tr("Defeat"), tr(b["name"]))
		if state.decided_winner >= 0 and not state.players[human].eliminated:
			_say((tr("%s crowned %s.") if _brief() else tr("%s crowned %s. The board stays the same; the lands and dice are dealt again.")) % [
				Ages.end_name(state.look), state.players[state.decided_winner].name])
		else:
			_say(tr("Your last territory has fallen.") if _brief() else tr("Your last territory has fallen. The board stays the same; the lands and dice are dealt again."))
		_layout.add_button(tr("Try again"), func() -> void: get_tree().change_scene_to_file("res://presentation/game_screen.tscn"))
		_layout.add_button(tr("Campaign"), _to_campaign)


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
	if _building:
		if t < 0:
			_cancel()
			return
		var why_not := state.build_block_reason(t)
		if why_not != "":
			_say(why_not)
			return
		_cancel()
		await _build(t)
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
		if online != null:  # the server checks it; it comes back as an announced action
			if kind != "":
				online.forge(kind, t)
			else:
				online.march(t)
			_update_hud()
			return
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
		_say(tr("Your turn."))
		return
	if t < 0:
		_cancel()
		return
	if t != _armed:
		_disarm()  # a tap elsewhere: the target tapped once is forgotten
	var sel := _view.selected
	if state.owners[t] == human:
		if t == sel:
			_cancel()
		elif state.dice[t] < 2:
			_show_card(t)
			_say(_build_hint(t) if _build_hint(t) != "" else tr("A territory needs at least 2 dice to attack."))
		elif not state.can_attack_from(t):
			_say(_why_not_from(t))
		else:
			_select(t)
		return
	if sel < 0:
		_say(tr("Choose your territory first.") if _brief() else tr("First choose one of your territories to attack from."))
		return
	var reason := state.attack_block_reason(sel, t)
	if reason != "":
		_say(reason)
		return
	if AppWindow.is_mobile() and _armed != t:  # a touch screen has no hover: the first tap shows the odds
		_armed = t
		_view.arrow = Vector2i(sel, t)
		_view.queue_redraw()
		_say(_odds_text(sel, t) + " " + tr("Tap again to attack."))
		return
	_armed = -1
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
	return tr("All its neighbours are already yours.")


## What to do now, on the human's turn: attack (and how many attacks are left), or end the turn.
func _turn_hint() -> String:
	var left := state.attacks_left(human)
	if left == 0:
		return tr("No attacks left.") if _brief() else tr("%s: no attacks left this turn. End your turn.") % state._limit_name(human)
	var can_any := false
	for t in state.territories_of(human):
		if state.can_attack_from(t):
			can_any = true
			break
	if not can_any:
		return tr("No attack is possible now. End your turn.")
	if _brief():
		return tr("Your turn.") + (" " + tr("%d attacks left.") % left if left > 0 else "")
	if left > 0:
		return tr("Attack again (%d left this turn), or end your turn.") % left
	return tr("Attack again, or end your turn.")


func _select(t: int) -> void:
	Sound.play("select")
	_disarm()
	_view.selected = t
	_view.targets.clear()
	for nb in state.targets_from(t):
		if state.can_attack(t, nb):
			_view.targets.append(nb)
	_view.target_color = Color(1.0, 0.5, 0.35)
	_view.queue_redraw()
	_show_card(t)
	if _brief():
		_say(_turn_hint())
		_update_hud()
		return
	var left := state.attacks_left(human)
	_say(tr("Attack a highlighted neighbour (or choose another territory).")
		+ (" " + tr("%d attacks left this turn.") % left if left >= 0 else "") + (" " + _build_hint(t) if _build_hint(t) != "" else ""))
	_update_hud()


## What the player may build on territory `t` ("" if nothing): one of their sacred grounds standing empty.
func _build_hint(t: int) -> String:
	if not state.sites.has(t) or state.built.has(t) or state.owners[t] != human:
		return ""
	var kind: String = state.sites[t]
	return tr("Build %s here: Build button, %d favour (you have %d).") % [HolySites.site_name(kind, state.look),
		HolySites.BUILD_COST[kind], state.players[human].favor]


## Build: on the selected ground if it is one of the player's, or their only one; else choose it.
func _on_build() -> void:
	if not _human_turn():
		return
	var sel := _view.selected
	if sel >= 0 and state.build_block_reason(sel) == "":
		_cancel()
		await _build(sel)
		return
	var reason := state.build_block_reason()
	if reason != "":
		_say(reason)
		return
	var grounds: Array[int] = []
	for g: int in state.sites:
		if state.build_block_reason(g) == "":
			grounds.append(g)
	_cancel()
	if grounds.size() == 1:
		await _build(grounds[0])
		return
	if grounds.is_empty():
		_say(tr("Not enough favour for any of your sacred grounds."))
		return
	_building = true
	_view.targets.append_array(grounds)
	_view.target_color = Color(1.0, 0.88, 0.55)
	_view.queue_redraw()
	_say(tr("Choose the sacred ground to build on."))


func _build(t: int) -> void:
	if online != null:
		online.build(t)
		_update_hud()
		return
	_busy = true
	await _show_build(state.build(t), GameSettings.animation_factor())
	_busy = false
	_update_hud()
	_say(_turn_hint())


func _cancel() -> void:
	if _view == null:
		return
	_disarm()
	_view.selected = -1
	_view.targets.clear()
	_miracle = ""
	_forging = ""
	_marching = false
	_building = false
	_view.queue_redraw()
	if _card != null:
		_card.visible = false


func _on_hovered(t: int) -> void:
	_show_card(t)
	if not _human_turn() or t < 0:
		return
	if not _view.is_seen(t):
		_say(tr("Hidden by the fog of war.") if _brief() else tr("Hidden by the fog of war: you see only your own land and its neighbours."))
		return
	if _view.selected < 0 or _miracle != "" or _forging != "" or _marching or _building or AppWindow.is_mobile():
		return  # a touch screen: a tap shows the odds (see _on_territory_clicked)
	if _view.targets.has(t):
		_say(_odds_text(_view.selected, t))


## The odds of an attack from `from` on `to`: the dice and the chance to win; and, but on a phone, what the
## gods add to the fight, both sides.
func _odds_text(from: int, to: int) -> String:
	var chance := DiceOdds.attack_chance(state, from, to)
	var percent := ">99%" if chance > 0.995 else ("<1%" if chance < 0.005 else "%d%%" % roundi(chance * 100.0))
	if _brief():
		return tr("%d against %d: %s to win.") % [state.dice[from], state.dice[to], percent]
	var text := tr("%d dice against %d — %s chance to win.") % [state.dice[from], state.dice[to], percent]
	var mods := state.attack_modifiers(from, to)
	var parts: Array[String] = []
	for m in mods["attack"]:
		parts.append(tr("you %+d %s") % [m[1], m[0]])
	for m in mods["defense"]:
		parts.append(tr("they %+d %s") % [m[1], m[0]])
	if not parts.is_empty():
		text += "  (" + "; ".join(parts) + ")"
	return text


## Forgets a target tapped once (and its arrow).
func _disarm() -> void:
	if _armed >= 0:
		_armed = -1
		_view.arrow = Vector2i(-1, -1)
		_view.queue_redraw()


## The card of what stands on territory `t` (hovered; or else the selected one).
func _show_card(t: int) -> void:
	if t < 0:
		t = _view.selected
	_card.show_for(state, t, state.look)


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
	_say(tr("Choose an enemy territory to strike.") if kind == "smite" else tr("Choose one of your territories."))


## The rites' tree over the war (a rite bought there is bought at once).
func _show_rites() -> void:
	var page := RitesOverlay.new(state, human, _human_turn())
	add_child(page)
	page.chosen.connect(func(id: String) -> void:
		if not _human_turn() or state.rite_block_reason(id) != "":
			return
		_cancel()
		if online != null:
			online.rite(id)
			_update_hud()
			return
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
	var page := ChoiceOverlay.new(tr("Forge a die"), tr("A champion die replaces one die of a stack and is rolled in its place. It costs %d favour (you have %d).") % [
			cost, state.players[human].favor],
		[{"label": tr(Forge.NAMES[Forge.BRONZE]), "text": tr(Forge.TEXT[Forge.BRONZE])},
		{"label": tr(Forge.NAMES[Forge.FURY]), "text": tr(Forge.TEXT[Forge.FURY])}])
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
		_say(tr("Choose one of your stacks for the die: %s.") % tr(Forge.NAMES[_forging])))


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
		_say(tr("No stack of yours next to your hero is free."))
		return
	_view.target_color = Color(1.0, 0.85, 0.4)
	_view.selected = state.hero_at(human)
	_view.queue_redraw()
	_say(tr("Choose a stack next to %s to take command of.") % Heroes.hero_name(state.players[human].pantheon))


## Re-centre: the whole island; on an Epic realm, between the whole island and the player's capital.
func _on_recenter() -> void:
	if _epic and not _view.is_zoomed() and not state.players[human].eliminated:
		_view.focus(state.capital(human), EPIC_ZOOM)
	else:
		_view.reset_view()


## A miracle's button (a god's or a rite's), in front of the other buttons.
func _add_miracle_button(id: String) -> void:
	var picture: Texture2D
	if id.begins_with(Rites.MIRACLE_PREFIX):
		var r := Rites.rite(id.trim_prefix(Rites.MIRACLE_PREFIX))
		var path := "res://assets/rites/%s/%d.png" % [r["branch"], RitesOverlay.ICON_INDEX.get(str(r["id"]).get_slice("_", 1), 1)]
		picture = load(path) if ResourceLoader.exists(path) else Looks.icon(state.miracle_of(id)["kind"])
	else:
		var path := GodCatalog.portrait_path(id)
		picture = load(path) if ResourceLoader.exists(path) else Looks.icon(state.miracle_of(id)["kind"])
	var b := _action(_miracle_group, "", _on_miracle.bind(id), picture)
	_miracle_buttons[id] = b


func _miracle_label(id: String) -> String:
	if id.begins_with(Rites.MIRACLE_PREFIX):
		return tr(Rites.rite(id.trim_prefix(Rites.MIRACLE_PREFIX))["name"])
	return tr(GodCatalog.god(id)["boon_name"])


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
	var page := TipOverlay.new(tr("An Epic realm") if id == "epic" else tr(Mechanics.NAMES[id]),
		tr(Mechanics.EPIC_TEXT) if id == "epic" else tr(Mechanics.TEXT[id]))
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


## The age's and the omen's chips: their emblems, the round in the age's corner, the rules in the tooltips.
func _update_chips() -> void:
	if _age_chip != null and state.age >= 0:
		_age_chip.set_picture(_tex(_age_art(state.age + 1)))
		_age_chip.set_badge(str(state.round_number))
		var tip := tr("%s, round %d: %s.") % [Ages.age_name(state.age, state.look), state.round_number, tr(Ages.RULES[state.age])]
		var next := state.next_age_round()
		if next > 0:
			tip += "\n" + tr("%s in %d rounds.") % [Ages.flood_name(state.look) if state.age == Ages.WOOD else Ages.age_name(state.age + 1, state.look),
				next - state.round_number]
		var end := state.rounds_to_calendar_end()
		if end >= 0:
			tip += "\n" + tr("%s in %d rounds: the most territories wins.") % [Ages.end_name(state.look), end]
		_age_chip.tooltip_text = tip + "\n" + tr("(Tap for the calendar.)")
	if _omen_chip != null:
		var o := Omens.omen(state.omen)
		_omen_chip.visible = not o.is_empty()
		if not o.is_empty():
			_omen_chip.set_picture(_tex("res://assets/omens/%s.png" % o["id"]))
			_omen_chip.tooltip_text = tr("Omen of this round, for everyone: %s — %s.") % [tr(o["name"]), tr(o["text"])]


static func _tex(path: String) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## Opens or closes the age, the calendar and the omen over the map's top right corner.
func _toggle_world() -> void:
	_world.visible = not _world.visible
	if _world.visible:
		_world.refresh()
		_world.size = Vector2.ZERO
		await get_tree().process_frame  # (its wrapped lines measured)
		_world.reset_size()
		_world.position = Vector2(_board.size.x - _world.size.x - 8.0, 8.0)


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
		_end_turn.text = tr("End turn (+%d)") % state.reinforcement_preview(human) if not state.players[human].eliminated else tr("End turn")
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
		(b as ActionButton).set_enabled(mine and state.miracle_block_reason(god_id) == "" if state.current == human else false)
		var cost: int = state.miracle_of(god_id)["cost"]
		(b as ActionButton).set_badge(str(cost))
		var what: String = tr(Rites.rite(god_id.trim_prefix(Rites.MIRACLE_PREFIX))["text"]) if god_id.begins_with(Rites.MIRACLE_PREFIX) \
			else tr(GodCatalog.god(god_id)["boon_text"])
		b.tooltip_text = "%s: %s\n" % [_miracle_label(god_id), what] + tr("Costs %d favour (you have %d).") % [cost, state.players[human].favor]
	if _miracle_group != null:
		_miracle_group.get_parent().visible = _miracle_buttons.values().any(func(x: Button) -> bool: return is_instance_valid(x) and x.visible)
	var me := state.players[human]
	if is_instance_valid(_build_button):
		var ground := _view.selected if HolySites.BUILD_COST.has(state.sites.get(_view.selected, "")) else -1  # the Oracle is not built
		var cost: int = HolySites.BUILD_COST[state.sites[ground]] if ground >= 0 else HolySites.BUILD_COST[HolySites.TEMPLE]
		_build_button.set_badge(str(cost))
		_build_button.set_enabled(mine and state.current == human and (state.build_block_reason(ground) == "" if ground >= 0
			else state.build_block_reason() == ""))
	if is_instance_valid(_rites_button):
		_rites_button.set_badge(str(me.rites.size()) if not me.rites.is_empty() else "")
	if is_instance_valid(_forge_button):
		_forge_button.set_badge(str(state.forge_cost(human)))
		_forge_button.set_enabled(mine and not (state.current == human and state.forge_block_reason(Forge.BRONZE) != ""))
	if is_instance_valid(_hero_button):
		var down := state.hero_at(human) < 0
		_hero_button.set_badge("–" if down else str(me.hero_level))
		_hero_button.set_enabled(mine and not (state.current == human and state.march_block_reason() != ""))
	_update_chips()
	var mythic := _mythic_text()  # (on the gods line: a line of its own would change the bar's height)
	_gods_line.text = _gods_text if mythic == "" else "%s  ·  %s" % [_gods_text, mythic]
	if _world != null:
		if _world.visible:
			_world.refresh()
		_view.set_world_tint(_world.tint())


## The line under the gods: the age (its rule, the rounds left), the calendar's end, the omen, the Oracle.
## (The hero's level is on its button.)
func _mythic_text() -> String:
	var parts: Array[String] = []
	if state.age >= 0 and _world == null:
		var a := "%s: %s" % [Ages.age_name(state.age, state.look), tr(Ages.RULES[state.age])]
		var next := state.next_age_round()
		if next > 0:
			var left := next - state.round_number
			a += " (" + tr("%s in %d") % [Ages.flood_name(state.look) if state.age == Ages.WOOD else tr("next age"), left] + ")"
		parts.append(a)
		var end := state.rounds_to_calendar_end()
		if end >= 0:
			parts.append((tr("%s in 1 round") % Ages.end_name(state.look)) if end == 1 else tr("%s in %d rounds") % [Ages.end_name(state.look), end])
	if state.omen != "" and _world == null:
		var o := Omens.omen(state.omen)
		parts.append("%s: %s" % [tr(o["name"]), tr(o["text"])])
	if state.fog and state.holds_site(human, HolySites.ORACLE):
		parts.append(tr("%s: no fog for you") % HolySites.site_name(HolySites.ORACLE, state.look))
	return "  ·  ".join(parts)


## A line over the map for a while; with an emblem (an age's, an omen's) under it, and under that what it
## does (`sub`).
func _show_banner(text: String, speed: float, hold: float = 1.0, icon_path: String = "", sub: String = "") -> void:
	_banner.text = text
	_banner.remove_theme_font_size_override("font_size")
	_banner.reset_size()
	var room := _board.size.x * 0.94
	if _banner.size.x > room and room > 0.0:  # a long name: the title's font made smaller to fit
		var full := _banner.get_theme_font_size("font_size")
		_banner.add_theme_font_size_override("font_size", maxi(14, floori(full * room / _banner.size.x)))
		_banner.size = Vector2.ZERO
		_banner.reset_size()
	_banner.position.x = (_board.size.x - _banner.size.x) / 2.0  # (a size change alone keeps the left edge)
	_banner_icon.texture = load(icon_path) if icon_path != "" and ResourceLoader.exists(icon_path) else null
	var side := 120.0 if sub != "" else 72.0
	_banner_icon.custom_minimum_size = Vector2(side, side)
	_banner_icon.size = Vector2(side, side)
	_banner_icon.position = Vector2((_banner.size.x - side) / 2.0, _banner.size.y + 4.0)
	_banner_sub.text = sub
	_banner_sub.visible = sub != ""
	_banner_sub.autowrap_mode = TextServer.AUTOWRAP_OFF
	_banner_sub.custom_minimum_size.x = 0.0
	_banner_sub.size = Vector2.ZERO
	_banner_sub.reset_size()
	if _banner_sub.size.x > room and room > 0.0:  # a long line wraps to the map's width
		_banner_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_banner_sub.custom_minimum_size.x = room
		_banner_sub.size = Vector2.ZERO
		_banner_sub.reset_size()
	var below := _banner.size.y + 8.0 + (side if _banner_icon.texture != null else 0.0)
	_banner_sub.position = Vector2((_banner.size.x - _banner_sub.size.x) / 2.0, below)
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
	Ui.title(col, tr("Online war"))
	_wait_text = Label.new()
	_wait_text.text = tr("Connecting…")
	_wait_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_wait_text)
	Ui.wrap_to_screen(_wait_text)
	var gods := Label.new()
	gods.text = tr("You: %s — %s and %s") % [tr(GodCatalog.pantheon(GameSettings.pantheon)["name"]),
		tr(GodCatalog.god(GameSettings.primary).get("name", "")), tr(GodCatalog.god(GameSettings.secondary).get("name", ""))]
	gods.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gods.modulate = Color(1, 1, 1, 0.75)
	col.add_child(gods)
	Ui.button(col, tr("Leave"), _leave_online)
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
	_view.me = human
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
			"build":
				await _show_build(step["result"], speed)
			"rite":
				await _show_rite(step["result"], speed)
			"forge":
				await _show_forge(step["result"], speed)
			"march":
				await _show_march(step["result"], speed)
			"end":
				if bool(step.get("timeout", false)) and not mine:
					_say(tr("%s ran out of time.") % state.players[step["seat"]].name)
				await _show_end_turn(step["result"], speed)
			"left":
				_view.refresh()
				var why: String = {"resigned": tr("%s has left the war"), "disconnected": tr("%s lost the connection and left the war"),
					"timeout": tr("%s missed the deadline and left the war")}.get(str(step.get("why", "")), tr("%s has left the war"))
				await _show_banner(why % state.players[step["seat"]].name, speed)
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
		_say(tr("Your pantheon has fallen.") if _brief() else tr("Your pantheon has fallen. You can watch the war to its end, or leave."))
	elif online.can_act():
		_say_turn_start()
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
		_clock.text = tr("Your time: %s") % _duration(left)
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
		_online_failed(tr("The war ended before it began."))
		return
	_view.interactive = false
	for b in _layout.buttons.get_children():
		b.queue_free()
	_layout.add_button(tr("Online wars"), func() -> void: _to_lobby())
	_layout.add_button(tr("Replay on the website"), func() -> void:
		OS.shell_open(Online.web_url("/account/matches/%s/%s" % [Online.GAME_ID, online.match_id])))
	_layout.add_button(tr("Main menu"), func() -> void:
		GameSettings.online_match_id = ""
		get_tree().change_scene_to_file("res://presentation/main_menu.tscn"))
	var r := online.my_result()
	var place: int = r.get("place", 0)
	var n: int = r.get("players", state.players.size())
	var parts: Array[String] = []
	if r.get("rated", false):
		parts.append(tr("+%d ranking points") % r.get("points", 0))
		if r.has("rating_after"):
			parts.append(tr("rating %d → %d (%+d)") % [r["rating_before"], r["rating_after"], r["rating_after"] - r["rating_before"]])
	else:
		parts.append(tr("a friendly war: no points or rating"))
	var detail := " · ".join(parts)
	if place == 1:
		Sound.play_later("win", 0.4)
		_end.play_win(tr("Victory!"), tr("You won a war of %d.") % n + " " + detail)
		_say("You conquered the realm in %d rounds." % state.round_number)
	elif place > 0:
		Sound.play_later("lose", 0.4)
		_end.play_lose(tr("Place %d of %d") % [place, n], detail)
		_say(tr("The war is over: you finished in place %d of %d.") % [place, n])
	else:
		_end.play_lose(tr("The war was cancelled"), tr("No result was recorded."))
		_say(tr("The war was cancelled."))


func _online_failed(message: String) -> void:
	_over = true
	if _waiting == null:
		_waiting = Control.new()
		_waiting.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(_waiting)
		var col := Ui.centered_column(_waiting, 14)
		Ui.title(col, tr("Online war"))
		_wait_text = Label.new()
		_wait_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(_wait_text)
		Ui.wrap_to_screen(_wait_text)
		Ui.button(col, tr("Online wars"), _to_lobby)
	_wait_text.text = message


## Leaving a war in progress: confirm, then resign (the player is placed below everyone still fighting).
func _leave_online() -> void:
	var playing := online != null and online.stage in [OnlineWar.Stage.PLAYING, OnlineWar.Stage.CHOOSING] \
		and not _over and (state == null or not state.players[human].eliminated)
	if not playing:
		_to_lobby()
		return
	var ask := ConfirmationDialog.new()
	ask.title = tr("Leave the war?")
	ask.dialog_text = tr("If you leave, you resign: you are placed below everyone still fighting, and your land stays for the others to take.")
	ask.ok_button_text = tr("Resign and leave")
	ask.cancel_button_text = tr("Stay")
	add_child(ask)
	ask.confirmed.connect(func() -> void:
		online.resign()
		await get_tree().create_timer(0.3).timeout
		_to_lobby())
	ask.popup_centered()


func _to_lobby() -> void:
	GameSettings.online_match_id = ""
	get_tree().change_scene_to_file("res://presentation/online_lobby.tscn")
