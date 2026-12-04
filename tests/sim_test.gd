extends SceneTree
## Headless check of the rules and the computer players: plays whole matches between computer
## players with random pantheons and gods, and fails if a match breaks a rule or does not finish.
## Every other pair of matches is played under fog of war, and a check makes sure the computer's
## choices never depend on territories it cannot see.
## Then checks the turn order is fair (the head start): the first of two players must win 35–65%.
## First, every campaign board (docs/CAMPAIGNS.md) is checked in both orientations, and a war between
## computer players is played on every wide one, with that battle's rivals, starting lands and fog.
##   godot --headless --path . -s tests/sim_test.gd [-- --matches=40 --seats=100]  (--seats=0 skips it)

const MAX_TURNS := 3000


func _init() -> void:
	var matches := 40
	var seats := 100
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--matches="):
			matches = int(arg.get_slice("=", 1))
		if arg.begins_with("--seats="):
			seats = int(arg.get_slice("=", 1))
	var failures := 0 if _test_oath_after_awakening() else 1
	if not _test_fog_blindness():
		failures += 1
	failures += _test_campaigns()
	var wins := {}
	var god_wins := {}
	var god_games := {}
	var total_turns := 0
	var mythic_wars := 0
	var t0 := Time.get_ticks_msec()
	for i in matches:
		var rng := RandomNumberGenerator.new()
		rng.seed = 1000 + i
		var sizes := ["small", "medium", "large"]
		var size: String = sizes[i % 3]
		var players := 2 + i % 7
		var grid := RealmMap.GRID_HEX if i % 2 == 1 else RealmMap.GRID_SQUARE
		var realm := MapGenerator.generate(rng.randi(), MapGenerator.SIZES[size], [1.6, 0.8, 1.2][i % 3], grid)
		if not _check_map(realm, MapGenerator.SIZES[size]):
			failures += 1
			continue
		var defs: Array = []
		for k in players:
			var pan: Dictionary = GodCatalog.PANTHEONS[rng.randi_range(0, GodCatalog.PANTHEONS.size() - 1)]
			var prim := GodCatalog.gods_of(pan["id"], GodCatalog.PRIMARY)
			var sec := GodCatalog.gods_of(pan["id"], GodCatalog.SECONDARY)
			defs.append({"name": "AI %d" % k, "pantheon": pan["id"],
				"primary": prim[rng.randi_range(0, prim.size() - 1)]["id"],
				"secondary": sec[rng.randi_range(0, sec.size() - 1)]["id"],
				"is_ai": true, "ai_level": rng.randi_range(0, 2)})
		# Every fourth war with the mythic mechanics (docs/MECHANICS.md), fog on in half of those.
		var mythic := i % 4 == 1
		var war_rules := Mechanics.rules_for_preset("mythic") if mythic else {}
		if mythic:
			mythic_wars += 1
		var state := MatchState.create(realm, defs, rng, "milestone" if i % 2 == 0 else "start", true,
			PackedInt32Array(), war_rules, i % 4 >= 2 or (mythic and i % 8 == 1))
		for d in defs:
			for g in [d["primary"], d["secondary"]]:
				god_games[g] = god_games.get(g, 0) + 1.0 / players  # a fair share of a win
		var turns := 0
		var broken := [false]
		while state.winner() < 0 and turns < MAX_TURNS and not broken[0]:
			AiPlayer.play_turn(state, rng, func(_action: Dictionary, _r: Dictionary) -> void:
				if not broken[0] and not _check_state(state):
					broken[0] = true)
			turns += 1
		if broken[0]:
			failures += 1
		total_turns += turns
		var w := state.winner()
		if w < 0:
			print("match %d (%s, %d players) did not finish after %d turns" % [i, size, players, turns])
			failures += 1
			continue
		var pw := state.players[w]
		wins[pw.pantheon] = wins.get(pw.pantheon, 0) + 1
		god_wins[pw.primary] = god_wins.get(pw.primary, 0) + 1
		god_wins[pw.secondary] = god_wins.get(pw.secondary, 0) + 1
	print("%d matches (%d with the mythic mechanics), %d failures, %.1f turns on average, %d ms" % [matches, mythic_wars, failures,
		float(total_turns) / matches, Time.get_ticks_msec() - t0])
	print("wins by pantheon: ", wins)
	print("god: wins / fair share (1.00 = average)")
	var ids: Array = god_games.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return god_wins.get(a, 0) / god_games[a] > god_wins.get(b, 0) / god_games[b])
	for id in ids:
		print("  %-14s %5.2f  (%d wins)" % [id, god_wins.get(id, 0) / god_games[id], god_wins.get(id, 0)])
	if seats > 0 and not _test_turn_order(seats):
		failures += 1
	quit(1 if failures > 0 else 0)


## Fog of war: the computer may not use what it cannot see. In wars under fog, at many moments, the
## dice on every territory the current player cannot see are scrambled; its next attack and miracle
## must stay the same (same random numbers). Also checks that it attacks only territories it sees.
func _test_fog_blindness() -> bool:
	var checks := 0
	for i in 12:
		var rng := RandomNumberGenerator.new()
		rng.seed = 4242 + i
		var realm := MapGenerator.generate(rng.randi(), MapGenerator.SIZES["medium"], 1.2,
			RealmMap.GRID_HEX if i % 2 == 1 else RealmMap.GRID_SQUARE)
		var defs: Array = []
		for k in 4:
			var pan: Dictionary = GodCatalog.PANTHEONS[(i + k) % GodCatalog.PANTHEONS.size()]
			var prim := GodCatalog.gods_of(pan["id"], GodCatalog.PRIMARY)
			var sec := GodCatalog.gods_of(pan["id"], GodCatalog.SECONDARY)
			defs.append({"name": "AI %d" % k, "pantheon": pan["id"], "primary": prim[k % prim.size()]["id"],
				"secondary": sec[k % sec.size()]["id"], "is_ai": true, "ai_level": k % 3})
		var state := MatchState.create(realm, defs, rng, "start", true, PackedInt32Array(),
			Mechanics.rules_for_preset("mythic") if i % 2 == 0 else {}, true)
		for turn in 40:
			if state.winner() >= 0:
				break
			var p := state.current
			for step in 30:
				if state.winner() >= 0:
					break
				var seed_now := rng.randi()
				var first := _ai_choices(state, seed_now)
				var real := state.dice.duplicate()
				var scramble := RandomNumberGenerator.new()
				scramble.seed = seed_now + 1
				for t in state.owners.size():
					if not state.can_see(p, t):
						state.dice[t] = scramble.randi_range(1, state.cap_of(t))
				var second := _ai_choices(state, seed_now)
				state.dice = real
				checks += 1
				if str(first) != str(second):
					print("fog test: the AI's choice changed with dice it cannot see: %s vs %s" % [first, second])
					return false
				var action: Dictionary = first
				if action.is_empty():
					break
				if action["kind"] == "attack" and not state.can_see(p, action["to"]):
					print("fog test: the AI attacked a territory it cannot see")
					return false
				AiPlayer.apply(state, action, rng)
			if state.winner() < 0:
				state.end_turn(rng)
	print("fog test: ok (%d choices checked)" % checks)
	return true


## The current computer player's next action, with the random numbers fixed by `seed_value`.
static func _ai_choices(state: MatchState, seed_value: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return AiPlayer.choose_action(state, r)


## The first-mover advantage: without the head start the first of two players wins about 80%.
## Plays `per` wars of 2 and of 4 Warlords (medium realm) and prints the wins by place in the turn
## order; fails if the first of two players wins outside 35–65% (fair 50%).
func _test_turn_order(per: int) -> bool:
	var ok := true
	for players in [2, 4]:
		var wins: Array[int] = []
		wins.resize(players)
		for i in per:
			var rng := RandomNumberGenerator.new()
			rng.seed = 90000 + players * 1000 + i
			var grid := RealmMap.GRID_HEX if i % 2 == 1 else RealmMap.GRID_SQUARE
			var realm := MapGenerator.generate(rng.randi(), MapGenerator.SIZES["medium"], 1.2, grid)
			var defs: Array = []
			for k in players:
				var pan: Dictionary = GodCatalog.PANTHEONS[rng.randi_range(0, GodCatalog.PANTHEONS.size() - 1)]
				var prim := GodCatalog.gods_of(pan["id"], GodCatalog.PRIMARY)
				var sec := GodCatalog.gods_of(pan["id"], GodCatalog.SECONDARY)
				defs.append({"name": "AI %d" % k, "pantheon": pan["id"],
					"primary": prim[rng.randi_range(0, prim.size() - 1)]["id"],
					"secondary": sec[rng.randi_range(0, sec.size() - 1)]["id"], "is_ai": true, "ai_level": 1})
			var state := MatchState.create(realm, defs, rng)
			var turns := 0
			while state.winner() < 0 and turns < MAX_TURNS:
				AiPlayer.play_turn(state, rng)
				turns += 1
			if state.winner() >= 0:
				wins[state.winner()] += 1
		var line := "turn order, %d players, wins by place:" % players
		for k in players:
			line += "  #%d %.0f%%" % [k + 1, 100.0 * wins[k] / per]
		print(line, "  (fair %.0f%%)" % (100.0 / players))
		var first := float(wins[0]) / per
		if players == 2 and (first < 0.35 or first > 0.65):
			print("turn order is unfair: the first of two players won %.0f%%" % (100.0 * first))
			ok = false
	return ok


## Every campaign board: it loads, has its territories, all connected, none smaller than the generator
## allows, no obstacle inside a territory; a regions start gives every side its share; and a war on the
## wide board ends. Returns the failures.
func _test_campaigns() -> int:
	var failures := 0
	var wars := 0
	var t0 := Time.get_ticks_msec()
	for c in CampaignCatalog.CAMPAIGNS:
		for i in CampaignCatalog.BATTLES:
			var label := "%s %d" % [c["id"], i + 1]
			for tall in [false, true]:
				var m := CampaignCatalog.load_map(c["id"], i, tall)
				var expected: int = MapGenerator.SIZES[CampaignCatalog.size_of(c["id"], i)]
				if m == null or not _check_map(m, expected):
					print("campaign board %s %s is missing or broken" % [label, "tall" if tall else "wide"])
					failures += 1
					continue
				for t in m.territories:
					if t.cells.size() < MapGenerator.MIN_TERRITORY_CELLS:
						print("%s: territory %d has %d cells" % [label, t.id, t.cells.size()])
						failures += 1
					for cell in t.cells:
						if m.obstacle_at(cell) != "":
							print("%s: an obstacle inside territory %d" % [label, t.id])
							failures += 1
				if m.grid != CampaignCatalog.battle_grid(i):
					print("%s: the board is %s, the battle wants %s" % [label, m.grid, CampaignCatalog.battle_grid(i)])
					failures += 1
			var rng := RandomNumberGenerator.new()
			rng.seed = 77 + i
			var g: Array = [GodCatalog.gods_of(c["player"], GodCatalog.PRIMARY)[i % 3]["id"],
				GodCatalog.gods_of(c["player"], GodCatalog.SECONDARY)[(i + 1) % 3]["id"]]
			var state := CampaignCatalog.create_match(c["id"], i, false, g[0], g[1], 1, rng)
			if state == null:
				failures += 1
				continue
			var sides := state.players.size()
			if CampaignCatalog.battle_regions(i):
				for p in state.players:
					var own := state.territories_of(p.index).size()
					if absi(own * sides - state.map.count()) > sides:
						print("%s: a side starts with %d of %d territories" % [label, own, state.map.count()])
						failures += 1
			for p in state.players:
				p.is_ai = true
				p.ai_level = 1
			var turns := 0
			while state.winner() < 0 and turns < MAX_TURNS:
				AiPlayer.play_turn(state, rng)
				turns += 1
			wars += 1
			if state.winner() < 0:
				print("%s: the war did not finish after %d turns" % [label, turns])
				failures += 1
	print("campaign boards: %d wars, %d failures, %d ms" % [wars, failures, Time.get_ticks_msec() - t0])
	return failures


func _check_map(m: RealmMap, expected: int) -> bool:
	if m.count() != expected:
		print("%s map has %d territories, expected %d" % [m.grid, m.count(), expected])
		return false
	for t in m.territories:
		if t.cells.is_empty() or t.neighbors.is_empty():
			print("territory %d has no cells or no neighbours" % t.id)
			return false
		if m.territory_at(t.center) != t.id:
			print("territory %d: centre outside" % t.id)
			return false
	# every territory reachable from the first
	var seen := {0: true}
	var stack := [0]
	while not stack.is_empty():
		var t: int = stack.pop_back()
		for nb in m.neighbors(t):
			if not seen.has(nb):
				seen[nb] = true
				stack.append(nb)
	if seen.size() != m.count():
		print("map not connected")
		return false
	return true


func _check_state(s: MatchState) -> bool:
	for t in s.owners.size():
		if s.dice[t] < 1 or s.dice[t] > s.cap_of(t):
			print("territory %d has %d dice (cap %d)" % [t, s.dice[t], s.cap_of(t)])
			return false
	# The mythic mechanics: champions on real territories, one hero per player at most, sites and
	# wonders on real territories, a hero that is down is not on the map.
	var heroes := {}
	for t: int in s.champions:
		if t < 0 or t >= s.owners.size():
			print("a champion die off the map: %d" % t)
			return false
		if s.champions[t] == Forge.HERO:
			var o := s.owners[t]
			if heroes.has(o):
				print("player %d has two heroes" % o)
				return false
			heroes[o] = true
			if s.players[o].hero_down > 0:
				print("player %d's hero is both down and on the map" % o)
				return false
	for t: int in s.sites:
		if t < 0 or t >= s.owners.size():
			print("a site off the map: %d" % t)
			return false
	for t: int in s.wonders:
		if t < 0 or t >= s.owners.size():
			print("a wonder off the map: %d" % t)
			return false
	return true


## Regression: a secondary god with an attack limit (Tyr: 4 per turn) wakes after a turn of many attacks;
## the player must still be able to attack (the limit counts from the moment the god wakes).
func _test_oath_after_awakening() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var realm := MapGenerator.generate(rng.randi(), 18, 1.6)
	var defs: Array = [
		{"name": "A", "pantheon": "norse", "primary": "odin", "secondary": "tyr"},
		{"name": "B", "pantheon": "greek", "primary": "athena", "secondary": "ares"}]
	var state := MatchState.create(realm, defs, rng)
	var me := state.current
	state.players[me].conquests = MatchState.AWAKEN_CONQUESTS - 1
	state.attacks_this_turn = 6
	for from in state.territories_of(me):
		for to in state.map.neighbors(from):
			if state.owners[to] != me:
				state.dice[from] = 8
				state.dice[to] = 1
				var r := state.attack(from, to, rng)
				if not r["won"] or not r["awakened"]:
					print("oath test: setup attack did not win and wake Tyr")
					return false
				if state.attacks_left(me) != 4:
					print("oath test: %d attacks left after Tyr woke, expected 4" % state.attacks_left(me))
					return false
				print("oath test: ok")
				return true
	print("oath test: no attack found")
	return false
