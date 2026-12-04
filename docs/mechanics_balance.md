# Mythic mechanics — measurement

Written by `tools/run_mechanics_sim.py` (docs/MECHANICS.md §14) from wars between computer players (Warlords and Strategists, random pantheons and gods; 4 players on a Medium realm, `mythic_epic` 6 players on an Epic realm; a quarter under fog). Win ratios: wins ÷ fair share (1.00 = average). Generated 2026-12-04 01:16.

## Every configuration

| Config | Wars | Median rounds | 90% rounds | Mop-up rounds | First mover (fair) | God spread | Land leader at round 5 wins | Comebacks | Decided by the calendar |
|---|---|---|---|---|---|---|---|---|---|
| classic | 1200 | 12 | 26 | 11.2 | 28% (25%) | 0.32 | 2.60× | 35% | 0% |
| sites | 300 | 12 | 23 | 10.1 | 23% (25%) | 0.34 | 2.63× | 34% | 0% |
| omens | 300 | 13 | 27 | 11.3 | 26% (25%) | 0.37 | 2.50× | 37% | 0% |
| heroes | 300 | 13 | 26 | 12.7 | 27% (25%) | 0.36 | 2.64× | 34% | 0% |
| rites | 300 | 12 | 26 | 9.8 | 31% (25%) | 0.34 | 2.46× | 38% | 0% |
| ages | 300 | 14 | 19 | 9.9 | 32% (25%) | 0.36 | 2.66× | 34% | 33% |
| forge | 300 | 14 | 26 | 11.2 | 25% (25%) | 0.39 | 2.37× | 41% | 0% |
| wonders | 300 | 10 | 24 | 9.3 | 27% (25%) | 0.41 | 2.90× | 27% | 0% |
| mythic | 1200 | 11 | 19 | 8.2 | 31% (25%) | 0.31 | 2.50× | 37% | 23% |

## Against the targets

| Target | Measured | |
|---|---|---|
| sites: war length within ±25% of Classic | +4% | ✅ |
| omens: war length within ±25% of Classic | +8% | ✅ |
| heroes: war length within ±25% of Classic | +8% | ✅ |
| rites: war length within ±25% of Classic | +0% | ✅ |
| ages: war length within ±25% of Classic | +17% | ✅ |
| forge: war length within ±25% of Classic | +17% | ✅ |
| wonders: war length within ±25% of Classic | -17% | ✅ |
| mythic: war length within +40% of Classic | -8% | ✅ |
| ages: mop-up at least 30% shorter | -11% | ⚠️ |
| ages: the longest wars (90th percentile) at least 25% shorter | -27% | ✅ |
| classic: first mover 18–32% | 28% | ✅ |
| sites: first mover 18–32% | 23% | ✅ |
| omens: first mover 18–32% | 26% | ✅ |
| heroes: first mover 18–32% | 27% | ✅ |
| rites: first mover 18–32% | 31% | ✅ |
| ages: first mover 18–32% | 32% | ✅ |
| forge: first mover 18–32% | 25% | ✅ |
| wonders: first mover 18–32% | 27% | ✅ |
| mythic: first mover 18–32% | 31% | ✅ |
| sites: god spread ≤ 1.25× Classic's | 1.05× | ✅ |
| omens: god spread ≤ 1.25× Classic's | 1.16× | ✅ |
| heroes: god spread ≤ 1.25× Classic's | 1.11× | ✅ |
| rites: god spread ≤ 1.25× Classic's | 1.04× | ✅ |
| ages: god spread ≤ 1.25× Classic's | 1.12× | ✅ |
| forge: god spread ≤ 1.25× Classic's | 1.22× | ✅ |
| wonders: god spread ≤ 1.25× Classic's | 1.27× | ⚠️ |
| mythic: god spread ≤ 1.25× Classic's | 0.96× | ✅ |
| sites: most sites at round 6 wins ≤ 1.15× the land leader's 2.63 | 2.58 (0.98×) | ✅ |
| heroes: highest hero at round 8 wins ≤ 1.8× | 1.65 | ✅ |
| heroes: average final level 2.0–3.2 | 3.18 | ✅ |
| rites: 3–6 rites per player | 6.3 | ⚠️ |
| rites: main branch hearth 0.8–1.25 | 1.12 | ✅ |
| rites: main branch mysteries 0.8–1.25 | 0.97 | ✅ |
| rites: main branch war 0.8–1.25 | 0.96 | ✅ |
| ages: the calendar decides 10–40% | 33% | ✅ |
| wonders: a captured wonder at round 8 wins ≤ 1.0× the land leader's 2.90 | 2.26 (0.78×) | ✅ |

## Each mechanic

- **Holy sites:** the player holding the most sites at round 6 wins 2.58×; holders of each kind at round 6: forge 1.76, gate 1.86, oracle 2.38, sanctuary 1.92, temple 2.40.
- **Heroes:** average final level 3.18; the highest hero at round 8 wins 1.65×; 10.7 heroes fall per war.
- **Rites:** 6.3 rites per player; win ratio by main branch: hearth 1.12, mysteries 0.97, war 0.96.
- **Ages:** the calendar decided 33% of wars; the flood took 11.6 dice per war.
- **Forged dice:** per player 7.0 bronze and 2.6 fury.
- **Wonders:** 14.0 wonders change hands per war; a player holding a captured wonder at round 8 wins 2.26×.

Small samples are noisy: a god is counted only once seen 12 times; rerun with more wars before changing numbers. The computer players use rites, forged dice and heroes by simple rules (MECHANICS.md §5.4, §6.3, §9.3), so human play may differ.
