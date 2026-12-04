# Holy sites

The holy sites of the mythic mechanics (docs/MECHANICS.md §3): five kinds, each with its own name in every realm.
The game draws a plain emblem for each (a coloured disc with a white sign); these pictures replace it. They stand
in front of a territory's dice, about **26 pixels** across on a phone, so each needs **one bold, simple subject**
inside a round medallion.

- **One picture per realm**: the five medallions in a row on white, always in this order: Temple, Forge, Sanctuary,
  Gate, Oracle. The rim's colour tells the kind in every realm: Temple gold, Forge copper-orange, Sanctuary pale
  blue, Gate violet, Oracle sea-green.
- Generate at the widest size the tool offers (about 2048 × 512, or 16:9).
- Save as `Godot/assets/images/dice-wars/sites/<realm>.jpg`, then run `python tools/prepare_assets.py generated`:
  each is cut into `assets/sites/<realm>/1.png … 5.png` (the order above), which the map then shows.
- One conversation for all nine, in order, so they share a style.

### `greek.jpg`: Temple of Olympian Zeus, Forge of Hephaestus, The Acropolis, The Gates of Olympus, Delphi

```
A row of five separate round game emblems, side by side with plenty of clear white space between them, each a medallion with a thick rim and one bold, simple scene inside, in the ancient Greek: white marble, gold leaf, terracotta and black-figure pottery motifs, olive branches and Aegean blue style. From left to right: (1) the Temple of Olympian Zeus: a Doric temple front with columns and a pediment, with a gold rim; (2) the Forge of Hephaestus: a bronze anvil and hammer before a roaring fire with sparks, with a copper-orange rim; (3) the Acropolis: a rocky hill crowned by a small marble temple, an olive branch beside it, with a pale blue rim; (4) the Gates of Olympus: tall gilded double doors standing open in a ring of clouds, with a violet rim; (5) Delphi: a bronze tripod with sacred vapour rising from it and a sprig of laurel, with a sea-green rim. Each scene is a single clear silhouette that still reads at 26 pixels: few details, strong contrast, a dark outline, lit from the top left. Hand-painted fantasy game art with soft painterly shading. On a plain pure white background. No text, no letters, no numbers, no writing or glyphs, no signature, no border, no frame.
```

### `norse.jpg`: The Hof of Uppsala, The Forges of Nidavellir, Fensalir, Frigg's Hall, Bifröst, Mímir's Well

```
A row of five separate round game emblems, side by side with plenty of clear white space between them, each a medallion with a thick rim and one bold, simple scene inside, in the Viking Age Norse: carved dark oak, iron and silver, knotwork and runestone shapes, frost blue and ember orange style. From left to right: (1) the hof of Uppsala: a tall timber hall with dragon-head gables, with a gold rim; (2) the forges of Nidavellir: a glowing anvil and hammer in a cavern of dark rock, with a copper-orange rim; (3) Fensalir, Frigg's hall: a quiet hall among marsh reeds with a golden spindle, with a pale blue rim; (4) Bifröst: a rainbow bridge arching over clouds, with a violet rim; (5) Mímir's Well: a deep stone well beneath the roots of a great ash tree, an eye reflected in its water, with a sea-green rim. Each scene is a single clear silhouette that still reads at 26 pixels: few details, strong contrast, a dark outline, lit from the top left. Hand-painted fantasy game art with soft painterly shading. On a plain pure white background. No text, no letters, no numbers, no writing or glyphs, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

### `egyptian.jpg`: Karnak, The Workshops of Ptah, Philae, The Gate of the Horizon, The Oracle of Siwa

```
A row of five separate round game emblems, side by side with plenty of clear white space between them, each a medallion with a thick rim and one bold, simple scene inside, in the ancient Egyptian: sandstone and limestone, gold, lapis-lazuli blue and turquoise, lotus and papyrus motifs, carved reliefs without hieroglyphs style. From left to right: (1) Karnak: a towering pylon gate between two obelisks, with a gold rim; (2) the workshops of Ptah: a crucible pouring molten gold beside a craftsman's tools, with a copper-orange rim; (3) Philae: a small island temple among palm trees on the Nile, with a pale blue rim; (4) the Gate of the Horizon: the sun disc rising between two mountain peaks, with a violet rim; (5) the Oracle of Siwa: a small temple in a palm oasis in the desert, with a sea-green rim. Each scene is a single clear silhouette that still reads at 26 pixels: few details, strong contrast, a dark outline, lit from the top left. Hand-painted fantasy game art with soft painterly shading. On a plain pure white background. No text, no letters, no numbers, no writing or glyphs, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

### `mesopotamian.jpg`: The Eanna of Uruk, The Forge of Gibil, The Ekur of Nippur, The Ishtar Gate, The Tablet of Destinies

```
A row of five separate round game emblems, side by side with plenty of clear white space between them, each a medallion with a thick rim and one bold, simple scene inside, in the Sumerian and Babylonian: sun-dried mud brick, glazed blue brick with golden beasts, bronze, bitumen black and cedar style. From left to right: (1) the Eanna of Uruk: a stepped ziggurat with a shrine on top, with a gold rim; (2) the forge of Gibil: flames over a bronze crucible and copper ingots, with a copper-orange rim; (3) the Ekur of Nippur: a temple on a raised mountain-like terrace behind walls, with a pale blue rim; (4) the Ishtar Gate: an arched gate of blue glazed brick with golden lions and aurochs, with a violet rim; (5) the Tablet of Destinies: a glowing clay tablet with a star above it, its surface blank, with a sea-green rim. Each scene is a single clear silhouette that still reads at 26 pixels: few details, strong contrast, a dark outline, lit from the top left. Hand-painted fantasy game art with soft painterly shading. On a plain pure white background. No text, no letters, no numbers, no writing or glyphs, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

### `indian.jpg`: Amaravati, Indra's City, The Forge of Vishvakarma, The Ashram of the Sages, Rama's Bridge, The Divine Eye of Sanjaya

```
A row of five separate round game emblems, side by side with plenty of clear white space between them, each a medallion with a thick rim and one bold, simple scene inside, in the ancient Indian of the epics: carved red sandstone and white marble, gold, saffron and peacock blue, lotus motifs style. From left to right: (1) Amaravati, Indra's city: a golden temple spire rising from clouds, with a gold rim; (2) the forge of Vishvakarma: a divine anvil with a radiant spinning discus above it, with a copper-orange rim; (3) the ashram of the sages: a thatched hermitage beneath a banyan tree beside a small fire altar, with a pale blue rim; (4) Rama's Bridge: a causeway of floating stones across the sea, with a violet rim; (5) the divine eye of Sanjaya: a radiant eye above a distant battlefield of chariots, with a sea-green rim. Each scene is a single clear silhouette that still reads at 26 pixels: few details, strong contrast, a dark outline, lit from the top left. Hand-painted fantasy game art with soft painterly shading. On a plain pure white background. No text, no letters, no numbers, no writing or glyphs, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

### `chinese.jpg`: The Altar of Heaven, The Forge of Ganjiang and Moye, The Penglai Retreat, The Dragon Gate, The Oracle Bones

```
A row of five separate round game emblems, side by side with plenty of clear white space between them, each a medallion with a thick rim and one bold, simple scene inside, in the ancient Chinese: red lacquer, jade green, bronze ritual vessels, gold, swirling cloud motifs and curved tiled roofs style. From left to right: (1) the Altar of Heaven: a round three-tiered marble altar with a blue-roofed round hall, with a gold rim; (2) the forge of Ganjiang and Moye: twin swords crossed over a glowing furnace, with a copper-orange rim; (3) the Penglai retreat: an island mountain in mist with a small pavilion and pine, with a pale blue rim; (4) the Dragon Gate: a waterfall where a golden carp leaps upward, with a violet rim; (5) the oracle bones: a cracked ox shoulder bone over a bronze brazier, with a sea-green rim. Each scene is a single clear silhouette that still reads at 26 pixels: few details, strong contrast, a dark outline, lit from the top left. Hand-painted fantasy game art with soft painterly shading. On a plain pure white background. No text, no letters, no numbers, no writing or glyphs, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

### `mayan.jpg`: The Temple of the Feathered Serpent, The Obsidian Workshop, The Sacred Cenote, The White Road, The Codex of Itzamna

```
A row of five separate round game emblems, side by side with plenty of clear white space between them, each a medallion with a thick rim and one bold, simple scene inside, in the Classic Maya: limestone stucco painted red, jade green, obsidian black, feathered-serpent motifs and quetzal feathers style. From left to right: (1) the Temple of the Feathered Serpent: a stepped pyramid with serpent heads at the foot of its stairs, with a gold rim; (2) the obsidian workshop: black obsidian blades and a wooden club edged with them, with a copper-orange rim; (3) the sacred cenote: a round sinkhole of turquoise water with hanging roots, with a pale blue rim; (4) the white road: a raised white causeway through the jungle to a ceremonial arch, with a violet rim; (5) the codex of Itzamna: a folded bark-paper book lying open under starlight, its pages blank, with a sea-green rim. Each scene is a single clear silhouette that still reads at 26 pixels: few details, strong contrast, a dark outline, lit from the top left. Hand-painted fantasy game art with soft painterly shading. On a plain pure white background. No text, no letters, no numbers, no writing or glyphs, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

### `yoruba.jpg`: The Shrine of Obatala, Ogun's Forge, The Osun Grove, Èṣù's Crossroads, The Ifá Board

```
A row of five separate round game emblems, side by side with plenty of clear white space between them, each a medallion with a thick rim and one bold, simple scene inside, in the Yoruba of West Africa: carved iroko wood, bronze and brass like the Ife heads, cowrie shells, indigo cloth, red and white beads style. From left to right: (1) the shrine of Obatala: a whitewashed shrine draped in white cloth with a white staff, with a gold rim; (2) Ogun's forge: an iron anvil, a machete and a hammer beside glowing coals, with a copper-orange rim; (3) the Osun grove: a sacred river grove with green water and a brass fan, with a pale blue rim; (4) Èṣù's crossroads: three paths meeting at a carved laterite stone with cowrie shells, with a violet rim; (5) the Ifá board: a round carved divination tray dusted with powder, a carved tapper beside it, with a sea-green rim. Each scene is a single clear silhouette that still reads at 26 pixels: few details, strong contrast, a dark outline, lit from the top left. Hand-painted fantasy game art with soft painterly shading. On a plain pure white background. No text, no letters, no numbers, no writing or glyphs, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

### `polynesian.jpg`: The Marae of Tāne, The Fire of Mahuika, The Place of Refuge, The Waka Landing, The Star Compass

```
A row of five separate round game emblems, side by side with plenty of clear white space between them, each a medallion with a thick rim and one bold, simple scene inside, in the Polynesian: carved dark wood, black basalt, woven pandanus, mother-of-pearl inlay, red feathers and tapa-cloth patterns, ocean turquoise style. From left to right: (1) the marae of Tāne: a stone platform with carved upright wooden posts in a forest, with a gold rim; (2) the fire of Mahuika: bright flames glowing in a hollow of volcanic rock, with a copper-orange rim; (3) the place of refuge: a stone-walled sanctuary on a shore with carved wooden figures and palms, with a pale blue rim; (4) the waka landing: a double-hulled voyaging canoe drawn up on white sand, with a violet rim; (5) the star compass: a ring of stones on a beach under a starry night sky, with a sea-green rim. Each scene is a single clear silhouette that still reads at 26 pixels: few details, strong contrast, a dark outline, lit from the top left. Hand-painted fantasy game art with soft painterly shading. On a plain pure white background. No text, no letters, no numbers, no writing or glyphs, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```
