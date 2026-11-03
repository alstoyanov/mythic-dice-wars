# Obstacle pieces for the campaign maps

The campaigns' boards have obstacles (docs/CAMPAIGNS.md §4): mountains, forests, rivers, swamps, canyons, lava and
dunes. The game draws them all in code already. These pictures replace the drawn **peaks and trees** (the raised
kinds) with painted ones. The flat kinds (water, swamp, lava, sand, canyon floors) stay drawn in code. Obstacles are
never tinted by a player's colour, so unlike the territories they can be fully painted.

- **One picture per style**: four separate pieces in a row on white. Each obstacle cell of that style shows one of the
  four (always the same one for a given cell).
- Save as `Godot/assets/images/dice-wars/obstacles/<style>.jpg` (the names below), then run
  `python tools/prepare_assets.py generated`: each picture is cut into `assets/obstacles/<style>/1.png … 4.png`.
- Generate at the largest size the tool offers (2:1 or 16:9 wide). The pieces are shown small (about 40 pixels wide on
  a phone), so **bold shapes and clear light and shade** matter more than fine detail.
- One conversation for all nine, in order, so they share a style.

| Style | Used in |
|---|---|
| `mountains_snow` | Norse, Indian |
| `mountains_rock` | Greek, Egyptian, Mesopotamian, Mayan |
| `mountains_karst` | Chinese |
| `mountains_granite` | Yoruba |
| `mountains_volcanic` | Polynesian |
| `forest_pine` | Norse |
| `forest_broadleaf` | Greek, Egyptian, Mesopotamian |
| `forest_jungle` | Indian, Mayan, Yoruba, Polynesian |
| `forest_bamboo` | Chinese |

### `mountains_snow.jpg`

```
A row of four separate snow-capped mountain peaks, side by side with plenty of clear white space between them, each seen from above at a 2:1 isometric angle like the pieces of a classic isometric strategy game, lit from the top left so the left slopes are bright and the right slopes are in cool blue shadow. Each peak is a sharp, steep pyramid of grey granite with a thick cap of white snow and a few dark rock ridges, standing on a flat base shaped like a diamond twice as wide as it is deep; the base is no wider than the mountain itself. The four differ: one tall single peak, one with a smaller second summit, one broad and jagged, one slender. No ground, grass, trees, tile or cast shadow around them. Hand-painted fantasy game art with soft painterly shading and bold, readable shapes. On a plain pure white background. No text, no letters, no numbers, no signature, no border, no frame.
```

### `mountains_rock.jpg`

```
A row of four separate rocky mountain peaks, side by side with plenty of clear white space between them, each seen from above at a 2:1 isometric angle like the pieces of a classic isometric strategy game, lit from the top left so the left slopes are warm and bright and the right slopes are in shadow. Each is a sun-baked crag of warm tan and ochre limestone with layered cliffs and a few scrubby bushes, no snow, standing on a flat base shaped like a diamond twice as wide as it is deep; the base is no wider than the mountain itself. The four differ: one tall and pointed, one with two summits, one broad and flat-topped, one slender. No ground, grass, tile or cast shadow around them. Hand-painted fantasy game art with soft painterly shading and bold, readable shapes. On a plain pure white background. No text, no letters, no numbers, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

### `mountains_karst.jpg`

```
A row of four separate karst stone pillars like the mountains of Guilin, side by side with plenty of clear white space between them, each seen from above at a 2:1 isometric angle like the pieces of a classic isometric strategy game, lit from the top left. Each piece is a cluster of one to three tall, rounded grey limestone towers with sheer sides, their tops covered in lush green trees and moss, a wisp of white mist around their middle, standing on a flat base shaped like a diamond twice as wide as it is deep; the base is no wider than the pillars. The four differ in the number and height of the towers. No ground, water, tile or cast shadow around them. Hand-painted fantasy game art with soft painterly shading and bold, readable shapes. On a plain pure white background. No text, no letters, no numbers, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

### `mountains_granite.jpg`

```
A row of four separate granite inselbergs like Olumo Rock in West Africa, side by side with plenty of clear white space between them, each seen from above at a 2:1 isometric angle like the pieces of a classic isometric strategy game, lit from the top left. Each is a smooth, rounded dome of grey and rust-red granite streaked with dark weathering, with a few tufts of dry grass and a small tree clinging to its flank, standing on a flat base shaped like a diamond twice as wide as it is deep; the base is no wider than the rock. The four differ: one tall dome, one pair of boulders, one long whaleback, one stack of rounded boulders. No ground, savanna, tile or cast shadow around them. Hand-painted fantasy game art with soft painterly shading and bold, readable shapes. On a plain pure white background. No text, no letters, no numbers, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

### `mountains_volcanic.jpg`

```
A row of four separate small volcanoes of a tropical Pacific island, side by side with plenty of clear white space between them, each seen from above at a 2:1 isometric angle like the pieces of a classic isometric strategy game, lit from the top left. Each is a cone of dark basalt with lush green ferns and grass on its lower slopes and black rock near the top; two have a glowing orange crater with a thin plume of smoke, two are quiet and green. Each stands on a flat base shaped like a diamond twice as wide as it is deep; the base is no wider than the volcano. No ground, sea, tile or cast shadow around them. Hand-painted fantasy game art with soft painterly shading and bold, readable shapes. On a plain pure white background. No text, no letters, no numbers, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

### `forest_pine.jpg`

```
A row of four separate dense clumps of dark green pine and spruce trees, side by side with plenty of clear white space between them, each seen from above at a 2:1 isometric angle like the pieces of a classic isometric strategy game, lit from the top left. Each clump is five to eight tall, narrow conifers packed close together, with a dusting of snow on their branches, their trunks hidden, standing on a flat base shaped like a diamond twice as wide as it is deep; the base is no wider than the clump. The four clumps differ in shape and height. No ground, snow field, tile or cast shadow around them. Hand-painted fantasy game art with soft painterly shading and bold, readable shapes. On a plain pure white background. No text, no letters, no numbers, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

### `forest_broadleaf.jpg`

```
A row of four separate dense clumps of Mediterranean trees, side by side with plenty of clear white space between them, each seen from above at a 2:1 isometric angle like the pieces of a classic isometric strategy game, lit from the top left. Each clump is a thicket of olive trees, oaks and a dark cypress or two, with silvery-green and deep green leaves packed close together, standing on a flat base shaped like a diamond twice as wide as it is deep; the base is no wider than the clump. The four clumps differ in shape and height. No ground, grass, tile or cast shadow around them. Hand-painted fantasy game art with soft painterly shading and bold, readable shapes. On a plain pure white background. No text, no letters, no numbers, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

### `forest_jungle.jpg`

```
A row of four separate dense clumps of tropical jungle, side by side with plenty of clear white space between them, each seen from above at a 2:1 isometric angle like the pieces of a classic isometric strategy game, lit from the top left. Each clump is a tangle of tall rainforest trees with broad round crowns, a palm or two, giant leaves and hanging vines, in many rich greens with a few bright flowers, standing on a flat base shaped like a diamond twice as wide as it is deep; the base is no wider than the clump. The four clumps differ in shape and height. No ground, water, tile or cast shadow around them. Hand-painted fantasy game art with soft painterly shading and bold, readable shapes. On a plain pure white background. No text, no letters, no numbers, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

### `forest_bamboo.jpg`

```
A row of four separate dense groves of bamboo, side by side with plenty of clear white space between them, each seen from above at a 2:1 isometric angle like the pieces of a classic isometric strategy game, lit from the top left. Each grove is many tall, slender green bamboo stalks with visible joints, leaning slightly, topped with feathery fresh-green leaves, packed close together, standing on a flat base shaped like a diamond twice as wide as it is deep; the base is no wider than the grove. The four groves differ in shape and height. No ground, path, tile or cast shadow around them. Hand-painted fantasy game art with soft painterly shading and bold, readable shapes. On a plain pure white background. No text, no letters, no numbers, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```
