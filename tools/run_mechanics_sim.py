"""Measures the mythic mechanics (docs/MECHANICS.md §14).

Plays every configuration (classic, each mechanic alone, mythic, mythic_epic) with tests/mechanics_sim.gd,
in parallel Godot processes, then writes docs/mechanics_balance.md: war length, mop-up, first mover, god
spread, comebacks, and each mechanic's own measures, against the targets of the spec.

    python tools/run_mechanics_sim.py [--wars=300] [--base-wars=1200] [--epic-wars=240] [--jobs=14] [--configs=rites,mythic] [--report-only]

The raw records stay in build/mechanics_sim/ (one JSON per process); --configs plays only those again and
keeps the others' records for the report.

A mechanic's "holder wins N×" is compared with the same war's baseline: the player with the most land at
round 5 already wins more than their share, whatever the rules, so a site or a wonder is too strong only
when holding it wins clearly more than leading in land does.
"""
import argparse
import glob
import json
import math
import os
import statistics
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "build", "mechanics_sim")
REPORT = os.path.join(ROOT, "docs", "mechanics_balance.md")
GODOT_CANDIDATES = [
    os.environ.get("GODOT", ""),
    os.path.join(os.path.dirname(os.path.dirname(ROOT)), "ide", "Godot_v4.7.2-stable_win64_console.exe"),
    "godot",
]
CONFIGS = ["classic", "sites", "omens", "heroes", "rites", "ages", "forge", "wonders", "mythic", "mythic_epic"]
CHUNK = 60  # wars per process


def godot() -> str:
    for c in GODOT_CANDIDATES:
        if c and (os.path.exists(c) or c == "godot"):
            return c
    sys.exit("Godot not found: set GODOT")


def run_chunk(config: str, seed: int, wars: int) -> str:
    out = os.path.join(OUT_DIR, f"{config}_{seed}.json")
    cmd = [godot(), "--headless", "--path", ROOT, "-s", "tests/mechanics_sim.gd", "--",
           f"--config={config}", f"--wars={wars}", f"--seed={seed}", f"--out={out}"]
    r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    last = [l for l in r.stdout.splitlines() if l.startswith(config + ":")]
    print(last[-1] if last else f"{config} {seed}: no output\n{r.stdout[-800:]}\n{r.stderr[-800:]}", flush=True)
    return out


def load() -> dict:
    by_config: dict = {}
    for path in glob.glob(os.path.join(OUT_DIR, "*.json")):
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
        by_config.setdefault(data["config"], []).extend(data["wars"])
    return by_config


def ratio(wins: float, fair: float) -> float:
    return wins / fair if fair > 0 else float("nan")


def fmt(x: float, digits: int = 2) -> str:
    return "—" if x is None or (isinstance(x, float) and math.isnan(x)) else f"{x:.{digits}f}"


def measure(wars: list) -> dict:
    done = [w for w in wars if w["winner"] >= 0]
    rounds = sorted(w["rounds"] for w in done)
    m = {"wars": len(wars), "unfinished": len(wars) - len(done)}
    if not done:
        return m
    m["median_rounds"] = statistics.median(rounds)
    m["p90_rounds"] = rounds[min(len(rounds) - 1, int(len(rounds) * 0.9))]
    mop = [w["rounds"] - w["half_round"] for w in done if w["half_round"] and w["half_round"] > 0]
    m["mop_up"] = statistics.mean(mop) if mop else float("nan")
    m["first_mover"] = sum(1 for w in done if w["winner"] == 0) / len(done)
    m["fair_first"] = statistics.mean(1.0 / w["players"] for w in done)
    lead = [w for w in done if w["lead_r5"] >= 0]
    m["leader"] = ratio(sum(1 for w in lead if w["lead_r5"] == w["winner"]), sum(1.0 / w["players"] for w in lead)) if lead else float("nan")
    m["comebacks"] = sum(1 for w in done if w["lead_r5"] >= 0 and w["winner"] != w["lead_r5"]) / max(1, sum(1 for w in done if w["lead_r5"] >= 0))
    m["calendar"] = sum(1 for w in done if w["decided"] == "calendar") / len(done)
    # God spread: each god's wins over its fair share (gods seen at least 12 times).
    games: dict = {}
    wins: dict = {}
    for w in done:
        for p, pair in enumerate(w["gods"]):
            for g in pair:
                games[g] = games.get(g, 0) + 1.0 / w["players"]
                if p == w["winner"]:
                    wins[g] = wins.get(g, 0) + 1
    seen = {g for g in games if games[g] * done[0]["players"] >= 12}
    ratios = [wins.get(g, 0) / games[g] for g in seen]
    m["god_spread"] = statistics.pstdev(ratios) if len(ratios) > 2 else float("nan")
    # Sites: the player holding the most sites at round 6, and holders of each kind.
    top = [0.0, 0.0]
    kinds: dict = {}
    for w in done:
        s = w.get("sites_r6") or []
        if not s:
            continue
        totals = [sum(d.values()) for d in s]
        best = max(totals)
        if totals.count(best) == 1:
            top[0] += 1 if totals.index(best) == w["winner"] else 0
            top[1] += 1.0 / w["players"]
        for p, d in enumerate(s):
            for k in d:
                kk = kinds.setdefault(k, [0.0, 0.0])
                kk[0] += 1 if p == w["winner"] else 0
                kk[1] += 1.0 / w["players"]
    m["sites_top"] = ratio(*top) if top[1] else float("nan")
    m["site_kinds"] = {k: ratio(*v) for k, v in kinds.items()}
    # Heroes: the highest hero at round 8.
    hero = [0.0, 0.0]
    levels = []
    for w in done:
        h = w.get("hero_r8") or []
        if not h:
            continue
        best = max(h)
        if h.count(best) == 1:
            hero[0] += 1 if h.index(best) == w["winner"] else 0
            hero[1] += 1.0 / w["players"]
        levels.extend(w["hero_max"])
    m["hero_top"] = ratio(*hero) if hero[1] else float("nan")
    m["hero_level"] = statistics.mean(levels) if levels else float("nan")
    m["hero_falls"] = statistics.mean(w["hero_falls"] for w in done)
    # Rites: bought per player; win ratio by the branch a player bought most of.
    bought = []
    branch: dict = {}
    for w in done:
        for p, rites in enumerate(w["rites"]):
            bought.append(len(rites))
            if not rites:
                continue
            counts: dict = {}
            for r in rites:
                b = r.split("_")[0]
                counts[b] = counts.get(b, 0) + 1
            main = max(counts, key=counts.get)
            bb = branch.setdefault(main, [0.0, 0.0])
            bb[0] += 1 if p == w["winner"] else 0
            bb[1] += 1.0 / w["players"]
    m["rites_bought"] = statistics.mean(bought) if bought else 0.0
    m["rite_branches"] = {k: ratio(*v) for k, v in branch.items()}
    m["flood_lost"] = statistics.mean(w["flood_lost"] for w in done)
    m["forged_bronze"] = statistics.mean(w["forged"]["bronze"] / w["players"] for w in done)
    m["forged_fury"] = statistics.mean(w["forged"]["fury"] / w["players"] for w in done)
    m["wonder_captures"] = statistics.mean(w["wonder_captures"] for w in done)
    cap = [0.0, 0.0]
    for w in done:
        for p, held in enumerate(w.get("captured_wonder_r8") or []):
            if held:
                cap[0] += 1 if p == w["winner"] else 0
                cap[1] += 1.0 / w["players"]
    m["captured_wonder"] = ratio(*cap) if cap[1] else float("nan")
    return m


def check(ok: bool) -> str:
    return "✅" if ok else "⚠️"


def report(by_config: dict) -> str:
    ms = {c: measure(by_config[c]) for c in CONFIGS if c in by_config}
    base = ms.get("classic", {})
    lines = ["# Mythic mechanics — measurement", "",
             "Written by `tools/run_mechanics_sim.py` (docs/MECHANICS.md §14) from wars between computer players "
             "(Warlords and Strategists, random pantheons and gods; 4 players on a Medium realm, `mythic_epic` 6 players "
             "on an Epic realm; a quarter under fog). Win ratios: wins ÷ fair share (1.00 = average). "
             f"Generated {time.strftime('%Y-%m-%d %H:%M')}.", "",
             "## Every configuration", "",
             "| Config | Wars | Median rounds | 90% rounds | Mop-up rounds | First mover (fair) | God spread | Land leader at round 5 wins | Comebacks | Decided by the calendar |",
             "|---|---|---|---|---|---|---|---|---|---|"]
    for c, m in ms.items():
        if "median_rounds" not in m:
            lines.append(f"| {c} | {m['wars']} | — | — | — | — | — | — | — | — |")
            continue
        lines.append(f"| {c} | {m['wars']}{' (' + str(m['unfinished']) + ' unfinished)' if m['unfinished'] else ''} | "
                     f"{m['median_rounds']:.0f} | {m['p90_rounds']} | {fmt(m['mop_up'], 1)} | "
                     f"{m['first_mover'] * 100:.0f}% ({m['fair_first'] * 100:.0f}%) | {fmt(m['god_spread'])} | {fmt(m['leader'])}× | "
                     f"{m['comebacks'] * 100:.0f}% | {m['calendar'] * 100:.0f}% |")
    lines += ["", "## Against the targets", "", "| Target | Measured | |", "|---|---|---|"]
    if base.get("median_rounds"):
        b = base["median_rounds"]
        for c in CONFIGS[1:8]:
            if c in ms and ms[c].get("median_rounds"):
                d = ms[c]["median_rounds"] / b - 1
                lines.append(f"| {c}: war length within ±25% of Classic | {d * 100:+.0f}% | {check(abs(d) <= 0.25)} |")
        if ms.get("mythic", {}).get("median_rounds"):
            d = ms["mythic"]["median_rounds"] / b - 1
            lines.append(f"| mythic: war length within +40% of Classic | {d * 100:+.0f}% | {check(d <= 0.40)} |")
        if ms.get("ages", {}).get("mop_up") and base.get("mop_up"):
            d = ms["ages"]["mop_up"] / base["mop_up"] - 1
            lines.append(f"| ages: mop-up at least 30% shorter | {d * 100:+.0f}% | {check(d <= -0.30)} |")
            d = ms["ages"]["p90_rounds"] / base["p90_rounds"] - 1
            lines.append(f"| ages: the longest wars (90th percentile) at least 25% shorter | {d * 100:+.0f}% | {check(d <= -0.25)} |")
        for c, m in ms.items():
            if "first_mover" in m and c != "mythic_epic":
                lines.append(f"| {c}: first mover 18–32% | {m['first_mover'] * 100:.0f}% | {check(0.18 <= m['first_mover'] <= 0.32)} |")
        if base.get("god_spread"):
            for c, m in ms.items():
                if c != "classic" and not math.isnan(m.get("god_spread", float("nan"))):
                    k = m["god_spread"] / base["god_spread"]
                    lines.append(f"| {c}: god spread ≤ 1.25× Classic's | {k:.2f}× | {check(k <= 1.25)} |")
    s = ms.get("sites", {})
    if s.get("sites_top") is not None and not math.isnan(s.get("sites_top", float("nan"))):
        k = s["sites_top"] / s["leader"]
        lines.append(f"| sites: most sites at round 6 wins ≤ 1.15× the land leader's {s['leader']:.2f} | {s['sites_top']:.2f} ({k:.2f}×) | {check(k <= 1.15)} |")
    h = ms.get("heroes", {})
    if not math.isnan(h.get("hero_top", float("nan"))):
        lines.append(f"| heroes: highest hero at round 8 wins ≤ 1.8× | {h['hero_top']:.2f} | {check(h['hero_top'] <= 1.8)} |")
        lines.append(f"| heroes: average final level 2.0–3.2 | {h['hero_level']:.2f} | {check(2.0 <= h['hero_level'] <= 3.2)} |")
    r = ms.get("rites", {})
    if "rites_bought" in r:
        lines.append(f"| rites: 3–6 rites per player | {r['rites_bought']:.1f} | {check(3.0 <= r['rites_bought'] <= 6.0)} |")
    for b, v in sorted(r.get("rite_branches", {}).items()):
        lines.append(f"| rites: main branch {b} 0.8–1.25 | {v:.2f} | {check(0.8 <= v <= 1.25)} |")
    a = ms.get("ages", {})
    if "calendar" in a:
        lines.append(f"| ages: the calendar decides 10–40% | {a['calendar'] * 100:.0f}% | {check(0.10 <= a['calendar'] <= 0.40)} |")
    w = ms.get("wonders", {})
    if not math.isnan(w.get("captured_wonder", float("nan"))):
        k = w["captured_wonder"] / w["leader"]
        lines.append(f"| wonders: a captured wonder at round 8 wins ≤ 1.0× the land leader's {w['leader']:.2f} | {w['captured_wonder']:.2f} ({k:.2f}×) | {check(k <= 1.0)} |")
    lines += ["", "## Each mechanic", ""]
    if s:
        kinds = ", ".join(f"{k} {v:.2f}" for k, v in sorted(s.get("site_kinds", {}).items()))
        lines.append(f"- **Holy sites:** the player holding the most sites at round 6 wins {fmt(s.get('sites_top'))}×; "
                     f"holders of each kind at round 6: {kinds}.")
    if h:
        lines.append(f"- **Heroes:** average final level {fmt(h.get('hero_level'))}; the highest hero at round 8 wins "
                     f"{fmt(h.get('hero_top'))}×; {fmt(h.get('hero_falls'), 1)} heroes fall per war.")
    if r:
        lines.append(f"- **Rites:** {fmt(r.get('rites_bought'), 1)} rites per player; win ratio by main branch: "
                     + ", ".join(f"{k} {v:.2f}" for k, v in sorted(r.get('rite_branches', {}).items())) + ".")
    if a:
        lines.append(f"- **Ages:** the calendar decided {a.get('calendar', 0) * 100:.0f}% of wars; the flood took "
                     f"{fmt(a.get('flood_lost'), 1)} dice per war.")
    f = ms.get("forge", {})
    if f:
        lines.append(f"- **Forged dice:** per player {fmt(f.get('forged_bronze'), 1)} bronze and {fmt(f.get('forged_fury'), 1)} fury.")
    if w:
        lines.append(f"- **Wonders:** {fmt(w.get('wonder_captures'), 1)} wonders change hands per war; a player holding a "
                     f"captured wonder at round 8 wins {fmt(w.get('captured_wonder'))}×.")
    lines += ["", "Small samples are noisy: a god is counted only once seen 12 times; rerun with more wars before "
              "changing numbers. The computer players use rites, forged dice and heroes by simple rules "
              "(MECHANICS.md §5.4, §6.3, §9.3), so human play may differ.", ""]
    return "\n".join(lines)


def main() -> None:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    ap = argparse.ArgumentParser()
    ap.add_argument("--wars", type=int, default=300)
    ap.add_argument("--base-wars", type=int, default=1200, help="classic and mythic: the baselines, measured closer")
    ap.add_argument("--epic-wars", type=int, default=240)
    ap.add_argument("--configs", default="", help="comma-separated: play only these again")
    ap.add_argument("--jobs", type=int, default=max(1, (os.cpu_count() or 4) - 2))
    ap.add_argument("--report-only", action="store_true")
    args = ap.parse_args()
    os.makedirs(OUT_DIR, exist_ok=True)
    if not args.report_only:
        chosen = [c for c in args.configs.split(",") if c] or CONFIGS
        unknown = [c for c in chosen if c not in CONFIGS]
        if unknown:
            sys.exit(f"unknown configurations: {unknown}")
        for c in chosen:
            for old in glob.glob(os.path.join(OUT_DIR, f"{c}_*.json")):
                os.remove(old)
        tasks = []
        for c in chosen:
            total = args.epic_wars if c == "mythic_epic" else (args.base_wars if c in ("classic", "mythic") else args.wars)
            chunk = 20 if c == "mythic_epic" else CHUNK
            for k in range(math.ceil(total / chunk)):
                tasks.append((c, k + 1, min(chunk, total - k * chunk)))
        t0 = time.time()
        with ThreadPoolExecutor(max_workers=args.jobs) as pool:
            list(pool.map(lambda t: run_chunk(*t), tasks))
        print(f"played in {time.time() - t0:.0f} s")
    text = report(load())
    with open(REPORT, "w", encoding="utf-8") as f:
        f.write(text)
    print(text)


if __name__ == "__main__":
    main()
