# Mythic mechanics — specification

Seven optional mechanics and a larger realm size that make a war change as it goes, while the battle stays a roll of
dice. Each one is a **switch**: off, the game plays exactly as before (*Classic*). This document is the design; the
code follows it. Numbers here are the values in the code; the code is the source of truth (`core/mechanics.gd` and
the files it names).

| # | Mechanic | id | In one line | Taught in campaign |
|---|---|---|---|---|
| 1 | Holy sites | `sites` | Special territories worth more than their dice: Temple, Forge, Sanctuary, Gate, Oracle. | 2 · The Two Lands |
| 2 | Omens | `omens` | Each round the sky gives one rule to everyone. | 3 · Between the Rivers |
| 3 | Heroes | `heroes` | A champion die that leads your armies and grows stronger with each victory. | 4 · Where the Ganga Flows |
| 4 | Rites | `rites` | A small tree of permanent powers, bought with favour. | 5 · The Middle Kingdom |
| 5 | Ages of the war | `ages` | Four ages on a calendar, each changing one rule; a flood; the calendar's end decides the war. | 6 · The Jaguar's Jungle |
| 6 | Forged dice | `forge` | Turn one die of a stack into a bronze die (steady) or a fury die (wild), for favour. | 7 · The Crossroads |
| 7 | Wonders | `wonders` | Each pantheon's sacred place stands in its land; whoever holds it has its power. | 8 · The Great Ocean |
| — | Epic realm | size `epic` | 64 territories: a realm larger than the screen. | 8 · The Great Ocean, battle 6 |

---

## 1. Principles

1. **The battle stays the dice.** No mechanic adds a second way to take land. They change bonuses, caps, reach and
   what a territory is worth, and the battle panel names every one of them ("+1 Sanctuary of Philae").
2. **One rule per item.** A site, an omen, an age, a rite: each changes one thing, said in one sentence.
3. **Every mechanic is a switch,** independent of the others, and measured alone and together (§14).
4. **Useful to every god, under every option.** A mechanic that only helps the 9 gods with miracles (or only works
   with fog of war, or only on boards with obstacles) is redesigned or limited to where it works. This is why the
   Temple gives reinforcements and not favour, why the Oracle exists only under fog, and why the Gate replaced the
   Harbour.
5. **Learn one at a time.** The campaigns introduce one mechanic each, in the order of the table above, and keep it
   on in every later campaign.

---

## 2. Switches

### 2.1 The rule set of a war
A war carries `rules`: the set of mechanics that are on (`MatchState.rules`, e.g. `{"sites": true, "heroes": true}`).
An empty set is Classic. The rule set is fixed for the whole war, saved with it, and shown in the war's HUD.

| Where | Rule set |
|---|---|
| **New War / Quick War** | the *Rules* option: **Classic** (none), **Mythic** (all available), **Custom…** (a page of 7 switches) |
| **Campaigns** | every mechanic introduced by this campaign or an earlier one (§12) |
| **Online** | always Classic: the server runs the Classic rules (ONLINE.md); the lobby offers no Rules option |

### 2.2 Turning a mechanic off for the whole game (kill switch)
`Mechanics.AVAILABLE` in `core/mechanics.gd` has one line per mechanic (and one for the Epic size). Set one to `false`
and the mechanic disappears everywhere: it is not offered in New War, *Mythic* leaves it out, campaigns skip it, saved
choices that name it are ignored, and the simulator skips it. Nothing else needs to change.

### 2.3 How a mechanic reaches the rules
All effects go through the same path as the gods' powers: a mechanic contributes **effect parts**
(`[label, {effect key: value}]`) to a player (`MatchState._parts`). The parts are merged like the gods' (numbers add,
flags or, multipliers multiply, limits take the lowest), and `MatchState.sources()` names each part in the battle
breakdown. Effects tied to a place (auras, the Gate, champion dice) are read where the place matters
(`cap_of(t)`, `attack_modifiers`, `targets_from`).

---

## 3. Holy sites (`sites`)

### 3.1 Rules
Some territories carry a holy site. A site belongs to whoever owns its territory; it changes hands with it.

| Site | Effect for its owner | Reach |
|---|---|---|
| **Temple** | +2 reinforcement dice at the end of each turn | the owner, everywhere |
| **Forge** | stacks hold 1 more die | the Forge's territory and its owner's territories next to it |
| **Sanctuary** | +1 to defence | the Sanctuary's territory and its owner's territories next to it |
| **Gate** | may attack any territory up to **two steps** away (over the one between) | from the Gate's territory only |
| **Oracle** | sees the whole map | the owner, everywhere. **Only under fog of war, one per map** |

- **Auras do not stack:** a territory next to two Sanctuaries of its owner still gets +1.
- **Temples do stack:** two Temples give +4.
- **The Gate** follows every other attack rule (at least 2 dice, the attack limits of the gods). Under fog the target
  must be visible.
- **Losing a Forge:** dice over the new cap move to the reserve (as when Hermes wakes).
- The Oracle's sight is shown in the player list ("sees all").

### 3.2 How many and where
- **Count:** territories ÷ 7, rounded: Small 3, Medium 4, Large 6, Epic 9. Plus the Oracle under fog.
- **Kinds:** Temple, Sanctuary, Forge, Gate, shuffled, then repeated (so every war has each kind once before any
  twice).
- **Random realms:** the Oracle on the most central territory; the others spread apart (farthest-point sampling over
  the territories' centres, from the war's seed).
- **Fair deal:** with a random deal, the territories are then swapped between players until no player starts with
  more sites than ⌈sites ÷ players⌉. A *regions* start (campaigns) keeps the board's design.
- **Campaign boards:** the sites are part of the board (`sites` in the board file, §12.3).

### 3.3 Names
The rule is the same everywhere; the name comes from the realm (the map's look).

| Realm | Temple | Forge | Sanctuary | Gate | Oracle |
|---|---|---|---|---|---|
| Greek | Temple of Olympian Zeus | Forge of Hephaestus | The Acropolis | The Gates of Olympus | Delphi |
| Norse | The Hof of Uppsala | The Forges of Nidavellir | Fensalir, Frigg's Hall | Bifröst | Mímir's Well |
| Egyptian | Karnak | The Workshops of Ptah | Philae | The Gate of the Horizon | The Oracle of Siwa |
| Mesopotamian | The Eanna of Uruk | The Forge of Gibil | The Ekur of Nippur | The Ishtar Gate | The Tablet of Destinies |
| Indian | Amaravati, Indra's City | The Forge of Vishvakarma | The Ashram of the Sages | Rama's Bridge | The Divine Eye of Sanjaya |
| Chinese | The Altar of Heaven | The Forge of Ganjiang and Moye | The Penglai Retreat | The Dragon Gate | The Oracle Bones |
| Mayan | The Temple of the Feathered Serpent | The Obsidian Workshop | The Sacred Cenote | The White Road | The Codex of Itzamna |
| Yoruba | The Shrine of Obatala | Ogun's Forge | The Osun Grove | Èṣù's Crossroads | The Ifá Board |
| Polynesian | The Marae of Tāne | The Fire of Mahuika | The Place of Refuge | The Waka Landing | The Star Compass |

### 3.4 On the map and in battle
- A **site emblem** beside the territory's dice (temple, anvil, shield, arch, eye), in the realm's metal colour; the
  painted icons replace the drawn ones when they exist (`assets/sites/<realm>/<kind>.png`, art prompts 11).
- **Aura:** hovering a Forge or Sanctuary tints the territories its aura reaches.
- The battle breakdown names the site: "+1 Sanctuary · The Acropolis".
- Hovering a site territory: its name and its rule in the status line.

### 3.5 Computer players
Attacking a site territory scores +0.06 (the Oracle +0.08), so the computer goes for sites when the odds are close.
The Gate's targets are included in its search. It does not hold back to protect sites (later: Strategist weighs a
site's aura when it counts exposure).

---

## 4. Omens (`omens`)

### 4.1 Rules
At the start of every round (round 1 included) one omen is drawn for everyone, for that round. The same omen never
comes twice in a row.

| Omen | Weight | Effect for every player this round |
|---|---|---|
| Clear Skies | 3 | nothing |
| Blood Moon | 2 | +1 to every attack |
| Still Earth | 2 | +1 to every defence |
| Bountiful Year | 2 | +2 reinforcement dice |
| Lean Year | 1 | −2 reinforcement dice |
| Eclipse | 1 | no miracles |
| Favourable Winds | 2 | attacks win ties |
| Harvest Moon | 2 | a territory that holds against an attack gains 1 die |
| Comet | 2 | +1 die on the first territory conquered each turn |

The draw uses the war's random numbers (so a seed still replays a war).

### 4.2 On screen
The HUD line under the gods shows the omen and its rule ("Blood Moon: +1 to every attack"). A short banner announces
each new omen (with its icon, when it exists). The battle breakdown names it ("+1 Omen · Blood Moon").

### 4.3 Computer players
They read the odds with the omen included (it is an effect part like any other); nothing else changes.

---

## 5. Heroes (`heroes`)

### 5.1 Rules
- Every player has **one hero**: a **champion die** (§8) on one of their stacks. It is one of the stack's dice (it
  counts toward the cap) and rolls a d6 like the others, with the gods' powers.
- **Bonus:** the hero's stack adds the hero's **level** to its total, in attack and in defence.
- **Levels:** a hero starts at level 1 and gains 1 experience for every battle its stack wins (a conquest led by the
  hero, or a defence that holds). Level 2 at 3 experience, level 3 at 7, level 4 at 12 (the most). (First 2, 5 and 9:
  heroes reached level 3.5 on average; see §14.3.)
- **Leading:** when the hero's stack conquers, the hero moves in with the army. After a failed attack the hero stays
  (it is the die left behind).
- **Marching:** once per turn the hero can take command of a neighbouring stack of its owner that has no champion die
  (the hero moves; no dice move).
- **Falling:** when the hero's territory is conquered, the hero falls. It returns at its owner's capital (the
  strongest territory of their largest region, without a champion die) at the end of its owner's **second** turn after
  the fall, at the level it had.
- **Start:** each hero begins on its owner's strongest territory.

### 5.2 The heroes

| Pantheon | Hero | Portrait now |
|---|---|---|
| Greek | Heracles, the Twelve Labours | none yet (art prompts 12) |
| Norse | Sigurd, Slayer of Fáfnir | none yet |
| Egyptian | Horus the Younger, Avenger of His Father | Horus's portrait |
| Mesopotamian | Gilgamesh, King of Uruk | none yet |
| Indian | Arjuna, the Archer of the Mahabharata | none yet |
| Chinese | Erlang Shen, the Third Eye | Erlang Shen's portrait |
| Mayan | Hunahpu and Xbalanque, the Hero Twins | Hunahpu's portrait |
| Yoruba | Oranmiyan, Founder of Oyo | none yet |
| Polynesian | Rātā, Builder of the Waka | none yet |

### 5.3 On screen
The hero's stack carries a gold crown badge with its level; its name and level are in the player list and on the
**Hero** button (with its portrait, when there is one). In a battle the hero's die is framed in gold with a crown and
its level; the breakdown: "+2 Heracles (hero, level 2)". A banner when a hero falls; a rising line when it reaches a
level or returns. The Hero button, then a click on a highlighted neighbour, marches it.

### 5.4 Computer players
Attacks from the hero's stack score +0.04 (experience). A hero with no enemy beside it marches one step toward the
nearest border.

---

## 6. Rites — the divine tech tree (`rites`)

### 6.1 Rules
Favour (gained by fighting, §5.4 of GAME_DESIGN) also buys **rites**: permanent powers for the rest of the war.

- Three branches of three tiers. A tier needs the tier before it in the same branch. **Tier 2 is a choice of one of
  two.** At most **one rite per turn**.
- **Cost:** tier 1 = 5 favour, tier 2 = 8, tier 3 = 11. (First 3, 5 and 8; see §14.3.)

| Branch | Tier 1 (5) | Tier 2 (8): one of | Tier 3 (11) |
|---|---|---|---|
| **War** | *Battle Hymn*: +2 to the first attack of each turn | *Blessed Blades*: +1 to every attack · *Steady Hands*: attacking 1s are rolled again | *Glorious Conquest*: +1 die on the first territory conquered each turn, and your attacks win ties |
| **Hearth** | *First Fruits*: +1 reinforcement die | *Strong Walls*: +1 to every defence · *Stubborn Hearths*: a territory that holds gains 1 die | *Granaries*: stacks hold 1 more die, and reinforcements go to your borders first |
| **Mysteries** | *Temple Choirs*: +1 favour at the end of each of your turns | *Call the Storm*: a miracle (3 favour): an enemy territory loses 2 dice · *Call the Harvest*: a miracle (3 favour): one of your territories gains 2 dice | *Apotheosis*: your secondary god wakes now, and its bane is lifted |

- A rite's miracle follows the miracle rules (once per turn, at any point of the turn).
- Rites are effect parts named "Rite · Blessed Blades" in the battle breakdown.

### 6.2 On screen
The **Rites** button (with the number owned) opens the tree: three columns (one on a phone), owned rites lit and
ticked, the ones that can be bought now active, each with its rule and cost (a blocked one says why when hovered).
Buying is one click; the page closes. A rite's miracle gets its own button beside the gods' miracles.

### 6.3 Computer players
A computer player keeps enough favour for its own miracle (if it has one), then buys the next rite of its preferred
branch: War if its gods give attack bonuses, Hearth if they give defence or reinforcements, Mysteries if it has a
miracle; tier 2 picks the first option for War and Hearth (+1), the option matching its miracle for Mysteries. After
its branch is complete it buys from the others.

---

## 7. Ages of the war (`ages`)

### 7.1 Rules
A war passes through four ages on a calendar everyone sees. Each age changes one rule for every player. The ages
follow the Maya creation story (the Popol Vuh), where the world was made four times; other realms name them their own
way (§7.4).

| Age | Rule for everyone |
|---|---|
| **1. Age of Mud** | stacks hold at most 6 dice (extra dice go to the reserve) |
| **2. Age of Wood** | stacks hold 8 again, and every player's reserve is placed at once; +2 reinforcement dice |
| **↯ The Flood** | when the Age of Wood ends: every stack of 6 or more dice loses 2 |
| **3. Age of the Hero Twins** | +2 when attacking a larger stack |
| **4. Age of Maize** | attacks win ties, and +1 die on the first territory conquered each turn |
| **The end of the calendar** | if no one has won when the last round ends, the player with the most territories wins (then the most dice, then the earlier in the turn order) |

- The flood takes dice from the plain dice first; a champion die is never washed away, and no stack goes below 1.
- Ages change at the start of a round, before its omen.

### 7.2 The calendar (rounds when each age begins, and the last round)

| Realm size | Mud | Wood | Hero Twins | Maize | Last round |
|---|---|---|---|---|---|
| Small (≤ 18) | 1 | 3 | 6 | 9 | 14 |
| Medium (≤ 28) | 1 | 4 | 8 | 12 | 18 |
| Large (≤ 40) | 1 | 4 | 9 | 14 | 22 |
| Epic | 1 | 5 | 11 | 17 | 28 |

Measured by §14 and to be retuned there (the target: the calendar decides 10–40% of wars).

### 7.3 Campaign battles may shorten the calendar
A battle can stop the calendar at an age (`"ages": {"last": 1}` = Mud and Wood only, no flood, no end) or leave out
the end (`"long_count": false`). The Jaguar's Jungle uses this to teach the ages one at a time (§12.2).

### 7.4 Names by realm
The rules are the same; the names follow the realm (the map's look):

| Realm | Age 1 | Age 2 | The flood | Age 3 | Age 4 | The end |
|---|---|---|---|---|---|---|
| Mayan | Age of Mud | Age of Wood | Huracan's Flood | Age of the Hero Twins | Age of Maize | The end of the Long Count |
| Greek | Golden Age | Silver Age | Deucalion's Flood | Bronze Age | Iron Age | The Fates cut the thread |
| Norse | Age of Ymir | Age of the Æsir | The Flood of Ymir's Blood | Age of Heroes | Fimbulwinter | Ragnarök |
| Egyptian | Zep Tepi, the First Time | Reign of Ra | The Eye of Ra Unleashed | Reign of Osiris | Reign of Horus | The Weighing of the Heart |
| Mesopotamian | Age of the Igigi | Age of Kings Before the Flood | The Deluge of Utnapishtim | Age of Gilgamesh | Age of Babylon | The Tablet of Destinies Closes |
| Indian | Satya Yuga | Treta Yuga | Manu's Flood | Dvapara Yuga | Kali Yuga | The End of the Kalpa |
| Chinese | Age of Pangu | Age of Nüwa and Fuxi | The Great Flood Tamed by Yu | Age of the Sage Kings | Age of the Warring States | The Mandate Passes |
| Yoruba | Age of the Waters | Age of Obatala's Making | Olokun's Flood | Age of the Orishas on Earth | Age of Oyo | Èṣù Closes the Crossroads |
| Polynesian | Te Pō, the Night | Te Ao Mārama, the World of Light | The Flood of Tāwhaki | Age of Māui | Age of the Voyagers | The Last Voyage |

### 7.5 On screen
The HUD line shows the age, its rule and the rounds left ("Age of Wood: … (Huracan's Flood in 2)"), and the rounds to
the calendar's end. A banner at every change of age (the status line gives its rule), at the flood and at the end,
with the realm's emblem when it exists. The flood: "−2" rises in blue over every stack it reaches. The battle breakdown
names the age ("+2 Age of the Hero Twins (larger army)"). The end screen of a war decided by the calendar says so.

### 7.6 Computer players
In the two rounds before the flood, a stack of 6 or more attacks at a chance 0.1 lower (use it or lose it). In the
last two rounds of the calendar a player who is not leading attacks at a chance 0.1 lower.

---

## 8. Champion dice (shared by Heroes and Forged dice)

A stack may carry **one champion die**: the hero or a forged die. It is one of the stack's dice.

- **Conquest:** the champion moves in with the army (it leads the charge).
- **Failed attack:** the champion is the die left behind.
- **Losing the territory:** a forged die is destroyed; a hero falls (§5.1).
- **Losing dice** (smite, tribute, hubris, flood): plain dice go first; a stack of 1 die whose die is the champion
  keeps it.
- God powers that change faces (Odin's rerolled 1s, Ra's no 1s) apply to the hero (a d6) but not to forged dice, which
  keep their own faces.
- The chances shown before an attack (`DiceOdds`) include champion dice exactly.

## 9. Forged dice (`forge`)

### 9.1 Rules
Once per turn, for **3 favour** (2 if you hold a Forge site; one site is enough), turn one die of one of your stacks that has no champion
die into a forged die:

| Die | Faces | Average | Best for |
|---|---|---|---|
| **Bronze die** | 3 4 4 5 5 6 | 4.5 | steady: the favourite's attacks, holding a border |
| **Fury die** | 1 1 1 8 8 8 | 4.5 | wild: long-shot attacks against a bigger stack |

### 9.2 On screen
A forged die is a small badge beside the stack (a bronze tile with three pips, a red tile with a flame), or the
pantheon's painted die (art prompts 15); in the battle tray it is framed in its colour and shows its real value (a
fury die's 8 on a six's face). The **Forge** button opens a choice of the two dice, then the stack.

### 9.3 Computer players
After its rites (if rites are on) and keeping its miracle's favour, a computer player forges a bronze die on its
strongest border stack, or a fury die on a stack whose best target is larger than itself.

---

## 10. Wonders (`wonders`)

### 10.1 Rules
- Every pantheon in the war has **one wonder**, placed at setup in the land of the first player of that pantheon: the
  territory of their largest region with the most of their own neighbours (not a holy site).
- **The wonder's territory** gets +2 to defence, whoever holds it.
- **Whoever holds the wonder** has its power, everywhere. Taking an enemy's wonder takes its power from them.

| Pantheon | Wonder | Power for its holder |
|---|---|---|
| Greek | Mount Olympus | +1 to every attack |
| Norse | Yggdrasil | a territory that holds against an attack gains 1 die |
| Egyptian | The Benben Stone | stacks hold 1 more die |
| Mesopotamian | Etemenanki, the Great Ziggurat | +2 reinforcement dice |
| Indian | Mount Meru | +1 to every defence |
| Chinese | Mount Kunlun | +1 reinforcement die, and reinforcements go to the borders first |
| Mayan | The Gate of Xibalba | +2 when attacking a larger stack |
| Yoruba | Ile-Ife, Where the World Began | +1 die on the first territory conquered each turn |
| Polynesian | Hawaiki, the Homeland | your attacks win ties |

These powers differ from the first proposal (miracle discounts, favour): a wonder must matter to every god (§1.4).

### 10.2 On screen
A gold star on the wonder's territory (its painted emblem when it exists, art prompts 13); a banner when a wonder
changes hands; the holder's row in the player list names it ("★ Mount Olympus"). The
breakdown: "+1 Wonder · Mount Olympus", "+2 Wonder · Etemenanki (its walls)".

### 10.3 Computer players
Attacking a wonder scores +0.10.

---

## 11. The Epic realm (size `epic`)

- **64 territories** (Large is 40). Offered in New War (not online: the server has no Epic size).
- **Camera:** the map starts zoomed in on the player's capital (×1.8). *Re-centre* switches between the whole island
  and the capital. When a computer player attacks one of the player's territories off screen, the map pans to it.
- Pairs well with *Ages* (the calendar ends the long tail) and suits 5–8 players.

---

## 12. Campaigns

### 12.1 Which mechanics each campaign uses
Cumulative: every campaign keeps what earlier ones taught.

| # | Campaign | New | All mechanics on |
|---|---|---|---|
| 1 | The Long Winter | — | Classic |
| 2 | The Two Lands | Holy sites | sites |
| 3 | Between the Rivers | Omens | + omens |
| 4 | Where the Ganga Flows | Heroes | + heroes |
| 5 | The Middle Kingdom | Rites | + rites |
| 6 | The Jaguar's Jungle | Ages | + ages |
| 7 | The Crossroads | Forged dice | + forge |
| 8 | The Great Ocean | Wonders; battle 6 on an Epic board | all |

(`Mechanics.CAMPAIGN_INTRO`; a mechanic turned off by its kill switch is skipped.)

### 12.2 The Jaguar's Jungle: the calendar taught one age at a time

| Battle | Calendar |
|---|---|
| 1 · Cenote Country | Mud and Wood only (`last: 1`) |
| 2 · The Usumacinta | + the flood and the Hero Twins (`last: 2`, no end) |
| 3 · The Swamps of Petén | the same |
| 4 · Under the Canopy | all four ages, no end |
| 5 · The Ball Court | all four ages, no end |
| 6 · The Road to Xibalba | the full calendar: the end decides |

From campaign 7 on, every battle has the full calendar.

### 12.3 Sites on the campaign boards
Every board of campaigns 2–8 carries its holy sites in its board file (`"sites": {"<territory>": "<kind>"}`), placed
by `tools/place_campaign_sites.gd` with the same rule as random realms (§3.2), seeded by the battle. The board's cells
are not changed. A battle may name sites at chosen places in its recipe (`"sites": [{"kind": "temple", "at": [u, v]}]`);
the tool puts them on the territory nearest that point first. The Oracle is placed only on the fog battle (battle 4).

### 12.4 The Epic finale
*The Hook of Māui* (Great Ocean, battle 6) is baked as an Epic board (64 territories) from the same recipe.

### 12.5 Briefings
A battle's briefing lists the mechanics in play ("Rules: Holy sites, omens and heroes."), every battle of the campaign
that introduces one says what it is ("New in this campaign: Heroes — …"), and a battle whose calendar is shortened
says how far it runs.

---

## 13. Teaching

- **Tips:** at the start of a war, a page explains each mechanic in play that the player has not been taught yet
  (once per mechanic; `GameSettings.seen_tips`; Settings can show them again).
- **Status line:** the age, the calendar, the omen and the Oracle in the HUD line; hovering a territory names its
  site, wonder or champion die and their rules; every rite, forged die, march and age change is said as it happens.
- **Help:** one section per mechanic, the same text as the tips (`Mechanics.TEXT`).

---

## 14. Measurement

### 14.1 Tools
```sh
# one configuration (headless): N wars of 4 computer players (Warlords and Strategists), medium realm
godot --headless --path . -s tests/mechanics_sim.gd -- --config=sites --wars=300 --out=<file.json>
# every configuration in parallel, then the report docs/mechanics_balance.md
python tools/run_mechanics_sim.py [--wars=300] [--base-wars=1200] [--epic-wars=240] [--configs=rites,mythic] [--report-only]
```
Configurations: `classic`, each mechanic alone, `mythic` (all), and `mythic_epic` (all, Epic realm, 6 players).
Classic and Mythic, the baselines, are measured over 1200 wars (a first-mover rate is ±1.3% there, ±2.7% at 300).
`--configs` plays only those again and keeps the other records. A full run takes about two minutes on 14 cores.

### 14.2 What is measured, and the targets

| Measure | How | Target |
|---|---|---|
| War length | median and 90th percentile of rounds | each mechanic alone within ±25% of Classic; Mythic within +40% |
| Mop-up | rounds from the winner first holding half the land to the end | Ages: at least 30% shorter than Classic |
| First mover | wins of the player moving first (4 players; fair 25%) | 18–32% in every configuration |
| God spread | standard deviation of the gods' win ratios | at most 1.25× Classic's |
| Comebacks | wars won by a player who was not leading in lands at round 5 | informational |
| Land leader | win ratio of the player with the most land at round 5 | the baseline for sites and wonders |
| Sites | win ratio of the player holding the most sites at round 6, per kind of site | ≤ 1.15× the land leader's |
| Heroes | average final level; win ratio of the highest-level hero at round 8 | level 2.0–3.2; ratio ≤ 1.8 |
| Rites | rites bought per player; win ratio per main branch | 3–6 per player; each branch 0.8–1.25 |
| Ages | share of wars decided by the calendar; dice lost to the flood; the longest wars | 10–40%; 90th percentile ≥ 25% shorter |
| Forge | dice forged per player, bronze vs fury | informational |
| Wonders | wonders changing hands; win ratio of a player holding a captured wonder at round 8 | ≤ 1.0× the land leader's |

Why a baseline: whoever is ahead holds more of everything, so "the holder of X wins 2.5×" says little alone. In every
configuration the player with the most land at round 5 already wins 2.4–2.9× their share; a site or a wonder is too
strong only if holding it wins clearly more than leading in land does. (The first targets were absolute, 1.0–1.6 for
sites and ≤ 2.0 for wonders; the first run showed them to measure being ahead, not the mechanic.)

### 14.3 Results and tuning
The latest report is `docs/mechanics_balance.md`. What the runs changed:

| Run | Found | Changed |
|---|---|---|
| 1 | Rites: 7.4 bought per player (almost the whole tree); Mysteries won 1.36×, War 0.80× (Temple Choirs doubled every favour gain). Heroes: average final level 3.49. | Rites 3/5/8 → 4/7/10; Temple Choirs +1 favour per turn instead of +1 per gain; hero levels at 2/5/9 → 3/7/12 |
| 2 | Branches even (0.96–1.06); heroes 3.18; still 6.4 rites per player | Rites → 5/8/11 |
| 3 | 6.3 rites per player: the price barely matters, favour income does | none (see below) |
| 4 | Mythic first mover 36% over 300 wars; 31% over 1200 (Classic 28%): noise | baselines measured over 1200 wars |

Still outside a target:
- **Rites per player (6.3 of 9, target 3–6).** Fighting earns favour faster than rites spend it; prices from 3/5/8 to
  5/8/11 moved the count from 7.4 to 6.3. The lever is favour income (+1 per battle for each side), which also feeds
  the gods' miracles, so it is left for a decision rather than tuned here. The branches are even.
- **Ages mop-up (−8%, target −30%).** The mop-up of wars won by conquest is barely shorter; the long count cuts the
  longest wars instead (90th percentile −32%) and decides a third of them. The target is kept to show it.

`tests/sim_test.gd` also plays a quarter of its wars with the Mythic rules and checks the rule invariants with them
(dice within each territory's cap, at most one champion die per stack, sites and wonders on real territories, every
war ends).

---

## 15. Code map

| File | What |
|---|---|
| `core/mechanics.gd` | the switches: ids, names, texts, presets, kill switches, campaign intros, `rules_for_campaign` |
| `core/holy_sites.gd` | site kinds, names by realm, placement and the fair deal |
| `core/omens.gd` | the omens and their draw |
| `core/ages.gd` | the ages, the calendar, names by realm |
| `core/heroes.gd` | the heroes and their levels |
| `core/rites.gd` | the tree of rites |
| `core/forge.gd` | the forged dice and their faces |
| `core/wonders.gd` | the wonders, their powers and placement |
| `core/match_state.gd` | the rules: `rules`, `sites`, `wonders`, champion dice, effect parts, round start, the new actions (`buy_rite`, `forge`, `march`) |
| `core/dice_odds.gd` | exact chances with champion dice |
| `ai/ai_player.gd` | `choose_action` (miracle, rite, forge, march, attack) and `play_turn` |
| `presentation/…` | New War's Rules option and Custom page, the HUD line, the Rites / Forge / Hero buttons and pages, map emblems and auras, battle panel champion dice, banners, tips, Help |
| `tests/mechanics_sim.gd`, `tools/run_mechanics_sim.py` | the measurement (§14) |
| `tools/place_campaign_sites.gd` | the sites of the campaign boards (§12.3) |
| `docs/art_prompts/11_…`–`15_…` | the art still to make (§16) |

## 16. Art
Everything is drawn in code until its pictures exist; the prompts are in `docs/art_prompts/` (57 prompts). Each
picture is optional: `tools/prepare_assets.py generated` cuts it into the game's assets when it exists
(`OPTIONAL` in `tools/generated_art.py`), and the game uses it from then on.

| Prompts | Pictures | Becomes | Used by |
|---|---|---|---|
| 11 holy sites | 9 (a row of 5 per realm) | `assets/sites/<realm>/1-5.png` | the map's site emblems |
| 12 heroes | 9 portraits | `assets/heroes/<pantheon>.jpg` | the Hero button (`Heroes.portrait_path`) |
| 13 wonders | 9 | `assets/wonders/<pantheon>.png` | the map's wonder emblem |
| 14 ages and omens | 9 rows of 6 + 9 icons | `assets/ages/<realm>/1-6.png`, `assets/omens/<id>.png` | the banners |
| 15 forged dice and rites | 9 pairs + 3 rows of 4 | `assets/forge/<pantheon>/1-2.png`, `assets/rites/<branch>/1-4.png` | map badges and battle dice; the rites tree |

## 17. Not in this version
- Online play with these mechanics (the Go server runs Classic).
- A battle objective that requires the new mechanic (e.g. "hold both temples for 3 turns").
- Epic map helpers beyond the camera: a minimap and arrows at the screen's edge.
- Pantheon-specific rites and hero signature powers.
