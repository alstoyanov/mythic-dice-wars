# Campaigns and obstacles — specification

A chain of eight story campaigns, fought on hand-designed boards whose mountains, rivers, swamps and canyons
break the land into regions joined by a few passes. This document is the design. The code follows it:
`core/campaign_catalog.gd` (the campaigns and their boards' recipes), `core/campaign_story.gd` (the texts),
`campaigns/maps/` (the baked boards), `session/campaign_progress.gd` (the player's progress) and the screens
`presentation/campaigns.gd` and `presentation/campaign_screen.gd`.

## 1. Goals

- **A path through the game**: from the first war to the ninth pantheon, each campaign teaching a little more
  (obstacles, larger boards, more rivals, fog, stronger computer players).
- **Boards with a shape**: choke points, passes and river crossings make places worth fighting over, where a
  random board has none. The board is the same every time a battle is played, so it can be learned.
- **Every realm in its own land**: the Norse campaign is fought among snowy mountains, the Egyptian along the Nile.
- **One new rule at a time**: an obstacle only means "these two lands do not touch". From the second campaign on,
  each campaign up to the seventh brings in one mythic mechanic and keeps the ones before (holy sites, omens,
  heroes, rites, ages, forged dice; the eighth, the finale, plays them all, its last battle on an Epic board): [MECHANICS.md](MECHANICS.md) §12. A mechanic switched off for
  the whole game is simply left out.

## 2. The chain

Nine pantheons, eight campaigns. Each campaign is fought **in the enemy's realm** (its colours, its obstacles,
its menu look). After it, the defeated pantheon becomes the player's for the next campaign.

| # | Campaign | You | Against | Obstacles (the realm's land) |
|---|---|---|---|---|
| 1 | The Long Winter | Greek | Norse | snowy mountains, ice crevasses, pine forest |
| 2 | The Two Lands | Norse | Egyptian | the Nile, sand dunes, dry wadis |
| 3 | Between the Rivers | Egyptian | Mesopotamian | Tigris and Euphrates, reed marshes, dunes |
| 4 | Where the Ganga Flows | Mesopotamian | Indian | the Himalaya, the Ganga, monsoon jungle |
| 5 | The Middle Kingdom | Indian | Chinese | karst peaks, the Yellow River, gorges, bamboo |
| 6 | The Jaguar's Jungle | Chinese | Mayan | jungle, cenotes, swamps, rivers |
| 7 | The Crossroads | Mayan | Yoruba | the Niger and the Osun, sacred groves, rock hills |
| 8 | The Great Ocean | Yoruba | Polynesian | sea channels, lava fields, volcanoes, forest |

- **Unlocking:** only campaign 1 at first. Winning the last battle of a campaign unlocks the next one.
- **Inside a campaign** the battles are played in order. A won battle can be replayed at any time (nothing is
  lost by losing a replay).
- Skirmish (New War), Quick War and online play stay as they are: every pantheon is free to play there from the
  start. The campaigns lock only themselves.
- **The Google Play edition** (`Edition`, GAME_DESIGN §2) is free to start: campaigns 1 and 2 are open, 3–8 show
  *Full game* and a padlock and open the offer of the full game. Winning campaign 2 ends with *The journey goes on
  in the full game* and the offer.

## 3. Battles

Every campaign has **six battles**: two on small boards (18 territories), two on medium (28), two on large (40).

| Battle | Board | Rivals | Notes |
|---|---|---|---|
| 1 | small | 1 | one obstacle, explained in the briefing |
| 2 | small | 2 | |
| 3 | medium | 2 | **regions**: each side starts in its own part of the realm |
| 4 | medium | 2 | **fog of war** (a blizzard, a sandstorm, mist…) |
| 5 | large | 3 | **regions** |
| 6 | large | 3 | the finale: the realm's strongest pairings |

- **Rivals** are gods of the enemy pantheon, each with a primary and a secondary god (as in a war; no god twice in
  one battle). They also fight each other: a war of all against all, as everywhere else in the game.
- **The player's gods:** chosen before every battle from the campaign's pantheon (the usual Choose your gods screen).
- **Computer level** per battle (Novice 0, Warlord 1, Strategist 2), rising through each campaign and from one
  campaign to the next. A **difficulty** for all campaigns (Easy, Normal, Hard) moves every rival one level down or up
  (from 0 to 2). Normal is the default; it can be changed on the campaign screen at any time.
- **Other options** are fixed: the secondary god wakes after 4 conquests, the turn order is balanced (head start),
  and the board (squares or hexagons) is part of the battle's design (odd battles squares, even battles hexagons).
- **Starting lands:** *random* (dealt as in any war) or *regions*: every side gets an even share of the
  territories, grown outwards from its own corner of the realm (see §5.4), so the obstacles between the regions
  are the front lines.
- **Winning** a battle means winning the war (the last one standing). Losing offers *Try again* (the same board,
  a new deal and new dice).

## 4. Obstacles

### 4.1 Rules

- An obstacle is a group of **cells of land that belong to no territory**. Territories next to it do not touch
  each other across it, however close they look: they are not neighbours and cannot attack each other there.
- Nothing else changes. An obstacle has no owner and no dice. It cannot be attacked, crossed, or used by a god.
- Obstacles count as **visible** under fog of war (the land is known; only the armies are hidden).

### 4.2 Kinds

All kinds work the same in the rules; they differ only in how they look. Each realm draws a kind in its own style
(snowy peaks in the North, karst pillars in China, volcanoes in Polynesia).

| Kind | Looks | Height | Styles |
|---|---|---|---|
| mountains | peaks rising from a rocky plateau | raised (the highest land) | snow, rock, karst, granite domes, volcanic |
| forest | trees close together on dark ground | raised | pine, broadleaf, jungle, bamboo |
| river | water in a channel; a waterfall where it leaves the island's edge | sunk below the land | river, lagoon (sea blue) |
| swamp | murky ground, pools and reeds | a little below the land | — |
| canyon | a deep cut with the land's cliffs as its walls | deep | rock, ice (crevasses), cenote |
| lava | black crust with glowing cracks | level with the land | — |
| dunes | pale sand with wind-shaped crests | level with the land | — |

Obstacles are **painted in the same colours every time**: unlike the territories, they are never tinted by an
owner. So they can be painted pictures (GAME_DESIGN §8.2 keeps the territories flat). Until the pictures exist, the
game draws every kind in code (flat shapes in the style of the map). When a style's pictures are in
`assets/obstacles/<style>/1.png … 4.png`, they replace the drawn peaks and trees (§8).

### 4.3 How a board with obstacles must look

- **Never a cut-off area**: every territory can be reached from every other, through passes if not directly. The
  baking tool (§5) refuses a board that breaks this, and the tests check every board again.
- **Choke points on purpose**: an obstacle that crosses the island has 1 to 3 **gaps** (a mountain pass, a river
  ford) of about 2 cells. A board's regions are joined by few gaps, never by one long front.
- **Obstacles are thin**: 1 to 2 cells wide (a river about 1, a mountain range about 2), and their blobs (a swamp,
  a forest, a lake) about the size of one or two territories. A board loses at most about a fifth of its land to
  them, and the island is made larger to keep the territories their usual size.
- **Lines stay unbroken**: on the square board a line of obstacle cells touches along cell sides, never only at
  corners (that would look like a chain of beads).
- Small bits of land that an obstacle cuts off (a few cells at the coast) become part of the obstacle. A large cut-off
  area is an error in the design.

## 5. Predefined boards

### 5.1 Recipes

A board is designed as a **recipe** in `core/campaign_catalog.gd`: the size, the board kind and a list of
features in coordinates relative to the island (u from −1 at its left edge to 1 at its right edge, v from −1 at the
top to 1 at the bottom; beyond ±1 is the sea):

```gdscript
{"kind": "river", "path": [[-1.3, -0.2], [0.0, 0.1], [1.3, -0.1]], "width": 1.2, "gaps": [0.3, 0.7]}
{"kind": "mountains", "ring": [0.0, 0.0, 0.45], "width": 1.8, "gaps": [0.1, 0.45, 0.78]}
{"kind": "swamp", "at": [0.4, 0.5], "radius": 0.22}
```

- `path`: a line through these points, made to wander a little (seeded), `width` cells wide; `gaps`: where along the
  line (0 = its start, 1 = its end) the land goes through, `gap` cells long (default 2).
- `ring`: a closed line (centre u, v and radius), with gaps the same way.
- `at` + `radius`: a blob with an irregular edge.

### 5.2 Baking

`godot --headless --path . -s tools/bake_campaign_maps.gd` turns every recipe into fixed boards in
`campaigns/maps/<campaign>_<battle>_<wide|tall>.json`. For each recipe:

1. The island is made as for a random war (a wobbly ellipse), larger by the land the obstacles will take.
2. The features are drawn into its cells; a line on the square board is closed up where it would only touch at corners.
3. The largest piece of land is kept; small cut-off pieces become obstacle; a large one fails the recipe.
4. The territories grow from spread seeds over the land, never into an obstacle.
5. Checks: the territory count; every territory has at least 8 cells; all territories are connected; every
   line that crosses the island really divides it when its gaps are closed (no leaks between its cells).
6. If a check fails, the next seed is tried (up to 40); the seed that worked is written into the board.

The game only reads the baked boards, so a board never changes when the generator does. A board file can also be
edited by hand (two characters per cell, see `RealmMap.to_dict`).

### 5.3 Two orientations

Every board is baked twice, from the same recipe: **wide** (aspect 1.7, a computer or a phone held sideways) and
**tall** (0.85, a phone held upright). The game picks the one that fits the screen when the battle starts. The
features keep their place on the island (a river from west to east stays one), so the two boards are the same
design, not the same cells.

### 5.4 Regions

For a *regions* battle every side gets an anchor (the recipe's `anchors`, else evenly round the island, the player
in the lower left). The territory nearest each anchor is that side's first. Then the side with the fewest territories
takes the free territory next to its land that is nearest its anchor, until each has its share (an even split). The
dice are then placed as in any war.

## 6. Screens and flow

```
Main menu ─► Campaigns ─► Campaign ─► Choose your gods ─► War ─► (Continue | Try again | Campaign)
                 (list)     (map + briefing)                         │
                              ▲───────── story pages ◄───────────────┘
```

- **Campaigns** (main menu → *Campaigns*): the eight campaigns as cards: the two pantheons' dice facing each other,
  the title, the progress (*3 / 6*), a lock (and *Win "…" to unlock*) or a mark when won. The look of the player's own
  realm.
- **Campaign**: the realm's look. The campaign's map with the six battles as medallions on a winding road (won ones
  marked, the next one glowing, later ones locked), and the chosen battle's **briefing**: its name, board size and
  kind, the rivals (portraits), what is special (obstacles, regions, fog), the story text, *See the board* (the board
  with its starting lands, over the screen), the difficulty, and **Start**. Also: the story so far.
- **Story pages** (over the campaign screen): the campaign's opening (shown the first time it is opened), a line after
  each won battle, and the ending after the last (with "*The next campaign is open*").
- **War**: as any war, but the result offers **Continue** (back to the campaign, the victory text shown there) after a
  win, and **Try again** or **Campaign** after a defeat. *Leave* returns to the campaign.

## 7. Story

A thread through all eight campaigns, told in short texts: an opening and an ending per campaign, two or three
sentences of briefing per battle and a line or two after a win. The gods are rivals, not villains. Every realm
defends its land, and the defeated join the journey.

> The realms of the gods are islands that float on the winds of the upper sky, each above its own people. In this
> age the winds have turned, and the islands are drifting into one another. Where two realms touch, their gods must
> settle who holds the borderland. Each campaign ends with a clue that sends the defeated pantheon, now the
> player's, onward to the next realm, until the Polynesian gods reveal what is drawing the islands together: the
> tide of the Great Ocean from which every island was once fished up. The last ending lets the nine realms settle side
> by side, as one archipelago in the sky.

## 8. Art

Prompts: [art_prompts/09_obstacles.md](art_prompts/09_obstacles.md) and
[art_prompts/10_campaigns.md](art_prompts/10_campaigns.md).

- **Obstacle pieces** for the raised kinds, one set per style (four peaks, four clumps of trees), isometric, lit from
  the top left, on white, cut out by `tools/prepare_assets.py generated` into `assets/obstacles/<style>/1.png … 4.png`.
  Each mountain or forest cell then shows one piece (chosen by the cell, so the board always looks the same) in place
  of the drawn one. The flat kinds (water, swamp, lava, sand, canyons) stay drawn in code: they lie under the land,
  where a painted piece would be covered by it. All nine styles are made; the karst pillars' mist and the volcanoes'
  smoke are cut see-through (`pieces:4:mist` in `tools/generated_art.py`).
- **Campaign art**, per campaign: a painted **map** of the realm without words (`assets/campaigns/<id>/map.jpg`, under
  the battle medallions) and an **illustration** for the story pages (`scene.jpg`). All eight campaigns have both. Each
  campaign's `nodes` in the catalog put its medallions on its map's landmarks, as a share of the picture's width and
  height; the screen crops the picture to fit and moves the medallions with it. Without the pictures, the campaign
  screen shows the realm's menu painting under the road, and the story pages show the two pantheons' dice.

## 9. Progress

`user://campaigns.cfg`: per campaign, how many battles are won (0–6) and whether its opening was shown; the
difficulty; the gods last chosen for each pantheon in a campaign (the skirmish choices are not touched). Local
only (no cloud saves, like the rest of the game).

## 10. Tests

- `tests/sim_test.gd` checks every baked board (both orientations) and plays one war between computer players on
  every wide board, with that battle's starting lands, rivals and fog.
- `tests/campaign_maps.tscn` renders every board to a picture (to look at the designs):
  `godot --path . res://tests/campaign_maps.tscn -- --out=<folder> [--campaign=long_winter] [--tall]`.
- `tests/screenshots.tscn` also opens the campaign screens.

## 11. Later

- Obstacles on random boards (a *Terrain* option in New War; online needs the server's generator to make them too).
- Special rules per battle (a god who wakes at once, a rival with a head start, a reinforcement each turn for holding
  a shrine), boss gods, rewards (dice skins usable with any pantheon), a star rating per battle.
- More campaigns as more pantheons arrive (Aztec, Celtic, Japanese…).
