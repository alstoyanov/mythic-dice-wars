# Heroes

Each pantheon's hero (docs/MECHANICS.md §5). The game shows the portrait on the hero's button in the war, and falls
back to a god's portrait until these exist (`Heroes.portrait_path`).

- **One picture each**, in the style of the game's god portraits: a head-and-shoulders portrait, three-quarter view,
  painterly, with a soft rim light; square.
- Generate at **1024 × 1024**.
- Save as `Godot/assets/images/dice-wars/heroes/<pantheon>.jpg`, then run `python tools/prepare_assets.py generated`:
  each becomes `assets/heroes/<pantheon>.jpg` (768 × 768).
- One conversation for all nine, in order.

### `greek.jpg`: Heracles, of the Twelve Labours

```
A square head-and-shoulders portrait of Heracles, of the Twelve Labours, a hero of Greek myth: a bearded, powerfully built hero wearing the skin of the Nemean lion over his head and shoulders like a hood, its paws knotted on his chest, an olive-wood club on his shoulder, a determined, weathered face. Behind, softly blurred: a bright Aegean sky and a distant marble temple. Three-quarter view, painterly fantasy illustration with rich colour, dramatic but soft rim light from the top left, in the ancient Greek: white marble, gold leaf, terracotta and black-figure pottery motifs, olive branches and Aegean blue style for the clothing and ornaments. No text, no letters, no numbers, no signature, no border, no frame.
```

### `norse.jpg`: Sigurd, slayer of the dragon Fáfnir

```
A square head-and-shoulders portrait of Sigurd, slayer of the dragon Fáfnir, a hero of Norse myth: a young Norse warrior with long golden hair and a short beard, ring-mail and a fur-lined cloak, holding the reforged sword Gram upright, a glint of the dragon's gold behind him. Behind, softly blurred: a dark pine forest and the coils of a slain dragon in the shadows. Three-quarter view, painterly fantasy illustration with rich colour, dramatic but soft rim light from the top left, in the Viking Age Norse: carved dark oak, iron and silver, knotwork and runestone shapes, frost blue and ember orange style for the clothing and ornaments. No text, no letters, no numbers, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

### `egyptian.jpg`: Horus the Younger, avenger of his father

```
A square head-and-shoulders portrait of Horus the Younger, avenger of his father, a hero of Egyptian myth: a young Egyptian prince with the falcon-feather headdress and the double crown of Upper and Lower Egypt, a gold broad collar, the Eye of Horus painted around one eye, holding a spear. Behind, softly blurred: the Nile at sunrise with palms and a distant pyramid. Three-quarter view, painterly fantasy illustration with rich colour, dramatic but soft rim light from the top left, in the ancient Egyptian: sandstone and limestone, gold, lapis-lazuli blue and turquoise, lotus and papyrus motifs, carved reliefs without hieroglyphs style for the clothing and ornaments. No text, no letters, no numbers, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

### `mesopotamian.jpg`: Gilgamesh, king of Uruk

```
A square head-and-shoulders portrait of Gilgamesh, king of Uruk, a hero of Mesopotamian myth: a mighty Sumerian king with a long, tightly curled black beard and hair, a gold fillet on his brow, bare muscular shoulders and a fringed wrap, holding a bronze axe, a lion at his side. Behind, softly blurred: the walls of Uruk and a stepped ziggurat at dusk. Three-quarter view, painterly fantasy illustration with rich colour, dramatic but soft rim light from the top left, in the Sumerian and Babylonian: sun-dried mud brick, glazed blue brick with golden beasts, bronze, bitumen black and cedar style for the clothing and ornaments. No text, no letters, no numbers, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

### `indian.jpg`: Arjuna, archer of the Mahabharata

```
A square head-and-shoulders portrait of Arjuna, archer of the Mahabharata, a hero of Indian myth: a noble young warrior-prince with a golden crown, earrings and a saffron sash, drawing the great bow Gandiva, a calm, focused gaze. Behind, softly blurred: a chariot banner showing a monkey emblem and the dust of a great battlefield at Kurukshetra. Three-quarter view, painterly fantasy illustration with rich colour, dramatic but soft rim light from the top left, in the ancient Indian of the epics: carved red sandstone and white marble, gold, saffron and peacock blue, lotus motifs style for the clothing and ornaments. No text, no letters, no numbers, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

### `chinese.jpg`: Erlang Shen, of the third eye

```
A square head-and-shoulders portrait of Erlang Shen, of the third eye, a hero of Chinese myth: a handsome young warrior god with a vertical third eye in the middle of his forehead, ornate gold armour and a flowing cloak, holding a three-pointed double-edged lance, a black celestial hound at his feet. Behind, softly blurred: misty mountains and a river gorge. Three-quarter view, painterly fantasy illustration with rich colour, dramatic but soft rim light from the top left, in the ancient Chinese: red lacquer, jade green, bronze ritual vessels, gold, swirling cloud motifs and curved tiled roofs style for the clothing and ornaments. No text, no letters, no numbers, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

### `mayan.jpg`: the Hero Twins, Hunahpu and Xbalanque

```
A square head-and-shoulders portrait of the Hero Twins, Hunahpu and Xbalanque, a hero of Mayan myth: two young Maya ballplayers side by side, one with black spots painted on his skin and one with jaguar-pelt patches, both wearing padded ball-game yokes at the hips and jade jewellery, a heavy rubber ball between them. Behind, softly blurred: a stone ball court with sloping walls and a ring, deep jungle beyond. Three-quarter view, painterly fantasy illustration with rich colour, dramatic but soft rim light from the top left, in the Classic Maya: limestone stucco painted red, jade green, obsidian black, feathered-serpent motifs and quetzal feathers style for the clothing and ornaments. No text, no letters, no numbers, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

### `yoruba.jpg`: Oranmiyan, founder of Oyo

```
A square head-and-shoulders portrait of Oranmiyan, founder of Oyo, a hero of Yoruba myth: a Yoruba warrior king with a beaded crown with a fringe of beads, an embroidered robe, a carved staff in one hand and a horse's bridle in the other, a proud, calm face. Behind, softly blurred: the savanna and the walls of an ancient Yoruba city at golden hour. Three-quarter view, painterly fantasy illustration with rich colour, dramatic but soft rim light from the top left, in the Yoruba of West Africa: carved iroko wood, bronze and brass like the Ife heads, cowrie shells, indigo cloth, red and white beads style for the clothing and ornaments. No text, no letters, no numbers, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```

### `polynesian.jpg`: Rātā, builder of the waka

```
A square head-and-shoulders portrait of Rātā, builder of the waka, a hero of Polynesian myth: a Polynesian voyager chief with flowing black hair tied up, traditional tattoo patterns on his skin, a feather cloak over his shoulders, holding a stone adze with a carved handle. Behind, softly blurred: a great carved voyaging canoe on a beach and the open ocean. Three-quarter view, painterly fantasy illustration with rich colour, dramatic but soft rim light from the top left, in the Polynesian: carved dark wood, black basalt, woven pandanus, mother-of-pearl inlay, red feathers and tapa-cloth patterns, ocean turquoise style for the clothing and ornaments. No text, no letters, no numbers, no signature, no border, no frame. Match the style, colours and light of the earlier pictures in this conversation.
```
