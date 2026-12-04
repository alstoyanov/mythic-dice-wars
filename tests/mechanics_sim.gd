extends SceneTree
## The measurement of the mythic mechanics (docs/MECHANICS.md §14): plays wars between computer players
## (Warlords and Strategists, random pantheons and gods) under one configuration and writes one record
## per war as JSON, for tools/run_mechanics_sim.py to compare and report.
##   godot --headless --path . -s tests/mechanics_sim.gd -- --config=sites --wars=300 [--seed=1] --out=<file.json>
## Configurations: classic, one mechanic alone (sites, omens, heroes, rites, ages, forge, wonders), mythic
## (all of them), mythic_epic (all, an Epic realm, 6 players). A quarter of the wars are under fog.

const MAX_TURNS := 3000


func _init() -> void:
	var config := "classic"
	var wars := 100
	var seed_base := 1
	var out_path := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--config="):
			config = arg.get_slice("=", 1)
		elif arg.begins_with("--wars="):
			wars = int(arg.get_slice("=", 1))
		elif arg.begins_with("--seed="):
			seed_base = int(arg.get_slice("=", 1))
		elif arg.begins_with("--out="):
			out_path = arg.get_slice("=", 1)
	var war_rules := {}
	var size := "medium"
	var players := 4
	match config:
		"classic":
			pass
		"mythic":
			war_rules = Mechanics.rules_for_preset("mythic")
		"mythic_epic":
			war_rules = Mechanics.rules_for_preset("mythic")
			size = "epic"
			players = 6
		_:
			if not Mechanics.ALL.has(config):
				print("unknown configuration: %s" % config)
				quit(1)
				return
			war_rules = Mechanics.rules_from([config])
	var records: Array = []
	var t0 := Time.get_ticks_msec()
	for i in wars:
		records.append(_war(config, war_rules, size, players, seed_base * 100000 + i))
	var file := FileAccess.open(out_path, FileAccess.WRITE) if out_path != "" else null
	if file != null:
		file.store_string(JSON.stringify({"config": config, "size": size, "players": players, "wars": records}))
		file.close()
	var unfinished := records.filter(func(r: Dictionary) -> bool: return r["winner"] < 0).size()
	print("%s: %d wars, %d unfinished, %d ms" % [config, wars, unfinished, Time.get_ticks_msec() - t0])
	quit(0)


## One war; its record: rounds, the winner's place in the turn order, how it was decided, the gods,
## the mop-up, the leader at round 5, and what each mechanic did.
func _war(config: String, war_rules: Dictionary, size: String, players: int, seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var grid := RealmMap.GRID_HEX if seed_value % 2 == 1 else RealmMap.GRID_SQUARE
	var realm := MapGenerator.generate(rng.randi(), MapGenerator.SIZES[size], 1.3, grid)
	var defs: Array = []
	for k in players:
		var pan: Dictionary = GodCatalog.PANTHEONS[rng.randi_range(0, GodCatalog.PANTHEONS.size() - 1)]
		var prim := GodCatalog.gods_of(pan["id"], GodCatalog.PRIMARY)
		var sec := GodCatalog.gods_of(pan["id"], GodCatalog.SECONDARY)
		defs.append({"name": "AI %d" % k, "pantheon": pan["id"],
			"primary": prim[rng.randi_range(0, prim.size() - 1)]["id"],
			"secondary": sec[rng.randi_range(0, sec.size() - 1)]["id"],
			"is_ai": true, "ai_level": rng.randi_range(1, 2)})
	var fog := seed_value % 4 == 3
	var state := MatchState.create(realm, defs, rng, "milestone", true, PackedInt32Array(), war_rules, fog)
	var n := state.map.count()
	var rec := {"config": config, "seed": seed_value, "fog": fog, "players": state.players.size(),
		"gods": state.players.map(func(p: MatchState.PlayerState) -> Array: return [p.primary, p.secondary]),
		"pantheons": state.players.map(func(p: MatchState.PlayerState) -> String: return p.pantheon),
		"winner": -1, "rounds": 0, "decided": "", "half_round": {}, "lead_r5": -1,
		"sites_r6": [], "hero_r8": [], "hero_falls": 0, "flood_lost": 0, "forged": {"bronze": 0, "fury": 0},
		"wonder_captures": 0, "captured_wonder_r8": [], "rites": [], "hero_max": []}
	var half := {}  # player -> first round they held half the land
	var snap_round := [0]
	var counter := {"falls": 0, "flood": 0, "captures": 0}
	var on_result := func(action: Dictionary, r: Dictionary) -> void:
		match str(action.get("kind", "")):
			"forge":
				rec["forged"][r["kind"]] += 1
			"attack":
				for e: Dictionary in r.get("events", []):
					if e["type"] == "hero_fell":
						counter["falls"] += 1
					elif e["type"] == "wonder_taken" and state.players[e["player"]].pantheon != e["pantheon"]:
						counter["captures"] += 1
			"end":
				for e: Dictionary in r.get("events", []):
					if e["type"] == "flood":
						for t in e["losses"]:
							counter["flood"] += e["losses"][t]
	var turns := 0
	while state.winner() < 0 and turns < MAX_TURNS:
		AiPlayer.play_turn(state, rng, on_result)
		turns += 1
		for p in state.alive_players():
			if not half.has(p) and state.territories_of(p).size() * 2 >= n:
				half[p] = state.round_number
		if state.round_number != snap_round[0]:
			snap_round[0] = state.round_number
			if state.round_number == 5:
				rec["lead_r5"] = _leader(state)
			if state.round_number == 6 and not state.sites.is_empty():
				rec["sites_r6"] = state.players.map(func(p: MatchState.PlayerState) -> Dictionary:
					var held := {}
					for t: int in state.sites:
						if state.owners[t] == p.index:
							held[state.sites[t]] = held.get(state.sites[t], 0) + 1
					return held)
			if state.round_number == 8:
				if state.has_rule(Mechanics.HEROES):
					rec["hero_r8"] = state.players.map(func(p: MatchState.PlayerState) -> int:
						return p.hero_level if not p.eliminated else 0)
				if not state.wonders.is_empty():
					rec["captured_wonder_r8"] = state.players.map(func(p: MatchState.PlayerState) -> bool:
						for t: int in state.wonders:
							if state.owners[t] == p.index and state.wonders[t] != p.pantheon:
								return true
						return false)
	rec["winner"] = state.winner()
	rec["rounds"] = state.round_number
	rec["decided"] = "calendar" if state.decided_winner >= 0 else ("conquest" if state.winner() >= 0 else "unfinished")
	rec["half_round"] = half.get(state.winner(), -1)
	rec["hero_falls"] = counter["falls"]
	rec["flood_lost"] = counter["flood"]
	rec["wonder_captures"] = counter["captures"]
	rec["rites"] = state.players.map(func(p: MatchState.PlayerState) -> Array: return p.rites)
	rec["hero_max"] = state.players.map(func(p: MatchState.PlayerState) -> int: return p.hero_level)
	return rec


static func _leader(state: MatchState) -> int:
	var best := -1
	var most := -1
	var tie := false
	for p in state.alive_players():
		var k := state.territories_of(p).size()
		if k > most:
			most = k
			best = p
			tie = false
		elif k == most:
			tie = true
	return -1 if tie else best
