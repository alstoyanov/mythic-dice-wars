# Google Play store listing — Mythic Dice Wars

Paste each block into Play Console → Grow users → Store presence → Main store listing.

## App name (max 30)

```
Mythic Dice Wars
```

## Short description (max 80)

```
Roll the dice, lead a pantheon of gods, and conquer floating realms of myth.
```

## Full description (max 4000)

```
Lead the gods of myth to war, one roll of the dice at a time.

Mythic Dice Wars is a quick, turn-based war of dice and territory. Attack a neighbouring land: both sides roll all their dice, and the higher total takes it. At the end of your turn, your largest connected realm sends reinforcements. A war takes 5 to 15 minutes.

LEAD A PANTHEON
• 9 pantheons and 54 gods: Greek, Norse, Egyptian, Chinese, Mayan, Mesopotamian, Yoruba, Indian and Polynesian.
• Bring two gods to every war: a steady patron, and a mighty but flawed god who wakes mid-war.
• Each pantheon has its own dice, dice tower, realm and war music.

CAMPAIGNS
8 campaigns of 6 battles each, from the Long Winter to the Great Ocean, on hand-made boards with a story of their own.

YOUR WAR, YOUR RULES
• 1 to 7 computer rivals, on three levels of skill.
• Small to epic realms, square or hex boards, fog of war.
• Mythic rules to switch on: holy sites, omens, heroes, rites, the ages of the war and forged dice.
• Classic mode: just the dice and the land.

ONLINE
Ranked and friendly wars for 2 to 6 players, with a free Mytholore account. Everything else plays offline.

Plays in English, Spanish, German, French, Italian, Portuguese, Russian, Bulgarian, Chinese and Japanese.

FREE TO START
The Greek, Norse and Egyptian pantheons and the first two campaigns are free. One purchase unlocks the full game for good: six more pantheons and six more campaigns. No ads, no subscriptions.
```

## Category and tags

- App or game: **Game**
- Category: **Strategy** (alternative: Board)
- Tags (pick up to 5 in Play Console): Strategy, Board, Turn-based, Dice, Single player

## In-app product (Monetize with Play → Products → One-time products)

| Field | Value |
|---|---|
| Product ID | `full_game` (the game asks for exactly this, `session/store.gd`) |
| Name | Full Game |
| Description | Six more pantheons and six more campaigns, for good. |
| Price | 1.99 (EUR; let Play convert the other currencies) |

A one-time product, not consumed: the game acknowledges it and restores it on a new phone. To try buying without
paying, add your Google account under Settings → License testing and install from the internal testing track.

## Graphics (files in this folder)

| Play Console field | File | Required size |
|---|---|---|
| App icon | `icon_512.png` | 512×512 PNG, up to 1 MB (full square: Play rounds it) |
| Feature graphic | `feature_graphic_1024x500.png` | 1024×500 |
| Phone screenshots | `screenshots/1_…png` to `8_…png`, in this order | 2–8, 1080×2160 (2:1) |

Regenerate them with:

```
python tools/store_feature_graphic.py
godot --path . res://tests/screenshots.tscn -- --out=<folder> --lang=en --size=1080x2160 --scale=2.35 --rules=mythic --pantheon=greek --grid=hex --players=5 --screens=new_war_rules,new_war_pantheon,god_select,god_book,game_screen
godot --path . res://tests/screenshots.tscn -- --out=<folder> --lang=en --size=1080x2160 --scale=2.35 --campaign=ganga:3 --screens=campaign_screen,game_screen
```

then copy, from the first folder: `game_human_turn` (1), `game_battle_end` (2), `new_war_pantheon` (3),
`god_select` (4), `god_book_gods` (7), `new_war_rules` (8); from the second: `campaign_screen` (5), `game_built` (6).
The wars are random, so a new run gives other maps and battles: look before copying.
