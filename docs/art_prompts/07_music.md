# Music (Suno)

- **One menu theme** for every menu screen (splash, main menu, New War, campaigns, settings…). It belongs to no single
  realm, like the key art.
- **One war loop per pantheon** (9), played during a war in that pantheon's realm.
- Two short **stings**, for victory and defeat.

## How to generate in Suno

1. Choose **Custom** with the newest model, and turn **Instrumental** on.
2. Paste **Title**, **Style of Music** and **Exclude styles** (under *More options*) from the blocks below, as they are.
3. Under *More options*, set **Weirdness** to about **20%** and **Style influence** to about **80%**. That keeps Suno
   close to the style, and the tracks steady.
4. Make **4 versions** of each and keep the one whose **middle** is steadiest: no big build-up, no drop, the same
   instruments throughout.
5. Download it as **WAV** and name it `dice_wars_<name>_v<N>.wav`: `menu`, `victory`, `defeat` or the pantheon's id
   (`greek`, `norse`…). The whole track is fine: the game crossfades its last 4 seconds into its start, so it
   needs no hand-cut loop.
6. Run `python tools/encode_music.py <the folder of the WAVs>`. It takes the newest version of each, levels it to
   -20 LUFS, cuts the silence at both ends, fades the last 3 seconds and encodes it as a small OGG (Vorbis q0,
   32 kHz, about 50 kbit/s: a 2-minute track is about 0.8 MB) in `assets/audio/music/`: `menu.ogg`,
   `<pantheon>_war.ogg`, `victory.ogg`, `defeat.ogg`.

In the game (`presentation/music.gd`): every screen plays the menu theme except a war, which plays its realm's war
track (the menu theme until that realm has one). Settings has a Music switch and volume. The stings are not played yet.

How the style prompts are built, if one needs to be changed or a pantheon added:

- **Order matters:** Suno weighs the first words most. Each prompt starts with the kind of music and its role
  ("instrumental … battle music, game soundtrack"). The lead instruments come next (2–4 at most: more blur together),
  then the rhythm section and the mood, then the **key and tempo**, then the loop cues.
- **The loop cues** ("loopable, even intensity, no intro, no outro") ask for steady background music, not a song that
  rises and ends.
- **The same exclude list everywhere.** It keeps voices out: choirs and chanting slip in with "ancient" and "tribal"
  styles otherwise.
- The war loops have **different keys and tempos**, so two realms never sound alike.

## `menu.ogg`

**Title**

```
Mythic Dice Wars
```

**Style of Music**

```
instrumental fantasy game menu theme, warm orchestral strings and French horn melody, lyre, duduk, erhu and kora counter-melodies, soft taiko and frame drum pulse, hopeful, wondrous, mythic, D major, 85 bpm, loopable, even energy, no intro, no outro
```

**Exclude styles**

```
vocals, choir, chanting, lyrics, spoken word, EDM, electric guitar, synth, drop, fade out
```

## `greek_war.ogg`

**Title**

```
Phalanx
```

**Style of Music**

```
instrumental ancient Greek battle music, game soundtrack, aulos melody over kithara lyre ostinato, deep frame drums and bronze cymbals, low strings, martial and determined, D Dorian, 100 bpm, loopable, even intensity, no intro, no outro
```

**Exclude styles**

```
vocals, choir, chanting, lyrics, spoken word, EDM, electric guitar, synth, drop, fade out
```

## `norse_war.ogg`

**Title**

```
Shield Wall
```

**Style of Music**

```
instrumental Nordic battle music, game soundtrack, tagelharpa and hardanger fiddle ostinato, deep war drums, lur horn calls, low drone, fierce and cold, E minor, 105 bpm, loopable, even intensity, no intro, no outro
```

**Exclude styles**

```
vocals, choir, chanting, lyrics, spoken word, EDM, electric guitar, synth, drop, fade out
```

## `egyptian_war.ogg`

**Title**

```
Chariots of the Two Lands
```

**Style of Music**

```
instrumental ancient Egyptian battle music, game soundtrack, ney flute and oud melody, harp ostinato, darbuka and frame drums, sistrum shimmer, tense and proud, D Phrygian dominant, 100 bpm, loopable, even intensity, no intro, no outro
```

**Exclude styles**

```
vocals, choir, chanting, lyrics, spoken word, EDM, electric guitar, synth, drop, fade out
```

## `chinese_war.ogg`

**Title**

```
The Jade Army
```

**Style of Music**

```
instrumental Chinese battle music, game soundtrack, erhu melody and pipa tremolo, suona calls, tanggu war drums and gongs, martial and urgent, A minor pentatonic, 110 bpm, loopable, even intensity, no intro, no outro
```

**Exclude styles**

```
vocals, choir, chanting, lyrics, spoken word, EDM, electric guitar, synth, drop, fade out
```

## `mayan_war.ogg`

**Title**

```
Drums of Xibalba
```

**Style of Music**

```
instrumental Mesoamerican battle music, game soundtrack, clay ocarina and flute melody, tunkul slit drum and huehuetl drums, conch shell calls, rattles and turtle shell percussion, jungle tension, G minor, 105 bpm, loopable, even intensity, no intro, no outro
```

**Exclude styles**

```
vocals, choir, chanting, lyrics, spoken word, EDM, electric guitar, synth, drop, fade out
```

## `mesopotamian_war.ogg`

**Title**

```
Walls of Uruk
```

**Style of Music**

```
instrumental ancient Mesopotamian battle music, game soundtrack, double reed pipe melody over a lyre ostinato, large frame drums and kettle drum, bronze horn calls, stern and ancient, C Phrygian, 98 bpm, loopable, even intensity, no intro, no outro
```

**Exclude styles**

```
vocals, choir, chanting, lyrics, spoken word, EDM, electric guitar, synth, drop, fade out
```

## `yoruba_war.ogg`

**Title**

```
Thunder of Oyo
```

**Style of Music**

```
instrumental West African Yoruba battle music, game soundtrack, dundun talking drums and bata drum ensemble, agogo bell pattern, shekere, goje fiddle melody, driving polyrhythm, proud and fierce, F minor, 112 bpm, loopable, even intensity, no intro, no outro
```

**Exclude styles**

```
vocals, choir, chanting, lyrics, spoken word, EDM, electric guitar, synth, drop, fade out
```

## `indian_war.ogg`

**Title**

```
Field of Kurukshetra
```

**Style of Music**

```
instrumental Indian battle music, game soundtrack, sitar and sarangi melody, shehnai calls, tabla, dhol and pakhawaj, raga-inspired, fierce and heroic, E minor, 108 bpm, loopable, even intensity, no intro, no outro
```

**Exclude styles**

```
vocals, choir, chanting, lyrics, spoken word, EDM, electric guitar, synth, drop, fade out
```

## `polynesian_war.ogg`

**Title**

```
Waka of War
```

**Style of Music**

```
instrumental Polynesian battle music, game soundtrack, pahu drums and pate log drums, ipu gourd percussion, nose flute melody, conch shell calls, low ocean drone, rhythmic and powerful, A minor, 104 bpm, loopable, even intensity, no intro, no outro
```

**Exclude styles**

```
vocals, choir, chanting, lyrics, spoken word, EDM, electric guitar, synth, drop, fade out
```

## `victory.ogg`

Suno does not make pieces of a few seconds: generate a short piece, and keep its first strong phrase up to the
final chord (5–8 seconds).

**Title**

```
Victory
```

**Style of Music**

```
instrumental short orchestral victory fanfare, brass and timpani, mythic and triumphant, D major, strong final chord
```

**Exclude styles**

```
vocals, choir, chanting, lyrics, spoken word, EDM, electric guitar, synth, drop, fade out
```

## `defeat.ogg`

Like the victory: keep its first phrase up to the final chord (5–8 seconds).

**Title**

```
Defeat
```

**Style of Music**

```
instrumental short sombre orchestral cue, low strings and a distant horn, mournful, D minor, quiet final chord
```

**Exclude styles**

```
vocals, choir, chanting, lyrics, spoken word, EDM, electric guitar, synth, drop, fade out
```
