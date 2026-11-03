# Power ranking of the gods

*Generated 2026-11-03 by `python tools/run_balance.py` (wars played by `tests/balance_sim.gd`, analysed by `tools/balance_report.py`). Do not edit by hand: run the tool again after changing a god.*

**Data:** 60,000 duels (2 players) and 20,000 four-player wars between computer players (all Strategists), with the default rules: balanced turn order (head start), the secondary god waking after a few conquests, no fog of war, a medium realm (28 territories), square and hex boards alike. Every player's pantheon and gods were drawn at random.

**How to read it.** The ratings come from a model fitted to all the wars at once, so each god is judged apart from the partner it was paired with, the opponents it met and the turn order. A rating is shown as a win chance: a god with an *average partner* against an *average pair*, in a duel (50% is average) and in a four-player war (25% is average). **Overall** is fitted to the duels and the four-player wars together and shown as a duel win chance; the lists are in its order. *Duel* and *4 players* are fitted to each kind of war alone: where they differ, a god suits one kind better. *Raw* is the plain share of wars won (not corrected for partners and opponents). ± is the 95% margin of error. Verdicts (overall): within ±2 points of 50% *fair*, up to ±4 *a little strong / weak*, beyond that **strong / weak**.

The results are what the computer players make of each god. A human may use some powers better (miracles, timing) or worse; treat them as a guide, not the last word.

## Summary

- **Pantheons: not balanced.** Strongest Yoruba (59.6%), weakest Mesopotamian (42.8%), in a duel against an average pantheon.
- **Gods:** 10 of 54 are fair (within ±2 points), 16 a little off, 28 far off; from 24.3% to 66.9%.
- **Strongest:** Odin 67%, Sun Wukong 66%, Esu 64%, Sekhmet 63%, Kukulkan 63%.
- **Weakest:** Anubis 24%, Ptah 31%, Nezha 35%, Guanyin 38%, Thor 40%.
- **Better in duels than in four-player wars:** Itzamna (61% duel, 18% of 4), Loki (54% duel, 15% of 4), Shango (58% duel, 19% of 4), Sun Wukong (72% duel, 30% of 4).
- **Better in four-player wars than in duels:** Anubis (14% duel, 23% of 4), Ereshkigal (30% duel, 37% of 4), Tyr (35% duel, 32% of 4), Indra (44% duel, 39% of 4). Defensive powers and attack limits cost less when rivals also fight each other.
- **Pairs that are more (or less) than their gods:** Guanyin + Hou Yi -13, Ptah + Anubis +9, Chaak + Huracan -8, Guan Yu + Hou Yi +7, Guanyin + Sun Wukong +6, Guan Yu + Nezha -6 points (a pair's margin of error is about ±2.5).
- **Strongest pair:** Odin + Hel (75.6%); **weakest:** Ra + Anubis (19.2%).
- **Counters:** 84 matchups where a god does clearly better against a particular god than its strength explains; the clearest: Anubis against Tūmatauenga, Ereshkigal against Hermes, Ereshkigal against Athena.

## Turn order

- **Duels:** #1 55.0%, #2 45.0% (fair 50%).
- **Four-player wars:** #1 26.2%, #2 22.1%, #3 24.1%, #4 27.7% (fair 25%).

## Are the pantheons balanced?

**Not balanced:** the pantheons' duel win chances lie between 42.8% and 59.6%. A pantheon's rating is that of its six gods together, so it also tells how good its choice of gods is on average.

| # | Pantheon | Overall | Duel | 4 players | Raw duel wins | Raw 4-player wins | Verdict |
|---|---|---|---|---|---|---|---|
| 1 | Yoruba | **59.6%** ±0.7 | 62.6% | 28.6% | 62.3% | 28.5% | **strong** |
| 2 | Mayan | **53.4%** ±0.7 | 57.5% | 21.6% | 57.2% | 21.5% | a little strong |
| 3 | Chinese | **51.8%** ±0.7 | 52.3% | 25.5% | 52.2% | 25.4% | fair |
| 4 | Norse | **51.6%** ±0.7 | 49.7% | 29.1% | 49.6% | 28.9% | fair |
| 5 | Indian | **50.3%** ±0.7 | 48.6% | 27.8% | 48.5% | 27.7% | fair |
| 6 | Greek | **49.7%** ±0.7 | 51.8% | 21.5% | 51.7% | 21.5% | fair |
| 7 | Polynesian | **47.6%** ±0.7 | 47.4% | 23.2% | 47.6% | 23.2% | a little weak |
| 8 | Egyptian | **43.3%** ±0.8 | 40.8% | 23.7% | 41.0% | 23.6% | **weak** |
| 9 | Mesopotamian | **42.8%** ±0.8 | 39.4% | 24.8% | 39.7% | 24.7% | **weak** |

### Pantheon against pantheon (duels)

How often the row's pantheon beat the column's. **Bold**: clearly more or less than the two pantheons' ratings expect (|z| ≥ 2.5): the row's gods suit, or struggle against, the column's in particular.

| | Greek | Norse | Egyptian | Chinese | Mayan | Mesopotamian | Yoruba | Indian | Polynesian |
|---|---|---|---|---|---|---|---|---|---|
| **Greek** | – | 51% | **58%** | 52% | 46% | 60% | 41% | 54% | 54% |
| **Norse** | 49% | – | 58% | 48% | 43% | 59% | 40% | 51% | 50% |
| **Egyptian** | **42%** | 42% | – | 39% | 35% | 50% | 28% | 41% | 43% |
| **Chinese** | 48% | 52% | 61% | – | 46% | 63% | 39% | 55% | 56% |
| **Mayan** | 54% | 57% | 65% | 54% | – | 68% | 45% | 60% | 61% |
| **Mesopotamian** | 40% | 41% | 50% | 37% | 32% | – | 27% | 40% | 42% |
| **Yoruba** | 59% | 60% | 72% | 61% | 55% | 73% | – | 63% | 65% |
| **Indian** | 46% | 49% | 59% | 45% | 40% | 60% | 37% | – | 51% |
| **Polynesian** | 46% | 50% | 57% | 44% | 39% | 58% | 35% | 49% | – |

## Power ranking: primary gods

| # | God | Pantheon | Overall | Duel | 4 players | Raw duel wins | Raw 4-player wins | Verdict | Powers |
|---|---|---|---|---|---|---|---|---|---|
| 1 | **Odin** | Norse | **66.9%** ±1.2 | 69.2% | 37.9% | 67.1% | 38.8% | **strong** | Wisdom of the Runes: Your dice that show 1 are rolled again, in attack and defence. |
| 2 | **Guan Yu** | Chinese | **61.2%** ±1.3 | 59.2% | 38.7% | 58.7% | 37.4% | **strong** | Loyal Blade: +1 die on the first territory you conquer each turn, and +2 reinforcement dice. |
| 3 | **Obatala** | Yoruba | **60.0%** ±1.2 | 62.2% | 31.9% | 66.5% | 32.8% | **strong** | Shaper of the World: +1 to every defence, +1 reinforcement die, and reinforcements go to your borders first. |
| 4 | **Athena** | Greek | **57.6%** ±1.2 | 58.6% | 30.7% | 58.4% | 27.8% | **strong** | Aegis: +2 to the defence of every territory you hold. |
| 5 | **Isis** | Egyptian | **57.3%** ±1.3 | 50.1% | 41.1% | 46.1% | 38.2% | **strong** | Breath of Life: Miracle (4 favour): add 3 dice to one of your territories. |
| 6 | **Ix Chel** | Mayan | **55.4%** ±1.3 | 56.5% | 29.0% | 58.6% | 26.4% | **strong** | Moon's Tide: +1 reinforcement die, and defending 1s are rolled again. |
| 7 | **Yemoja** | Yoruba | **53.6%** ±1.2 | 50.8% | 31.9% | 57.1% | 32.9% | a little strong | Ocean's Embrace: +2 reinforcement dice, and a territory that holds against an attack gains 1 die. |
| 8 | **Ganesha** | Indian | **53.5%** ±1.3 | 51.3% | 31.3% | 50.1% | 32.2% | a little strong | Guardian of the Threshold: +1 reinforcement die, defending 1s are rolled again, and a territory that holds against an attack gains 1 die. |
| 9 | **Itzamna** | Mayan | **53.4%** ±1.3 | 60.8% | 18.3% | 62.7% | 16.7% | a little strong | Celestial Scribe: Attacking 1s are rolled again, and +1 favour whenever you gain favour. |
| 10 | **Utu** | Mesopotamian | **53.2%** ±1.3 | 51.1% | 30.5% | 45.4% | 29.9% | a little strong | Chariot of the Sun: +2 when attacking from a full stack, and defending 1s are rolled again. |
| 11 | **Jade Emperor** | Chinese | **52.8%** ±1.3 | 56.9% | 23.3% | 56.5% | 22.7% | a little strong | Heavenly Mandate: +2 reinforcement dice, and reinforcements go to your borders first. |
| 12 | **Shango** | Yoruba | **51.9%** ±1.3 | 58.2% | 18.7% | 63.3% | 19.7% | fair | Thunderstones: +1 to every attack (+3 on the first each turn), and your attacks win ties. |
| 13 | **Shiva** | Indian | **50.3%** ±1.3 | 51.0% | 24.1% | 50.0% | 25.3% | fair | Third Eye: Miracle (2 favour): strike an enemy territory, destroying 3 of its dice. +1 favour whenever you gain favour. |
| 14 | **Tangaroa** | Polynesian | **50.0%** ±1.3 | 49.5% | 25.5% | 48.0% | 24.3% | fair | Bounty of the Sea: +1 reinforcement die, and a territory that holds against an attack gains 1 die. |
| 15 | **Māui** | Polynesian | **49.4%** ±1.3 | 48.9% | 25.1% | 47.9% | 23.7% | fair | Hook of the Islands: +3 when attacking a larger army, and +1 die on the first territory you conquer each turn. |
| 16 | **Ra** | Egyptian | **48.6%** ±1.3 | 52.2% | 19.9% | 47.8% | 18.5% | fair | Sun's Glare: Your attacking dice never show a 1. |
| 17 | **Tāne Mahuta** | Polynesian | **47.6%** ±1.3 | 47.8% | 22.7% | 46.9% | 21.5% | a little weak | Pillar of the Sky: +2 when attacking from a full stack, and +1 to every defence. |
| 18 | **Vishnu** | Indian | **47.5%** ±1.3 | 46.0% | 24.8% | 45.4% | 25.8% | a little weak | Sudarshana Shield: +1 to every defence, and defending 1s are rolled again. |
| 19 | **Chaak** | Mayan | **47.3%** ±1.3 | 46.4% | 24.1% | 50.4% | 21.6% | a little weak | Life-giving Rain: Miracle (2 favour): add 2 dice to one of your territories. |
| 20 | **Demeter** | Greek | **46.9%** ±1.3 | 46.3% | 23.9% | 47.3% | 21.5% | a little weak | Bountiful Harvest: +2 reinforcement dice every turn. |
| 21 | **Frigg** | Norse | **45.3%** ±1.3 | 41.3% | 26.1% | 42.2% | 27.7% | **weak** | Hearth and Home: A territory that holds against an attack gains 1 die, and +1 to every defence. |
| 22 | **Zeus** | Greek | **45.2%** ±1.3 | 48.5% | 16.5% | 49.5% | 15.2% | **weak** | Thunderbolt: Miracle (2 favour): strike an enemy territory, destroying 2 of its dice. |
| 23 | **Marduk** | Mesopotamian | **43.3%** ±1.3 | 43.3% | 20.0% | 39.1% | 19.6% | **weak** | Champion of the Gods: +1 to every attack. |
| 24 | **Enki** | Mesopotamian | **42.3%** ±1.4 | 37.9% | 25.1% | 34.4% | 24.5% | **weak** | Waters of Life: +1 reinforcement die, and +1 favour whenever you gain favour. |
| 25 | **Thor** | Norse | **39.9%** ±1.3 | 39.0% | 18.3% | 39.8% | 20.0% | **weak** | Opening Thunder: +5 to the first attack of each turn, +1 to every other. |
| 26 | **Guanyin** | Chinese | **38.4%** ±1.4 | 39.3% | 15.9% | 41.6% | 15.8% | **weak** | Mercy: Miracle (1 favour): one of your territories gets +5 defence until your next turn. +1 to every defence, and a territory that holds gains 1 die. |
| 27 | **Ptah** | Egyptian | **31.4%** ±1.5 | 28.4% | 15.5% | 29.0% | 14.3% | **weak** | Master Builder: Your territories hold up to 9 dice, and +1 reinforcement die. |

## Power ranking: secondary gods

| # | God | Pantheon | Overall | Duel | 4 players | Raw duel wins | Raw 4-player wins | Verdict | Powers |
|---|---|---|---|---|---|---|---|---|---|
| 1 | **Sun Wukong** | Chinese | **65.6%** ±1.3 | 72.1% | 30.4% | 70.7% | 29.6% | **strong** | Seventy-two Transformations: Attacking 1s are rolled again, +2 against larger armies, and attacks win ties. — *Restless: No reserve (extra dice are lost), and -2 reinforcement dice each turn.* |
| 2 | **Esu** | Yoruba | **63.6%** ±1.2 | 66.1% | 34.9% | 70.1% | 36.0% | **strong** | Crossroads: +3 when attacking a larger army, and attacking 1s are rolled again. — *The Trickster's Price: After a failed attack, another of your territories loses 1 die.* |
| 3 | **Sekhmet** | Egyptian | **63.5%** ±1.3 | 68.4% | 30.0% | 60.6% | 28.7% | **strong** | Rampage: +2 to every attack. — *Unquenchable Wrath: Every failed attack costs 2 dice from another of your territories.* |
| 4 | **Kukulkan** | Mayan | **63.2%** ±1.2 | 69.9% | 28.9% | 71.0% | 26.0% | **strong** | Serpent Wind: +2 to every attack, and reinforcements go to your borders first. — *Blood Offering: At the end of each turn your largest stack loses 1 die.* |
| 5 | **Hel** | Norse | **61.8%** ±1.3 | 61.9% | 36.2% | 59.5% | 37.1% | **strong** | Cold Halls: +1 to every defence, and a territory that holds gains 1 die. — *Cold Patience: You may not attack a territory with more dice than yours.* |
| 6 | **Inanna** | Mesopotamian | **56.6%** ±1.3 | 61.9% | 22.9% | 55.4% | 22.2% | **strong** | Morning Star: +2 to every attack, and +1 die on the first territory you conquer each turn. — *Descent: -1 to every defence, and no reserve (extra dice are lost).* |
| 7 | **Hermes** | Greek | **56.5%** ±1.2 | 56.1% | 31.6% | 56.4% | 28.4% | **strong** | Fleet-footed: Your attacks win ties, and reinforcements rush to your borders. — *Travels Light: Your territories hold at most 6 dice.* |
| 8 | **Ogun** | Yoruba | **55.1%** ±1.2 | 58.5% | 25.1% | 63.1% | 26.4% | **strong** | Iron Path: +2 to every attack, +1 more when attacking from a full stack. — *Restless Blade: -1 to the defence of every territory you hold.* |
| 9 | **Indra** | Indian | **52.7%** ±1.3 | 44.2% | 39.2% | 44.4% | 39.2% | a little strong | Vajra: +2 to every attack (+4 on the first each turn). — *Pride of Heaven: At most 4 attacks per turn.* |
| 10 | **Ares** | Greek | **52.1%** ±1.2 | 55.2% | 22.5% | 55.2% | 20.5% | a little strong | Bloodlust: +2 to every attack. — *Reckless: -1 to the defence of every territory you hold.* |
| 11 | **Hou Yi** | Chinese | **52.1%** ±1.3 | 48.9% | 30.7% | 50.0% | 30.4% | a little strong | Nine Arrows: Miracle (2 favour): strike an enemy territory, destroying 3 of its dice. — *Exile: At the end of each turn your largest stack loses 1 die.* |
| 12 | **Hanuman** | Indian | **51.3%** ±1.3 | 53.8% | 23.2% | 52.4% | 23.8% | fair | Leap Across the Sea: +3 when attacking a larger army, and your attacks win ties. — *Burning Tail: After a failed attack, another of your territories loses 1 die.* |
| 13 | **Set** | Egyptian | **51.1%** ±1.3 | 55.9% | 19.7% | 48.6% | 19.6% | fair | Desert Storm: +1 to every attack, and +1 die on the first territory you conquer each turn. — *Chaos Tithe: At the end of each turn your largest stack loses 2 dice.* |
| 14 | **Tūmatauenga** | Polynesian | **50.5%** ±1.3 | 55.2% | 18.8% | 53.7% | 17.4% | fair | Wrath of Tū: +2 to every attack. — *Ever at War: -1 reinforcement die each turn, your territories hold at most 7 dice, and no reserve (extra dice are lost).* |
| 15 | **Tāwhirimātea** | Polynesian | **48.6%** ±1.3 | 42.4% | 33.1% | 42.0% | 30.8% | fair | Four Winds: Miracle (2 favour): strike an enemy territory, destroying 2 of its dice. Attacking 1s are rolled again. — *Rage of the Storm: -1 to the defence of every territory you hold, and at most 4 attacks per turn.* |
| 16 | **Huracan** | Mayan | **48.3%** ±1.3 | 48.6% | 23.1% | 52.0% | 20.8% | fair | Great Flood: Miracle (2 favour): strike an enemy territory, destroying 2 of its dice. +1 to every attack. — *Uprooted: -1 to the defence of every territory you hold.* |
| 17 | **Mahuika** | Polynesian | **47.9%** ±1.3 | 48.7% | 22.7% | 47.2% | 21.2% | a little weak | Wildfire: +1 to every attack, and +2 dice on the first territory you conquer each turn. — *The Last Fingernail: At the end of each turn your largest stack loses 1 die, and -1 reinforcement die each turn.* |
| 18 | **Durga** | Indian | **47.3%** ±1.3 | 50.3% | 19.6% | 48.9% | 20.1% | a little weak | Ten Arms: +1 to every attack and +1 to every defence. — *Endless Battle: At the end of each turn your largest stack loses 2 dice.* |
| 19 | **Loki** | Norse | **47.0%** ±1.3 | 53.7% | 15.2% | 52.8% | 16.5% | a little weak | Trickery: +3 when attacking a larger army, and your attacks win ties. — *Betrayal: Your defences lose ties.* |
| 20 | **Oya** | Yoruba | **46.5%** ±1.3 | 46.3% | 21.9% | 53.6% | 23.1% | a little weak | Whirlwind: Miracle (1 favour): strike an enemy territory, destroying 2 of its dice. +1 favour whenever you gain favour. — *The Wind Turns: -1 to the defence of every territory you hold.* |
| 21 | **Ah Puch** | Mayan | **44.2%** ±1.3 | 44.3% | 19.2% | 49.0% | 17.6% | **weak** | Harvest of Souls: +1 to every attack, +1 die on the first territory you conquer each turn, +2 favour whenever you gain favour. — *Withering: -2 reinforcement dice each turn.* |
| 22 | **Tyr** | Norse | **43.7%** ±1.3 | 34.8% | 32.2% | 36.8% | 33.0% | **weak** | Just War: +1 to every attack and +1 to every defence. — *Bound by Oath: At most 4 attacks per turn.* |
| 23 | **Ereshkigal** | Mesopotamian | **42.1%** ±1.3 | 30.2% | 36.5% | 27.3% | 34.9% | **weak** | Seven Gates: +3 to every defence. — *Land of No Return: At most 2 attacks per turn.* |
| 24 | **Hades** | Greek | **41.3%** ±1.3 | 42.2% | 17.1% | 43.5% | 15.5% | **weak** | Army of Shades: +1 to every attack, +1 die on the first territory you conquer each turn, and +1 favour whenever you gain favour. — *Barren Fields: -2 reinforcement dice each turn.* |
| 25 | **Tiamat** | Mesopotamian | **40.2%** ±1.4 | 40.9% | 17.7% | 36.4% | 17.2% | **weak** | Primordial Sea: Your territories hold up to 10 dice, and +2 reinforcement dice. — *Brood Hunger: At the end of each turn your largest stack loses 1 die.* |
| 26 | **Nezha** | Chinese | **34.7%** ±1.4 | 33.3% | 15.7% | 36.1% | 15.9% | **weak** | Wind-Fire Wheels: +4 to the first attack of each turn, +2 when attacking from a full stack. — *Child's Temper: -1 to the defence of every territory you hold.* |
| 27 | **Anubis** | Egyptian | **24.3%** ±1.6 | 13.7% | 23.3% | 13.2% | 22.5% | **weak** | Weigher of Hearts: +1 to every defence, and +2 favour whenever you gain favour. — *Patient Judge: At most 2 attacks per turn.* |

## All gods in one list

Primary and secondary gods side by side (each against the average of its own kind).

| # | God | Role | Pantheon | Overall | Duel | 4 players |
|---|---|---|---|---|---|---|
| 1 | Odin | primary | Norse | **66.9%** | 69.2% | 37.9% |
| 2 | Sun Wukong | secondary | Chinese | **65.6%** | 72.1% | 30.4% |
| 3 | Esu | secondary | Yoruba | **63.6%** | 66.1% | 34.9% |
| 4 | Sekhmet | secondary | Egyptian | **63.5%** | 68.4% | 30.0% |
| 5 | Kukulkan | secondary | Mayan | **63.2%** | 69.9% | 28.9% |
| 6 | Hel | secondary | Norse | **61.8%** | 61.9% | 36.2% |
| 7 | Guan Yu | primary | Chinese | **61.2%** | 59.2% | 38.7% |
| 8 | Obatala | primary | Yoruba | **60.0%** | 62.2% | 31.9% |
| 9 | Athena | primary | Greek | **57.6%** | 58.6% | 30.7% |
| 10 | Isis | primary | Egyptian | **57.3%** | 50.1% | 41.1% |
| 11 | Inanna | secondary | Mesopotamian | **56.6%** | 61.9% | 22.9% |
| 12 | Hermes | secondary | Greek | **56.5%** | 56.1% | 31.6% |
| 13 | Ix Chel | primary | Mayan | **55.4%** | 56.5% | 29.0% |
| 14 | Ogun | secondary | Yoruba | **55.1%** | 58.5% | 25.1% |
| 15 | Yemoja | primary | Yoruba | **53.6%** | 50.8% | 31.9% |
| 16 | Ganesha | primary | Indian | **53.5%** | 51.3% | 31.3% |
| 17 | Itzamna | primary | Mayan | **53.4%** | 60.8% | 18.3% |
| 18 | Utu | primary | Mesopotamian | **53.2%** | 51.1% | 30.5% |
| 19 | Jade Emperor | primary | Chinese | **52.8%** | 56.9% | 23.3% |
| 20 | Indra | secondary | Indian | **52.7%** | 44.2% | 39.2% |
| 21 | Ares | secondary | Greek | **52.1%** | 55.2% | 22.5% |
| 22 | Hou Yi | secondary | Chinese | **52.1%** | 48.9% | 30.7% |
| 23 | Shango | primary | Yoruba | **51.9%** | 58.2% | 18.7% |
| 24 | Hanuman | secondary | Indian | **51.3%** | 53.8% | 23.2% |
| 25 | Set | secondary | Egyptian | **51.1%** | 55.9% | 19.7% |
| 26 | Tūmatauenga | secondary | Polynesian | **50.5%** | 55.2% | 18.8% |
| 27 | Shiva | primary | Indian | **50.3%** | 51.0% | 24.1% |
| 28 | Tangaroa | primary | Polynesian | **50.0%** | 49.5% | 25.5% |
| 29 | Māui | primary | Polynesian | **49.4%** | 48.9% | 25.1% |
| 30 | Ra | primary | Egyptian | **48.6%** | 52.2% | 19.9% |
| 31 | Tāwhirimātea | secondary | Polynesian | **48.6%** | 42.4% | 33.1% |
| 32 | Huracan | secondary | Mayan | **48.3%** | 48.6% | 23.1% |
| 33 | Mahuika | secondary | Polynesian | **47.9%** | 48.7% | 22.7% |
| 34 | Tāne Mahuta | primary | Polynesian | **47.6%** | 47.8% | 22.7% |
| 35 | Vishnu | primary | Indian | **47.5%** | 46.0% | 24.8% |
| 36 | Durga | secondary | Indian | **47.3%** | 50.3% | 19.6% |
| 37 | Chaak | primary | Mayan | **47.3%** | 46.4% | 24.1% |
| 38 | Loki | secondary | Norse | **47.0%** | 53.7% | 15.2% |
| 39 | Demeter | primary | Greek | **46.9%** | 46.3% | 23.9% |
| 40 | Oya | secondary | Yoruba | **46.5%** | 46.3% | 21.9% |
| 41 | Frigg | primary | Norse | **45.3%** | 41.3% | 26.1% |
| 42 | Zeus | primary | Greek | **45.2%** | 48.5% | 16.5% |
| 43 | Ah Puch | secondary | Mayan | **44.2%** | 44.3% | 19.2% |
| 44 | Tyr | secondary | Norse | **43.7%** | 34.8% | 32.2% |
| 45 | Marduk | primary | Mesopotamian | **43.3%** | 43.3% | 20.0% |
| 46 | Enki | primary | Mesopotamian | **42.3%** | 37.9% | 25.1% |
| 47 | Ereshkigal | secondary | Mesopotamian | **42.1%** | 30.2% | 36.5% |
| 48 | Hades | secondary | Greek | **41.3%** | 42.2% | 17.1% |
| 49 | Tiamat | secondary | Mesopotamian | **40.2%** | 40.9% | 17.7% |
| 50 | Thor | primary | Norse | **39.9%** | 39.0% | 18.3% |
| 51 | Guanyin | primary | Chinese | **38.4%** | 39.3% | 15.9% |
| 52 | Nezha | secondary | Chinese | **34.7%** | 33.3% | 15.7% |
| 53 | Ptah | primary | Egyptian | **31.4%** | 28.4% | 15.5% |
| 54 | Anubis | secondary | Egyptian | **24.3%** | 13.7% | 23.3% |

## Power ranking: pairs of gods

Every primary god with every secondary god of its pantheon (63 pairs), rated as a team. **Synergy**: how much better (or worse) the pair does than its two gods' own ratings add up to, in duel win-chance points; a large synergy means the two powers help (or hinder) each other.

| # | Pair | Pantheon | Overall | Duel | 4 players | Raw duel wins | Synergy |
|---|---|---|---|---|---|---|---|
| 1 | Odin + Hel | Norse | **75.6%** ±2.2 | 77.6% | 49.3% | 75.5% | -0.9 |
| 2 | Guan Yu + Sun Wukong | Chinese | **73.2%** ±2.2 | 76.4% | 44.3% | 73.9% | -1.9 |
| 3 | Isis + Sekhmet | Egyptian | **72.2%** ±2.1 | 70.2% | 50.7% | 68.0% | +2.3 |
| 4 | Obatala + Esu | Yoruba | **71.2%** ±2.1 | 74.4% | 41.5% | 72.3% | -1.3 |
| 5 | Guan Yu + Hou Yi | Chinese | **70.5%** ±2.1 | 66.3% | 51.3% | 64.8% | +7.4 |
| 6 | Shango + Esu | Yoruba | **68.9%** ±2.1 | 78.4% | 30.1% | 75.7% | +3.5 |
| 7 | Ix Chel + Kukulkan | Mayan | **66.8%** ±2.2 | 73.9% | 30.9% | 71.5% | -1.3 |
| 8 | Obatala + Ogun | Yoruba | **66.2%** ±2.1 | 72.2% | 32.7% | 69.3% | +1.3 |
| 9 | Odin + Loki | Norse | **65.5%** ±2.1 | 74.2% | 27.5% | 71.9% | +1.3 |
| 10 | Yemoja + Esu | Yoruba | **65.0%** ±2.1 | 63.3% | 41.4% | 62.2% | -1.9 |
| 11 | Chaak + Kukulkan | Mayan | **64.7%** ±2.1 | 69.7% | 31.7% | 67.5% | +4.0 |
| 12 | Jade Emperor + Sun Wukong | Chinese | **64.6%** ±2.1 | 74.5% | 25.4% | 72.2% | -3.5 |
| 13 | Itzamna + Kukulkan | Mayan | **63.9%** ±2.1 | 76.5% | 20.3% | 74.1% | -2.4 |
| 14 | Ra + Sekhmet | Egyptian | **62.9%** ±2.1 | 72.2% | 23.8% | 70.0% | +0.7 |
| 15 | Athena + Hermes | Greek | **62.6%** ±2.1 | 64.4% | 34.2% | 62.9% | -1.3 |
| 16 | Athena + Ares | Greek | **62.0%** ±2.1 | 64.7% | 32.2% | 63.0% | +2.3 |
| 17 | Odin + Tyr | Norse | **61.3%** ±2.1 | 53.6% | 46.0% | 54.0% | +0.2 |
| 18 | Guanyin + Sun Wukong | Chinese | **60.7%** ±2.1 | 68.3% | 24.2% | 66.0% | +6.4 |
| 19 | Isis + Set | Egyptian | **60.2%** ±2.1 | 57.6% | 38.0% | 56.3% | +1.8 |
| 20 | Frigg + Hel | Norse | **59.6%** ±2.1 | 55.8% | 39.1% | 54.8% | +2.3 |
| 21 | Ix Chel + Huracan | Mayan | **59.6%** ±2.1 | 60.3% | 33.5% | 58.1% | +5.9 |
| 22 | Yemoja + Ogun | Yoruba | **59.2%** ±2.1 | 59.9% | 32.9% | 58.6% | +0.6 |
| 23 | Jade Emperor + Hou Yi | Chinese | **58.4%** ±2.1 | 59.1% | 32.3% | 57.2% | +3.5 |
| 24 | Utu + Inanna | Mesopotamian | **58.2%** ±2.1 | 60.9% | 28.5% | 59.7% | -1.6 |
| 25 | Obatala + Oya | Yoruba | **57.0%** ±2.1 | 58.4% | 29.3% | 58.0% | +0.3 |
| 26 | Ganesha + Indra | Indian | **55.5%** ±2.1 | 44.7% | 46.1% | 45.6% | -0.6 |
| 27 | Ganesha + Hanuman | Indian | **55.5%** ±2.2 | 55.9% | 29.6% | 54.9% | +0.7 |
| 28 | Shiva + Indra | Indian | **55.2%** ±2.1 | 47.6% | 40.2% | 47.8% | +2.2 |
| 29 | Shango + Ogun | Yoruba | **54.9%** ±2.1 | 63.1% | 17.4% | 61.7% | -2.0 |
| 30 | Demeter + Hermes | Greek | **54.1%** ±2.1 | 52.2% | 31.9% | 51.8% | +0.7 |
| 31 | Māui + Tūmatauenga | Polynesian | **54.0%** ±2.1 | 60.0% | 19.9% | 58.6% | +4.2 |
| 32 | Itzamna + Huracan | Mayan | **53.9%** ±2.2 | 61.6% | 18.7% | 60.1% | +2.3 |
| 33 | Marduk + Inanna | Mesopotamian | **53.1%** ±2.1 | 58.8% | 19.5% | 57.9% | +3.2 |
| 34 | Ra + Set | Egyptian | **52.7%** ±2.1 | 60.4% | 16.5% | 58.7% | +2.9 |
| 35 | Zeus + Hermes | Greek | **52.4%** ±2.1 | 54.9% | 24.0% | 54.5% | +0.7 |
| 36 | Yemoja + Oya | Yoruba | **51.7%** ±2.2 | 49.7% | 29.2% | 50.3% | +1.6 |
| 37 | Ganesha + Durga | Indian | **51.0%** ±2.1 | 51.5% | 26.2% | 50.0% | +0.2 |
| 38 | Utu + Ereshkigal | Mesopotamian | **51.0%** ±2.2 | 37.9% | 44.8% | 38.4% | +5.8 |
| 39 | Thor + Hel | Norse | **51.0%** ±2.1 | 49.6% | 28.4% | 48.5% | -0.8 |
| 40 | Vishnu + Hanuman | Indian | **50.3%** ±2.2 | 51.0% | 25.0% | 50.6% | +1.6 |
| 41 | Tangaroa + Tāwhirimātea | Polynesian | **49.9%** ±2.2 | 42.6% | 36.0% | 42.7% | +1.4 |
| 42 | Shiva + Hanuman | Indian | **49.3%** ±2.2 | 52.8% | 20.4% | 51.5% | -2.2 |
| 43 | Tāne Mahuta + Tāwhirimātea | Polynesian | **49.3%** ±2.2 | 44.9% | 30.8% | 45.5% | +3.2 |
| 44 | Tangaroa + Tūmatauenga | Polynesian | **48.5%** ±2.2 | 52.6% | 18.1% | 52.5% | -1.9 |
| 45 | Vishnu + Indra | Indian | **48.5%** ±2.2 | 38.3% | 38.0% | 39.5% | -1.6 |
| 46 | Tangaroa + Mahuika | Polynesian | **48.3%** ±2.1 | 49.4% | 22.2% | 48.9% | +0.5 |
| 47 | Itzamna + Ah Puch | Mayan | **48.3%** ±2.2 | 55.3% | 13.3% | 54.4% | +0.7 |
| 48 | Athena + Hades | Greek | **47.7%** ±2.2 | 49.4% | 21.6% | 49.1% | -1.2 |
| 49 | Demeter + Ares | Greek | **47.7%** ±2.1 | 51.1% | 19.6% | 50.2% | -1.3 |
| 50 | Māui + Mahuika | Polynesian | **47.6%** ±2.2 | 46.9% | 24.7% | 47.0% | +0.3 |
| 51 | Shiva + Durga | Indian | **47.5%** ±2.2 | 50.8% | 19.0% | 50.6% | -0.1 |
| 52 | Enki + Inanna | Mesopotamian | **47.4%** ±2.2 | 48.1% | 21.8% | 48.2% | -1.5 |
| 53 | Shango + Oya | Yoruba | **46.4%** ±2.2 | 51.8% | 14.7% | 52.4% | -2.0 |
| 54 | Zeus + Ares | Greek | **46.1%** ±2.2 | 52.8% | 13.1% | 52.3% | -1.3 |
| 55 | Chaak + Ah Puch | Mayan | **45.6%** ±2.2 | 44.6% | 23.1% | 45.5% | +4.0 |
| 56 | Tāne Mahuta + Tūmatauenga | Polynesian | **45.5%** ±2.2 | 48.6% | 17.4% | 49.6% | -2.6 |
| 57 | Ix Chel + Ah Puch | Mayan | **45.1%** ±2.2 | 47.1% | 18.7% | 46.9% | -4.5 |
| 58 | Tāne Mahuta + Mahuika | Polynesian | **44.7%** ±2.2 | 45.9% | 19.8% | 45.8% | -0.7 |
| 59 | Vishnu + Durga | Indian | **44.7%** ±2.2 | 46.8% | 18.8% | 46.1% | -0.1 |
| 60 | Māui + Tāwhirimātea | Polynesian | **43.4%** ±2.2 | 35.9% | 30.8% | 38.1% | -4.6 |
| 61 | Ptah + Sekhmet | Egyptian | **40.8%** ±2.3 | 42.6% | 16.2% | 43.1% | -3.5 |
| 62 | Frigg + Tyr | Norse | **40.4%** ±2.2 | 29.0% | 34.2% | 30.9% | +1.3 |
| 63 | Thor + Loki | Norse | **39.8%** ±2.3 | 45.1% | 9.9% | 45.0% | +2.6 |
| 64 | Utu + Tiamat | Mesopotamian | **39.4%** ±2.3 | 37.4% | 20.4% | 38.1% | -4.0 |
| 65 | Guan Yu + Nezha | Chinese | **39.3%** ±2.3 | 36.8% | 21.3% | 37.6% | -6.4 |
| 66 | Demeter + Hades | Greek | **39.2%** ±2.3 | 39.2% | 17.3% | 39.6% | +0.9 |
| 67 | Frigg + Loki | Norse | **38.4%** ±2.3 | 40.2% | 14.2% | 41.3% | -4.0 |
| 68 | Jade Emperor + Nezha | Chinese | **37.9%** ±2.3 | 39.3% | 14.6% | 40.5% | +0.6 |
| 69 | Chaak + Huracan | Mayan | **37.1%** ±2.3 | 38.0% | 15.0% | 38.1% | -8.5 |
| 70 | Zeus + Hades | Greek | **37.1%** ±2.3 | 41.2% | 10.4% | 41.9% | +0.4 |
| 71 | Marduk + Tiamat | Mesopotamian | **36.5%** ±2.3 | 37.3% | 14.6% | 38.0% | +2.5 |
| 72 | Enki + Tiamat | Mesopotamian | **34.7%** ±2.4 | 31.2% | 19.1% | 32.9% | +1.7 |
| 73 | Enki + Ereshkigal | Mesopotamian | **34.5%** ±2.4 | 20.3% | 37.0% | 22.7% | -0.3 |
| 74 | Thor + Tyr | Norse | **32.4%** ±2.4 | 24.3% | 24.6% | 26.0% | -1.6 |
| 75 | Guanyin + Nezha | Chinese | **30.9%** ±2.5 | 29.5% | 14.7% | 30.1% | +6.0 |
| 76 | Marduk + Ereshkigal | Mesopotamian | **29.6%** ±2.5 | 18.9% | 28.5% | 20.8% | -6.0 |
| 77 | Guanyin + Hou Yi | Chinese | **27.2%** ±2.5 | 27.1% | 10.8% | 28.7% | -13.2 |
| 78 | Ptah + Set | Egyptian | **27.0%** ±2.6 | 29.3% | 7.2% | 30.5% | -5.4 |
| 79 | Isis + Anubis | Egyptian | **25.0%** ±2.7 | 10.8% | 31.4% | 12.8% | -5.1 |
| 80 | Ptah + Anubis | Egyptian | **21.9%** ±2.8 | 12.3% | 22.3% | 13.8% | +9.1 |
| 81 | Ra + Anubis | Egyptian | **19.2%** ±2.9 | 11.0% | 18.2% | 13.1% | -4.1 |

## Counters: gods that do better against particular gods

For every two gods met on opposite sides of the duels (1431 matchups with enough wars), the wins of the first god's side are compared with what the ratings expect (they already include both partners and the turn order). Listed: the matchups where the first god's side won clearly more (z ≥ 3: three standard deviations; by chance alone about one or two of this many matchups would reach it, so a single entry near 3 is a hint, not proof).

| God | does better against | Wars | Won | Expected | z | Powers involved |
|---|---|---|---|---|---|---|
| **Anubis** (Egyptian) | Tūmatauenga (Polynesian) | 186 | 32.3% | 10.2% | 10.0 | Weigher of Hearts vs Ever at War |
| **Ereshkigal** (Mesopotamian) | Hermes (Greek) | 167 | 51.5% | 22.0% | 9.3 | Seven Gates vs Travels Light |
| **Ereshkigal** (Mesopotamian) | Athena (Greek) | 151 | 48.3% | 19.6% | 9.0 | Seven Gates vs Aegis |
| **Anubis** (Egyptian) | Athena (Greek) | 177 | 24.9% | 7.9% | 8.5 | Weigher of Hearts vs Aegis |
| **Ereshkigal** (Mesopotamian) | Tūmatauenga (Polynesian) | 178 | 47.8% | 23.2% | 7.8 | Seven Gates vs Ever at War |
| **Tāwhirimātea** (Polynesian) | Ereshkigal (Mesopotamian) | 170 | 94.1% | 66.2% | 7.8 | Four Winds vs Land of No Return |
| **Tiamat** (Mesopotamian) | Ereshkigal (Mesopotamian) | 170 | 86.5% | 60.6% | 7.0 | Primordial Sea vs Land of No Return |
| **Anubis** (Egyptian) | Ereshkigal (Mesopotamian) | 148 | 50.0% | 27.5% | 6.3 | Weigher of Hearts vs Land of No Return |
| **Anubis** (Egyptian) | Hermes (Greek) | 160 | 21.9% | 8.3% | 6.3 | Weigher of Hearts vs Travels Light |
| **Ereshkigal** (Mesopotamian) | Frigg (Norse) | 160 | 56.2% | 33.9% | 6.2 | Seven Gates vs Hearth and Home |
| **Ereshkigal** (Mesopotamian) | Demeter (Greek) | 176 | 48.9% | 28.2% | 6.2 | Seven Gates vs Bountiful Harvest |
| **Ereshkigal** (Mesopotamian) | Hel (Norse) | 163 | 33.7% | 17.1% | 5.8 | Seven Gates vs Cold Patience |
| **Indra** (Indian) | Ereshkigal (Mesopotamian) | 174 | 90.2% | 70.5% | 5.8 | Vajra vs Land of No Return |
| **Tāwhirimātea** (Polynesian) | Frigg (Norse) | 169 | 68.6% | 48.2% | 5.5 | Four Winds vs Hearth and Home |
| **Tāwhirimātea** (Polynesian) | Anubis (Egyptian) | 180 | 98.3% | 84.4% | 5.2 | Four Winds vs Patient Judge |
| **Loki** (Norse) | Shango (Yoruba) | 185 | 53.5% | 37.0% | 4.9 | Trickery vs Thunderstones |
| **Nezha** (Chinese) | Tyr (Norse) | 188 | 67.0% | 50.3% | 4.9 | Wind-Fire Wheels vs Bound by Oath |
| **Jade Emperor** (Chinese) | Tāwhirimātea (Polynesian) | 164 | 82.9% | 66.3% | 4.7 | Heavenly Mandate vs Rage of the Storm |
| **Oya** (Yoruba) | Ereshkigal (Mesopotamian) | 174 | 90.8% | 76.2% | 4.6 | Whirlwind vs Land of No Return |
| **Tāwhirimātea** (Polynesian) | Tyr (Norse) | 170 | 70.0% | 53.7% | 4.5 | Four Winds vs Bound by Oath |
| **Tāwhirimātea** (Polynesian) | Vishnu (Indian) | 173 | 62.4% | 45.8% | 4.4 | Four Winds vs Sudarshana Shield |
| **Tāwhirimātea** (Polynesian) | Hel (Norse) | 154 | 46.8% | 30.9% | 4.4 | Four Winds vs Cold Patience |
| **Marduk** (Mesopotamian) | Ereshkigal (Mesopotamian) | 162 | 79.0% | 63.2% | 4.4 | Champion of the Gods vs Land of No Return |
| **Jade Emperor** (Chinese) | Tyr (Norse) | 188 | 81.4% | 68.7% | 4.1 | Heavenly Mandate vs Bound by Oath |
| **Anubis** (Egyptian) | Tāne Mahuta (Polynesian) | 184 | 23.4% | 13.4% | 4.0 | Weigher of Hearts vs Pillar of the Sky |
| **Indra** (Indian) | Ganesha (Indian) | 149 | 59.1% | 43.0% | 4.0 | Vajra vs Guardian of the Threshold |
| **Athena** (Greek) | Itzamna (Mayan) | 164 | 59.8% | 45.0% | 4.0 | Aegis vs Celestial Scribe |
| **Ereshkigal** (Mesopotamian) | Durga (Indian) | 181 | 38.7% | 25.9% | 4.0 | Seven Gates vs Endless Battle |
| **Jade Emperor** (Chinese) | Indra (Indian) | 164 | 74.4% | 60.2% | 3.9 | Heavenly Mandate vs Pride of Heaven |
| **Ptah** (Egyptian) | Anubis (Egyptian) | 139 | 77.7% | 64.0% | 3.9 | Master Builder vs Patient Judge |
| **Odin** (Norse) | Sun Wukong (Chinese) | 167 | 61.7% | 47.2% | 3.9 | Wisdom of the Runes vs Restless |
| **Frigg** (Norse) | Ogun (Yoruba) | 154 | 42.2% | 28.5% | 3.9 | Hearth and Home vs Restless Blade |
| **Ganesha** (Indian) | Tūmatauenga (Polynesian) | 170 | 60.6% | 46.0% | 3.9 | Guardian of the Threshold vs Ever at War |
| **Ereshkigal** (Mesopotamian) | Loki (Norse) | 180 | 36.1% | 24.2% | 3.8 | Seven Gates vs Betrayal |
| **Durga** (Indian) | Loki (Norse) | 175 | 58.3% | 44.7% | 3.8 | Ten Arms vs Betrayal |
| **Tāwhirimātea** (Polynesian) | Indra (Indian) | 161 | 61.5% | 46.9% | 3.7 | Four Winds vs Pride of Heaven |
| **Tyr** (Norse) | Hel (Norse) | 166 | 38.6% | 26.6% | 3.7 | Just War vs Cold Patience |
| **Shango** (Yoruba) | Anubis (Egyptian) | 179 | 100.0% | 93.0% | 3.7 | Thunderstones vs Patient Judge |
| **Indra** (Indian) | Frigg (Norse) | 190 | 65.8% | 52.9% | 3.7 | Vajra vs Hearth and Home |
| **Itzamna** (Mayan) | Indra (Indian) | 169 | 82.8% | 70.2% | 3.7 | Celestial Scribe vs Pride of Heaven |
