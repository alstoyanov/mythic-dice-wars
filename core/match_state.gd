class_name MatchState
extends RefCounted
## The rules and the state of one match: who owns which territory, how many dice stand on it, and
## each player's gods, favour and reserve. Pure logic (no nodes, no drawing): the screens call
## attack(), cast_miracle(), end_turn() (and with the mythic mechanics buy_rite(), forge(), march(), build())
## and animate the dictionaries they return.
## All randomness comes from the RandomNumberGenerator passed in, so a seed replays a match.
##
## The mythic mechanics (docs/MECHANICS.md) are switched on by `rules` ({mechanic id: true}, see
## Mechanics); with none the rules are Classic. Every mechanic reaches the rules the way the gods do, as
## effect parts (_parts: [label, {effect key: value}]), or where a place matters: reinforcement_preview
## (Temples), attack_modifiers (hero), can_see (Oracle), _roll (champion dice).

const BASE_MAX_DICE := 8
const RESERVE_CAP := 30
const FAVOR_CAP := 12
## Secondary gods wake after this many conquests (when awakening is "milestone").
const AWAKEN_CONQUESTS := 4
const START_DICE_PER_TERRITORY := 3  # on average, including the one every territory starts with
## The head start (against the first-mover advantage): before the first turn, the player who moves
## k-th of n gets this share × (k - 1) / (n - 1) of one reinforcement, so the last player gets about
## two thirds of a turn's dice and the first player none. Tuned by AI-vs-AI wars (GAME_DESIGN §12.4).
const HEAD_START_SHARE := 0.66

const FLAG_KEYS := ["reroll_ones_attack", "reroll_ones_defense", "attack_wins_ties", "defense_loses_ties",
	"smart_reinforce", "no_reserve", "no_attack_stronger", "no_miracles"]


class PlayerState extends RefCounted:
	var index: int
	var name: String
	var pantheon: String
	var primary: String
	var secondary: String
	var secondary_awake: bool = false
	var is_ai: bool = false
	var ai_level: int = 1
	var reserve: int = 0
	var favor: int = 0
	var conquests: int = 0
	var eliminated: bool = false
	var color_index: int = 0
	var head_start: int = 0  ## extra dice received before the first turn (see HEAD_START_SHARE)
	var effects: Dictionary = {}  ## the merged effect parts (gods, rites, age, omen), see MatchState._parts
	var miracles_used: Array[String] = []  ## gods (and rites) whose miracle was cast this turn
	# Heroes (MECHANICS.md §5)
	var hero_xp: int = 0
	var hero_level: int = 1
	var hero_down: int = -1  ## turns of its owner until a fallen hero returns; -1: on the map (or no heroes)
	var marched: bool = false  ## the hero took command of another stack this turn
	# Rites (§6) and forged dice (§9)
	var rites: Array[String] = []
	var rite_this_turn: bool = false
	var forged_this_turn: bool = false
	var bane_lifted: bool = false  ## Apotheosis: the secondary god's bane no longer applies


var map: RealmMap
var owners: PackedInt32Array = PackedInt32Array()
var dice: PackedInt32Array = PackedInt32Array()
var players: Array[PlayerState] = []
var current: int = 0
var turn: int = 1  ## counts every player's turn
var round_number: int = 1
var attacks_this_turn: int = 0
## Attacks made this turn before the current player's secondary god woke: an attack limit (Tyr,
## Anubis, Ereshkigal) counts only the attacks after it, so waking never ends the turn at once.
var attacks_before_awakening: int = 0
var conquests_this_turn: int = 0
## "milestone" (secondary gods wake after AWAKEN_CONQUESTS conquests) or "start".
var awakening: String = "milestone"
## territory -> {"player": p, "bonus": n}: Guanyin's ward, until that player's next turn.
var wards: Dictionary = {}
## Fog of war: a player sees only their own territories and those next to them (can_see). The rules
## do not change; the screens and the computer players must not use what a player cannot see.
var fog: bool = false

## The mythic mechanics in play ({id: true}, Mechanics.ALL); empty: Classic.
var rules: Dictionary = {}
## Holy sites (MECHANICS.md §3): the sacred grounds, territory -> kind (HolySites.TEMPLE, ORACLE), where a
## site may be built. Empty without the mechanic.
var sites: Dictionary = {}
## The grounds whose site stands (territory -> true): a Temple built by its holder, razed when the land is
## taken; the Oracle from the start, never razed.
var built: Dictionary = {}
## The middle of each sacred ground's fixed shape (HolySites.shape_grounds), in layout units
## (RealmMap.layout_pos): where the map stands its building and its dice.
var ground_centres: Dictionary = {}
## Champion dice (MECHANICS.md §8): territory -> "hero" | "bronze" | "fury"; one of the stack's dice.
var champions: Dictionary = {}
## Omens: this round's omen id ("" without the mechanic).
var omen: String = ""
## Ages: the age that rules (-1 without the mechanic) and the calendar (Ages.plan).
var age: int = -1
var age_plan: Dictionary = {}
## A war decided otherwise than by conquest (the end of the calendar): the winner, else -1.
var decided_winner: int = -1
## The realm whose names the labels use (the map's look, set by the screen; "" = the Maya names).
var look: String = ""

var _parts_cache: Dictionary = {}  ## player -> their effect parts (see _parts)
var _pending_events: Array = []  ## what the start of a round did, handed out by end_turn


## `player_defs`: [{name, pantheon, primary, secondary, is_ai, ai_level}], in seat order. The turn
## order is shuffled, the territories dealt evenly and every player gets the same number of dice.
## With `head_start`, the players after the first then get their head start (HEAD_START_SHARE).
## `deal_by_seat`: the seat that gets each territory (a campaign's regions, CampaignCatalog.regions_deal);
## empty: dealt at random. `war_rules`: the mythic mechanics ({id: true}); `with_fog`: fog of war (the
## Oracle needs to know); `ages_override`: a campaign battle's calendar (Ages.plan).
static func create(realm: RealmMap, player_defs: Array, rng: RandomNumberGenerator, awaken: String = "milestone",
		head_start: bool = true, deal_by_seat: PackedInt32Array = PackedInt32Array(), war_rules: Dictionary = {},
		with_fog: bool = false, ages_override: Dictionary = {}) -> MatchState:
	var s := MatchState.new()
	s.map = realm
	s.awakening = awaken
	s.fog = with_fog
	s.rules = Mechanics.rules_from(war_rules.keys())
	var n := realm.count()
	if s.has_rule(Mechanics.AGES):
		s.age_plan = Ages.plan(n, ages_override)
		s.age = Ages.MUD
	if s.has_rule(Mechanics.OMENS):
		s.omen = Omens.draw(rng, "")
	var order: Array = range(player_defs.size())
	_shuffle(order, rng)
	for seat in order:
		var d: Dictionary = player_defs[seat]
		var p := PlayerState.new()
		p.index = s.players.size()
		p.name = d.get("name", "Player")
		p.pantheon = d.get("pantheon", "greek")
		p.primary = d.get("primary", "")
		p.secondary = d.get("secondary", "")
		p.is_ai = d.get("is_ai", false)
		p.ai_level = d.get("ai_level", 1)
		p.color_index = seat
		p.secondary_awake = awaken == "start"
		s.players.append(p)
	s.owners.resize(n)
	s.dice.resize(n)
	s.dice.fill(1)
	if s.has_rule(Mechanics.SITES) and with_fog:
		s.sites = HolySites.oracle_ground(realm)
	if deal_by_seat.size() == n:
		var index_of := {}
		for p in s.players:
			index_of[p.color_index] = p.index
		for t in n:
			s.owners[t] = index_of[deal_by_seat[t]]
	else:
		var deal: Array = range(n)
		_shuffle(deal, rng)
		for i in deal.size():
			s.owners[deal[i]] = i % s.players.size()
	if s.has_rule(Mechanics.SITES):
		s.sites.merge(HolySites.temple_grounds(s, s.sites.duplicate()))
		for g: int in s.sites:
			if HolySites.STANDING.has(s.sites[g]):
				s.built[g] = true  # the Oracle stands from the start
	# The sacred grounds take their fixed shapes (room for the building beside the dice, MECHANICS.md §3.2).
	HolySites.shape_grounds(s)
	realm.compact(s.sites)  # rounder territories around them (and on every map), MECHANICS.md §3.2
	realm.finish()
	var oracle := -1  # the Oracle's land starts with a single die (its holder must keep it to keep the sight)
	for g: int in s.sites:
		if s.sites[g] == HolySites.ORACLE:
			oracle = g
	s._refresh_all()
	var most := int(ceil(float(n) / s.players.size()))
	var total := most * START_DICE_PER_TERRITORY
	for p in s.players:
		var own := s.territories_of(p.index)
		var extra := total - own.size()
		var guard := 0
		while extra > 0 and guard < 10000:
			guard += 1
			var t: int = own[rng.randi_range(0, own.size() - 1)]
			if s.dice[t] < s.cap_of(t) and (t != oracle or own.size() == 1):
				s.dice[t] += 1
				extra -= 1
	if s.has_rule(Mechanics.HEROES):
		for p in s.players:
			var t := s.capital(p.index)
			if t >= 0:
				s.champions[t] = Forge.HERO
				p.hero_down = -1
	if head_start:
		for p in s.players:
			p.head_start = s.head_start_dice(p.index)
			var left := s._place(p.index, p.head_start, rng, {}, oracle)
			p.reserve = mini(RESERVE_CAP, left)
	return s


func has_rule(id: String) -> bool:
	return rules.get(id, false)


## Whether the players have gods (a Classic war of New War has none).
func has_gods() -> bool:
	for p in players:
		if p.primary != "" or p.secondary != "":
			return true
	return false


## Whether favour buys anything in this war (the gods' miracles, Temples, rites, forged dice).
func uses_favour() -> bool:
	return has_gods() or has_rule(Mechanics.SITES) or has_rule(Mechanics.RITES) or has_rule(Mechanics.FORGE)


## Can player `p` see territory `t` (its owner and dice)? Always without fog; with fog only their
## own territories and their neighbours, or everything while they hold the Oracle. A fallen player sees
## everything.
func can_see(p: int, t: int) -> bool:
	if not fog or p < 0 or players[p].eliminated or owners[t] == p:
		return true
	for nb in map.neighbors(t):
		if owners[nb] == p:
			return true
	return holds_site(p, HolySites.ORACLE)


## can_see for every territory, as 1 / 0.
func visible_to(p: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(owners.size())
	for t in owners.size():
		out[t] = 1 if can_see(p, t) else 0
	return out


## The head start of the player who moves `p`-th (0 = first): a share of one reinforcement.
func head_start_dice(p: int) -> int:
	var n := players.size()
	if n < 2 or p == 0:
		return 0
	return roundi(reinforcement_preview(p) * HEAD_START_SHARE * float(p) / (n - 1))


static func _shuffle(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


# --- Effects ----------------------------------------------------------------------------------

## The merged effect parts of player `p`: their gods' boons (and, once awake, the secondary god's boon
## and bane), their rites, the age and the omen.
func effects_of(p: int) -> Dictionary:
	return players[p].effects


## Every effect part of player `p`, as [[label, {key: value}], ...] (cached until _refresh_effects).
func _parts(p: int) -> Array:
	if _parts_cache.has(p):
		return _parts_cache[p]
	var out: Array = []
	var player := players[p]
	var primary := GodCatalog.god(player.primary)
	if not primary.is_empty():
		out.append([tr("%s · %s") % [tr(primary.get("name", "")), tr(primary.get("boon_name", ""))], primary.get("boon", {})])
	if player.secondary_awake:
		var secondary := GodCatalog.god(player.secondary)
		if not secondary.is_empty():
			out.append([tr("%s · %s") % [tr(secondary.get("name", "")), tr(secondary.get("boon_name", ""))], secondary.get("boon", {})])
			if not player.bane_lifted:
				out.append([tr("%s · %s") % [tr(secondary.get("name", "")), tr(secondary.get("bane_name", ""))], secondary.get("bane", {})])
	for id in player.rites:
		var r := Rites.rite(id)
		if r.has("fx"):
			out.append([tr("Rite · %s") % tr(r["name"]), r["fx"]])
	if age >= 0:
		out.append([Ages.age_name(age, look), Ages.FX[age]])
	if omen != "":
		var o := Omens.omen(omen)
		if not (o["fx"] as Dictionary).is_empty():
			out.append([tr("Omen · %s") % tr(o["name"]), o["fx"]])
	_parts_cache[p] = out
	return out


func _refresh_effects(p: PlayerState) -> void:
	_parts_cache.erase(p.index)
	var fx := {}
	for part in _parts(p.index):
		var values: Dictionary = part[1]
		for key in values:
			if key == "miracle":
				continue
			var v = values[key]
			if v is bool:
				fx[key] = fx.get(key, false) or v
			elif key == "reinforce_mult":
				fx[key] = fx.get(key, 1.0) * v
			elif key == "max_attacks":
				fx[key] = mini(fx.get(key, 999), v)
			else:
				fx[key] = fx.get(key, 0) + v
	p.effects = fx


func _refresh_all() -> void:
	for p in players:
		_refresh_effects(p)


func _fx(p: int, key: String, default: Variant = 0) -> Variant:
	return players[p].effects.get(key, default)


## The most dice a territory of player `p` holds.
func max_dice(p: int) -> int:
	return BASE_MAX_DICE + int(_fx(p, "max_dice_bonus"))


## The most dice territory `t` holds (its owner's cap).
func cap_of(t: int) -> int:
	return max_dice(owners[t])


## How many sites of `kind` stand on player `p`'s land.
func sites_held(p: int, kind: String) -> int:
	var n := 0
	for t: int in built:
		if sites[t] == kind and owners[t] == p:
			n += 1
	return n


func holds_site(p: int, kind: String) -> bool:
	return sites_held(p, kind) > 0


## Gods (and rites) of player `p` whose miracle can be used now, as ids (a rite's: "rite:<id>").
func miracle_gods(p: int) -> Array[String]:
	var out: Array[String] = []
	var player := players[p]
	for id in [player.primary, player.secondary]:
		if id == player.secondary and not player.secondary_awake:
			continue
		if GodCatalog.god(id).get("boon", {}).has("miracle"):
			out.append(id)
	for id in player.rites:
		if Rites.rite(id).has("miracle"):
			out.append(Rites.MIRACLE_PREFIX + id)
	return out


func miracle_of(god_id: String) -> Dictionary:
	if god_id.begins_with(Rites.MIRACLE_PREFIX):
		return Rites.rite(god_id.trim_prefix(Rites.MIRACLE_PREFIX)).get("miracle", {})
	return GodCatalog.god(god_id).get("boon", {}).get("miracle", {})


## "Zeus · Thunderbolt", or "Rite · Call the Storm".
func miracle_name(god_id: String) -> String:
	if god_id.begins_with(Rites.MIRACLE_PREFIX):
		return tr("Rite · %s") % tr(Rites.rite(god_id.trim_prefix(Rites.MIRACLE_PREFIX)).get("name", ""))
	var g := GodCatalog.god(god_id)
	return tr("%s · %s") % [tr(g.get("name", "")), tr(g.get("boon_name", ""))]


# --- Queries ----------------------------------------------------------------------------------

func territories_of(p: int) -> Array[int]:
	var out: Array[int] = []
	for t in owners.size():
		if owners[t] == p:
			out.append(t)
	return out


func total_dice(p: int) -> int:
	var sum := 0
	for t in owners.size():
		if owners[t] == p:
			sum += dice[t]
	return sum


## The size of the player's largest group of connected territories (their reinforcement).
func largest_region(p: int) -> int:
	return largest_region_cells(p).size()


func largest_region_cells(p: int) -> Array[int]:
	var seen := {}
	var best: Array[int] = []
	for start in owners.size():
		if owners[start] != p or seen.has(start):
			continue
		var group: Array[int] = []
		var stack: Array[int] = [start]
		seen[start] = true
		while not stack.is_empty():
			var t: int = stack.pop_back()
			group.append(t)
			for nb in map.neighbors(t):
				if owners[nb] == p and not seen.has(nb):
					seen[nb] = true
					stack.append(nb)
		if group.size() > best.size():
			best = group
	return best


## The player's capital: the strongest territory of their largest region (the lowest number on a tie),
## preferring one without a champion die; -1 if they have none.
func capital(p: int) -> int:
	var best := -1
	var best_free := -1
	for t in largest_region_cells(p):
		if best < 0 or dice[t] > dice[best] or (dice[t] == dice[best] and t < best):
			best = t
		if not champions.has(t) and (best_free < 0 or dice[t] > dice[best_free] or (dice[t] == dice[best_free] and t < best_free)):
			best_free = t
	return best_free if best_free >= 0 else best


func is_border(t: int) -> bool:
	for nb in map.neighbors(t):
		if owners[nb] != owners[t]:
			return true
	return false


func alive_players() -> Array[int]:
	var out: Array[int] = []
	for p in players:
		if not p.eliminated:
			out.append(p.index)
	return out


## The winner's index once only one player is left (or the calendar has decided), else -1.
func winner() -> int:
	if decided_winner >= 0:
		return decided_winner
	var alive := alive_players()
	return alive[0] if alive.size() == 1 else -1


## The champion die on territory `t`: "hero", "bronze", "fury" or "".
func champion_at(t: int) -> String:
	return champions.get(t, "")


## Where player `p`'s hero stands, -1 if it has fallen (or heroes are off).
func hero_at(p: int) -> int:
	for t: int in champions:
		if champions[t] == Forge.HERO and owners[t] == p:
			return t
	return -1


## The territories an attack from `from` may reach: its neighbours.
func targets_from(from: int) -> Array[int]:
	var out: Array[int] = []
	for nb in map.neighbors(from):
		out.append(nb)
	return out


func can_reach(from: int, to: int) -> bool:
	return map.are_adjacent(from, to)


## Why `from` may not attack `to` ("" = it may).
func attack_block_reason(from: int, to: int) -> String:
	if from < 0 or to < 0 or owners[from] != current:
		return tr("Choose one of your territories.")
	if owners[to] == current:
		return tr("That territory is already yours.")
	if not can_reach(from, to):
		return tr("You can only attack a neighbouring territory.")
	if not can_see(current, to):
		return tr("That territory is hidden by the fog of war.")
	if dice[from] < 2:
		return tr("A territory needs at least 2 dice to attack.")
	if attacks_left(current) == 0:
		return tr("%s: no attacks left this turn (at most %d). End your turn.") % [
			_limit_name(current), int(_fx(current, "max_attacks", 999))]
	if _fx(current, "no_attack_stronger", false) and dice[to] > dice[from]:
		return tr("%s: you may not attack a larger army.") % source_names(current, "no_attack_stronger")
	return ""


## How many more attacks player `p` may make this turn, -1 = no limit.
func attacks_left(p: int) -> int:
	var limit: int = _fx(p, "max_attacks", -1)
	if limit < 0:
		return -1
	var counted := attacks_this_turn - (attacks_before_awakening if p == current else 0)
	return maxi(0, limit - counted)


## The name of the bane that limits player `p`'s attacks (for messages).
func _limit_name(p: int) -> String:
	var g := GodCatalog.god(players[p].secondary)
	return tr(g.get("bane_name", "Your oath")) if g.get("bane", {}).has("max_attacks") else tr("Your oath")


func can_attack(from: int, to: int) -> bool:
	return attack_block_reason(from, to) == ""


func can_attack_from(from: int) -> bool:
	for to in targets_from(from):
		if can_attack(from, to):
			return true
	return false


## The effect parts of player `p` that set effect `key`, as [["God · Power", value], ...]; a god's boon
## and bane are listed separately (Ares gives +2 attack with Bloodlust and -1 defence with Reckless),
## and so are rites, the age and the omen.
func sources(p: int, key: String) -> Array:
	var out: Array = []
	for part in _parts(p):
		var fx: Dictionary = part[1]
		if fx.has(key):
			out.append([part[0], fx[key]])
	return out


## The names of the parts behind effect `key` for player `p` ("Odin · Wisdom of the Runes, ...").
func source_names(p: int, key: String) -> String:
	return ", ".join(sources(p, key).map(func(x: Array) -> String: return x[0]))


## The bonuses that would apply to an attack, as [[source, value], ...] for each side; each source names
## the god and power ("Ares · Bloodlust") and, where it only sometimes applies, why it applies now.
func attack_modifiers(from: int, to: int) -> Dictionary:
	var a := owners[from]
	var d := owners[to]
	var att: Array = []
	var def: Array = []
	att.append_array(sources(a, "attack_bonus"))
	if attacks_this_turn == 0:
		for x in sources(a, "first_attack_bonus"):
			att.append([tr("%s (first attack)") % x[0], x[1]])
	if dice[from] < dice[to]:
		for x in sources(a, "underdog_bonus"):
			att.append([tr("%s (larger army)") % x[0], x[1]])
	if dice[from] >= cap_of(from):
		for x in sources(a, "full_stack_bonus"):
			att.append([tr("%s (full stack)") % x[0], x[1]])
	if champion_at(from) == Forge.HERO:
		att.append([tr("%s (hero, level %d)") % [Heroes.hero_name(players[a].pantheon), players[a].hero_level], players[a].hero_level])
	def.append_array(sources(d, "defense_bonus"))
	if wards.has(to) and wards[to]["player"] == d:
		def.append([tr("%s (ward)") % tr(str(wards[to].get("source", "Ward"))), wards[to]["bonus"]])
	if champion_at(to) == Forge.HERO:
		def.append([tr("%s (hero, level %d)") % [Heroes.hero_name(players[d].pantheon), players[d].hero_level], players[d].hero_level])
	return {"attack": att, "defense": def}


# --- Actions ----------------------------------------------------------------------------------

## Rolls a stack of `count` dice; `champion` ("" none, "hero", or a forged die) is the last of them. A
## forged die rolls its own faces (the gods' face rules do not touch it); the hero is a d6 like the rest.
## Returns [values, rerolled]: rerolled[i] is true where a 1 was rolled again.
func _roll(count: int, min_face: int, reroll_ones: bool, rng: RandomNumberGenerator, champion: String = "") -> Array:
	var values: Array[int] = []
	var rerolled: Array[bool] = []
	var plain := count - 1 if Forge.is_forged(champion) else count
	for i in plain:
		var v := rng.randi_range(maxi(1, min_face), 6)
		var again := v == 1 and reroll_ones
		if again:
			v = rng.randi_range(1, 6)
		values.append(v)
		rerolled.append(again)
	if Forge.is_forged(champion):
		values.append(Forge.roll(champion, rng))
		rerolled.append(false)
	return [values, rerolled]


static func _sum(values: Array) -> int:
	var s := 0
	for v in values:
		s += v[1] if v is Array else v
	return s


## Attacks `to` from `from` (must be allowed, see can_attack). Returns what happened:
## {from, to, attacker, defender, won, attack_rolls, defense_rolls (dice values), attack_rerolled,
##  defense_rerolled (true where a god had a 1 rolled again), attack_total, defense_total,
##  modifiers ({attack, defense}: [[source, value]]), notes ({attack, defense}: what the gods did to the
##  dice), tie (how a tie was decided, "" if none), after ([text]: what the gods did after the battle),
##  gains / losses ({territory: dice}), awakened: bool, eliminated: player or -1,
##  attack_champion / defense_champion (the champion die of each stack, the last of its rolls; "" none),
##  events ([{type: "hero_level" | "hero_fell" | "forged_lost" | "site_razed" | "site_taken", ...}])}
func attack(from: int, to: int, rng: RandomNumberGenerator) -> Dictionary:
	assert(can_attack(from, to))
	var a := owners[from]
	var d := owners[to]
	var mods := attack_modifiers(from, to)
	var att_champion := champion_at(from)
	var def_champion := champion_at(to)
	var att := _roll(dice[from], _fx(a, "min_attack_face", 1), _fx(a, "reroll_ones_attack", false), rng, att_champion)
	var def := _roll(dice[to], 1, _fx(d, "reroll_ones_defense", false), rng, def_champion)
	var att_total := _sum(att[0]) + _sum(mods["attack"])
	var def_total := _sum(def[0]) + _sum(mods["defense"])
	var tie_to_attacker: bool = _fx(a, "attack_wins_ties", false) or _fx(d, "defense_loses_ties", false)
	var won := att_total > def_total or (att_total == def_total and tie_to_attacker)
	attacks_this_turn += 1
	var notes := {"attack": [], "defense": []}
	if int(_fx(a, "min_attack_face", 1)) >= 2:
		notes["attack"].append(tr("%s: no 1s") % source_names(a, "min_attack_face"))
	if _fx(a, "reroll_ones_attack", false):
		notes["attack"].append(tr("%s: 1s rolled again") % source_names(a, "reroll_ones_attack"))
	if _fx(d, "reroll_ones_defense", false):
		notes["defense"].append(tr("%s: 1s rolled again") % source_names(d, "reroll_ones_defense"))
	if Forge.is_forged(att_champion):
		notes["attack"].append("%s (%s)" % [Forge.NAMES[att_champion], Forge.TEXT[att_champion]])
	if Forge.is_forged(def_champion):
		notes["defense"].append("%s (%s)" % [Forge.NAMES[def_champion], Forge.TEXT[def_champion]])
	var tie := ""
	if att_total == def_total:
		if tie_to_attacker:
			var why: Array[String] = []
			for x in sources(a, "attack_wins_ties") + sources(d, "defense_loses_ties"):
				why.append(x[0])
			tie = tr("A tie, won by the attacker: %s") % ", ".join(why)
		else:
			tie = tr("A tie: the defender holds")
	var result := {
		"from": from, "to": to, "attacker": a, "defender": d, "won": won,
		"attack_rolls": att[0], "defense_rolls": def[0], "attack_rerolled": att[1], "defense_rerolled": def[1],
		"attack_total": att_total, "defense_total": def_total,
		"modifiers": mods, "notes": notes, "tie": tie, "after": [],
		"losses": {}, "gains": {}, "awakened": false, "eliminated": -1,
		"attack_champion": att_champion, "defense_champion": def_champion, "events": [],
	}
	if won:
		var moving := dice[from] - 1
		owners[to] = a
		# The defender's champion is lost with the land; the attacker's leads the charge.
		if def_champion == Forge.HERO:
			players[d].hero_down = Heroes.RETURN_TURNS
			result["after"].append(tr("%s falls, and will return in %d turns") % [Heroes.hero_name(players[d].pantheon), Heroes.RETURN_TURNS])
			result["events"].append({"type": "hero_fell", "player": d})
		elif def_champion != "":
			result["after"].append(tr("%s destroyed") % tr(Forge.NAMES[def_champion]))
			result["events"].append({"type": "forged_lost", "player": d, "kind": def_champion})
		champions.erase(to)
		if att_champion != "":
			champions.erase(from)
			champions[to] = att_champion
		if built.has(to) and HolySites.STANDING.has(sites[to]):  # the Oracle changes hands with its land
			var site := HolySites.site_name(sites[to], look)  # ("You take": the player's own name is "You")
			result["after"].append(tr("You take %s") % site if players[a].name == "You" else tr("%s takes %s") % [players[a].name, site])
			result["events"].append({"type": "site_taken", "player": a, "from_player": d, "kind": sites[to]})
		elif built.has(to):  # the defender's site is razed; the new holder may build their own
			built.erase(to)
			result["after"].append(tr("%s is razed") % HolySites.site_name(sites[to], look))
			result["events"].append({"type": "site_razed", "player": a, "from_player": d, "kind": sites[to]})
		var bonus: int = _fx(a, "conquest_bonus") if conquests_this_turn == 0 else 0
		dice[to] = mini(moving + bonus, cap_of(to))
		if bonus > 0 and dice[to] > moving:
			result["after"].append(tr("%s: +%d die on the conquered land") % [source_names(a, "conquest_bonus"), dice[to] - moving])
		conquests_this_turn += 1
		dice[from] = 1
		result["gains"][to] = dice[to]
		players[a].conquests += 1
		gain_favor(a, 1)
		gain_favor(d, 1)  # faith grows in defeat
		if att_champion == Forge.HERO:
			_hero_victory(a, result)
		result["awakened"] = _check_awakening(players[a])
		_enforce_caps(d)  # a lost power may leave stacks over their cap
		if territories_of(d).is_empty():
			players[d].eliminated = true
			players[d].hero_down = -1
			result["eliminated"] = d
	else:
		dice[from] = 1
		gain_favor(a, 1)
		var reward: int = _fx(d, "defend_reward")
		if reward > 0 and dice[to] < cap_of(to):
			var before := dice[to]
			dice[to] = mini(dice[to] + reward, cap_of(to))
			result["gains"][to] = dice[to] - before
			result["after"].append(tr("%s: +%d die for holding") % [source_names(d, "defend_reward"), dice[to] - before])
		if def_champion == Forge.HERO:
			_hero_victory(d, result)
		var hubris: int = _fx(a, "hubris")
		if hubris > 0:
			var victims: Array[int] = []
			for t in territories_of(a):
				if t != from and dice[t] > 1:
					victims.append(t)
			if not victims.is_empty():
				var t := victims[rng.randi_range(0, victims.size() - 1)]
				var lost := mini(hubris, dice[t] - 1)
				dice[t] -= lost
				result["losses"][t] = lost
				result["after"].append(tr("%s: another territory loses %d") % [source_names(a, "hubris"), lost])
	return result


## Player `p`'s hero won a battle: experience, perhaps a new level (said in `result`).
func _hero_victory(p: int, result: Dictionary) -> void:
	var player := players[p]
	player.hero_xp += 1
	var level := Heroes.level_for(player.hero_xp)
	if level > player.hero_level:
		player.hero_level = level
		result["after"].append(tr("%s reaches level %d") % [Heroes.hero_name(player.pantheon), level])
		result["events"].append({"type": "hero_level", "player": p, "level": level})


func gain_favor(p: int, amount: int) -> void:
	players[p].favor = mini(FAVOR_CAP, players[p].favor + amount + int(_fx(p, "favor_bonus")))


func _check_awakening(p: PlayerState) -> bool:
	if p.secondary_awake or p.secondary == "" or p.conquests < AWAKEN_CONQUESTS:
		return false
	_wake(p)
	return true


func _wake(p: PlayerState) -> void:
	p.secondary_awake = true
	_refresh_effects(p)
	if p.index == current:
		attacks_before_awakening = attacks_this_turn
	# A god who lowers the most dice a territory holds (Hermes): the extra dice go to the reserve.
	_enforce_caps(p.index)


## Dice over a territory's cap (after a cap shrank) go to the reserve.
func _enforce_caps(p: int) -> void:
	if p < 0 or p >= players.size():
		return
	var player := players[p]
	for t in owners.size():
		if owners[t] == p and dice[t] > cap_of(t):
			player.reserve = mini(RESERVE_CAP, player.reserve + dice[t] - cap_of(t))
			dice[t] = cap_of(t)


## Why the current player may not cast `god_id`'s miracle on `target` ("" = may; target -1 checks
## only favour and once-per-turn).
func miracle_block_reason(god_id: String, target: int = -1) -> String:
	var p := players[current]
	if not miracle_gods(current).has(god_id):
		return tr("That god grants no miracle.")
	var m := miracle_of(god_id)
	if p.miracles_used.has(god_id):
		return tr("Already used this turn.")
	if _fx(current, "no_miracles", false):
		return tr("%s: no miracles this round.") % source_names(current, "no_miracles")
	if p.favor < int(m["cost"]):
		return tr("Needs %d favour.") % m["cost"]
	if target < 0:
		return ""
	if not can_see(current, target):
		return tr("That territory is hidden by the fog of war.")
	match m["kind"]:
		"smite":
			if owners[target] == current:
				return tr("Choose an enemy territory.")
			if dice[target] <= 1:
				return tr("That territory has only 1 die.")
		"bless":
			if owners[target] != current:
				return tr("Choose one of your territories.")
			if dice[target] >= cap_of(target):
				return tr("That territory is full.")
		"ward":
			if owners[target] != current:
				return tr("Choose one of your territories.")
	return ""


## Casts a miracle. Returns {god, kind, target, change} (change: dice added, negative for removed).
func cast_miracle(god_id: String, target: int) -> Dictionary:
	assert(miracle_block_reason(god_id, target) == "")
	var p := players[current]
	var m := miracle_of(god_id)
	p.favor -= int(m["cost"])
	p.miracles_used.append(god_id)
	var change := 0
	match m["kind"]:
		"smite":
			var before := dice[target]
			dice[target] = maxi(1, dice[target] - int(m["amount"]))
			change = dice[target] - before
		"bless":
			var before := dice[target]
			dice[target] = mini(cap_of(target), dice[target] + int(m["amount"]))
			change = dice[target] - before
		"ward":
			wards[target] = {"player": current, "bonus": int(m["amount"]), "source": miracle_name(god_id)}
	return {"god": god_id, "kind": m["kind"], "target": target, "change": change}


## Why the current player may not buy rite `id` now ("" = may).
func rite_block_reason(id: String) -> String:
	if not has_rule(Mechanics.RITES):
		return tr("Rites are not part of this war.")
	var p := players[current]
	if p.rite_this_turn:
		return tr("One rite per turn.")
	var why := Rites.block_reason(id, p.rites)
	if why != "":
		return why
	if p.favor < Rites.cost(id):
		return tr("Needs %d favour.") % Rites.cost(id)
	return ""


## Buys a rite for the current player. Returns {player, rite, cost, awakened (Apotheosis woke the
## secondary god)}.
func buy_rite(id: String) -> Dictionary:
	assert(rite_block_reason(id) == "")
	var p := players[current]
	var cost := Rites.cost(id)
	p.favor -= cost
	p.rites.append(id)
	p.rite_this_turn = true
	var woke := false
	if Rites.rite(id).get("apotheosis", false):
		p.bane_lifted = true
		if not p.secondary_awake and p.secondary != "":
			_wake(p)
			woke = true
	_refresh_effects(p)
	_enforce_caps(p.index)
	return {"player": current, "rite": id, "cost": cost, "awakened": woke}


## What forging a die costs player `p`.
func forge_cost(_p: int) -> int:
	return Forge.COST


## Why the current player may not forge a `kind` die on `target` ("" = may; target -1 checks only the
## turn and the favour).
func forge_block_reason(kind: String, target: int = -1) -> String:
	if not has_rule(Mechanics.FORGE):
		return tr("Forged dice are not part of this war.")
	if not Forge.is_forged(kind):
		return tr("No such die.")
	var p := players[current]
	if p.forged_this_turn:
		return tr("One forged die per turn.")
	if p.favor < forge_cost(current):
		return tr("Needs %d favour.") % forge_cost(current)
	if target < 0:
		return ""
	if owners[target] != current:
		return tr("Choose one of your territories.")
	if champions.has(target):
		return tr("That stack already has a champion die.")
	return ""


## Forges a die for the current player. Returns {player, target, kind, cost}.
func forge(kind: String, target: int) -> Dictionary:
	assert(forge_block_reason(kind, target) == "")
	var p := players[current]
	var cost := forge_cost(current)
	p.favor -= cost
	p.forged_this_turn = true
	champions[target] = kind
	return {"player": current, "target": target, "kind": kind, "cost": cost}


## Why the current player's hero may not take command of the stack on `to` ("" = may; -1 checks only
## the hero and the turn).
func march_block_reason(to: int = -1) -> String:
	if not has_rule(Mechanics.HEROES):
		return tr("Heroes are not part of this war.")
	var p := players[current]
	var at := hero_at(current)
	if at < 0:
		return tr("Your hero has fallen; it returns at your capital.")
	if p.marched:
		return tr("Your hero has already marched this turn.")
	if to < 0:
		return ""
	if owners[to] != current or not map.are_adjacent(at, to):
		return tr("Choose one of your territories next to your hero.")
	if champions.has(to):
		return tr("That stack already has a champion die.")
	return ""


## The current player's hero takes command of a neighbouring stack. Returns {player, from, to}.
func march(to: int) -> Dictionary:
	assert(march_block_reason(to) == "")
	var from := hero_at(current)
	champions.erase(from)
	champions[to] = Forge.HERO
	players[current].marched = true
	return {"player": current, "from": from, "to": to}


## Why the current player may not build the site of the sacred ground `t` ("" = may; -1 checks only
## whether they hold a ground to build on and the favour for it).
func build_block_reason(t: int = -1) -> String:
	if not has_rule(Mechanics.SITES):
		return tr("Holy sites are not part of this war.")
	var p := players[current]
	if t < 0:
		var cheapest := -1
		for g: int in sites:
			if owners[g] == current and not built.has(g):
				var cost: int = HolySites.BUILD_COST.get(sites[g], 0)
				cheapest = cost if cheapest < 0 else mini(cheapest, cost)
		if cheapest < 0:
			return tr("You hold no sacred ground to build on.")
		return "" if p.favor >= cheapest else tr("Needs %d favour.") % cheapest
	if not sites.has(t):
		return tr("Only a sacred ground can carry a site.")
	if owners[t] != current:
		return tr("Choose a sacred ground of yours.")
	if built.has(t) or not HolySites.BUILD_COST.has(sites[t]):
		return tr("%s already stands here.") % HolySites.site_name(sites[t], look)
	if p.favor < HolySites.BUILD_COST[sites[t]]:
		return tr("Needs %d favour.") % HolySites.BUILD_COST[sites[t]]
	return ""


## Builds the site of the sacred ground `t` for the current player. Returns {player, target, kind, cost}.
func build(t: int) -> Dictionary:
	assert(build_block_reason(t) == "")
	var p := players[current]
	var cost: int = HolySites.BUILD_COST[sites[t]]
	p.favor -= cost
	built[t] = true
	return {"player": current, "target": t, "kind": sites[t], "cost": cost}


## How many dice the current player would get for ending the turn now (before the reserve).
func reinforcement_preview(p: int) -> int:
	var base := largest_region(p) + int(_fx(p, "reinforce_bonus")) + HolySites.TEMPLE_REINFORCE * sites_held(p, HolySites.TEMPLE)
	return maxi(0, int(floor(base * float(_fx(p, "reinforce_mult", 1.0)))))


## Ends the current player's turn: tribute, reinforcements (the largest region, plus the reserve), a
## fallen hero's return; then the next player's turn starts (and, with a new round, perhaps a new age
## and omen). Returns {player, tribute: {t: lost}, placed: {t: added}, reserve, lost, next,
## hero_returned (territory, -1), events ([{type: "age" | "flood" | "omen" | "calendar_end", ...}])}.
func end_turn(rng: RandomNumberGenerator) -> Dictionary:
	var p := current
	var player := players[p]
	var out := {"player": p, "tribute": {}, "placed": {}, "reserve": 0, "lost": 0, "next": p, "hero_returned": -1, "events": []}
	var tribute: int = _fx(p, "tribute")
	if tribute > 0:
		var biggest := -1
		for t in territories_of(p):
			if biggest < 0 or dice[t] > dice[biggest]:
				biggest = t
		if biggest >= 0 and dice[biggest] > 1:
			var lost := mini(tribute, dice[biggest] - 1)
			dice[biggest] -= lost
			out["tribute"][biggest] = lost
	var pool := reinforcement_preview(p) + player.reserve
	player.reserve = 0
	pool = _place(p, pool, rng, out["placed"])
	if _fx(p, "no_reserve", false):
		out["lost"] = pool
	else:
		player.reserve = mini(RESERVE_CAP, pool)
		out["lost"] = pool - player.reserve
	out["reserve"] = player.reserve
	var tithe: int = _fx(p, "favor_per_turn")
	if tithe > 0:
		player.favor = mini(FAVOR_CAP, player.favor + tithe)
	if player.hero_down > 0 and not player.eliminated:
		player.hero_down -= 1
		if player.hero_down == 0:
			var t := capital(p)
			if t >= 0 and not champions.has(t):
				champions[t] = Forge.HERO
				player.hero_down = -1
				out["hero_returned"] = t
			else:
				player.hero_down = 1  # nowhere free: next turn
	_pending_events = []
	_advance(rng)
	out["events"] = _pending_events
	_pending_events = []
	out["next"] = current
	return out


## Places `pool` dice one at a time on random territories of player `p` that are not full (border
## territories first for a smart_reinforce god). Counts them in `placed` (t -> n); returns what did not fit.
func _place(p: int, pool: int, rng: RandomNumberGenerator, placed: Dictionary, skip: int = -1) -> int:
	var own := territories_of(p)
	if own.size() > 1:
		own.erase(skip)
	var first: Array[int] = []
	if _fx(p, "smart_reinforce", false):
		for t in own:
			if is_border(t):
				first.append(t)
	while pool > 0:
		var open: Array[int] = []
		for t in first:
			if dice[t] < cap_of(t):
				open.append(t)
		if open.is_empty():
			for t in own:
				if dice[t] < cap_of(t):
					open.append(t)
		if open.is_empty():
			break
		var t := open[rng.randi_range(0, open.size() - 1)]
		dice[t] += 1
		placed[t] = placed.get(t, 0) + 1
		pool -= 1
	return pool


func _advance(rng: RandomNumberGenerator = null) -> void:
	if winner() >= 0:
		return
	var n := players.size()
	var next := current
	for i in n:
		next = (next + 1) % n
		if not players[next].eliminated:
			break
	var new_round := next <= current
	if new_round:
		round_number += 1
	current = next
	turn += 1
	attacks_this_turn = 0
	attacks_before_awakening = 0
	conquests_this_turn = 0
	var cur := players[current]
	cur.miracles_used.clear()
	cur.marched = false
	cur.rite_this_turn = false
	cur.forged_this_turn = false
	for t in wards.keys():
		if wards[t]["player"] == current:
			wards.erase(t)
	if new_round and rng != null:
		_start_round(rng)


## A new round: the calendar may turn (MECHANICS.md §7: the reserves pour out when the Age of Mud ends,
## the flood when the Age of Wood ends, the calendar's end decides the war), then the omen is drawn.
## What happened is added to _pending_events.
func _start_round(rng: RandomNumberGenerator) -> void:
	if age >= 0:
		var next_age := Ages.age_at(age_plan, round_number)
		if next_age != age:
			var old := age
			age = next_age
			_refresh_all()
			var event := {"type": "age", "age": age, "poured": {}}
			if old == Ages.MUD:
				for p in players:
					if p.eliminated or p.reserve <= 0:
						continue
					var placed := {}
					p.reserve = _place(p.index, p.reserve, rng, placed)
					event["poured"][p.index] = placed
			_pending_events.append(event)
			if old == Ages.WOOD:
				var losses := {}
				for t in dice.size():
					if dice[t] >= Ages.FLOOD_MIN:
						var lost := mini(Ages.FLOOD_LOSS, dice[t] - 1)
						dice[t] -= lost
						losses[t] = lost
				_pending_events.append({"type": "flood", "losses": losses})
		if age_plan.get("long_count", false) and round_number > int(age_plan["end"]):
			decided_winner = _calendar_leader()
			_pending_events.append({"type": "calendar_end", "winner": decided_winner})
			return
	if has_rule(Mechanics.OMENS):
		omen = Omens.draw(rng, omen)
		_refresh_all()
		_pending_events.append({"type": "omen", "omen": omen})


## The player the calendar's end crowns: the most territories, then the most dice, then the earlier in
## the turn order.
func _calendar_leader() -> int:
	var best := -1
	for p in alive_players():
		if best < 0:
			best = p
			continue
		var a := territories_of(p).size()
		var b := territories_of(best).size()
		if a > b or (a == b and total_dice(p) > total_dice(best)):
			best = p
	return best


## Rounds left until the calendar's end decides (-1: no such end in this war).
func rounds_to_calendar_end() -> int:
	if age < 0 or not age_plan.get("long_count", false):
		return -1
	return int(age_plan["end"]) - round_number + 1


## The round the next age begins (-1: none).
func next_age_round() -> int:
	if age < 0 or age >= int(age_plan.get("last", Ages.MAIZE)):
		return -1
	return int(age_plan["starts"][age + 1])


## Sets the realm whose names the labels use (the screens' look).
func set_look(realm_id: String) -> void:
	look = realm_id
	_parts_cache.clear()
	_refresh_all()
