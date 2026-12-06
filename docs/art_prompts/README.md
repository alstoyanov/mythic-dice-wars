# Art and audio prompts

Every picture and sound the game still needs, one file per kind of asset. **Every prompt is complete**: copy the block
and paste it as it is, with nothing to fill in. For the reasons behind them, see [GAME_DESIGN.md](../GAME_DESIGN.md) §8
(visuals) and §10 (audio). The map itself is drawn in code (flat colours), so its territories need no tiles; only
the campaigns' obstacles (mountains, forests) can take painted pieces, as they are never tinted (09).

| File | What | Prompts |
|---|---|---|
| [01_dice_towers.md](01_dice_towers.md) | battle dice towers (tower, tray, tray front): all 9 done; the rules for a new one | 27 |
| [02_dice_skins.md](02_dice_skins.md) | dice sheets: all done (Indian face 5 could be redone); the rules for a new one | 1 |
| [03_realm_themes.md](03_realm_themes.md) | menu backgrounds, frames and buttons for 8 new pantheons | 48 |
| [04_hud_icons.md](04_hud_icons.md) | war-screen icons | 12 |
| [05_effects.md](05_effects.md) | effect sprite sheets | 5 |
| [06_key_art.md](06_key_art.md) | key art, app icon, logo: pictures done, the logo still to make | 3 |
| [07_music.md](07_music.md) | one menu theme, a war loop per pantheon, victory and defeat stings (Suno) | 12 tracks |
| [08_sound_effects.md](08_sound_effects.md) | sound effects, awakening voices | 21 |
| [09_obstacles.md](09_obstacles.md) | painted mountains and forests for the campaign maps | 9 |
| [10_campaigns.md](10_campaigns.md) | a painted map and a story picture per campaign | 16 |
| [11_holy_sites.md](11_holy_sites.md) | the holy sites' emblems: a row of five per realm | 9 |
| [12_heroes.md](12_heroes.md) | a portrait of each pantheon's hero | 9 |
| [13_wonders.md](13_wonders.md) | each pantheon's wonder, as a star emblem (no longer used: the wonders were taken out) | 9 |
| [14_ages_omens.md](14_ages_omens.md) | the ages, flood and end of each realm (a row of six); the nine omens | 18 |
| [15_forged_dice_rites.md](15_forged_dice_rites.md) | the bronze and fury dice of each pantheon; the rites' icons | 12 |
| [16_buildings.md](16_buildings.md) | the Temple, the Oracle and the wonder as buildings on the map, one picture of three per realm | 9 |
| [17_main_menu.md](17_main_menu.md) | the main menu's icons: New War, Quick War, Online War, the campaigns (still to make) | 4 |

Files 11–16 are the art of the mythic mechanics (docs/MECHANICS.md §16): **all made and in the game**. The sources
are in `holy_sites/`, `heroes/`, `wonders/`, `ages_omens/`, `forged_dice_rites/` and `buildings/` under the art folder
(`D:/assets/images/dice-wars`), with the generator's names, listed in `MYTHIC` in `tools/generated_art.py`. To make the
assets again: `python tools/prepare_assets.py mythic --source=D:/assets/images/dice-wars`. Art already made into
assets can be kept in a `done/` folder there: the tool looks for a source in `done/` when it is not in place.

## Done and in the game

- **Dice towers** for all 9 pantheons (tower, tray, tray front), in
  `Godot/assets/images/dice-wars/dice_towers/<greece|norse|egypt|china|maya|mesopotamia|yoruba|india|polynesian>/` as `tower.jpg`,
  `tray.jpg` and `tray_front.jpg`. The Norse and Mayan trays were redone straight on; their fronts are cut from
  the tray picture itself, so they fit exactly and no `tray_front.jpg` is needed (`FRONT_FROM_TRAY` in
  `tools/generated_art.py`; the replaced pictures are in `dice_towers/_replaced/`). The Mesopotamian front adds a
  ledge the tray does not have, so the game leaves it out (`TOWER_LAYOUT`).
- **Key art and app icon:** `Godot/assets/images/dice-wars/key/` (`key_art.jpg`, `key_art_portrait.jpg`, `icon.jpg`).
  The key art fills the splash screen; the icon (cut out of its background, rounded corners transparent) is the
  window and project icon.
- **Shared:** all 12 HUD icons; the effects (dust, lightning, motes, ward dome, crumble). The lightning sheet has
  two broken frames, so regenerating it on black (see 05) would help.

New pictures are cut into game assets by `python tools/prepare_assets.py generated`. Rename each new file when you
sort it into its folder (the generator's names are random), then add its line to `GENERATED` in
`tools/generated_art.py` (a new pantheon's tower: one line in `TOWER_FOLDERS`).

## What already exists (do not regenerate)

- **Dice skins** for 16 pantheons: `Godot/assets/images/dice-wars/dice/` (cut into faces by `tools/prepare_assets.py`).
- **God portraits** for Greek, Norse, Egyptian, Chinese, Mayan, Mesopotamian, Yoruba, Indian and Polynesian (Tile Shifter).
- **Interface themes** for the same 9 realms (Tile Shifter). The Polynesian prompts in 03 are no longer needed.
- **God portrait prompts** for Aztec, Celtic, Inca, Inuit, Japanese, Persian, Slavic, Roman, Finnish, Hawaiian
  and Australian gods: `tile-shifter-godot/content/realms/_future/<realm>/image_prompts.md`. Generate
  those once, and both games use them.

## How to generate the pictures

- Use Google Nano Banana / Gemini image, like the other Mytholore art.
- Start **one conversation per realm** (or per set, where a file says so) and paste that section's prompts **in order**.
  The later prompts end with *"Match the style, colours and light of the earlier pictures in this conversation"*, so
  the set belongs together.
- Map assets are drawn in **2:1 isometric** view (a square on the ground becomes a diamond twice as wide as it is tall),
  lit from the **top left**, on a **plain white background**, so the white can be cut away the same way
  `tools/prepare_assets.py` already does for the dice.
- Each file says the size to generate and where to save the result.
