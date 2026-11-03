# Dice skins

Every playable pantheon has its dice, and so do the seven next pantheons
(`Godot/assets/images/dice-wars/dice/`, cut into faces by `tools/prepare_assets.py`):

aztec, celtic, chinese, egyptian, greek, inca, indian, inuit, japanese, mayan, mesopotamian, norse, persian, polynesian,
slavic, yoruba.

**Indian: done** (`dice_india.jpg`). Its face 5 shows nine objects instead of five, so the count-coding
breaks there; to redo it, generate the sheet again with the prompt below.

A new sheet must keep the layout and **count-coding** of the existing ones, because the game reads each die's value
from its picture: three faces across, two down; 1 emblem, 2 crossed weapons, 3 creatures, 4 pillars, 5 objects in a
circle, 6 a sun of rays. Add it to `DICE_SKINS` in `tools/prepare_assets.py` and run the script.

- Generate at **16:9** (2752 × 1536, like the other sheets), in a conversation of its own.
- Save as `Godot/assets/images/dice-wars/dice/dice_indian.jpg`, then add `"indian": "dice_indian.jpg"` to `DICE_SKINS`.

## Indian

### `dice_indian.jpg`

```
A sheet of six game dice faces for a board game, laid out in a neat grid of three across and two down, evenly spaced, each face seen straight on: a thick square tile with softly rounded corners and edges, made of polished brass with deep embossed relief and small accents of red and green enamel, set in a frame of carved dark teak, in the style of Indian temple brasswork. Each face carries a relief whose number of things is the value of the die, so it can be read without numbers. Top row, left to right: 1, a single large lotus flower in full bloom; 2, a trident and a mace crossed; 3, three elephants walking in a row with their trunks raised; bottom row, left to right: 4, four carved temple pillars standing side by side; 5, five small oil lamps with flames, arranged in a circle; 6, a sun disc with a calm face and exactly six large pointed rays. Every face the same size and style, with the same frame. Hand-crafted, highly detailed game-asset illustration, lit from the top left, rich but natural colours. On a plain pure white background, with clear white space between the faces. No text, no letters, no numbers, no pips, no Sanskrit or Devanagari script, no Om symbol, no signature, no border, no frame around the sheet.
```
