# Mythic mechanics — specification

Seven optional mechanics and a larger realm size that make a war change as it goes, while the battle stays a roll of
dice. Each one is a **switch**: off, the game plays exactly as before (*Classic*). This document is the design; the
code follows it. Numbers here are the values in the code; the code is the source of truth (`core/mechanics.gd` and
the files it names).

| # | Mechanic | id | In one line | Taught in campaign |
|---|---|---|---|---|
| 1 | Holy sites | `sites` | Sacred grounds where you build a Temple for favour (taking the land razes it); under fog, the Oracle stands at the centre. | 2 · The Two Lands |
| 2 | Omens | `omens` | Each round the sky gives one rule to everyone. | 3 · Between the Rivers |
| 3 | Heroes | `heroes` | A champion die that leads your armies and grows stronger with each victory. | 4 · Where the Ganga Flows |
| 4 | Rites | `rites` | A small tree of permanent powers, bought with favour. | 5 · The Middle Kingdom |
| 5 | Ages of the war | `ages` | Four ages on a calendar, each changing one rule; a flood; the calendar's end decides the war. | 6 · The Jaguar's Jungle |
| 6 | Forged dice | `forge` | Turn one die of a stack into a bronze die (steady) or a fury die (wild), for favour. | 7 · The Crossroads |
| — | Epic realm | size `epic` | 64 territories: a realm larger than the screen. | 8 · The Great Ocean, battle 6 |

---

## 1. Principles

1. **The battle stays the dice.** No mechanic adds a second way to take land. They change bonuses, caps, reach and
   what a territory is worth, and the battle panel names every one of them ("+1 Blood Moon").
2. **One rule per item.** A site, an omen, an age, a rite: each changes one thing, said in one sentence.
3. **Every mechanic is a switch,** independent of the others, and measured alone and together (§14).
4. **Useful to every god, under every option.** A mechanic that only helps the 9 gods with miracles (or only works
   with fog of war, or only on boards with obstacles) is redesigned or limited to where it works. This is why the
   Temple gives reinforcements and not favour, and why the Oracle exists only under fog.
5. **Learn one at a time.** The campaigns introduce one mechanic each, in the order of the table above, and keep it
   on in every later campaign.

---

## 2. Switches

### 2.1 The rule set of a war
A war carries `rules`: the set of mechanics that are on (`MatchState.rules`, e.g. `{"sites": true, "heroes": true}`).
An empty set means no mechanics. The rule set is fixed for the whole war, saved with it, and shown in the war's HUD.

| Where | Rule set |
|---|---|
| **New War / Quick War** | New War's *Rules* step: **Classic** (no mechanics, and no gods either) or **Mythic** (the gods, and a switch for each mechanic, all on at first) |
| **Campaigns** | every mechanic introduced by this campaign or an earlier one (§12) |
| **Online** | the lobby's *Rules* when opening a war: **Mythic with your mechanics** (those switched on in New War), **Mythic, gods only**, or **Classic** (no gods). The server runs the same rules (rules version 2, ONLINE.md); the Oracle is never in an online war (it needs the fog of war). Quick wars (matchmaking) are Mythic, gods only. |

### 2.2 Turning a mechanic off for the whole game (kill switch)
`Mechanics.AVAILABLE` in `core/mechanics.gd` has one line per mechanic (and one for the Epic size). Set one to `false`
and the mechanic disappears everywhere: it is not offered in New War, *Mythic* leaves it out, campaigns skip it, saved
choices that name it are ignored, and the simulator skips it. Nothing else needs to change.

### 2.3 How a mechanic reaches the rules
All effects go through the same path as the gods' powers: a mechanic contributes **effect parts**
(`[label, {effect key: value}]`) to a player (`MatchState._parts`). The parts are merged like the gods' (numbers add,
flags or, multipliers multiply, limits take the lowest), and `MatchState.sources()` names each part in the battle
breakdown. Effects tied to a place (Temples, the Oracle, champion dice) are read where the place matters
(`reinforcement_preview`, `attack_modifiers`, `can_see`).

---

## 3. Holy sites (`sites`)

### 3.1 Rules
A holy site is a building on **sacred ground**. The grounds are few and fixed. The Temple grounds are empty when the
war begins; the Oracle, one on the whole map, stands from the start.

| Site | Its ground | Effect for its holder | Cost |
|---|---|---|---|
| **Temple** | one in every player's land | +2 reinforcement dice at the end of each turn | 6 favour |
| **Oracle** | the territory nearest the island's middle, **only under fog of war** | sees the whole map | none: it stands from the start |

- **The Oracle** stands from the start, is never razed and serves whoever holds its land: taking it takes the
  Oracle (a banner, "X takes The Oracle"; event `site_taken`). It is not built (`HolySites.STANDING`).
- **Building:** whoever holds a Temple ground with nothing on it may build its Temple, for favour, on their turn (any number
  of times a turn, as far as the favour goes). The Build button builds on the selected ground, or on the player's
  only one, or asks which (`MatchState.build`, `build_block_reason`).
- **Razing:** taking a ground with its Temple on it razes the Temple. The ground stays sacred: its new holder may build
  their own there. So a player may hold several Temples, and **Temples stack:** two give +4.
- **Grounds are not sites:** a ground with nothing on it does nothing.
- The Oracle's sight is shown in the HUD line ("no fog for you").

### 3.2 Where
- **The Oracle's ground** (with fog): the territory nearest the island's middle (`HolySites.oracle_ground`). It
  starts with **a single die**, whoever it is dealt to (their other dice go elsewhere in their land, and no head
  start die goes there): its sight must be defended from the first turn.
- **The Temple grounds:** after the deal (random or a campaign's regions), one in each player's largest region: the
  territory with the most of their own neighbours, kept apart from the Oracle's ground
  (`HolySites.temple_grounds`). Every player starts with exactly one, so the deal is fair by construction.
- The same rule on every map, campaign boards included: a board file carries no sites.
- **Fixed shapes** (`HolySites.shape_grounds`): every ground is redrawn as one of three shapes, twice as wide as deep
  on the map's layout: an **oval**, a **lozenge** or a **cushion** (the Temple grounds take turns through them; the
  Oracle's is the oval), each 1.6 average territories large (`GROUND_SIZE`). The Oracle's shape is centred on the
  cell nearest the island's middle; a Temple's on the cell of its ground where the shape fits best (most land, the
  building's and the dice's spots free). A ground takes the cells inside its shape from its neighbours, nearest
  first (each keeps 6 cells and stays in one piece; a ground already shaped gives none) and hands its cells outside
  the shape to the neighbour they touch most. If a neighbour cannot give up the building's or the dice's spot, the
  next best middle is tried. The middles are kept in `MatchState.ground_centres`.
- **Rounder land around them** (and on every map, Classic included): then the ordinary territories trade border
  cells while that shortens the borders between them or evens out their sizes (`RealmMap.compact`; each territory
  stays in one piece and keeps half the average size; the grounds are left as they are). It undoes the thin strips
  a ground leaves beside it and makes every territory blockier, so each one's dice stand well inside it.
- **The building and the dice** stand at fixed places on the shape (`HolySites.BUILDING_AT`, `STACK_AT`, layout
  units from the middle): the Temple a little left of the middle with its dice to its right, the Oracle's tower in
  the very middle with its dice beside it; far enough apart that the picture never covers the dice.

### 3.3 Names
The Temple's name comes from the realm (the map's look); the Oracle, one on the whole map, is "The Oracle"
everywhere.

| Realm | Temple |
|---|---|
| Greek | Temple of Olympian Zeus |
| Norse | The Hof of Uppsala |
| Egyptian | Karnak |
| Mesopotamian | The Eanna of Uruk |
| Indian | Amaravati, Indra's City |
| Chinese | The Altar of Heaven |
| Mayan | The Temple of the Feathered Serpent |
| Yoruba | The Shrine of Obatala |
| Polynesian | The Marae of Tāne |

### 3.4 On the map
- A ground is larger and raised, in its holder's colour like any land. With nothing on it, it shows a stone foundation; once built, its building
  (§13.1). The site's painted emblem (the Temple `assets/sites/<realm>/1.png`, art prompts 11; the Oracle one
  for every realm, `assets/sites/oracle.png`, the all-seeing eye, a copy of the Indian row's 5) is its picture on the territory card and on the Build button.
- A site built: its name as a banner, with what it does. A site razed: dust and "… razed" over the land; the player
  whose site it was is told.

### 3.5 Computer players
- **Building:** a Temple, with the favour left after keeping enough for their costliest
  miracle; above the Novice, not on a ground a rival stack next to it is as large as (it would be razed again).
- **Attacking:** a sacred ground scores +0.04, +0.04 more with a rival's site on it (taking it razes the site), the
  Oracle's +0.08, so the computer goes for them when the odds are close.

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
The omen's chip in the top bar (its emblem; its rule as the tooltip) opens the world panel (§13.1). A banner
announces each new omen with its emblem and rule. The battle breakdown names it ("+1 Omen · Blood Moon").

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

| Pantheon | Hero | Portrait |
|---|---|---|
| Greek | Heracles, the Twelve Labours | painted (`assets/heroes/`) |
| Norse | Sigurd, Slayer of Fáfnir | painted (`assets/heroes/`) |
| Egyptian | Horus the Younger, Avenger of His Father | painted (`assets/heroes/`) |
| Mesopotamian | Gilgamesh, King of Uruk | painted (`assets/heroes/`) |
| Indian | Arjuna, the Archer of the Mahabharata | painted (`assets/heroes/`) |
| Chinese | Erlang Shen, the Third Eye | painted (`assets/heroes/`) |
| Mayan | Hunahpu and Xbalanque, the Hero Twins | painted (`assets/heroes/`) |
| Yoruba | Oranmiyan, Founder of Oyo | painted (`assets/heroes/`) |
| Polynesian | Rātā, Builder of the Waka | painted (`assets/heroes/`) |

### 5.3 On screen
The hero is the gold portrait die on top of its stack; the territory card gives its level and bonus. Its name and
level are in the player list and on the **Hero** button (its portrait, the level as a badge). In a battle the hero's die is framed in gold with a crown and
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
The age's chip in the top bar (its emblem, the round as a badge) opens the world panel: the age, its rule, the
calendar, the rounds to the next age and to the end (§13.1). A banner at every change of age (the status line gives its rule), at the flood and at the end,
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
Once per turn, for **3 favour**, turn one die of one of your stacks that has no champion
die into a forged die:

| Die | Faces | Average | Best for |
|---|---|---|---|
| **Bronze die** | 3 4 4 5 5 6 | 4.5 | steady: the favourite's attacks, holding a border |
| **Fury die** | 1 1 1 8 8 8 | 4.5 | wild: long-shot attacks against a bigger stack |

### 9.2 On screen
A forged die is the plain bronze or red die on top of its stack, and the territory card shows the pantheon's painted
die (art prompts 15); in the battle tray it is framed in its colour and shows its real value (a
fury die's 8 on a six's face). The **Forge** button opens a choice of the two dice, then the stack.

### 9.3 Computer players
After its rites (if rites are on) and keeping its miracle's favour, a computer player forges a bronze die on its
strongest border stack, or a fury die on a stack whose best target is larger than itself.

---

## 10. Wonders (removed)

Every pantheon's wonder once stood in its first player's land, with its power for whoever held it. They were taken
out: they crowded the map, repeated when two players shared a pantheon, and played like one more god's boon. The
id `wonders` is no longer a mechanic; a saved choice naming it is ignored (`Mechanics.rules_from`).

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
| 8 | The Great Ocean | battle 6 on an Epic board | all |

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

### 12.3 Sacred grounds on the campaign boards
The boards carry no sites: every battle places its grounds as a random war does (§3.2), after the regions are dealt,
so each side's Temple ground is in its own region. The Oracle's ground appears only on the fog battle (battle 4).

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
- **The territory card:** hovering or selecting a territory describes everything on it (§13.1).
- **Status line:** the Oracle in the HUD line; every rite, forged die, march and age change is said as it happens.
- **Help:** one page per mechanic: its pictures as a slideshow, each with its name and effect, and `Mechanics.SUMMARY`.

### 13.1 Seeing the mechanics

The map carries no labels, emblems or badges: it shows only land, buildings and dice. Everything is described
in one place, the territory card, and the world's state sits in the top bar.

- **Sacred grounds are different land:** a fixed shape (an oval, a lozenge or a cushion, §3.2), standing higher
  than the land around it, its ground its holder's colour like any land (no paving, which hid the borders and the
  colour).
- **Buildings.** The Temple, the realm's own, stands a little left of its ground's middle with the dice to its right;
  the Oracle, the white tower of Delphi on every map, in the very middle of its ground. A ground with nothing built
  on it shows a low stone foundation there. The pictures are `assets/buildings/<realm>/1.png` (art prompts 16) and
  `assets/buildings/oracle.png` (a copy of the Greek row's 2), two cells wide (the Oracle's tower 1.4); the game
  draws a building in blocks of stone if its picture is missing.
- **Buildings never cover dice.** The building's and the dice's places on a ground are fixed apart
  (`HolySites.STACK_AT`), and a neighbouring stack whose dice a building would hide (standing behind its picture), or that would
  stand on a ground's stack, moves to the deepest cell of its own territory that is in the clear, so it stays well
  inside its land (`RealmView._clear_stacks`, `territory_anchor`). Every other stack stands on its territory's
  deepest cell. Buildings and stacks
  are drawn together, back to front.
- **Champion dice in the stack.** The top die of the stack's front column is the champion: the hero's die shows
  their portrait on a gold face (`DiceArt.hero_skin`); a forged die is plain bronze or fury red.
- **The territory card** (`presentation/territory_card.gd`), over the map's lower left corner while a territory is
  hovered or selected: its holder and dice, then one row per thing on it, each with its picture, its name and
  what it does:
  - the sacred ground: the site standing on it, or what its holder may build there and for how much;
  - the hero (level, bonus, battles to the next level) or forged die;
  - a ward.

  A plain territory shows no card. Under fog, an unseen territory's card shows only its site (they are
  known to all), not its holder, dice or champion.
- **The top bar.** The Leave button is an icon in the left corner. In the right corner are two chips: the age's
  emblem with the round, and the omen's emblem. Either one opens the **world panel** (`presentation/world_panel.gd`)
  over the map's upper right corner, and a click closes it. The panel holds:
  - the age that rules, with its emblem, name and rule, and the round, the next age and the end;
  - the calendar: the ages as coloured stretches of rounds, a marker on the round now, the flood's line and the
    end's emblem (its tooltip spells out the whole calendar);
  - this round's omen, with its emblem and rule.

  The players' list keeps its full height. The age and the omen tint the land: warm in the first age, cool in the
  second, bronze in the third, grey in the last. A Blood Moon reddens it and an Eclipse darkens it.
- **The buttons** under the map are icons in groups, each with a badge:
  - the miracles (the god's portrait, with the cost);
  - the myth: Build (the cost; lit when a ground of the player's can be built on), Rites (the number owned), Forge
    (the cost) and Hero (the level, or "–" when fallen);
  - the views: Players (only when the side panel is hidden) and Re-centre.

  End turn keeps its text. Each icon's tooltip says what it does and costs.
- **Announcements:** a new age, the flood, an omen and the calendar's end show their emblem large, with what they
  do on a dark plate under it. The flood flashes every stack it strikes in blue.
- **Battles:** every bonus is a chip: the emblem of its source (the god's portrait, the hero, the age,
  the omen or the rite), its value and its name. The chips count into the total one by one, after
  the dice.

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
| Land leader | win ratio of the player with the most land at round 5 | the baseline for sites |
| Sites | Temples built and razed per war; win ratio of a player with a Temple standing at round 6 (and of the one with the most sites standing) | a Temple ≤ 1.0× the land leader's |
| Heroes | average final level; win ratio of the highest-level hero at round 8 | level 2.0–3.2; ratio ≤ 1.8 |
| Rites | rites bought per player; win ratio per main branch | 3–6 per player; each branch 0.8–1.25 |
| Ages | share of wars decided by the calendar; dice lost to the flood; the longest wars | 10–40%; 90th percentile ≥ 25% shorter |
| Forge | dice forged per player, bronze vs fury | informational |

Why a baseline: whoever is ahead holds more of everything, so "the holder of X wins 2.5×" says little alone. In every
configuration the player with the most land at round 5 already wins 2.4–2.9× their share; a site is too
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
(dice within each territory's cap, at most one champion die per stack, sites on real territories, every
war ends).

---

## 15. Code map

| File | What |
|---|---|
| `core/mechanics.gd` | the switches: ids, names, texts, kill switches, campaign intros, `rules_for_campaign` |
| `core/holy_sites.gd` | site kinds, costs, names by realm, where the grounds go and their fixed shapes (`shape_grounds`) |
| `core/omens.gd` | the omens and their draw |
| `core/ages.gd` | the ages, the calendar, names by realm |
| `core/heroes.gd` | the heroes and their levels |
| `core/rites.gd` | the tree of rites |
| `core/forge.gd` | the forged dice and their faces |
| `core/match_state.gd` | the rules: `rules`, `sites` (grounds), `built` and `ground_centres`, champion dice, effect parts, round start, the new actions (`build`, `buy_rite`, `forge`, `march`) |
| `core/dice_odds.gd` | exact chances with champion dice |
| `ai/ai_player.gd` | `choose_action` (miracle, build, rite, forge, march, attack) and `play_turn` |
| `presentation/map/realm_view.gd` | raised site land, the white band around the player's lands, the buildings, champion dice in the stacks, the world tint (§13.1) |
| `presentation/map/dice_art.gd` | the dice atlas, with a hero's portrait face per pantheon |
| `presentation/territory_card.gd` | the card describing a territory (§13.1) |
| `presentation/world_panel.gd` | the age, the calendar and the omen, opened from the top bar's chips (§13.1) |
| `presentation/action_button.gd` | the icon buttons with a badge |
| `presentation/battle_panel.gd` | the bonus chips counted into the totals, champion dice |
| `presentation/…` | New War's Rules step (`new_war_rules.gd`), the Build / Rites / Forge / Hero buttons and pages, banners, tips, Help |
| `tests/mechanics_sim.gd`, `tools/run_mechanics_sim.py` | the measurement (§14) |
| `docs/art_prompts/11_…`–`16_…` | the art (§16) |

## 16. Art
The pictures of prompts 11, 12 and 14–16 are in the game (the wonders' of 13 and 16 are no longer used). The game still draws its own emblem for
anything whose picture is missing, so a mechanic never depends on its art. The sources are sorted into one folder per
prompt file under the art folder (`holy_sites/`, `heroes/`, `wonders/`, `ages_omens/`, `forged_dice_rites/`,
`buildings/`), keep the
generator's names, and are listed in `MYTHIC` in `tools/generated_art.py`; to make the assets again:
`python tools/prepare_assets.py mythic --source=D:/assets/images/dice-wars`.

| Prompts | Pictures | Becomes | Used by |
|---|---|---|---|
| 11 holy sites | 9 (a row of 5 per realm; the Temple's 1 is used, and the Indian 5 as `assets/sites/oracle.png`) | `assets/sites/<realm>/1-5.png` | the territory card, the Build button |
| 12 heroes | 9 portraits | `assets/heroes/<pantheon>.jpg` | the Hero button (`Heroes.portrait_path`) |
| 13 wonders | 9 | `assets/wonders/<pantheon>.png` | no longer used (§10) |
| 14 ages and omens | 9 rows of 6 + 9 icons | `assets/ages/<realm>/1-6.png`, `assets/omens/<id>.png` | the banners |
| 15 forged dice and rites | 9 pairs + 3 rows of 4 | `assets/forge/<pantheon>/1-2.png`, `assets/rites/<branch>/1-4.png` | the Forge button and card, battle dice; the rites tree |
| 16 buildings | 9 (a row of 3 per realm: the Temple's 1 is used, the Greek 2 as `assets/buildings/oracle.png`; 3, the wonder, no longer) | `assets/buildings/<realm>/1-3.png` | the buildings on the map |

## 17. Not in this version
- A battle objective that requires the new mechanic (e.g. "hold both temples for 3 turns").
- Epic map helpers beyond the camera: a minimap and arrows at the screen's edge.
- Pantheon-specific rites and hero signature powers.
