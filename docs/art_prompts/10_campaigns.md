# Campaign art

Two pictures per campaign (docs/CAMPAIGNS.md §8):

- **`map.jpg`**: the campaign's painted map, under the six battle medallions on the campaign screen. Until it exists,
  the screen uses the realm's menu painting. The medallions stand at fixed places along a zigzag road (below). If
  the painted landmarks land elsewhere, move the medallions to them: `"nodes"` in the campaign's entry in
  `core/campaign_catalog.gd`, six `[x, y]` pairs from 0 to 1 across and down the picture.
- **`scene.jpg`**: the picture at the top of the story pages (the opening, a battle won, the ending). Until it exists,
  the pages show the two pantheons' dice. It shows the two realms meeting, not the gods fighting.

Save them as `Godot/assets/images/dice-wars/campaigns/<campaign>/map.jpg` and `scene.jpg` (the folder names below),
then run `python tools/prepare_assets.py generated`. Generate at the largest size offered. One conversation per
campaign: the map first, then the scene.

**Where the medallions stand** (the default road), as a share of the picture's width and height from the top left:
1 at (10%, 74%) lower left · 2 at (27%, 42%) · 3 at (44%, 68%) · 4 at (60%, 34%) · 5 at (76%, 62%) · 6 at (90%, 28%) upper right.

## The Long Winter (`long_winter`)

### `map.jpg`

```
A wide 16:10 painted fantasy map of a Norse realm of ice and iron, seen from high above at a slight angle, in full colour like the illustrated map of a premium fantasy book. A frozen land of fjords, snow-capped mountain ranges, dark pine forests and blue ice crevasses, under a pale winter sky. A winding road zigzags across it from the lower left to the upper right, past six small landmarks, evenly spaced and clearly separate: near the lower left, a frozen beach with longships; a little up and to the right, a dark pine forest; lower again, left of the middle, a field of blue ice crevasses; high in the middle, a valley between two snowy ridges in a blizzard; lower, right of the middle, a great chasm with two bridges; near the upper right, a golden hall inside a ring of mountains. The middle of each landmark is calm enough for a round medallion to sit over it. No text, no labels, no letters, no compass rose, no border, no frame, no people.
```

### `scene.jpg`

```
A very wide 21:9 epic painting of two floating islands in the sky meeting: on the left, a sunlit island of white marble temples, olive groves and a Greek acropolis; on the right, an island of ice, snowy mountains, pine forests and a Norse longhouse with a golden roof. Where their shores touch, frost creeps over the olive trees and snow falls on the marble. Clouds below, a dramatic sky above, painterly fantasy art in the style of a premium mythology art book, deep atmosphere. No people, no creatures. No text, no letters, no numbers, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

## The Two Lands (`two_lands`)

### `map.jpg`

```
A wide 16:10 painted fantasy map of ancient Egypt as a realm of the gods, seen from high above at a slight angle, in full colour like the illustrated map of a premium fantasy book. The blue Nile winds through a green strip of fields and palms between golden deserts of dunes, with dry rocky gorges and cliffs. A winding road zigzags across it from the lower left to the upper right, past six small landmarks, evenly spaced and clearly separate: near the lower left, the branching mouths of the Nile delta with papyrus; a little up and to the right, a sea of red dunes; lower again, left of the middle, a rocky valley with tomb entrances; high in the middle, a sandstorm over the river; lower, right of the middle, river rapids over granite rocks; near the upper right, a golden field of reeds and channels with a temple. The middle of each landmark is calm enough for a round medallion to sit over it. No text, no labels, no letters, no compass rose, no border, no frame, no people.
```

### `scene.jpg`

```
A very wide 21:9 epic painting of two floating islands in the sky meeting: on the left, an island of snowy mountains, pine forests and a Norse longhouse; on the right, an island of golden desert, the blue Nile, palms and great pyramids and temples under a blazing sun. Where their shores touch, snow melts into warm sand. Clouds below, a dramatic sky above, painterly fantasy art in the style of a premium mythology art book, deep atmosphere. No people, no creatures. No text, no letters, no numbers, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

## Between the Rivers (`between_rivers`)

### `map.jpg`

```
A wide 16:10 painted fantasy map of ancient Mesopotamia as a realm of the gods, seen from high above at a slight angle, in full colour like the illustrated map of a premium fantasy book. Two great rivers run side by side through green fields and date palms, with wide reed marshes in the south and sandy desert at the edges. A winding road zigzags across it from the lower left to the upper right, past six small landmarks, evenly spaced and clearly separate: near the lower left, a small temple city by the sea; a little up and to the right, reed marshes with reed houses; lower again, left of the middle, a ford between the two rivers; high in the middle, dust blowing over a desert city; lower, right of the middle, a great walled city; near the upper right, a dark stepped gate leading underground. The middle of each landmark is calm enough for a round medallion to sit over it. No text, no labels, no letters, no compass rose, no border, no frame, no people.
```

### `scene.jpg`

```
A very wide 21:9 epic painting of two floating islands in the sky meeting: on the left, an island of golden desert, the Nile and Egyptian pyramids; on the right, an island of two great rivers, reed marshes, date palms and a towering ziggurat of mud brick. Where their shores touch, the Nile's water spills over into the marshes. Clouds below, a dramatic sky above, painterly fantasy art in the style of a premium mythology art book, deep atmosphere. No people, no creatures. No text, no letters, no numbers, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

## Where the Ganga Flows (`ganga`)

### `map.jpg`

```
A wide 16:10 painted fantasy map of ancient India as a realm of the gods, seen from high above at a slight angle, in full colour like the illustrated map of a premium fantasy book. Snow-capped mountains along the top, a great sacred river flowing down through green plains and monsoon jungle, a range of green hills along one coast, under monsoon clouds. A winding road zigzags across it from the lower left to the upper right, past six small landmarks, evenly spaced and clearly separate: near the lower left, a river crossing with a small shrine; a little up and to the right, a dense monsoon forest; lower again, left of the middle, green coastal hills with a waterfall; high in the middle, a plateau under heavy rain; lower, right of the middle, a mountain pass below snowy peaks; near the upper right, a lone sacred snow mountain with four rivers flowing from it. The middle of each landmark is calm enough for a round medallion to sit over it. No text, no labels, no letters, no compass rose, no border, no frame, no people.
```

### `scene.jpg`

```
A very wide 21:9 epic painting of two floating islands in the sky meeting: on the left, an island of two rivers, reed marshes and a ziggurat; on the right, an island of snowy Himalayan peaks, a sacred river, lush jungle and a carved sandstone temple under monsoon clouds. Where their shores touch, monsoon rain falls on the ziggurat's fields. Clouds below, a dramatic sky above, painterly fantasy art in the style of a premium mythology art book, deep atmosphere. No people, no creatures. No text, no letters, no numbers, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

## The Middle Kingdom (`middle_kingdom`)

### `map.jpg`

```
A wide 16:10 painted fantasy map of ancient China as a realm of the gods, seen from high above at a slight angle, in full colour like the illustrated map of a premium fantasy book. Karst peaks rising from mist, a winding yellow river, deep gorges, bamboo forests and a great wall along the mountains in the north. A winding road zigzags across it from the lower left to the upper right, past six small landmarks, evenly spaced and clearly separate: near the lower left, a bamboo forest; a little up and to the right, a loop of the yellow river with a ford; lower again, left of the middle, a deep river gorge; high in the middle, misty karst pillars; lower, right of the middle, a gate in a great wall on a mountain ridge; near the upper right, a jade palace on a terrace in the clouds. The middle of each landmark is calm enough for a round medallion to sit over it. No text, no labels, no letters, no compass rose, no border, no frame, no people.
```

### `scene.jpg`

```
A very wide 21:9 epic painting of two floating islands in the sky meeting: on the left, an island of snowy Himalayan peaks, a sacred river and a carved sandstone temple; on the right, an island of misty karst peaks, bamboo forests, a winding river and a jade palace with curved golden roofs. Where their shores touch, the two rivers meet. Clouds below, a dramatic sky above, painterly fantasy art in the style of a premium mythology art book, deep atmosphere. No people, no creatures. No text, no letters, no numbers, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

## The Jaguar's Jungle (`jaguar_jungle`)

### `map.jpg`

```
A wide 16:10 painted fantasy map of the ancient Maya world as a realm of the gods, seen from high above at a slight angle, in full colour like the illustrated map of a premium fantasy book. Dense green jungle with stepped stone pyramids rising above the canopy, round blue sinkholes, swamps and a brown winding river. A winding road zigzags across it from the lower left to the upper right, past six small landmarks, evenly spaced and clearly separate: near the lower left, a cluster of round turquoise cenotes; a little up and to the right, a jungle river with a ford; lower again, left of the middle, a misty swamp; high in the middle, a pyramid half-hidden under the jungle canopy; lower, right of the middle, a long stone ball court between two walls of jungle; near the upper right, a dark cave mouth leading down into the underworld. The middle of each landmark is calm enough for a round medallion to sit over it. No text, no labels, no letters, no compass rose, no border, no frame, no people.
```

### `scene.jpg`

```
A very wide 21:9 epic painting of two floating islands in the sky meeting: on the left, an island of misty karst peaks, bamboo and a jade palace; on the right, an island of dense green jungle with a great stepped Maya pyramid, a blue cenote and a jaguar-headed stone temple. Where their shores touch, bamboo and jungle vines grow together. Clouds below, a dramatic sky above, painterly fantasy art in the style of a premium mythology art book, deep atmosphere. No people, no creatures. No text, no letters, no numbers, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

## The Crossroads (`crossroads`)

### `map.jpg`

```
A wide 16:10 painted fantasy map of the Yoruba homeland as a realm of the gods, seen from high above at a slight angle, in full colour like the illustrated map of a premium fantasy book. Golden savanna and green forest, great rounded granite rocks, a wide river with a great bend and a smaller river through a sacred grove, under a warm sky. A winding road zigzags across it from the lower left to the upper right, past six small landmarks, evenly spaced and clearly separate: near the lower left, a sacred grove by a river with carved shrines; a little up and to the right, a great granite rock; lower again, left of the middle, the bend of a wide river; high in the middle, dust blowing over the savanna; lower, right of the middle, dark iron hills with glowing forges; near the upper right, a crossroads where two ridges meet. The middle of each landmark is calm enough for a round medallion to sit over it. No text, no labels, no letters, no compass rose, no border, no frame, no people.
```

### `scene.jpg`

```
A very wide 21:9 epic painting of two floating islands in the sky meeting: on the left, an island of dense jungle and a stepped Maya pyramid; on the right, an island of golden savanna, great granite rocks, a sacred grove, a wide river and a walled city of red earth with carved wooden posts. Where their shores touch, a road runs from one island to the other. Clouds below, a dramatic sky above, painterly fantasy art in the style of a premium mythology art book, deep atmosphere. No people, no creatures. No text, no letters, no numbers, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

## The Great Ocean (`great_ocean`)

### `map.jpg`

```
A wide 16:10 painted fantasy map of a Polynesian realm of the gods, seen from high above at a slight angle, in full colour like the illustrated map of a premium fantasy book. Green volcanic islands in a turquoise ocean, lagoons, reefs, black lava fields and a smoking volcano, under a bright sky. A winding route of canoes zigzags across it from the lower left to the upper right, past six small landmarks, evenly spaced and clearly separate: near the lower left, a ring island around a turquoise lagoon; a little up and to the right, a glowing volcano with two rivers of lava; lower again, left of the middle, four islets joined by reefs; high in the middle, a forest of giant trees; lower, right of the middle, fields of black lava; near the upper right, a channel curved like a great fish hook. The middle of each landmark is calm enough for a round medallion to sit over it. No text, no labels, no letters, no compass rose, no border, no frame, no people.
```

### `scene.jpg`

```
A very wide 21:9 epic painting of two floating islands in the sky meeting: on the left, an island of golden savanna, granite rocks and a red-earth city; on the right, a green volcanic island with a turquoise lagoon, palms, a smoking volcano and a carved meeting house, with the ocean itself pouring off its edge into the sky. A great fish hook of bone hangs in the clouds above. Clouds below, a dramatic sky above, painterly fantasy art in the style of a premium mythology art book, deep atmosphere. No people, no creatures. No text, no letters, no numbers, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```
