class_name AiPlayer
extends RefCounted
## The computer's choices: which attack to make next (or none, to end the turn), when to cast a
## miracle, and with the mythic mechanics (docs/MECHANICS.md) which site to build, which rite to buy,
## which die to forge and where the hero marches. Stateless; works on a MatchState. choose_action gives the next of all of
## these; play_turn plays a whole turn (the simulations).
##
## Levels: 0 Novice (takes any fair-looking fight, sometimes stops early), 1 Warlord (good odds, joins
## its regions), 2 Strategist (also weighs the counter-attack and guards its largest region).
##
## Fog of war (MatchState.fog): a computer player reads only what it can see, its own territories
## and their neighbours, like the human. Its attacks and miracles only ever involve those; for a
## territory further away (the Strategist's look past a conquest) it assumes the average stack it
## can see (_seen_dice). The territory counts in the player list are public, as for the human.

const LEVEL_NAMES := ["Novice", "Warlord", "Strategist"]
const MIN_CHANCE := [0.5, 0.57, 0.6]
## How much more a computer player wants a sacred ground (more with its site standing: taking it razes
## a rival's site), the Oracle's, or an attack led by its hero (MECHANICS.md §3.5, §5.4).
const SITE_SCORE := 0.04
const BUILT_SCORE := 0.04
const ORACLE_SCORE := 0.08
const HERO_SCORE := 0.04


## The next thing to do, or {} to end the turn: {kind: "miracle", god, target} | {kind: "build", target} |
## {kind: "rite", rite} | {kind: "forge", die, target} | {kind: "march", to} | {kind: "attack", from, to}.
static func choose_action(state: MatchState, rng: RandomNumberGenerator) -> Dictionary:
	var m := choose_miracle(state, rng)
	if not m.is_empty():
		return {"kind": "miracle", "god": m["god"], "target": m["target"]}
	var b := choose_build(state)
	if b >= 0:
		return {"kind": "build", "target": b}
	var r := choose_rite(state)
	if r != "":
		return {"kind": "rite", "rite": r}
	var f := choose_forge(state)
	if not f.is_empty():
		return {"kind": "forge", "die": f["die"], "target": f["target"]}
	var to := choose_march(state)
	if to >= 0:
		return {"kind": "march", "to": to}
	var choice := choose_attack(state, rng)
	if not choice.is_empty():
		return {"kind": "attack", "from": choice[0], "to": choice[1]}
	return {}


## Does `action` (choose_action) on the state; returns what the state returned.
static func apply(state: MatchState, action: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	match str(action.get("kind", "")):
		"miracle":
			return state.cast_miracle(action["god"], action["target"])
		"build":
			return state.build(action["target"])
		"rite":
			return state.buy_rite(action["rite"])
		"forge":
			return state.forge(action["die"], action["target"])
		"march":
			return state.march(action["to"])
		"attack":
			return state.attack(action["from"], action["to"], rng)
	return {}


## Plays the current computer player's whole turn and ends it (unless the war ends first). `on_result`
## (optional) is called with every action and its result, then with {"kind": "end"} and end_turn's.
static func play_turn(state: MatchState, rng: RandomNumberGenerator, on_result: Callable = Callable()) -> void:
	var guard := 0
	while guard < 240 and state.winner() < 0:
		guard += 1
		var action := choose_action(state, rng)
		if action.is_empty():
			break
		var r := apply(state, action, rng)
		if on_result.is_valid():
			on_result.call(action, r)
	if state.winner() < 0:
		var r := state.end_turn(rng)
		if on_result.is_valid():
			on_result.call({"kind": "end"}, r)


## The best attack as [from, to], or [] to end the turn.
static func choose_attack(state: MatchState, rng: RandomNumberGenerator) -> Array:
	var p := state.current
	var level: int = state.players[p].ai_level
	if level == 0 and state.attacks_this_turn > 0 and rng.randf() < 0.15:
		return []
	var main_region := {}
	for t in state.largest_region_cells(p):
		main_region[t] = true
	var leader := _leader(state, p)
	var guess := _unseen_guess(state, p)
	var flood_soon := _flood_soon(state)
	var calendar_push := _calendar_push(state, p)
	var best: Array = []
	var best_score := -INF
	for from in state.territories_of(p):
		if state.dice[from] < 2:
			continue
		var cap := state.cap_of(from)
		var hero_here := state.champion_at(from) == Forge.HERO
		for to in state.targets_from(from):
			if not state.can_attack(from, to):
				continue
			var chance := DiceOdds.attack_chance(state, from, to)
			var score := chance
			# A full stack that cannot grow anyway should be used.
			if state.dice[from] >= cap:
				score += 0.08
			if state.sites.has(to):
				score += ORACLE_SCORE if state.sites[to] == HolySites.ORACLE else SITE_SCORE
				if state.built.has(to):
					score += BUILT_SCORE
			if hero_here:
				score += HERO_SCORE
			if level >= 1:
				if _joins_region(state, p, to, main_region):
					score += 0.12
				if state.owners[to] == leader:
					score += 0.04
				if state.dice[to] == 1:
					score += 0.03
			if level >= 2:
				score -= _exposure(state, p, from, to, guess) * 0.25
				# Do not strip the main region's only big defender of a border.
				if main_region.has(from) and _threat(state, p, from) > 0 and state.dice[from] < cap:
					score -= 0.05
			var need: float = MIN_CHANCE[level]
			if flood_soon and state.dice[from] >= Ages.FLOOD_MIN:
				need -= 0.1  # use it before the flood takes it
			if calendar_push:
				need -= 0.1
			if chance < need and not (state.dice[from] >= cap and chance >= 0.45):
				continue
			score += rng.randf() * (0.08 if level == 0 else 0.02)
			if score > best_score:
				best_score = score
				best = [from, to]
	if best.is_empty() and state.attacks_this_turn == 0 and _desperate(state, p):
		return _boldest_attack(state, 0.3 if state.round_number <= 80 else 0.0)
	return best


## Nothing worth attacking, but waiting gains nothing either: the stacks are (nearly) full, or the
## war has dragged on. Then the best fight on offer is taken (after round 80 even a poor one), so
## a war cannot stall.
static func _desperate(state: MatchState, p: int) -> bool:
	var own := state.territories_of(p)
	var room := 0
	for t in own:
		room += state.cap_of(t)
	return state.round_number > 60 or float(state.total_dice(p)) >= room * 0.85


static func _boldest_attack(state: MatchState, min_chance: float) -> Array:
	var best: Array = []
	var best_chance := min_chance
	for from in state.territories_of(state.current):
		for to in state.targets_from(from):
			if state.can_attack(from, to):
				var chance := DiceOdds.attack_chance(state, from, to)
				if chance > best_chance:
					best_chance = chance
					best = [from, to]
	return best


## The flood comes within two rounds (Ages): big stacks should fight now.
static func _flood_soon(state: MatchState) -> bool:
	if state.age != Ages.WOOD:
		return false
	var next := state.next_age_round()
	return next > 0 and next - state.round_number <= 2


## The calendar ends within two rounds and player `p` is not leading in lands: attack more readily.
static func _calendar_push(state: MatchState, p: int) -> bool:
	var left := state.rounds_to_calendar_end()
	if left < 0 or left > 2:
		return false
	var mine := state.territories_of(p).size()
	for q in state.alive_players():
		if q != p and state.territories_of(q).size() >= mine:
			return true
	return false


## A miracle worth casting now, as {god, target}, or {}.
static func choose_miracle(state: MatchState, rng: RandomNumberGenerator) -> Dictionary:
	var p := state.current
	for god_id in state.miracle_gods(p):
		if state.miracle_block_reason(god_id) != "":
			continue
		var m := state.miracle_of(god_id)
		var best := -1
		var best_score := -INF
		for t in state.owners.size():
			if state.miracle_block_reason(god_id, t) != "":
				continue
			var score := 0.0
			match m["kind"]:
				"smite":  # the strongest enemy stack touching our land
					var touches := false
					for nb in state.map.neighbors(t):
						if state.owners[nb] == p:
							touches = true
					if not touches:
						continue
					score = state.dice[t]
				"bless", "ward":  # our most threatened border
					var threat := _threat(state, p, t)
					if threat <= 0:
						continue
					score = threat + (0.5 if m["kind"] == "bless" else 0.0) * state.dice[t]
			score += rng.randf() * 0.1
			if score > best_score:
				best_score = score
				best = t
		if best >= 0:
			return {"god": god_id, "target": best}
	return {}


## The favour a player keeps for their own miracles (the costliest one they have), so a rite or a
## forged die does not leave them unable to cast it.
static func _favour_kept(state: MatchState, p: int) -> int:
	var keep := 0
	for id in state.miracle_gods(p):
		keep = maxi(keep, int(state.miracle_of(id).get("cost", 0)))
	return keep


## The branch of rites a player prefers, by what their gods give (MECHANICS.md §6.3).
static func preferred_branch(state: MatchState, p: int) -> String:
	var player := state.players[p]
	var attack := 0.0
	var hearth := 0.0
	var mystic := 0.0
	for id in [player.primary, player.secondary]:
		var g := GodCatalog.god(id)
		var boon: Dictionary = g.get("boon", {})
		if boon.has("miracle"):
			mystic += 2.0
		for key in boon:
			if key in ["attack_bonus", "first_attack_bonus", "underdog_bonus", "full_stack_bonus", "conquest_bonus",
					"attack_wins_ties", "reroll_ones_attack", "min_attack_face"]:
				attack += 1.0
			elif key in ["defense_bonus", "defend_reward", "reinforce_bonus", "smart_reinforce", "max_dice_bonus",
					"reroll_ones_defense"]:
				hearth += 1.0
	if mystic >= attack and mystic >= hearth and mystic > 0.0:
		return "mysteries"
	return "war" if attack >= hearth else "hearth"


## The rite to buy now ("" for none): the next of the preferred branch, then the others, keeping the
## favour for the player's own miracle.
static func choose_rite(state: MatchState) -> String:
	if not state.has_rule(Mechanics.RITES):
		return ""
	var p := state.current
	var player := state.players[p]
	if player.rite_this_turn:
		return ""
	var budget := player.favor - _favour_kept(state, p)
	var first := preferred_branch(state, p)
	var order: Array = [first]
	for b in Rites.BRANCHES:
		if b != first:
			order.append(b)
	var has_miracle_kind := ""
	for id in state.miracle_gods(p):
		has_miracle_kind = str(state.miracle_of(id).get("kind", ""))
	for branch: String in order:
		for tier in [1, 2, 3]:
			var options := Rites.of_branch(branch, tier)
			var owned := options.filter(func(r: Dictionary) -> bool: return player.rites.has(r["id"]))
			if not owned.is_empty():
				continue  # this tier is done; look at the next
			# Tier 2: the first option, or for Mysteries the miracle the player lacks.
			var pick: Dictionary = options[0]
			if branch == "mysteries" and tier == 2 and has_miracle_kind == "smite":
				pick = options[1]
			if Rites.cost(pick["id"]) <= budget and state.rite_block_reason(pick["id"]) == "":
				return pick["id"]
			break  # this branch waits for favour; the next branch may be cheaper
	return ""


## A sacred ground of the current player's to build on now, or -1: a Temple first (it pays every turn);
## keeping the favour for their miracles. Above the Novice, not on a ground a rival stack next to it
## could take this turn (it would only be razed again).
static func choose_build(state: MatchState) -> int:
	if not state.has_rule(Mechanics.SITES):
		return -1
	var p := state.current
	var spare := state.players[p].favor - _favour_kept(state, p)
	var best := -1
	for t: int in state.sites:
		if state.owners[t] != p or state.built.has(t) or int(HolySites.BUILD_COST.get(state.sites[t], 999)) > spare:
			continue
		if state.build_block_reason(t) != "":
			continue
		if state.players[p].ai_level >= 1 and _threat(state, p, t) > 0:
			continue
		if best < 0 or state.sites[t] == HolySites.TEMPLE:
			best = t
	return best


## A die to forge now, {die, target}, or {}: once the rites are bought (or there are none), a bronze die
## on the strongest border stack, or a fury die on a stack whose best target is bigger than itself.
static func choose_forge(state: MatchState) -> Dictionary:
	if not state.has_rule(Mechanics.FORGE):
		return {}
	var p := state.current
	var player := state.players[p]
	if player.forged_this_turn:
		return {}
	if state.has_rule(Mechanics.RITES) and player.rites.size() < 3:
		return {}  # rites first: they last
	if player.favor - _favour_kept(state, p) < state.forge_cost(p):
		return {}
	var best := -1
	for t in state.territories_of(p):
		if state.champions.has(t) or state.dice[t] < 3 or not state.is_border(t):
			continue
		if best < 0 or state.dice[t] > state.dice[best]:
			best = t
	if best < 0:
		return {}
	var die := Forge.BRONZE
	var biggest := 0
	for nb in state.map.neighbors(best):
		if state.owners[nb] != p:
			biggest = maxi(biggest, state.dice[nb])
	if biggest > state.dice[best]:
		die = Forge.FURY
	if state.forge_block_reason(die, best) != "":
		return {}
	return {"die": die, "target": best}


## Where the hero should march (a territory), or -1: a hero with no enemy beside it moves one step toward
## the nearest border.
static func choose_march(state: MatchState) -> int:
	if not state.has_rule(Mechanics.HEROES) or state.march_block_reason() != "":
		return -1
	var p := state.current
	var at := state.hero_at(p)
	if at < 0 or state.is_border(at):
		return -1
	# Breadth-first over our own land from the hero to the nearest border territory.
	var came := {at: -1}
	var queue: Array[int] = [at]
	var head := 0
	var goal := -1
	while head < queue.size():
		var t := queue[head]
		head += 1
		if t != at and state.is_border(t):
			goal = t
			break
		for nb in state.map.neighbors(t):
			if state.owners[nb] == p and not came.has(nb):
				came[nb] = t
				queue.append(nb)
	if goal < 0:
		return -1
	var step := goal
	while came[step] != at:
		step = came[step]
	return step if state.march_block_reason(step) == "" else -1


## The player with the most territories (other than `p`).
static func _leader(state: MatchState, p: int) -> int:
	var best := -1
	var most := -1
	for q in state.alive_players():
		if q == p:
			continue
		var n := state.territories_of(q).size()
		if n > most:
			most = n
			best = q
	return best


## Would taking `to` connect a territory of ours that is not in the main region to it?
static func _joins_region(state: MatchState, p: int, to: int, main_region: Dictionary) -> bool:
	var touches_main := false
	var touches_other := false
	for nb in state.map.neighbors(to):
		if state.owners[nb] != p:
			continue
		if main_region.has(nb):
			touches_main = true
		else:
			touches_other = true
	return touches_main and touches_other


## The dice of territory `t` as player `p` knows them: the real count if `p` can see it, else `guess`.
static func _seen_dice(state: MatchState, p: int, t: int, guess: float) -> float:
	return float(state.dice[t]) if state.can_see(p, t) else guess


## Under fog: the average enemy stack that player `p` can see (3 if none), its guess for the rest.
static func _unseen_guess(state: MatchState, p: int) -> float:
	var total := 0
	var n := 0
	for t in state.owners.size():
		if state.owners[t] != p and state.can_see(p, t):
			total += state.dice[t]
			n += 1
	return float(total) / n if n > 0 else 3.0


## How many more dice than ours the strongest enemy next to territory `t` has (0 if none).
static func _threat(state: MatchState, p: int, t: int) -> int:
	var worst := 0
	for nb in state.map.neighbors(t):
		if state.owners[nb] != p:
			worst = maxi(worst, state.dice[nb] - state.dice[t] + 1)
	return worst


## 0..1: how exposed the conquered territory (with dice-1 dice) and the emptied source would be.
## The conquered territory's other neighbours may lie in the fog: `guess` stands in for their dice.
static func _exposure(state: MatchState, p: int, from: int, to: int, guess: float) -> float:
	var moved := state.dice[from] - 1
	var danger := 0
	for nb in state.map.neighbors(to):
		if state.owners[nb] != p and nb != to and _seen_dice(state, p, nb, guess) > moved:
			danger += 1
	for nb in state.map.neighbors(from):
		if state.owners[nb] != p and nb != to and state.dice[nb] >= 3:
			danger += 1
	return clampf(danger / 4.0, 0.0, 1.0)
