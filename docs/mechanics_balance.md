# Mythic mechanics — measurement

Written by `tools/run_mechanics_sim.py` (docs/MECHANICS.md §14) from wars between computer players (Warlords and Strategists, random pantheons and gods; 4 players on a Medium realm, `mythic_epic` 6 players on an Epic realm; a quarter under fog). Win ratios: wins ÷ fair share (1.00 = average). Generated 2026-12-06 21:56.

## Every configuration

| Config | Wars | Median rounds | 90% rounds | Mop-up rounds | First mover (fair) | God spread | Land leader at round 5 wins | Comebacks | Decided by the calendar |
|---|---|---|---|---|---|---|---|---|---|
| classic | 1200 | 13 | 26 | 11.3 | 28% (25%) | 0.32 | 2.68× | 33% | 0% |
| sites | 1200 | 11 | 22 | 9.1 | 28% (25%) | 0.31 | 2.82× | 30% | 0% |
| omens | 1200 | 13 | 26 | 11.5 | 28% (25%) | 0.33 | 2.62× | 34% | 0% |
| heroes | 1200 | 13 | 27 | 11.7 | 27% (25%) | 0.33 | 2.65× | 34% | 0% |
| rites | 300 | 12 | 25 | 10.4 | 29% (25%) | 0.39 | 2.35× | 41% | 0% |
| ages | 300 | 14 | 19 | 9.6 | 23% (25%) | 0.39 | 2.70× | 32% | 28% |
| forge | 300 | 13 | 25 | 10.9 | 28% (25%) | 0.40 | 2.51× | 37% | 0% |
| mythic | 1200 | 12 | 19 | 8.6 | 29% (25%) | 0.23 | 2.39× | 40% | 25% |
| mythic_epic | 240 | 16 | 29 | 8.8 | 12% (17%) | 0.39 | 3.12× | 48% | 17% |

## Against the targets

| Target | Measured | |
|---|---|---|
| sites: war length within ±25% of Classic | -15% | ✅ |
| omens: war length within ±25% of Classic | +0% | ✅ |
| heroes: war length within ±25% of Classic | +0% | ✅ |
| rites: war length within ±25% of Classic | -8% | ✅ |
| ages: war length within ±25% of Classic | +8% | ✅ |
| forge: war length within ±25% of Classic | +0% | ✅ |
| mythic: war length within ±25% of Classic | -8% | ✅ |
| mythic: war length within +40% of Classic | -8% | ✅ |
| ages: mop-up at least 30% shorter | -15% | ⚠️ |
| ages: the longest wars (90th percentile) at least 25% shorter | -27% | ✅ |
| classic: first mover 18–32% | 28% | ✅ |
| sites: first mover 18–32% | 28% | ✅ |
| omens: first mover 18–32% | 28% | ✅ |
| heroes: first mover 18–32% | 27% | ✅ |
| rites: first mover 18–32% | 29% | ✅ |
| ages: first mover 18–32% | 23% | ✅ |
| forge: first mover 18–32% | 28% | ✅ |
| mythic: first mover 18–32% | 29% | ✅ |
| sites: god spread ≤ 1.25× Classic's | 0.97× | ✅ |
| omens: god spread ≤ 1.25× Classic's | 1.04× | ✅ |
| heroes: god spread ≤ 1.25× Classic's | 1.02× | ✅ |
| rites: god spread ≤ 1.25× Classic's | 1.20× | ✅ |
| ages: god spread ≤ 1.25× Classic's | 1.20× | ✅ |
| forge: god spread ≤ 1.25× Classic's | 1.25× | ⚠️ |
| mythic: god spread ≤ 1.25× Classic's | 0.70× | ✅ |
| mythic_epic: god spread ≤ 1.25× Classic's | 1.21× | ✅ |
| sites: a Temple standing at round 6 wins ≤ 1.0× the land leader's 2.82 | 2.42 (0.86×) | ✅ |
| heroes: highest hero at round 8 wins ≤ 1.8× | 1.74 | ✅ |
| heroes: average final level 2.0–3.2 | 3.17 | ✅ |
| rites: 3–6 rites per player | 6.3 | ⚠️ |
| rites: main branch hearth 0.8–1.25 | 1.03 | ✅ |
| rites: main branch mysteries 0.8–1.25 | 0.95 | ✅ |
| rites: main branch war 0.8–1.25 | 1.01 | ✅ |
| ages: the calendar decides 10–40% | 28% | ✅ |

## Each mechanic

- **Holy sites:** 11.0 Temples built per war (the first Temple in round 1.6), 7.3 sites razed; the player with the most sites standing at round 6 wins 3.22×; holders of each kind at round 6: oracle 2.10, temple 2.42.
- **Heroes:** average final level 3.17; the highest hero at round 8 wins 1.74×; 10.6 heroes fall per war.
- **Rites:** 6.3 rites per player; win ratio by main branch: hearth 1.03, mysteries 0.95, war 1.01.
- **Ages:** the calendar decided 28% of wars; the flood took 11.4 dice per war.
- **Forged dice:** per player 6.6 bronze and 2.5 fury.

Small samples are noisy: a god is counted only once seen 12 times; rerun with more wars before changing numbers. The computer players use rites, forged dice and heroes by simple rules (MECHANICS.md §5.4, §6.3, §9.3), so human play may differ.
